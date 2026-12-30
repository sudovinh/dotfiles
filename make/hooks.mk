# ============================================
# GIT HOOKS (.pre-commit-config.yaml: gitleaks)
# ============================================

# pre-commit comes from the flox env, which may not be on make's PATH yet.
.PHONY: install-git-hooks
install-git-hooks: ## Install the gitleaks pre-commit hook in this repo
	@export PATH="$(FLOX_PATHS):$$PATH"; cd "$(DOTFILES_DIR)" && \
	if grep -qs "pre-commit" "$$(git rev-parse --git-path hooks)/pre-commit"; then \
		echo "Git hooks ready."; \
	elif command -v pre-commit >/dev/null 2>&1; then \
		pre-commit install; \
	else \
		flox activate --dir "$(FLOX_PROFILE_DIR)" -m run -- pre-commit install; \
	fi || echo "Warning: gitleaks hook not installed; run 'make install-git-hooks'."
