# make claude (scripts/claude-setup.sh): settings, MCP servers, memory, links, skills.

# dev_setup with a claude dir; stubs for the tools the target calls.
claude_setup() {
	need jq
	write_env "${1:-work}" "DEV_SETUP_REPO=git@github.com:me/dev_setup.git"
	DEV="$HOME/dev_setup/claude"
	mkdir -p "$DEV" "$HOME/.claude"
	stub rexpad
}

test_claude_settings_merge_keeps_live_permissions() {
	claude_setup
	echo '{"model":"opus","permissions":{"allow":["Bash(ls)"],"deny":["Bash(rm)"]},"enabledPlugins":{"a":true}}' \
		>"$DEV/claude_settings_local_work.json"
	echo '{"model":"haiku","permissions":{"allow":["Bash(git)","Bash(ls)"],"additionalDirectories":["/x"]},"enabledPlugins":{"b":true}}' \
		>"$HOME/.claude/settings.json"
	touch "$HOME/.claude/settings.local.json"
	run mk setup-claude-config
	assert_ok
	# The profile wins on everything but permissions and plugins, which are unioned.
	assert_eq '{"enabledPlugins":{"a":true,"b":true},"model":"opus","permissions":{"additionalDirectories":["/x"],"allow":["Bash(git)","Bash(ls)"],"deny":["Bash(rm)"]}}' \
		"$(jq -cS . "$HOME/.claude/settings.json")"
	# The merge is written back to dev_setup, and settings.json stays a real file.
	cmp -s "$HOME/.claude/settings.json" "$DEV/claude_settings_local_work.json" || fail "profile settings not updated"
	[ ! -L "$HOME/.claude/settings.json" ] || fail "settings.json should not be a symlink"
	assert_no_file "$HOME/.claude/settings.local.json"
}

test_claude_settings_copied_when_no_live_file() {
	claude_setup
	echo '{"model":"opus"}' >"$DEV/claude_settings_local_work.json"
	run mk setup-claude-config
	assert_ok
	cmp -s "$HOME/.claude/settings.json" "$DEV/claude_settings_local_work.json" || fail "settings not copied"
}

test_claude_skips_settings_without_dev_setup() {
	need jq
	stub rexpad
	run mk setup-claude-config
	assert_ok
	assert_out "dev_setup not available"
	assert_no_file "$HOME/.claude/settings.json"
}

test_claude_mcp_servers_come_from_profile() {
	claude_setup
	echo '{"numStartups":5,"mcpServers":{"old":{"command":"x"}}}' >"$HOME/.claude.json"
	cat >"$DEV/claude_mcp_work.json" <<'EOF'
// MCP servers for work
{
  "mcpServers": {
    // indented comment
    "new": {"command": "y"}
  }
}
EOF
	run mk setup-claude-config
	assert_ok
	assert_eq '{"mcpServers":{"new":{"command":"y"}},"numStartups":5}' "$(jq -cS . "$HOME/.claude.json")"
}

test_claude_md_joins_base_and_profile_overlay() {
	claude_setup
	echo base >"$DEV/claude_memory.md"
	echo work >"$DEV/claude_memory_work.md"
	echo main >"$DEV/claude_memory_main.md"
	run mk setup-claude-config
	assert_ok
	assert_eq $'base\nwork' "$(cat "$HOME/.claude/CLAUDE.md")"
}

test_claude_links_agents_commands_and_skills_for_profile() {
	claude_setup
	mkdir -p "$DEV/skills/tidy" "$DEV/agents" "$DEV/agents_work" "$DEV/agents_main" \
		"$DEV/commands" "$HOME/.claude/agents" "$HOME/.claude/skills"
	touch "$DEV/agents/a.md" "$DEV/agents_work/b.md" "$DEV/agents_main/c.md" "$DEV/commands/go.md" \
		"$HOME/.claude/agents/stale.md"
	ln -s "$SANDBOX/gone" "$HOME/.claude/skills/old"
	run mk setup-claude-config
	assert_ok
	assert_link "$HOME/.claude/agents/a.md" "$DEV/agents/a.md"
	assert_link "$HOME/.claude/agents/b.md" "$DEV/agents_work/b.md"
	assert_link "$HOME/.claude/commands/go.md" "$DEV/commands/go.md"
	assert_link "$HOME/.claude/skills/tidy" "$DEV/skills/tidy"
	assert_no_file "$HOME/.claude/agents/c.md"
	assert_no_file "$HOME/.claude/agents/stale.md"
	assert_no_file "$HOME/.claude/skills/old"
}

test_claude_work_profile_drops_personal_skills() {
	claude_setup work
	mkdir -p "$HOME/.claude/skills/hallmark" "$HOME/.claude/skills/reverse-engineer-anything"
	run mk setup-claude-config
	assert_ok
	assert_no_file "$HOME/.claude/skills/hallmark"
	assert_no_file "$HOME/.claude/skills/reverse-engineer-anything"
	assert_called "npx -y skills@latest add DietrichGebert/ponytail"
	assert_not_called "nutlope/hallmark"
	assert_not_called "rea-agents"
}

test_claude_main_profile_adds_personal_skills() {
	claude_setup main
	run mk setup-claude-config
	assert_ok
	assert_called "npx -y skills@latest add DietrichGebert/ponytail"
	assert_called "npx -y skills@latest add nutlope/hallmark"
	assert_called "npx -y rea-agents@latest setup"
}

test_claude_skips_installed_skill_packages() {
	claude_setup
	mkdir -p "$HOME/.agents"
	echo '{"skills":{"ponytail":{"source": "DietrichGebert/ponytail"}}}' >"$HOME/.agents/.skill-lock.json"
	run mk setup-claude-config
	assert_ok
	assert_not_called "add DietrichGebert/ponytail"
	assert_called "add q-qp-p/pstack"
}

test_claude_updates_skills_at_most_daily() {
	claude_setup
	run mk setup-claude-config
	assert_called "npx -y skills@latest update"
	assert_file "$HOME/.claude/.skills-refreshed-work"
	: >"$CALLS"
	run mk setup-claude-config
	assert_ok
	assert_not_called "skills@latest update"
}

test_claude_failed_skill_update_retries_next_run() {
	claude_setup
	stub npx 'case "$*" in *" update "*) exit 1 ;; esac'
	run mk setup-claude-config
	assert_ok
	assert_out "Warning: skills update failed"
	assert_no_file "$HOME/.claude/.skills-refreshed-work"
}

test_claude_mcp_file_of_only_comments_clears_servers() {
	claude_setup
	echo '{"mcpServers":{"old":{"command":"x"}}}' >"$HOME/.claude.json"
	printf '// nothing here yet\n' >"$DEV/claude_mcp_work.json"
	run mk claude
	assert_ok
	assert_eq '{"mcpServers":{}}' "$(jq -cS . "$HOME/.claude.json")"
}
