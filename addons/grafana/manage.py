#!/usr/bin/env python3
"""Own one independent libvirt Grafana VM and preserve its node across a zero reset."""

from __future__ import annotations

import argparse
import base64
try:
    import fcntl
except ImportError:  # pragma: no cover - Grafana provisioning is Linux-only.
    fcntl = None
import hashlib
import ipaddress
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import tempfile
import time
import uuid
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DOMAIN = "aap-demo-grafana"
DISKS = Path("/var/lib/libvirt/images/aap-demo-grafana")
IMAGE = "Fedora-Cloud-Base-Generic-45-1.4.x86_64.qcow2"
IMAGE_BASE = "https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Cloud/x86_64/images"
IMAGE_SHA256 = "50bdc5e70f6a24f540932d15411c1c6ae9fcfa40fb990d876d83c5cc823b2ad0"
PASSWORD_KEY = "aap_demo.grafana.admin_password"


def data_root() -> Path:
    return Path(os.environ.get("AAP_DEMO_GRAFANA_DIR", str(
        Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share")) / "aap-demo/grafana"
    ))).expanduser().resolve()


def run(*command: str, input_text: str | None = None) -> str:
    result = subprocess.run(command, input=input_text, text=True, capture_output=True, check=False)
    if result.returncode:
        raise RuntimeError(f"{Path(command[0]).name} failed ({result.returncode}): {result.stderr[-1500:].strip()}")
    return result.stdout.strip()


def virsh(*args: str) -> str:
    return run("virsh", "-c", "qemu:///system", *args)


def vault(action: str, value: str = "") -> str | None:
    script = ('source "$1"; aap_demo_vault_get "$2"' if action == "get" else
              'source "$1"; IFS= read -r value; aap_demo_vault_set "$2" "$value"')
    result = subprocess.run(["bash", "-c", script, "_", str(ROOT / "includes/credential-vault.sh"), PASSWORD_KEY],
                            input=value + "\n", text=True, capture_output=True, check=False)
    if action == "get" and result.returncode == 1:
        return None
    if result.returncode:
        raise RuntimeError("Cannot read/write the managed credential in encrypted Vault")
    return result.stdout.strip() if action == "get" else None


def save_state(root: Path, state: dict) -> None:
    temporary = root / "state.json.tmp"
    temporary.write_text(json.dumps(state, indent=2) + "\n", encoding="utf-8")
    temporary.chmod(0o600)
    temporary.replace(root / "state.json")


def check_domain(xml: str, state: dict) -> None:
    domain = ET.fromstring(xml)
    disk = domain.find("./devices/disk[@device='disk']/source")
    network = domain.find("./devices/interface/source")
    mac = domain.find("./devices/interface/mac")
    if (domain.findtext("uuid") != state["uuid"]
            or domain.findtext("description") != f"aap-demo:grafana:{state['uuid']}"
            or disk is None or disk.get("file") != str(DISKS / f"{state['uuid']}.qcow2")
            or network is None or network.get("network") != "default"
            or mac is None or mac.get("address") != state["mac"]):
        raise RuntimeError("Grafana VM ownership/disk/network mismatch; refusing to change it")


def download(url: str, path: Path) -> None:
    def digest(candidate: Path) -> str:
        hash_ = hashlib.sha256()
        with candidate.open("rb") as source:
            for block in iter(lambda: source.read(1024 * 1024), b""):
                hash_.update(block)
        return hash_.hexdigest()
    if path.exists() and digest(path) == IMAGE_SHA256:
        return
    temporary = path.with_suffix(path.suffix + ".part")
    print(f"Downloading verified artifact: {path.name}", flush=True)
    try:
        run("curl", "--fail", "--show-error", "--silent", "--location", "--proto", "=https",
            "--proto-redir", "=https", "--connect-timeout", "30", "--max-time", "900",
            "--output", str(temporary), url)
        if digest(temporary) != IMAGE_SHA256:
            raise RuntimeError(f"Checksum mismatch: {path.name}")
        temporary.replace(path)
    finally:
        temporary.unlink(missing_ok=True)


def preflight() -> None:
    if platform.system() != "Linux" or platform.machine() != "x86_64":
        raise RuntimeError("Grafana VM currently requires Linux x86_64 with system libvirt/KVM")
    for command in ("virsh", "virt-install", "qemu-img", "genisoimage", "ssh", "scp", "sudo", "curl", "ssh-keygen"):
        if not shutil.which(command):
            raise RuntimeError(f"Missing required tool: {command}")
    run("sudo", "-n", "true")
    if not Path("/dev/kvm").exists():
        raise RuntimeError("KVM acceleration is unavailable")
    network = ET.fromstring(virsh("net-dumpxml", "default"))
    if network.find("forward") is None or network.find("forward").get("mode") != "nat":
        raise RuntimeError("Grafana requires the existing default libvirt NAT network")
    if "yes" not in virsh("net-info", "default").split("Active:", 1)[-1].splitlines()[0]:
        raise RuntimeError("The default libvirt network must already be active")


def create_vm(root: Path, state: dict, public_key: str) -> None:
    disk = DISKS / f"{state['uuid']}.qcow2"
    seed = DISKS / f"{state['uuid']}.iso"
    if disk.exists() or seed.exists():
        raise RuntimeError("Partial VM disks exist without a domain; inspect them before retrying")
    download(f"{IMAGE_BASE}/{IMAGE}", root / IMAGE)
    config = {"hostname": DOMAIN, "users": [{"name": "admin", "sudo": "ALL=(ALL) NOPASSWD:ALL",
              "shell": "/bin/bash", "lock_passwd": True, "ssh_authorized_keys": [public_key]}],
              "ssh_pwauth": False, "disable_root": True, "package_update": True,
              "packages": ["ca-certificates", "openssl", "qemu-guest-agent", "dnf-plugins-core"],
              "runcmd": [["install", "-m", "644", "/etc/ssh/ssh_host_ed25519_key.pub", "/etc/aap-demo-grafana-host.pub"],
                         ["restorecon", "/etc/aap-demo-grafana-host.pub"], ["systemctl", "start", "qemu-guest-agent"]]}
    with tempfile.TemporaryDirectory(prefix="seed-", dir=root) as directory:
        source = Path(directory)
        (source / "user-data").write_text("#cloud-config\n" + json.dumps(config), encoding="utf-8")
        (source / "meta-data").write_text(json.dumps({"instance-id": state["uuid"]}), encoding="utf-8")
        run("genisoimage", "-quiet", "-output", str(source / "seed.iso"), "-volid", "cidata", "-joliet", "-rock",
            str(source / "user-data"), str(source / "meta-data"))
        run("sudo", "-n", "install", "-d", "-m", "755", str(DISKS))
        run("sudo", "-n", "cp", "--reflink=auto", str(root / IMAGE), str(disk))
        run("sudo", "-n", "qemu-img", "resize", str(disk), "40G")
        run("sudo", "-n", "install", "-m", "644", str(source / "seed.iso"), str(seed))
    run("virt-install", "--connect", "qemu:///system", "--name", DOMAIN, "--uuid", state["uuid"], "--metadata",
        f"description=aap-demo:grafana:{state['uuid']}", "--memory", "4096", "--vcpus", "2", "--import", "--osinfo",
        "fedora-unknown", "--disk", f"path={disk},format=qcow2,bus=virtio", "--disk", f"path={seed},device=cdrom",
        "--network", f"network=default,model=virtio,mac={state['mac']}", "--channel",
        "unix,target.type=virtio,target.name=org.qemu.guest_agent.0", "--graphics", "none", "--noautoconsole")


def guest_public_key() -> str:
    handle = guest_agent({"execute": "guest-file-open", "arguments": {"path": "/etc/aap-demo-grafana-host.pub", "mode": "r"}})
    try:
        content = guest_agent({"execute": "guest-file-read", "arguments": {"handle": handle, "count": 4096}})
        key = base64.b64decode(content["buf-b64"], validate=True).decode().strip()
        if not re.fullmatch(r"ssh-ed25519 [A-Za-z0-9+/=]+(?: [^\r\n]+)?", key):
            raise RuntimeError("Guest agent returned an invalid SSH host public key")
        return key
    finally:
        guest_agent({"execute": "guest-file-close", "arguments": {"handle": handle}})


def guest_agent(command: dict) -> dict:
    """Run one constrained QEMU guest-agent command on the owned Grafana VM."""
    response = json.loads(virsh("qemu-agent-command", DOMAIN, json.dumps(command)))
    if "error" in response:
        raise RuntimeError(f"Grafana guest agent rejected {command['execute']}: {response['error']}")
    if "return" not in response:
        raise RuntimeError(f"Grafana guest agent returned no result for {command['execute']}")
    return response["return"]


def managed_ssh_public_key(key: str) -> str:
    """Return the validated public half of the current generated Fleet key."""
    public_key = run("ssh-keygen", "-y", "-f", key).strip()
    if not re.fullmatch(r"ssh-ed25519 [A-Za-z0-9+/=]+(?: [^\r\n]+)?", public_key):
        raise RuntimeError("Managed Fleet SSH key is not a valid Ed25519 public key")
    return public_key


def reconcile_guest_ssh_key(root: Path, state: dict, key: str) -> None:
    """Replace only the owned admin key after a zero-reset credential rotation.

    The VM ownership and its guest host identity are verified before this is
    called. The disk is modified offline through libguestfs, with the original
    guest SELinux file context verified after the update. This does not broaden
    guest access or alter host firewall or SELinux policy.
    """
    content = (managed_ssh_public_key(key) + "\n").encode("utf-8")
    disk = DISKS / f"{state['uuid']}.qcow2"
    keys = "/home/admin/.ssh/authorized_keys"
    if not disk.is_file():
        raise RuntimeError("Owned Grafana VM disk is missing; refusing SSH key recovery")
    context = run("sudo", "-n", "guestfish", "--ro", "-a", str(disk), "-i", "getxattr", keys, "security.selinux").rstrip("\x00")
    if ":ssh_home_t:" not in context:
        raise RuntimeError("Grafana SSH authorization has an unexpected SELinux context; refusing recovery")
    with tempfile.NamedTemporaryFile(prefix="grafana-authorized-key-", dir=root, delete=False) as temporary:
        temporary.write(content)
        key_path = Path(temporary.name)
    key_path.chmod(0o600)
    try:
        guestfish = ("sudo", "-n", "guestfish", "--rw", "-a", str(disk), "-i")
        run(*guestfish, "upload", str(key_path), keys)
        run(*guestfish, "chown", "1000", "1000", keys)
        run(*guestfish, "chmod", "0600", keys)
        actual_context = run("sudo", "-n", "guestfish", "--ro", "-a", str(disk), "-i", "getxattr", keys, "security.selinux").rstrip("\x00")
        if actual_context != context:
            raise RuntimeError("Grafana SSH authorization SELinux context changed; preserving VM for review")
    finally:
        key_path.unlink(missing_ok=True)


def stop_for_ssh_key_recovery() -> None:
    """Stop the verified VM before its owned disk is modified offline."""
    if virsh("domstate", DOMAIN) == "shut off":
        return
    virsh("shutdown", DOMAIN)
    deadline = time.monotonic() + 120
    while virsh("domstate", DOMAIN) != "shut off":
        if time.monotonic() >= deadline:
            virsh("destroy", DOMAIN)
            break
        time.sleep(3)
    if virsh("domstate", DOMAIN) != "shut off":
        raise RuntimeError("Grafana VM did not stop for owned SSH key recovery")


def wait_for_ssh(root: Path, state: dict) -> str:
    deadline, last_error = time.monotonic() + 900, "No DHCP lease"
    print("Waiting for DHCP, cloud-init and trusted guest-agent SSH identity...", flush=True)
    while time.monotonic() < deadline:
        try:
            match = re.search(r"\bipv4\s+(\d+\.\d+\.\d+\.\d+)/\d+", virsh("domifaddr", DOMAIN, "--source", "lease"))
            if match:
                address, key = str(ipaddress.IPv4Address(match[1])), guest_public_key()
                if state.get("ssh_host_key") and state["ssh_host_key"] != key:
                    raise RuntimeError("Grafana SSH host identity changed; refusing automatic replacement")
                state.update(ip=address, ssh_host_key=key)
                save_state(root, state)
                (root / "known_hosts").write_text(f"{address} {key}\n", encoding="utf-8")
                return address
        except RuntimeError as error:
            last_error = str(error)
        time.sleep(5)
    raise RuntimeError(f"Grafana bootstrap timed out: {last_error}")


class Guest:
    def __init__(self, root: Path, address: str, key: str):
        self.address = address
        self.options = ["-i", key, "-o", "IdentitiesOnly=yes", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=yes",
                        "-o", f"UserKnownHostsFile={root / 'known_hosts'}", "-o", "ConnectTimeout=15", "-o", "LogLevel=ERROR"]
    def ssh(self, command: str, input_text: str | None = None) -> str:
        return run("ssh", *self.options, f"admin@{self.address}", command, input_text=input_text)
    def upload(self, path: Path, destination: str) -> None:
        run("scp", *self.options, str(path), f"admin@{self.address}:{destination}")


def trust_ca(root: Path, remove: bool = False) -> None:
    if os.environ.get("AAP_DEMO_TRUST_CA", "true") != "true" and not remove:
        print(f"CA trust not imported; use {root / 'ca.crt'} explicitly.", flush=True)
        return
    stores = ((Path("/etc/pki/ca-trust/source/anchors/aap-demo-grafana.crt"), "update-ca-trust"),
              (Path("/usr/local/share/ca-certificates/aap-demo-grafana.crt"), "update-ca-certificates"))
    changed = False
    for anchor, update in stores:
        if remove and anchor.exists():
            run("sudo", "-n", "rm", "-f", str(anchor)); run("sudo", "-n", update); changed = True
        elif not remove and anchor.parent.is_dir():
            run("sudo", "-n", "install", "-m", "644", str(root / "ca.crt"), str(anchor)); run("sudo", "-n", update); changed = True; break
    if not changed and not remove:
        raise RuntimeError("No supported host CA store; set AAP_DEMO_TRUST_CA=false to use explicit CA")
    if shutil.which("certutil"):
        databases = [Path.home() / ".pki/nssdb", Path.home() / ".local/share/pki/nssdb"]
        databases.extend((Path.home() / ".mozilla/firefox").glob("*/"))
        for directory in databases:
            if (directory / "cert9.db").is_file():
                subprocess.run(["certutil", "-d", f"sql:{directory}", "-D" if remove else "-A", "-n", "aap-demo-grafana"]
                               + ([] if remove else ["-t", "C,,", "-i", str(root / "ca.crt")]), capture_output=True, check=False)


def deploy(root: Path, state: dict, key: str) -> None:
    domains = virsh("list", "--all", "--name").splitlines()
    retained_vm = DOMAIN in domains
    if DOMAIN not in domains:
        if state.get("provisioned"):
            raise RuntimeError("Recorded Grafana VM is missing; refusing to replace it automatically. Restore its managed VM or inspect the local state.")
        create_vm(root, state, run("ssh-keygen", "-y", "-f", key))
    check_domain(virsh("dumpxml", DOMAIN), state)
    if retained_vm and not state.get("provisioned"):
        print("Reconciling the owned Grafana SSH key after credential reset...", flush=True)
        stop_for_ssh_key_recovery()
        reconcile_guest_ssh_key(root, state, key)
    if virsh("domstate", DOMAIN) != "running": virsh("start", DOMAIN)
    virsh("autostart", DOMAIN)
    address = wait_for_ssh(root, state)
    guest = Guest(root, address, key)
    guest.ssh("sudo cloud-init status --wait >/dev/null")
    password = vault("get")
    if state.get("provisioned") and not password:
        raise RuntimeError("Grafana is provisioned but its encrypted Vault password is missing; it will not be reset automatically")
    if not password:
        password = base64.urlsafe_b64encode(os.urandom(32)).decode().rstrip("=")
        vault("set", password)
    with tempfile.NamedTemporaryFile(mode="w", prefix="grafana-password-", dir=root, delete=False) as temporary:
        temporary.write(password + "\n"); password_path = Path(temporary.name)
    password_path.chmod(0o600)
    try:
        guest.upload(password_path, "/home/admin/grafana-admin-password")
        guest.ssh("chmod 600 /home/admin/grafana-admin-password; sudo bash -s -- " + address + " /home/admin/grafana-admin-password", (HERE / "configure.sh").read_text(encoding="utf-8"))
    finally:
        password_path.unlink(missing_ok=True)
        del password
    certificate = guest.ssh("sudo cat /etc/grafana/aap-demo-ca/ca.crt")
    ca = root / "ca.crt"
    if ca.exists() and ca.read_text(encoding="utf-8").strip() != certificate:
        raise RuntimeError("Grafana CA identity changed; refusing automatic trust replacement")
    ca.write_text(certificate + "\n", encoding="utf-8"); ca.chmod(0o600)
    guest.ssh(
        "sudo systemctl is-active --quiet grafana-server; "
        f"sudo curl --fail --silent --cacert /etc/grafana/aap-demo-ca/ca.crt "
        f"--resolve grafana.demo.lab:3000:{address} https://grafana.demo.lab:3000/api/health >/dev/null"
    )
    trust_ca(root)
    state.update(url=f"https://{address}:3000", provisioned=True, os="Fedora 45")
    save_state(root, state)
    print(f"Grafana ready: {state['url']}\nVM: {DOMAIN} (outside CRC)\nUsername: aap-demo; password: encrypted Vault key {PASSWORD_KEY}\nDisable stops the VM and retains Grafana data.", flush=True)


def purge_data(root: Path, state: dict, key: str) -> None:
    check_domain(virsh("dumpxml", DOMAIN), state)
    # A zero reset rotates the Vault-held Fleet key before reaching this
    # retained VM. Reconcile only this verified VM's owned admin key offline
    # before attempting cleanup over SSH; the helper preserves its SELinux
    # label and does not relax host or guest network policy.
    print("Reconciling the owned Grafana SSH key after credential reset...", flush=True)
    stop_for_ssh_key_recovery()
    reconcile_guest_ssh_key(root, state, key)
    virsh("start", DOMAIN)
    address = wait_for_ssh(root, state)
    guest = Guest(root, address, key)
    guest.ssh("sudo cloud-init status --wait >/dev/null")
    # The path is fixed and owned by Grafana. This intentionally clears only
    # Grafana's database/session/plugin data while preserving the VM and disk.
    guest.ssh("sudo systemctl stop grafana-server; sudo find /var/lib/grafana -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +; sudo rm -rf -- /etc/grafana/provisioning /etc/grafana/aap-demo-ca /etc/grafana/grafana.ini /etc/grafana/.aap-demo-initialized")
    trust_ca(root, remove=True)
    for path in (root / "ca.crt", root / "known_hosts"):
        path.unlink(missing_ok=True)
    for key_name in ("url", "ip", "ssh_host_key", "os"):
        state.pop(key_name, None)
    state["provisioned"] = False
    save_state(root, state)
    print("Cleared owned Grafana data and local trust; retained the Grafana VM and OS disk for clean reprovisioning.", flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ssh-key")
    parser.add_argument("action", choices=("deploy", "stop", "preflight", "purge-data"))
    args = parser.parse_args(); os.umask(0o077)
    # A zero uninstall must remain idempotent on hosts that never installed
    # Grafana; do not require virtualization tools merely to report that fact.
    root = data_root()
    if args.action == "purge-data" and not root.exists():
        print("No managed Grafana VM state; nothing to clear")
        return
    preflight()
    if args.action == "preflight": print("Grafana VM prerequisites passed (no resources changed)"); return
    root.mkdir(parents=True, exist_ok=True, mode=0o700)
    with (root / "operation.lock").open("w") as lock:
        if fcntl is not None:
            try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError: raise RuntimeError("Another Grafana VM operation is running") from None
        path = root / "state.json"
        if path.exists():
            state = json.loads(path.read_text(encoding="utf-8"))
            if state.get("domain") != DOMAIN or str(uuid.UUID(state["uuid"])) != state["uuid"]: raise RuntimeError("Invalid Grafana ownership state")
        elif DOMAIN in virsh("list", "--all", "--name").splitlines(): raise RuntimeError("An unowned Grafana VM already exists; refusing to adopt it")
        elif args.action in ("stop", "purge-data"): print("No managed Grafana VM; nothing to change"); return
        else:
            identity = uuid.uuid4(); state = {"domain": DOMAIN, "uuid": str(identity), "mac": "52:54:00:" + ":".join(f"{byte:02x}" for byte in identity.bytes[-3:]), "provisioned": False}; save_state(root, state)
        if args.action == "stop":
            check_domain(virsh("dumpxml", DOMAIN), state)
            if virsh("domstate", DOMAIN) != "shut off": virsh("shutdown", DOMAIN)
            print("Grafana VM stop requested; Grafana data and OS disk are retained.", flush=True); return
        if not args.ssh_key: raise RuntimeError("A managed Fleet SSH key is required for this action")
        if args.action == "purge-data": purge_data(root, state, args.ssh_key)
        else: deploy(root, state, args.ssh_key)


if __name__ == "__main__":
    try: main()
    except (RuntimeError, ValueError, OSError, json.JSONDecodeError) as error:
        print(f"ERROR: {error}", file=sys.stderr); sys.exit(1)
