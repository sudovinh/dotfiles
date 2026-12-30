# Personal profile additions.
{ config, lib, pkgs, profile, username, ... }:
{
  homebrew = {
    casks = [
      "openzfs"
      "protonvpn"
      "tailscale-app"
      "whatsapp"
      "xtool-org/tap/xtool"
    ];

    # Must be listed: cleanup = "uninstall" also removes unlisted App Store apps.
    masApps = {
      Xcode = 497799835;
    };
  };
}
