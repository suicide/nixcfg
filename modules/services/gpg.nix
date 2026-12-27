{...}: {
  internal.modules = {
    home.gpg = {
      lib,
      pkgs,
      config,
      ...
    }: {
      config = {
        programs.gpg = {
          enable = true;
        };

        services.gpg-agent = {
          enable = true;

          defaultCacheTtl = 28800; # 8 hours
          maxCacheTtl = 86400; # 24 hours

          enableZshIntegration = true;

          pinentry = {
            package = pkgs.pinentry-curses;
          };
        };

        home.packages = with pkgs; [
          pinentry-curses
        ];
      };
    };

    # NixOS persistence is composed with the project user and Impermanence modules
    nixos.gpg = {config, ...}: {
      config = {
        environment.persistence.${config.__cfg.impermanence.persistDir} = {
          users.${config.__cfg.mainUser} = {
            directories = [
              {
                directory = ".gnupg";
                mode = "0700";
              }
            ];
          };
        };
      };
    };
  };
}
