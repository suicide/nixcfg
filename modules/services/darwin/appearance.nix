{...}: {
  internal.modules = {
    darwin.appearance = {
      system.defaults.dock = {
        autohide = true;
        tilesize = 24;
        magnification = false;
      };

      # dark mode
      system.defaults.NSGlobalDomain.AppleInterfaceStyle = "Dark";

      # natural scrolling off
      system.defaults.NSGlobalDomain."com.apple.swipescrolldirection" = false;

      # disable swipe between pages, page back and forward
      system.defaults.NSGlobalDomain.AppleEnableMouseSwipeNavigateWithScrolls = false;
      system.defaults.NSGlobalDomain.AppleEnableSwipeNavigateWithScrolls = false;

      system.defaults.NSGlobalDomain = {
        NSAutomaticSpellingCorrectionEnabled = false;
        NSAutomaticCapitalizationEnabled = false;
        NSAutomaticPeriodSubstitutionEnabled = false;
        NSAutomaticQuoteSubstitutionEnabled = false;
        NSAutomaticDashSubstitutionEnabled = false;
        NSAutomaticInlinePredictionEnabled = false;
      };

      system.defaults.CustomUserPreferences.NSGlobalDomain = {
        WebAutomaticSpellingCorrectionEnabled = false;
      };
    };
  };
}
