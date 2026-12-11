# Installs packages from pkgs/ (tools not in nixpkgs).
{ lib, pkgs, profile, ... }:
{
  environment.systemPackages = [ pkgs.rexpad ]
    ++ lib.optionals (profile == "work") [ pkgs.mj ];
}
