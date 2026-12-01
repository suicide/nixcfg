# SOPS Key Rotation

This guide covers rotating the age identities used to decrypt SOPS secrets in
this repository, including the planned migration to post-quantum (hybrid)
identities, and the rollback procedure.

## Current Layout

Secrets live under `secrets/` and are decrypted with one age identity file per
host, selected by `sops.age.keyFile`. Rotations use dated key files and update
that configured path so older identities can be retained for rollback.

| Consumer | Configured in | Key file |
| --- | --- | --- |
| NixOS system secrets (`psy-fw13`, `psy-work1`) | `modules/hosts/_<host>/sops.nix` | `/persist/home/psy/.config/sops/age/keys.txt` |
| Home Manager secrets (Linux) | `modules/services/sops.nix` | `~/.config/sops/age/keys.txt` |
| Home Manager secrets (`psy-mac`) | `modules/services/sops.nix` | `/Users/A342343/.config/sops/age/keys-202611.txt` |

On the Linux hosts, `~/.config/sops` is persisted to
`/persist/home/psy/.config/sops` by `modules/home/credentials.nix`, so the
system and Home Manager paths resolve to the same file.

NixOS system secrets are installed to `/run/secrets/...` during activation.
Home Manager secrets are installed to `~/.config/sops-nix/secrets/...`. On this
configuration sops-nix uses activation scripts, not a dedicated systemd service,
so decryption failures surface during `switch`, not as a separate unit.

Recipients are declared in `.sops.yaml`:

- `psy` is a recipient for every file.
- `psy-mms` is an additional recipient for `secrets/users/psy-mac.yaml` only.

## Key File Convention

- Store one identity per dated file named `keys-YYYYMM.txt`, for example
  `keys-202611.txt`. Do not overwrite an existing key file.
- `sops-nix` reads only the file at `sops.age.keyFile`, but that file may
  contain several identities, one per line. An identity is usable on a machine
  only if it is present in that configured file (or supplied by the process
  doing the decryption).
- Keep the private key outside the repository and outside the Nix store.
- Create key files with mode `0600`; `age-keygen -o` does this by default.
- Retain the previous key file after a rotation. It is required to roll back to
  a configuration generation that still uses the old file and old ciphertext.
- Public recipients (the `age1...` strings) are safe to commit in
  `.sops.yaml`; private identities (`AGE-SECRET-KEY-...`) must never be
  committed or pasted anywhere persistent.

After switching to a dated key file, interactive `sops` commands need to be
told which identity to use:

```shell
export SOPS_AGE_KEY_FILE="$HOME/.config/sops/age/keys-202611.txt"
```

`sops-nix` does not use that environment variable; it reads the path from
`sops.age.keyFile` in the Nix configuration.

## Post-Quantum Migration

### Prerequisites

Validate tool support before generating anything. Hybrid recipients use
ML-KEM-768 combined with X25519 and require age 1.3.0 or newer, plus a SOPS
build that bundles age 1.3.0 or newer.

```shell
nix shell nixpkgs#age -c age --version
nix shell nixpkgs#sops -c sops --version
```

Versions verified for this repository on 2026-11-23: age 1.3.2, SOPS 3.13.3.
Re-check on every machine that will decrypt secrets, including macOS.

### 1. Generate the new identity

```shell
age-keygen -pq -o "$HOME/.config/sops/age/keys-202611.txt"
```

The public key is printed to stderr and looks like `age1pq1...`. Record it for
`.sops.yaml`.

### 2. Provision the identity

Copy the new key file to every machine that must decrypt secrets, and to a
secure offline backup. Do not remove the old key yet. On Linux the destination
is inside the persisted home:

```text
/persist/home/psy/.config/sops/age/keys-202611.txt   # psy-fw13, psy-work1
/Users/A342343/.config/sops/age/keys-202611.txt       # psy-mac
```

### 3. Update the creation rules

Replace the recipient(s) in `.sops.yaml` with new hybrid public key(s). The
access arrangement is preserved:

- `psy` remains a recipient for every file.
- `psy-mms` remains an additional recipient for `secrets/users/psy-mac.yaml`
  only, and also migrates to a new hybrid identity. Generate it the same way and
  provide the private key to its holder. It only needs to be installed on a
  host whose configured key file should decrypt that secret.

### 4. Apply the recipients to existing files

If a previous run already applied the recipients and rotated the data keys, the
old identity can no longer decrypt them; skip to step 6 and verify instead.

Run from the repository root so `.sops.yaml` creation rules resolve. This step
rewraps the existing SOPS data key for the new recipients; it does not generate
a new data key. It needs the **old** identity, because the current data key must
be decrypted to rewrap it:

```shell
set -euo pipefail

files=(
  secrets/legacy.yaml
  secrets/hosts/psy-fw13.yaml
  secrets/hosts/psy-work1.yaml
  secrets/users/psy.yaml
  secrets/users/psy-mac.yaml
)

for f in "${files[@]}"; do
  sops updatekeys "$f"
done
```

`sops updatekeys` prints the recipient changes and asks for confirmation. Hybrid
recipients are several kilobytes each, so the diff is long; pass `-y` to skip the
prompt once the change looks right. Review the result with `git diff` and use
`git checkout -- <file>` if a file needs to be redone.

After a successful `updatekeys`, the old identity no longer decrypts the working
copy of that file.

### 5. Rotate the data keys

Generate a fresh SOPS data key for every file and re-encrypt all values with it.
Use the **new** identity; the old one no longer has access:

```shell
export SOPS_AGE_KEY_FILE="$HOME/.config/sops/age/keys-202611.txt"

for f in "${files[@]}"; do
  sops rotate --in-place "$f"
done
```

`updatekeys` alone leaves the original data key in place, so this second step is
required for a post-quantum migration. `sops rotate` also re-encrypts all values,
so it must complete before any host is updated.

### 6. Verify

Every intended recipient must decrypt every file it is meant to read. In the same
shell that defined `files`, test with only the new identity selected:

```shell
for f in "${files[@]}"; do
  SOPS_AGE_KEY_FILE="$HOME/.config/sops/age/keys-202611.txt" \
    sops decrypt "$f" > /dev/null
done
```

Also confirm that the retired identity no longer decrypts the migrated files:

```shell
SOPS_AGE_KEY_FILE="$HOME/.config/sops/age/keys.txt" \
  sops decrypt secrets/users/psy.yaml > /dev/null
# expected: non-zero exit and "no identity matched any of the recipients"
```

Do not rely on the file metadata to enumerate recipients: current SOPS versions
store the age data-key stanza as an encrypted `enc` block, not as readable
recipient strings.

### 7. Point the configuration at the new key file

Update each `sops.age.keyFile` reference:

- `modules/services/sops.nix` (default Home Manager path; covers macOS too).
- `modules/hosts/_psy-fw13/sops.nix`.
- `modules/hosts/_psy-work1/sops.nix`.

### 8. Deploy and verify per host

The key file must be in place **before** applying the configuration. Apply one
host at a time and confirm activation succeeded:

```shell
sudo nixos-rebuild switch --flake .#psy-fw13
sudo test -r /run/secrets/samba/luna/credentials
test -r "$HOME/.config/sops-nix/secrets/nix/github_token"
```

On macOS:

```shell
sudo darwin-rebuild switch --flake .#psy-mac
```

### 9. Retire the old identity

After step 4 the old identity can no longer decrypt the migrated files; it is
retained only for old commits and old system generations. Once every host is
verified, remove it from online hosts, keep it in an offline archive, and note
the date and which files it can decrypt. Keep the archive for as long as
rollback to pre-migration generations or old Git history must remain possible.

## Rollback

Rolling back requires a matching pair of configuration and ciphertext:

1. Check out or switch to the generation/commit that references the old key path
   and contains the old encrypted files.
2. Restore the old key file at the path that generation expects.
3. Rebuild.

NixOS generation rollback alone is not sufficient: it does not restore the key
file, and new ciphertext cannot be decrypted by an old identity. Conversely,
restoring an old key file does nothing unless the matching old ciphertext is
also restored.

Because the key path is recorded in the Nix configuration, keeping both dated key
files on disk means a rollback only has to recreate the file at the expected
path, without any external symlink state.

## Key Rotation vs Credential Rotation

Rotating the age identity changes who can decrypt **new** ciphertext. It does
not revoke copies that already exist in Git history, backups, or caches, and it
does not change the credentials stored inside the files. If historical
ciphertext must be treated as exposed, rotate the underlying credentials at
their issuers and update the files afterward.

## Migration Checklist

- [ ] Tool versions verified on every decrypting machine (age >= 1.3.0, SOPS
      with age >= 1.3.0)
- [ ] New hybrid identity generated and backed up for `psy`
- [ ] New hybrid identity generated for `psy-mms` and provided to its holder
- [ ] Identity provisioned to all hosts
- [ ] `.sops.yaml` updated
- [ ] All five secret files re-encrypted with fresh data keys
- [ ] Positive decryption test with new identity per file and recipient
- [ ] Negative decryption test with retired identity
- [ ] Configuration key paths updated
- [ ] Each host applied and activation verified
- [ ] Old identity archived offline; retirement date recorded
- [ ] Rollback procedure tested
