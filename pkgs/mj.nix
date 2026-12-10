{ lib, buildGoModule, fetchFromGitHub }:

buildGoModule {
  pname = "mj";
  version = "0-unstable-2026-08-17";

  src = fetchFromGitHub {
    owner = "ripta";
    repo = "mj";
    rev = "963005313ac42c533f0108c5b574809b8c69eee6";
    hash = "sha256-t4Ua70FzxOMHvEe++w1A9b+YPcIwKpbBhgyk3RWQdJs=";
  };

  vendorHash = "sha256-fgN4lPQjPMbY+7w4lpK6zFTKUcSObg5D5u/kmAaW/AY=";

  meta = {
    description = "Build JSON from key=value pairs on the command line";
    homepage = "https://github.com/ripta/mj";
    mainProgram = "mj";
  };
}
