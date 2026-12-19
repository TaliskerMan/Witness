#!/usr/bin/env python3
import psutil
import time
import os
import re
import sys
import json
import pwd
import argparse
from datetime import datetime, timedelta

# Witness: Part of the Witness smart workstation checkup suite.
# Purpose: Perform a robust security health check on a Linux workstation with anomaly detection.

BASELINE_FILE = '/etc/witness_baseline.json'
BLACKLIST = {'nc', 'nmap', 'john', 'hydra', 'sqlmap', 'wireshark', 'tcpdump'}
CRITICAL_PROCESS_NAMES = {'systemd', 'init', 'sshd', 'dbus-daemon', 'login',
                          'systemd-logind', 'polkitd', 'getty', 'agetty'}

try:
    import spwd
except ImportError:
    spwd = None
    
import signal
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

def get_real_user_home():
    """Finds the actual user's home directory even when run via pkexec or sudo."""
    pkexec_uid = os.environ.get('PKEXEC_UID')
    if pkexec_uid:
        try:
            return pwd.getpwuid(int(pkexec_uid)).pw_dir
        except (ValueError, KeyError, OverflowError):
            pass  # not a number, or no such user: fall through to the next source
        
    sudo_user = os.environ.get('SUDO_USER')
    if sudo_user:
        try:
            return pwd.getpwnam(sudo_user).pw_dir
        except KeyError:
            pass  # no such user: fall through to the default
        
    return os.path.expanduser('~')

USER_ALLOWLIST_FILE = os.path.join(get_real_user_home(), '.config', 'witness_allowlist.json')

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
        "cmdline": proc_info['cmdline']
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


def _read_json_list(path):
    """Reads a JSON list from path. A file that is unreadable or not a list gives []."""
    try:
        with open(path, 'r') as f:
            return list(json.load(f))
    except Exception:
        return []


def _load_baseline(current_processes, anomalies):
    """Returns (baseline_set, is_new_baseline): the root baseline plus the user allowlist.
    On the first run the current root processes are saved as the baseline."""
    baseline = []
    is_new_baseline = False

    # Root level baseline
    if os.path.exists(BASELINE_FILE):
        baseline.extend(_read_json_list(BASELINE_FILE))
    else:
        # Create it securely on first run
        is_new_baseline = True
        try:
            with open(BASELINE_FILE, 'w') as f:
                json.dump(list(current_processes.keys()), f)
        except Exception as e:
            anomalies.append({
                "type": "System Error",
                "process": "Baseline Capture",
                "process_key": "error",
                "details": f"Could not save root baseline: {e}",
                "cmdline": ""
            })

    # User level manual allowlist (From Flutter Dashboard)
    if os.path.exists(USER_ALLOWLIST_FILE):
        baseline.extend(_read_json_list(USER_ALLOWLIST_FILE))

    # Convert to set for O(1) lookups
    return set(baseline), is_new_baseline


def _flag_late_starters(current_processes, baseline_set, system_boot_time, anomalies):
    """Adds an anomaly for every process that is not in the baseline and started well after boot."""
    for proc_key, proc_info in current_processes.items():
        started_late = proc_info['create_time'] > (system_boot_time + 300)
        if proc_key in baseline_set or not started_late:
            continue

        display_cmd = proc_info['cmdline'] if len(proc_info['cmdline']) > 0 else proc_info['exe']
        msg = f"New root process not in baseline: {display_cmd}"
        anomalies.append(_process_anomaly(proc_info, proc_key, "Anomalous Root Process", msg))
        logging.warning(msg)


def check_root_processes():
    system_boot_time = psutil.boot_time()

    # 1. Gather all current root processes
    current_processes, anomalies = _gather_root_processes()

    # 2. Load Root Baseline and User Whitelist Combined
    baseline_set, is_new_baseline = _load_baseline(current_processes, anomalies)

    # 3. Compare with Final Baseline
    if not is_new_baseline and baseline_set:
        _flag_late_starters(current_processes, baseline_set, system_boot_time, anomalies)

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

def get_users_and_groups():
    users = []
    anomalies = []
    
    for p in pwd.getpwall():
        user_info = {
            "name": p.pw_name,
            "uid": p.pw_uid,
            "gid": p.pw_gid,
            "shell": p.pw_shell
        }
        users.append(user_info)
        
        # Check for rogue UID 0
        if p.pw_uid == 0 and p.pw_name != 'root':
            anomalies.append({
                "type": "Critical Security Anomaly",
                "process": f"User: {p.pw_name}",
                "process_key": f"user::{p.pw_name}",
                "details": f"User {p.pw_name} has UID 0 (Root Equivalency)!",
                "cmdline": "UID 0"
            })
            
        # Check for empty passwords if running as root
        if spwd:
            try:
                shadow = spwd.getspnam(p.pw_name)
                if shadow.sp_pwdp == '':
                    anomalies.append({
                        "type": "Critical Security Anomaly",
                        "process": f"User: {p.pw_name}",
                        "process_key": f"user::{p.pw_name}",
                        "details": f"User {p.pw_name} has NO PASSWORD set!",
                        "cmdline": "Empty Password"
                    })
            except KeyError:
                pass
                
        # Interactive shells for system users (often risky)
        if p.pw_uid < 1000 and p.pw_name != 'root' and 'nologin' not in p.pw_shell and 'false' not in p.pw_shell and 'sync' not in p.pw_shell:
             anomalies.append({
                "type": "System Account Anomaly",
                "process": f"User: {p.pw_name}",
                "process_key": f"user::{p.pw_name}",
                "details": f"System account {p.pw_name} has an active login shell: {p.pw_shell}",
                "cmdline": "Interactive Shell"
            })

    return {
        "count": len(users),
        "anomalies": anomalies,
        "warning": len(anomalies) > 0
    }

def isolate_rogue_process(pid, do_kill=False):
    import shutil
    try:
        pid = int(pid)

        # Never signal PID 0/1 (kernel / init).
        if pid <= 1:
            return {"status": "error", "message": f"Refusing to isolate protected PID {pid}."}

        # Only isolate a PID that is currently flagged as an anomaly.
        scan = check_root_processes()
        if not any(a.get('pid') == pid for a in scan.get('anomalies', [])):
            logging.error(f"QUARANTINE REFUSED: PID {pid} is not a current anomaly.")
            return {"status": "error", "message": f"PID {pid} is not a current anomaly; refusing to isolate."}

        # Refuse to signal critical system processes.
        try:
            proc_name = psutil.Process(pid).name()
        except Exception as e:
            return {"status": "error", "message": f"Could not verify PID {pid}: {str(e)}"}
        if proc_name in CRITICAL_PROCESS_NAMES:
            logging.error(f"QUARANTINE REFUSED: PID {pid} ({proc_name}) is a critical system process.")
            return {"status": "error", "message": f"Refusing to isolate critical system process {proc_name} (PID {pid})."}

        # Pause process instantly
        os.kill(pid, signal.SIGSTOP)
        
        # Sandbox the executable
        sandbox_dir = '/opt/witness_sandbox'
        os.makedirs(sandbox_dir, exist_ok=True)
        
        timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
        exe_path = f'/proc/{pid}/exe'
        sandbox_file = os.path.join(sandbox_dir, f'{timestamp}_PID_{pid}.bin')
        
        if os.path.exists(exe_path):
            shutil.copy2(exe_path, sandbox_file)
            os.chmod(sandbox_file, 0o400) # Read-only
            evidence_msg = f"Binary isolated to {sandbox_file}"
        else:
            evidence_msg = "No executable file recoverable (in-memory only?)"
            
        # Destroy if requested
        if do_kill:
            os.kill(pid, signal.SIGKILL)
            evidence_msg += " and process SIGKILL terminated."
            
        logging.critical(f"QUARANTINE EXECUTED: PID {pid} frozen. {evidence_msg}")    
        return {"status": "success", "message": f"PID {pid} frozen. {evidence_msg}"}
    except Exception as e:
        logging.exception(f"QUARANTINE FAILED on PID {pid}: {str(e)}")
        return {"status": "error", "message": f"Failed to isolate PID {pid}: {str(e)}"}

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--whitelist', type=str, help='Add a process key to the baseline')
    parser.add_argument('--snapshot', action='store_true', help='Take a permanent snapshot of the audit results')
    parser.add_argument('--isolate', type=int, help='PID of rogue process to freeze and extract')
    parser.add_argument('--kill', action='store_true', help='Issue SIGKILL to the rogue process after isolating')
    args = parser.parse_args()

    if args.isolate:
        result = isolate_rogue_process(args.isolate, args.kill)
        print(json.dumps(result))
        return

    # (Add to baseline code omitted since it was removed earlier or handled locally)
    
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
            snapshot_dir = os.path.join(get_real_user_home(), '.config', 'witness_snapshots')
            os.makedirs(snapshot_dir, exist_ok=True)
            timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
            snap_file = os.path.join(snapshot_dir, f'snapshot_{timestamp}.json')
            with open(snap_file, 'w') as f:
                json.dump(payload['data'], f, indent=4)
            payload['data']['snapshot_saved'] = snap_file
        except Exception as e:
            payload['data']['snapshot_error'] = str(e)

    print(json.dumps(payload, indent=2))

if __name__ == "__main__":
    main()
