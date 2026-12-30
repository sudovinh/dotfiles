#!/bin/bash
# Set up ~/.claude from this repo and dev_setup: settings, MCP servers, CLAUDE.md,
# agents/commands/skills links, skill packages, and skill CLIs. Safe to re-run.
# Run by `make claude`; make passes PROFILE and DEV_SETUP_REPO from .env.
set -u

PROFILE=${PROFILE:-main}
DEV_SETUP_REPO=${DEV_SETUP_REPO:-}
CLAUDE_DIR=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
DEV=${DEV_SETUP_CLAUDE_DIR:-$HOME/dev_setup/claude}

# Skill packages installed with the skills CLI (copied into ~/.claude/skills).
# obra/superpowers is not here: it's the Claude Code plugin superpowers@claude-plugins-official.
SKILL_PACKAGES="DietrichGebert/ponytail q-qp-p/pstack kunchenguid/no-mistakes vercel-labs/skills agavra/tuicr campfireshuffle/rex-teams latent-spaces/brag"
# Personal profile only; removed on work. Add new ones' skill dirs to MAIN_ONLY_SKILL_DIRS.
SKILL_PACKAGES_MAIN="nutlope/hallmark meta/astryx lucasmarkes/hairline heydamir/unslop"
MAIN_ONLY_SKILL_DIRS="hallmark astryx hairline-create hairline-adopt unslop"

STAMP="$CLAUDE_DIR/.skills-refreshed-$PROFILE"
LOCK="$HOME/.agents/.skill-lock.json"
LOG=$(mktemp "${TMPDIR:-/tmp}/claude-setup.XXXXXX")
trap 'rm -f "$LOG"' EXIT

have() { command -v "$1" >/dev/null 2>&1; }
# Refreshed in the last day?
fresh() { [ -n "$(find "$1" -mmin -1440 2>/dev/null)" ]; }
# The skills CLI is non-interactive only when it thinks an agent runs it.
skills() { CLAUDECODE=1 npx -y skills@latest "$@" >"$LOG" 2>&1; }
warn_log() { echo "Warning: $1:"; tail -5 "$LOG" | sed 's/^/    /'; }

has_dev_setup() { [ -n "$DEV_SETUP_REPO" ] && [ -d "$DEV" ]; }

# settings.json: the profile's file wins, except permissions and plugins, which keep
# what sessions added. Written as a real file and copied back, so dev_setup stays current.
sync_settings() {
	local src="$DEV/claude_settings_local_$PROFILE.json" live="$CLAUDE_DIR/settings.json"
	if [ ! -f "$src" ]; then
		echo "Warning: $src not found, skipping settings sync."
	elif [ -f "$live" ] && [ ! -L "$live" ] && have jq; then
		echo "Merging Claude settings from $src..."
		jq -s '.[0] as $p | .[1] as $l | $p
			| .permissions.allow = (($p.permissions.allow // []) + ($l.permissions.allow // []) | unique)
			| .permissions.deny = (($p.permissions.deny // []) + ($l.permissions.deny // []) | unique)
			| .permissions.additionalDirectories = (($p.permissions.additionalDirectories // []) + ($l.permissions.additionalDirectories // []) | unique)
			| .enabledPlugins = (($p.enabledPlugins // {}) + ($l.enabledPlugins // {}))' \
			"$src" "$live" >"$live.tmp" && mv "$live.tmp" "$live" && cp "$live" "$src"
	else
		echo "Copying Claude settings from $src..."
		rm -f "$live" && cp "$src" "$live"
	fi
	rm -f "$CLAUDE_DIR/settings.local.json"
}

# ~/.claude.json mcpServers = the profile's list (a JSON file that may have // comments).
sync_mcp() {
	local src="$DEV/claude_mcp_$PROFILE.json" cfg="$HOME/.claude.json" servers
	[ -f "$src" ] && [ -f "$cfg" ] && have jq || return 0
	# A file of only comments (or bad JSON) means no servers.
	servers=$(sed 's|^[[:space:]]*//.*||' "$src" | jq -c '.mcpServers // {}' 2>/dev/null) || servers=
	[ -n "$servers" ] || servers='{}'
	echo "Setting MCP servers from $src..."
	jq --argjson s "$servers" '.mcpServers = $s' "$cfg" >"$cfg.tmp" && mv "$cfg.tmp" "$cfg"
}

# CLAUDE.md = claude_memory.md + claude_memory_<profile>.md.
write_memory() {
	local base="$DEV/claude_memory.md" overlay="$DEV/claude_memory_$PROFILE.md"
	[ -f "$base" ] || return 0
	echo "Writing CLAUDE.md from $base + profile overlay..."
	rm -f "$CLAUDE_DIR/CLAUDE.md"
	[ -f "$overlay" ] || overlay=/dev/null
	cat "$base" "$overlay" >"$CLAUDE_DIR/CLAUDE.md"
}

# Link every <kind>/*.md (or skill dir) from dev_setup into ~/.claude/<kind>.
link_files() {
	local kind=$1 dir f
	mkdir -p "$CLAUDE_DIR/$kind"
	if [ "$kind" = skills ]; then
		find "$CLAUDE_DIR/skills" -maxdepth 1 -type l -delete
	else
		rm -f "$CLAUDE_DIR/$kind/"*.md
	fi
	for dir in "$DEV/$kind" "$DEV/${kind}_$PROFILE"; do
		[ -d "$dir" ] || continue
		if [ "$kind" = skills ]; then
			for f in "$dir"/*/; do
				[ -d "$f" ] && ln -sfn "${f%/}" "$CLAUDE_DIR/skills/$(basename "$f")"
			done
		else
			for f in "$dir"/*.md; do
				[ -f "$f" ] && ln -sf "$f" "$CLAUDE_DIR/$kind/$(basename "$f")"
			done
		fi
	done
}

# REA skill: personal profile only (its MCP entry is in claude_mcp_main.json).
# Its setup exits nonzero over optional advice, so check for the skill dir instead.
rea_skill() {
	local dir="$CLAUDE_DIR/skills/reverse-engineer-anything"
	if [ "$PROFILE" != main ]; then
		rm -rf "$dir"
	elif [ -d "$dir" ] && fresh "$STAMP"; then
		:
	elif have npx; then
		echo "Refreshing REA skill..."
		npx -y rea-agents@latest setup --skill-client claude_code --yes --json >/dev/null 2>&1
		[ -d "$dir" ] && echo "REA skill installed." || echo "Warning: REA skill missing after refresh (offline?)."
	fi
}

# Add packages missing from the skills lock file; update all at most once a day.
skill_packages() {
	local pkgs=$SKILL_PACKAGES pkg d failed=0
	have npx || { echo "Warning: npx not found, skipping skill packages."; return 0; }
	if [ "$PROFILE" = main ]; then
		pkgs="$pkgs $SKILL_PACKAGES_MAIN"
	else
		for d in $MAIN_ONLY_SKILL_DIRS; do
			grep -q "\"$d\":" "$LOCK" 2>/dev/null && skills remove -g -y -q "$d"
			rm -rf "$CLAUDE_DIR/skills/$d"
		done
	fi
	for pkg in $pkgs; do
		grep -qi "\"source\": *\"$pkg\"" "$LOCK" 2>/dev/null && continue
		echo "Installing skills from $pkg..."
		skills add "$pkg" -g -y -a claude-code -s '*' || { warn_log "skills add $pkg failed"; failed=1; }
	done
	fresh "$STAMP" && return 0
	echo "Updating installed skills..."
	skills update -g -y --discover || { warn_log "skills update failed"; failed=1; }
	# A failure retries next run.
	[ $failed = 0 ] && touch "$STAMP"
}

# rexpad (pkgs/rexpad.nix) ships its skill in the binary.
rexpad_skill() {
	local bin
	bin=$(command -v rexpad || echo /run/current-system/sw/bin/rexpad)
	if [ -x "$bin" ]; then
		"$bin" skill install >/dev/null && echo "rexpad skill installed." || echo "Warning: rexpad skill install failed."
	else
		echo "rexpad not installed, skipping its skill."
	fi
}

# The no-mistakes skill needs its Go CLI (not the npm package of that name).
no_mistakes_cli() {
	mkdir -p "$HOME/.local/bin"
	"$HOME/.local/bin/no-mistakes" axi --help >/dev/null 2>&1 && return 0
	rm -f "$HOME/.local/bin/no-mistakes"
	curl -fsSL https://raw.githubusercontent.com/kunchenguid/no-mistakes/main/docs/install.sh |
		NO_MISTAKES_LINK_DIR="$HOME/.local/bin" sh &&
		echo "no-mistakes CLI installed." || echo "Warning: no-mistakes CLI install failed."
}

# Beads helpers on PATH, used by /new-task (bd-setup, bdr).
link_bd_helpers() {
	has_dev_setup || return 0
	mkdir -p "$HOME/.local/bin"
	ln -sf "$DEV/hooks/bdr" "$HOME/.local/bin/bdr"
	ln -sf "$DEV/hooks/bd-setup.sh" "$HOME/.local/bin/bd-setup"
}

echo "Setting up Claude Code ($PROFILE)..."
mkdir -p "$CLAUDE_DIR"
if has_dev_setup; then
	sync_settings
	sync_mcp
	write_memory
else
	echo "dev_setup not available, skipping Claude settings sync."
fi
link_files agents
link_files commands
link_files skills
rea_skill
skill_packages
rexpad_skill
no_mistakes_cli
link_bd_helpers
echo "Claude config setup complete."
