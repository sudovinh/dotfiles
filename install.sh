#!/usr/bin/env bash
# Set up a fresh macOS or Linux machine from these dotfiles. Safe to re-run.
#
#   curl -fsSL https://raw.githubusercontent.com/sudovinh/dotfiles/main/install.sh | bash
#
# Skip the prompts by setting PROFILE (main | work) and GIT_USER first:
#   curl -fsSL .../install.sh | PROFILE=work GIT_USER=sudovinh bash
set -euo pipefail

REPO_HTTPS="https://github.com/sudovinh/dotfiles.git"
REPO_SSH="git@github.com:sudovinh/dotfiles.git"
DIR="$HOME/.local/share/chezmoi"

say() { printf '\n==> %s\n' "$*"; }
die() { echo "Error: $*" >&2; exit 1; }
has_tty() { { : </dev/tty; } 2>/dev/null; }

wait_for_xcode() {
	xcode-select -p >/dev/null 2>&1 && return
	say "Installing Xcode Command Line Tools (finish the dialog that pops up)..."
	xcode-select --install >/dev/null 2>&1 || die "xcode-select --install failed. Run it yourself, then re-run this script."
	local i
	for i in $(seq 1 180); do
		xcode-select -p >/dev/null 2>&1 && return
		[ $((i % 6)) -eq 0 ] && echo "Still waiting for Command Line Tools ($((i / 6)) min)..."
		sleep 10
	done
	die "Command Line Tools still not installed after 30 min. Finish the install, then re-run."
}

# Everything runs inside main, so bash reads the whole script before running any of it.
main() {
	# 1. Prerequisites: git and make.
	case "$(uname -s)" in
	Darwin) wait_for_xcode ;;
	Linux)
		if ! command -v git >/dev/null 2>&1 && command -v apt-get >/dev/null 2>&1; then
			say "Installing git..."
			sudo apt-get update
			sudo apt-get install -y git
		fi
		;;
	*) die "Unsupported OS: $(uname -s)" ;;
	esac

	# 2. Clone, or pull if already cloned.
	if [ -d "$DIR/.git" ]; then
		say "Updating $DIR..."
		git -C "$DIR" pull --ff-only </dev/null || echo "Pull failed; continuing with the local copy." >&2
	else
		say "Cloning dotfiles to $DIR..."
		mkdir -p "$(dirname "$DIR")"
		git clone "$REPO_HTTPS" "$DIR" </dev/null
		# Later pushes and private repos go over SSH.
		git -C "$DIR" remote set-url origin "$REPO_SSH"
	fi
	cd "$DIR"

	# 3. .env (scripts/setup-env.sh asks unless PROFILE and GIT_USER are set).
	if [ ! -f .env ]; then
		if [ -n "${PROFILE:-}" ] && [ -n "${GIT_USER:-}" ]; then
			./scripts/setup-env.sh </dev/null
		else
			has_tty || die "No terminal to prompt on. Set PROFILE and GIT_USER, e.g. curl ... | PROFILE=main GIT_USER=you bash"
			./scripts/setup-env.sh </dev/tty
		fi
	fi

	# 4. Hand off to make, with the terminal as stdin so its prompts work.
	say "Running setup..."
	local cmd=(make "$@")
	[ "$(uname -s)" = Linux ] && cmd=(./bootstrap.sh "$@")
	if has_tty; then exec "${cmd[@]}" </dev/tty; else exec "${cmd[@]}"; fi
}

main "$@"
