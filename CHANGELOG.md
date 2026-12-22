# Changelog

All notable changes to Witness (the Linux security auditor) are documented in
this file. The format is based on [Keep a Changelog](https://keepachangelog.com/),
and the project adheres to [Semantic Versioning](https://semver.org/).

> Tagging note: earlier tags used an irregular `v1.0.0-5` style. Going forward,
> use clean SemVer tags (`v1.0.0`, `v1.0.1`, …) cut from the released commit.

## [Unreleased]

### Security / Fixed (Hunter re-scan 5)
- Quarantine: a failed or interrupted freeze (including Ctrl-C) now always resumes the process. If the resume itself fails, the report says the process is still frozen and gives the `kill -CONT` command.
- Quarantine: a failed SIGKILL after a successful freeze is reported as "frozen, kill failed" instead of total failure; a process that already exited counts as success.
- Snapshots: the invoking user's home, `~/.config` and Witness's own directory are refused when group- or world-writable. The private-group exception and group-membership lookup were removed because group lists cannot show every account that holds a group.

### Known design trade-offs (not fixed)
- Quarantine eligibility (`_is_quarantine_candidate`, `_is_protected_process`, `_is_untrusted_location`) is a heuristic. Tightening it risks killing legitimate root daemons; loosening it lets a rogue process evade quarantine. Isolation stays an explicit operator action on a verified, currently flagged process.
- With no boot grace period, legitimately late-starting services are flagged until they are baselined.

### Security / Fixed
Fixes for the 16 findings raised by SonarQube Hunter Agent (2026-12-18 scan).
Behaviour changes are marked **(behaviour change)**.
- **Root auditor is only ever run from `/usr/lib/witness/Witness.py`** (findings
  1, 3). The relative-path fallback and the hard-coded developer path are gone,
  so a script planted in the working directory can no longer run as root.
  **(behaviour change)** Without the installed package, the app shows an error
  instead of running a local copy.
- **The allowlist is now root-owned** (`/etc/witness_allowlist.json`, mode 0600)
  and changed only through `pkexec ... Witness.py --allow KEY` (findings 4, 6,
  8). The old per-user `~/.config/witness_allowlist.json` is no longer read, so
  an unprivileged user can no longer blind the root auditor. **(behaviour
  change)** "Accept" now asks for authentication, and entries from the old file
  must be accepted again.
- **Root-read files are checked before use** (findings 2, 8): the baseline and
  allowlist must be regular files, not symlinks, owned by root and not group- or
  world-writable, or they are ignored. The baseline is created with mode 0600.
- **Snapshots cannot be redirected** (findings 4, 5, 10): the invoking user's
  home comes from the account database (never `HOME`), and every directory and
  file is opened with `O_NOFOLLOW` and directory descriptors. The file is created
  new, mode 0600, and handed to the invoking user.
- **"Accept Risk" on an account anomaly now persists** (finding 11); it was a
  silent no-op that reappeared on every scan.
- **CSV export is safe to open in a spreadsheet** (finding 7): every field is
  quoted, formulas (`=`, `+`, `-`, `@`) are neutralised, line breaks cannot start
  a row, and the key and time columns get the same treatment.
- **A stored fix command is re-checked before it runs as root** (finding 15):
  `TrustedFixCommands` lists the 18 built-in commands and anything else is
  refused, so a poisoned database row can no longer execute.
- **The invariant test is stricter** (finding 16): it now rejects raw strings it
  cannot read, concatenation, adjacent literals, variables, interpolation and
  escapes, and fails when a command is missing from, or stale in,
  `TrustedFixCommands`.
- **The database is created private from the first byte** (finding 12): the
  folder is locked to 0700 and the file to 0600 before SQLite opens it, and a
  failed `chmod` now stops the app instead of being ignored.
- **A resolved finding that returns is marked `recurred`** (finding 13), not new.
- **The scan interval is clamped to 1 hour to 1 year** (finding 14), so a stored
  0 cannot make a scan due on every launch.
- **Follow-up to the 2026-12-22 re-scan (5 more findings):**
  - **The invoking user is no longer taken from the environment.** Root now uses the
    kernel's audit login uid (`/proc/self/loginuid`) and ignores `PKEXEC_UID` and
    `SUDO_UID`, so a launcher that keeps the caller's environment cannot choose whose
    home gets the snapshot. With no login uid (for example a container), snapshots go
    to root's own account.
  - **A group-writable `witness_snapshots` folder is tightened to 0700**, and a
    world-writable `~/.config` is refused, so another user cannot delete or swap
    snapshots.
  - **Quarantine cannot hit a recycled PID.** Signals go through the verified
    `psutil.Process` object (which refuses a reused PID), and the process must still
    have the name and executable that were flagged.
  - **A critical system process is protected unless it runs from an untrusted
    location.** A location is untrusted when the program, or any directory on the way
    to it, is not owned by root or is writable by everyone (so `/tmp`, `/home` and a
    user's own folders all count). A rogue program called `sshd` there can be
    quarantined, but a genuine service at any other root-owned path (`/opt`, snap,
    Nix) or with an unreadable path stays protected: the guard fails closed.
    **(behaviour change)**
  - **The 300-second boot grace period is gone**: a root process missing from the
    baseline is flagged whenever it started. **(behaviour change)** This may flag
    legitimate services that start late after an update, until they are accepted.
  - **Only some flagged processes can be quarantined.** A flagged process is
    quarantinable when it is on the blacklist, runs from an untrusted location, or
    has no recoverable executable. A flagged daemon that runs from a system location
    is reported but must be investigated by hand, so one click cannot freeze or kill a
    legitimate service. **(behaviour change)**
  - **A failed evidence copy resumes the process** instead of leaving it frozen.
  - **A group-writable `~/.config` is refused** unless the group is the user's own
    private group, so another user cannot swap the snapshot folder beneath it.
- Finding 9 (SIGKILL of any process) was already fixed by the merged remediation
  in PR #1; it closes on the next Hunter scan.
- **sysctl fixes no longer erase each other:** each sysctl remediation now writes
  its **own** drop-in file (`99-witness-rp-filter.conf`, `99-witness-source-route.conf`,
  `99-witness-icmp-broadcast.conf`) instead of all truncating the same
  `99-witness-security.conf`. Applying all three now actually applies all three.
- **SSH host-key regeneration is no longer a one-click fix:** regenerating the
  host key changes the server's identity (every client hits a
  "REMOTE HOST IDENTIFICATION HAS CHANGED" warning; an admin on SSH can be locked
  out), so the finding is now advisory with explicit manual steps and consequences.
- **fail2ban no longer edits shared config in place:** the `maxretry`/`bantime`
  fixes write idempotent `jail.d/` drop-ins instead of doing multi-expression
  `sed` surgery on `jail.local`, so re-applying is always safe.

### Added
- **Enforced root-trust invariant:** documented in `process_runner.dart` that a
  `fixCommand` (persisted to SQLite, executed as root via `pkexec`) MUST be a
  static constant, and added `test/fix_command_invariant_test.dart` which fails
  the build if any module's `fixCommand` interpolates scanned data.
- Unit tests for the risk scorer.

### Changed
- README: the scan-module table now lists all **8** modules (added AppArmor) and
  the Crypto row accurately describes the SSH host-key strength check.
- Repo hygiene: removed the leftover **Holf** references (`data/Holf.png`,
  `plan/HolfPlan.md`) and the dead `macos/` scaffolding for this Linux-only tool.
