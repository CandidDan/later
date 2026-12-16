#!/usr/bin/env bash
# Validate the built product, not the checkout. Accept only an unsigned archive.
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: bash verify-release-packaging.sh /path/to/Later.xcarchive" >&2
  exit 2
fi

python3 - "$1" <<'PY'
from pathlib import Path
import plistlib
import struct
import sys

app = Path(sys.argv[1]) / "Products" / "Applications" / "Later.app"

def require(condition, message):
    if not condition:
        raise ValueError(message)

try:
    with (app / "Info.plist").open("rb") as stream:
        info = plistlib.load(stream)
    icon = info.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {})
    require(icon.get("CFBundleIconName") == "AppIcon", "compiled primary icon is not AppIcon")
    require("AppIcon60x60" in icon.get("CFBundleIconFiles", []), "phone icon is not declared")
    png = (app / "AppIcon60x60@2x.png").read_bytes()
    require(png.startswith(b"\x89PNG\r\n\x1a\n"), "compiled phone icon is not a PNG")
    chunk = 8
    # Xcode's PNG optimizer can put an Apple CgBI chunk before the ordinary IHDR.
    if png[chunk + 4:chunk + 8] == b"CgBI":
        chunk += struct.unpack_from(">I", png, chunk)[0] + 12
    require(png[chunk:chunk + 8] == b"\x00\x00\x00\x0dIHDR"
            and struct.unpack_from(">II", png, chunk + 8) == (120, 120), "compiled phone icon is not 120px")
    metadata = (app / "Metadata.appintents" / "extract.actionsdata").read_bytes()
    require(b"PlayLaterIntent" in metadata, "compiled Play Later intent is missing")
    require(b"Play audio from your saved articles." in metadata, "processed intent description is missing")
    require(b"Listen to audio already prepared on this iPhone." not in metadata, "rejected intent description present")
    require(not any(app.rglob("_CodeSignature")), "archive contains signed app resources")
except (OSError, ValueError, struct.error, plistlib.InvalidFileException) as exc:
    sys.exit(f"release-packaging: {exc}")

print("release-packaging: unsigned archive carries AppIcon, the 120px phone icon and the processed Play Later description")
PY
