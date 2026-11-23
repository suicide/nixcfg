# Project Architecture

This document provides a high-level overview of the repository's structure, the
custom module system, and the secrets management workflow.

## Directory Structure

- **`modules/hosts/`**: Host entrypoints  (e.g., `psy-fw13.nix`, `psy-mac.nix`)
  and per-host private leaves under `_<hostname>/` directories (e.g.,
  `_psy-fw13/`). The `_` prefix prevents `import-tree` from auto-discovering
  them; each is imported explicitly by its corresponding entrypoint.
- **`secrets/`**: Encrypted SOPS secret files, organized by domain:
  - **`secrets/hosts/`**: Per-host secret files (e.g., `psy-fw13.yaml`).
  - **`secrets/users/`**: Per-user secret files (e.g., `psy.yaml`, `psy-mac.yaml`).
  - **`secrets/legacy.yaml`**: Unreferenced legacy secret file.
- **`home-manager/`**: Contains user-level configurations (shell, editors, GUI
  apps) managed by Home Manager.
  - **`modules/`**: Atomic Home Manager modules (e.g., `git.nix`, `hyprland/`,
    `neovim/`).
- **`modules/`**: Auto-discovered flake-parts modules. New configuration belongs
  here and is organized by feature, user, or host.
  - **`core/`**: Flake-wide systems, package outputs, and Home Manager wiring.
  - **`hosts/`**: NixOS and nix-darwin configuration entrypoints and private
    per-host leaves.
  - **`services/`**: Cross-cutting service integrations such as SOPS.
  - **`users/`**: User modules shared by host configurations.
    - **`users/psy.nix`**: Registers the shared Linux user profile
      (`home.psy`) and the mutually exclusive Mac-specific user profile
      (`home."psy-mac"`). The Mac profile is opt-in per-host so future Darwin
      hosts can add their own Mac-only overrides without pulling in psy-mac's
      declarations.
    - **`users/psy/`**: Leaf modules for user `psy`.
      - **`users/psy/_sops.nix`**: Shared Linux user SOPS secrets (reads from
        `secrets/users/psy.yaml`). Every secret explicitly sets `sopsFile`
        because there is no global `defaultSopsFile`.
      - **`users/psy/_sops-darwin.nix`**: Mutually exclusive Mac-specific user
        secrets (reads from `secrets/users/psy-mac.yaml`). Imported only on
        macOS; the shared declarations in `_sops.nix` do not apply.
- **`packages/`**: Contains custom package definitions exposed by the flake.

## Dendritic Flake Structure

`flake.nix` delegates to `flake-parts` and recursively imports `modules/` with
[`import-tree`](https://github.com/vic/import-tree). Each non-private `.nix`
file in `modules/` is therefore a flake-parts module.

The transition is incremental. Existing NixOS, nix-darwin, Home Manager, host,
and package files remain explicit implementation leaves until their feature is
migrated. Do not add new files to those legacy trees unless they are host-local
or generated inputs such as hardware configuration. New shared configuration
belongs in `modules/`.

Files or directories prefixed with `_` are excluded from `import-tree` and may
be imported explicitly by the module that owns them.

## The `__cfg` Module Pattern

This project uses a custom namespace `__cfg` for all project-specific
configuration options. This separates "our" options from standard NixOS/Home
Manager options, making it clear which settings are defined internally.

### Example

In a module (e.g., `nixos/secureboot.nix`):

```nix
options = {
  __cfg.secureboot.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Enable secure boot";
  };
};
```

In a host config (`modules/hosts/_psy-fw13/configuration.nix`):

```nix
__cfg.secureboot.enable = true;
```

This pattern allows for toggling complex features (like Secure Boot with
Lanzaboote or SOPS integration) with simple boolean flags in the host
configuration.

## Module Hierarchy

1. **Host Configuration**: The entry point is defined in `modules/hosts/` and
   imports its host-local configuration.
2. **System Modules (`nixos/`)**: Define system-wide settings.
3. **User Modules (`home-manager/`)**: Define the user environment. Home Manager
   is integrated into NixOS and nix-darwin, so user configuration is built
   alongside the system.

## Secrets Management (SOPS)

We use [sops-nix](https://github.com/Mic92/sops-nix) to manage secrets.

- **Workflow**: Secrets are encrypted using `age` keys.
- **Key Source**: Every host references an age identity file through
  `sops.age.keyFile`. NixOS hosts use
  `/persist/home/psy/.config/sops/age/keys.txt`; Home Manager uses
  `~/.config/sops/age/keys.txt`, which persistence maps to the same file on
  Linux. Keys are not derived from SSH host keys.
- **Storage**: Encrypted secrets are stored in `.yaml` files under `secrets/`,
  organized by domain: `secrets/hosts/<hostname>.yaml` for per-host secrets and
  `secrets/users/<username>.yaml` for per-user secrets.
- **Decryption**: During activation, sops-nix decrypts system secrets into
  `/run/secrets/...` and Home Manager secrets into
  `~/.config/sops-nix/secrets/...`.
