# ============================================
# NIX-DARWIN (macOS only)
# ============================================
# System config + declarative Homebrew live in flake.nix (hosts/, modules/).
# Flox installs Nix and owns nix.conf, so flakes are enabled per command.
# `darwin-rebuild switch` must run as root in current nix-darwin.

NIX_FLAGS     := --extra-experimental-features 'nix-command flakes'
NIX_BIN       := /nix/var/nix/profiles/default/bin/nix
DARWIN_REBUILD := /run/current-system/sw/bin/darwin-rebuild
DARWIN_FLAKE  := $(DOTFILES_DIR)\#$(PROFILE)
# nix-darwin refuses to replace these unless they are moved aside first.
NIX_DARWIN_ETC_FILES := /etc/zshrc /etc/bashrc /etc/zshenv

# Don't call $(MAKE) in this recipe: make -n would run the whole line, sudo included.
.PHONY: install-nix-darwin
install-nix-darwin: ## First run: build and activate the flake (installs Homebrew via nix-homebrew)
ifeq ($(UNAME_S), Darwin)
	@if [ -x "$(DARWIN_REBUILD)" ]; then \
		echo "nix-darwin already installed; switching ($(DARWIN_FLAKE))..."; \
		sudo $(DARWIN_REBUILD) switch --flake "$(DARWIN_FLAKE)"; \
	else \
		for f in $(NIX_DARWIN_ETC_FILES); do \
			if [ -f "$$f" ] && [ ! -L "$$f" ]; then \
				echo "Moving $$f to $$f.before-nix-darwin"; \
				sudo mv "$$f" "$$f.before-nix-darwin" || exit 1; \
			fi; \
		done; \
		echo "Installing nix-darwin ($(DARWIN_FLAKE))..."; \
		sudo $(NIX_BIN) $(NIX_FLAGS) run nix-darwin/master#darwin-rebuild -- \
			switch --flake "$(DARWIN_FLAKE)"; \
	fi
else
	@echo "Skipping nix-darwin (not macOS)."
endif

.PHONY: darwin-switch
darwin-switch: ## Build and activate the flake for $(PROFILE)
ifeq ($(UNAME_S), Darwin)
	@echo "Switching nix-darwin ($(DARWIN_FLAKE))..."
	@sudo $(DARWIN_REBUILD) switch --flake "$(DARWIN_FLAKE)"
else
	@echo "Skipping darwin-switch (not macOS)."
endif

.PHONY: darwin-build
darwin-build: ## Build the flake for $(PROFILE) without activating (no sudo)
	@$(NIX_BIN) $(NIX_FLAGS) build --no-link \
		"$(DOTFILES_DIR)#darwinConfigurations.$(PROFILE).system"
	@echo "darwin-build OK ($(PROFILE))."

.PHONY: nix-flake-update
nix-flake-update: ## Update flake.lock (nixpkgs, nix-darwin, Homebrew taps)
	@$(NIX_BIN) $(NIX_FLAGS) flake update --flake "$(DOTFILES_DIR)"
	@echo "flake.lock updated; review and commit it."
