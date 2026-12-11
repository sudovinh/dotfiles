{
  description = "macOS system config (nix-darwin + declarative Homebrew)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Homebrew taps, pinned so nix-homebrew can run with mutableTaps = false.
    homebrew-core = { url = "github:homebrew/homebrew-core"; flake = false; };
    homebrew-cask = { url = "github:homebrew/homebrew-cask"; flake = false; };
    nikitabobko-tap = { url = "github:nikitabobko/homebrew-tap"; flake = false; };
    peonping-tap = { url = "github:peonping/homebrew-tap"; flake = false; };
    vanducng-tap = { url = "github:vanducng/homebrew-tap"; flake = false; };
    yoshimoriryu-tap = { url = "github:yoshimoriryu/homebrew-tap"; flake = false; };
    kreuzwerker-taps = { url = "github:kreuzwerker/homebrew-taps"; flake = false; };
    oktadeveloper-tap = { url = "github:oktadeveloper/homebrew-tap"; flake = false; };
    xtool-org-tap = { url = "github:xtool-org/homebrew-tap"; flake = false; };
  };

  outputs = inputs@{ self, nixpkgs, nix-darwin, nix-homebrew, ... }:
    let
      mkHost = { profile, username }:
        nix-darwin.lib.darwinSystem {
          system = "aarch64-darwin";
          specialArgs = { inherit inputs self profile username; };
          modules = [
            nix-homebrew.darwinModules.nix-homebrew
            ./hosts/common.nix
            ./hosts/${profile}.nix
          ];
        };
    in {
      darwinConfigurations = {
        main = mkHost { profile = "main"; username = "vinny"; };
        # Set the work Mac's username (`whoami`) before switching it.
        work = mkHost { profile = "work"; username = throw "flake.nix: set the work username"; };
      };
    };
}
