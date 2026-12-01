#!/bin/bash
# Install Amber, the Rex plugin manager (github.com/rawnly/amber). Update it with `amber self-update`.
set -euo pipefail

if [ -e "$HOME/.local/share/rex/amber" ]; then
  echo "Amber already installed."
  exit 0
fi

# Piping stdout through cat skips the installer's directory prompt.
curl -fsSL https://raw.githubusercontent.com/rawnly/amber/main/install.sh | sh | cat
