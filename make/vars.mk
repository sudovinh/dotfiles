# ============================================
# CONFIGURABLE VARIABLES (define in .env)
# ============================================
# Required
GIT_USER        ?=
PROFILE         ?=   # main | work

# Optional - leave empty to skip
DEV_SETUP_REPO        ?=
OBSIDIAN_NOTES_REPO   ?=
GIT_SSH_KEY           ?=
GIT_SSH_AGENT         ?=

# ============================================
# FIXED VARIABLES
# ============================================
CHEZMOI_DIR     := $(HOME)/.local/share/chezmoi
DOTFILES_DIR    := $(CHEZMOI_DIR)
CHEZMOI_CONFIG_DIR := $(HOME)/.config/chezmoi
CONFIGS_DIR     := $(DOTFILES_DIR)/configs
DIRENV_INSTALL_SCRIPT := https://direnv.net/install.sh
FLOX_DEB_KEYRING_URL  := https://downloads.flox.dev/by-env/stable/deb/flox-archive-keyring.gpg
FLOX_DEB_REPO_URL     := https://downloads.flox.dev/by-env/stable/deb/
FLOX_OSX_BASE_URL     := https://downloads.flox.dev/by-env/stable/osx
FLOX_VERSION          ?=
DOTFILE_SCRIPTS := $(DOTFILES_DIR)/scripts
LOCAL_BIN       := $(HOME)/.local/bin
ZELLIJ_RELEASE_URL := https://github.com/zellij-org/zellij/releases/latest/download/zellij-x86_64-unknown-linux-musl.tar.gz
CLAUDE_CONFIG_DIR := $(HOME)/.claude
DEV_SETUP_DIR   := $(HOME)/dev_setup
DEV_SETUP_CLAUDE_DIR := $(DEV_SETUP_DIR)/claude
OH_MY_ZSH_INSTALL_SCRIPT := https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh
ZSH_PLUGIN_URLS := \
	"https://github.com/zsh-users/zsh-autosuggestions.git" \
	"https://github.com/zsh-users/zsh-syntax-highlighting.git"
UNAME_S         := $(shell uname -s)
UNAME_M         := $(shell uname -m)
# Flox's official macOS pkg names encode the Nix system triple, not `uname -m`.
ifeq ($(UNAME_M), arm64)
FLOX_DARWIN_ARCH := aarch64-darwin
else
FLOX_DARWIN_ARCH := x86_64-darwin
endif
ifeq ($(FLOX_VERSION),)
FLOX_OSX_PKG_URL := $(FLOX_OSX_BASE_URL)/flox.$(FLOX_DARWIN_ARCH).pkg
else
FLOX_OSX_PKG_URL := $(FLOX_OSX_BASE_URL)/flox-$(FLOX_VERSION).$(FLOX_DARWIN_ARCH).pkg
endif
# Orion browser (Linux Flatpak; macOS uses the brew cask). Version-pinned —
# no "latest" URL exists, so bump ORION_VERSION (or set it in .env) on updates.
ORION_VERSION   ?= 0.3.0
FLATHUB_REPO_URL := https://flathub.org/repo/flathub.flatpakrepo

# System locations; tests point these into a sandbox.
DARWIN_PATHS    ?= /run/current-system/sw/bin:/opt/homebrew/bin
FLOX_PATHS      ?= /opt/homebrew/bin:$(HOME)/.nix-profile/bin:/nix/var/nix/profiles/default/bin
PL_FONTS_TMP    ?= /tmp/pl-fonts
ifeq ($(UNAME_S), Darwin)
FONTS_DIR       := $(HOME)/Library/Fonts
else
FONTS_DIR       := $(HOME)/.local/share/fonts
endif

# Derived paths (depend on PROFILE)
CHEZMOI_TOML    := $(CONFIGS_DIR)/chezmoi/$(PROFILE).toml
FLOX_CONFIG_DIR  := $(DOTFILES_DIR)/flox
FLOX_PROFILE_DIR := $(FLOX_CONFIG_DIR)/$(PROFILE)

# Let later targets see what nix-darwin and Homebrew just installed
# (make keeps the PATH it started with).
ifeq ($(UNAME_S), Darwin)
export PATH := $(DARWIN_PATHS):$(PATH)
endif
# install-chezmoi's fallback lands here.
ifeq ($(findstring $(LOCAL_BIN),$(PATH)),)
export PATH := $(PATH):$(LOCAL_BIN)
endif
