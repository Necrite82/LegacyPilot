#!/usr/bin/env python3
"""Upload a built LegacyPilot.zip to CurseForge through the author upload API.

Usage: upload_curseforge.py <version> <zip> <notes.md> [--dry-run]

Needs CF_API_TOKEN (author token) in the environment and the project ID either
as "## X-Curse-Project-ID:" in LegacyPilot.toc or as CF_PROJECT_ID.
"""

import argparse
import json
import os
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
TOC = ROOT / "LegacyPilot.toc"
FOREVER_GAME_VERSION = 17053  # WoW Forever 1.60.1
API = "https://wow.curseforge.com/api"
OPTIONAL_ADDONS = ("tomtom",)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("version")
    parser.add_argument("archive")
    parser.add_argument("notes")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", args.version):
        raise SystemExit("Expected a version like 1.2.3.")
    fields = dict(re.findall(r"^## ([^:]+):[ \t]*(.+)$", TOC.read_text(encoding="utf-8"), re.MULTILINE))
    if fields.get("Version", "").strip() != args.version:
        raise SystemExit("The version must match the TOC.")
    project = (fields.get("X-Curse-Project-ID") or os.environ.get("CF_PROJECT_ID", "")).strip()
    if not re.fullmatch(r"[1-9][0-9]*", project):
        raise SystemExit("Set X-Curse-Project-ID in the TOC or the CF_PROJECT_ID repository variable.")

    archive, notes = Path(args.archive), Path(args.notes)
    if not archive.is_file() or not notes.is_file():
        raise SystemExit(f"Missing {archive} or {notes}.")

    metadata = {
        "displayName": f"LegacyPilot {args.version}",
        "releaseType": "release",
        "gameVersions": [FOREVER_GAME_VERSION],
        "changelog": notes.read_text(encoding="utf-8"),
        "changelogType": "markdown",
        "relations": {"projects": [{"slug": s, "type": "optionalDependency"} for s in OPTIONAL_ADDONS]},
    }
    if args.dry_run:
        print(f"Would upload {archive.name} to project {project} for WoW Forever ({FOREVER_GAME_VERSION}).")
        return

    token = os.environ.get("CF_API_TOKEN")
    if not token:
        raise SystemExit("CF_API_TOKEN is not set.")
    # token goes in through stdin, so it never shows up in the process list
    result = subprocess.run(
        ["curl", "-q", "--silent", "--show-error", "--fail-with-body", "--connect-timeout", "30",
         "--max-time", "600", "--header", "@-", "--form-string", f"metadata={json.dumps(metadata)}",
         "--form", f"file=@{archive};type=application/zip", f"{API}/projects/{project}/upload-file"],
        input=f"X-Api-Token: {token}\n", capture_output=True, text=True,
    )
    if result.returncode:
        raise SystemExit(f"CurseForge upload failed: {result.stdout.strip() or result.stderr.strip()}")
    try:
        file_id = json.loads(result.stdout)["id"]
    except (ValueError, KeyError, TypeError):
        raise SystemExit("CurseForge returned no file ID. Check the author dashboard before retrying.") from None
    print(f"CurseForge accepted {archive.name} as file {file_id} for project {project}.")


if __name__ == "__main__":
    main()
