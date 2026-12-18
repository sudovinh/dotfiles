# ============================================
# GITHUB SSH (scripts/github-ssh.sh)
# ============================================
# Private repos clone over SSH. GIT_SSH_KEY / GIT_SSH_AGENT in .env pick the key
# for $(GIT_USER)'s repos when this machine's default SSH identity can't reach
# them. If SSH isn't ready, setup skips the private repos and says to re-run.

GITHUB_SSH := $(DOTFILE_SCRIPTS)/github-ssh.sh

.PHONY: setup-git-ssh
setup-git-ssh: ## Route $(GIT_USER)'s GitHub repos through GIT_SSH_KEY (removes the routing if unset)
	@$(GITHUB_SSH) setup

.PHONY: check-github-ssh
check-github-ssh: setup-git-ssh ## Check SSH logs in to GitHub as $(GIT_USER)
	@$(GITHUB_SSH) check && echo "GitHub SSH OK as $(GIT_USER)."

# Shell snippet for recipes: skip the rest of the recipe when SSH isn't ready.
# $(call SKIP_WITHOUT_GITHUB_SSH,<what is skipped>)
SKIP_WITHOUT_GITHUB_SSH = $(GITHUB_SSH) check || { echo "Skipping $(1); run make again once GitHub SSH works."; exit 0; }

# Last step of setup: name the private repos that still need cloning.
.PHONY: _report-missing-repos
_report-missing-repos:
	@for repo in $(DEV_SETUP_REPO) $(OBSIDIAN_NOTES_REPO); do \
		[ -d "$(HOME)/$$(basename $$repo .git)" ] || missing="$$missing $$repo"; \
	done; \
	if [ -n "$$missing" ]; then \
		echo ""; \
		echo "Not cloned yet:$$missing"; \
		echo "  Fix GitHub SSH (see the warnings above), then run make again."; \
	fi
