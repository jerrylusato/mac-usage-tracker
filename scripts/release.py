#!/usr/bin/env python3
"""Validate version tags and describe immutable release packages."""
import argparse
import os
import xml.etree.ElementTree as ET
import hashlib
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def version():
    if (ROOT / "version.json").exists():
        data = json.loads((ROOT / "version.json").read_text())
        return "mac", data["version"], data["build"]
    text = (ROOT / "app/build.gradle.kts").read_text()
    name = re.search(r'versionName\s*=\s*"([^\"]+)"', text)
    code = re.search(r'versionCode\s*=\s*(\d+)', text)
    if not name or not code:
        raise ValueError("Cannot read Android version")
    return "phone", name.group(1), int(code.group(1))


def signed_appcast(output, manifest):
    filename = f"mac-usage-{manifest['version']}-universal.dmg"
    if len(manifest["files"]) != 1 or manifest["files"][0]["name"] != filename:
        raise ValueError("Expected the versioned universal DMG")
    signer, = (ROOT / ".build/artifacts").glob("*/Sparkle/bin/sign_update")
    secret = os.environ["SPARKLE_PRIVATE_KEY"].strip()
    if not secret:
        raise ValueError("Missing Sparkle private key")

    def sign(*args):
        return subprocess.check_output([signer, "--ed-key-file", "-", *args],
                                       input=secret + "\n", text=True).strip()

    dmg = output / filename
    signature = sign("-p", dmg)
    subprocess.run(["swift", ROOT / "scripts/verify-update.swift", dmg, signature], check=True)
    rss = ET.Element("rss", version="2.0", **{
        "xmlns:sparkle": "http://www.andymatuschak.org/xml-namespaces/sparkle"})
    channel = ET.SubElement(rss, "channel")
    ET.SubElement(channel, "title").text = "Mac Usage"
    ET.SubElement(channel, "sparkle:bundleIdentifier").text = "com.jeremiah.macusage"
    item = ET.SubElement(channel, "item")
    ET.SubElement(item, "title").text = "Mac Usage " + manifest["version"]
    ET.SubElement(item, "sparkle:version").text = str(manifest["build"])
    ET.SubElement(item, "sparkle:shortVersionString").text = manifest["version"]
    ET.SubElement(item, "sparkle:minimumSystemVersion").text = "13.0"
    ET.SubElement(item, "description", {"sparkle:descriptionFormat": "plain-text"}).text = manifest["notes"]
    prefix = "https://github.com/jerrylusato/mac-usage-tracker/releases/download/"
    ET.SubElement(item, "enclosure", {
        "url": prefix + manifest["tag"] + "/" + filename,
        "length": str(dmg.stat().st_size), "type": "application/octet-stream",
        "sparkle:edSignature": signature})
    feed = output / "appcast.xml"
    ET.ElementTree(rss).write(feed, encoding="utf-8", xml_declaration=True)
    sign(feed)
    sign("--verify", feed)
    return {"size": feed.stat().st_size, "sha256": hashlib.sha256(feed.read_bytes()).hexdigest()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag")
    parser.add_argument("--signing", choices=["ad-hoc", "developer-id"])
    parser.add_argument("--validate-only", action="store_true")
    parser.add_argument("files", nargs="*")
    args = parser.parse_args()
    app, name, build = version()
    args.tag = args.tag or "v" + name
    if not re.fullmatch(r"\d+\.\d+\.\d+", name) or args.tag != "v" + name:
        parser.error("Release tag must match the configured version: v" + name)
    if not isinstance(build, int) or build < 1:
        parser.error("Build number must be a positive integer")
    heading = f"## {name} (build {build})"
    sections = (ROOT / "CHANGELOG.md").read_text().split("\n## ")
    if len(sections) < 2 or "## " + sections[1].splitlines()[0] != heading:
        parser.error("First changelog heading must be " + heading)
    notes = sections[1].partition("\n")[2].strip()
    if not notes or len(notes) > 1024:
        parser.error("Provide 1-1024 characters of plain text release notes")
    if args.validate_only:
        print(f"Validated {app} {name} (build {build})")
        return
    if not args.files:
        parser.error("At least one release package is required")
    if app == "mac" and not args.signing:
        parser.error("Mac packages require an explicit signing status")
    output = ROOT / "dist"
    output.mkdir(exist_ok=True)
    files = []
    for item in args.files:
        path = Path(item).resolve()
        if path.parent != output or not path.is_file() or path.stat().st_size == 0:
            parser.error("Packages must be nonempty files directly inside dist/")
        files.append({"name": path.name, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                      "size": path.stat().st_size})
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    manifest = {"app": app, "version": name, "build": build, "tag": args.tag,
                "commit": commit, "files": files, "notes": notes}
    if app == "mac":
        manifest["appcast"] = signed_appcast(output, manifest)
        manifest.update(signing=args.signing, notarized=args.signing == "developer-id")
    (output / "release-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    (output / "SHA256SUMS").write_text("".join(f'{item["sha256"]}  {item["name"]}\n' for item in files))
    print(f"Packaged {app} {name} from {commit}")


if __name__ == "__main__":
    main()
