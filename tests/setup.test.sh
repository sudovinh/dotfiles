# Setup steps: fonts, chezmoi, flox, repos, shell.

# git clone of powerline/fonts gives the fixture installer.
fonts_repo() { stub git '[ "$1" = clone ] && cp -R "$FIXTURES/fonts" "${!#}"; exit 0'; }
# curl of get.chezmoi.io gives an installer that drops a logging chezmoi into -b DIR.
chezmoi_installer() { stub curl 'case "$*" in *get.chezmoi.io*) cat "$FIXTURES/chezmoi-install.sh" ;; esac'; }

# Replays the failed setup on a fresh work Mac: nix was not where make looked,
# ~/Library/Fonts did not exist, and chezmoi only came from nix-darwin.
test_fresh_mac_without_nix_still_applies_dotfiles() {
	fonts_repo
	chezmoi_installer
	run mk _install-nix-darwin-soft install-powerline-fonts install-chezmoi setup-chezmoi
	assert_ok
	assert_out "Warning: nix-darwin switch failed"
	assert_file "$HOME/Library/Fonts/Fake Powerline.ttf"
	assert_called "chezmoi git pull"
	assert_called "chezmoi apply"
}

test_fonts_create_missing_font_dir_on_mac() {
	fonts_repo
	run mk install-powerline-fonts
	assert_ok
	assert_file "$HOME/Library/Fonts/Fake Powerline.ttf"
	assert_no_file "$PL_FONTS_TMP"
}

test_fonts_use_local_share_on_linux() {
	FAKE_OS=Linux
	fonts_repo
	run mk install-powerline-fonts
	assert_ok
	assert_file "$HOME/.local/share/fonts/Fake Powerline.ttf"
}

test_fonts_skip_when_installed() {
	mkdir -p "$HOME/Library/Fonts"
	touch "$HOME/Library/Fonts/Meslo Powerline.otf"
	run mk install-powerline-fonts
	assert_ok
	assert_out "already installed"
	assert_not_called "git clone"
}

test_install_chezmoi_when_missing() {
	chezmoi_installer
	run mk install-chezmoi
	assert_ok
	[ -x "$HOME/.local/bin/chezmoi" ] || fail "chezmoi not installed into ~/.local/bin"
}

test_install_chezmoi_skips_when_present() {
	stub chezmoi
	run mk install-chezmoi
	assert_ok
	assert_out "chezmoi ready."
	assert_not_called "curl"
}

test_setup_chezmoi_pulls_links_config_and_applies() {
	stub chezmoi
	run mk setup-chezmoi
	assert_ok
	assert_link "$HOME/.config/chezmoi/chezmoi.toml" "$REPO/configs/chezmoi/work.toml"
	assert_link "$REPO/.chezmoiroot" "$REPO/configs/chezmoi/chezmoiroot"
	assert_before "chezmoi git pull" "chezmoi apply"
}

test_setup_chezmoi_links_profile_config() {
	write_env main
	stub chezmoi
	run mk setup-chezmoi
	assert_ok
	assert_link "$HOME/.config/chezmoi/chezmoi.toml" "$REPO/configs/chezmoi/main.toml"
}

test_update_chezmoi_updates_and_relinks() {
	stub chezmoi
	run mk update-chezmoi
	assert_ok
	assert_called "chezmoi update --apply"
	assert_link "$HOME/.config/chezmoi/chezmoi.toml" "$REPO/configs/chezmoi/work.toml"
}

test_pull_dotfiles_failure_is_not_fatal() {
	stub git 'exit 1'
	run mk _pull-dotfiles
	assert_ok
	assert_called "git -C $REPO pull --ff-only --quiet"
	assert_out "Warning: dotfiles pull failed"
}

test_install_flox_skips_when_present() {
	stub_at "$SANDBOX/flox/bin" flox
	run mk install-flox
	assert_ok
	assert_out "Flox ready."
	assert_not_called "curl"
}

# sudo installer of the Flox pkg puts flox in the first FLOX_PATHS dir.
flox_pkg_installs() {
	stub sudo '[ "$1" = installer ] && printf "#!/bin/sh\n" >"$SANDBOX/flox/bin/flox" && chmod +x "$SANDBOX/flox/bin/flox"; exit 0'
	mkdir -p "$SANDBOX/flox/bin"
}

test_install_flox_on_mac_uses_arm_pkg() {
	flox_pkg_installs
	run mk install-flox
	assert_ok
	assert_called "https://downloads.flox.dev/by-env/stable/osx/flox.aarch64-darwin.pkg"
	assert_called "sudo installer -pkg"
	assert_out "Flox ready."
}

test_install_flox_pinned_version_on_intel() {
	FAKE_ARCH=x86_64
	write_env work "FLOX_VERSION=1.2.3"
	flox_pkg_installs
	run mk install-flox
	assert_ok
	assert_called "https://downloads.flox.dev/by-env/stable/osx/flox-1.2.3.x86_64-darwin.pkg"
}

test_install_flox_fails_if_pkg_did_not_install_it() {
	run mk install-flox
	assert_failed
	assert_out "flox not on PATH after pkg install"
}

test_clone_dev_setup_skips_when_unset() {
	run mk clone-dev-setup
	assert_ok
	assert_out "DEV_SETUP_REPO not set"
	assert_not_called "git"
}

test_clone_dev_setup_clones_once() {
	write_env work "DEV_SETUP_REPO=git@github.com:me/dev_setup.git"
	run mk clone-dev-setup
	assert_ok
	assert_called "git clone git@github.com:me/dev_setup.git $HOME/dev_setup"
	mkdir "$HOME/dev_setup"
	: >"$CALLS"
	run mk clone-dev-setup
	assert_out "already cloned"
	assert_not_called "git clone"
}

test_setup_notes_clones_into_home() {
	write_env work "OBSIDIAN_NOTES_REPO=git@github.com:me/brain.git"
	run mk setup-notes
	assert_ok
	assert_called "git clone git@github.com:me/brain.git $HOME/brain"
}

test_update_repos_pulls_only_cloned_repos() {
	write_env work "DEV_SETUP_REPO=git@github.com:me/dev_setup.git" "OBSIDIAN_NOTES_REPO=git@github.com:me/brain.git"
	mkdir "$HOME/dev_setup"
	run mk update-repos
	assert_ok
	assert_called "git -C $HOME/dev_setup pull --rebase"
	assert_out "brain not cloned, skipping."
	assert_eq 1 "$(grep -c "pull --rebase" "$CALLS")"
}

test_zr_worktrees_only_on_work() {
	write_env main
	run mk setup-zr-worktrees
	assert_ok
	assert_out "PROFILE is not work"
}

test_zr_worktrees_wait_for_dev_setup() {
	run mk setup-zr-worktrees
	assert_ok
	assert_out "Skipping ~/zr setup"
}

test_zr_worktrees_skip_when_set_up() {
	mkdir -p "$HOME/zr/.bare"
	run mk setup-zr-worktrees
	assert_ok
	assert_out "already set up"
}

omz_installed() { mkdir -p "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions" "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting"; }

test_setup_shell_makes_zsh_the_login_shell() {
	omz_installed
	stub zsh
	stub dscl 'echo "UserShell: /bin/bash"'
	run mk setup-shell
	assert_ok
	assert_called "sudo dscl . -create /Users/tester UserShell $STUBS/zsh"
}

test_setup_shell_leaves_zsh_login_shell_alone() {
	omz_installed
	stub zsh
	stub dscl 'echo "UserShell: $STUBS/zsh"'
	run mk setup-shell
	assert_ok
	assert_not_called "sudo"
	assert_not_called "git clone"
}

test_setup_shell_installs_omz_before_its_plugins() {
	stub zsh
	stub dscl 'echo "UserShell: $STUBS/zsh"'
	stub git '[ "$1" = clone ] && mkdir -p "${!#}"; exit 0'
	run mk setup-shell
	assert_ok
	assert_before "ohmyzsh/master/tools/install.sh" "git clone https://github.com/zsh-users/zsh-autosuggestions.git"
}

test_setup_shell_skips_omz_install_when_present() {
	omz_installed
	stub zsh
	stub dscl 'echo "UserShell: $STUBS/zsh"'
	run mk setup-shell
	assert_ok
	assert_out "Oh My Zsh already installed."
	assert_not_called "ohmyzsh/master/tools/install.sh"
}

test_setup_shell_installs_missing_omz_plugins() {
	stub zsh
	stub dscl 'echo "UserShell: $STUBS/zsh"'
	run mk setup-shell
	assert_ok
	assert_called "git clone https://github.com/zsh-users/zsh-autosuggestions.git $HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions"
	assert_called "git clone https://github.com/zsh-users/zsh-syntax-highlighting.git"
}
