SHELL := /bin/bash
.DEFAULT_GOAL := setup

-include .env
export

# First run: the setup/update goals create a missing .env by asking for it
# (make then restarts and reads it). Other goals just report it in check-env.
ENV_GOALS ?= setup update
ifneq ($(filter $(or $(MAKECMDGOALS),$(.DEFAULT_GOAL)),$(ENV_GOALS)),)
.env:
	@scripts/setup-env.sh
endif

include make/vars.mk
include make/validation.mk
include make/nix-darwin.mk
include make/chezmoi.mk
include make/shell.mk
include make/zellij.mk
include make/flox.mk
include make/claude.mk
include make/rex.mk
include make/ssh.mk
include make/repos.mk
include make/system.mk
include make/macos.mk
include make/linux.mk
include make/lint.mk

# ============================================
# make: install what's missing, pull, apply. Safe to re-run.
# make update: bump pinned versions (Homebrew taps, flox, zsh plugins) first.
# ============================================

ifeq ($(UNAME_S), Darwin)
SETUP_STEPS := request-sudo install-xcode install-flox _pull-dotfiles _install-nix-darwin-soft \
	install-powerline-fonts setup-iterm2-shell-integration install-chezmoi _rex-check-advisory \
	setup-chezmoi install-direnv sync-repos setup-shell setup-zellij setup-flox-config \
	claude setup-zr-worktrees _report-missing-repos
UPDATE_STEPS := request-sudo brew-taps-update refresh-flox-config update-oh-my-zsh-plugins
else ifeq ($(UNAME_S), Linux)
SETUP_STEPS := install-powerline-fonts install-chezmoi install-zellij install-orion install-flox \
	install-direnv sync-repos setup-chezmoi setup-shell setup-zellij setup-flox-config \
	claude _report-missing-repos
UPDATE_STEPS := refresh-flox-config update-oh-my-zsh-plugins
else
$(error Unsupported OS: $(UNAME_S))
endif

.PHONY: setup
setup: check-env print-variables $(SETUP_STEPS) ## Install, pull and apply everything (default)
	@echo ""
	@echo "Setup complete ($(UNAME_S), $(PROFILE))."

# Prerequisites run left to right, so setup applies the bumps.
.PHONY: update
update: check-env $(UPDATE_STEPS) setup ## Bump pinned versions, then run setup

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
	@echo "  rex-install            Install Rex.app if missing"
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
	@echo "  check-github-ssh       Check SSH logs in to GitHub as GIT_USER"
	@echo "  setup-git-ssh          Route GIT_USER's repos through GIT_SSH_KEY"
	@echo "  setup-zr-worktrees     Clone ZR bare repo into ~/zr (work only)"
	@echo "  select-ide             Choose default IDE"
	@echo "  print-variables        Show resolved config values"
	@echo "  check-env              Validate .env is configured correctly"
	@echo "  lint                   Lint all Makefile modules with checkmake"
	@echo "  test                   Dry-run all targets to verify correctness"
	@echo "  help                   Show this message"
