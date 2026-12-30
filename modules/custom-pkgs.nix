# Installs tools not in nixpkgs: from pkgs/, and Rex Roar from its flake input.
{ lib, pkgs, profile, inputs, ... }:
{
  environment.systemPackages = [
    pkgs.rexpad
    pkgs.pi-coding-agent
    inputs.rex-roar.packages.${pkgs.stdenv.hostPlatform.system}.app
  ]
    ++ lib.optionals (profile == "work") [ pkgs.mj ];
}
