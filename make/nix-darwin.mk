# ============================================
# NIX-DARWIN (macOS only)
# ============================================
# System config + declarative Homebrew live in flake.nix (hosts/, modules/).
# Flox installs Nix and owns nix.conf, so flakes are enabled per command.
# `darwin-rebuild switch` must run as root in current nix-darwin.

NIX_FLAGS     := --extra-experimental-features 'nix-command flakes'
# Flox may put nix somewhere other than the default profile (e.g. a preinstalled
# work Flox), so take the first nix found; last resort is the one in Flox's closure.
NIX_BIN       := $(shell for p in "$$(command -v nix)" $(HOME)/.nix-profile/bin/nix \
	/nix/var/nix/profiles/default/bin/nix /run/current-system/sw/bin/nix \
	/etc/profiles/per-user/$(USER)/bin/nix; do [ -x "$$p" ] && echo "$$p" && exit; done; \
	ls -d /nix/store/*-nix-2.*/bin/nix 2>/dev/null | sort -V | tail -1)
# --impure lets flake.nix read the Mac's username from $SUDO_USER / $USER.
DARWIN_FLAGS  := --impure
# sudo clears the environment; root's nix needs a CA bundle for HTTPS.
# Override in .env (e.g. a work proxy's CA bundle).
NIX_CA_BUNDLE ?= /etc/ssl/cert.pem
SUDO_NIX      := sudo -H env NIX_SSL_CERT_FILE=$(NIX_CA_BUNDLE)
DARWIN_FLAKE  := $(DOTFILES_DIR)\#$(PROFILE)
# /run/current-system is linked last during activation; the system profile
# exists as soon as a switch has built, so check both.
DARWIN_REBUILD_PATHS := /run/current-system/sw/bin/darwin-rebuild \
	/nix/var/nix/profiles/system/sw/bin/darwin-rebuild
BREW_TAPS_DIR := /opt/homebrew/Library/Taps
# Flake inputs that pin brew and its taps (bumped together by `make brew-taps-update`).
BREW_TAP_INPUTS := nix-homebrew homebrew-core homebrew-cask nikitabobko-tap \
	vanducng-tap oktadeveloper-tap xtool-org-tap

# Builds first as the user, so a bad config changes nothing on the system.
# On first run, moves the old Taps dir aside: nix-homebrew with mutableTaps =
# false needs to replace it with a symlink and stops if it's a real dir.
# Don't call $(MAKE) in this recipe: make -n would run the whole line, sudo included.
.PHONY: install-nix-darwin
install-nix-darwin: ## Build and activate the flake (first run installs nix-darwin and nix-homebrew)
ifeq ($(UNAME_S), Darwin)
	@if [ -z "$(NIX_BIN)" ]; then \
		echo "ERROR: nix not found. Install Flox from $(FLOX_OSX_PKG_URL), then re-run." && exit 1; \
	fi
	@echo "Building nix-darwin ($(DARWIN_FLAKE)) with $(NIX_BIN)..."
	@$(NIX_BIN) $(NIX_FLAGS) build $(DARWIN_FLAGS) --no-link \
		"$(DOTFILES_DIR)#darwinConfigurations.$(PROFILE).system" || exit 1
	@bf=$$(mktemp) && \
	$(NIX_BIN) $(NIX_FLAGS) eval $(DARWIN_FLAGS) --raw \
		"$(DOTFILES_DIR)#darwinConfigurations.$(PROFILE).config.homebrew.brewfile" > "$$bf" && \
	$(DOTFILE_SCRIPTS)/brew-preflight.sh "$$bf"; rc=$$?; rm -f "$$bf"; exit $$rc
	@DR=""; for p in $(DARWIN_REBUILD_PATHS); do \
		if [ -x "$$p" ]; then DR="$$p"; break; fi; \
	done; \
	if [ -n "$$DR" ]; then \
		echo "Switching nix-darwin ($(DARWIN_FLAKE))..."; \
		$(SUDO_NIX) "$$DR" switch $(DARWIN_FLAGS) --flake "$(DARWIN_FLAKE)"; \
	else \
		if [ -d "$(BREW_TAPS_DIR)" ] && [ ! -L "$(BREW_TAPS_DIR)" ]; then \
			echo "Moving $(BREW_TAPS_DIR) to $(BREW_TAPS_DIR).before-nix-homebrew"; \
			sudo mv -n "$(BREW_TAPS_DIR)" "$(BREW_TAPS_DIR).before-nix-homebrew" || exit 1; \
		fi; \
		echo "Installing nix-darwin ($(DARWIN_FLAKE))..."; \
		$(SUDO_NIX) $(NIX_BIN) $(NIX_FLAGS) run --inputs-from "$(DOTFILES_DIR)" \
			nix-darwin#darwin-rebuild -- switch $(DARWIN_FLAGS) --flake "$(DARWIN_FLAKE)"; \
	fi
else
	@echo "Skipping nix-darwin (not macOS)."
endif

# mac-setup keeps going if a cask fails (as the old brew targets did);
# rerun `make darwin-switch` once fixed. The sub-make inherits -n.
.PHONY: _install-nix-darwin-soft
_install-nix-darwin-soft:
	@$(MAKE) install-nix-darwin || \
		echo "Warning: nix-darwin switch failed; fix it, then run 'make darwin-switch'."

.PHONY: darwin-switch
darwin-switch: install-nix-darwin ## Build and activate the flake for $(PROFILE)

.PHONY: darwin-build
darwin-build: ## Build the flake for $(PROFILE) without activating (no sudo)
	@$(NIX_BIN) $(NIX_FLAGS) build $(DARWIN_FLAGS) --no-link \
		"$(DOTFILES_DIR)#darwinConfigurations.$(PROFILE).system"
	@echo "darwin-build OK ($(PROFILE))."

.PHONY: brew-taps-update
brew-taps-update: ## Bump pinned brew and Homebrew taps and commit flake.lock (not nixpkgs/nix-darwin)
ifeq ($(UNAME_S), Darwin)
	@# A dirty lock would collide with the next `chezmoi update` (pull --autostash --rebase).
	@if ! git -C "$(DOTFILES_DIR)" diff --quiet -- flake.lock; then \
		echo "flake.lock has uncommitted changes; commit or discard them first." && exit 1; \
	fi
	@$(NIX_BIN) $(NIX_FLAGS) flake update $(BREW_TAP_INPUTS) --flake "$(DOTFILES_DIR)"
	@if git -C "$(DOTFILES_DIR)" diff --quiet -- flake.lock; then \
		echo "Homebrew taps already current."; \
	else \
		git -C "$(DOTFILES_DIR)" commit -q -m "chore(nix): bump brew and Homebrew taps" -- flake.lock && \
		echo "Homebrew taps bumped and committed; push to share with your other Macs."; \
	fi
else
	@echo "Skipping brew-taps-update (not macOS)."
endif

.PHONY: brew-cleanup-preview
brew-cleanup-preview: ## List brews/casks the next switch would uninstall (dry run, no sudo)
ifeq ($(UNAME_S), Darwin)
	@bf=$$(mktemp) && \
	$(NIX_BIN) $(NIX_FLAGS) eval $(DARWIN_FLAGS) --raw \
		"$(DOTFILES_DIR)#darwinConfigurations.$(PROFILE).config.homebrew.brewfile" > "$$bf" && \
	brew bundle cleanup --file="$$bf"; rc=$$?; rm -f "$$bf"; exit $$rc
else
	@echo "Skipping brew-cleanup-preview (not macOS)."
endif

.PHONY: nix-flake-update
nix-flake-update: ## Update every flake input (nixpkgs, nix-darwin, Homebrew taps)
	@$(NIX_BIN) $(NIX_FLAGS) flake update --flake "$(DOTFILES_DIR)"
	@echo "flake.lock updated; review and commit it."
