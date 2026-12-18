# Test helpers, sourced by run.sh for each test.
#
# Every test gets a fresh sandbox: a throwaway $HOME holding a copy of the repo at
# ~/.local/share/chezmoi, and a stubs dir first on PATH. Stubs stand in for
# anything that touches the system or network (sudo, git, curl, nix, brew...):
# they log "name args" to $CALLS and run an optional body. uname is stubbed too,
# so macOS paths run on Linux CI: set FAKE_OS / FAKE_ARCH to switch.

REPO_SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
FIXTURES="$REPO_SRC/tests/fixtures"
MAKE_BIN=$(command -v make)

setup_sandbox() {
	SANDBOX=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-test.XXXXXX")
	SANDBOX=$(cd "$SANDBOX" && pwd -P)
	REPO="$SANDBOX/home/.local/share/chezmoi"
	export SANDBOX FIXTURES HOME="$SANDBOX/home" USER=tester
	export STUBS="$SANDBOX/stubs" CALLS="$SANDBOX/calls"
	mkdir -p "$STUBS" "$REPO/.git" "$REPO/flox/main/.flox" "$REPO/flox/work/.flox"
	: >"$CALLS"
	cp -R "$REPO_SRC/Makefile" "$REPO_SRC/make" "$REPO_SRC/scripts" "$REPO_SRC/configs" \
		"$REPO_SRC/install.sh" "$REPO_SRC/bootstrap.sh" "$REPO_SRC/.env.example" "$REPO/"
	write_env work

	export PATH="$STUBS:/usr/bin:/bin:/usr/sbin:/sbin"
	# System locations, pointed at empty sandbox dirs (see make/vars.mk, make/nix-darwin.mk,
	# scripts/brew-preflight.sh). Tests create files there to simulate an installed tool.
	export DARWIN_PATHS="$SANDBOX/system/bin" FLOX_PATHS="$SANDBOX/flox/bin" \
		NIX_SEARCH="$SANDBOX/nix-profile/bin/nix" NIX_STORE="$SANDBOX/nix/store" \
		DARWIN_REBUILD_PATHS="$SANDBOX/system/bin/darwin-rebuild" BREW_TAPS_DIR="$SANDBOX/Taps" \
		PL_FONTS_TMP="$SANDBOX/pl-fonts" XCODE_APP="$SANDBOX/Xcode.app" \
		BREW_BIN="$SANDBOX/brew/bin/brew" APPS_DIR="$SANDBOX/Applications"
	export FAKE_OS=Darwin FAKE_ARCH=arm64
	stub uname 'case "$1" in -m) echo "$FAKE_ARCH" ;; *) echo "$FAKE_OS" ;; esac' quiet
	local c
	for c in sudo git curl xcode-select dscl installer npx hdiutil codesign; do stub "$c"; done
	github_ssh_as tester
}

# stub_at DIR NAME [BODY] [quiet]: a fake command that logs its call, then runs BODY.
stub_at() {
	local log="echo \"$2 \$*\" >>\"\$CALLS\""
	[ "${4:-}" = quiet ] && log=:
	mkdir -p "$1"
	printf '#!/bin/bash\n%s\n%s\n' "$log" "${3:-}" >"$1/$2"
	chmod +x "$1/$2"
}
stub() { stub_at "$STUBS" "$@"; }

# github_ssh_as USER: `ssh -T git@github...` greets USER, like GitHub (exit 1).
github_ssh_as() {
	stub ssh "echo \"Hi $1! You've successfully authenticated, but GitHub does not provide shell access.\"; exit 1"
}

# write_env PROFILE [LINE...]: the repo's .env.
write_env() {
	printf 'GIT_USER=tester\nPROFILE=%s\n' "$1" >"$REPO/.env"
	shift
	[ $# -eq 0 ] || printf '%s\n' "$@" >>"$REPO/.env"
}

# run CMD...: capture combined output in $out and the exit code in $status.
run() { out=$("$@" 2>&1) && status=0 || status=$?; }
mk() { "$MAKE_BIN" -s --no-print-directory -C "$REPO" "$@"; }
# mk_with RULES TARGET...: make with extra rules (macOS make 3.81 has no --eval).
mk_with() {
	printf '%s\n' "$1" >"$SANDBOX/extra.mk"
	shift
	mk -f Makefile -f "$SANDBOX/extra.mk" "$@"
}
# mk_var NAME: a make variable's value. mk_path: PATH as recipes see it.
mk_var() { mk_with "_var: ; @echo '\$($1)'" _var; }
mk_path() { mk_with '_path: ; @echo "$$PATH"' _path; }

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
skip() { printf 'SKIP: %s\n' "$*"; exit 3; }
need() { command -v "$1" >/dev/null 2>&1 || skip "$1 not installed"; }

assert_ok() { [ "$status" = 0 ] || fail "exit $status, want 0. Output:"$'\n'"$out"; }
assert_failed() { [ "$status" != 0 ] || fail "exit 0, want failure. Output:"$'\n'"$out"; }
assert_eq() { [ "$1" = "$2" ] || fail "want '$1'"$'\n'"got  '$2'"; }
assert_out() { [[ "$out" == *"$1"* ]] || fail "output lacks '$1'. Output:"$'\n'"$out"; }
assert_not_out() { [[ "$out" != *"$1"* ]] || fail "output has '$1'. Output:"$'\n'"$out"; }
assert_called() { grep -qF -- "$1" "$CALLS" || fail "no call with '$1'. Calls:"$'\n'"$(cat "$CALLS")"; }
assert_not_called() { ! grep -qF -- "$1" "$CALLS" || fail "unexpected call with '$1'. Calls:"$'\n'"$(cat "$CALLS")"; }
assert_file() { [ -e "$1" ] || fail "missing $1"; }
assert_no_file() { [ ! -e "$1" ] && [ ! -L "$1" ] || fail "should not exist: $1"; }
assert_link() { assert_eq "$2" "$(readlink "$1")"; }
# assert_before A B: the first call with A comes before the first call with B.
assert_before() {
	local a b
	a=$(grep -nF -- "$1" "$CALLS" | head -1 | cut -d: -f1)
	b=$(grep -nF -- "$2" "$CALLS" | head -1 | cut -d: -f1)
	[ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ] ||
		fail "want '$1' before '$2'. Calls:"$'\n'"$(cat "$CALLS")"
}
