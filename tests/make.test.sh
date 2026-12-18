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

test_setup_and_update_steps_are_real_targets() {
	local os d
	for os in Darwin Linux; do
		FAKE_OS=$os
		load_db
		for d in $(mk_var SETUP_STEPS) $(mk_var UPDATE_STEPS); do
			is_target "$d" || fail "$os step '$d' is not a target"
		done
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
	local deps
	deps=$(mk_var SETUP_STEPS)
	assert_order "$deps" request-sudo install-flox
	# The private-repo reminder comes last.
	assert_eq _report-missing-repos "${deps##* }"
	assert_order "$deps" install-flox _install-nix-darwin-soft
	# An existing Mac must build the current flake.lock.
	assert_order "$deps" _pull-dotfiles _install-nix-darwin-soft
	# chezmoi comes from nix-darwin, with install-chezmoi as the fallback.
	assert_order "$deps" _install-nix-darwin-soft install-chezmoi
	assert_order "$deps" install-chezmoi setup-chezmoi
	# See local Rex changes before chezmoi applies over them.
	assert_order "$deps" _rex-check-advisory setup-chezmoi
	# dev_setup is current before Claude reads it, and provides zsh_work for ~/zr.
	assert_order "$deps" sync-repos claude
	assert_order "$deps" sync-repos setup-zr-worktrees
}

test_linux_setup_order() {
	FAKE_OS=Linux
	local deps
	deps=$(mk_var SETUP_STEPS)
	assert_order "$deps" install-chezmoi setup-chezmoi
	assert_order "$deps" sync-repos claude
	assert_eq _report-missing-repos "${deps##* }"
}

test_update_bumps_versions_then_runs_setup() {
	load_db
	local deps
	deps=$(deps_of update)
	assert_eq setup "${deps##* }"
	assert_order "$deps" brew-taps-update setup
	assert_order "$deps" refresh-flox-config setup
}

test_public_targets_exist() {
	load_db
	local t
	for t in setup update setup-chezmoi install-chezmoi \
		install-nix-darwin darwin-switch darwin-build nix-flake-update brew-taps-update brew-cleanup-preview \
		setup-shell update-oh-my-zsh-plugins refresh-flox-config install-flox upgrade-flox install-direnv \
		install-zellij install-orion claude setup-claude-config sync-repos setup-zr-worktrees \
		install-powerline-fonts rex-install rex-check rex-pull rex-apply \
		setup-git-ssh check-github-ssh check-env print-variables test help; do
		is_target "$t" || fail "missing target: $t"
	done
}

test_help_lists_documented_targets() {
	run mk help
	assert_ok
	assert_out "setup "
	assert_out "claude "
	assert_not_out "_report-missing-repos"
}
