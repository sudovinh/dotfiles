# Personal profile additions.
{ config, lib, pkgs, profile, username, ... }:
{
  homebrew = {
    brews = [
      "cocoapods"
      "containerd"
      "f3"
      "git-filter-repo"
      "yamllint"
    ];

    casks = [
      "android-platform-tools"
      "openzfs"
      "whatsapp"
      "xtool-org/tap/xtool"
    ];
  };
}
