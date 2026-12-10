# Homebrew packages shared by every Mac profile. GUI apps stay in brew; CLIs live in Flox.
{ config, lib, pkgs, profile, username, ... }:
{
  homebrew = {
    enable = true;

    onActivation = {
      # TODO: switch to "zap" once the generated Brewfile is checked against `brew list`.
      cleanup = "none";
      autoUpdate = false;
      upgrade = false;
    };

    global = {
      brewfile = true;
      autoUpdate = false;
    };

    # Taps are pinned by nix-homebrew (hosts/common.nix); list them so brew bundle won't untap them.
    taps = builtins.attrNames config.nix-homebrew.taps;

    brews = [
      "chezmoi"
      "docker"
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
