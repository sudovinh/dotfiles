# ============================================
# CLAUDE (scripts/claude-setup.sh)
# ============================================

.PHONY: claude
claude: ## Set up ~/.claude: settings, MCP servers, CLAUDE.md, agents, skills
	@$(DOTFILE_SCRIPTS)/claude-setup.sh

# Old name.
.PHONY: setup-claude-config
setup-claude-config: claude
