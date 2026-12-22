# Personal profile. Owner: core.
{ username, ... }:
{
  imports = [ ../modules/homebrew/main.nix ];

  # Runs after Homebrew installs Xcode (masApps): license, first launch, iOS simulator.
  system.activationScripts.postActivation.text = ''
    bash ${../scripts/xcode-setup.sh} ${username}
  '';
}
