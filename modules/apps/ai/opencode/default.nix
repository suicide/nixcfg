{lib, ...}: {
  perSystem = {pkgs, ...}: let
    permissions = import ./_permissions.nix;
    testConfig = pkgs.writeText "opencode-permissions.json" (builtins.toJSON {
      permissions = permissions.shared;
      agents = {
        codereviewer.permissions = permissions.nonEditing ++ permissions.exploreOnlyDelegation;
        domainreviewer.permissions = permissions.nonEditing ++ permissions.exploreOnlyDelegation;
        productreviewer.permissions = permissions.nonEditing ++ permissions.exploreOnlyDelegation;
        explore.permissions = permissions.nonEditing ++ permissions.researchDelegation;
        implementer.permissions = permissions.exploreOnlyDelegation;
        documentation.permissions = permissions.exploreOnlyDelegation;
        executor.permissions = permissions.executor;
      };
      experimental.subagent_depth = 3;
    });
  in {
    checks.opencode-permissions =
      pkgs.runCommand "opencode-permissions" {
        nativeBuildInputs = [pkgs.python3];
      } ''
        python ${./tests/permissions.py} < ${testConfig}
        touch "$out"
      '';

    checks.opencode-agent-prompts = let
      prompts = import ./_prompts.nix {inherit lib;};
      promptConfig = pkgs.writeText "opencode-agent-prompts.json" (builtins.toJSON {
        inherit (prompts) routing agents;
        blocks = lib.genAttrs prompts.blockNames prompts.block;
        agentFiles = map (lib.removeSuffix ".md") (builtins.attrNames (builtins.readDir ./agents));
      });
    in
      pkgs.runCommand "opencode-agent-prompts" {
        nativeBuildInputs = [pkgs.python3];
      } ''
        python ${./tests/prompts.py} < ${promptConfig}
        touch "$out"
      '';
  };

  internal.modules = {
    home.opencode = {
      lib,
      pkgs,
      config,
      inputs,
      ...
    }: let
      cfg = config.__cfg.opencode;
      permissions = import ./_permissions.nix;

      baseOpencode =
        if cfg.source == "llm-agents"
        then inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.opencode
        else pkgs.opencode;

      wrappedOpencode = pkgs.symlinkJoin {
        name = "opencode-wrapped-${baseOpencode.version}";
        paths = [baseOpencode];

        # Keep Home Manager's OpenCode version detection and schema validation
        # working through the wrapper. llm-agents has no jsonschema passthru,
        # so validation uses the nixpkgs schema, with experimental flags added
        # after nixpkgs' OpenCode allowed explicitly.
        inherit (baseOpencode) version meta;
        passthru =
          baseOpencode.passthru
          // {
            jsonschema =
              pkgs.opencode.passthru.jsonschema
              // lib.optionalAttrs (lib.versionAtLeast baseOpencode.version "2.6.0") {
                config = pkgs.writeText "opencode-config-schema.json" (
                  builtins.toJSON (
                    lib.recursiveUpdate
                    (builtins.fromJSON (builtins.readFile pkgs.opencode.passthru.jsonschema.config))
                    {
                      properties.experimental.properties.subagent_join = {type = "boolean";};
                    }
                  )
                );
              };
          };

        buildInputs = [pkgs.makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/opencode \
            --prefix PATH : ${lib.makeBinPath (
            [pkgs.gh]
            ++ lib.optional (cfg.antigravity.enable && (config.programs.antigravity-cli.enable or false)) config.programs.antigravity-cli.package
          )}
        '';
      };
    in {
      options = {
        __cfg.opencode = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Enable opencode";
          };
          source = lib.mkOption {
            type = lib.types.enum ["nixpkgs" "llm-agents"];
            default = "nixpkgs";
            description = "Where the opencode package comes from. llm-agents tracks newer releases.";
          };
          package = lib.mkOption {
            type = lib.types.package;
            default = wrappedOpencode;
            defaultText = lib.literalMD "wrapped package from `__cfg.opencode.source`";
            description = "The opencode package to use";
          };
          mcp = {
            searxng = {
              enable = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Enable searxng mcp";
              };
              url = lib.mkOption {
                type = lib.types.str;
                default = "https://searx-mcp.hastybox.com:8443/mcp";
                description = "Searxng mcp url";
              };
            };
            grepApp = {
              enable = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Enable grep_app mcp";
              };
              url = lib.mkOption {
                type = lib.types.str;
                default = "https://mcp.grep.app";
                description = "grep_app mcp url";
              };
            };
            browse = {
              enable = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Enable OpenCode Browse MCP server";
              };
              package = lib.mkOption {
                type = lib.types.package;
                default = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.opencode-browse;
                description = "The opencode-browse package to use";
              };
            };
          };
          antigravity = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Enable the Antigravity ACP plugin (@josegalre/opencode-plugin-antigravity-acp) for OpenCode.";
            };
            version = lib.mkOption {
              type = lib.types.str;
              # renovate: datasource=npm depName=@josegalre/opencode-plugin-antigravity-acp
              default = "0.19.0";
              description = "Pinned npm version of @josegalre/opencode-plugin-antigravity-acp.";
            };
          };
        };
      };

      config = lib.mkIf cfg.enable {
        home.packages = lib.optional cfg.mcp.browse.enable cfg.mcp.browse.package;

        programs.opencode = {
          enable = cfg.enable;
          package = cfg.package;

          validateFiles.config = true;

          # Role prompts plus shared blocks, composed at build time. Plan and
          # Build keep their built-in permissions and mode instructions.
          agents = (import ./_prompts.nix {inherit lib;}).agents;

          commands = {
            commitmsg = ./commands/commitmsg.md;
          };

          settings = {
            agents = {
              codereviewer.permissions = permissions.nonEditing ++ permissions.exploreOnlyDelegation;
              domainreviewer.permissions = permissions.nonEditing ++ permissions.exploreOnlyDelegation;
              productreviewer.permissions = permissions.nonEditing ++ permissions.exploreOnlyDelegation;
              explore = {
                description = "Read-only repository and technical research. Use for locating unfamiliar code, tracing dependencies or execution paths, investigating architecture, and answering questions requiring iterative or multi-file discovery. Returns concise findings with file paths, key references, and uncertainties.";
                permissions = permissions.nonEditing ++ permissions.researchDelegation;
              };
              implementer.permissions = permissions.exploreOnlyDelegation;
              documentation.permissions = permissions.exploreOnlyDelegation;
              executor.permissions = permissions.executor;
              plan = {
                color = "#fab283";
              };
              build = {
                color = "#5c9cf5";
              };
              orchestrator-build = {
                color = "#9d7cd8";
              };
            };

            mcp.servers = {
              searxng = lib.mkIf cfg.mcp.searxng.enable {
                type = "remote";
                url = cfg.mcp.searxng.url;
              };
              grep_app = lib.mkIf cfg.mcp.grepApp.enable {
                type = "remote";
                url = cfg.mcp.grepApp.url;
              };
              browse = lib.mkIf cfg.mcp.browse.enable {
                type = "local";
                command = ["${lib.getExe cfg.mcp.browse.package}" "mcp"];
              };
            };

            permissions = permissions.shared;

            plugins = lib.mkIf cfg.antigravity.enable [
              {
                package = "@josegalre/opencode-plugin-antigravity-acp@${cfg.antigravity.version}";
                options = {
                  models = "all";
                  tools = false;
                };
              }
            ];

            experimental =
              {
                todo = true;
                # orchestrator-build -> executor -> implementer/reviewer -> explore
                subagent_depth = 3;
              }
              // lib.optionalAttrs (lib.versionAtLeast cfg.package.version "2.6.0") {
                # Hold a subagent's report until its whole subtree is idle, so a
                # parent is woken once per finished child instead of on every
                # child idle.
                subagent_join = true;
              };
          };

          context = ''
            # General Guidelines

            ## Nix policy

            NixOS / nix-darwin system.
            Use Nix for any missing tool: `nix run nixpkgs#tool` or add to flake.
          '';
        };

        xdg.configFile."opencode/skills/long-running-work".source = "${inputs.agent-skills}/skills/long-running-work";

        # Keep sharing the package with neovim. The packaged opencode.nvim still
        # targets the V1 server API and needs a separate migration.
        __cfg.neovim.opencodePackage = cfg.package;
      };
    };

    nixos.opencode = {config, ...}: {
      config = {
        environment.persistence.${config.__cfg.impermanence.persistDir} = {
          users.${config.__cfg.mainUser} = {
            directories = [
              ".local/share/opencode" # opencode (auth in `auth.json`)
              ".local/share/browse" # opencode-browse pairing keys and relay token
              ".cache/opencode" # npm-cached OpenCode plugins
            ];
          };
        };
      };
    };
  };
}
