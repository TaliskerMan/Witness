---
date: 2026-05-02 11:14:31
created: 2026-05-02 11:13:53
---

## Unattended Upgrades

Here's how to install and configure `unattended-upgrades` so it shows `ii` (meaning **installed and properly configured**) when you run `dpkg -l | grep unattended`:

* * *

### 1\. Install the Package

bash

```
sudo apt update
sudo apt install unattended-upgrades apt-listchanges -y
```

* * *

### 2\. Enable & Configure It

bash

```
sudo dpkg-reconfigure -plow unattended-upgrades
```

This interactive prompt asks if you want automatic updates — select **Yes**. This creates/updates `/etc/apt/apt.conf.d/20auto-upgrades`.

* * *

### 3\. Verify the `ii` Status

bash

```
dpkg -l | grep unattended
```

You should see:

```
ii  unattended-upgrades  2.x  all  automatic installation of security upgrades
```

The `ii` means:

- First `i` — **desired state** is install
- Second `i` — **current state** is installed and configured

* * *

### 4\. Review the Main Config

The main config file is `/etc/apt/apt.conf.d/50unattended-upgrades`. The key sections:

bash

```
sudo nano /etc/apt/apt.conf.d/50unattended-upgrades
```

conf

```
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}";
    "${distro_id}:${distro_codename}-security";
    "${distro_id}ESMApps:${distro_codename}-apps-security";
    "${distro_id}ESM:${distro_codename}-infra-security";
};

// Automatically reboot if needed (e.g. kernel updates)
Unattended-Upgrade::Automatic-Reboot "false";

// Reboot time if above is true
Unattended-Upgrade::Automatic-Reboot-Time "02:00";

// Remove unused dependencies automatically
Unattended-Upgrade::Remove-Unused-Dependencies "true";

// Email notifications (optional)
// Unattended-Upgrade::Mail "you@example.com";
```

* * *

### 5\. Check the Auto-Upgrades Trigger File

bash

```
cat /etc/apt/apt.conf.d/20auto-upgrades
```

It should contain:

conf

```
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
```

- `"1"` means **daily**. Set to `"0"` to disable, or `"7"` for weekly.

* * *

### 6\. Test It (Dry Run)

bash

```
sudo unattended-upgrade --dry-run --debug
```

This simulates the upgrade without making any changes — useful to confirm it's working correctly.

* * *

### 7\. Check Logs

bash

```
cat /var/log/unattended-upgrades/unattended-upgrades.log
```

That's it — once `dpkg -l` shows `ii`, your system will automatically apply security updates daily without any manual intervention.