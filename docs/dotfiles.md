# Dotfiles, shell and packages

## chezmoi

The repo is chezmoi's source (`~/.local/share/chezmoi`); `dot/` is its root. Templates use the
profile's data from `configs/chezmoi/<profile>.toml` (email, profile).

| File | Notes |
|------|-------|
| `~/.zshrc` | Oh My Zsh, zsh-helper, Flox, Atuin, direnv; sources `dev_setup/zsh_main` or `zsh_work` |
| `~/.zprofile`, `~/.zshenv` | PATH (nix-darwin, the `claude` shim) |
| `~/.gitconfig`, `~/.gitignore_global` | email from the profile |
| `~/.atuin/config.toml` | shell history |
| `~/.config/zed/settings.json` | Zed |
| `~/.config/zellij/config.kdl` | Zellij |
| `~/.config/rex/` | Rex keys and board, see [rex.md](rex.md) |
| `~/.local/bin/` | `git-clone-bare-for-worktrees`, `wt-add`, `chezmoi-session-sync`, `tm-backup` |
| `~/.oh-my-zsh`, `~/.local/share/zsh-custom` (plugins) | cloned by chezmoi (`dot/.chezmoiexternal.toml`), pulled weekly |

`dot/.chezmoiignore` skips files by profile. For example, only `main` gets
`~/.pi/agent/models.json` (Pi's Ollama provider, URL from `~/dev_setup/pi/ollama_url`).

`chezmoi add` and `edit` commit but don't push: review, then `chezmoi git push`. `make` installs
a pre-commit hook that runs gitleaks (`make install-git-hooks`).

## Flox

CLI packages per profile, activated in every shell:

- `flox/main/`: go, kubectl, k9s, gh, jq, …
- `flox/work/`: main's set plus work tools

Add a package with `flox install <pkg> --dir flox/<profile>` (or edit the manifest), and commit
the manifest and lock. `make update` runs `flox update` on the active profile.
`make upgrade-flox` upgrades the Flox CLI; set `FLOX_VERSION` in `.env` to pin it.

## Shell

- zsh is the login shell (`make setup-shell`), with Oh My Zsh, zsh-autosuggestions and
  zsh-syntax-highlighting
- `zsh-helper/`: aliases, functions and worktree helpers, sourced by `~/.zshrc`
- Atuin for history search (Ctrl-R), direnv for per-directory environments

## Git worktrees

A bare-repo layout for working on several branches without stashing:

```bash
git-clone-bare-for-worktrees git@github.com:org/repo.git ~/projects/repo
```

This makes a `.bare/` directory and a `.git` file; worktrees go next to them.
In plain repos, `wt-add <name>` puts worktrees in `~/code/.worktrees/<repo>/<name>`.
On `PROFILE=work`, `make` also runs `work-init` from dev_setup, if defined.

## Claude Code

`make claude` runs `scripts/claude-setup.sh`. From `dev_setup/claude/` it:

- writes `~/.claude/settings.json` from `claude_settings_local_<profile>.json`, keeping permissions
  and plugins added during sessions (and copies the result back to dev_setup)
- sets MCP servers in `~/.claude.json` from `claude_mcp_<profile>.json`
- writes `~/.claude/CLAUDE.md` from `claude_memory.md` plus `claude_memory_<profile>.md`
- links `agents/`, `commands/` and `skills/` (and their `_<profile>` variants)

It also installs the skill packages listed at the top of the script (updated at most once a day),
the rexpad skill and the `no-mistakes` CLI.

The `claude` shim in `~/.local/shims` runs `make claude` before every launch and only runs the
Flox-managed Claude Code.

## make

`make` runs one list of steps per OS (`SETUP_STEPS` in the `Makefile`); each step is idempotent.
The modules are in `make/`. `make help` lists the targets that have a `##` comment.
`make test` runs `tests/run.sh`, which runs each target against stubs in a throwaway home.
`make test-templates` renders the dotfiles for both profiles with real chezmoi.
CI runs both on Linux for every push, plus a gitleaks scan. The macOS tests and nix-darwin builds
run when their files change, and weekly.
