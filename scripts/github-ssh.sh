#!/bin/bash
# SSH access to GIT_USER's GitHub repos. Reads GIT_USER, GIT_SSH_KEY and
# GIT_SSH_AGENT from the environment (make exports .env).
#
#   setup  With GIT_SSH_KEY set, route git@github.com:GIT_USER/* through an SSH
#          host, github-GIT_USER, that offers only that key; without it, remove
#          the routing. Problems are warnings, so setup can go on.
#   check  Exit 0 if SSH logs in to GitHub as GIT_USER; else explain on stderr.
#
# GIT_SSH_KEY:   a key file (private, or public when an agent holds the key), or
#                an op:// reference to a public key in 1Password.
# GIT_SSH_AGENT: "1password" for 1Password's SSH agent, or an agent socket path.
#                Unset: no agent, only the key file.
set -uo pipefail

user="${GIT_USER:?GIT_USER not set}"
key="${GIT_SSH_KEY:-}"
agent="${GIT_SSH_AGENT:-}"
host_file="$HOME/.ssh/config.d/github-$user"
# Included by ~/.gitconfig (dot/dot_gitconfig.tmpl).
gitconfig="$HOME/.config/dotfiles/gitconfig"

warn() { echo "Warning: $*" >&2; }
host() { if [ -n "$key" ]; then echo "github-$user"; else echo github.com; fi; }

setup() {
	if [ -z "$key" ]; then
		rm -f "$host_file" "$gitconfig"
		return 0
	fi

	case "$agent" in
	1password)
		if [ "$(uname -s)" = Darwin ]; then
			agent="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
		else
			agent="$HOME/.1password/agent.sock"
		fi
		;;
	*) agent="${agent/#\~/$HOME}" ;;
	esac

	mkdir -p "$HOME/.ssh/config.d" "$(dirname "$gitconfig")"
	chmod 700 "$HOME/.ssh"

	# A public key from 1Password; the agent holds the private half.
	case "$key" in
	op://*)
		local pub="$HOME/.ssh/github-$user.pub"
		if command -v op >/dev/null 2>&1 && op read "$key" >"$pub.new" 2>/dev/null && [ -s "$pub.new" ]; then
			mv "$pub.new" "$pub"
		else
			rm -f "$pub.new"
			warn "couldn't read $key with the 1Password CLI (is 1Password installed and signed in, with CLI integration on?)."
			[ -f "$pub" ] || return 0
			warn "using the copy from last time, $pub."
		fi
		key="$pub"
		;;
	*) key="${key/#\~/$HOME}" ;;
	esac
	if [ ! -f "$key" ]; then
		warn "GIT_SSH_KEY file $key not found; put the SSH key for GitHub user '$user' there, or fix GIT_SSH_KEY in .env."
		return 0
	fi

	{
		echo "# Written by make setup-git-ssh from GIT_SSH_KEY in .env."
		echo "Host github-$user"
		echo "    HostName github.com"
		echo "    User git"
		echo "    IdentityFile \"$key\""
		echo "    IdentitiesOnly yes"
		if [ -n "$agent" ]; then
			echo "    IdentityAgent \"$agent\""
		else
			echo "    IdentityAgent none"
			echo "    # Apple's ssh keeps the key's passphrase in the keychain; other builds skip it."
			echo "    IgnoreUnknown UseKeychain"
			echo "    UseKeychain yes"
		fi
	} >"$host_file"

	# ssh uses the first match, so the Include goes at the top; the rest is kept.
	local cfg="$HOME/.ssh/config" inc='Include ~/.ssh/config.d/*'
	if ! grep -qxF "$inc" "$cfg" 2>/dev/null; then
		{ echo "$inc"; cat "$cfg" 2>/dev/null || true; } >"$cfg.new"
		cat "$cfg.new" >"$cfg" && rm -f "$cfg.new" && chmod 600 "$cfg"
	fi

	printf '[url "git@github-%s:%s/"]\n\tinsteadOf = git@github.com:%s/\n' "$user" "$user" "$user" >"$gitconfig"
	echo "GitHub SSH for $user uses $key${agent:+ via the agent at $agent}."
}

check() {
	local out
	# GitHub greets a good key with "Hi <user>!" (and exits 1).
	out=$(ssh -T -o StrictHostKeyChecking=accept-new "git@$(host)" </dev/null 2>&1)
	case "$out" in *"Hi $user!"*) return 0 ;; esac
	{
		echo "SSH to GitHub does not log in as '$user', so private repos can't be cloned yet."
		echo "  ssh said: ${out:-(nothing)}"
		echo "  Fix: get the SSH key for '$user' onto this machine and set GIT_SSH_KEY in .env:"
		echo "    a key file:    GIT_SSH_KEY=~/.ssh/<key>"
		echo "    1Password:     GIT_SSH_AGENT=1password and GIT_SSH_KEY=op://<vault>/<item>/public key"
		echo "                   (1Password signed in, Settings > Developer: SSH agent and CLI integration on)"
		echo "  then run make again."
	} >&2
	return 1
}

case "${1:-}" in
setup) setup ;;
check) check ;;
host) host ;;
*) echo "Usage: $0 setup|check|host" >&2; exit 2 ;;
esac
