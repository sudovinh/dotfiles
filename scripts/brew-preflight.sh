#!/bin/bash
# Catch what makes `brew bundle` fail mid-switch, before sudo and the long activation.
#   1. Full Xcode older than Homebrew's minimum for this macOS: every formula install fails.
#   2. Apps installed by hand that a cask now owns: adopt them so the cask can take over.
# Usage: brew-preflight.sh <Brewfile>
set -euo pipefail

brewfile="${1:?usage: brew-preflight.sh <Brewfile>}"
[ "$(uname -s)" = Darwin ] || exit 0

# 1. Xcode. Homebrew's minimum tracks the macOS major from macOS 26 on (26 -> 26.0, 27 -> 27.0).
xcode="${XCODE_APP:-/Applications/Xcode.app}"
if [ -d "$xcode" ]; then
	os=$(sw_vers -productVersion | cut -d. -f1)
	have=$(defaults read "$xcode/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null | cut -d. -f1)
	case "$os" in 1[0-4]) need="" ;; 15) need=16 ;; *) need=$os ;; esac
	if [ -n "$need" ] && [ -n "$have" ] && [ "$have" -lt "$need" ]; then
		echo "Error: Xcode $have is too old for macOS $os; Homebrew needs Xcode $need+ and will fail every formula." >&2
		echo "  Update Xcode from the App Store, or delete $xcode if you only need the Command Line Tools." >&2
		exit 1
	fi
fi

# 2. Adopt hand-installed apps. Skipped on a first run, before nix-homebrew installs brew.
brew="${BREW_BIN:-/opt/homebrew/bin/brew}"
[ -x "$brew" ] || exit 0
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1

installed=" $("$brew" list --cask 2>/dev/null | tr '\n' ' ') "
missing=()
while read -r cask; do
	[[ "$installed" == *" ${cask##*/} "* ]] || missing+=("$cask")
done < <(sed -n 's/^cask "\([^"]*\)".*/\1/p' "$brewfile")
[ ${#missing[@]} -gt 0 ] || exit 0

# Print "cask<TAB>App.app" for each missing cask's app artifacts.
"$brew" info --json=v2 --cask "${missing[@]}" 2>/dev/null | python3 -I -c '
import json, sys
for c in json.load(sys.stdin)["casks"]:
    for a in c.get("artifacts", []):
        for app in a.get("app", []):
            if isinstance(app, str):
                print(c["full_token"] + "\t" + app.rsplit("/", 1)[-1])
' | while IFS=$'\t' read -r cask app; do
	[ -d "${APPS_DIR:-/Applications}/$app" ] || continue
	echo "Adopting hand-installed ${APPS_DIR:-/Applications}/$app into cask $cask..."
	"$brew" install --cask --adopt "$cask" ||
		echo "Warning: couldn't adopt $app; delete it or the switch will fail on $cask." >&2
done
