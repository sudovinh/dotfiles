# Rex

## Install

Rex has no Homebrew cask. On macOS, chezmoi installs it once from Superlogical's stable DMG
(`scripts/rex-install.sh`; run it again with `make rex-install`). Rex updates itself.

On Linux (server only), run Superlogical's `install.sh` (shown after Discord login), then
`rex server install`.

## Config

chezmoi writes `~/.config/rex/init.lua` (keys) on every machine. When it changes,
`run_onchange_after_rex-reload.sh` checks it with `rex config check` and reloads Rex.
If Rex isn't installed or running, the script says so and skips.

Keys:

- Prefix `Ctrl-a` (`Ctrl-a Ctrl-a` sends `Ctrl-a`)
- Splits: `prefix |` right, `prefix -` down
- Move: `prefix h/j/k/l`
- Reload config: `prefix r`
- `Shift-Enter` sends a newline

## Appearance settings

Theme, tab style and sidebar live in `~/Library/Preferences/com.superlogical.rex.plist`.
`configs/rex/defaults` lists the synced keys, and chezmoi writes them to Rex when that file
changes. Custom themes sync as `configs/rex/customThemes.json`. Window frames, sidebar width
and sessions stay per machine.

| Command | |
|---------|---|
| `make rex-check` | Show settings changed in Rex, keys Rex renamed, new untracked keys |
| `make rex-pull` | Copy Rex's current settings into `configs/rex/defaults` (then commit) |
| `make rex-apply` | Put Rex back to the repo's values |

`make` runs `rex-check` before chezmoi applies, so you see local changes first.

## Plugins

Plugins load through [Amber](https://github.com/rawnly/amber). chezmoi installs it once to
`~/.local/share/rex/amber` and puts `amber` on `PATH`. Declare plugins in `init.lua`; the reload
script runs `amber install` after each change. Update with `amber update` and `amber self-update`.

[rex-obsidian](https://github.com/sudovinh/rex-obsidian) and
[rex-roar](https://github.com/sudovinh/rex-roar) load from their clones in `~/code/sudovinh`
when those exist, else from the latest `0.x` release.

The Rex Roar menu bar app comes from nix-darwin (the `rex-roar` flake input). To update it:
`nix flake update rex-roar` (or `make nix-flake-update`), then `make darwin-switch`.
