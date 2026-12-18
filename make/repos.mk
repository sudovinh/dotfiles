# ============================================
# REPOSITORIES
# ============================================

# Private repos (dev_setup, notes): clone if missing, else pull. Both need GitHub
# SSH; without it they're skipped (see make/ssh.mk). A failed pull only warns.
PRIVATE_REPOS := $(DEV_SETUP_REPO) $(OBSIDIAN_NOTES_REPO)

.PHONY: sync-repos
sync-repos: setup-git-ssh ## Clone or pull dev_setup and the notes repo
	@if [ -z "$(strip $(PRIVATE_REPOS))" ]; then echo "No private repos set in .env, skipping."; exit 0; fi; \
	$(call SKIP_WITHOUT_GITHUB_SSH,private repos); \
	for repo in $(PRIVATE_REPOS); do \
		dir="$(HOME)/$$(basename $$repo .git)"; \
		if [ -d "$$dir" ]; then \
			echo "Pulling $$(basename $$dir)..."; \
			git -C "$$dir" pull --rebase --autostash --quiet || \
				echo "Warning: pull failed in $$dir; fix it by hand."; \
		else \
			echo "Cloning $$repo..." && git clone "$$repo" "$$dir" || exit 1; \
		fi; \
	done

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
