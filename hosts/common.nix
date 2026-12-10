# Shared by every profile. Owner: core.
{ inputs, self, lib, pkgs, profile, username, ... }:
{
  imports = [
    ../modules/homebrew/default.nix
    ../modules/macos-defaults.nix
    ../modules/custom-pkgs.nix
  ];

  # Flox installed and owns the Nix daemon; don't let nix-darwin take it over.
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;
  nixpkgs.overlays = [ (final: prev: import ../pkgs { pkgs = prev; }) ];

  system.primaryUser = username;
  users.users.${username}.home = "/Users/${username}";

  nix-homebrew = {
    enable = true;
    user = username;
    autoMigrate = true;
    mutableTaps = false;
    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
      "nikitabobko/homebrew-tap" = inputs.nikitabobko-tap;
      "peonping/homebrew-tap" = inputs.peonping-tap;
      "vanducng/homebrew-tap" = inputs.vanducng-tap;
      "yoshimoriryu/homebrew-tap" = inputs.yoshimoriryu-tap;
      "kreuzwerker/homebrew-taps" = inputs.kreuzwerker-taps;
      "oktadeveloper/homebrew-tap" = inputs.oktadeveloper-tap;
    };
  };

  system.configurationRevision = self.rev or self.dirtyRev or null;
  system.stateVersion = 6;
}
