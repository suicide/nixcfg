{...}: {
  internal.modules = {
    home.librewolf = {
      config,
      pkgs,
      inputs,
      lib,
      ...
    }: let
      extensions = import ../firefox/_extensions.nix {enabledProxy = config.__cfg.browser.librewolf.foxyproxy.enabledProxy;};
    in {
      options.__cfg.browser.librewolf.foxyproxy.enabledProxy = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Title of the FoxyProxy proxy to auto-enable in Librewolf (mode 3, all URLs). null = leave unchanged.";
      };
      options.__cfg.browser.librewolf.default = lib.mkEnableOption "setting LibreWolf as the default browser (macOS)";

      # thanks to https://gitlab.com/maximilian_dietrich/nixos/-/blob/restructure-add-workstation/modules/graphical/apps/browser/default.nix
      config = {
        programs.librewolf = {
          enable = true;

          policies = import ../firefox/_policies.nix {inherit lib extensions;};

          profiles.default = {
            settings = {
              "extensions.autoDisableScopes" = 0;
            };
            extensions = {
              packages = builtins.map (ext: inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}.${ext}) (
                builtins.attrNames extensions
              );
              force = true;
              settings = lib.mapAttrs' (
                _name: value:
                  lib.nameValuePair value.id {
                    inherit (value) settings;
                    force = true;
                  }
              ) (lib.filterAttrs (_name: val: val ? settings && val.settings != {}) extensions);
            };
          };
        };

        home.activation.setLibrewolfDefaultBrowser = lib.mkIf (pkgs.stdenv.hostPlatform.isDarwin && config.__cfg.browser.librewolf.default) (lib.hm.dag.entryAfter ["linkGeneration"] ''
          bundle_id="org.nixos.librewolf"
          app="${config.home.homeDirectory}/Applications/Home Manager Apps/LibreWolf.app"
          lsregister="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
          duti="${pkgs.duti}/bin/duti"

          if [ -e "$app" ] && [ -x "$lsregister" ]; then
            run "$lsregister" -f "$app" || true
          fi

          if [ "$("$duti" -d http 2>/dev/null || true)" != "$bundle_id" ]; then
            run "$duti" -s "$bundle_id" http
          fi
          if [ "$("$duti" -d https 2>/dev/null || true)" != "$bundle_id" ]; then
            run "$duti" -s "$bundle_id" https
          fi
          if [ "$("$duti" -d public.html 2>/dev/null || true)" != "$bundle_id" ]; then
            run "$duti" -s "$bundle_id" public.html all
          fi
          if [ "$("$duti" -d public.xhtml 2>/dev/null || true)" != "$bundle_id" ]; then
            run "$duti" -s "$bundle_id" public.xhtml all
          fi
        '');
      };
    };

    nixos.librewolf = {config, ...}: {
      config = {
        environment.persistence.${config.__cfg.impermanence.persistDir} = {
          users.${config.__cfg.mainUser} = {
            directories = [
              ".librewolf"
            ];
          };
        };
      };
    };
  };
}
