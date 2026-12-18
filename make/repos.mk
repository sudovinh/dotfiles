# ============================================
# REPOSITORIES
# ============================================

.PHONY: clone-dev-setup
clone-dev-setup: check-github-ssh
ifeq ($(DEV_SETUP_REPO),)
	@echo "DEV_SETUP_REPO not set, skipping."
else
	@REPO_NAME=$$(basename $(DEV_SETUP_REPO) .git); \
	if [ ! -d $(HOME)/$$REPO_NAME ]; then \
		echo "Cloning dev_setup..." && git clone $(DEV_SETUP_REPO) $(HOME)/$$REPO_NAME; \
	else \
		echo "dev_setup already cloned."; \
	fi
endif

.PHONY: setup-notes
setup-notes: check-github-ssh
ifeq ($(OBSIDIAN_NOTES_REPO),)
	@echo "OBSIDIAN_NOTES_REPO not set, skipping."
else
	@REPO_NAME=$$(basename $(OBSIDIAN_NOTES_REPO) .git); \
	if [ ! -d $(HOME)/$$REPO_NAME ]; then \
		echo "Cloning notes..." && git clone $(OBSIDIAN_NOTES_REPO) $(HOME)/$$REPO_NAME; \
	else \
		echo "Notes repo already cloned."; \
	fi
endif

.PHONY: update-repos
update-repos: check-github-ssh
	@echo "Updating repositories..."
ifneq ($(DEV_SETUP_REPO),)
	@REPO_NAME=$$(basename $(DEV_SETUP_REPO) .git); \
	if [ -d $(HOME)/$$REPO_NAME ]; then \
		echo "Pulling dev_setup..." && cd $(HOME)/$$REPO_NAME && git pull --rebase; \
	else \
		echo "dev_setup not found, skipping."; \
	fi
endif
ifneq ($(OBSIDIAN_NOTES_REPO),)
	@REPO_NAME=$$(basename $(OBSIDIAN_NOTES_REPO) .git); \
	if [ -d $(HOME)/$$REPO_NAME ]; then \
		echo "Pulling notes..." && cd $(HOME)/$$REPO_NAME && git pull --rebase; \
	else \
		echo "Notes repo not found, skipping."; \
	fi
endif
	@echo "Repositories update complete."

# Work only: bare-clone the ZR monorepo into ~/zr and create ~/zr/main.
# zr-worktree-init lives in dev_setup/zsh_work. Needs SSH access to GitHub.
.PHONY: setup-zr-worktrees
setup-zr-worktrees:
ifneq ($(PROFILE),work)
	@echo "PROFILE is not work, skipping ~/zr setup."
else
	@if [ -d "$(HOME)/zr/.bare" ]; then \
		echo "~/zr already set up."; \
	elif [ ! -f "$(DEV_SETUP_DIR)/zsh_work" ]; then \
		echo "Error: $(DEV_SETUP_DIR)/zsh_work not found. Run clone-dev-setup first." && exit 1; \
	else \
		echo "Setting up ~/zr worktrees..." && \
		PATH="$(LOCAL_BIN):$$PATH" zsh -c 'source "$(DEV_SETUP_DIR)/zsh_work" >/dev/null && zr-worktree-init'; \
	fi
endif
