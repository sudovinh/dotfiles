# ============================================
# SYSTEM TOOLS
# ============================================

.PHONY: request-sudo
# Ask for the sudo password once, up front.
request-sudo:
	@echo "Requesting sudo credentials (will be reused throughout setup)..."
	@sudo -v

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
