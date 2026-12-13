# Pi coding agent, pinned ahead of nixpkgs (which lags releases).
# pi/package-lock.json is pi's installer lockfile (install/releases/<ver>/) with
# resolved/integrity filled in from its metadata.json for the @earendil-works
# packages. To bump: copy both files from a new release, redo that fill, update
# version, then set npmDepsHash from the build error.
{ lib, buildNpmPackage, makeBinaryWrapper, nodejs, ripgrep, fd }:

buildNpmPackage {
  pname = "pi-coding-agent";
  version = "1.10.0";

  src = ./pi;
  npmDepsHash = "sha256-zKXdL9YHO280hHp9r2hK4jUaTju9IxAF6whjQtNW95w=";

  # Only protobufjs has an install script, and pi doesn't need it.
  npmFlags = [ "--ignore-scripts" ];
  dontNpmBuild = true;

  nativeBuildInputs = [ makeBinaryWrapper ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/pi $out/bin
    cp -r node_modules $out/lib/pi/
    # Same tools pi's installer bundles. Nix owns updates, so skip pi's
    # version check and make `pi update` say where to bump instead.
    makeWrapper ${nodejs}/bin/node $out/bin/pi \
      --add-flags $out/lib/pi/node_modules/@earendil-works/pi-coding-agent/dist/bundle/cli.js \
      --prefix PATH : ${lib.makeBinPath [ ripgrep fd ]} \
      --set-default PI_SKIP_VERSION_CHECK 1 \
      --set-default PI_SELF_UPDATE_COMMAND "echo pi is managed by nix: bump pkgs/pi.nix in ~/dotfiles"
    runHook postInstall
  '';

  meta = {
    description = "Pi coding agent CLI";
    homepage = "https://pi.dev/";
    license = lib.licenses.mit;
    mainProgram = "pi";
  };
}
