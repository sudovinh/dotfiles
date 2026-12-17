# Homebrew packages shared by every Mac profile. GUI apps stay in brew; CLIs live in Flox.
{ config, lib, pkgs, profile, username, ... }:
{
  homebrew = {
    enable = true;

    onActivation = {
      # Removes formulae and casks not declared here (CLIs belong in Flox).
      cleanup = "uninstall";
      autoUpdate = false;
      # Casks upgrade when `make update` bumps the pinned taps.
      upgrade = true;
      # OpenZFS upgrades reload its kext and restart the Mac; upgrade it by hand:
      # `brew upgrade --cask openzfs`. Skipped entries are also not installed.
      extraEnv.HOMEBREW_BUNDLE_CASK_SKIP = "openzfs";
    };

    global = {
      brewfile = true;
      autoUpdate = false;
    };

    brews = [
      # make setup runs chezmoi before Flox is active.
      "chezmoi"
      "docker"
      "zsh"
      "vanducng/tap/rexboard"
    ];

    casks = [
      "1password"
      "1password-cli"
      "aerial"
      "nikitabobko/tap/aerospace"
      "burp-suite"
      "claude"
      "discord"
      "firefox"
      "ghostty"
      "google-chrome"
      "google-drive"
      "iterm2"
      "kap"
      "monitorcontrol"
      "notion"
      "obsidian"
      "orion"
      "parsec"
      "slack"
      "spotify"
      "visual-studio-code"
      "wireshark-app"
      "yubico-authenticator"
      "zed"
      "zenmap"
      "yoshimoriryu/tap/nudge-lamp"
    ];

    # Mac App Store apps (needs App Store sign-in). Removing one here doesn't uninstall it.
    masApps = {
      Amphetamine = 937984704;
      Magnet = 441258766;
    };
  };
}
