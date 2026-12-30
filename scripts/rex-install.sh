#!/bin/bash
# Install Rex (Superlogical) on macOS from the stable "latest" DMG.
# Skips if Rex.app exists; Sparkle inside the app handles updates.
set -euo pipefail

url="https://blob.superlogical.com/download/rex-app/stable/latest.dmg"
app="/Applications/Rex.app"

[ "$(uname -s)" = Darwin ] || { echo "rex-install: macOS only, skipping."; exit 0; }
[ -d "$app" ] && { echo "Rex already installed."; exit 0; }

tmp="$(mktemp -d)"
trap 'hdiutil detach -quiet "$tmp/mnt" 2>/dev/null || true; rm -rf "$tmp"' EXIT

echo "Downloading Rex..."
curl -fsSL -o "$tmp/rex.dmg" "$url"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$tmp/mnt" "$tmp/rex.dmg"
ditto "$tmp/mnt/Rex.app" "$app"
codesign --verify --deep --strict "$app" || { rm -rf "$app"; echo "rex-install: signature check failed." >&2; exit 1; }
echo "Rex installed to $app."
