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

    def test_env_ids_are_ignored_when_not_root(self):
        with mock.patch.object(W, "_is_root", return_value=False), \
                mock.patch.dict(os.environ, {"PKEXEC_UID": "1", "SUDO_UID": "1"}):
            self.assertEqual(W.get_real_user().pw_uid, os.geteuid())

    @unittest.skipIf(os.getuid() == 0, "needs a non-root uid to point PKEXEC_UID at")
    def test_root_run_uses_pkexec_uid_for_a_real_non_root_user(self):
        with mock.patch.object(W, "_is_root", return_value=True), \
                mock.patch.dict(os.environ, {"PKEXEC_UID": str(os.getuid())}, clear=False):
            self.assertEqual(W.get_real_user().pw_uid, os.getuid())

    def test_root_run_rejects_uid_zero_garbage_and_unknown_ids(self):
        for value in ("0", "abc", "-1", "", "99999999999999999999", "4294967294"):
            with mock.patch.object(W, "_is_root", return_value=True), \
                    mock.patch.object(W.os, "geteuid", return_value=os.getuid()), \
                    mock.patch.dict(os.environ, {"PKEXEC_UID": value, "SUDO_UID": ""}):
                self.assertEqual(W.get_real_user().pw_uid, os.getuid(), value)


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


if __name__ == "__main__":
    unittest.main()
