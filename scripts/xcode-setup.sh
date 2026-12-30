#!/bin/bash
# Finish setting up the full Xcode for app development. Safe to re-run; skips done steps.
#   1. Point xcode-select at Xcode (not the Command Line Tools).
#   2. Accept the license and install the first-launch packages.
#   3. Download the iOS simulator runtime that matches Xcode's SDK.
# Runs as root from nix-darwin activation; simulator work runs as <user>.
# Usage: xcode-setup.sh <user>
set -uo pipefail

user="${1:?usage: xcode-setup.sh <user>}"
[ "$(uname -s)" = Darwin ] || exit 0

xcode="${XCODE_APP:-/Applications/Xcode.app}"
if [ ! -d "$xcode" ]; then
	echo "xcode-setup: $xcode not found (App Store not signed in?); skipping." >&2
	exit 0
fi

as_user() { if [ "$(id -u)" = 0 ]; then sudo -u "$user" "$@"; else "$@"; fi; }

dev="$xcode/Contents/Developer"
if [ "$(xcode-select -p 2>/dev/null)" != "$dev" ]; then
	echo "xcode-setup: selecting $dev"
	xcode-select -s "$dev"
fi

xcodebuild -license check >/dev/null 2>&1 || {
	echo "xcode-setup: accepting the Xcode license"
	xcodebuild -license accept
}

xcodebuild -checkFirstLaunchStatus >/dev/null 2>&1 || {
	echo "xcode-setup: installing Xcode first-launch packages"
	xcodebuild -runFirstLaunch
}

sdk=$(xcrun --sdk iphonesimulator --show-sdk-version 2>/dev/null)
if [ -n "$sdk" ] && ! as_user xcrun simctl list runtimes 2>/dev/null | grep -q "^iOS $sdk "; then
	echo "xcode-setup: downloading the iOS $sdk simulator (several GB)..."
	as_user xcodebuild -downloadPlatform iOS ||
		echo "warning: iOS simulator download failed; rerun: xcodebuild -downloadPlatform iOS" >&2
fi
exit 0
