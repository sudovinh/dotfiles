# First run without .env: make asks for it (scripts/setup-env.sh), then goes on.

# first_run ANSWERS GOAL: make GOAL with no .env, answering on stdin.
# print-variables stands in for setup, which would run everything.
first_run() {
	rm "$REPO/.env"
	run mk ENV_GOALS=print-variables "$2" <<<"$1"
}

test_first_run_asks_and_writes_env() {
	first_run $'work\noctocat\ngit@github.com:octocat/dev_setup.git\n' print-variables
	assert_ok
	assert_out "No .env yet"
	assert_out "OBSIDIAN_NOTES_REPO   (optional)"
	grep -qx "PROFILE=work" "$REPO/.env" || fail "PROFILE not written"
	grep -qx "GIT_USER=octocat" "$REPO/.env" || fail "GIT_USER not written"
	grep -qx "DEV_SETUP_REPO=git@github.com:octocat/dev_setup.git" "$REPO/.env" || fail "repo not written"
	grep -q "^# OBSIDIAN_NOTES_REPO=" "$REPO/.env" || fail "skipped repo should stay commented out"
	# make restarted and read the new .env.
	assert_out "GIT_USER:             octocat"
	assert_out "DEV_SETUP_REPO:       git@github.com:octocat/dev_setup.git"
}

test_first_run_rejects_bad_answers() {
	first_run $'prod\n' print-variables
	assert_out "PROFILE must be main or work"
	assert_no_file "$REPO/.env"
	first_run $'main\nnot a user\n' print-variables
	assert_out "GIT_USER must be a GitHub username"
	assert_no_file "$REPO/.env"
	first_run $'main\noctocat\nbad url; rm x\n' print-variables
	assert_out "not a git URL"
	assert_no_file "$REPO/.env"
}

test_env_from_environment_asks_nothing() {
	rm "$REPO/.env"
	run env PROFILE=main GIT_USER=octocat OBSIDIAN_NOTES_REPO=git@github.com:octocat/brain.git \
		bash "$REPO/scripts/setup-env.sh" </dev/null
	assert_ok
	assert_not_out "No .env yet"
	grep -qx "OBSIDIAN_NOTES_REPO=git@github.com:octocat/brain.git" "$REPO/.env" || fail "repo not written"
}

test_existing_env_is_left_alone() {
	run mk ENV_GOALS=print-variables print-variables </dev/null
	assert_ok
	assert_not_out "No .env yet"
	assert_out "GIT_USER:             tester"
}

test_other_goals_do_not_ask() {
	rm "$REPO/.env"
	run mk check-env </dev/null
	assert_failed
	assert_not_out "No .env yet"
	assert_out "Run 'make' to create it"
}

test_setup_goals_create_env() {
	local goal goals
	goals=$(mk_var ENV_GOALS)
	for goal in setup update; do
		[[ " $goals " == *" $goal "* ]] || fail "$goal should create a missing .env (ENV_GOALS: $goals)"
	done
}
