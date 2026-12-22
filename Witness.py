#!/usr/bin/env python3
import psutil
import time
import os
import re
import sys
import json
import pwd
import stat
import argparse
from datetime import datetime, timedelta

# Witness: Part of the Witness smart workstation checkup suite.
# Purpose: Perform a robust security health check on a Linux workstation with anomaly detection.

BASELINE_FILE = '/etc/witness_baseline.json'
# Root-owned allowlist. It lives next to the baseline so that only root can
# change it (written through `--allow`, which needs pkexec). A user-writable
# allowlist let any local user blind the root auditor.
ALLOWLIST_FILE = '/etc/witness_allowlist.json'
MAX_KEY_LENGTH = 4096
BLACKLIST = {'nc', 'nmap', 'john', 'hydra', 'sqlmap', 'wireshark', 'tcpdump'}
CRITICAL_PROCESS_NAMES = {'systemd', 'init', 'sshd', 'dbus-daemon', 'login',
                          'systemd-logind', 'polkitd', 'getty', 'agetty'}

try:
    import spwd
except ImportError:
    spwd = None
    
import shutil
import logging

try:
    logging.basicConfig(
        filename='/var/log/witness_audit.log',
        level=logging.WARNING,
        format='%(asctime)s - AUDIT EVIDENCE - %(levelname)s - %(message)s'
    )
except PermissionError:
    pass # Non-root executions quietly skip logging

def _is_root():
    return os.geteuid() == 0


UNSET_LOGINUID = 4294967295


def _login_uid():
    """The audit login uid of this process, or None when unreadable.

    The kernel sets it once, when the user logs in, and an unprivileged process
    cannot change it. pkexec and sudo pass it on unchanged, so unlike an
    environment variable it cannot be forged by whoever started this run."""
    try:
        with open('/proc/self/loginuid') as handle:
            return int(handle.read().strip())
    except (OSError, ValueError):
        return None


def get_real_user():
    """Returns the account database entry of the user who started this run.

    The home directory always comes from the account database, never from the
    HOME environment variable. When running as root, the invoking user is the
    kernel's audit login uid (see _login_uid), and only when it names a real,
    non-root account. PKEXEC_UID and SUDO_UID are deliberately not used: a
    launcher that keeps the caller's environment would let that caller choose
    the account root writes to. If no login uid is set (for example in a
    container), root's own account is used."""
    if _is_root():
        login = _login_uid()
        if login not in (None, UNSET_LOGINUID, 0):
            try:
                return pwd.getpwuid(login)
            except (KeyError, OverflowError):
                pass  # no such account: fall back to the account this process runs as
    return pwd.getpwuid(os.geteuid())


def get_real_user_home():
    """Home directory of the invoking user, from the account database."""
    return get_real_user().pw_dir


def _read_trusted_list(path):
    """Reads a JSON list of strings from a file that only root (or this process's
    own user) may have written. A symlink, a non-regular file, a file owned by
    anyone else, a group- or world-writable file, or malformed content all give []."""
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW)
    except OSError:
        return []
    try:
        info = os.fstat(fd)
        trusted_owner = info.st_uid in (0, os.geteuid())
        if not (stat.S_ISREG(info.st_mode) and trusted_owner and info.st_mode & 0o022 == 0):
            logging.error(f"UNTRUSTED LIST IGNORED: {path} (wrong type, owner or mode)")
            return []
        with os.fdopen(fd, 'r') as handle:
            fd = -1  # now owned by the file object
            data = json.load(handle)
    except (OSError, ValueError):
        return []
    finally:
        if fd >= 0:
            os.close(fd)
    if not isinstance(data, list):
        return []
    return [item for item in data if isinstance(item, str) and 0 < len(item) <= MAX_KEY_LENGTH]


def _write_private_file(path, text):
    """Creates a new file with mode 0600 and writes text. Fails if path exists
    (O_EXCL) or is a symlink (O_NOFOLLOW)."""
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600)
    with os.fdopen(fd, 'w') as handle:
        handle.write(text)


def is_valid_process_key(key):
    """A process key is printable text without control characters and not absurdly long."""
    return (isinstance(key, str) and 0 < len(key) <= MAX_KEY_LENGTH
            and not any(ord(ch) < 32 or ord(ch) == 127 for ch in key))


def allow_process_key(key):
    """Adds key to the root-owned allowlist. Requires root."""
    if not _is_root():
        return {"status": "error", "message": "Allowlist changes need root (run through pkexec)."}
    if not is_valid_process_key(key):
        return {"status": "error", "message": "Invalid process key."}
    existing = _read_trusted_list(ALLOWLIST_FILE)
    if key not in existing:
        existing.append(key)
        temporary = ALLOWLIST_FILE + '.tmp'
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass
        _write_private_file(temporary, json.dumps(existing))
        os.replace(temporary, ALLOWLIST_FILE)
        logging.warning(f"ALLOWLIST UPDATED: {key}")
    return {"status": "success", "message": "Allowed."}

def get_boot_time():
    boot_time_timestamp = psutil.boot_time()
    return datetime.fromtimestamp(boot_time_timestamp).isoformat()

def _describe_root_process(proc):
    """Build the record for one root process, or None for a kernel thread."""
    name = proc.info.get('name', 'Unknown')
    exe = proc.info.get('exe') or ''
    raw_cmd = proc.info.get('cmdline')
    cmdline = ' '.join(raw_cmd) if raw_cmd else ''
    create_time = proc.info.get('create_time', 0)

    if name.startswith('[') and name.endswith(']') and not exe:
        return None

    return {
        "pid": proc.pid,
        "name": name,
        "exe": exe,
        "cmdline": cmdline,
        "create_time": create_time
    }


def _process_anomaly(proc_info, proc_key, kind, msg):
    return {
        "pid": proc_info['pid'],
        "type": kind,
        "process": proc_info['name'],
        "process_key": proc_key,
        "details": msg,
        "cmdline": proc_info['cmdline'],
        "quarantinable": _is_quarantine_candidate(kind, proc_info['exe'])
    }


def _gather_root_processes():
    """Returns (current_processes, anomalies) for every process running as root."""
    current_processes = {}
    anomalies = []

    for proc in psutil.process_iter(['name', 'username', 'exe', 'cmdline', 'create_time']):
        try:
            if proc.info.get('username') != 'root':
                continue
            proc_info = _describe_root_process(proc)
            if proc_info is None:
                continue

            proc_key = f"{proc_info['name']}::{proc_info['exe']}"
            current_processes[proc_key] = proc_info

            if proc_info['name'] in BLACKLIST:
                msg = f"Running blacklisted process: {proc_info['cmdline']}"
                anomalies.append(_process_anomaly(proc_info, proc_key, "Blacklisted", msg))
                logging.critical(f"BLACKLISTED DEVIATION: {msg}")

        except (psutil.NoSuchProcess, psutil.AccessDenied):
            pass  # ZombieProcess derives from NoSuchProcess, so it is covered

    return current_processes, anomalies


def _load_baseline(current_processes, anomalies):
    """Returns (baseline_set, is_new_baseline): the root baseline plus the root-owned allowlist.
    On the first run the current root processes are saved as the baseline (mode 0600)."""
    baseline = []
    is_new_baseline = False

    # Root level baseline
    if os.path.lexists(BASELINE_FILE):
        baseline.extend(_read_trusted_list(BASELINE_FILE))
    else:
        # Create it privately on first run: new file, no symlink, mode 0600
        is_new_baseline = True
        try:
            _write_private_file(BASELINE_FILE, json.dumps(list(current_processes.keys())))
        except Exception as e:
            anomalies.append({
                "type": "System Error",
                "process": "Baseline Capture",
                "process_key": "error",
                "details": f"Could not save root baseline: {e}",
                "cmdline": ""
            })

    # Manual allowlist (root-owned; changed only through --allow)
    baseline.extend(_read_trusted_list(ALLOWLIST_FILE))

    # Convert to set for O(1) lookups
    return set(baseline), is_new_baseline


def _flag_unbaselined(current_processes, baseline_set, anomalies):
    """Adds an anomaly for every root process that is not in the baseline.

    There is no grace period after boot: a process that starts in the first
    minutes is just as able to be malicious, and exempting it made it invisible."""
    for proc_key, proc_info in current_processes.items():
        if proc_key in baseline_set:
            continue

        display_cmd = proc_info['cmdline'] if len(proc_info['cmdline']) > 0 else proc_info['exe']
        msg = f"New root process not in baseline: {display_cmd}"
        anomalies.append(_process_anomaly(proc_info, proc_key, "Anomalous Root Process", msg))
        logging.warning(msg)


def check_root_processes():
    # 1. Gather all current root processes
    current_processes, anomalies = _gather_root_processes()

    # 2. Load Root Baseline and User Whitelist Combined
    baseline_set, is_new_baseline = _load_baseline(current_processes, anomalies)

    # 3. Compare with Final Baseline
    if not is_new_baseline and baseline_set:
        _flag_unbaselined(current_processes, baseline_set, anomalies)

    return {
        "count": len(current_processes),
        "anomalies": anomalies,
        "warning": len(anomalies) > 0,
        "is_new_baseline": is_new_baseline,
        "all_processes": current_processes
    }

def parse_syslog_time(log_line):
    try:
        timestamp_str = log_line[:15]
        syslog_time = datetime.strptime(timestamp_str, "%b %d %H:%M:%S")
        current_time = datetime.now()
        syslog_time = syslog_time.replace(year=current_time.year)
        
        if syslog_time > current_time + timedelta(days=1):
            syslog_time = syslog_time.replace(year=current_time.year - 1)
        return syslog_time
    except ValueError:
        return None

def scan_auth_log(log_path='/var/log/auth.log'):
    result = {
        "failed_logins_last_hour": 0,
        "new_users_today": 0,
        "warning": False,
        "error": None
    }
    
    if not os.path.exists(log_path):
        result["error"] = f"Log file {log_path} not found."
        return result

    one_hour_ago = datetime.now() - timedelta(hours=1)
    try:
        with open(log_path, 'r') as f:
            for line in f:
                log_time = parse_syslog_time(line)
                if not log_time: continue
                if ("Failed password" in line or "authentication failure" in line) and log_time > one_hour_ago:
                    result["failed_logins_last_hour"] += 1
                if ("new user" in line or "add user" in line) and log_time.date() == datetime.now().date():
                    result["new_users_today"] += 1
    except PermissionError:
        result["error"] = f"Permission denied reading {log_path}. Ensure pkexec is used."
        return result

    if result["failed_logins_last_hour"] > 5 or result["new_users_today"] > 0:
        result["warning"] = True
    return result

def _account_anomaly(p, kind, details, marker):
    return {
        "type": kind,
        "process": f"User: {p.pw_name}",
        "process_key": f"user::{p.pw_name}",
        "details": details,
        "cmdline": marker
    }


def _has_no_password(name):
    """True when the shadow entry for name has an empty password (needs root)."""
    if not spwd:
        return False
    try:
        return spwd.getspnam(name).sp_pwdp == ''
    except KeyError:
        return False


def _has_risky_system_shell(p):
    """True for a system account (UID < 1000, not root) with an interactive login shell."""
    if p.pw_uid >= 1000 or p.pw_name == 'root':
        return False
    return not any(word in p.pw_shell for word in ('nologin', 'false', 'sync'))


def _anomalies_for_account(p):
    """Every anomaly found for one account entry."""
    found = []
    # Check for rogue UID 0
    if p.pw_uid == 0 and p.pw_name != 'root':
        found.append(_account_anomaly(
            p, "Critical Security Anomaly",
            f"User {p.pw_name} has UID 0 (Root Equivalency)!", "UID 0"))
    # Check for empty passwords if running as root
    if _has_no_password(p.pw_name):
        found.append(_account_anomaly(
            p, "Critical Security Anomaly",
            f"User {p.pw_name} has NO PASSWORD set!", "Empty Password"))
    # Interactive shells for system users (often risky)
    if _has_risky_system_shell(p):
        found.append(_account_anomaly(
            p, "System Account Anomaly",
            f"System account {p.pw_name} has an active login shell: {p.pw_shell}",
            "Interactive Shell"))
    return found


def _drop_accepted(anomalies):
    """Honour "Accept Risk": an anomaly the operator allowed through the root-owned
    allowlist stays suppressed, so accepting it is not a no-op."""
    allowed = set(_read_trusted_list(ALLOWLIST_FILE))
    kept = []
    for item in anomalies:
        if item["process_key"] in allowed:
            logging.warning(f"ACCOUNT ANOMALY ACCEPTED BY OPERATOR: {item['process_key']}")
        else:
            kept.append(item)
    return kept


def get_users_and_groups():
    users = []
    anomalies = []

    for p in pwd.getpwall():
        users.append({
            "name": p.pw_name,
            "uid": p.pw_uid,
            "gid": p.pw_gid,
            "shell": p.pw_shell
        })
        anomalies.extend(_anomalies_for_account(p))

    anomalies = _drop_accepted(anomalies)
    return {
        "count": len(users),
        "anomalies": anomalies,
        "warning": len(anomalies) > 0
    }

SANDBOX_DIR = '/opt/witness_sandbox'
class IsolationRefused(Exception):
    """The quarantine request failed a safety check; nothing was signalled."""


def _is_untrusted_location(exe):
    """True when exe sits somewhere an unprivileged user could have put it.

    Walks the path from the top: if the file or any directory on the way is not
    owned by root, or is writable by everyone, a user could have planted or swapped
    the program. Symlinks are skipped (the path of a running process is already
    resolved), and the walk stops at the first component that does not exist, for
    example a deleted binary, judging the part that is there."""
    path = '/'
    for part in (piece for piece in exe.split('/') if piece):
        path = os.path.join(path, part)
        try:
            info = os.lstat(path)
        except OSError:
            break
        if stat.S_ISLNK(info.st_mode):
            continue
        if info.st_uid != 0 or info.st_mode & 0o002:
            return True
    return False


def _is_protected_process(name, exe):
    """True for a critical system process: a protected name that does not run from a
    location a user could have written to.

    The name alone is chosen by whoever runs the program, so a rogue binary called
    'sshd' in a user-writable place is NOT protected. But the guard fails closed: a
    genuine service at a non-standard path (/opt, snap, Nix) or with an unreadable
    executable path stays protected, because only an untrusted location proves it is
    not the real one."""
    if name not in CRITICAL_PROCESS_NAMES:
        return False
    return exe == '' or not _is_untrusted_location(exe)


def _is_quarantine_candidate(kind, exe):
    """True when a flagged process may be quarantined (frozen or killed).

    A process is flagged whenever it is not in the baseline, which includes a
    legitimate daemon installed after the baseline was taken. Only a blacklisted
    tool, a program in an untrusted location, or one with no recoverable executable
    (in-memory only) can be quarantined. Anything else is reported for the operator
    to investigate by hand."""
    return kind == "Blacklisted" or exe == '' or _is_untrusted_location(exe)


def _process_identity(proc):
    """(name, exe) of a psutil.Process, with '' when the path is unreadable."""
    try:
        exe = proc.exe()
    except psutil.AccessDenied:
        exe = ''
    return proc.name(), exe or ''


def _verify_flagged_process(pid):
    """Returns the psutil.Process for pid, bound to the anomaly that flagged it.

    The process must be a current anomaly AND still have the name and executable
    that were flagged, so a PID that was recycled to another program is refused.
    The returned object keeps the process's start time: psutil refuses to signal
    it if the PID is reused afterwards."""
    anomalies = check_root_processes().get('anomalies', [])
    flagged = next((a for a in anomalies if a.get('pid') == pid), None)
    if flagged is None:
        raise IsolationRefused(f"PID {pid} is not a current anomaly; refusing to isolate.")
    if not flagged.get('quarantinable'):
        raise IsolationRefused(
            f"PID {pid} is flagged but not eligible for quarantine (it runs from a system "
            "location and is not blacklisted). Investigate it by hand.")
    try:
        proc = psutil.Process(pid)
        name, exe = _process_identity(proc)
    except psutil.Error as e:
        raise IsolationRefused(f"Could not verify PID {pid}: {str(e)}")
    if f"{name}::{exe}" != flagged.get('process_key'):
        raise IsolationRefused(f"PID {pid} no longer matches the flagged process; refusing to isolate.")
    if _is_protected_process(name, exe):
        raise IsolationRefused(f"Refusing to isolate critical system process {name} (PID {pid}).")
    return proc


def _sandbox_binary(pid):
    """Copies the frozen process's executable into the sandbox. Returns an evidence note."""
    exe_path = f'/proc/{pid}/exe'
    if not os.path.exists(exe_path):
        return "No executable file recoverable (in-memory only?)"
    os.makedirs(SANDBOX_DIR, mode=0o700, exist_ok=True)
    timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
    sandbox_file = os.path.join(SANDBOX_DIR, f'{timestamp}_PID_{pid}.bin')
    shutil.copy2(exe_path, sandbox_file)
    os.chmod(sandbox_file, 0o400)  # Read-only
    return f"Binary isolated to {sandbox_file}"


class ResumeFailed(Exception):
    """The process could not be un-frozen after a failed quarantine."""


def _resume_after_failure(proc, pid):
    """Un-freezes a process whose quarantine failed part-way.

    Raises ResumeFailed when it cannot, so the caller reports that the process is
    still frozen instead of only the error that started the abort."""
    try:
        proc.resume()
    except psutil.NoSuchProcess:
        return  # the process is gone, so nothing is left frozen
    except psutil.Error as e:
        raise ResumeFailed(f"PID {pid} is still FROZEN and could not be resumed ({e}); run 'kill -CONT {pid}'.")
    logging.warning(f"QUARANTINE ABORTED: PID {pid} resumed.")


def _freeze_and_collect(proc, pid):
    """Freezes proc and copies its executable. Any failure or interruption (including
    Ctrl-C) resumes it, so a process is never left frozen without the evidence that
    justified freezing it."""
    try:
        proc.suspend()
        return _sandbox_binary(pid)
    except BaseException as failure:
        try:
            _resume_after_failure(proc, pid)
        except ResumeFailed as stuck:
            raise ResumeFailed(f"{stuck} The original error was: {failure}") from failure
        raise


def _kill_frozen(proc, pid):
    """SIGKILLs a frozen process. Returns (killed, note); on failure the process stays frozen."""
    try:
        proc.kill()
    except psutil.NoSuchProcess:
        return True, " and the process had already exited."
    except psutil.Error as e:
        return False, f" but SIGKILL FAILED ({e}); the process is still frozen."
    return True, " and process SIGKILL terminated."


def isolate_rogue_process(pid, do_kill=False):
    try:
        pid = int(pid)

        # Never signal PID 0/1 (kernel / init).
        if pid <= 1:
            raise IsolationRefused(f"Refusing to isolate protected PID {pid}.")

        proc = _verify_flagged_process(pid)

        # Signals go through the verified process object, which refuses a recycled PID.
        evidence_msg = _freeze_and_collect(proc, pid)
        if do_kill:
            killed, note = _kill_frozen(proc, pid)
            evidence_msg += note
            if not killed:
                logging.error(f"QUARANTINE INCOMPLETE: PID {pid} frozen, {evidence_msg}")
                return {"status": "error", "message": f"PID {pid} frozen. {evidence_msg}"}

        logging.critical(f"QUARANTINE EXECUTED: PID {pid} frozen. {evidence_msg}")
        return {"status": "success", "message": f"PID {pid} frozen. {evidence_msg}"}
    except IsolationRefused as refusal:
        # A refusal is an expected, handled outcome, not a failure, so it is a
        # warning without a traceback.
        logging.warning(f"QUARANTINE REFUSED: {refusal}")
        return {"status": "error", "message": str(refusal)}
    except Exception as e:
        logging.exception(f"QUARANTINE FAILED on PID {pid}: {str(e)}")
        return {"status": "error", "message": f"Failed to isolate PID {pid}: {str(e)}"}

def _shared_dir_is_safe(info, user):
    """A directory shared with other programs (like ~/.config) is safe only when
    nobody but its owner can write to it. Group membership is never trusted: group
    lists do not show every account that holds a group (a primary group has no
    listed members), so a group-writable directory is refused."""
    return not info.st_mode & 0o022


def _open_private_subdir(name, parent_fd, user, owned_by_witness=False):
    """Opens (creating mode 0700 if needed) a real directory under parent_fd without
    following symlinks, and checks that the invoking user or root owns it.

    Witness's own directory (owned_by_witness) is tightened to 0700 when it is
    group-writable. A shared parent that another user could write to is refused,
    because that user could rename or swap the directory below it."""
    try:
        os.mkdir(name, 0o700, dir_fd=parent_fd)
        if _is_root():
            os.chown(name, user.pw_uid, user.pw_gid, dir_fd=parent_fd, follow_symlinks=False)
    except FileExistsError:
        pass
    fd = os.open(name, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=parent_fd)
    info = os.fstat(fd)
    if info.st_uid not in (0, user.pw_uid):
        os.close(fd)
        raise PermissionError(f"{name} is not owned by the invoking user")
    if owned_by_witness:
        if info.st_mode & 0o077:
            os.fchmod(fd, 0o700)
    elif not _shared_dir_is_safe(info, user):
        os.close(fd)
        raise PermissionError(f"{name} is writable by other users")
    return fd


def save_snapshot(data):
    """Writes the audit snapshot into the invoking user's ~/.config/witness_snapshots.

    Every step uses directory file descriptors and O_NOFOLLOW, so a symlink planted
    at any point cannot redirect this (root) write. The file is created new (O_EXCL)
    with mode 0600 and handed to the invoking user. Returns the file path."""
    user = get_real_user()
    home_fd = os.open(user.pw_dir, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    opened = [home_fd]
    try:
        home_info = os.fstat(home_fd)
        if home_info.st_uid not in (0, user.pw_uid) or not _shared_dir_is_safe(home_info, user):
            raise PermissionError("the home directory is owned by someone else or writable by other users")
        config_fd = _open_private_subdir('.config', home_fd, user)
        opened.append(config_fd)
        snap_fd = _open_private_subdir('witness_snapshots', config_fd, user, owned_by_witness=True)
        opened.append(snap_fd)
        timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
        name = f'snapshot_{timestamp}.json'
        fd = os.open(name, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600, dir_fd=snap_fd)
        if _is_root():
            os.fchown(fd, user.pw_uid, user.pw_gid)
        with os.fdopen(fd, 'w') as handle:
            json.dump(data, handle, indent=4)
        return os.path.join(user.pw_dir, '.config', 'witness_snapshots', name)
    finally:
        for descriptor in opened:
            os.close(descriptor)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--allow', type=str, help='Add a process key to the root-owned allowlist (needs root)')
    parser.add_argument('--snapshot', action='store_true', help='Take a permanent snapshot of the audit results')
    parser.add_argument('--isolate', type=int, help='PID of rogue process to freeze and extract')
    parser.add_argument('--kill', action='store_true', help='Issue SIGKILL to the rogue process after isolating')
    args = parser.parse_args()

    if args.isolate is not None:
        result = isolate_rogue_process(args.isolate, args.kill)
        print(json.dumps(result))
        return

    if args.allow is not None:
        print(json.dumps(allow_process_key(args.allow)))
        return

    try:
        payload = {
            "status": "success",
            "data": {
                "boot_time": get_boot_time(),
                "root_processes": check_root_processes(),
                "auth_log": scan_auth_log(),
                "accounts": get_users_and_groups()
            }
        }
    except Exception as e:
        payload = {
            "status": "error",
            "message": str(e)
        }
        
    if args.snapshot and payload.get('status') == 'success':
        try:
            payload['data']['snapshot_saved'] = save_snapshot(payload['data'])
        except Exception as e:
            payload['data']['snapshot_error'] = str(e)

    print(json.dumps(payload, indent=2))

if __name__ == "__main__":
    main()
