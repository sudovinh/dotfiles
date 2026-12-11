# Custom packages not in nixpkgs. Returns an attrset merged into pkgs via overlay.
{ pkgs }:
{
  rexpad = pkgs.callPackage ./rexpad.nix { };
  mj = pkgs.callPackage ./mj.nix { };
}
