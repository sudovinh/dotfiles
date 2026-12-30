# New machine

## Before the first run (macOS)

- Install the Xcode Command Line Tools: `xcode-select --install`. `install.sh` waits for them;
  plain `make` doesn't, and git needs them.
- Add an SSH key to GitHub (authorize it for org SSO on work) and check `ssh -T git@github.com`.
  Private repos clone over SSH. Without it, `make` skips them and tells you to run it again.
  To use a specific key or 1Password's SSH agent, set `GIT_SSH_KEY` / `GIT_SSH_AGENT` in `.env`.
- Behind a TLS-inspecting proxy, set `NIX_CA_BUNDLE` in `.env`. Otherwise nix-darwin fails, and
  chezmoi (which it installs) is missing.
- If IT installed anything with Homebrew, run `make install-flox brew-cleanup-preview` first.
  The first switch removes every brew and cask not listed in `modules/homebrew/`.

## During the first run

- Apps you installed by hand that are now casks (Zed, Kap, Wireshark, ProtonVPN…) are adopted
  before each switch (`scripts/brew-preflight.sh`). If adopting one fails, delete the app.
- The preflight stops the switch if the full Xcode is older than the macOS major version,
  because Homebrew then fails every formula. Update Xcode, or delete it to fall back to the
  Command Line Tools.
- The switch may ask for your password mid-run: `wireshark-app` and `tailscale-app` install
  `.pkg` files. Wireshark's also adds ChmodBPF, which lets you capture packets without root.
- The Burp cask installs `Burp Suite.app`; delete an old `Burp Suite Community Edition.app`.

## After

- Install Rex if chezmoi didn't, choose **Reload Config** in Rex, and run `amber install`
  (see [rex.md](rex.md)).
- Run `make` again once GitHub SSH works, to clone the private repos it skipped.

## Linux

A fresh machine may not have `make`, so run `./bootstrap.sh` the first time (or use `install.sh`,
which does). It installs make, git, curl and fontconfig with apt, then runs `make`.
On Linux, `make` also installs chezmoi, zellij and the Orion browser (Flatpak, version in
`ORION_VERSION`) into `~/.local/bin`, since there's no Homebrew layer.
