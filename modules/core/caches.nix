{...}: let
  caches = {
    hyprland = {
      url = "https://hyprland.cachix.org";
      publicKey = "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=";
    };
    numtide = {
      url = "https://cache.numtide.com";
      publicKey = "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=";
    };
  };

  cacheModule = {
    config,
    lib,
    ...
  }: let
    cfg = config.__cfg.nix.caches;
    enabledCaches = lib.attrValues (lib.filterAttrs (name: _: cfg.${name}.enable) caches);
  in {
    options.__cfg.nix.caches =
      lib.mapAttrs (name: cache: {
        enable = lib.mkEnableOption "the ${name} binary cache (${cache.url})";
      })
      caches;

    config = lib.mkIf (enabledCaches != []) {
      nix.settings = {
        extra-substituters = map (c: c.url) enabledCaches;
        extra-trusted-public-keys = map (c: c.publicKey) enabledCaches;
      };
    };
  };
in {
  internal.modules = {
    nixos.caches = cacheModule;
    darwin.caches = cacheModule;
  };
}
