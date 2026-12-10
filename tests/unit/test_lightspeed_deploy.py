"""Regression checks for cold-start Lightspeed rollout behavior."""

from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]


def test_lightspeed_cold_start_timeout_allows_the_local_chatbot_image_pull() -> None:
    script = (ROOT / "addons/lightspeed/deploy.sh").read_text(encoding="utf-8")
    documentation = (ROOT / "addons/lightspeed/README.md").read_text(encoding="utf-8")

    assert 'ROLLOUT_TIMEOUT="${LIGHTSPEED_ROLLOUT_TIMEOUT:-1200s}"' in script
    assert "LIGHTSPEED_ROLLOUT_TIMEOUT` | `1200s`" in documentation
