#!/bin/bash
# Render the dotfiles with real chezmoi, for both profiles, into a temp home.
# Skips scripts and externals, so nothing is installed or downloaded.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
command -v chezmoi >/dev/null 2>&1 || { echo "chezmoi not installed" >&2; exit 1; }
tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-templates.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT

die() { echo "FAIL templates: $*" >&2; exit 1; }

for profile in main work; do
	export HOME="$tmp/$profile"
	mkdir -p "$HOME/dev_setup/pi"
	echo "http://ollama.test:11434" >"$HOME/dev_setup/pi/ollama_url"
	cm() {
		chezmoi --source "$repo/dot" --working-tree "$repo" --destination "$HOME" \
			--config "$repo/configs/chezmoi/$profile.toml" \
			--persistent-state "$tmp/$profile.db" --cache "$tmp/cache" "$@"
	}

	cm apply --force --exclude=scripts,externals
	for f in "$repo"/dot/run_*.tmpl; do
		cm execute-template <"$f" >"$tmp/script" || die "$profile: can't render $f"
		bash -n "$tmp/script" || die "$profile: bad script $f"
	done

	email=$(sed -n 's/^ *email = "\(.*\)"/\1/p' "$repo/configs/chezmoi/$profile.toml")
	[ "$(git config -f "$HOME/.gitconfig" user.email)" = "$email" ] || die "$profile: wrong git email"
	grep -q "^source \$DEV_DIR/zsh_$profile\$" "$HOME/.zshrc" || die "$profile: wrong zsh file"
	python3 -m json.tool "$HOME/.config/zed/settings.json" >/dev/null || die "$profile: bad Zed settings"
	if [ "$profile" = main ]; then
		python3 -m json.tool "$HOME/.pi/agent/models.json" >/dev/null || die "$profile: bad models.json"
	else
		[ ! -e "$HOME/.pi/agent/models.json" ] || die "$profile: should not get models.json"
	fi
	for f in .zshrc .zprofile .zshenv; do zsh -n "$HOME/$f" || die "$profile: syntax error in $f"; done
	# A login shell must start cleanly, with or without Homebrew.
	err=$(ZDOTDIR="$HOME" zsh -lc : 2>&1) || true
	[ -z "$err" ] || die "$profile: login shell printed: $err"
	echo "ok   templates: $profile"
done
