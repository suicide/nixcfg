{...}: {
  internal.modules = {
    nixos.hyprland = {
      __cfg.nix.caches.hyprland.enable = true;
    };

    home.hyprland = {
      config,
      pkgs,
      inputs,
      lib,
      ...
    }: {
      imports = [
        ./_hyprland.nix
      ];
    };
  };
}
