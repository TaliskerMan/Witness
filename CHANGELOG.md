# Changelog

All notable changes to Witness (the Linux security auditor) are documented in
this file. The format is based on [Keep a Changelog](https://keepachangelog.com/),
and the project adheres to [Semantic Versioning](https://semver.org/).

> Tagging note: earlier tags used an irregular `v1.0.0-5` style. Going forward,
> use clean SemVer tags (`v1.0.0`, `v1.0.1`, …) cut from the released commit.

## [Unreleased]

### Security / Fixed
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
