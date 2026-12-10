{ lib, buildGoModule, fetchFromGitHub }:

buildGoModule {
  pname = "rexpad";
  version = "0-unstable-2026-11-09";

  src = fetchFromGitHub {
    owner = "almonk";
    repo = "rexpad";
    rev = "c05f969063fa369add44462d4f515a8e0bbd44bd";
    hash = "sha256-Q1daT7KV0XGTNnrDif7Q/QWQhZLlqjCIl19GF6SbmzU=";
  };

  vendorHash = "sha256-KQLcYktENU7fCsAH0RCp7zV1Y/YWkheRB05BNCA6F9s=";

  meta = {
    description = "Live todo list for coding agents, drawn in a Rex pane";
    homepage = "https://github.com/almonk/rexpad";
    license = lib.licenses.mit;
    mainProgram = "rexpad";
  };
}
