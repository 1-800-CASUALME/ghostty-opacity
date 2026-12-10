#!/bin/bash
# Builds "Ghostty Opacity.app" from main.swift.
#
#   ./build.sh                build, sign with a persistent local certificate,
#                             install to ~/Applications
#   ./build.sh --dest DIR     put the app in DIR instead of ~/Applications
#   ./build.sh --adhoc        sign ad hoc and leave the keychain alone
#                             (what the Homebrew formula and CI use)
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Ghostty Opacity"
BIN_NAME="ghostty-opacity"
DEST_DIR="$HOME/Applications"
SIGN_MODE="local"

usage() { awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; }

while [ $# -gt 0 ]; do
    case "$1" in
        --dest)
            [ $# -ge 2 ] || { echo "--dest needs a directory" >&2; exit 64; }
            DEST_DIR="$2"; shift 2 ;;
        --adhoc) SIGN_MODE="adhoc"; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 64 ;;
    esac
done

if ! command -v swiftc >/dev/null 2>&1; then
    echo "swiftc not found. Install the Xcode Command Line Tools: xcode-select --install" >&2
    exit 1
fi

# Build in a scratch folder and move the finished app into place at the end,
# so a failed build never leaves you without the app you already had.
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/ghostty-opacity.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
BUNDLE="$STAGE/$APP_NAME.app"

echo "Building $APP_NAME..."

mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"
cp "$SRC_DIR/Info.plist" "$BUNDLE/Contents/Info.plist"
cp "$SRC_DIR/Resources/AppIcon.icns" "$BUNDLE/Contents/Resources/AppIcon.icns"

# ProKit (the supporter licence screen) is vendored with git subtree, so a release
# tarball carries it. It has no resource bundle and compiles straight into the app.
PROKIT_DIR="$SRC_DIR/vendor/pro-kit/Sources/ProKit"
if [ ! -d "$PROKIT_DIR" ]; then
    echo "Missing $PROKIT_DIR. Check out the whole repository, vendor folder included." >&2
    exit 1
fi

# Target the same floor as LSMinimumSystemVersion, not the macOS doing the build.
swiftc -O -parse-as-library \
    -target "$(uname -m)-apple-macos13.0" \
    -module-cache-path "$STAGE/ModuleCache" \
    "$SRC_DIR/main.swift" \
    "$SRC_DIR/ProConfig+GhosttyOpacity.swift" \
    "$PROKIT_DIR"/*.swift \
    -o "$BUNDLE/Contents/MacOS/$BIN_NAME"

if [ "$SIGN_MODE" = "adhoc" ]; then
    codesign --force --sign - "$BUNDLE"
else
    # Sign with a local self-signed identity (not ad hoc "-"). Ad hoc
    # signatures are pinned to the binary's content hash, so every rebuild
    # looks like a new app to TCC and silently drops the Accessibility grant.
    # Signing with a persistent certificate keeps the designated requirement
    # (and therefore the Accessibility grant) stable across rebuilds.
    CERT_NAME="Ghostty Opacity Local Signing"
    KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"
    if ! security find-certificate -c "$CERT_NAME" "$KEYCHAIN" >/dev/null 2>&1; then
        echo "Creating local code-signing certificate ($CERT_NAME)..."
        CERT_DIR="$STAGE/cert"
        mkdir -p "$CERT_DIR"
        openssl req -x509 -newkey rsa:2048 -keyout "$CERT_DIR/key.pem" -out "$CERT_DIR/cert.pem" -days 7300 -nodes \
            -subj "/CN=$CERT_NAME" \
            -addext "keyUsage=critical,digitalSignature" \
            -addext "extendedKeyUsage=critical,codeSigning" >/dev/null 2>&1
        openssl pkcs12 -export -out "$CERT_DIR/bundle.p12" -inkey "$CERT_DIR/key.pem" -in "$CERT_DIR/cert.pem" \
            -name "$CERT_NAME" -passout pass:temp1234 >/dev/null 2>&1
        security import "$CERT_DIR/bundle.p12" -k "$KEYCHAIN" \
            -P temp1234 -T /usr/bin/codesign -A >/dev/null 2>&1
    fi
    codesign --force --sign "$CERT_NAME" "$BUNDLE"
fi

APP_PATH="$DEST_DIR/$APP_NAME.app"
# Note a copy already running from this path, to restart it on the new build.
RUNNING_PIDS="$(pgrep -f "^$APP_PATH/Contents/MacOS/" || true)"

mkdir -p "$DEST_DIR"
rm -rf "$APP_PATH"
mv "$BUNDLE" "$DEST_DIR/"

echo "Built and installed: $APP_PATH"

if [ -n "$RUNNING_PIDS" ]; then
    echo "Restarting the running copy..."
    kill $RUNNING_PIDS 2>/dev/null || true
    for _ in $(seq 25); do kill -0 $RUNNING_PIDS 2>/dev/null || break; sleep 0.2; done
    open "$APP_PATH"
fi
