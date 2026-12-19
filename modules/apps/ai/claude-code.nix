{lib, ...}: {
  internal.modules = {
    home.claude-code = {
      lib,
      config,
      ...
    }: let
      cfg = config.__cfg.claude-code;
    in {
      options = {
        __cfg.claude-code = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Enable Claude Code, Anthropic's official CLI.";
          };
        };
      };

      config = lib.mkIf cfg.enable {
        programs.claude-code.enable = true;
      };
    };

    nixos.claude-code = {config, ...}: {
      config = {
        environment.persistence.${config.__cfg.impermanence.persistDir} = {
          users.${config.__cfg.mainUser} = {
            directories = [
              ".claude" # Claude Code settings, sessions, and login
            ];
            files = [
              ".claude.json" # Claude Code global state
            ];
          };
        };
      };
    };
  };
}
