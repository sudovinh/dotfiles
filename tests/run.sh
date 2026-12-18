#!/bin/bash
# Run the tests: tests/run.sh [filter]   (filter matches a test or file name)
# Each test_* function in tests/*.test.sh runs in its own subshell and sandbox
# (see lib.sh). Set DOTFILES_TEST_KEEP=1 to keep sandboxes for debugging.

# Start from a clean environment so the host's settings can't leak in.
if [ -z "${DOTFILES_TEST_CLEAN:-}" ]; then
	# chezmoi renders the dotfile templates in some tests; skipped if not installed.
	exec env -i DOTFILES_TEST_CLEAN=1 DOTFILES_TEST_KEEP="${DOTFILES_TEST_KEEP:-}" \
		CHEZMOI_BIN="$(command -v chezmoi)" \
		PATH=/usr/bin:/bin:/usr/sbin:/sbin TMPDIR="${TMPDIR:-/tmp}" LC_ALL=C \
		/bin/bash "$0" "$@"
fi

dir=$(cd "$(dirname "$0")" && pwd)
filter=${1:-}
passed=0 skipped=0 failed=()

for file in "$dir"/*.test.sh; do
	name=$(basename "$file" .test.sh)
	for t in $(bash -c 'source "$1"; declare -F' _ "$file" | awk '$3 ~ /^test_/ {print $3}'); do
		[ -z "$filter" ] || [[ "$name:$t" == *"$filter"* ]] || continue
		log=$(
			source "$dir/lib.sh"
			source "$file"
			setup_sandbox
			[ -n "$DOTFILES_TEST_KEEP" ] && echo "sandbox: $SANDBOX" ||
				trap 'rm -rf -- "$SANDBOX"' EXIT
			"$t" 2>&1
		) && rc=0 || rc=$?
		case $rc in
		0) passed=$((passed + 1)); echo "ok   $name: $t" ;;
		3) skipped=$((skipped + 1)); echo "skip $name: $t (${log#SKIP: })" ;;
		*)
			failed+=("$name: $t")
			echo "FAIL $name: $t"
			printf '%s\n' "$log" | sed 's/^/     /'
			;;
		esac
	done
done

echo
echo "$passed passed, $skipped skipped, ${#failed[@]} failed"
[ ${#failed[@]} -eq 0 ]
