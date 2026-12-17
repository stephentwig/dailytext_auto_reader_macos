"""Package a universal Daily Reader release and verify a copy from the mounted DMG."""

import hashlib
import os
from pathlib import Path
import plistlib
from subprocess import check_call, check_output
import sys
from tempfile import TemporaryDirectory

from dmgbuild import build_dmg
from ds_store import DSStore


ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
ICONS = {"Daily Reader.app": (155, 245), "Applications": (525, 245)}


def verify_build_paths(directory):
    """Reject build-machine paths in bundled files, including Apple UTF-16 metadata."""
    paths = (Path.home(), ROOT, BUILD)
    markers = {value.encode(encoding)
               for path in paths if path != Path("/")
               for value in (str(path), path.as_uri())
               for encoding in ("utf-8", "utf-16-le", "utf-16-be")}
    for file in directory.rglob("*"):
        if file.is_symlink() or not file.is_file():
            continue
        data = file.read_bytes()
        if any(marker in data for marker in markers):
            raise RuntimeError(f"Local build path found in {file.relative_to(directory)}")


def verify_bundle(bundle):
    check_call(["codesign", "--verify", "--deep", "--strict", bundle])
    contents = bundle / "Contents"
    info = plistlib.loads((contents / "Info.plist").read_bytes())
    binary = contents / "MacOS" / info["CFBundleExecutable"]
    archs = check_output(["lipo", "-archs", binary], text=True).split()
    if not {"arm64", "x86_64"}.issubset(archs):
        raise RuntimeError(f"Expected a universal binary for {bundle.name}")
    data = check_output(["codesign", "-d", "--entitlements", "-", "--xml", bundle])
    entitlements = plistlib.loads(data) if data else {}
    if entitlements.get("com.apple.security.get-task-allow"):
        raise RuntimeError(f"Release build allows debugging: {bundle.name}")
    if bundle.suffix == ".appex":
        for key in ("com.apple.security.app-sandbox", "com.apple.security.network.client"):
            if not entitlements.get(key):
                raise RuntimeError(f"Widget is missing {key}")


def verify_image(image, app, work):
    check_call(["hdiutil", "verify", image])
    copy = work / "Applications" / app.name
    attached = check_output(["hdiutil", "attach", "-readonly", "-nobrowse", "-noautoopen",
                             "-owners", "off", "-plist", image])
    volumes = plistlib.loads(attached)["system-entities"]
    mount = next(Path(v["mount-point"]) for v in volumes if "mount-point" in v)
    try:
        if os.readlink(mount / "Applications") != "/Applications":
            raise RuntimeError("Incorrect Applications shortcut")
        verify_build_paths(mount)
        with DSStore.open(str(mount / ".DS_Store"), "r") as store:
            if store["."]["icvp"]["backgroundType"] != 2 or not (mount / ".background.tiff").is_file():
                raise RuntimeError("Missing Finder background")
            for name, position in ICONS.items():
                if tuple(store[name]["Iloc"]) != position:
                    raise RuntimeError(f"Incorrect Finder icon position for {name}")
        check_call(["ditto", mount / app.name, copy])
    finally:
        check_call(["hdiutil", "detach", mount])
    check_call(["diff", "-qr", app, copy])
    verify_bundle(copy)
    verify_bundle(copy / "Contents/PlugIns/DailyTextWidget.appex")


def package(app):
    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    filename = f"Daily-Reader-{info['CFBundleShortVersionString']}.dmg"
    resources = app / "Contents/Resources"
    BUILD.mkdir(exist_ok=True)
    with TemporaryDirectory(dir=BUILD) as directory:
        work = Path(directory)
        check_call(["xcrun", "swift", ROOT / "Scripts/DMGBackground.swift",
                    resources / "Reading.png", work])
        image = work / filename
        build_dmg(str(image), "Daily Reader", settings={
            "format": "UDZO",
            "compression_level": 9,
            "files": [str(app)],
            "symlinks": {"Applications": "/Applications"},
            "icon": str(resources / "AppIcon.icns"),
            "background": str(work / "background.png"),
            "window_rect": ((200, 140), (680, 380)),
            "icon_locations": ICONS,
            "icon_size": 104,
            "text_size": 14,
        })
        verify_image(image, app, work)
        digest = hashlib.sha256(image.read_bytes()).hexdigest()
        image.replace(BUILD / filename)
        (BUILD / (filename + ".sha256")).write_text(f"{digest}  {filename}\n")
        print(f"Verified {BUILD / filename}")


if __name__ == "__main__":
    package(Path(sys.argv[1]).resolve())
