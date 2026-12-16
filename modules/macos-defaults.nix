# macOS defaults, enforced on every switch.
# Only settings this Mac had set when we moved off macos/defaults.sh, with
# their values at that time. Add new ones here on purpose.
{ ... }:
{
  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      AppleShowAllExtensions = true;
      ApplePressAndHoldEnabled = false;
      # Ctrl+Cmd+drag moves a window from anywhere in it.
      NSWindowShouldDragOnGesture = true;
    };

    # Written to both AppleMultitouchTrackpad and the Bluetooth trackpad domain.
    trackpad = {
      Clicking = false;
      TrackpadThreeFingerDrag = false;
    };

    finder = {
      AppleShowAllFiles = true;
      FXPreferredViewStyle = "Nlsv";
      FXRemoveOldTrashItems = true;
    };

    dock = {
      tilesize = 68;
      autohide = true;
      # Keep Spaces in a fixed order (AeroSpace relies on it).
      mru-spaces = false;
      # Replaces the Dock's apps on every switch.
      persistent-apps = [
        "/System/Applications/Apps.app"
        "/Applications/Google Chrome.app"
        "/Applications/Slack.app"
        "/Applications/Obsidian.app"
        "/Applications/Spotify.app"
        "/Applications/Zed.app"
        "/Applications/Rex.app"
        "/Applications/Ghostty.app"
        "/Applications/iTerm.app"
        "/System/Applications/System Settings.app"
        "/Applications/1Password.app"
        "/Applications/zoom.us.app"
      ];
    };

    # Stage Manager off; no macOS window tiling (AeroSpace tiles).
    WindowManager = {
      GloballyEnabled = false;
      HideDesktop = true;
      EnableTiledWindowMargins = false;
      EnableTilingByEdgeDrag = false;
    };

    ActivityMonitor = {
      OpenMainWindow = false;
      ShowCategory = 102;
    };

    CustomUserPreferences."com.apple.terminal".SecureKeyboardEntry = false;
  };
}
