<div align="center">
  <img src="[https://github.com/TaliskerMan/Witness/main/assets/witness.png](https://github.com/TaliskerMan/Witness/blob/main/assets/witness.png)" width="128" height="128" alt="Witness">
  <h1>Witness</h1>
  <p><strong>Linux Security Auditor — Nordheim Online</strong></p>

  <p>
    <a href="https://github.com/TaliskerMan/Witness/releases/latest">
      <img src="https://img.shields.io/github/v/release/TaliskerMan/Witness?label=release&color=7C4DFF" alt="Latest Release">
    </a>
    <img src="https://img.shields.io/badge/platform-Linux-informational?logo=linux" alt="Linux">
    <img src="https://img.shields.io/badge/license-AGPL--3.0-blue" alt="AGPL-3.0">
    <img src="https://img.shields.io/badge/built%20with-Flutter-02569B?logo=flutter" alt="Flutter">
  </p>
</div>

---

Witness is a **read-only Linux security auditing application** for desktop Linux. It scans your system for common security misconfigurations, presents prioritised findings with clear explanations, and offers guided remediation — but **never makes any changes without your explicit confirmation**.

> **First, Do No Harm.** Witness will never silently modify your system. Every fix requires you to read a warning, check a box, and press a button.

---

## Features

### 🔍 Security Scan Modules

Witness ships with 8 built-in scan modules, each performing **read-only** checks:

| Module | What it checks |
|--------|----------------|
| **SSH** | `sshd_config` — PermitRootLogin, PasswordAuthentication, port exposure |
| **UFW** | Firewall status and default policies |
| **Sysctl** | Kernel hardening parameters (IP forwarding, ASLR, core dumps) |
| **Fail2Ban** | Fail2Ban installation and active jail configuration |
| **File Permissions** | World-writable files, unsafe `$PATH` entries, `/tmp` permissions |
| **Packages** | Unattended security upgrades, pending package updates |
| **AppArmor** | AppArmor service status with a guided complain-mode wizard |
| **Crypto** | System RNG quality, entropy pool health |

### 📊 Risk Scoring

Every scan produces a **0–100 security score** weighted by finding severity:

| Severity | Meaning |
|----------|---------|
| 🔴 Critical | Immediate risk — e.g. root SSH login enabled |
| 🟠 High | Significant exposure — e.g. firewall disabled |
| 🟡 Medium | Hardening gap — e.g. ASLR not fully enabled |
| 🔵 Low | Best-practice gap — e.g. weak SSH ciphers |
| ⚪ Info | Informational — no immediate action required |

### 📋 Scan History

- Every scan is persisted to a local SQLite database (`~/.local/share/witness/witness.db`)
- The **History** screen shows a timeline of all past scans with scores and finding counts
- Findings can be marked **Resolved** or **Suppressed** — suppressed findings reappear as **Recurred** if they return in a later scan

### 📄 PDF Report Export

The **History** screen lets you export any past scan as a signed PDF report:
- Sorted by severity (Critical → Info)
- Grouped by domain
- Optional raw evidence appendix toggle
- All evidence is sanitised before embedding — no control characters or ANSI codes in the output

### 🕐 Scheduled Scanning

Witness can run a background scan automatically on launch:
- Default interval: **daily** (configurable in Settings)
- Options: 12 hours / Daily / Every 2 days / Weekly
- Can be disabled entirely

### 🛡️ Guided Remediation

Each finding includes:
- A plain-English description of the issue
- **Why it matters** — the real-world risk if left unaddressed
- A suggested fix command (where applicable)
- A confirmation sheet with a **risk acknowledgement checkbox** before anything is executed

---

## Installation

### From the Official Release (Recommended)

Download the three files from the [latest release](https://github.com/TaliskerMan/Witness/releases/latest):

| File | Purpose |
|------|---------|
| `witness_1.0.0_amd64.deb` | Installable Debian/Ubuntu package |
| `witness_1.0.0_amd64.deb.asc` | GPG detached signature |
| `witness_1.0.0_amd64.deb.sha512` | SHA-512 checksum |
| `chuck_pubkey.asc` | Signer's public key |

#### Verify and install

```bash
# 1. Import the signing key
gpg --import chuck_pubkey.asc

# 2. Verify the GPG signature
gpg --verify witness_1.0.0_amd64.deb.asc witness_1.0.0_amd64.deb

# 3. Verify the checksum
sha512sum -c witness_1.0.0_amd64.deb.sha512

# 4. Install
sudo dpkg -i witness_1.0.0_amd64.deb
sudo apt-get install -f    # installs any missing dependencies
```

The package registers the Witness icon in GNOME, creates a `.desktop` launcher, and places the executable at `/usr/bin/witness`.

#### Dependencies (auto-resolved by apt)

- `libgtk-3-0` (≥ 3.22)
- `libglib2.0-0`
- `libc6`
- `libsqlite3-0`

---

## Building from Source

**Requirements:** Flutter SDK (stable channel), `dpkg-deb`, `gpg`, `gh` CLI

```bash
git clone https://github.com/TaliskerMan/Witness.git
cd witness
flutter pub get
flutter build linux --release
```

To build and sign the full DEB release package:

```bash
bash build_deb.sh
```

The script will:
1. Run `flutter build linux --release`
2. Stage the correct FHS package layout
3. Install GNOME hicolor icons at 48×48, 128×128, and 256×256
4. Write the `.desktop` entry with `StartupWMClass=witness`
5. Build the DEB with `dpkg-deb`
6. Generate a SHA-512 checksum
7. GPG detach-sign the package
8. Export the public key
9. Push a tagged GitHub release via `gh`

Artifacts are written to `packaging/linux_build/artifacts/`.

---

## Security Design

Witness is built around a strict set of security principles:

| Principle | Implementation |
|-----------|---------------|
| **First, Do No Harm** | All scans are read-only. Fixes require explicit multi-step user confirmation |
| **No shell injection** | All subprocess calls use validated argument lists — no `sh -c` expansion |
| **Local-only data** | No network calls. All scan data stays on your machine |
| **Database hardening** | The SQLite database is created with `chmod 600` — only the owning user can read it |
| **PDF sanitisation** | Raw evidence is stripped of ANSI escapes and control characters before PDF embedding |
| **Parameterised SQL** | The single raw SQL query uses a prepared-statement placeholder — no injection possible |

The codebase was audited with **Snyk SAST** prior to the v1.0.0 release (0 issues found).

---

## Data Storage

All data is stored locally in standard XDG directories:

| Path | Contents |
|------|---------|
| `~/.local/share/witness/witness.db` | Scan history and findings (SQLite, mode 0600) |
| `~/Documents/Witness/reports/` | Exported PDF reports |

Witness does not phone home, collect telemetry, or require an internet connection.

---

## License

Witness is free software released under the **GNU Affero General Public License v3.0 (AGPL-3.0)**.

A full copy of the license is included in the [`LICENSE`](LICENSE) file and is viewable from within the application under **About → License**.

© 2025 Chuck Talk · Nordheim Online
