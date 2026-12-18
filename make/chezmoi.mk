# ============================================
# CHEZMOI
# ============================================

.PHONY: _link-chezmoi-toml
_link-chezmoi-toml:
	@echo "Linking chezmoi toml config for profile '$(PROFILE)'..."
	@if [ -f "$(CHEZMOI_TOML)" ]; then \
		mkdir -p "$(CHEZMOI_CONFIG_DIR)" && \
		ln -sf "$(CHEZMOI_TOML)" "$(CHEZMOI_CONFIG_DIR)/chezmoi.toml" && \
		ln -sf "$(CONFIGS_DIR)/chezmoi/chezmoiroot" "$(CHEZMOI_DIR)/.chezmoiroot" && \
		echo "Chezmoi toml linked: $(CHEZMOI_TOML)"; \
	else \
		echo "Warning: $(CHEZMOI_TOML) not found, skipping toml link."; \
	fi

.PHONY: setup-chezmoi
setup-chezmoi:
ifeq ($(GIT_USER),)
	@echo "Error: GIT_USER not set." && exit 1
else
	@echo "Configuring chezmoi..."
	@# Clone/pull only — defer apply until after the toml (which supplies
	@# template data like .email) and .chezmoiroot are linked below.
	@if [ ! -d "$(CHEZMOI_DIR)" ]; then \
		echo "Initializing chezmoi (clone only)..." && \
		chezmoi init $(GIT_USER); \
	else \
		echo "Chezmoi already initialized. Pulling updates..." && \
		chezmoi git pull; \
	fi
endif
	@$(MAKE) _link-chezmoi-toml
	@echo "Applying chezmoi..."
	@# `command` makes this run in a shell: macOS make 3.81 runs plain lines itself,
	@# with its starting PATH, so it misses chezmoi in ~/.local/bin or nix-darwin's bin.
	@command chezmoi apply
	@echo "Chezmoi setup complete."

.PHONY: update-chezmoi
update-chezmoi:
	@echo "Updating chezmoi..."
	@if [ ! -d "$(CHEZMOI_DIR)" ]; then \
		echo "Chezmoi not initialized. Run 'make setup' first." && exit 1; \
	fi
	@command chezmoi update --apply
	@$(MAKE) _link-chezmoi-toml
	@echo "Chezmoi update complete."

# Pull the dotfiles before nix-darwin switches, so an existing Mac builds the current
# flake.lock. A no-op on a fresh clone; on a failed pull, setup goes on with what's here.
.PHONY: _pull-dotfiles
_pull-dotfiles:
	@if [ -d "$(CHEZMOI_DIR)/.git" ]; then \
		echo "Pulling dotfiles..."; \
		git -C "$(CHEZMOI_DIR)" pull --ff-only --quiet || \
			echo "Warning: dotfiles pull failed; using the local checkout."; \
	fi
