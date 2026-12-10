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
    ]
    # xtool needs the xtool-org tap, which isn't pinned in hosts/common.nix yet.
    ++ lib.optional (config.nix-homebrew.taps ? "xtool-org/homebrew-tap") "xtool-org/tap/xtool";
  };
}
