# install.sh: the curl | bash entry point.

# install [VAR=value...] [ARG...]: run install.sh with that environment and those args.
install() {
	local vars=()
	while [[ "${1:-}" == *=* ]]; do vars+=("$1"); shift; done
	run env ${vars[@]+"${vars[@]}"} bash "$REPO_SRC/install.sh" "$@"
}

# No clone yet: `git clone` copies the sandbox repo (minus .env) into place.
fresh_machine() {
	mv "$REPO" "$SANDBOX/origin"
	rm "$SANDBOX/origin/.env"
	stub git '[ "$1" = clone ] && cp -R "$SANDBOX/origin" "${!#}"; exit 0'
	stub make
}

test_install_fresh_clone_writes_env_and_runs_make() {
	fresh_machine
	install PROFILE=work GIT_USER=octo-cat
	assert_ok
	assert_called "git clone https://github.com/sudovinh/dotfiles.git $REPO"
	assert_called "git -C $REPO remote set-url origin git@github.com:sudovinh/dotfiles.git"
	grep -qx "PROFILE=work" "$REPO/.env" || fail "PROFILE not written"
	grep -qx "GIT_USER=octo-cat" "$REPO/.env" || fail "GIT_USER not written"
	grep -q "DEV_SETUP_REPO" "$REPO/.env" || fail ".env should keep the example's optional settings"
	assert_no_file "$REPO/.env.tmp"
	assert_called "make "
}

test_install_passes_args_to_make() {
	fresh_machine
	install PROFILE=main GIT_USER=octo update
	assert_ok
	assert_called "make update"
}

test_install_rejects_unknown_profile() {
	fresh_machine
	install PROFILE=prod GIT_USER=octo
	assert_failed
	assert_out "PROFILE must be main or work"
	assert_no_file "$REPO/.env"
	assert_not_called "make"
}

test_install_rejects_bad_username() {
	fresh_machine
	local bad
	for bad in 'a;touch x' '-oops' 'a b' 'a/b'; do
		install PROFILE=work "GIT_USER=$bad"
		assert_failed
		assert_out "GIT_USER must be a GitHub username"
	done
	assert_no_file "$REPO/.env"
}

test_install_existing_clone_pulls_and_keeps_env() {
	stub make
	install PROFILE=main GIT_USER=someone
	assert_ok
	assert_called "git -C $REPO pull --ff-only"
	assert_not_called "git clone"
	grep -qx "PROFILE=work" "$REPO/.env" || fail ".env was rewritten"
	assert_called "make "
}

test_install_continues_when_pull_fails() {
	stub make
	stub git 'exit 1'
	install
	assert_ok
	assert_out "Pull failed; continuing"
	assert_called "make "
}

test_install_on_linux_runs_bootstrap() {
	FAKE_OS=Linux
	stub make
	printf '#!/bin/bash\necho "bootstrap $*" >>"$CALLS"\n' >"$REPO/bootstrap.sh"
	install setup
	assert_ok
	assert_called "bootstrap setup"
	assert_not_called "make"
}

test_install_stops_when_xcode_tools_cannot_install() {
	stub xcode-select 'exit 1'
	stub make
	install
	assert_failed
	assert_out "xcode-select --install failed"
	assert_not_called "make"
}

test_install_warns_when_github_ssh_fails() {
	stub make
	stub ssh 'echo "git@github.com: Permission denied (publickey)."'
	install
	assert_ok
	assert_out "SSH to GitHub failed"
}

test_install_quiet_when_github_ssh_works() {
	stub make
	stub ssh 'echo "Hi octo! You'"'"'ve successfully authenticated, but GitHub does not provide shell access."; exit 1'
	install
	assert_ok
	assert_not_out "SSH to GitHub failed"
}
