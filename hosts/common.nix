# Shared by every profile. Owner: core.
{ inputs, self, lib, config, profile, username, ... }:
{
  imports = [
    ../modules/homebrew/default.nix
    ../modules/macos-defaults.nix
    ../modules/custom-pkgs.nix
  ];

  # Nix was installed by the Flox .pkg (nix-installer), which owns the daemon,
  # /etc/nix/nix.conf and upgrades. Leave them alone; nix.* options are unused.
  # Flakes are not enabled in nix.conf: darwin-rebuild adds the flag itself,
  # other nix commands need `--extra-experimental-features 'nix-command flakes'`.
  nix.enable = false;

  # Keep Apple's /etc/zshrc, /etc/zprofile (path_helper), /etc/zshenv and /etc/bashrc.
  # Zsh config lives in chezmoi; dot_zprofile adds the nix-darwin PATH.
  programs.zsh.enable = false;
  programs.bash.enable = false;

  # make setup-shell sets brew's zsh as the login shell; list it in /etc/shells.
  environment.shells = [ "${config.homebrew.prefix}/bin/zsh" ];
  # Also take over an /etc/shells that already had that line appended by hand.
  environment.etc."shells".knownSha256Hashes = [
    "a9889cae78606f48462c877d9784f6123d6d34becd247b98c198c2fce6feb9fb"
  ];

  nixpkgs.config.allowUnfree = true;
  # `final` so custom packages can depend on each other via callPackage.
  nixpkgs.overlays = [ (final: prev: import ../pkgs { pkgs = final; }) ];

  # Homebrew, defaults and activation run as this user. Not in
  # users.knownUsers, so nix-darwin never creates or deletes the account.
  system.primaryUser = username;
  users.users.${username}.home = "/Users/${username}";

  nix-homebrew = {
    enable = true;
    user = username;
    # Replace the existing /opt/homebrew git checkout with the pinned one.
    # Installed formulae and casks are kept.
    autoMigrate = true;
    # Taps come only from flake inputs; `brew tap` and auto-update are off.
    # Taps not listed here are removed on activation.
    # homebrew/bundle and homebrew/services are built into brew now.
    mutableTaps = false;
    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
      "nikitabobko/homebrew-tap" = inputs.nikitabobko-tap;
      "vanducng/homebrew-tap" = inputs.vanducng-tap;
      "yoshimoriryu/homebrew-tap" = inputs.yoshimoriryu-tap;
      "oktadeveloper/homebrew-tap" = inputs.oktadeveloper-tap;
      "xtool-org/homebrew-tap" = inputs.xtool-org-tap;
    };
    # Homebrew requires explicit trust for third-party taps.
    trust.taps = map (lib.replaceStrings [ "/homebrew-" ] [ "/" ])
      (lib.filter (t: !lib.hasPrefix "homebrew/" t)
        (builtins.attrNames config.nix-homebrew.taps));
  };

  # Keep `brew bundle` from trying to tap or untap what nix-homebrew manages.
  homebrew.taps = builtins.attrNames config.nix-homebrew.taps;

  # nix-homebrew links Library/Homebrew but not completions/, which
  # share/zsh/site-functions/_brew points into.
  system.activationScripts.postActivation.text = ''
    brew_lib=$(readlink /opt/homebrew/Library/Homebrew || true)
    if [ -z "$brew_lib" ]; then
      echo "warning: /opt/homebrew/Library/Homebrew isn't a link; skipping brew completions" >&2
    else
      # ln -sfn would nest the link inside a real directory.
      if [ -d /opt/homebrew/completions ] && [ ! -L /opt/homebrew/completions ]; then
        mv /opt/homebrew/completions /opt/homebrew/completions.before-nix-homebrew
      fi
      ln -sfn "''${brew_lib%/Library/Homebrew}/completions" /opt/homebrew/completions
    fi
  '';

  system.configurationRevision = self.rev or self.dirtyRev or null;
  # New install: use the current nix-darwin state version.
  system.stateVersion = 7;
}
