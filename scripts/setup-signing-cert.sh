#!/bin/bash
# Create a self-signed code signing certificate and import it into the login keychain.
# build.sh signs with it, so macOS keeps the Screen Recording and Accessibility grants
# across builds. Usage: scripts/setup-signing-cert.sh [certificate name]
set -euo pipefail

NAME="${1:-Local Self-Signed Code Signing}"
KEYCHAIN="${PINWINDOW_KEYCHAIN:-$HOME/Library/Keychains/login.keychain-db}"
# The system openssl makes a file that `security import` accepts. A Homebrew openssl can make one it refuses.
OPENSSL=/usr/bin/openssl

# An expired or revoked certificate with the same name does not count, so it cannot block a renewal.
if security find-identity -p codesigning "$KEYCHAIN" | grep -F "\"$NAME\"" | grep -Evq "CERT_EXPIRED|CERT_REVOKED"; then
    echo "A valid \"$NAME\" certificate is already in the keychain. Nothing to do."
    exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
PASSWORD="$(uuidgen)"

cat > "$WORK/openssl.cnf" <<CONF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CONF

"$OPENSSL" req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$WORK/openssl.cnf" \
    -keyout "$WORK/key.pem" -out "$WORK/cert.pem"
"$OPENSSL" pkcs12 -export -inkey "$WORK/key.pem" -in "$WORK/cert.pem" -name "$NAME" \
    -out "$WORK/identity.p12" -passout "pass:$PASSWORD"
security import "$WORK/identity.p12" -k "$KEYCHAIN" -P "$PASSWORD" -T /usr/bin/codesign -x

echo "Created \"$NAME\" in $KEYCHAIN. It is valid for 3650 days."
echo "The first build can ask whether codesign may use the key. Choose Always Allow."
