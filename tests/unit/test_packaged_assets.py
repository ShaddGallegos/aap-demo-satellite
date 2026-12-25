"""Keep wheel-bundled YAML synchronized with the Bash command's templates."""

from __future__ import annotations

from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]


def test_development_dependencies_pin_a_python_39_compatible_build_frontend() -> None:
    project = (ROOT / "pyproject.toml").read_text(encoding="utf-8")

    assert '"build==1.4.4"' in project


@pytest.mark.parametrize(
    ("packaged_dir", "canonical_dir"),
    [
        ("src/aap_demo/data/crs", "config/crs"),
        ("src/aap_demo/data/manifests", "config/manifests"),
        ("src/aap_demo/data/olm", "config/olm"),
    ],
)
def test_packaged_yaml_is_a_verbatim_copy_of_its_canonical_template(
    packaged_dir: str, canonical_dir: str
) -> None:
    """The Python wheel and Bash command must submit identical templates."""
    for packaged in sorted((ROOT / packaged_dir).glob("*.yaml")):
        canonical = ROOT / canonical_dir / packaged.name
        assert canonical.is_file(), f"missing canonical template for {packaged.relative_to(ROOT)}"
        assert packaged.read_text(encoding="utf-8") == canonical.read_text(encoding="utf-8")
