# Witness v1.0.0 — Release Signing Plan

## Signing Identity

| Field | Value |
|-------|-------|
| Signer | Chuck Talk |
| Email / Key ID | `chuck@nordheim.online` |
| Key type | GPG (asymmetric, armored) |
| Signature type | Detached (`.asc`) |
| Hash algorithm | SHA-512 |

---

## What is signed and how

Every official release of Witness produces four artifacts:

| File | Description |
|------|-------------|
| `witness_<VERSION>_amd64.deb` | The installable Debian package |
| `witness_<VERSION>_amd64.deb.asc` | GPG armored detached signature of the DEB |
| `witness_<VERSION>_amd64.deb.sha512` | SHA-512 checksum of the DEB |
| `chuck_pubkey.asc` | Signer's exported GPG public key |

The `.asc` file is produced by:

```bash
gpg --local-user chuck@nordheim.online --armor --detach-sign witness_<VERSION>_amd64.deb
```

The public key is exported with:

```bash
gpg --armor --export chuck@nordheim.online > chuck_pubkey.asc
```

---

## User Verification Steps

```bash
# Import the signing key (only needed once)
gpg --import chuck_pubkey.asc

# Verify the GPG detached signature
gpg --verify witness_<VERSION>_amd64.deb.asc witness_<VERSION>_amd64.deb

# Verify the SHA-512 checksum
sha512sum -c witness_<VERSION>_amd64.deb.sha512
```

A successful GPG verification produces output like:

```
gpg: Signature made Mon 21 Apr 2025
gpg:                using RSA key ...
gpg: Good signature from "Chuck Talk <chuck@nordheim.online>"
```

---

## Build and Release Process

All signing is automated by `build_deb.sh` at the project root.
The script enforces the following sequence on every release:

1. `flutter build linux --release`
2. Stage DEB package layout (FHS-compliant)
3. `dpkg-deb --build --root-owner-group`
4. `sha512sum` → `.sha512` file
5. `gpg --detach-sign --armor` → `.asc` file
6. `gpg --export` → `chuck_pubkey.asc`
7. `gh release create/upload` — attaches all four artifacts

No unsigned packages are ever distributed.
