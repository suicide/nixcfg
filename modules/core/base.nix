{lib, ...}: {
  internal.modules = {
    nixos.base = {pkgs, ...}: {
      programs.zsh.enable = true;

      # List packages installed in system profile. To search, run:
      # $ nix search wget
      environment.systemPackages = with pkgs; [
        git
        vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
        wget
        clang
        gnumake

        lsof
      ];
    };

    darwin.base = {pkgs, ...}: {
      # Shadow macOS's /usr/bin/* xcrun stubs so CLI tools (e.g. starship)
      # resolving them via PATH do not trigger the Apple Command Line Tools prompt.
      environment.systemPackages = with pkgs; [
        git
        python3
        clang
        gnumake
      ];
    };
  };
}
