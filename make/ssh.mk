# ============================================
# GITHUB SSH
# ============================================
# GIT_SSH_KEY (optional, .env): the SSH key for $(GIT_USER)'s GitHub repos, for
# a machine whose default SSH identity can't reach them (e.g. the agent offers
# another identity first). When set, setup-git-ssh routes
# git@github.com:$(GIT_USER)/* through an SSH host that offers only that key.

GITHUB_SSH_HOST := $(if $(GIT_SSH_KEY),github-$(GIT_USER),github.com)
SSH_CONFIG_D    := $(HOME)/.ssh/config.d
SSH_HOST_FILE   := $(SSH_CONFIG_D)/github-$(GIT_USER)
# Included by ~/.gitconfig (dot/dot_gitconfig.tmpl).
LOCAL_GITCONFIG := $(HOME)/.config/dotfiles/gitconfig

.PHONY: setup-git-ssh
setup-git-ssh: ## Route $(GIT_USER)'s GitHub repos through GIT_SSH_KEY (removes the routing if unset)
ifeq ($(GIT_SSH_KEY),)
	@rm -f "$(SSH_HOST_FILE)" "$(LOCAL_GITCONFIG)"
else
	@key='$(GIT_SSH_KEY)'; key="$${key/#\~/$$HOME}"; \
	if [ ! -f "$$key" ]; then \
		echo "ERROR: GIT_SSH_KEY file $$key not found."; \
		echo "  Put the SSH key for GitHub user '$(GIT_USER)' there (e.g. from 1Password), or fix GIT_SSH_KEY in .env."; \
		exit 1; \
	fi; \
	mkdir -p "$(SSH_CONFIG_D)" "$(dir $(LOCAL_GITCONFIG))" && chmod 700 "$(HOME)/.ssh" && \
	printf '%s\n' \
		"# Written by make setup-git-ssh from GIT_SSH_KEY in .env." \
		"Host $(GITHUB_SSH_HOST)" \
		"    HostName github.com" \
		"    User git" \
		"    IdentityFile $$key" \
		"    IdentitiesOnly yes" \
		"    IdentityAgent none" \
		"    IgnoreUnknown UseKeychain" \
		"    UseKeychain yes" >"$(SSH_HOST_FILE)" && \
	cfg="$(HOME)/.ssh/config"; inc='Include ~/.ssh/config.d/*'; \
	if ! grep -qxF "$$inc" "$$cfg" 2>/dev/null; then \
		{ echo "$$inc"; cat "$$cfg" 2>/dev/null || true; } >"$$cfg.new" && \
		cat "$$cfg.new" >"$$cfg" && rm -f "$$cfg.new" && chmod 600 "$$cfg" || exit 1; \
	fi; \
	printf '[url "git@%s:%s/"]\n\tinsteadOf = git@github.com:%s/\n' \
		"$(GITHUB_SSH_HOST)" "$(GIT_USER)" "$(GIT_USER)" >"$(LOCAL_GITCONFIG)" && \
	echo "GitHub SSH for $(GIT_USER) uses $$key."
endif

# Runs before anything is cloned, so a missing key stops setup early.
.PHONY: check-github-ssh
check-github-ssh: setup-git-ssh ## Check SSH reaches GitHub as $(GIT_USER) (when private repos are set)
ifeq ($(DEV_SETUP_REPO)$(OBSIDIAN_NOTES_REPO),)
	@echo "No private repos set, skipping GitHub SSH check."
else
	@out=$$(ssh -T -o StrictHostKeyChecking=accept-new "git@$(GITHUB_SSH_HOST)" </dev/null 2>&1); \
	case "$$out" in \
	*"Hi $(GIT_USER)!"*) echo "GitHub SSH OK as $(GIT_USER)." ;; \
	*) \
		echo "ERROR: SSH to GitHub does not log in as '$(GIT_USER)', so the private repos can't be cloned."; \
		echo "  ssh said: $$out"; \
		echo "  Put the SSH key for '$(GIT_USER)' on this machine (e.g. from 1Password), then either"; \
		echo "  load it into your SSH agent or set GIT_SSH_KEY=<path to key> in .env, and re-run."; \
		exit 1 ;; \
	esac
endif
