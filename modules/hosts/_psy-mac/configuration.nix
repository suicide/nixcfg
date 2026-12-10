{
  config,
  pkgs,
  inputs,
  ...
}: {
  config = {
    system.primaryUser = "A342343";

    users.users.A342343 = {
      name = "A342343";
      home = "/Users/A342343";
      shell = pkgs.zsh;
    };

    __cfg.sops.enable = true;
    __cfg.nix.caches.numtide.enable = true;

    system.keyboard = {
      enableKeyMapping = true;
      swapCapsLockAndEscape = true;
      swapLeftCtrlAndFn = true;
    };

    system.defaults.hitoolbox.AppleFnUsageType = "Do Nothing";

    system.stateVersion = 6;
  };
}
