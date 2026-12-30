# dotfiles

[![Test](https://github.com/sudovinh/dotfiles/actions/workflows/test.yml/badge.svg)](https://github.com/sudovinh/dotfiles/actions/workflows/test.yml)

My macOS and Linux setup. One command sets up a new machine, and the same command keeps it current.

```bash
curl -fsSL https://raw.githubusercontent.com/sudovinh/dotfiles/main/install.sh | bash
```

## What's inside

| Area | Tool | Where |
|------|------|-------|
| Dotfiles | [chezmoi](https://chezmoi.io) | [`dot/`](dot) |
| CLI packages | [Flox](https://flox.dev) | [`flox/`](flox) |
| macOS system + apps | [nix-darwin](https://github.com/nix-darwin/nix-darwin) + declarative [Homebrew](https://brew.sh) | [`flake.nix`](flake.nix), [`hosts/`](hosts), [`modules/`](modules) |
| Shell | zsh, [Oh My Zsh](https://ohmyz.sh), [Atuin](https://atuin.sh), direnv | [`dot/dot_zshrc.tmpl`](dot/dot_zshrc.tmpl), [`zsh-helper/`](zsh-helper) |
| Terminal | Rex (plugins via [Amber](https://github.com/rawnly/amber)) | [`dot/private_dot_config/rex/`](dot/private_dot_config/rex), [`configs/rex/`](configs/rex) |
| Editor | [Zed](https://zed.dev) | [`dot/private_dot_config/private_zed/`](dot/private_dot_config/private_zed) |
| AI | Claude Code settings, MCP servers, skills | [`scripts/claude-setup.sh`](scripts/claude-setup.sh) |
| Glue | `make` | [`Makefile`](Makefile), [`make/`](make) |

## Install

The one-liner above installs git and make, clones this repo to `~/.local/share/chezmoi`,
asks for a profile and your GitHub username, then runs `make`. To skip the prompts:

```bash
curl -fsSL https://raw.githubusercontent.com/sudovinh/dotfiles/main/install.sh | PROFILE=work GIT_USER=you bash
```

Or by hand:

```bash
git clone git@github.com:sudovinh/dotfiles.git ~/.local/share/chezmoi
cd ~/.local/share/chezmoi
make            # macOS (asks for .env on first run)
./bootstrap.sh  # Linux: installs make, git and curl first, then runs make
```

Setting up a new Mac? Read [docs/new-machine.md](docs/new-machine.md) first. It lists
what to do before the first run.

## Usage

```bash
make            # install what's missing, pull, apply everything (safe to re-run)
make update     # bump Homebrew taps and flox packages, then make
make claude     # Claude Code config only
make help       # every other target
```

## Configuration

`.env` (created on first run, see [`.env.example`](.env.example)):

| Variable | |
|----------|---|
| `GIT_USER` | GitHub username (required) |
| `PROFILE` | `main` (personal) or `work` (required) |
| `DEV_SETUP_REPO` | Private repo with extra shell config and Claude settings |
| `OBSIDIAN_NOTES_REPO` | Notes repo, cloned to `~` |
| `GIT_SSH_KEY`, `GIT_SSH_AGENT` | SSH key for your GitHub repos, e.g. from 1Password |

The profile picks the Homebrew apps, the Flox environment, the Claude settings and the git email.

## Layout

```
dot/        chezmoi source, applied to ~
flox/       Flox environments: main/, work/
hosts/      nix-darwin hosts (common, main, work)
modules/    nix-darwin modules: homebrew/, macos-defaults
pkgs/       custom Nix packages
configs/    chezmoi profile configs, Rex settings
zsh-helper/ aliases and functions sourced by ~/.zshrc
make/       Makefile modules
scripts/    setup scripts called by make and chezmoi
tests/      test suite (make test)
docs/       the details
```

## Docs

- [New machine](docs/new-machine.md): before the first run, Linux notes
- [macOS: nix-darwin and Homebrew](docs/macos.md): adding apps, updates, rollback
- [Dotfiles, shell and packages](docs/dotfiles.md): chezmoi, Flox, zsh, git worktrees, Claude Code
- [Rex](docs/rex.md): install, settings sync, plugins, keys
- [Troubleshooting](docs/troubleshooting.md)
