#!/bin/bash
# Create .env on a first run: say what it holds, ask for the settings, and
# write it from .env.example. Answers are read from stdin.
#
# With PROFILE and GIT_USER already in the environment (e.g. `curl ... |
# PROFILE=work GIT_USER=you bash`), nothing is asked; DEV_SETUP_REPO and
# OBSIDIAN_NOTES_REPO are taken from the environment too, if set.
set -euo pipefail
cd "$(dirname "$0")/.."

die() { echo "Error: $*" >&2; exit 1; }
ask() { local v=""; printf '%s ' "$1" >&2; read -r v || true; printf '%s' "$v"; }

[ ! -f .env ] || exit 0

if [ -n "${PROFILE:-}" ] && [ -n "${GIT_USER:-}" ]; then
	interactive=""
else
	interactive=1
	cat >&2 <<'EOF'

No .env yet; let's create it. Settings:
  PROFILE               (required) main or work: the Mac config, Flox env and Claude settings to use
  GIT_USER              (required) your GitHub username
  DEV_SETUP_REPO        (optional) private repo with your shell secrets and Claude config, cloned to ~/
  OBSIDIAN_NOTES_REPO   (optional) notes repo, cloned to ~/
  GIT_SSH_KEY, GIT_SSH_AGENT, FLOX_VERSION, NIX_CA_BUNDLE, ...
                        (optional) see .env.example; add them to .env later if needed

EOF
fi

PROFILE="${PROFILE:-$(ask 'PROFILE (main | work):')}"
case "$PROFILE" in main | work) ;; *) die "PROFILE must be main or work (got '$PROFILE')." ;; esac
GIT_USER="${GIT_USER:-$(ask 'GIT_USER (GitHub username):')}"
case "$GIT_USER" in '' | -* | *[!A-Za-z0-9-]*) die "GIT_USER must be a GitHub username (got '$GIT_USER')." ;; esac

DEV_SETUP_REPO="${DEV_SETUP_REPO:-}"
OBSIDIAN_NOTES_REPO="${OBSIDIAN_NOTES_REPO:-}"
if [ -n "$interactive" ]; then
	[ -n "$DEV_SETUP_REPO" ] || DEV_SETUP_REPO=$(ask "DEV_SETUP_REPO (e.g. git@github.com:$GIT_USER/dev_setup.git, Enter to skip):")
	[ -n "$OBSIDIAN_NOTES_REPO" ] || OBSIDIAN_NOTES_REPO=$(ask 'OBSIDIAN_NOTES_REPO (Enter to skip):')
fi
for repo in "$DEV_SETUP_REPO" "$OBSIDIAN_NOTES_REPO"; do
	case "$repo" in *[[:space:]\|\&\;\'\"\\]*) die "not a git URL: '$repo'." ;; esac
done

# Fill in .env.example; an optional repo replaces its commented-out example.
# Written to a temp file so a failure never leaves a half-written .env.
args=(-e "s|^GIT_USER=.*|GIT_USER=$GIT_USER|" -e "s|^PROFILE=.*|PROFILE=$PROFILE|")
[ -z "$DEV_SETUP_REPO" ] || args+=(-e "s|^# DEV_SETUP_REPO=.*|DEV_SETUP_REPO=$DEV_SETUP_REPO|")
[ -z "$OBSIDIAN_NOTES_REPO" ] || args+=(-e "s|^# OBSIDIAN_NOTES_REPO=.*|OBSIDIAN_NOTES_REPO=$OBSIDIAN_NOTES_REPO|")
sed "${args[@]}" .env.example >.env.tmp
mv .env.tmp .env
echo "Wrote .env (profile=$PROFILE). Edit it any time; make reads it on every run." >&2
