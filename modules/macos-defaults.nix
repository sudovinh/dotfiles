# macOS defaults, enforced on every switch.
# Only settings this Mac had set when we moved off macos/defaults.sh, with
# their values at that time. Add new ones here on purpose.
{ ... }:
{
  system.defaults = {
    NSGlobalDomain.ApplePressAndHoldEnabled = false;

    # Written to both AppleMultitouchTrackpad and the Bluetooth trackpad domain.
    trackpad = {
      Clicking = false;
      TrackpadThreeFingerDrag = false;
    };

    finder = {
      AppleShowAllFiles = true;
      FXPreferredViewStyle = "Nlsv";
    };

    dock = {
      tilesize = 68;
      autohide = true;
    };

    ActivityMonitor = {
      OpenMainWindow = false;
      ShowCategory = 102;
    };

    CustomUserPreferences."com.apple.terminal".SecureKeyboardEntry = false;
  };
}
