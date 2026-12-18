# Dotfiles

Idempotent macOS/Linux environment setup. Run `make` once to set up a new machine, run it again anytime to re-apply — it's always safe.

Managed with [Chezmoi](https://chezmoi.io) (dotfiles), [Flox](https://flox.dev) (CLI packages), and
[nix-darwin](https://github.com/nix-darwin/nix-darwin) (macOS system config + declarative [Homebrew](https://brew.sh) for apps).

---

## Quick Start

Before you run `make` on a new Mac:

- Install Xcode Command Line Tools: `xcode-select --install`. `make` won't wait for it, and git needs it.
- Add an SSH key to GitHub (authorize it for org SSO on work) and check `ssh -T git@github.com`.
  Every repo here clones over SSH, and 1Password's agent isn't installed until `make` runs.
- Behind a TLS-inspecting proxy, set `NIX_CA_BUNDLE` in `.env`, or nix-darwin fails and chezmoi
  (installed by it) goes missing.
- If IT installed anything with Homebrew, run `make install-flox brew-cleanup-preview`; the first
  switch removes anything not in the modules.
- Apps you installed by hand that are now casks (Zed, Kap, Wireshark, ProtonVPN…) get adopted
  before each switch (`scripts/brew-preflight.sh`). If adopting one fails, delete the app.
- The preflight also stops the switch if the full Xcode is older than the macOS major version, since
  Homebrew then fails every formula. Update Xcode, or delete it to fall back to the Command Line Tools.
  The Burp cask installs `Burp Suite.app`; delete an old `Burp Suite Community Edition.app`.
- The switch may ask for your password mid-run: `wireshark-app` and `tailscale-app` install `.pkg`
  files. Wireshark's pkg also adds ChmodBPF, a launch daemon that lets you capture packets without root.

One command (macOS or Linux). It installs git/make, clones the repo, writes `.env`, then runs setup:

```bash
curl -fsSL https://raw.githubusercontent.com/sudovinh/dotfiles/main/install.sh | bash
# or skip the prompts:
curl -fsSL https://raw.githubusercontent.com/sudovinh/dotfiles/main/install.sh | PROFILE=work GIT_USER=sudovinh bash
```

Or by hand:

```bash
# 1. Clone
git clone git@github.com:sudovinh/dotfiles.git ~/.local/share/chezmoi
cd ~/.local/share/chezmoi

# 2. Configure
cp .env.example .env
# Edit .env — set GIT_USER and PROFILE at minimum

# 3. Run
make            # macOS
./bootstrap.sh  # Linux — installs make/git/curl/fontconfig first, then runs make
```

That's it. Re-running `make` (or `./bootstrap.sh`) at any time is safe and idempotent.

> **Linux:** a fresh machine may not have `make` installed yet, so use `./bootstrap.sh` for
> the first run. It installs the apt prerequisites and then hands off to `make`. The Makefile
> auto-detects the OS (`uname -s`) and runs the Linux setup path.

---

## Configuration

Copy `.env.example` to `.env` and fill in your values:

```bash
# Required
GIT_USER=your-github-username
PROFILE=main                          # main | work

# Optional — leave commented out to skip
# DEV_SETUP_REPO=git@github.com:you/dev_setup.git
# OBSIDIAN_NOTES_REPO=git@github.com:you/second-brain.git
```

### Profiles

| Profile | Use Case |
|---------|----------|
| `main`  | Personal machine |
| `work`  | Work machine (extra devops tools, work-specific configs) |

The profile controls which nix-darwin host (Homebrew packages), Flox environment, Claude settings, and chezmoi data (`email`, `profile`) are applied. Dotfiles under `dot/` are the same for both profiles, except those `dot/.chezmoiignore` skips by `.profile`.

Pi: both profiles get the `pi` binary from nix (`pkgs/pi.nix`); only `main` gets `~/.pi/agent/models.json` with the Ollama provider (URL from `~/dev_setup/pi/ollama_url`).

---

## What Gets Set Up

### nix-darwin + Homebrew (macOS)
`flake.nix` defines `darwinConfigurations.main` and `.work`. nix-homebrew installs Homebrew itself
(still at `/opt/homebrew`) with pinned taps; nix-darwin's `homebrew` module installs the brews and casks.
- `hosts/common.nix`, `hosts/<profile>.nix` — per-host entry points
- `modules/homebrew/default.nix` — every machine; `modules/homebrew/<profile>.nix` — profile additions

Add a package by editing the module, then `make darwin-switch`. Nix comes from the Flox installer, so
flakes are enabled per command (`--extra-experimental-features 'nix-command flakes'`).
Apple's `/etc/zsh*` files are left alone; `~/.zshenv` adds `/run/current-system/sw/bin`.
On first run, `make install-nix-darwin` moves `/opt/homebrew/Library/Taps` to
`Taps.before-nix-homebrew` (nix-homebrew replaces it with pinned taps).
- `make update` bumps brew and the pinned taps (`make brew-taps-update` commits `flake.lock`; push it)
  and upgrades brews/casks.
- Cleanup is `uninstall`: brews/casks not in the modules are removed on every switch.
  `make brew-cleanup-preview` lists what would go; run it before a Mac's first switch.
- Rollback: `sudo darwin-rebuild --rollback`. It restores the previous config, not older cask versions.
- Flakes only see files git tracks: `git add` a new `.nix` file before building.
- `pkgs/` (rexpad, mj) are pinned to a commit; to bump, change `rev`, set the hashes to `""`,
  and copy the correct ones from the `make darwin-build` error.
- Apple Silicon only (`aarch64-darwin`). The username comes from `$SUDO_USER`, then `$USER` (never root);
  make passes `--impure`. Running `darwin-rebuild` yourself? Add `--impure`, and don't use a root shell.

### Chezmoi (Dotfiles)
Manages your dotfiles via templates rendered per-machine:
- `~/.zshrc` — Oh My Zsh, zsh-helper files, flox, atuin, direnv; sources `dev_setup/zsh_work` or `zsh_main` by profile
- `~/.zprofile`, `~/.gitignore_global`
- `~/.gitconfig` — email comes from the profile's chezmoi toml
- `~/.atuin/config.toml` — Atuin history
- `~/.config/zed/settings.json` — Zed settings
- `~/.config/ghostty/config`, `~/.config/zellij/config.kdl` — terminal configs
- `~/.config/rex/init.lua` — Rex keybindings (see [Rex](#rex))
- `~/.local/bin/` — `git-clone-bare-for-worktrees`, `wt-add`, `chezmoi-session-sync`, `tm-backup`

### Flox (Package Manager)
Nix-based reproducible package environments, version-controlled alongside your dotfiles:
- `flox/main/` — personal profile packages (go, kubectl, k9s, gh, jq, …)
- `flox/work/` — work profile packages (extends main + argocd, colima, ripgrep, …)

Activated automatically in your shell via `flox activate --dir`. Add packages by editing the manifest and running `make refresh-flox-config`.

### Shell
- Oh My Zsh + plugins (zsh-autosuggestions, zsh-syntax-highlighting)
- Direnv for per-directory environment variables
- Flox environment activated on shell start

### Rex
Rex (by Superlogical) has no Homebrew cask. On macOS, chezmoi installs it once from Superlogical's
stable DMG (`scripts/rex-install.sh`; run it again with `make rex-install`). Rex updates itself.
Chezmoi still writes `~/.config/rex/init.lua` on every machine. When that file changes,
`run_onchange_after_rex-reload.sh` checks it with `rex config check` and reloads Rex,
on macOS and Linux. If Rex isn't installed or running, the script says so and skips.

- macOS: installed by chezmoi or `make rex-install`.
- Linux (server only): run Superlogical's `install.sh` (shown after Discord login), then `rex server install`.

Appearance settings (theme, tab style, sidebar) live in `~/Library/Preferences/com.superlogical.rex.plist`.
`configs/rex/defaults` lists the synced keys; chezmoi writes them to Rex when that file changes.
Custom themes sync too, as `configs/rex/customThemes.json`.
Window frames, sidebar width, sessions and other per-machine state aren't synced.

- `make rex-check` — show settings changed in Rex, keys Rex renamed, and new untracked keys
- `make rex-pull` — changed a setting in Rex? Copy it into `configs/rex/defaults`, then commit
- `make rex-apply` — put Rex back to the dotfiles' values

`make update` runs `rex-check` first, so you see local changes before chezmoi applies.

On a new machine: run `make`, install Rex, then choose **Reload Config** in Rex and run `amber install`.

Plugins load through [Amber](https://github.com/rawnly/amber). Chezmoi installs it once
with its `curl` installer to `~/.local/share/rex/amber` and puts `amber` on your `PATH`.
Declare plugins in `init.lua`; the reload script runs `amber install` after each change.
Update with `amber update` and `amber self-update`.

[rex-obsidian](https://github.com/sudovinh/rex-obsidian) and
[rex-roar](https://github.com/sudovinh/rex-roar) load from their clones in `~/code/sudovinh`
when those exist, else from the latest `0.x` release.

The Rex Roar menu bar app comes from nix-darwin, through the `rex-roar` flake input. To
update it, run `nix flake update rex-roar` (or `make nix-flake-update`), then
`make darwin-switch`.

- Prefix: `Ctrl-a` (`Ctrl-a Ctrl-a` sends `Ctrl-a` to the program)
- Splits: `prefix + |` (right) / `prefix + -` (down)
- Navigation: `prefix + h/j/k/l`
- Reload config: `prefix + r`
- `Shift-Enter` sends a newline

### Zellij
`make setup-zellij` checks that it's installed. On Linux, `make install-zellij` installs it.

### Claude Code
Links settings and MCP server configs from `dev_setup` (if configured). Safe no-op if `DEV_SETUP_REPO` is not set.

### macOS Defaults
Set in `modules/macos-defaults.nix` and applied on every `make darwin-switch`. Only settings this Mac
already had are enforced; add new ones there.

---

## Make Targets

```
make                       Full idempotent setup (default)
make update                Pull latest + re-apply everything

make setup-chezmoi         Init/update chezmoi dotfiles
make update-chezmoi        Pull and apply dotfiles
make setup-shell           Install Zsh + Oh My Zsh
make setup-zellij          Verify Zellij installation
make install-flox          Install the flox CLI
make install-direnv        Install direnv
make setup-flox-config     Verify flox environment for active profile
make refresh-flox-config   Update flox packages
make upgrade-flox          Upgrade the flox CLI itself
make install-chezmoi       Install chezmoi (Linux)
make install-zellij        Install zellij (Linux)
make install-orion         Install Orion browser (Linux)
make install-powerline-fonts  Install Powerline fonts
make setup-iterm2-shell-integration  Install iTerm2 shell integration (macOS)
make install-nix-darwin    First nix-darwin install (macOS, sudo)
make darwin-switch         Apply flake: system + Homebrew (macOS, sudo)
make darwin-build          Build flake without applying
make brew-taps-update      Bump pinned Homebrew taps in flake.lock
make nix-flake-update      Update every flake input (nixpkgs, nix-darwin, taps)
make setup-claude-config   Link Claude settings + agents/commands
make rex-check             Report Rex settings drift vs dotfiles
make rex-pull              Copy Rex settings back into dotfiles
make rex-apply             Write dotfiles settings to Rex
make setup-notes           Clone Obsidian notes repo
make clone-dev-setup       Clone private dev_setup repo
make update-repos          Pull dev_setup and notes repos
make select-ide            Choose default IDE

make print-variables       Show resolved config values
make check-env             Validate .env
make lint                  Lint Makefile modules
make test                  Run the test suite (tests/, T=<filter> for some)
make help                  Show this message
```

---

## Directory Structure

```
dotfiles/
├── claude/                   # Shared Claude agents, commands, skills
├── configs/
│   ├── chezmoi/              # Profile chezmoi .toml configs + chezmoiroot
│   ├── rex/defaults          # Rex appearance settings (see Rex)
│   └── iterm2/               # iTerm2 profile export (not applied by make)
├── dot/                      # Chezmoi source — rendered and deployed to ~
│   ├── dot_zshrc.tmpl        # → ~/.zshrc
│   ├── dot_gitconfig.tmpl    # → ~/.gitconfig
│   ├── dot_local/bin/        # → ~/.local/bin/ (scripts)
│   ├── private_dot_config/   # → ~/.config/ (ghostty, rex, zed, zellij)
│   ├── run_onchange_after_rex-defaults.sh.tmpl  # Rex appearance settings
│   └── run_onchange_after_rex-reload.sh.tmpl  # checks + reloads Rex
├── docs/                     # Design notes and plans
├── flox/
│   ├── main/                 # Flox environment for personal profile
│   └── work/                 # Flox environment for work profile
├── hosts/                    # nix-darwin hosts: common.nix, main.nix, work.nix
├── make/                     # Makefile modules
├── modules/                  # nix-darwin modules (homebrew/, macos-defaults, custom-pkgs)
├── pkgs/                     # Custom Nix packages (overlay)
├── scripts/                  # rex-defaults.sh
├── zsh-helper/               # Aliases, env, functions, prompts sourced by ~/.zshrc
├── flake.nix, flake.lock     # nix-darwin flake (macOS)
├── bootstrap.sh              # Linux first-run prerequisites
├── .env.example              # Configuration template
└── Makefile
```

---

## Git Worktrees

A bare-repo workflow for working on multiple branches simultaneously without stashing.

`git-clone-bare-for-worktrees` (installed to `~/.local/bin/`) sets up any repo:

```bash
git-clone-bare-for-worktrees git@github.com:org/repo.git ~/projects/repo
```

This creates a `.bare/` + `.git` file structure; worktrees are added as siblings.

Work-specific worktree tooling (wt-create, wt-rm, envrc hooks) lives in `dev_setup` if configured.
On `PROFILE=work`, `make setup` runs `setup-zr-worktrees`, which calls `zr-worktree-init` to build `~/zr` (skipped if it exists).

---

## Updating

```bash
# Pull and re-apply everything
make update

# Or individual pieces
make update-chezmoi            # Dotfiles only
make darwin-switch             # macOS system + Homebrew
make update-oh-my-zsh-plugins  # Zsh plugins
make refresh-flox-config       # Flox packages
```

---

## Troubleshooting

**`make` fails asking for GIT_USER**
```bash
cp .env.example .env
# Set GIT_USER and PROFILE, then re-run make
```

**Flox environment not found**
The `flox/main/` and `flox/work/` directories are in this repo. If chezmoi hasn't pulled them yet:
```bash
make setup-chezmoi
make setup-flox-config PROFILE=main
```

**Chezmoi source location**
```bash
ls -la ~/.local/share/chezmoi
# Should be the actual repo (or a symlink to it)
```

**MCP merge skipped with a warning**
The `dev_setup/claude/claude_mcp_<profile>.json` file may be commented out — this is intentional and safe to ignore.
