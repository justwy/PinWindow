#!/bin/bash
# Render icon/PinWindow.svg into icon/PinWindow.icns. Needs rsvg-convert (brew install librsvg).
set -euo pipefail
cd "$(dirname "$0")"

SET="$(mktemp -d)/PinWindow.iconset"
mkdir -p "$SET"
for size in 16 32 128 256 512; do
    rsvg-convert -w "$size" -h "$size" PinWindow.svg -o "$SET/icon_${size}x${size}.png"
    rsvg-convert -w "$((size * 2))" -h "$((size * 2))" PinWindow.svg -o "$SET/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$SET" -o PinWindow.icns
echo "Wrote icon/PinWindow.icns"
