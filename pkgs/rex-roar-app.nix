{ lib, stdenvNoCC, fetchurl, unzip }:

# The menu bar app, prebuilt by rex-roar's Release workflow. Building it needs Xcode's
# Swift, which Nix doesn't provide. The plugin itself loads through Amber (rex/init.lua).
stdenvNoCC.mkDerivation rec {
  pname = "rex-roar-app";
  version = "0.2.2";

  src = fetchurl {
    url = "https://github.com/sudovinh/rex-roar/releases/download/v${version}/RexRoar-${version}.zip";
    hash = "sha256-a9bEj+7GAuWz7XL6MMpqNkNUlqD7CyLOen7jIq84LXI=";
  };

  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";
  # Changing any file would break the app's signature.
  dontFixup = true;

  installPhase = ''
    mkdir -p $out/Applications
    cp -R "Rex Roar.app" $out/Applications/
  '';

  meta = {
    description = "Menu bar app that shows the status of coding agents in Rex";
    homepage = "https://github.com/sudovinh/rex-roar";
    license = lib.licenses.mit;
    platforms = lib.platforms.darwin;
  };
}
