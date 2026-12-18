# GitHub SSH: GIT_SSH_KEY routing (setup-git-ssh) and the login check (check-github-ssh).

repos() { write_env work "DEV_SETUP_REPO=git@github.com:tester/dev_setup.git" "$@"; }
key() { mkdir -p "$HOME/.ssh/keys"; touch "$HOME/.ssh/keys/gh"; }

test_ssh_check_skipped_without_private_repos() {
	run mk check-github-ssh
	assert_ok
	assert_out "skipping GitHub SSH check"
	assert_not_called "ssh"
}

test_ssh_check_passes_when_github_greets_git_user() {
	repos
	run mk check-github-ssh
	assert_ok
	assert_out "GitHub SSH OK as tester."
	assert_called "ssh -T -o StrictHostKeyChecking=accept-new git@github.com"
}

# The fresh work Mac: no personal key, so GitHub refused or saw another identity.
test_ssh_check_fails_without_the_users_key() {
	repos
	stub ssh 'echo "git@github.com: Permission denied (publickey)."; exit 255'
	run mk check-github-ssh
	assert_failed
	assert_out "does not log in as 'tester'"
	assert_out "Permission denied (publickey)"
	assert_out "GIT_SSH_KEY"
}

test_ssh_check_fails_when_logged_in_as_someone_else() {
	repos
	github_ssh_as work-bot
	run mk check-github-ssh
	assert_failed
	assert_out "does not log in as 'tester'"
}

test_ssh_check_stops_cloning() {
	repos
	stub ssh 'exit 255'
	run mk clone-dev-setup
	assert_failed
	assert_not_called "git clone"
}

test_setup_stops_before_nix_darwin_without_key() {
	repos
	stub ssh 'exit 255'
	stub nix
	run mk mac-setup
	assert_failed
	assert_out "does not log in as 'tester'"
	assert_not_called "nix"
}

test_git_ssh_key_missing_file_fails() {
	repos "GIT_SSH_KEY=~/.ssh/keys/gh"
	run mk check-github-ssh
	assert_failed
	assert_out "GIT_SSH_KEY file $HOME/.ssh/keys/gh not found"
	assert_not_called "ssh"
}

test_git_ssh_key_routes_user_repos_through_own_host() {
	repos "GIT_SSH_KEY=~/.ssh/keys/gh"
	key
	printf 'Host *\n    IdentityAgent corp.sock\n' >"$HOME/.ssh/config"
	run mk check-github-ssh
	assert_ok
	assert_called "ssh -T -o StrictHostKeyChecking=accept-new git@github-tester"
	# The host offers only the key, never the agent's identities.
	local host
	host=$(cat "$HOME/.ssh/config.d/github-tester")
	[[ "$host" == *"Host github-tester"* && "$host" == *"IdentityFile $HOME/.ssh/keys/gh"* &&
		"$host" == *"IdentitiesOnly yes"* && "$host" == *"IdentityAgent none"* ]] || fail "bad host: $host"
	# The Include goes first; the rest of ~/.ssh/config is kept.
	assert_eq $'Include ~/.ssh/config.d/*\nHost *\n    IdentityAgent corp.sock' "$(cat "$HOME/.ssh/config")"
	assert_eq $'[url "git@github-tester:tester/"]\n\tinsteadOf = git@github.com:tester/' \
		"$(cat "$HOME/.config/dotfiles/gitconfig")"
}

test_git_ssh_key_setup_is_idempotent() {
	repos "GIT_SSH_KEY=~/.ssh/keys/gh"
	key
	run mk setup-git-ssh
	run mk setup-git-ssh
	assert_ok
	assert_eq 'Include ~/.ssh/config.d/*' "$(cat "$HOME/.ssh/config")"
}

test_unsetting_git_ssh_key_removes_routing() {
	repos "GIT_SSH_KEY=~/.ssh/keys/gh"
	key
	run mk setup-git-ssh
	repos
	run mk setup-git-ssh
	assert_ok
	assert_no_file "$HOME/.ssh/config.d/github-tester"
	assert_no_file "$HOME/.config/dotfiles/gitconfig"
}
