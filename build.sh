#!/bin/bash
set -e
cd "$(dirname "$0")"

APP="PinWindow.app"
BINARY="$APP/Contents/MacOS/PinWindow"
SOURCE="pin.swift"
PLIST="Info.plist"
ICON="icon/PinWindow.icns"

# A self-signed certificate keeps the code signing requirement the same across builds,
# so macOS keeps the Screen Recording and Accessibility grants. Create one with
# `./build.sh setup-cert`. Without -v, because security hides an untrusted self-signed
# certificate when -v is set.
IDENTITY_NAME="${PINWINDOW_SIGN_IDENTITY:-Local Self-Signed Code Signing}"

if [ "${1:-}" = "setup-cert" ]; then
    exec scripts/setup-signing-cert.sh "$IDENTITY_NAME"
fi

# Prints the hash of the first valid identity with that name. A hash stays unambiguous
# when an expired and a renewed certificate share a name.
find_identity_hash() {
    security find-identity -p codesigning ${PINWINDOW_KEYCHAIN:+"$PINWINDOW_KEYCHAIN"} |
        grep -F "\"$IDENTITY_NAME\"" | grep -Ev "CERT_EXPIRED|CERT_REVOKED" | awk '{print $2}' | head -1
}

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

stale() {
    [ ! -f "$BINARY" ] || [ "$SOURCE" -nt "$BINARY" ] || [ "$PLIST" -nt "$BINARY" ] ||
        { [ -f "$ICON" ] && [ "$ICON" -nt "$BINARY" ]; }
}

IDENTITY_HASH="$(find_identity_hash)"

# True when the bundle is not signed with the certificate that build.sh would use now,
# for example after the certificate appears following an ad hoc build.
needs_sign() {
    [ -n "$IDENTITY_HASH" ] && ! codesign -d -r- "$APP" 2>&1 | grep -qi "H\"$IDENTITY_HASH\""
}

BUILT=false
if stale; then
    if [ "$SOURCE" -nt "$BINARY" ] || [ ! -f "$BINARY" ]; then
        echo "Compiling..."
        swiftc "$SOURCE" \
            -o "$BINARY" \
            -framework Cocoa \
            -framework Carbon \
            -framework ScreenCaptureKit \
            -framework AVFoundation \
            -framework ApplicationServices
    fi

    cp "$PLIST" "$APP/Contents/Info.plist"
    [ -f "$ICON" ] && cp "$ICON" "$APP/Contents/Resources/PinWindow.icns"
    BUILT=true
fi

if $BUILT || needs_sign; then
    echo "Signing..."
    if [ -n "$IDENTITY_HASH" ]; then
        codesign --force --sign "$IDENTITY_HASH" ${PINWINDOW_KEYCHAIN:+--keychain "$PINWINDOW_KEYCHAIN"} "$APP"
        echo "Signed with \"$IDENTITY_NAME\"."
    else
        echo "Warning: no valid \"$IDENTITY_NAME\" certificate in the keychain. Signing ad hoc."
        echo "Warning: macOS asks for Screen Recording and Accessibility again after every build."
        echo "Warning: run ./build.sh setup-cert to create the certificate (see doc/create-signing-certificate.md)."
        codesign --force --sign - "$APP"
    fi
    echo "Build complete."
else
    echo "No changes, skipping compile."
fi

if [ "${1:-}" = "install" ]; then
    DEST="/Applications/PinWindow.app"
    echo "Installing to $DEST..."
    pkill -x PinWindow 2>/dev/null || true
    sleep 0.5
    ditto "$APP" "$DEST"
    touch "$DEST"
    codesign --verify "$DEST"
    open "$DEST"
    exit 0
fi

# If run with other arguments, pass them through to the binary
if [ $# -gt 0 ]; then
    "$BINARY" "$@"
else
    echo "Restarting PinWindow..."
    pkill -x PinWindow 2>/dev/null || true
    sleep 0.5
    open "$APP"
fi
