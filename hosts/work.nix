# Work profile. Owner: core.
{ lib, ... }:
{
  imports = [ ../modules/homebrew/work.nix ];

  # Work-only Dock apps, after the shared ones in modules/macos-defaults.nix.
  system.defaults.dock.persistent-apps = lib.mkAfter [
    "/Applications/zoom.us.app"
  ];
}
