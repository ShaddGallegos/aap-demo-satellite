#!/usr/bin/env bash
# Configure a local, self-contained Grafana OSS service.  The one-time
# password arrives in a mode-0600 file, never in a shell argument or log.
set -euo pipefail
umask 077

ip="$1"
password_file="$2"
test -r "$password_file" || {
  echo 'ERROR: Grafana password file is unavailable' >&2
  exit 1
}

install -d -m 0755 /etc/yum.repos.d /var/lib/grafana/dashboards
install -d -m 0755 /etc/grafana/provisioning/{alerting,dashboards,datasources,notifiers,plugins}
rpm --import https://rpm.grafana.com/gpg.key
cat >/etc/yum.repos.d/grafana.repo <<'REPO'
[grafana]
name=Grafana OSS
baseurl=https://rpm.grafana.com
repo_gpgcheck=1
enabled=1
gpgcheck=1
sslverify=1
gpgkey=https://rpm.grafana.com/gpg.key
REPO
dnf -y install grafana curl

install -d -o root -g grafana -m 0750 /etc/grafana/aap-demo-ca
if ! test -s /etc/grafana/aap-demo-ca/ca.crt; then
  openssl req -x509 -newkey rsa:3072 -nodes -days 3650 \
    -subj '/CN=aap-demo Grafana local CA' \
    -addext 'basicConstraints=critical,CA:TRUE,pathlen:0' \
    -addext 'keyUsage=critical,keyCertSign,cRLSign' \
    -keyout /etc/grafana/aap-demo-ca/ca.key -out /etc/grafana/aap-demo-ca/ca.crt 2>/dev/null
fi
if ! test -s /etc/grafana/aap-demo-ca/https.crt \
  || ! openssl x509 -in /etc/grafana/aap-demo-ca/https.crt -noout -checkip "$ip" >/dev/null \
  || ! openssl x509 -in /etc/grafana/aap-demo-ca/https.crt -noout -checkend 604800 >/dev/null; then
  openssl req -new -newkey rsa:3072 -nodes -subj '/CN=grafana.demo.lab' \
    -keyout /etc/grafana/aap-demo-ca/https.key -out /etc/grafana/aap-demo-ca/https.csr 2>/dev/null
  printf 'subjectAltName=IP:%s,DNS:grafana.demo.lab\nbasicConstraints=critical,CA:FALSE\nextendedKeyUsage=serverAuth\nkeyUsage=critical,digitalSignature,keyEncipherment\n' "$ip" \
    >/etc/grafana/aap-demo-ca/https.ext
  openssl x509 -req -days 365 -in /etc/grafana/aap-demo-ca/https.csr \
    -CA /etc/grafana/aap-demo-ca/ca.crt -CAkey /etc/grafana/aap-demo-ca/ca.key -CAcreateserial \
    -extfile /etc/grafana/aap-demo-ca/https.ext -out /etc/grafana/aap-demo-ca/https.crt 2>/dev/null
  rm -f /etc/grafana/aap-demo-ca/https.csr /etc/grafana/aap-demo-ca/https.ext
fi
chmod 0640 /etc/grafana/aap-demo-ca/https.crt
chmod 0640 /etc/grafana/aap-demo-ca/ca.crt
chmod 0640 /etc/grafana/aap-demo-ca/{ca.key,https.key}
chown -R root:grafana /etc/grafana/aap-demo-ca

if ! test -f /etc/grafana/.aap-demo-initialized; then
  password="$(<"$password_file")"
  test -n "$password" || {
    echo 'ERROR: Grafana password is empty' >&2
    exit 1
  }
  cat >/etc/grafana/grafana.ini <<EOF
[server]
protocol = https
http_addr = 0.0.0.0
http_port = 3000
cert_file = /etc/grafana/aap-demo-ca/https.crt
cert_key = /etc/grafana/aap-demo-ca/https.key
[security]
admin_user = aap-demo
admin_password = $password
disable_initial_admin_creation = false
cookie_secure = true
[users]
allow_sign_up = false
default_theme = light
[analytics]
reporting_enabled = false
check_for_updates = false
[log]
mode = console
level = warn
EOF
  unset password
  chown root:grafana /etc/grafana/grafana.ini
  chmod 0640 /etc/grafana/grafana.ini
  touch /etc/grafana/.aap-demo-initialized
  chmod 0600 /etc/grafana/.aap-demo-initialized
fi
rm -f -- "$password_file"

cat >/etc/grafana/provisioning/dashboards/aap-demo.yaml <<'YAML'
apiVersion: 1
providers:
  - name: aap-demo
    orgId: 1
    folder: aap-demo
    type: file
    disableDeletion: true
    editable: false
    options:
      path: /var/lib/grafana/dashboards
YAML
chown root:grafana /etc/grafana/provisioning/dashboards/aap-demo.yaml
chmod 0640 /etc/grafana/provisioning/dashboards/aap-demo.yaml
cat >/var/lib/grafana/dashboards/aap-demo-observability.json <<'JSON'
{"annotations":{"list":[]},"editable":false,"panels":[{"type":"text","title":"AAP Demo observability","gridPos":{"h":8,"w":24,"x":0,"y":0},"options":{"mode":"markdown","content":"# Local Grafana is ready\n\n`aap-demo create --lightwell --sno` reconciles this retained local Grafana VM before it builds the Lightwell Single-node OpenShift foundation. No telemetry data source is configured automatically. Add an approved Prometheus, Loki, or other source before relying on a visualization. The AAP Demo dashboard continues to show its own live, redacted local inventory."}}],"schemaVersion":41,"style":"light","tags":["aap-demo","local-observability","lightwell","sno"],"title":"AAP Demo observability","version":2}
JSON
chown -R grafana:grafana /var/lib/grafana/dashboards
chmod 0644 /var/lib/grafana/dashboards/aap-demo-observability.json

if systemctl is-active --quiet firewalld; then
  # The VM lives only on the existing libvirt default NAT network. Do not
  # expose its local dashboard to every network merely to make host access work.
  grafana_source='192.168.122.0/24'
  grafana_rule="rule family=\"ipv4\" source address=\"${grafana_source}\" port port=\"3000\" protocol=\"tcp\" accept"
  firewall-cmd --permanent --remove-port=3000/tcp >/dev/null || true
  firewall-cmd --remove-port=3000/tcp >/dev/null || true
  firewall-cmd --permanent --query-rich-rule="$grafana_rule" >/dev/null \
    || firewall-cmd --permanent --add-rich-rule="$grafana_rule" >/dev/null
  firewall-cmd --query-rich-rule="$grafana_rule" >/dev/null \
    || firewall-cmd --add-rich-rule="$grafana_rule" >/dev/null
fi
# A zero reset stops Grafana while removing its data. Clear only its retained
# unit failure counter before idempotently starting the freshly configured unit.
systemctl reset-failed grafana-server
systemctl enable --now grafana-server >/dev/null
grafana_ready=false
for _grafana_ready_attempt in $(seq 1 45); do
  if curl --fail --silent --show-error --cacert /etc/grafana/aap-demo-ca/ca.crt \
    --resolve "grafana.demo.lab:3000:${ip}" \
    https://grafana.demo.lab:3000/api/health >/dev/null 2>&1; then
    grafana_ready=true
    break
  fi
  sleep 2
done
if [ "$grafana_ready" != true ]; then
  echo 'ERROR: Grafana did not pass its local HTTPS health check within 90 seconds' >&2
  exit 1
fi
