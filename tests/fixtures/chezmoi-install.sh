# Stand-in for the get.chezmoi.io script, run as: sh -c "$script" -- -b DIR
# Installs a chezmoi that logs its calls.
mkdir -p "$2"
printf '#!/bin/sh\necho "chezmoi $*" >>"$CALLS"\n' >"$2/chezmoi"
chmod +x "$2/chezmoi"
