# GitHub SSH (scripts/github-ssh.sh, make/ssh.mk): GIT_SSH_KEY / GIT_SSH_AGENT
# routing, the login check, and skipping private repos until SSH works.

repos() { write_env work "DEV_SETUP_REPO=git@github.com:tester/dev_setup.git" "OBSIDIAN_NOTES_REPO=git@github.com:tester/brain.git" "$@"; }
key() { mkdir -p "$HOME/.ssh/keys"; touch "$HOME/.ssh/keys/gh"; }
no_github_ssh() { stub ssh 'echo "git@github.com: Permission denied (publickey)."; exit 255'; }
host_file() { cat "$HOME/.ssh/config.d/github-tester"; }

# ---- check ----

test_check_passes_when_github_greets_git_user() {
	run mk check-github-ssh
	assert_ok
	assert_out "GitHub SSH OK as tester."
	assert_called "ssh -T -o StrictHostKeyChecking=accept-new git@github.com"
}

test_check_explains_a_missing_key() {
	no_github_ssh
	run mk check-github-ssh
	assert_failed
	assert_out "does not log in as 'tester'"
	assert_out "Permission denied (publickey)"
	assert_out "GIT_SSH_AGENT=1password"
}

test_check_fails_when_logged_in_as_someone_else() {
	github_ssh_as work-bot
	run mk check-github-ssh
	assert_failed
}

# ---- skipping private repos until SSH works ----

# The fresh work Mac: no personal key yet. Setup goes on and says what's left.
test_setup_skips_private_repos_without_ssh_and_reports_them() {
	repos
	no_github_ssh
	stub chezmoi
	stub rexpad
	run mk clone-dev-setup setup-notes setup-zr-worktrees setup-claude-config _report-missing-repos
	assert_ok
	assert_out "Skipping cloning dev_setup; run make again once GitHub SSH works."
	assert_out "Skipping cloning notes"
	assert_out "Skipping ~/zr setup"
	assert_out "Not cloned yet: git@github.com:tester/dev_setup.git git@github.com:tester/brain.git"
	assert_not_called "git clone"
}

test_setup_clones_private_repos_once_ssh_works() {
	repos
	run mk clone-dev-setup setup-notes _report-missing-repos
	assert_ok
	assert_called "git clone git@github.com:tester/dev_setup.git $HOME/dev_setup"
	assert_called "git clone git@github.com:tester/brain.git $HOME/brain"
}

test_already_cloned_repos_need_no_ssh() {
	repos
	mkdir "$HOME/dev_setup" "$HOME/brain"
	no_github_ssh
	run mk clone-dev-setup setup-notes _report-missing-repos
	assert_ok
	assert_not_out "Skipping"
	assert_not_out "Not cloned yet"
	assert_not_called "ssh"
}

test_update_repos_skips_pulls_without_ssh() {
	repos
	mkdir "$HOME/dev_setup" "$HOME/brain"
	no_github_ssh
	run mk update-repos
	assert_ok
	assert_out "Skipping repo updates"
	assert_not_called "pull"
}

test_update_repos_checks_ssh_once() {
	repos
	mkdir "$HOME/dev_setup" "$HOME/brain"
	run mk update-repos
	assert_ok
	assert_eq 1 "$(grep -c "^ssh " "$CALLS")"
	assert_eq 2 "$(grep -c "pull --rebase" "$CALLS")"
}

# ---- GIT_SSH_KEY routing ----

test_key_file_routes_user_repos_through_own_host() {
	repos "GIT_SSH_KEY=~/.ssh/keys/gh"
	key
	printf 'Host *\n    IdentityAgent corp.sock\n' >"$HOME/.ssh/config"
	run mk check-github-ssh
	assert_ok
	assert_called "git@github-tester"
	# Only the key, never the machine's agent.
	[[ "$(host_file)" == *"IdentityFile \"$HOME/.ssh/keys/gh\""*"IdentitiesOnly yes"*"IdentityAgent none"* ]] ||
		fail "bad host file: $(host_file)"
	# Include first; the rest of ~/.ssh/config is kept.
	assert_eq $'Include ~/.ssh/config.d/*\nHost *\n    IdentityAgent corp.sock' "$(cat "$HOME/.ssh/config")"
	assert_eq $'[url "git@github-tester:tester/"]\n\tinsteadOf = git@github.com:tester/' \
		"$(cat "$HOME/.config/dotfiles/gitconfig")"
}

test_missing_key_file_warns_and_setup_goes_on() {
	repos "GIT_SSH_KEY=~/.ssh/keys/gh"
	no_github_ssh
	run mk clone-dev-setup
	assert_ok
	assert_out "GIT_SSH_KEY file $HOME/.ssh/keys/gh not found"
	assert_out "Skipping cloning dev_setup"
}

test_setup_is_idempotent() {
	repos "GIT_SSH_KEY=~/.ssh/keys/gh"
	key
	run mk setup-git-ssh
	run mk setup-git-ssh
	assert_ok
	assert_eq 'Include ~/.ssh/config.d/*' "$(cat "$HOME/.ssh/config")"
}

test_unsetting_key_removes_routing() {
	repos "GIT_SSH_KEY=~/.ssh/keys/gh"
	key
	run mk setup-git-ssh
	repos
	run mk setup-git-ssh
	assert_ok
	assert_no_file "$HOME/.ssh/config.d/github-tester"
	assert_no_file "$HOME/.config/dotfiles/gitconfig"
}

# ---- 1Password ----

op_has_key() { stub op '[ "$1" = read ] && echo "ssh-ed25519 AAAAtest tester@github"'; }

test_1password_agent_and_public_key_from_op() {
	repos "GIT_SSH_AGENT=1password" "GIT_SSH_KEY=op://Personal/GitHub SSH Key/public key"
	op_has_key
	run mk check-github-ssh
	assert_ok
	assert_called "op read op://Personal/GitHub SSH Key/public key"
	assert_eq "ssh-ed25519 AAAAtest tester@github" "$(cat "$HOME/.ssh/github-tester.pub")"
	[[ "$(host_file)" == *"IdentityFile \"$HOME/.ssh/github-tester.pub\""* ]] || fail "$(host_file)"
	[[ "$(host_file)" == *"IdentityAgent \"$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock\""* ]] ||
		fail "$(host_file)"
	assert_not_out "UseKeychain"
}

test_1password_agent_socket_on_linux() {
	FAKE_OS=Linux
	repos "GIT_SSH_AGENT=1password" "GIT_SSH_KEY=op://Personal/GitHub SSH Key/public key"
	op_has_key
	run mk setup-git-ssh
	assert_ok
	[[ "$(host_file)" == *"IdentityAgent \"$HOME/.1password/agent.sock\""* ]] || fail "$(host_file)"
}

# A fresh Mac: 1Password isn't installed or signed in on the first run.
test_1password_not_ready_skips_private_repos() {
	repos "GIT_SSH_AGENT=1password" "GIT_SSH_KEY=op://Personal/GitHub SSH Key/public key"
	no_github_ssh
	run mk clone-dev-setup
	assert_ok
	assert_out "couldn't read op://Personal/GitHub SSH Key/public key with the 1Password CLI"
	assert_out "Skipping cloning dev_setup"
	assert_no_file "$HOME/.ssh/github-tester.pub"
	assert_not_called "git clone"
}

test_1password_signed_out_reuses_last_public_key() {
	repos "GIT_SSH_AGENT=1password" "GIT_SSH_KEY=op://Personal/GitHub SSH Key/public key"
	stub op 'exit 1'
	mkdir -p "$HOME/.ssh"
	echo "ssh-ed25519 AAAAold" >"$HOME/.ssh/github-tester.pub"
	run mk setup-git-ssh
	assert_ok
	assert_out "using the copy from last time"
	[[ "$(host_file)" == *"github-tester.pub"* ]] || fail "$(host_file)"
}

test_script_rejects_unknown_command() {
	run env GIT_USER=tester bash "$REPO/scripts/github-ssh.sh" bogus
	assert_eq 2 "$status"
}
