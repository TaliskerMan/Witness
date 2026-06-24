---
date: 2026-05-02 10:27:54
created: 2026-05-02 10:26:55
---

Fail2ban uses a two-file configuration system: `jail.conf` (the default, shipped config) and `jail.local` (your custom overrides). You should **never edit `jail.conf` directly** — it gets overwritten on upgrades. Instead, `jail.local` overrides only what you need.

* * *

### How `jail.local` Works

Fail2ban merges `jail.conf` and `jail.local` at startup. `jail.local` wins on any key that appears in both. You only need to include the settings you want to change.

* * *

### Basic Structure

ini

```
[DEFAULT]
# Global settings that apply to ALL jails
bantime  = 10m
findtime = 10m
maxretry = 5
ignoreip = 127.0.0.1/8 ::1

[sshd]
# A specific jail — overrides DEFAULT for this service only
enabled  = true
port     = ssh
logpath  = %(sshd_log)s
backend  = %(sshd_backend)s
maxretry = 3
```

* * *

### Key Sections & Directives

**`[DEFAULT]`** — applies globally unless a jail overrides it:

| Directive | What it does | Example |
| --- | --- | --- |
| `bantime` | How long an IP is banned | `10m`, `1h`, `1d`, `-1` (permanent) |
| `findtime` | Window in which `maxretry` failures trigger a ban | `10m` |
| `maxretry` | Failed attempts before banning | `5` |
| `ignoreip` | IPs/CIDRs that are never banned | `127.0.0.1/8 192.168.1.0/24` |
| `banaction` | The firewall action used | `iptables-multiport` or `ufw` |
| `backend` | How log files are monitored | `auto`, `systemd`, `polling` |

**Individual jail sections** (e.g. `[sshd]`, `[nginx-http-auth]`):

| Directive | What it does |
| --- | --- |
| `enabled` | `true` activates the jail, `false` disables it |
| `port` | Port(s) to block (name or number) |
| `logpath` | Path to the log file to monitor |
| `filter` | Which filter rule set to use (matches `/etc/fail2ban/filter.d/`) |
| `maxretry` | Overrides DEFAULT for this jail only |

* * *

### Creating Your `jail.local`

bash

```
# Option 1: Start from scratch (recommended for a clean setup)
sudo nano /etc/fail2ban/jail.local

# Option 2: Copy jail.conf as a starting point, then trim it down
sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local
```

* * *

### A Practical Example

ini

```
[DEFAULT]
bantime  = 1h
findtime = 15m
maxretry = 5
ignoreip = 127.0.0.1/8 ::1 192.168.1.0/24  # your local network

[sshd]
enabled  = true
maxretry = 3        # stricter than DEFAULT for SSH

[nginx-http-auth]
enabled  = true
port     = http,https
logpath  = /var/log/nginx/error.log

[nginx-limit-req]
enabled  = true
port     = http,https
logpath  = /var/log/nginx/error.log
```

* * *

### After Editing

bash

```
# Check your config for syntax errors
sudo fail2ban-client -t

# Restart to apply changes
sudo systemctl restart fail2ban

# Verify jails are active
sudo fail2ban-client status

# Check a specific jail
sudo fail2ban-client status sshd
```

* * *

### Tips

- **Start minimal** — only enable jails for services you actually run.
- **Set `ignoreip`** with your own IP/subnet so you don't lock yourself out.
- **Use `bantime = -1`** for a permanent ban on repeat offenders (combine with `bantime.increment = true`).
- Available jail templates live in `/etc/fail2ban/jail.conf` — browse it for services like `apache`, `postfix`, `vsftpd`, etc.

<br>

Here's a minimal `jail.local` for banning users that fil more than 3 attempts at login for one hour:

<br>

bash

```
sudo nano /etc/fail2ban/jail.local
```

ini

```
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 3
ignoreip = 127.0.0.1/8 ::1

[sshd]
enabled = true
port    = ssh
logpath = %(sshd_log)s
backend = %(sshd_backend)s
```

**What this does:**

- Bans any IP for **1 hour** after **3 failed login attempts** within a **10-minute window**
- `ignoreip` protects localhost from ever being banned
- The `sshd` jail watches your SSH logs using fail2ban's built-in filter and log path variables

**Then apply it:**

bash

```
sudo fail2ban-client -t          # test config for errors
sudo systemctl restart fail2ban
sudo fail2ban-client status sshd # confirm the jail is running
```

**One important thing:** before you restart, make sure your own IP is in `ignoreip` if you're connecting remotely — otherwise 3 mistyped passwords and you're locked out:

ini

```
ignoreip = 127.0.0.1/8 ::1 YOUR.IP.ADDRESS.HERE
```