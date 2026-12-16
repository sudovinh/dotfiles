SHELL := /bin/bash
.DEFAULT_GOAL := setup

-include .env
export

include make/vars.mk
include make/validation.mk
include make/nix-darwin.mk
include make/chezmoi.mk
include make/shell.mk
include make/zellij.mk
include make/flox.mk
include make/claude.mk
include make/herdr.mk
include make/rex.mk
include make/repos.mk
include make/system.mk
include make/macos.mk
include make/linux.mk
include make/lint.mk

# ============================================
# DEFAULT: SETUP (idempotent full setup)
# ============================================

.PHONY: setup
setup: check-env print-variables
ifeq ($(UNAME_S), Darwin)
	$(MAKE) mac-setup
else ifeq ($(UNAME_S), Linux)
	$(MAKE) linux-setup
else
	@echo "Unsupported OS: $(UNAME_S)"
	@exit 1
endif

.PHONY: mac-setup
mac-setup: request-sudo \
	install-xcode \
	install-flox \
	_install-nix-darwin-soft \
	install-powerline-fonts \
	setup-iterm2-shell-integration \
	setup-chezmoi \
	install-direnv \
	clone-dev-setup \
	setup-shell \
	setup-zellij \
	setup-flox-config \
	setup-notes \
	setup-claude-config \
	setup-herdr \
	setup-zr-worktrees
	@echo ""
	@echo "macOS setup complete."

.PHONY: linux-setup
linux-setup: \
	install-powerline-fonts \
	install-chezmoi \
	install-zellij \
	install-orion \
	install-flox \
	install-direnv \
	clone-dev-setup \
	setup-chezmoi \
	setup-shell \
	setup-zellij \
	setup-flox-config \
	setup-notes \
	setup-claude-config \
	setup-herdr
	@echo ""
	@echo "Linux setup complete."

# ============================================
# UPDATE (pull latest + re-apply)
# ============================================

.PHONY: update
update: check-env print-variables
ifeq ($(UNAME_S), Darwin)
	$(MAKE) mac-update
else ifeq ($(UNAME_S), Linux)
	$(MAKE) linux-update
else
	@echo "Unsupported OS"
endif

.PHONY: mac-update
# darwin-switch runs last: a failing cask stops make, and the rest should run first.
mac-update: \
	request-sudo \
	_rex-check-advisory \
	update-chezmoi \
	update-repos \
	update-oh-my-zsh-plugins \
	setup-claude-config \
	setup-herdr \
	refresh-flox-config \
	brew-taps-update \
	darwin-switch
	@echo "macOS update complete."

.PHONY: linux-update
linux-update: \
	update-chezmoi \
	update-repos \
	update-oh-my-zsh-plugins \
	setup-claude-config \
	setup-herdr \
	refresh-flox-config
	@echo "Linux update complete."

# ============================================
# UTILITIES
# ============================================

.PHONY: all
all: setup

.PHONY: clean
clean:
	@echo "Nothing to clean."

.PHONY: help
help:
	@echo "Usage: make [target]"
	@echo ""
	@echo "First, copy and configure your environment:"
	@echo "  cp .env.example .env   # then edit .env with your values"
	@echo ""
	@echo "Primary targets:"
	@echo "  setup                  Full idempotent setup (default)"
	@echo "  update                 Pull latest changes and re-apply"
	@echo ""
	@echo "Individual targets:"
	@echo "  setup-chezmoi          Init/update chezmoi dotfiles"
	@echo "  setup-zellij           Verify Zellij installation"
	@echo "  setup-claude-config    Link Claude settings + agents/commands"
	@echo "  setup-herdr            Install Herdr agent integrations"
	@echo "  rex-check              Report Rex settings drift vs dotfiles"
	@echo "  rex-pull               Copy Rex settings back into dotfiles"
	@echo "  rex-apply              Write dotfiles settings to Rex"
	@echo "  setup-flox-config      Verify flox environment for active profile"
	@echo "  refresh-flox-config    Update packages in the active flox profile"
	@echo "  upgrade-flox           Upgrade the flox CLI itself"
	@echo "  install-nix-darwin     First nix-darwin install (macOS, sudo)"
	@echo "  darwin-switch          Apply flake: system + Homebrew (macOS, sudo)"
	@echo "  darwin-build           Build flake without applying"
	@echo "  brew-taps-update       Bump pinned Homebrew taps in flake.lock"
	@echo "  nix-flake-update       Update every flake input"
	@echo "  setup-shell            Install/configure Zsh + Oh My Zsh"
	@echo "  setup-notes            Clone Obsidian notes repo"
	@echo "  clone-dev-setup        Clone private dev_setup repo"
	@echo "  setup-zr-worktrees     Clone ZR bare repo into ~/zr (work only)"
	@echo "  select-ide             Choose default IDE"
	@echo "  print-variables        Show resolved config values"
	@echo "  check-env              Validate .env is configured correctly"
	@echo "  lint                   Lint all Makefile modules with checkmake"
	@echo "  test                   Dry-run all targets to verify correctness"
	@echo "  help                   Show this message"
