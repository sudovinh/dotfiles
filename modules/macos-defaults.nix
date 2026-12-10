# macOS defaults, ported from macos/defaults.sh.
# Values are the .env.example defaults; Nix can't read .env, so edit here to override.
# Not ported (no option): `chflags nohidden ~/Library`, `mkdir ~/Screenshots`, killall restarts.
{ config, lib, pkgs, profile, username, ... }:
let
  home = config.users.users.${username}.home;
in
{
  # Was `nvram SystemAudioVolume=" "`; this sets StartupMute instead.
  system.startup.chime = false;

  system.defaults = {
    NSGlobalDomain = {
      # Save/print panels
      NSNavPanelExpandedStateForSaveMode = true;
      NSNavPanelExpandedStateForSaveMode2 = true;
      PMPrintingExpandedStateForPrint = true;
      PMPrintingExpandedStateForPrint2 = true;
      NSDocumentSaveNewDocumentsToCloud = false;
      NSDisableAutomaticTermination = true;

      # Keyboard
      AppleKeyboardUIMode = 3;
      KeyRepeat = 2;
      InitialKeyRepeat = 15;
      ApplePressAndHoldEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;

      # Tap to click (written to the global domain, not -currentHost)
      "com.apple.mouse.tapBehavior" = 1;

      AppleShowAllExtensions = true;
    };

    # Written to both AppleMultitouchTrackpad and the Bluetooth trackpad domain.
    trackpad = {
      Clicking = true;
      TrackpadThreeFingerDrag = true;
    };

    finder = {
      AppleShowAllFiles = true;
      ShowStatusBar = true;
      ShowPathbar = true;
      _FXSortFoldersFirst = true;
      FXDefaultSearchScope = "SCcf";
      FXEnableExtensionChangeWarning = false;
      FXPreferredViewStyle = "Nlsv";
    };

    desktopservices = {
      DSDontWriteNetworkStores = true;
      DSDontWriteUSBStores = true;
    };

    dock = {
      tilesize = 48;
      autohide = true;
      autohide-delay = 0.0;
      autohide-time-modifier = 0.3;
      show-recents = false;
      minimize-to-application = true;
    };

    # The folder must exist; macOS won't create it.
    screencapture = {
      location = "${home}/Screenshots";
      type = "png";
      disable-shadow = true;
    };

    ActivityMonitor = {
      OpenMainWindow = true;
      ShowCategory = 100; # All Processes (script's 0 is a pre-Big Sur value)
      SortColumn = "CPUUsage";
      SortDirection = 0;
    };

    CustomUserPreferences = {
      "com.apple.Safari" = {
        ShowFullURLInSmartSearchField = true;
        IncludeDevelopMenu = true;
        WebKitDeveloperExtrasEnabledPreferenceKey = true;
        AutoFillPasswords = false;
      };
      "com.apple.terminal" = {
        StringEncodings = [ 4 ];
        SecureKeyboardEntry = true;
      };
      "com.apple.SoftwareUpdate" = {
        AutomaticCheckEnabled = true;
        AutomaticDownload = 1;
        CriticalUpdateInstall = 1;
      };
    };
  };
}
