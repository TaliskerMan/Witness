<p align="center">
  <img src="../assets/witness.png" alt="Witness Logo" width="256" />
</p>

# Witness — Linux Security Auditor

Welcome to the official documentation for **Witness**, your read-only Linux security review and hardening advisor.

---

## Philosophy: Securing Without Harm

At its core, Witness is built on the philosophy of **"Securing Without Harm"**. Many security tools and scripts aggressively enforce hardening configurations, frequently mutating system state, modifying complex firewall rules, or locking down permissions without providing context. This often leads to broken services, loss of network connectivity, or inaccessible systems.

Witness takes a different approach. It acts purely as a **read-only observer and advisor**:
* **Zero Unintended Side Effects**: Witness audits your system's security posture (checking AppArmor profiles, Fail2Ban jails, UFW status, and more) but *will never* make unilateral changes to your system configurations.
* **Context-Driven Hardening**: Whenever a vulnerability or misconfiguration is found, Witness provides detailed insights and the exact command-line steps required to fix it, putting the power—and the context—back in your hands.

## Explicit Omissions

To honor the "Securing Without Harm" philosophy, Witness explicitly omits checks and remediation suggestions for highly volatile system components. These omissions are intentional, as aggressively altering them without deep domain knowledge is often harmful:

* **Aggressive Kernel `sysctl` Tuning**: Modifying advanced network stack parameters can cause sudden connectivity drops, packet loss, or kernel instability.
* **Destructive File Permission Overrides**: Recursively changing ownership or permissions on core system directories is avoided, as doing so incorrectly can render a Linux system unbootable.
* **Complex Custom Firewall Topologies**: While Witness verifies that a baseline firewall (UFW) is active, it refrains from managing complex `iptables` or `nftables` routing rules that might sever SSH access or break container environments like Docker.
* **Automated Package Removals**: Witness will not unilaterally remove "insecure" packages or swap out critical libraries, completely avoiding the risk of breaking system dependencies.

## Installation

Witness is distributed as a detached-signed `.deb` package to ensure authenticity and integrity.

### 1. Download the Release
Download the latest `witness_<version>_amd64.deb`, the `.asc` signature file, the `.sha512` checksum, and the public key from the [GitHub Releases](https://github.com/TaliskerMan/Witness/releases) page.

### 2. Verify the Package (Recommended)
Before installing, verify that the package has not been tampered with. For example, for version `1.0.0-3`:

```bash
# Import the developer's public key
gpg --import chuck_pubkey.asc

# Verify the cryptographic signature
gpg --verify witness_1.0.0-3_amd64.deb.asc witness_1.0.0-3_amd64.deb

# Verify the file integrity against the checksum
sha512sum -c witness_1.0.0-3_amd64.deb.sha512
```

### 3. Install Witness
Once verified, install the package using `dpkg`:
```bash
sudo dpkg -i witness_1.0.0-3_amd64.deb

# If you encounter any missing dependencies, resolve them with:
sudo apt-get install -f
```

## Use and Execution

Witness is designed to be highly accessible and easy to use.

### Launching the Application
* **GUI Desktop**: Open your GNOME AppGrid or desktop environment's application menu and click on the **Witness** icon.
* **Terminal**: Simply type `witness` in your terminal.

### Navigating the Interface
1. **Dashboard**: The main screen provides a high-level overview of your system's security score and active services. Click **"Run Audit"** to initiate a new security scan.
2. **Finding Details**: Click on any flagged item in the audit report to view its details. Witness will explain *why* the item was flagged, the potential risk, and provide a clear, copy-pasteable terminal command to safely remediate the issue.
3. **Audit History**: Review past audits to track your system's security improvements over time. Export reports if needed for compliance.
4. **Settings & Legal**: Access basic application configurations and read the End User License Agreement and privacy notices.

---
*Witness — Securing your system with transparency, education, and safety.*
