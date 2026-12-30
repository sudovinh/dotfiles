#!/bin/bash
# Print the nix binary to use, or nothing if there is none:
#   1. nix on PATH
#   2. the first executable path given as an argument
#   3. the newest nix in the store (e.g. the one in Flox's closure)
# NIX_STORE overrides /nix/store.
set -uo pipefail

for p in "$(command -v nix 2>/dev/null)" "$@"; do
	[ -n "$p" ] && [ -x "$p" ] && { echo "$p"; exit 0; }
done

# Sort on the version, not the whole path: store paths start with a hash.
for p in "${NIX_STORE:-/nix/store}"/*-nix-2.*/bin/nix; do
	[ -x "$p" ] || continue
	v=${p##*-nix-}
	echo "${v%%/*} $p"
done | sort -V | tail -1 | cut -d' ' -f2-
