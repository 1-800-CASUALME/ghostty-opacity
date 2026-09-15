#!/bin/bash
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Ghostty Opacity"
BIN_NAME="GhosttyOpacity"
INSTALL_DIR="$HOME/Applications"
APP_BUNDLE="$INSTALL_DIR/$APP_NAME.app"

echo "Building $APP_NAME..."

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
cp "$SRC_DIR/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

swiftc -O -parse-as-library "$SRC_DIR/main.swift" -o "$APP_BUNDLE/Contents/MacOS/$BIN_NAME"

# Sign with a local self-signed identity (not ad-hoc "-"). Ad-hoc signatures
# are pinned to the binary's content hash, so every rebuild looks like a new
# app to TCC and silently drops the Accessibility grant. Signing with a
# persistent certificate keeps the designated requirement (and therefore the
# Accessibility grant) stable across rebuilds.
CERT_NAME="Ghostty Opacity Local Signing"
if ! security find-certificate -c "$CERT_NAME" "$HOME/Library/Keychains/login.keychain-db" >/dev/null 2>&1; then
    echo "Creating local code-signing certificate ($CERT_NAME)..."
    CERT_DIR=$(mktemp -d)
    openssl req -x509 -newkey rsa:2048 -keyout "$CERT_DIR/key.pem" -out "$CERT_DIR/cert.pem" -days 7300 -nodes \
        -subj "/CN=$CERT_NAME" \
        -addext "keyUsage=critical,digitalSignature" \
        -addext "extendedKeyUsage=critical,codeSigning" >/dev/null 2>&1
    openssl pkcs12 -export -out "$CERT_DIR/bundle.p12" -inkey "$CERT_DIR/key.pem" -in "$CERT_DIR/cert.pem" \
        -name "$CERT_NAME" -passout pass:temp1234 >/dev/null 2>&1
    security import "$CERT_DIR/bundle.p12" -k "$HOME/Library/Keychains/login.keychain-db" \
        -P temp1234 -T /usr/bin/codesign -A >/dev/null 2>&1
    rm -rf "$CERT_DIR"
fi

codesign --force --deep --sign "$CERT_NAME" "$APP_BUNDLE"

echo "Built and installed: $APP_BUNDLE"
