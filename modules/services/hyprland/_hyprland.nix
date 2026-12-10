# TODO screenshare
# TODO minimize
{
  inputs,
  lib,
  pkgs,
  config,
  ...
}: let
  cfg = config.__cfg.hyprland;
  lua = lib.generators.mkLuaInline;

  toWorkspaceKey = n:
    if n == 0
    then "0"
    else toString n;

  toWorkspaceNumber = n:
    if n == 0
    then 10
    else n;

  parseScale = value:
    if builtins.match "^[0-9]+(\\.[0-9]+)?$" value != null
    then builtins.fromJSON value
    else value;

  parseMonitor = raw: let
    parts = map lib.strings.trim (lib.splitString "," raw);
  in
    {
      output = lib.elemAt parts 0;
      mode = lib.elemAt parts 1;
      position = lib.elemAt parts 2;
      scale = parseScale (lib.elemAt parts 3);
    }
    // lib.optionalAttrs (builtins.length parts > 5 && lib.elemAt parts 4 == "mirror") {
      mirror = lib.elemAt parts 5;
    };

  mkBind = key: action: {
    _args = [key action];
  };

  mkBindWithOptions = key: action: options: {
    _args = [key action options];
  };

  mkHyprctlDispatchBind = key: dispatcher: argument:
    mkBind key (lua ''hl.dsp.exec_cmd("hyprctl dispatch ${dispatcher}${
        if argument == ""
        then ""
        else " " + argument
      }")'');

  mkExecBind = key: command:
    mkBind key (lua "hl.dsp.exec_cmd(${builtins.toJSON command})");

  mkFocusBind = key: direction:
    mkBind key (lua ''hl.dsp.focus({ direction = "${direction}" })'');

  mkMoveBind = key: direction:
    mkBind key (lua ''hl.dsp.window.move({ direction = "${direction}" })'');

  # Tag on hyprland-split-monitor-workspaces, without the leading v.
  pluginVersion =
    lib.removePrefix "v"
    (
      builtins.fromJSON (builtins.readFile (inputs.self + "/flake.lock"))
    ).nodes.hyprland-split-monitor-workspaces.original.ref;

  hyprlandPkg = pkgs.hyprland;

  # v0.57 replaced the C++ plugin with a Lua package. The .so is a deprecation
  # stub and no longer registers config keys or dispatchers.
  splitMonitorWorkspacesLua = "${inputs.hyprland-split-monitor-workspaces}/lua/?.lua";
in {
  imports = [
    ./_cursor.nix
    ./_hyprlock.nix
    ./_hypridle.nix
    ./_hyprpaper.nix
  ];

  options = {
    __cfg.hyprland = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Enable hyprland config in homemanager";
      };
      onStartup = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "Commands to run on hyprland startup";
      };
      swapEsc = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Swap Caps Lock and Escape keys";
      };
      displayWorkspaces = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Enable handling workspaces per display";
      };
      monitors = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "Display settings";
      };
    };
  };

  config = {
    assertions = lib.optional cfg.displayWorkspaces {
      assertion = lib.versions.majorMinor hyprlandPkg.version == lib.versions.majorMinor pluginVersion;
      message = "split-monitor-workspaces is pinned to Hyprland ${pluginVersion}, but pkgs.hyprland is ${hyprlandPkg.version}. Bump the plugin input tag.";
    };

    home.packages = [
      pkgs.wl-clipboard
      pkgs.wl-clip-persist
      pkgs.cliphist
    ];

    wayland.windowManager.hyprland = lib.mkIf cfg.enable {
      enable = true;
      configType = "lua";
      package = hyprlandPkg;
      portalPackage = pkgs.xdg-desktop-portal-hyprland;

      # start with uwsm
      # https://wiki.hypr.land/Useful-Utilities/Systemd-start/#installation
      systemd.enable = false;

      settings = let
        brightnessctl = lib.getExe pkgs.brightnessctl;
        playerctl = lib.getExe pkgs.playerctl;
        wpctl = lib.getExe' pkgs.wireplumber "wpctl";
        dunstctl = lib.getExe' pkgs.dunst "dunstctl";
        hyprshot = lib.getExe (pkgs.hyprshot.override {
          hyprland = hyprlandPkg;
        });
        wl-clip-persist = lib.getExe pkgs.wl-clip-persist;
        wl-copy = lib.getExe' pkgs.wl-clipboard "wl-copy";
        wl-paste = lib.getExe' pkgs.wl-clipboard "wl-paste";
        cliphist = lib.getExe pkgs.cliphist;
        monitors = map parseMonitor cfg.monitors;
        startupCommands =
          [
            "${wl-clip-persist} --clipboard regular"
            "${wl-paste} --type text --watch sh -c '${cliphist} -db-path \"$XDG_RUNTIME_DIR/cliphist/db\" store'"
          ]
          ++ cfg.onStartup;
        standardWorkspaceBinds =
          map
          (n:
            mkBind
            (lua ''mod .. " + ${toWorkspaceKey n}"'')
            (
              if cfg.displayWorkspaces
              then lua ''smw.workspace("${toString (toWorkspaceNumber n)}")''
              else lua "hl.dsp.focus({ workspace = ${toString (toWorkspaceNumber n)} })"
            )) [1 2 3 4 5 6 7 8 9 0];
        moveWorkspaceBinds =
          map
          (n:
            mkBind
            (lua ''shiftMod .. " + ${toWorkspaceKey n}"'')
            (
              if cfg.displayWorkspaces
              then lua ''smw.move_to_workspace("${toString (toWorkspaceNumber n)}")''
              else lua ''hl.dsp.window.move({ workspace = "${toString (toWorkspaceNumber n)}" })''
            )) [1 2 3 4 5 6 7 8 9 0];
      in {
        mod = {
          _var = "SUPER";
        };

        shiftMod = {
          _var = "SUPER + SHIFT";
        };

        # Locals are emitted before binds. Publish _G.smw for waybar's hyprctl eval.
        smw = lib.mkIf cfg.displayWorkspaces {
          _var = lua ''
            (function()
              package.path = package.path .. ";" .. ${builtins.toJSON splitMonitorWorkspacesLua}
              local smw = require("split-monitor-workspaces")
              smw.setup({
                workspace_count = 10,
                -- disabled, otherwise waybar shows all predefined workspaces even if empty
                enable_persistent_workspaces = false,
                enable_notifications = false,
                keep_focused = true,
              })
              _G.smw = smw
              return smw
            end)()
          '';
        };

        monitor = monitors;

        window_rule = {
          match.workspace = "w[tv1]";
          border_size = 0;
        };

        config =
          {
            general = {
              gaps_out = {
                top = 5;
                right = 0;
                bottom = 0;
                left = 0;
              };
            };
            ecosystem = {
              no_update_news = true;
            };
            misc = {
              vrr = 1;
              middle_click_paste = true;
            };
            # TODO: Hardware cursors are preferred. Drop this once the
            # DVI-D-1 cursor plane works again and retest with:
            #   hyprctl eval 'hl.config({ cursor = { no_hardware_cursors = 0 } })'
            # Broken on psy-work1 only: Linux 7.3 (GFX6-GFX8 format modifiers)
            # stopped scanning out the hardware cursor on the RX 550's
            # secondary CRTC. Input works, the plane is just invisible.
            cursor = {
              no_hardware_cursors = true;
            };
          }
          // lib.optionalAttrs cfg.swapEsc {
            input = {
              kb_options = "caps:swapescape";
            };
          };

        gesture = {
          fingers = 3;
          direction = "horizontal";
          action = "workspace";
        };

        on = lib.optional (startupCommands != []) {
          _args = [
            "hyprland.start"
            (lua ''                function()
                                     ${lib.concatMapStrings (command: "hl.exec_cmd(${builtins.toJSON command})\n  ") startupCommands}end'')
          ];
        };

        bind =
          [
            (mkBind (lua ''shiftMod .. " + Q"'') (lua "hl.dsp.exit()"))
            (mkBind (lua ''shiftMod .. " + C"'') (lua "hl.dsp.window.close()"))
            (mkExecBind "CTRL + ALT + L" "loginctl lock-session")
            (mkExecBind "CTRL + ALT + A" "keep-awake toggle")
            (mkBindWithOptions (lua ''shiftMod .. " + ALT + S"'') (lua ''hl.dsp.exec_cmd("systemctl suspend")'') {locked = true;})
            (mkBindWithOptions (lua ''shiftMod .. " + ALT + H"'') (lua ''hl.dsp.exec_cmd("systemctl hibernate")'') {locked = true;})
            (mkBind (lua ''shiftMod .. " + F"'') (lua ''hl.dsp.window.float({ action = "toggle" })''))
            (mkBind (lua ''mod .. " + T"'') (lua ''hl.dsp.window.pin({ action = "toggle" })''))
            (mkBind (lua ''mod .. " + F"'') (lua "hl.dsp.window.fullscreen()"))
            (mkFocusBind (lua ''mod .. " + h"'') "left")
            (mkFocusBind (lua ''mod .. " + l"'') "right")
            (mkFocusBind (lua ''mod .. " + k"'') "up")
            (mkFocusBind (lua ''mod .. " + j"'') "down")
            (mkMoveBind (lua ''shiftMod .. " + h"'') "left")
            (mkMoveBind (lua ''shiftMod .. " + l"'') "right")
            (mkMoveBind (lua ''shiftMod .. " + k"'') "up")
            (mkMoveBind (lua ''shiftMod .. " + j"'') "down")
            (mkExecBind (lua ''mod .. " + RETURN"'') "kitty")
            (mkExecBind (lua ''mod .. " + D"'') "rofi -show drun -show-icons")
            (mkExecBind (lua ''mod .. " + V"'') ''${cliphist} -db-path "$XDG_RUNTIME_DIR/cliphist/db" list | rofi -dmenu | ${cliphist} -db-path "$XDG_RUNTIME_DIR/cliphist/db" decode | ${wl-copy}'')
            (mkExecBind (lua ''shiftMod .. " + V"'') ''${cliphist} -db-path "$XDG_RUNTIME_DIR/cliphist/db" wipe && ${wl-copy} --clear && ${wl-copy} --primary --clear'')
            (mkExecBind (lua ''mod .. " + Q"'') "brave")
            (mkExecBind (lua ''mod .. " + E"'') "brave --incognito")
            (mkExecBind (lua ''shiftMod .. " + E"'') "brave --tor")
            (mkExecBind (lua ''mod .. " + ALT + E"'') "librewolf")
            (mkExecBind (lua ''shiftMod .. " + ALT + E"'') "librewolf --private-window")
            (mkExecBind (lua ''mod .. " + Delete"'') "${dunstctl} close-all")
            (mkExecBind "PRINT" "${hyprshot} -m active -m output")
            (mkExecBind (lua ''mod .. " + PRINT"'') "${hyprshot} -m active -m window")
            (mkExecBind (lua ''shiftMod .. " + PRINT"'') "${hyprshot} -m region")
            (mkBindWithOptions (lua ''mod .. " + mouse:272"'') (lua "hl.dsp.window.drag()") {mouse = true;})
            (mkBindWithOptions (lua ''mod .. " + mouse:273"'') (lua "hl.dsp.window.resize()") {mouse = true;})
            (mkBindWithOptions "XF86AudioMute" (lua "hl.dsp.exec_cmd(${builtins.toJSON "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle"})") {locked = true;})
            (mkBindWithOptions "XF86AudioPlay" (lua "hl.dsp.exec_cmd(${builtins.toJSON "${playerctl} play-pause"})") {locked = true;})
            (mkBindWithOptions "XF86AudioNext" (lua "hl.dsp.exec_cmd(${builtins.toJSON "${playerctl} next"})") {locked = true;})
            (mkBindWithOptions "XF86AudioPrev" (lua "hl.dsp.exec_cmd(${builtins.toJSON "${playerctl} previous"})") {locked = true;})
            (mkBindWithOptions "XF86AudioRaiseVolume" (lua "hl.dsp.exec_cmd(${builtins.toJSON "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%+"})") {
              locked = true;
              repeating = true;
            })
            (mkBindWithOptions "XF86AudioLowerVolume" (lua "hl.dsp.exec_cmd(${builtins.toJSON "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-"})") {
              locked = true;
              repeating = true;
            })
            (mkBindWithOptions "XF86MonBrightnessUp" (lua "hl.dsp.exec_cmd(${builtins.toJSON "${brightnessctl} s 5%+"})") {
              locked = true;
              repeating = true;
            })
            (mkBindWithOptions "XF86MonBrightnessDown" (lua "hl.dsp.exec_cmd(${builtins.toJSON "${brightnessctl} s 5%-"})") {
              locked = true;
              repeating = true;
            })
          ]
          ++ standardWorkspaceBinds
          ++ moveWorkspaceBinds
          ++ lib.optionals cfg.displayWorkspaces [
            # change_monitor was removed with the C++ plugin.
            (mkBind (lua ''mod .. " + O"'') (lua ''hl.dsp.window.move({ monitor = "+1" })''))
          ];
      };
    };
  };
}
