# ============================================
# REPOSITORIES
# ============================================

# Private repos clone over SSH; without it, setup skips them (see make/ssh.mk).
.PHONY: clone-dev-setup
clone-dev-setup: setup-git-ssh
ifeq ($(DEV_SETUP_REPO),)
	@echo "DEV_SETUP_REPO not set, skipping."
else
	@REPO_NAME=$$(basename $(DEV_SETUP_REPO) .git); \
	if [ -d $(HOME)/$$REPO_NAME ]; then \
		echo "dev_setup already cloned."; \
	else \
		$(call SKIP_WITHOUT_GITHUB_SSH,cloning dev_setup); \
		echo "Cloning dev_setup..." && git clone $(DEV_SETUP_REPO) $(HOME)/$$REPO_NAME; \
	fi
endif

.PHONY: setup-notes
setup-notes: setup-git-ssh
ifeq ($(OBSIDIAN_NOTES_REPO),)
	@echo "OBSIDIAN_NOTES_REPO not set, skipping."
else
	@REPO_NAME=$$(basename $(OBSIDIAN_NOTES_REPO) .git); \
	if [ -d $(HOME)/$$REPO_NAME ]; then \
		echo "Notes repo already cloned."; \
	else \
		$(call SKIP_WITHOUT_GITHUB_SSH,cloning notes); \
		echo "Cloning notes..." && git clone $(OBSIDIAN_NOTES_REPO) $(HOME)/$$REPO_NAME; \
	fi
endif

.PHONY: update-repos
update-repos: setup-git-ssh
	@echo "Updating repositories..."
	@for repo in $(DEV_SETUP_REPO) $(OBSIDIAN_NOTES_REPO); do \
		name=$$(basename $$repo .git); \
		if [ ! -d "$(HOME)/$$name" ]; then echo "$$name not cloned, skipping."; continue; fi; \
		if [ -z "$$ssh_ok" ]; then \
			$(GITHUB_SSH) check || { echo "Skipping repo updates; run make update again once GitHub SSH works."; break; }; \
			ssh_ok=1; \
		fi; \
		echo "Pulling $$name..." && git -C "$(HOME)/$$name" pull --rebase || exit 1; \
	done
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
		echo "Skipping ~/zr setup: $(DEV_SETUP_DIR)/zsh_work not found (dev_setup not cloned yet)."; \
	else \
		echo "Setting up ~/zr worktrees..." && \
		PATH="$(LOCAL_BIN):$$PATH" zsh -c 'source "$(DEV_SETUP_DIR)/zsh_work" >/dev/null && zr-worktree-init'; \
	fi
endif
