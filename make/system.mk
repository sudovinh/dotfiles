# ============================================
# SYSTEM TOOLS
# ============================================

.PHONY: request-sudo
request-sudo: ## Prompt for sudo password once upfront and keep credentials cached
	@echo "Requesting sudo credentials (will be reused throughout setup)..."
	@sudo -v

.PHONY: install-xcode
install-xcode:
ifeq ($(UNAME_S), Darwin)
	@xcode-select -p > /dev/null 2>&1 || (echo "Installing Xcode Command Line Tools..." && xcode-select --install)
	@echo "Xcode Command Line Tools ready."
else
	@echo "Skipping Xcode (not macOS)."
endif

define _CLONE_AND_INSTALL_POWERLINE_FONTS
	echo "Installing Powerline fonts..." && \
	mkdir -p "$(FONTS_DIR)" && \
	git clone https://github.com/powerline/fonts.git --depth=1 "$(PL_FONTS_TMP)" && \
	"$(PL_FONTS_TMP)/install.sh" && \
	rm -rf "$(PL_FONTS_TMP)"
endef

# A fresh Mac may have no ~/Library/Fonts; the upstream installer doesn't create it.
.PHONY: install-powerline-fonts
install-powerline-fonts:
	@if [ ! "$$(find "$(FONTS_DIR)" -name '*Powerline*' 2>/dev/null | head -1)" ]; then \
		$(call _CLONE_AND_INSTALL_POWERLINE_FONTS); \
	else \
		echo "Powerline fonts already installed."; \
	fi

.PHONY: setup-iterm2-shell-integration
setup-iterm2-shell-integration:
ifeq ($(UNAME_S), Darwin)
	@if [ ! -f ~/.iterm2_shell_integration.zsh ]; then \
		echo "Installing iTerm2 shell integration..." && \
		curl -L https://iterm2.com/shell_integration/zsh -o ~/.iterm2_shell_integration.zsh; \
	else \
		echo "iTerm2 shell integration already installed."; \
	fi
else
	@echo "Skipping iTerm2 integration (not macOS)."
endif
