# ============================================
# SHELL (Oh My Zsh and its plugins come from chezmoi: dot/.chezmoiexternal.toml)
# ============================================

.PHONY: setup-shell
setup-shell: ## Make zsh the login shell
ifeq ($(UNAME_S), Darwin)
	@command -v zsh > /dev/null 2>&1 || (echo "Installing zsh..." && brew install zsh)
	@if [ "$$(dscl . -read /Users/$(USER) UserShell 2>/dev/null | awk '{print $$2}')" != "$$(command -v zsh)" ]; then \
		echo "Setting zsh as default shell..." && \
		sudo dscl . -create /Users/$(USER) UserShell $$(command -v zsh); \
	fi
else ifeq ($(UNAME_S), Linux)
	@command -v zsh > /dev/null 2>&1 || (echo "Installing zsh..." && sudo apt-get install -y zsh)
	@if [ "$$SHELL" != "$$(command -v zsh)" ]; then \
		echo "Setting zsh as default shell..." && \
		sudo chsh -s "$$(command -v zsh)" "$(USER)"; \
	fi
endif
	@echo "Shell setup complete."
