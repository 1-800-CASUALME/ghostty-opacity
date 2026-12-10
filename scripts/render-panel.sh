#!/bin/bash
# Renders docs/panel-dark.png and docs/panel-light.png from the app's own
# SettingsView (see scripts/render-panel.swift). Not a screenshot.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/render-panel.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# The app's own entry point would clash with the renderer's, so drop its @main.
sed 's/^@main$//' "$ROOT/main.swift" > "$WORK/app.swift"
swiftc -parse-as-library -module-cache-path "$WORK/ModuleCache" \
    "$WORK/app.swift" "$ROOT/ProConfig+GhosttyOpacity.swift" "$ROOT"/vendor/pro-kit/Sources/ProKit/*.swift \
    "$ROOT/scripts/render-panel.swift" -o "$WORK/render-panel"
"$WORK/render-panel" "$ROOT/docs"
