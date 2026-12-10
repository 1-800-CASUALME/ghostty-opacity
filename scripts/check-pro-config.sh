#!/bin/bash
# Checks the Polar ids in ProConfig+GhosttyOpacity.swift: UUIDs where Polar uses
# UUIDs, an https checkout link, and a sandbox link while sandbox is on.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/check-pro-config.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

swiftc -parse-as-library -module-cache-path "$WORK/ModuleCache" \
    "$ROOT/ProConfig+GhosttyOpacity.swift" \
    "$ROOT"/vendor/pro-kit/Sources/ProKit/*.swift \
    "$ROOT/scripts/check-pro-config.swift" \
    -o "$WORK/check-pro-config"
"$WORK/check-pro-config"
