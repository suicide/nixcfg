{
  config,
  pkgs,
  inputs,
  ...
}: {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    inputs.nixos-hardware.nixosModules.asus-rog-strix-x570e

    # ./disk-config.nix

    ./sops.nix

    ./audio.nix
  ];

  config = {
    # Work around Chromium's Wayland GPU crash on GFX6-8 with Mesa 26.3.
    # Remove once Brave includes the upstream fix and it is verified:
    # https://github.com/brave/brave-browser/issues/62038
    # https://trofi.github.io/posts/355-broken-chromium-video-acceleration.html
    nixpkgs.overlays = [
      (final: prev: {
        mesa = prev.mesa.overrideAttrs (old: {
          patches =
            (old.patches or [])
            ++ [
              (prev.fetchpatch {
                name = "revert-radeonsi-gfx6-8-modifiers.patch";
                url = "https://gitlab.freedesktop.org/mesa/mesa/-/commit/12b7b819edb4ddd3580e7e5ffe384610ae726c90.patch";
                revert = true;
                hash = "sha256-VJAaqgbjlfhjg++2DjG1ZXrE6o7HnZrToJBCPEBAPks=";
              })
            ];
        });
      })
    ];

    # Bootloader.
    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;
    __cfg.impermanence.disko = {
      device = "/dev/nvme0n1";
      swapSize = "64G";
    };
    __cfg.secureboot.enable = true;
    __cfg.sops.enable = true;

    # Use latest kernel.
    boot.kernelPackages = pkgs.linuxPackages_latest;
    # stick with 6.15
    # boot.kernelPackages = pkgs.linuxPackages_6_15;

    networking.hostName = "psy-work1"; # Define your hostname.

    # wireguard home
    networking.wg-quick.interfaces.wg0 = {
      configFile = "/run/secrets/wireguard/homenet2/configFile";
      autostart = false;
    };

    __cfg.shares.luna.credentials = "/run/secrets/samba/luna/credentials";

    __cfg.mainUser = "psy";

    # services.xserver.desktopManager.gnome.enable = true;
    programs.hyprland.enable = true;

    # Configure network proxy if necessary
    # networking.proxy.default = "http://user:password@proxy:port/";
    # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

    # Set your time zone.
    time.timeZone = "Europe/Berlin";

    services = {
      ## power management, recommended by framework
      power-profiles-daemon.enable = true;
      tlp.enable = false;

      ## disable wakeup from usb peripherals
      udev.extraRules = ''
        ACTION=="add" SUBSYSTEM=="pci" ATTR{vendor}=="0x1022" ATTR{device}=="0x149c" ATTR{power/wakeup}="disabled"
      '';
    };

    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken. It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system.
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
    system.stateVersion = "25.05"; # Did you read the comment?
  };
}
