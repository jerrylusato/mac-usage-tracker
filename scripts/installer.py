"""Build and check the Finder layout of the Mac Usage disk image."""

import argparse
import subprocess
from pathlib import Path

from dmgbuild import build_dmg
from ds_store import DSStore
from mac_alias import Alias

# Finder stores a fixed origin. Center the window on a 1512 × 982 point desktop.
WINDOW = ((456, 301), (600, 380))
ICONS = {"Mac Usage.app": (154, 168), "Applications": (446, 168)}
ICON_SIZE = 112
LABEL_SIZE = 14


def build(output: Path) -> None:
    build_dmg(
        str(output),
        "Mac Usage",
        settings={
            "format": "UDZO",
            "files": ["dist/Mac Usage.app"],
            "symlinks": {"Applications": "/Applications"},
            "icon": "Artwork/Usage.icns",
            "background": ".build/installer/Installer.png",
            "window_rect": WINDOW,
            "icon_locations": ICONS,
            "icon_size": ICON_SIZE,
            "text_size": LABEL_SIZE,
        },
    )


def verify_background(volume: Path, view: dict) -> None:
    if view["backgroundType"] != 2 or not view.get("backgroundImageAlias"):
        raise ValueError("Missing installer background reference")
    alias = Alias.from_bytes(view["backgroundImageAlias"])
    if alias.target.filename != ".background.tiff" or alias.volume.name != "Mac Usage":
        raise ValueError("Background must refer to the artwork on the installer volume")
    details = subprocess.run(
        ["/usr/bin/tiffutil", "-info", volume / ".background.tiff"],
        check=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    ).stdout
    width, height = WINDOW[1]
    for scale in (1, 2):
        if f"Image Width: {width * scale} Image Length: {height * scale}" not in details:
            raise ValueError(f"Missing {scale}x installer artwork")


def verify(volume: Path) -> None:
    with DSStore.open(str(volume / ".DS_Store"), "r") as store:
        root = store["."]
        window = root["bwsp"]
        view = root["icvp"]
        if root["icvl"] != (b"type", b"icnv") or window["ShowToolbar"] or window["ShowSidebar"]:
            raise ValueError("Expected an icon view without Finder toolbars or sidebar")
        bounds = str(WINDOW).replace("(", "{").replace(")", "}")
        if window["WindowBounds"] != bounds:
            raise ValueError("Unexpected installer window bounds")
        verify_background(volume, view)
        if view["iconSize"] != ICON_SIZE or view["textSize"] != LABEL_SIZE:
            raise ValueError("Unexpected Finder icon or label size")
        for name, position in ICONS.items():
            if store[name]["Iloc"] != position:
                raise ValueError(f"Incorrect position for {name}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("build", "verify"))
    parser.add_argument("path", type=Path, help="Output DMG or mounted volume")
    args = parser.parse_args()
    if args.action == "build":
        build(args.path)
    else:
        verify(args.path)
