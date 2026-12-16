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
  };
}
