{config, ...}: let
  common = cachesModule: {self, ...}: {
    imports = [cachesModule];

    nix.settings.experimental-features = ["nix-command" "flakes"];

    # Allow unfree packages
    nixpkgs.config.allowUnfree = true;

    system.configurationRevision =
      builtins.toString
      (self.shortRev or self.dirtyShortRev or "unknown");
  };
in {
  internal.modules = {
    nixos.nix = common config.internal.modules.nixos.caches;
    darwin.nix = common config.internal.modules.darwin.caches;
  };
}
