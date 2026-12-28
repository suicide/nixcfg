{
  config,
  pkgs,
  inputs,
  lib,
  ...
}: let
  enableSops = true;
in {
  config = {
    home = {
      username = "A342343";
      homeDirectory = "/Users/A342343";
      packages = with pkgs; [
        glab
        jira-cli-go
        forgejo-cli
        inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.confluence-cli
      ];
    };

    programs.git = {
      settings = {
        user = {
          name = "Patrick Sy";
          email = "patrick.sy@telekom.de";
        };

        user.signingkey = "DDDC8EC51823195E";
      };
    };

    __cfg.sops.enable = enableSops;

    __cfg.browser.librewolf.default = true;

    programs.ssh = let
      secrets = "~/.config/sops-nix/secrets/ssh";
    in {
      extraConfig = ''
        Include ${config.home.homeDirectory}/.colima/ssh_config
      '';

      settings = lib.mkIf enableSops {
        "edp.buildth.ing" = {
          HostName = "edp.buildth.ing";
          IdentityFile = "${secrets}/buildthing/privateKey";
          User = "git";
        };
      };
    };

    __cfg.neovim = {
      enable = true;
    };

    __cfg.opencode = {
      antigravity.enable = false;

      mcp = {
        searxng.enable = false;
        browse.enable = true;
      };
    };

    programs.opencode = {
      settings = {
        providers = (import ./ai/mmsai.nix) // (import ./ai/llmchat.nix);
        agents = let
          lightweightModel = "github-copilot/gpt-6-luna";
          mediumWeightModel = "github-copilot/gpt-6.2-sol";
          reviewerModel = "github-copilot/claude-opus-5.5";
        in {
          # Built in
          explore = {
            model = lightweightModel;
          };
          general = {
            model = lightweightModel;
          };

          # extras

          documentation = {
            model = mediumWeightModel;
          };
          codereviewer = {
            model = reviewerModel;
          };
          domainreviewer = {
            model = reviewerModel;
          };
          productreviewer = {
            model = reviewerModel;
          };
          implementer = {
            model = lightweightModel;
          };
          executor = {
            model = lightweightModel;
          };
        };
      };
    };
  };
}
