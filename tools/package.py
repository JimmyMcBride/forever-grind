#!/usr/bin/env python3
"""Build or verify the allowlisted, byte-reproducible Forever Grind archive."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from zipfile import ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
ADDON = "ForeverGrind"
RUNTIME = ["Util.lua", "Route.lua", "Kills.lua", "Session.lua", "Valuation.lua", "Pricing.lua", "Inventory.lua", "Advisor.lua",
           "Parsing.lua", "Collector.lua", "XPBar.lua", "UI.lua", "Report.lua", "Map.lua", "Ellesmere.lua", "Core.lua"]
FILES = [ADDON + ".toc", *RUNTIME, "Media/MapDot.tga", "Media/QuestTrack.tga", "Media/Icon.tga", "README.md",
         "docs/IN_GAME_TESTING.md", "docs/SUPPORT.md", "LICENSE", "CREDITS.md"]


def version(tag=None):
    toc = (ROOT / FILES[0]).read_text(encoding="utf-8").splitlines()
    if [s.strip() for s in toc if s.strip() and not s.startswith("#")] != RUNTIME:
        raise ValueError("Unexpected TOC load order")
    if sorted(p.name for p in ROOT.glob("*.lua")) != sorted(RUNTIME):
        raise ValueError("Root Lua files must exactly match the runtime allowlist")
    required = {
        "Title": "Forever Grind", "Interface": "16001",
        "IconTexture": r"Interface\AddOns\ForeverGrind\Media\Icon",
        "SavedVariables": "ForeverGrindDB", "SavedVariablesPerCharacter": "ForeverGrindCharacterDB",
    }
    for field, expected in required.items():
        prefix = f"## {field}:"
        if [s for s in toc if s.startswith(prefix)] != [f"{prefix} {expected}"]:
            raise ValueError(f"Invalid TOC {field}")
    versions = [s.removeprefix("## Version: ") for s in toc if s.startswith("## Version:")]
    if len(versions) != 1 or not re.fullmatch(r"\d+\.\d+\.\d+", versions[0]):
        raise ValueError("Invalid TOC version")
    value = versions[0]
    if tag is not None and tag != "v" + value:
        raise ValueError(f"Expected tag v{value}")
    if f'FG.version = "{value}"' not in (ROOT / "Util.lua").read_text().splitlines():
        raise ValueError("Version mismatch in Util.lua")
    if not (ROOT / "CHANGELOG.md").read_text(encoding="utf-8").startswith(f"# Changelog\n\n## {value} — "):
        raise ValueError("First changelog entry must describe the packaged version")
    return value


def wowup_manifest(path, version):
    """Describe the installable ZIP for WowUp's GitHub provider."""
    with ZipFile(path) as archive:
        toc = archive.read(f"{ADDON}/{ADDON}.toc").decode("utf-8").splitlines()
    if path.name != f"{ADDON}-{version}.zip":
        raise ValueError("Unexpected ZIP filename")
    expected = {"Title": "Forever Grind", "Version": version, "Interface": "16001"}
    fields = {}
    for key, value in expected.items():
        prefix = f"## {key}:"
        values = [line[len(prefix):].strip() for line in toc if line.startswith(prefix)]
        if values != [value]:
            raise ValueError(f"Invalid packaged {key}")
        fields[key] = values[0]
    release = {
        "name": fields["Title"], "version": fields["Version"], "filename": path.name,
        "nolib": False, "metadata": [{"flavor": "forever", "interface": int(fields["Interface"])}],
    }
    return (json.dumps({"releases": [release]}, indent=2) + "\n").encode("utf-8")


def build():
    buf = io.BytesIO()
    # Stored entries avoid compressor differences across operating systems.
    with ZipFile(buf, "w") as archive:
        for name in FILES:
            path = ROOT / name
            if not path.is_file() or path.resolve() != path or not path.stat().st_size:
                raise ValueError(f"Missing, linked, or empty file: {name}")
            entry = ZipInfo(f"{ADDON}/{name}", date_time=(1980, 1, 1, 0, 0, 0))
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, path.read_bytes())
    return buf.getvalue()


def smoke(path):
    with ZipFile(path) as archive, tempfile.TemporaryDirectory() as directory:
        if archive.namelist() != [f"{ADDON}/{name}" for name in FILES] or archive.testzip():
            raise ValueError("Invalid release layout or CRC")
        archive.extractall(directory)
        installed = Path(directory) / ADDON
        # Only the harness comes from the checkout. Load the runtime from the extracted ZIP.
        shutil.copytree(ROOT / "tests", installed / "tests")
        subprocess.run(["lua5.1", "tests/run.lua"], cwd=installed, check=True, stdout=subprocess.DEVNULL)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", help="Require this exact vX.Y.Z tag")
    parser.add_argument("--verify", type=Path, help="Compare a download with the checkout without replacing it")
    parser.add_argument("--smoke", action="store_true", help="Exercise the extracted addon with Lua 5.1")
    args = parser.parse_args()
    value = version(args.tag)
    name = f"{ADDON}-{value}.zip"
    output = args.verify or ROOT / "dist" / name
    expected = build()
    digest = hashlib.sha256(expected).hexdigest()
    checksum = f"{digest}  {name}\n".encode("ascii")
    sidecar = output.with_suffix(".zip.sha256")
    if not args.verify:
        output.parent.mkdir(exist_ok=True)
        output.write_bytes(expected)
        sidecar.write_bytes(checksum)
    if output.read_bytes() != build() or sidecar.read_bytes() != checksum:
        raise ValueError("Archive or checksum differs from a clean rebuild")
    metadata = output.with_name("release.json")
    manifest = wowup_manifest(output, value)
    if not args.verify:
        metadata.write_bytes(manifest)
    elif metadata.exists() and metadata.read_bytes() != manifest:
        raise ValueError("release.json differs from the packaged TOC")
    if args.smoke:
        smoke(output)
    print(f"Verified {len(FILES)} files in {output}")
    print(checksum.decode("ascii"), end="")


if __name__ == "__main__":
    main()
