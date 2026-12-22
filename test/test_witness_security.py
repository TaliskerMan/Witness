"""Tests for the root-trust hardening in Witness.py (Hunter findings).

Run from the repository root:  python3 -m unittest test.test_witness_security
"""
import importlib.util
import json
import os
import stat
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("witness_py", ROOT / "Witness.py")
W = importlib.util.module_from_spec(spec)
sys.modules["witness_py"] = W
spec.loader.exec_module(W)


def fake_user(home):
    return SimpleNamespace(pw_dir=str(home), pw_uid=os.getuid(), pw_gid=os.getgid(), pw_name="tester")


class TrustedListTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, name, content, mode=0o600):
        path = self.dir / name
        path.write_text(content)
        path.chmod(mode)
        return str(path)

    def test_reads_a_private_list_of_strings(self):
        path = self.write("ok.json", json.dumps(["a::/bin/a", "b::/bin/b"]))
        self.assertEqual(W._read_trusted_list(path), ["a::/bin/a", "b::/bin/b"])

    def test_drops_non_string_and_oversized_items(self):
        path = self.write("mixed.json", json.dumps(["ok", 5, None, "x" * 5000, ""]))
        self.assertEqual(W._read_trusted_list(path), ["ok"])

    def test_world_or_group_writable_file_is_ignored(self):
        for mode in (0o666, 0o662, 0o620):
            path = self.write(f"w{mode:o}.json", json.dumps(["a"]), mode)
            self.assertEqual(W._read_trusted_list(path), [], oct(mode))

    def test_symlink_is_ignored(self):
        real = self.write("real.json", json.dumps(["a"]))
        link = self.dir / "link.json"
        link.symlink_to(real)
        self.assertEqual(W._read_trusted_list(str(link)), [])

    def test_file_owned_by_someone_else_is_ignored(self):
        path = self.write("owned.json", json.dumps(["a"]))
        with mock.patch.object(W.os, "geteuid", return_value=os.getuid() + 12345):
            self.assertEqual(W._read_trusted_list(path), [])

    def test_malformed_missing_or_wrong_type_gives_empty(self):
        self.assertEqual(W._read_trusted_list(self.write("bad.json", "{not json")), [])
        self.assertEqual(W._read_trusted_list(self.write("obj.json", "{}")), [])
        self.assertEqual(W._read_trusted_list(str(self.dir / "missing.json")), [])

    def test_directory_is_not_a_trusted_list(self):
        self.assertEqual(W._read_trusted_list(str(self.dir)), [])


class PrivateFileTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_new_file_is_mode_0600_whatever_the_umask(self):
        old = os.umask(0)
        try:
            path = self.dir / "b.json"
            W._write_private_file(str(path), "[]")
        finally:
            os.umask(old)
        self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)

    def test_refuses_existing_file_and_symlink(self):
        path = self.dir / "b.json"
        path.write_text("x")
        with self.assertRaises(FileExistsError):
            W._write_private_file(str(path), "[]")
        target = self.dir / "target"
        link = self.dir / "link"
        link.symlink_to(target)
        with self.assertRaises(OSError):
            W._write_private_file(str(link), "[]")
        self.assertFalse(target.exists())


class RealUserTests(unittest.TestCase):
    def test_home_comes_from_the_account_database_not_the_environment(self):
        with mock.patch.dict(os.environ, {"HOME": "/tmp/attacker", "SUDO_USER": "root"}):
            self.assertNotEqual(W.get_real_user_home(), "/tmp/attacker")

    def test_a_non_root_run_uses_its_own_account_whatever_the_login_uid(self):
        with mock.patch.object(W, "_is_root", return_value=False), \
                mock.patch.object(W, "_login_uid", return_value=1):
            self.assertEqual(W.get_real_user().pw_uid, os.geteuid())

    @unittest.skipIf(os.getuid() == 0, "needs a non-root uid to be the login uid")
    def test_a_root_run_uses_the_kernel_login_uid(self):
        with mock.patch.object(W, "_is_root", return_value=True), \
                mock.patch.object(W, "_login_uid", return_value=os.getuid()):
            self.assertEqual(W.get_real_user().pw_uid, os.getuid())

    def test_environment_ids_are_never_used(self):
        """A forged PKEXEC_UID or SUDO_UID must not choose the account root writes to."""
        own = os.getuid()
        forged = {"PKEXEC_UID": str(own), "SUDO_UID": str(own), "SUDO_USER": pwd_name(own)}
        with mock.patch.object(W, "_is_root", return_value=True), \
                mock.patch.object(W, "_login_uid", return_value=None), \
                mock.patch.object(W.os, "geteuid", return_value=os.getuid() + 0), \
                mock.patch.dict(os.environ, forged):
            # No login uid: the run uses the account it runs as, ignoring the variables.
            self.assertEqual(W.get_real_user().pw_uid, os.geteuid())

    def test_root_login_uid_unset_uid_and_unknown_uid_fall_back(self):
        for value in (0, W.UNSET_LOGINUID, None, unused_uid()):
            with mock.patch.object(W, "_is_root", return_value=True), \
                    mock.patch.object(W, "_login_uid", return_value=value):
                self.assertEqual(W.get_real_user().pw_uid, os.geteuid(), value)

    def test_login_uid_reads_the_proc_file(self):
        with mock.patch("builtins.open", mock.mock_open(read_data="1000\n")):
            self.assertEqual(W._login_uid(), 1000)
        with mock.patch("builtins.open", mock.mock_open(read_data="junk")):
            self.assertIsNone(W._login_uid())
        with mock.patch("builtins.open", side_effect=FileNotFoundError):
            self.assertIsNone(W._login_uid())


def pwd_name(uid):
    import pwd
    return pwd.getpwuid(uid).pw_name


def unused_uid():
    """A user id that no account on this machine has (macOS even has one at 4294967294)."""
    import pwd
    used = {entry.pw_uid for entry in pwd.getpwall()}
    candidate = 900000
    while candidate in used:
        candidate += 1
    return candidate


class AllowlistTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.allow = str(Path(self.tmp.name) / "witness_allowlist.json")
        self.base = str(Path(self.tmp.name) / "witness_baseline.json")
        patches = [mock.patch.object(W, "ALLOWLIST_FILE", self.allow),
                   mock.patch.object(W, "BASELINE_FILE", self.base)]
        for p in patches:
            p.start()
            self.addCleanup(p.stop)

    def tearDown(self):
        self.tmp.cleanup()

    def test_allow_needs_root(self):
        with mock.patch.object(W, "_is_root", return_value=False):
            self.assertEqual(W.allow_process_key("a::/bin/a")["status"], "error")
        self.assertFalse(os.path.exists(self.allow))

    def test_allow_writes_a_private_deduplicated_file(self):
        with mock.patch.object(W, "_is_root", return_value=True):
            self.assertEqual(W.allow_process_key("a::/bin/a")["status"], "success")
            self.assertEqual(W.allow_process_key("a::/bin/a")["status"], "success")
            self.assertEqual(W.allow_process_key("user::bob")["status"], "success")
        self.assertEqual(json.loads(Path(self.allow).read_text()), ["a::/bin/a", "user::bob"])
        self.assertEqual(stat.S_IMODE(os.stat(self.allow).st_mode), 0o600)

    def test_allow_rejects_control_characters_and_overlong_keys(self):
        with mock.patch.object(W, "_is_root", return_value=True):
            for bad in ("a\nb", "a\x00b", "x" * 5000, ""):
                self.assertEqual(W.allow_process_key(bad)["status"], "error", repr(bad)[:20])
        self.assertFalse(os.path.exists(self.allow))

    def test_allowlist_is_used_by_the_baseline(self):
        Path(self.base).write_text(json.dumps(["base::/bin/base"]))
        os.chmod(self.base, 0o600)
        with mock.patch.object(W, "_is_root", return_value=True):
            W.allow_process_key("extra::/bin/extra")
        anomalies = []
        keys, is_new = W._load_baseline({}, anomalies)
        self.assertFalse(is_new)
        self.assertEqual(keys, {"base::/bin/base", "extra::/bin/extra"})

    def test_first_run_creates_the_baseline_private(self):
        anomalies = []
        _, is_new = W._load_baseline({"p::/bin/p": {}}, anomalies)
        self.assertTrue(is_new)
        self.assertEqual(stat.S_IMODE(os.stat(self.base).st_mode), 0o600)

    def test_planted_symlink_baseline_is_not_followed_or_overwritten(self):
        target = Path(self.tmp.name) / "victim"
        target.write_text("keep")
        os.symlink(target, self.base)
        anomalies = []
        W._load_baseline({"p::/bin/p": {}}, anomalies)
        self.assertEqual(target.read_text(), "keep")

    def test_accepted_account_anomaly_stays_suppressed(self):
        fake = [SimpleNamespace(pw_name="mallory", pw_uid=0, pw_gid=0, pw_shell="/bin/sh")]
        with mock.patch.object(W.pwd, "getpwall", return_value=fake), \
                mock.patch.object(W, "spwd", None):
            before = W.get_users_and_groups()
            self.assertIn("user::mallory", [a["process_key"] for a in before["anomalies"]])
            with mock.patch.object(W, "_is_root", return_value=True):
                W.allow_process_key("user::mallory")
            after = W.get_users_and_groups()
        self.assertEqual(after["anomalies"], [])
        self.assertFalse(after["warning"])


class SnapshotTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name) / "home"
        self.home.mkdir()
        self.home.chmod(0o755)
        self.user = fake_user(self.home)
        patch = mock.patch.object(W, "get_real_user", return_value=self.user)
        patch.start()
        self.addCleanup(patch.stop)

    def tearDown(self):
        self.tmp.cleanup()

    def test_snapshot_is_private_and_lands_in_the_users_home(self):
        old = os.umask(0)
        try:
            path = W.save_snapshot({"k": "v"})
        finally:
            os.umask(old)
        self.assertTrue(path.startswith(str(self.home)))
        self.assertEqual(json.loads(Path(path).read_text()), {"k": "v"})
        self.assertEqual(stat.S_IMODE(os.stat(path).st_mode), 0o600)
        snap_dir = self.home / ".config" / "witness_snapshots"
        self.assertEqual(stat.S_IMODE(snap_dir.stat().st_mode), 0o700)

    def test_symlinked_config_dir_is_refused(self):
        elsewhere = Path(self.tmp.name) / "elsewhere"
        elsewhere.mkdir()
        (self.home / ".config").symlink_to(elsewhere)
        with self.assertRaises(OSError):
            W.save_snapshot({"k": "v"})
        self.assertEqual(list(elsewhere.iterdir()), [])

    def test_symlinked_snapshot_dir_is_refused(self):
        (self.home / ".config").mkdir()
        elsewhere = Path(self.tmp.name) / "elsewhere"
        elsewhere.mkdir()
        (self.home / ".config" / "witness_snapshots").symlink_to(elsewhere)
        with self.assertRaises(OSError):
            W.save_snapshot({"k": "v"})
        self.assertEqual(list(elsewhere.iterdir()), [])

    def test_symlinked_home_is_refused(self):
        real = Path(self.tmp.name) / "real_home"
        real.mkdir()
        link = Path(self.tmp.name) / "link_home"
        link.symlink_to(real)
        with mock.patch.object(W, "get_real_user", return_value=fake_user(link)):
            with self.assertRaises(OSError):
                W.save_snapshot({"k": "v"})
        self.assertEqual(list(real.iterdir()), [])

    def test_group_writable_snapshot_dir_is_tightened_to_0700(self):
        leaf = self.home / ".config" / "witness_snapshots"
        leaf.mkdir(parents=True)
        leaf.chmod(0o775)
        path = W.save_snapshot({"k": "v"})
        self.assertEqual(stat.S_IMODE(leaf.stat().st_mode), 0o700)
        self.assertTrue(os.path.exists(path))

    def test_world_writable_config_dir_is_refused(self):
        config = self.home / ".config"
        config.mkdir()
        config.chmod(0o777)
        with self.assertRaises(PermissionError):
            W.save_snapshot({"k": "v"})
        self.assertEqual(list((config).iterdir()), [])

    def test_a_snapshot_dir_owned_by_someone_else_is_refused(self):
        leaf = self.home / ".config" / "witness_snapshots"
        leaf.mkdir(parents=True)
        other = SimpleNamespace(pw_dir=str(self.home), pw_uid=os.getuid() + 4242,
                                pw_gid=os.getgid(), pw_name="other")
        with mock.patch.object(W, "get_real_user", return_value=other):
            with self.assertRaises(PermissionError):
                W.save_snapshot({"k": "v"})

    def test_existing_file_with_the_same_name_is_never_overwritten(self):
        first = W.save_snapshot({"n": 1})
        with mock.patch.object(W, "datetime") as fake_datetime:
            fake_datetime.now.return_value.strftime.return_value = Path(first).stem.split("_", 1)[1]
            with self.assertRaises(FileExistsError):
                W.save_snapshot({"n": 2})
        self.assertEqual(json.loads(Path(first).read_text()), {"n": 1})


class AccountAnomalyTests(unittest.TestCase):
    @staticmethod
    def entry(name, uid=1000, shell="/bin/bash"):
        return SimpleNamespace(pw_name=name, pw_uid=uid, pw_gid=uid, pw_shell=shell)

    def kinds(self, p, shadow_password="x"):
        fake_spwd = SimpleNamespace(getspnam=lambda name: SimpleNamespace(sp_pwdp=shadow_password))
        with mock.patch.object(W, "spwd", fake_spwd):
            return [a["cmdline"] for a in W._anomalies_for_account(p)]

    def test_root_itself_is_not_flagged(self):
        self.assertEqual(self.kinds(self.entry("root", 0, "/bin/bash")), [])

    def test_second_uid_zero_account_is_flagged(self):
        # UID 0 is below 1000, so a login shell is flagged as well (same as before the refactor)
        self.assertEqual(self.kinds(self.entry("toor", 0)), ["UID 0", "Interactive Shell"])
        self.assertEqual(self.kinds(self.entry("toor", 0, "/usr/sbin/nologin")), ["UID 0"])

    def test_empty_password_is_flagged(self):
        self.assertEqual(self.kinds(self.entry("alice"), shadow_password=""), ["Empty Password"])

    def test_missing_shadow_entry_is_not_flagged(self):
        def raise_key_error(name):
            raise KeyError(name)
        with mock.patch.object(W, "spwd", SimpleNamespace(getspnam=raise_key_error)):
            self.assertEqual(W._anomalies_for_account(self.entry("alice")), [])

    def test_no_shadow_module_means_no_password_check(self):
        with mock.patch.object(W, "spwd", None):
            self.assertEqual(W._anomalies_for_account(self.entry("alice")), [])

    def test_system_account_with_login_shell_is_flagged(self):
        self.assertEqual(self.kinds(self.entry("daemon2", 5, "/bin/bash")), ["Interactive Shell"])

    def test_system_accounts_with_safe_shells_are_not_flagged(self):
        for shell in ("/usr/sbin/nologin", "/bin/false", "/bin/sync"):
            self.assertEqual(self.kinds(self.entry("svc", 5, shell)), [], shell)

    def test_normal_user_with_login_shell_is_not_flagged(self):
        self.assertEqual(self.kinds(self.entry("alice", 1000, "/bin/bash")), [])


class BaselineWithoutGraceTests(unittest.TestCase):
    def proc(self, name, create_time):
        return {"pid": 10, "name": name, "exe": f"/x/{name}", "cmdline": name, "create_time": create_time}

    def test_a_process_started_right_after_boot_is_flagged_when_not_in_the_baseline(self):
        anomalies = []
        current = {"evil::/x/evil": self.proc("evil", create_time=1_000_000_001)}
        W._flag_unbaselined(current, {"known::/x/known"}, anomalies)
        self.assertEqual([a["process_key"] for a in anomalies], ["evil::/x/evil"])

    def test_baselined_processes_are_not_flagged(self):
        anomalies = []
        current = {"known::/x/known": self.proc("known", 5)}
        W._flag_unbaselined(current, {"known::/x/known"}, anomalies)
        self.assertEqual(anomalies, [])

    def test_check_root_processes_flags_an_unbaselined_process_regardless_of_start_time(self):
        current = {"evil::/x/evil": self.proc("evil", create_time=0)}
        with mock.patch.object(W, "_gather_root_processes", return_value=(current, [])), \
                mock.patch.object(W, "_load_baseline", return_value=({"known::/x/known"}, False)):
            result = W.check_root_processes()
        self.assertTrue(result["warning"])
        self.assertEqual(result["anomalies"][0]["process_key"], "evil::/x/evil")


def fake_untrusted(exe):
    """Stands in for _is_untrusted_location, so these tests do not depend on the real filesystem."""
    return exe.startswith(("/tmp/", "/var/tmp/", "/dev/shm/", "/home/"))


class IsolationTests(unittest.TestCase):
    def setUp(self):
        patch = mock.patch.object(W, "_is_untrusted_location", side_effect=fake_untrusted)
        patch.start()
        self.addCleanup(patch.stop)

    def fake_proc(self, name="rogue", exe="/tmp/rogue", suspend_error=None):
        proc = mock.Mock()
        proc.name.return_value = name
        proc.exe.return_value = exe
        if suspend_error:
            proc.suspend.side_effect = suspend_error
        return proc

    def run_isolate(self, pid, proc, flagged_key="rogue::/tmp/rogue", flagged_pid=4242, do_kill=True,
                    quarantinable=True):
        scan = {"anomalies": [{"pid": flagged_pid, "process_key": flagged_key,
                               "quarantinable": quarantinable}]}
        with mock.patch.object(W, "check_root_processes", return_value=scan), \
                mock.patch.object(W.psutil, "Process", return_value=proc), \
                mock.patch.object(W, "_sandbox_binary", return_value="Binary isolated"):
            return W.isolate_rogue_process(pid, do_kill)

    def test_a_flagged_process_is_frozen_then_killed_through_the_process_object(self):
        proc = self.fake_proc()
        result = self.run_isolate(4242, proc)
        self.assertEqual(result["status"], "success")
        proc.suspend.assert_called_once()
        proc.kill.assert_called_once()

    def test_without_kill_the_process_is_only_frozen(self):
        proc = self.fake_proc()
        self.assertEqual(self.run_isolate(4242, proc, do_kill=False)["status"], "success")
        proc.suspend.assert_called_once()
        proc.kill.assert_not_called()

    def test_pid_0_and_1_are_refused(self):
        for pid in (0, 1, -5):
            proc = self.fake_proc()
            self.assertEqual(self.run_isolate(pid, proc)["status"], "error")
            proc.suspend.assert_not_called()

    def test_a_pid_that_is_not_flagged_is_refused(self):
        proc = self.fake_proc()
        result = self.run_isolate(999, proc)
        self.assertEqual(result["status"], "error")
        self.assertIn("not a current anomaly", result["message"])
        proc.suspend.assert_not_called()

    def test_a_recycled_pid_is_refused_when_the_program_changed(self):
        """The PID is flagged, but now belongs to a different program."""
        proc = self.fake_proc(name="firefox", exe="/usr/lib/firefox/firefox")
        result = self.run_isolate(4242, proc)
        self.assertEqual(result["status"], "error")
        self.assertIn("no longer matches", result["message"])
        proc.suspend.assert_not_called()
        proc.kill.assert_not_called()

    def test_a_pid_reused_after_verification_is_not_signalled(self):
        """psutil raises NoSuchProcess when the PID now belongs to another process."""
        proc = self.fake_proc(suspend_error=W.psutil.NoSuchProcess(4242))
        result = self.run_isolate(4242, proc)
        self.assertEqual(result["status"], "error")
        proc.kill.assert_not_called()

    def test_a_process_that_vanished_cannot_be_verified(self):
        scan = {"anomalies": [{"pid": 4242, "process_key": "rogue::/tmp/rogue", "quarantinable": True}]}
        with mock.patch.object(W, "check_root_processes", return_value=scan), \
                mock.patch.object(W.psutil, "Process", side_effect=W.psutil.NoSuchProcess(4242)):
            result = W.isolate_rogue_process(4242, True)
        self.assertEqual(result["status"], "error")
        self.assertIn("Could not verify", result["message"])

    def test_a_real_system_process_is_protected(self):
        proc = self.fake_proc(name="sshd", exe="/usr/sbin/sshd")
        result = self.run_isolate(4242, proc, flagged_key="sshd::/usr/sbin/sshd")
        self.assertEqual(result["status"], "error")
        self.assertIn("critical system process", result["message"])
        proc.suspend.assert_not_called()

    def test_a_rogue_program_named_like_a_system_process_is_not_protected(self):
        for exe in ("/tmp/sshd", "/home/mallory/sshd", "/dev/shm/x/sshd", "/var/tmp/sshd"):
            proc = self.fake_proc(name="sshd", exe=exe)
            result = self.run_isolate(4242, proc, flagged_key=f"sshd::{exe}")
            self.assertEqual(result["status"], "success", exe)
            proc.suspend.assert_called_once()

    def test_a_genuine_service_at_a_non_standard_path_stays_protected(self):
        """The guard fails closed: only a user-writable location proves a name is spoofed."""
        for exe in ("/opt/openssh/sbin/sshd", "/nix/store/abc-openssh/bin/sshd",
                    "/snap/core/current/usr/sbin/sshd", "/usr/lib/openssh/sshd-session"):
            proc = self.fake_proc(name="sshd", exe=exe)
            result = self.run_isolate(4242, proc, flagged_key=f"sshd::{exe}")
            self.assertEqual(result["status"], "error", exe)
            proc.suspend.assert_not_called()

    def test_a_critical_name_with_an_unreadable_path_stays_protected(self):
        proc = self.fake_proc(name="sshd", exe="")
        result = self.run_isolate(4242, proc, flagged_key="sshd::")
        self.assertEqual(result["status"], "error")
        proc.suspend.assert_not_called()

    def test_protected_check_rules(self):
        self.assertTrue(W._is_protected_process("systemd", "/usr/lib/systemd/systemd"))
        self.assertTrue(W._is_protected_process("systemd", "/opt/x/systemd"))
        self.assertTrue(W._is_protected_process("sshd", ""))
        self.assertFalse(W._is_protected_process("systemd", "/tmp/systemd"))
        self.assertFalse(W._is_protected_process("nc", "/usr/bin/nc"))
        self.assertFalse(W._is_protected_process("nc", ""))

    def test_an_unreadable_exe_path_is_reported_as_empty(self):
        proc = mock.Mock()
        proc.name.return_value = "sshd"
        proc.exe.side_effect = W.psutil.AccessDenied(1)
        self.assertEqual(W._process_identity(proc), ("sshd", ""))

    def test_a_flagged_legitimate_daemon_is_not_quarantinable(self):
        """Removing the boot grace flags every unbaselined daemon, but a daemon that runs
        from a system location must not be freezable by one click."""
        proc = self.fake_proc(name="mydaemon", exe="/usr/sbin/mydaemon")
        result = self.run_isolate(4242, proc, flagged_key="mydaemon::/usr/sbin/mydaemon",
                                  quarantinable=False)
        self.assertEqual(result["status"], "error")
        self.assertIn("not eligible for quarantine", result["message"])
        proc.suspend.assert_not_called()
        proc.kill.assert_not_called()

    def test_quarantine_candidates(self):
        self.assertTrue(W._is_quarantine_candidate("Blacklisted", "/usr/bin/nc"))
        self.assertTrue(W._is_quarantine_candidate("Anomalous Root Process", "/tmp/x"))
        self.assertTrue(W._is_quarantine_candidate("Anomalous Root Process", "/home/u/.cache/x"))
        self.assertTrue(W._is_quarantine_candidate("Anomalous Root Process", ""))
        self.assertFalse(W._is_quarantine_candidate("Anomalous Root Process", "/usr/sbin/cron"))
        self.assertFalse(W._is_quarantine_candidate("Anomalous Root Process", "/opt/app/bin/app"))

    def test_the_anomaly_record_carries_the_flag(self):
        info = {"pid": 7, "name": "x", "exe": "/tmp/x", "cmdline": "x"}
        self.assertTrue(W._process_anomaly(info, "x::/tmp/x", "Anomalous Root Process", "m")["quarantinable"])
        info["exe"] = "/usr/sbin/x"
        self.assertFalse(W._process_anomaly(info, "x::/usr/sbin/x", "Anomalous Root Process", "m")["quarantinable"])

    def test_a_failed_evidence_copy_resumes_the_frozen_process(self):
        proc = self.fake_proc()
        scan = {"anomalies": [{"pid": 4242, "process_key": "rogue::/tmp/rogue", "quarantinable": True}]}
        with mock.patch.object(W, "check_root_processes", return_value=scan), \
                mock.patch.object(W.psutil, "Process", return_value=proc), \
                mock.patch.object(W, "_sandbox_binary", side_effect=OSError("disk full")):
            result = W.isolate_rogue_process(4242, True)
        self.assertEqual(result["status"], "error")
        proc.suspend.assert_called_once()
        proc.resume.assert_called_once()
        proc.kill.assert_not_called()

    def isolate_with_copy_error(self, proc, error, do_kill=False):
        scan = {"anomalies": [{"pid": 4242, "process_key": "rogue::/tmp/rogue", "quarantinable": True}]}
        with mock.patch.object(W, "check_root_processes", return_value=scan), \
                mock.patch.object(W.psutil, "Process", return_value=proc), \
                mock.patch.object(W, "_sandbox_binary", side_effect=error):
            return W.isolate_rogue_process(4242, do_kill)

    def test_if_resuming_also_fails_the_report_says_the_process_is_still_frozen(self):
        proc = self.fake_proc()
        proc.resume.side_effect = W.psutil.AccessDenied(4242)
        result = self.isolate_with_copy_error(proc, OSError("disk full"))
        self.assertEqual(result["status"], "error")
        self.assertIn("still FROZEN", result["message"])
        self.assertIn("kill -CONT 4242", result["message"])
        self.assertIn("disk full", result["message"])

    def test_if_the_process_vanished_nothing_is_left_frozen(self):
        proc = self.fake_proc()
        proc.resume.side_effect = W.psutil.NoSuchProcess(4242)
        result = self.isolate_with_copy_error(proc, OSError("disk full"))
        self.assertEqual(result["status"], "error")
        self.assertNotIn("FROZEN", result["message"])

    def test_an_interrupt_during_the_freeze_resumes_the_process_and_propagates(self):
        proc = self.fake_proc()
        scan = {"anomalies": [{"pid": 4242, "process_key": "rogue::/tmp/rogue", "quarantinable": True}]}
        with mock.patch.object(W, "check_root_processes", return_value=scan), \
                mock.patch.object(W.psutil, "Process", return_value=proc), \
                mock.patch.object(W, "_sandbox_binary", side_effect=KeyboardInterrupt):
            with self.assertRaises(KeyboardInterrupt):
                W.isolate_rogue_process(4242, True)
        proc.resume.assert_called_once()
        proc.kill.assert_not_called()

    def test_an_interrupt_during_suspend_itself_also_resumes(self):
        proc = self.fake_proc(suspend_error=KeyboardInterrupt())
        with self.assertRaises(KeyboardInterrupt):
            self.run_isolate(4242, proc)
        proc.resume.assert_called_once()

    def test_a_kill_failure_after_the_freeze_is_reported_accurately(self):
        proc = self.fake_proc()
        proc.kill.side_effect = W.psutil.AccessDenied(4242)
        result = self.run_isolate(4242, proc)
        self.assertEqual(result["status"], "error")
        self.assertIn("frozen", result["message"])
        self.assertIn("SIGKILL FAILED", result["message"])
        proc.resume.assert_not_called()

    def test_a_process_that_exits_before_the_kill_is_a_success(self):
        proc = self.fake_proc()
        proc.kill.side_effect = W.psutil.NoSuchProcess(4242)
        result = self.run_isolate(4242, proc)
        self.assertEqual(result["status"], "success")
        self.assertIn("already exited", result["message"])


class SharedDirectoryTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name) / "home"
        self.home.mkdir()
        self.home.chmod(0o755)
        patch = mock.patch.object(W, "get_real_user", return_value=fake_user(self.home))
        patch.start()
        self.addCleanup(patch.stop)

    def tearDown(self):
        self.tmp.cleanup()

    def make_config(self, mode):
        config = self.home / ".config"
        config.mkdir()
        config.chmod(mode)

    def test_group_writable_config_is_refused_whatever_the_group(self):
        self.make_config(0o775)
        with self.assertRaises(PermissionError):
            W.save_snapshot({"k": "v"})
        self.assertFalse((self.home / ".config" / "witness_snapshots").exists())

    def test_config_only_the_owner_can_write_is_accepted(self):
        self.make_config(0o755)
        self.assertTrue(os.path.exists(W.save_snapshot({"k": "v"})))

    def test_world_writable_config_is_refused(self):
        self.make_config(0o777)
        with self.assertRaises(PermissionError):
            W.save_snapshot({"k": "v"})

    def test_group_writable_home_is_refused(self):
        self.home.chmod(0o775)
        with self.assertRaises(PermissionError):
            W.save_snapshot({"k": "v"})
        self.assertFalse((self.home / ".config").exists())

    def test_world_writable_home_is_refused(self):
        self.home.chmod(0o777)
        with self.assertRaises(PermissionError):
            W.save_snapshot({"k": "v"})

    def test_a_home_owned_by_someone_else_is_refused(self):
        other = fake_user(self.home)
        other.pw_uid = os.getuid() + 12345
        with mock.patch.object(W, "get_real_user", return_value=other):
            with self.assertRaises(PermissionError):
                W.save_snapshot({"k": "v"})

    def test_shared_dir_rule(self):
        mode = lambda m: SimpleNamespace(st_mode=m)
        self.assertTrue(W._shared_dir_is_safe(mode(0o40755), None))
        self.assertFalse(W._shared_dir_is_safe(mode(0o40775), None))
        self.assertFalse(W._shared_dir_is_safe(mode(0o40757), None))


class UntrustedLocationTests(unittest.TestCase):
    """_is_untrusted_location reads file ownership and permissions. A fake lstat keeps
    these tests independent of the machine they run on."""

    ROOT_DIR = (0, 0o40755)
    ROOT_FILE = (0, 0o100755)

    def lstat(self, table):
        def fake(path):
            if path not in table:
                raise FileNotFoundError(path)
            uid, mode = table[path]
            return SimpleNamespace(st_uid=uid, st_mode=mode)
        return fake

    def check(self, exe, table):
        with mock.patch.object(W.os, "lstat", side_effect=self.lstat(table)):
            return W._is_untrusted_location(exe)

    def test_a_root_owned_chain_is_trusted(self):
        table = {"/usr": self.ROOT_DIR, "/usr/sbin": self.ROOT_DIR, "/usr/sbin/sshd": self.ROOT_FILE}
        self.assertFalse(self.check("/usr/sbin/sshd", table))

    def test_a_non_standard_root_owned_path_is_trusted(self):
        table = {"/opt": self.ROOT_DIR, "/opt/openssh": self.ROOT_DIR, "/opt/openssh/sshd": self.ROOT_FILE}
        self.assertFalse(self.check("/opt/openssh/sshd", table))

    def test_a_world_writable_directory_in_the_path_is_untrusted(self):
        sticky_world_writable = (0, 0o41777)
        table = {"/shared": sticky_world_writable, "/shared/sshd": self.ROOT_FILE}
        self.assertTrue(self.check("/shared/sshd", table))

    def test_a_directory_owned_by_a_user_is_untrusted(self):
        table = {"/srv": self.ROOT_DIR, "/srv/mallory": (1000, 0o40755), "/srv/mallory/sshd": (1000, 0o100755)}
        self.assertTrue(self.check("/srv/mallory/sshd", table))

    def test_a_file_owned_by_a_user_in_a_root_directory_is_untrusted(self):
        table = {"/opt": self.ROOT_DIR, "/opt/x": (1000, 0o100755)}
        self.assertTrue(self.check("/opt/x", table))

    def test_symlinks_are_skipped(self):
        symlink = (0, 0o120777)  # symlinks always look world-writable
        table = {"/bin": symlink, "/bin/sshd": self.ROOT_FILE}
        self.assertFalse(self.check("/bin/sshd", table))

    def test_a_deleted_binary_is_judged_by_the_part_that_exists(self):
        table = {"/shared": (0, 0o41777)}
        self.assertTrue(self.check("/shared/sshd (deleted)", table))
        self.assertFalse(self.check("/usr/sbin/sshd (deleted)", {"/usr": self.ROOT_DIR, "/usr/sbin": self.ROOT_DIR}))

    def test_group_writable_root_owned_directories_are_still_trusted(self):
        table = {"/usr": self.ROOT_DIR, "/usr/local": (0, 0o42775), "/usr/local/sbin": (0, 0o42775),
                 "/usr/local/sbin/sshd": self.ROOT_FILE}
        self.assertFalse(self.check("/usr/local/sbin/sshd", table))

    @unittest.skipIf(os.getuid() == 0, "a root-owned temporary folder would look trusted")
    def test_a_real_folder_owned_by_the_current_user_is_untrusted(self):
        with tempfile.TemporaryDirectory() as folder:
            exe = Path(folder) / "sshd"
            exe.write_text("x")
            self.assertTrue(W._is_untrusted_location(str(exe)))


if __name__ == "__main__":
    unittest.main()