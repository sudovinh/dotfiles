# scripts/brew-preflight.sh and scripts/rex-defaults.sh.

# ---- brew-preflight.sh ----

preflight() { run bash "$REPO/scripts/brew-preflight.sh" "$SANDBOX/Brewfile"; }
macos() { stub sw_vers "echo $1"; }
xcode() { mkdir -p "$XCODE_APP/Contents"; stub defaults "echo $1"; }

test_preflight_skips_off_mac() {
	FAKE_OS=Linux
	macos 26.1
	xcode 10.0
	preflight
	assert_ok
	assert_eq "" "$(cat "$CALLS")"
}

test_preflight_rejects_old_xcode() {
	macos 26.1
	xcode 16.4
	preflight
	assert_failed
	assert_out "Xcode 16 is too old for macOS 26"
}

test_preflight_accepts_matching_xcode() {
	macos 26.1
	xcode 26.0
	preflight
	assert_ok
}

test_preflight_macos_15_needs_xcode_16() {
	macos 15.5
	xcode 15.4
	preflight
	assert_failed
	assert_out "Homebrew needs Xcode 16+"
}

test_preflight_macos_14_has_no_minimum() {
	macos 14.6
	xcode 13.0
	preflight
	assert_ok
}

test_preflight_without_xcode_or_brew_passes() {
	macos 26.1
	preflight
	assert_ok
}

# brew: foo is installed; bar and "baz" are casks whose apps were installed by hand.
fake_brew() {
	printf 'brew "jq"\ncask "foo"\ncask "acme/tap/bar"\ncask "baz"\ncask "qux"\n' >"$SANDBOX/Brewfile"
	cat >"$SANDBOX/casks.json" <<'EOF'
{"casks": [
  {"full_token": "acme/tap/bar", "artifacts": [{"app": ["Bar.app"]}, {"zap": []}]},
  {"full_token": "baz", "artifacts": [{"app": [{"target": "x"}, "Sub/Baz Pro.app"]}]},
  {"full_token": "qux", "artifacts": [{"app": ["Qux.app"]}]}
]}
EOF
	mkdir -p "$APPS_DIR/Bar.app" "$APPS_DIR/Baz Pro.app"
	stub_at "$(dirname "$BREW_BIN")" brew "${1:-}"'
case "$1 $2" in
"list --cask") echo foo ;;
"info --json=v2") cat "$SANDBOX/casks.json" ;;
esac'
	macos 26.1
}

test_preflight_adopts_hand_installed_apps() {
	fake_brew
	preflight
	assert_ok
	assert_called "brew info --json=v2 --cask acme/tap/bar baz qux"
	assert_called "brew install --cask --adopt acme/tap/bar"
	assert_called "brew install --cask --adopt baz"
	assert_not_called "--adopt qux"
	assert_not_called "--adopt foo"
}

test_preflight_warns_when_adopt_fails() {
	fake_brew '[ "$1" = install ] && exit 1'
	preflight
	assert_ok
	assert_out "couldn't adopt Bar.app"
}

# ---- rex-defaults.sh ----

rex_setup() {
	export REX_PREFS="$SANDBOX/rex.json"
	cp "$FIXTURES/defaults" "$STUBS/defaults"
	cat >"$REPO/configs/rex/defaults" <<'EOF'
# Test settings
Workspace.appearance        string dark
Workspace.compactTabs       bool   true
Workspace.customThemes      json   themes.json
EOF
	echo '[{"name": "night"}]' >"$REPO/configs/rex/themes.json"
}
rex() { run bash "$REPO/scripts/rex-defaults.sh" "$@"; }
hex() { printf '%s' "$1" | od -An -tx1 | tr -d ' \n'; }

test_rex_skips_off_mac() {
	FAKE_OS=Linux
	rex check
	assert_ok
	assert_out "macOS only"
}

test_rex_apply_then_check_matches() {
	rex_setup
	rex apply
	assert_ok
	assert_called "defaults write com.superlogical.rex Workspace.appearance -string dark"
	assert_called "defaults write com.superlogical.rex Workspace.compactTabs -bool true"
	assert_called "defaults write com.superlogical.rex Workspace.customThemes -data $(hex '[{"name":"night"}]')"
	rex check
	assert_ok
	assert_out "Rex settings match dotfiles."
}

test_rex_check_reports_drift() {
	rex_setup
	echo '{"Workspace.appearance": "light", "Workspace.compactTabs": true,
		"Workspace.newThing": "x", "Workspace.sidebarWidth": "200"}' >"$REX_PREFS"
	rex check
	assert_failed
	assert_out "changed  Workspace.appearance: dotfiles=dark rex=light"
	assert_out "missing  Workspace.customThemes"
	assert_out "new      Workspace.newThing"
	assert_not_out "compactTabs"
	assert_not_out "sidebarWidth"
}

test_rex_check_reports_changed_json() {
	rex_setup
	rex apply
	echo '[{"name": "day"}]' >"$REPO/configs/rex/themes.json"
	rex check
	assert_failed
	assert_out "changed  Workspace.customThemes: differs from configs/rex/themes.json"
}

test_rex_pull_copies_rex_values_into_dotfiles() {
	rex_setup
	rex apply
	"$STUBS/defaults" write com.superlogical.rex Workspace.appearance -string light
	"$STUBS/defaults" write com.superlogical.rex Workspace.customThemes -data "$(hex '[{"name":"day"}]')"
	rex pull
	assert_ok
	assert_out "updated  Workspace.appearance: dark -> light"
	assert_out "updated  Workspace.customThemes"
	grep -q '^# Test settings$' "$REPO/configs/rex/defaults" || fail "comment lost"
	grep -Eq '^Workspace\.appearance +string +light$' "$REPO/configs/rex/defaults" || fail "appearance not pulled"
	grep -Eq '^Workspace\.compactTabs +bool +true$' "$REPO/configs/rex/defaults" || fail "compactTabs changed"
	assert_eq '[{"name":"day"}]' "$(python3 -c 'import json,sys; print(json.dumps(json.load(open(sys.argv[1])), separators=(",", ":")))' "$REPO/configs/rex/themes.json")"
	rex check
	assert_ok
}

test_rex_rejects_unknown_command() {
	rex bogus
	assert_eq 2 "$status"
	assert_out "Usage:"
}

# ---- dot/private_dot_ssh/modify_private_config (chezmoi modify script) ----

ssh_modify() { run bash "$REPO_SRC/dot/private_dot_ssh/modify_private_config" <<<"$1"; }

test_ssh_config_gets_include_first_and_keeps_the_rest() {
	ssh_modify $'Host *\n    IdentityAgent corp.sock'
	assert_ok
	assert_eq $'Include ~/.ssh/config.d/*\nHost *\n    IdentityAgent corp.sock' "$out"
}

test_ssh_config_include_added_once() {
	ssh_modify $'Include ~/.ssh/config.d/*\nHost x'
	assert_eq $'Include ~/.ssh/config.d/*\nHost x' "$out"
}

test_ssh_config_created_when_missing() {
	ssh_modify ""
	assert_eq 'Include ~/.ssh/config.d/*' "$out"
}

# ---- chezmoi templates for the profiles ----

# chezmoi_cat PROFILE TARGET: what chezmoi would write to ~/TARGET.
chezmoi_cat() {
	sed -n '/^\[data\]/,$p' "$REPO_SRC/configs/chezmoi/$1.toml" >"$SANDBOX/$1.toml"
	"$CHEZMOI_BIN" --source "$REPO_SRC/dot" --destination "$HOME" --config "$SANDBOX/$1.toml" cat "$HOME/$2"
}

test_work_profile_routes_personal_repos_through_personal_key() {
	[ -x "$CHEZMOI_BIN" ] || skip "chezmoi not installed"
	run chezmoi_cat work .gitconfig
	assert_ok
	assert_out $'[url "git@github-personal:sudovinh/"]\n\tinsteadOf = git@github.com:sudovinh/'
	run chezmoi_cat work .ssh/config.d/github-personal
	assert_ok
	assert_out "Host github-personal"
	assert_out "IdentityAgent none"
}

test_main_profile_leaves_ssh_and_git_routing_alone() {
	[ -x "$CHEZMOI_BIN" ] || skip "chezmoi not installed"
	run chezmoi_cat main .gitconfig
	assert_ok
	assert_not_out "github-personal"
	run "$CHEZMOI_BIN" --source "$REPO_SRC/dot" --destination "$HOME" --config "$SANDBOX/main.toml" managed
	assert_not_out ".ssh"
}
