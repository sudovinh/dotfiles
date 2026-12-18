# Troubleshooting

**`make` asks for GIT_USER or PROFILE.** There's no `.env` yet. Answer the prompts, or
`cp .env.example .env` and fill it in.

**Private repos were skipped.** GitHub SSH isn't working yet. Check with `make check-github-ssh`,
fix the key (see `GIT_SSH_KEY` in `.env.example`), then run `make` again.

**nix-darwin failed, but the rest of setup ran.** Setup keeps going so your dotfiles still
apply. Fix the error (often a cask or the CA bundle; see [new-machine.md](new-machine.md)),
then run `make darwin-switch`.

**A dev_setup pull failed.** `make` only warns. Fix the repo in `~/dev_setup` by hand
(usually a rebase conflict) and run `make` again.

**Flox environment not found.** `flox/main/` and `flox/work/` are in this repo. Run
`make setup-chezmoi` to pull and apply it.

**Where is the chezmoi source?** `~/.local/share/chezmoi` should be the repo, or a link to it:
`ls -la ~/.local/share/chezmoi`.

**MCP servers weren't set.** `dev_setup/claude/claude_mcp_<profile>.json` may be all comments;
then `make claude` sets an empty list on purpose.

**A cask is stuck at an old version.** `make update` bumps the taps. For OpenZFS, upgrade it
by hand: `brew upgrade --cask openzfs`.
