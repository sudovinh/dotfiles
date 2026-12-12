# Personal profile additions.
{ config, lib, pkgs, profile, username, ... }:
{
  homebrew = {
    casks = [
      "openzfs"
      "whatsapp"
      "xtool-org/tap/xtool"
    ];
  };
}
