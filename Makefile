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
include make/flox.mk
include make/hooks.mk
include make/claude.mk
include make/rex.mk
include make/ssh.mk
include make/repos.mk
include make/system.mk
include make/linux.mk

# ============================================
# make: install what's missing, pull, apply. Safe to re-run.
# make update: bump pinned versions (Homebrew taps, flox) first.
# ============================================

ifeq ($(UNAME_S), Darwin)
SETUP_STEPS := request-sudo install-flox _pull-dotfiles _install-nix-darwin-soft \
	install-powerline-fonts install-chezmoi _rex-check-advisory \
	setup-chezmoi install-git-hooks install-direnv sync-repos setup-shell \
	claude setup-work _report-missing-repos
UPDATE_STEPS := request-sudo brew-taps-update refresh-flox-config
else ifeq ($(UNAME_S), Linux)
SETUP_STEPS := install-powerline-fonts install-chezmoi install-zellij install-orion install-flox \
	install-direnv sync-repos setup-chezmoi install-git-hooks setup-shell \
	claude _report-missing-repos
UPDATE_STEPS := refresh-flox-config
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

.PHONY: test
test: ## Run the test suite (T=<filter> to run some)
	@tests/run.sh $(T)

.PHONY: test-templates
test-templates: ## Render the dotfiles for both profiles into a temp home
	@tests/templates.sh

.PHONY: help
help: ## Show this message
	@echo "Usage: make [target]   (no target = setup)"
	@echo ""
	@awk -F':.*## ' '/^[a-zA-Z0-9_-]+:.*## / {printf "  %-22s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
