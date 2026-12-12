# Work profile additions.
{ config, lib, pkgs, profile, username, ... }:
{
  homebrew = {
    brews = [
      # Kept in brew (not Flox) so brew services runs it.
      { name = "colima"; restart_service = "changed"; }
      "llvm"
    ];

    casks = [
      "oktadeveloper/tap/okta"
    ];
  };
}
