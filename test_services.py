"""Exercise the policy against a fake launchd. No system commands are run."""
import contextlib
import io
from pathlib import Path
from subprocess import CompletedProcess
import tempfile
import unittest
from unittest.mock import patch

import services


class ServiceTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.state = Path(tmp.name)
        self.disabled = {"com.apple.existing"}
        self.loaded = {"com.apple.allowed", "com.apple.protected"}
        self.changes = []
        self.log = io.StringIO()
        for mock in (
            patch.object(services, "STATE", self.state),
            patch.object(services, "launchctl", self.launchctl),
            patch.object(services.time, "sleep"),
            contextlib.redirect_stderr(self.log),
        ):
            self.enterContext(mock)

    def launchctl(self, action, target):
        label = target.split("/")[-1]
        result = CompletedProcess([], 0, "", "")
        if action == "print-disabled":
            self.assertEqual(target, "user/501")
            result.stdout = "disabled services = {\n" + "".join(
                f'"{name}" => disabled\n' for name in self.disabled
            ) + "}"
        elif action == "print":
            self.assertTrue(target.startswith("gui/501"))
            result.returncode = int(target != "gui/501" and label not in self.loaded)
        else:
            self.changes.append((action, target))
            if (action, label) in (("disable", "com.apple.denied"), ("bootout", "com.apple.protected")):
                result.returncode = 1
                result.stderr = "Operation not permitted"
            elif action == "disable":
                self.disabled.add(label)
            elif action == "enable":
                self.disabled.remove(label)
            elif action == "bootout":
                self.loaded.remove(label)
            else:
                self.fail(action)
        return result

    def test_partial_apply_and_restore(self):
        groups = {"sample": {"agents": ["denied", "existing", "allowed", "protected"]}}
        services.reconcile("user/501", groups, "apply")
        self.assertEqual(self.loaded, {"com.apple.protected"})
        self.assertIn("com.apple.denied: refused", self.log.getvalue())
        self.assertIn("com.apple.protected still loaded", self.log.getvalue())
        self.assertIn(("disable", "user/501/com.apple.allowed"), self.changes)
        self.assertIn(("bootout", "gui/501/com.apple.allowed"), self.changes)
        self.changes.clear()
        services.reconcile("user/501", groups, "status")
        self.assertEqual(self.changes, [])
        services.reconcile("user/501", groups, "apply")
        services.reconcile("user/501", {}, "apply")
        self.assertEqual(self.disabled, {"com.apple.existing"})

    def test_login_only_retries_disabled_jobs(self):
        self.disabled.add("com.apple.allowed")
        groups = {"sample": {"agents": ["allowed", "protected"]}}
        services.reconcile("user/501", groups, "login")
        self.assertEqual(self.changes, [("bootout", "gui/501/com.apple.allowed")])

    def test_unreadable_overrides(self):
        with patch.object(services, "launchctl", return_value=CompletedProcess([], 1, "", "denied")):
            with self.assertRaises(RuntimeError):
                services.reconcile("system", {"sample": {"daemons": ["example"]}}, "apply")
        self.assertEqual(list(self.state.iterdir()), [])


if __name__ == "__main__":
    unittest.main()
