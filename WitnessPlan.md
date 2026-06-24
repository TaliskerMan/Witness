# Witness Project Plan

Witness is a smart workstation checkup tool designed to provide a healthy balance of security checks and realism for workstation protection.

## Goal
Develop a Flutter-based Workstation Checkup Dashboard ("Witness") that provides a robust, beautiful user interface while leveraging a dedicated Python script (`Witness.py`) executed via `pkexec` for accurate, privileged system monitoring.

## Phased Implementation Plan

### Phase 1: Foundation (Completed)
- [x] Initial Python backend script created (`Witness.py`)
- [x] Initialize Flutter project skeleton (`witness_app`)

### Phase 2: Backend Refinement (Completed)
- [x] Modify `Witness.py` to output strictly formatted JSON payloads instead of human-readable text.
- [x] Refine the existing security checks to ensure robustness.

### Phase 3: UI & Integration (Completed)
- [x] Design a premium, modern desktop UI in Flutter.
- [x] Create a Dart controller to execute `Witness.py` securely via `pkexec`.
- [x] Parse the JSON output in Dart and bind it to visual widgets (graphs, status cards).

### Phase 4: Extended Realism & Polish (Completed)
- [x] Define and implement "realism" features (Baselining, Late-Startup Detection, Blacklist).
- [x] Add visual alerting thresholds and potential desktop notifications.
- [ ] Finalize packaging for Linux distribution (DEB package, valid icons, desktop entry).

### Phase 5: V2 Auditor Toolkit (Up Next)
- [x] Set up local Git and Private GitHub Repository.
- [x] Active Threat Isolation & Sandboxing Service (SIGSTOP + Extracted Binary).
- [x] UI Theme Selection (System/Dark/Light) and Font Scalability (8-19).
- [x] In-App Help & Auditor Usage Instructions.
- [x] Static System Auditing (Users & Groups enumeration).
- [x] Full Snapshot Comparison capabilities.
- [x] Immutable investigative Evidence Logger.

### Phase 6: Advanced Persistence & Network Hunting (Ideation)
- [ ] Network Socket Auditing (Identify Reverse Shells & Listening Ports).
- [ ] File Integrity Monitoring (SHA-256 Hashing of Critical Binaries).
- [ ] SUID/SGID Privilege Escalation File Scanning.
- [ ] Cron Job & Persistence Auditing.
- [ ] Advanced Memory Dumping inside Quarantine Sandbox (`gcore`).

## Core Mechanisms
The application uses a Flutter frontend for presentation. The core logic executes a Python backend (`Witness.py`) using `psutil` and `datetime` parsing to check:
- Last reboot time
- Failed login attempts (last hour/day)
- Root process count
- New user creation

## Operational Requirements
- **SUDO Protocol**: All commands requiring `sudo` must be presented to the user for manual execution. The agent shall not auto-run `sudo` commands.
