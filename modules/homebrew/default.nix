# Homebrew packages shared by every Mac profile. GUI apps stay in brew; CLIs live in Flox.
{ config, lib, pkgs, profile, username, ... }:
{
  homebrew = {
    enable = true;

    onActivation = {
      # TODO: switch to "zap" once the generated Brewfile is checked against `brew list`.
      cleanup = "none";
      autoUpdate = false;
      # Casks upgrade when `make update` bumps the pinned taps.
      upgrade = true;
    };

    global = {
      brewfile = true;
      autoUpdate = false;
    };

    brews = [
      "chezmoi"
      "docker"
      # Ghostty starts /opt/homebrew/bin/herdr; keep it independent of Flox.
      "herdr"
      "zsh"
      "peonping/tap/peon-ping"
      "vanducng/tap/rexboard"
    ];

    casks = [
      "1password"
      "1password-cli"
      "aerial"
      "nikitabobko/tap/aerospace"
      "claude"
      "discord"
      "firefox"
      "ghostty"
      "google-chrome"
      "google-drive"
      "iterm2"
      "monitorcontrol"
      "notion"
      "obsidian"
      "orion"
      "parsec"
      "slack"
      "spotify"
      "visual-studio-code"
      "yubico-authenticator"
      "zenmap"
      "yoshimoriryu/tap/nudge-lamp"
    ];
  };
}
