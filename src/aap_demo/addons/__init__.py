"""Addon registry: one table of every addon the new command can enable.

``fleet`` is native Python. Product demos run their bundled bash installers
(``kind == "legacy"``). Any other name is an error that points at the older
command. See ADR-040.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Dict, Literal, Optional, overload

from aap_demo.addons.base import Addon
from aap_demo.addons.fleet import FleetAddon
from aap_demo.addons.shell import BUNDLED_ADDON_DIRS, ShellAddon
from aap_demo.core.errors import AddonError

_FLEET = FleetAddon()

_REGISTRY: Dict[str, Addon] = {
    _FLEET.name: _FLEET,
    **{name: ShellAddon(name) for name in BUNDLED_ADDON_DIRS},
}

CAPABILITY_REGISTRY_VERSION = 1
_CAPABILITY_MODES = frozenset({"v2-native", "v2-legacy", "legacy-only"})


def capability_modes() -> Dict[str, str]:
    """Load the versioned command-surface contract shipped with the package."""
    path = Path(__file__).with_name("capability-registry.json")
    try:
        document = json.loads(path.read_text(encoding="utf-8"))
        modes = document["modes"]
    except (OSError, ValueError, KeyError, TypeError) as error:
        raise RuntimeError(f"invalid addon capability registry: {path}") from error
    if document.get("schema_version") != CAPABILITY_REGISTRY_VERSION or not isinstance(modes, dict):
        raise RuntimeError(f"invalid addon capability registry: {path}")
    result: Dict[str, str] = {}
    for mode, identifiers in modes.items():
        if mode not in _CAPABILITY_MODES or not isinstance(identifiers, list):
            raise RuntimeError(f"invalid addon capability registry: {path}")
        for name in identifiers:
            if not isinstance(name, str) or not name or name in result:
                raise RuntimeError(f"invalid addon capability registry: {path}")
            result[name] = mode
    return result


def capability_mode(name: str) -> str:
    """Return the command-surface mode for one known add-on."""
    try:
        return capability_modes()[name]
    except KeyError as error:
        raise AddonError(f"addon {name!r} is not in the capability registry") from error


#: How to run the bash command next to this one, for addons not ported yet.
OLDER_COMMAND_GUIDE = (
    "https://github.com/RedHatOfficial/aap-demo/blob/main/docs/guides/older-command.md"
)


def names() -> list:
    """Addons ``enable`` prints when no name is given."""
    return sorted(name for name, addon in _REGISTRY.items() if addon.public)


def needs_cluster(name: Optional[str]) -> bool:
    """True when enable/disable has to talk to the cluster before it starts."""
    addon = _REGISTRY.get(name) if name else None
    return bool(addon and addon.needs_cluster)


@overload
def get(name: Literal["fleet"]) -> FleetAddon: ...


@overload
def get(name: str) -> Addon: ...


def get(name: str) -> Addon:
    addon = _REGISTRY.get(name)
    if addon is not None:
        return addon
    mode = capability_modes().get(name)
    if mode == "legacy-only":
        raise AddonError(
            f"addon {name!r} is supported only by the older command",
            hint=(
                f"Run aap-demo-v1 enable {name}. To set that command up, see {OLDER_COMMAND_GUIDE}"
            ),
        )
    available = ", ".join(names())
    raise AddonError(
        f"unknown addon {name!r}; implemented addons: {available}",
        hint=(
            f"The older bash command still installs it: aap-demo-v1 enable {name}. "
            f"To set that command up, see {OLDER_COMMAND_GUIDE}"
        ),
    )


def registry() -> Dict[str, Addon]:
    """Every addon by name, public or not."""
    return dict(_REGISTRY)
