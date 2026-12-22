# macOS: nix-darwin and Homebrew

`flake.nix` defines `darwinConfigurations.main` and `.work`. nix-homebrew installs Homebrew itself
(still at `/opt/homebrew`) with pinned taps, and nix-darwin's `homebrew` module installs the
brews and casks. GUI apps live in Homebrew; CLIs live in Flox.

- `hosts/common.nix`, `hosts/<profile>.nix`: per-host entry points
- `modules/homebrew/default.nix`: every Mac; `modules/homebrew/<profile>.nix`: profile additions
- `modules/macos-defaults.nix`: system settings and Dock apps
- `pkgs/`: custom Nix packages (rexpad, mj, pi)

## Common tasks

| Task | Command |
|------|---------|
| Add an app | Edit `modules/homebrew/*.nix`, then `make darwin-switch` |
| Upgrade apps | `make update` (bumps the pinned taps, commits `flake.lock`; push it) |
| See what a switch would remove | `make brew-cleanup-preview` |
| Build without applying | `make darwin-build` |
| Update nixpkgs and nix-darwin too | `make nix-flake-update`, then `make darwin-switch` |
| Roll back | `sudo darwin-rebuild --rollback` (restores the config, not older cask versions) |

## Things to know

- Cleanup is `uninstall`: brews, casks and App Store apps not in the modules are removed on
  every switch.
- `main` installs Xcode (`masApps`), then `scripts/xcode-setup.sh` selects it, accepts the
  license, and downloads the matching iOS simulator. CocoaPods, watchman and xcbeautify are in Flox.
- Flakes only see files git tracks: `git add` a new `.nix` file before building.
- Nix comes from the Flox installer, which owns `/etc/nix/nix.conf`. Flakes are enabled per
  command, and `nix.enable = false` in nix-darwin.
- Apple's `/etc/zsh*` files are left alone; `~/.zshenv` adds `/run/current-system/sw/bin`.
- On the first run, `make install-nix-darwin` moves `/opt/homebrew/Library/Taps` to
  `Taps.before-nix-homebrew`, because nix-homebrew replaces it with the pinned taps.
- Apple Silicon only (`aarch64-darwin`). The username comes from `$SUDO_USER`, then `$USER`
  (never root), so make passes `--impure`. Running `darwin-rebuild` yourself? Add `--impure`,
  and don't use a root shell.
- OpenZFS isn't upgraded automatically (an upgrade reloads its kext and restarts the Mac):
  `brew upgrade --cask openzfs`.
- macOS defaults are only enforced for settings listed in `modules/macos-defaults.nix`.

## Custom packages

`pkgs/` packages are pinned to a commit. To bump one, change `rev`, set the hashes to `""`,
and copy the correct ones from the `make darwin-build` error.
