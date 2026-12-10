# Work profile additions.
{ config, lib, pkgs, profile, username, ... }:
{
  homebrew = {
    brews = [
      "gnu-sed"
      "lima"
      # Kept in brew (not Flox) so brew services runs it.
      { name = "colima"; restart_service = "changed"; }
      "llvm"
      "qemu"
      "kreuzwerker/taps/m1-terraform-provider-helper"
    ];

    casks = [
      "oktadeveloper/tap/okta"
    ];
  };
}
