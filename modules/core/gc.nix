{lib, ...}: let
  retention = "--delete-older-than 14d";
in {
  internal.modules = {
    nixos.gc = {
      nix = {
        gc = {
          # Automatic garbage collection
          automatic = true;
          dates = "daily";
          options = retention;
        };

        optimise.automatic = true;
      };
    };

    darwin.gc = {
      nix = {
        gc = {
          # nix-darwin schedules with a launchd calendar interval, not `dates`
          automatic = true;
          interval = {
            Hour = 3;
            Minute = 15;
          };
          options = retention;
        };

        optimise.automatic = true;
      };
    };
  };
}
