# check-env, PATH, and how the setup/update chains are wired.

test_check_env_fails_without_env_file() {
	rm "$REPO/.env"
	run mk check-env
	assert_failed
	assert_out ".env file not found"
}

test_check_env_requires_git_user() {
	printf 'PROFILE=work\n' >"$REPO/.env"
	run mk check-env
	assert_failed
	assert_out "GIT_USER is not set"
}

test_check_env_rejects_unknown_profile() {
	write_env prod
	run mk check-env
	assert_failed
	assert_out "PROFILE must be 'main' or 'work'"
}

test_check_env_accepts_valid_env() {
	run mk check-env
	assert_ok
	assert_out "Config: profile=work git_user=tester"
}

test_path_on_mac_has_system_dirs_first_and_local_bin_once() {
	run mk_with $'_nested: ; @$(MAKE) -s --no-print-directory -f Makefile -f $(SANDBOX)/extra.mk _path\n_path: ; @echo "$$PATH"' _nested
	assert_ok
	[[ "$out" == "$DARWIN_PATHS:"* ]] || fail "PATH should start with $DARWIN_PATHS: $out"
	assert_eq 1 "$(tr : '\n' <<<"$out" | grep -cx "$HOME/.local/bin")"
}

test_path_on_linux_skips_mac_dirs() {
	FAKE_OS=Linux
	run mk_path
	assert_ok
	assert_not_out "$DARWIN_PATHS"
	assert_out "$HOME/.local/bin"
}

# The make database: every target, with its prerequisites.
make_db() { "$MAKE_BIN" -pn --no-print-directory -C "$REPO" check-env 2>/dev/null; }
deps_of() { sed -n "s/^$1: *//p" <<<"$db" | head -1; }
phony=""
is_target() { [[ " $phony " == *" $1 "* ]]; }

load_db() {
	db=$(make_db)
	phony=$(sed -n 's/^\.PHONY: *//p' <<<"$db" | tr '\n' ' ')
}

test_setup_and_update_chains_name_only_real_targets() {
	load_db
	local chain d deps
	for chain in setup mac-setup linux-setup update mac-update linux-update; do
		is_target "$chain" || fail "$chain is not a target"
		deps=$(deps_of "$chain")
		[ -n "$deps" ] || fail "$chain has no prerequisites"
		for d in $deps; do
			is_target "$d" || fail "$chain needs '$d', which is not a target"
		done
	done
}

test_public_targets_exist() {
	load_db
	local t
	for t in setup update setup-chezmoi update-chezmoi install-chezmoi \
		install-nix-darwin darwin-switch darwin-build nix-flake-update brew-taps-update brew-cleanup-preview \
		setup-shell setup-zellij update-oh-my-zsh-plugins \
		setup-flox-config refresh-flox-config install-flox upgrade-flox install-direnv \
		install-zellij install-orion setup-claude-config clone-dev-setup setup-notes update-repos \
		setup-zr-worktrees install-xcode install-powerline-fonts setup-iterm2-shell-integration \
		select-ide setup-zed-config rex-install rex-check rex-pull rex-apply \
		setup-git-ssh check-github-ssh check-env print-variables lint test help clean; do
		is_target "$t" || fail "missing target: $t"
	done
}

# assert_order "DEPS" A B: A comes before B in a prerequisite list.
assert_order() {
	local deps=" $1 " a b
	[[ "$deps" == *" $2 "* && "$deps" == *" $3 "* ]] || fail "'$2' and '$3' should both be in: $1"
	a=${deps%% $2 *} b=${deps%% $3 *}
	[ ${#a} -lt ${#b} ] || fail "'$2' should come before '$3' in: $1"
}

test_mac_setup_order() {
	load_db
	local deps
	deps=$(deps_of mac-setup)
	assert_order "$deps" request-sudo install-flox
	# A missing GitHub key should stop setup before the long nix-darwin switch.
	assert_order "$deps" check-github-ssh _install-nix-darwin-soft
	assert_order "$deps" check-github-ssh clone-dev-setup
	assert_order "$deps" install-flox _install-nix-darwin-soft
	# An existing Mac must build the current flake.lock.
	assert_order "$deps" _pull-dotfiles _install-nix-darwin-soft
	# chezmoi comes from nix-darwin, with install-chezmoi as the fallback.
	assert_order "$deps" _install-nix-darwin-soft install-chezmoi
	assert_order "$deps" install-chezmoi setup-chezmoi
	# dev_setup provides zsh_work for the ~/zr setup.
	assert_order "$deps" clone-dev-setup setup-zr-worktrees
}

test_linux_setup_order() {
	load_db
	local deps
	deps=$(deps_of linux-setup)
	assert_order "$deps" install-chezmoi setup-chezmoi
	assert_order "$deps" install-flox setup-flox-config
	assert_order "$deps" check-github-ssh clone-dev-setup
}

test_mac_update_switches_last() {
	load_db
	local deps
	deps=$(deps_of mac-update)
	assert_eq darwin-switch "${deps##* }"
	assert_order "$deps" _rex-check-advisory update-chezmoi
}

test_setup_flox_config_needs_profile_env() {
	run mk setup-flox-config
	assert_ok
	assert_out "Flox environment found for profile 'work'"
	rmdir "$REPO/flox/work/.flox"
	run mk setup-flox-config
	assert_failed
	assert_out "No flox environment"
}
