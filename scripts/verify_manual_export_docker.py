"""Run the documented manual exports against temporary, path-backed images.

Run on the host with Python and Docker or podman: python3 scripts/verify_manual_export_docker.py.
Python is a test dependency only; the documented export commands use the container engine alone.
"""

import base64
import json
import os
from pathlib import Path
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parent.parent
PNG = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/"
    "x8AAwMCAO+aD1sAAAAASUVORK5CYII="
)


def write_records(path, records):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(json.dumps(record) for record in records) + "\n")


def main():
    # Keep the recorded path under /tmp, as a harness records it, even on macOS,
    # where it resolves to /private/tmp: the export mounts that real path at /tmp.
    with tempfile.TemporaryDirectory(prefix="manual-export-", dir="/tmp") as directory:
        base = Path(directory)
        checkout = (base / "checkout").resolve()
        checkout.mkdir()
        subprocess.run(["git", "init", "-q", str(checkout)], check=True)
        image = base / "assets" / "screenshot.png"
        image.parent.mkdir()
        image.write_bytes(PNG)
        home = base / "home"
        write_records(
            home / ".codex/sessions/codex-image.jsonl",
            [
                {"type": "session_meta", "payload": {"id": "codex-image", "cwd": str(checkout)}},
                {"type": "event_msg", "payload": {
                    "type": "user_message", "message": "Review this screenshot",
                    "local_images": [str(image)],
                }},
            ],
        )
        write_records(
            home / ".copilot/session-state/copilot-image/events.jsonl",
            [
                {"type": "session.start", "timestamp": "2026-01-01T12:00:00Z", "data": {
                    "sessionId": "copilot-image", "context": {"cwd": str(checkout)},
                }},
                {"type": "user.message", "timestamp": "2026-01-01T12:00:01Z", "data": {
                    "content": "Review this screenshot", "attachments": [{
                        "type": "image/png", "path": str(image),
                        "displayName": "screenshot.png",
                    }],
                }},
            ],
        )
        # Build from the real source, while exporting in an isolated checkout.
        (checkout / "scripts").symlink_to(ROOT / "scripts", target_is_directory=True)
        real_home = Path.home()
        env = {
            **os.environ,
            # podman finds its machine connection and rootless storage under the XDG
            # directories of the real home; keep them when HOME moves to the fixture.
            "XDG_CONFIG_HOME": os.environ.get("XDG_CONFIG_HOME", str(real_home / ".config")),
            "XDG_DATA_HOME": os.environ.get("XDG_DATA_HOME", str(real_home / ".local/share")),
            "HOME": str(home),
            "DOCKER_CONFIG": os.environ.get("DOCKER_CONFIG", str(real_home / ".docker")),
            "BUILDX_CONFIG": str(base / "buildx"),
        }
        env.pop("CODEX_HOME", None)
        env.pop("COPILOT_HOME", None)
        for harness in ("codex", "copilot"):
            skill = ROOT / f".agents/skills/extract-{harness}-session-logs/SKILL.md"
            command = skill.read_text().split("```bash\n", 1)[1].split("```", 1)[0]
            command = command.replace("$ARGUMENTS", "")
            subprocess.run(["bash", "-eu", "-c", command], cwd=checkout, env=env, check=True)
            outputs = list(checkout.glob(f"{harness}_session_log_raw_*.json"))
            assert len(outputs) == 1, outputs
            envelope = json.loads(outputs[0].read_text())
            images = [image for event in envelope["events"] for image in event.get("images", [])]
            assert len(images) == 1, images
            assert base64.b64decode(images[0].get("data", "")) == PNG, images
            assert not images[0].get("unavailable"), images
            print(f"ok {harness}: external temporary PNG preserved byte-for-byte")


if __name__ == "__main__":
    main()
