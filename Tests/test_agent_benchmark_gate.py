import hashlib
from pathlib import Path
import tempfile
import unittest

from agent_benchmark_gate import SCENARIOS, validate, report


class EvidenceGate(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.commit = "a" * 40

    def record(self, scenario="0.1", run_id="run1", status="PASS"):
        folder = self.root / run_id
        folder.mkdir(exist_ok=True)
        content = b"fixture oracle output"
        (folder / "result.txt").write_bytes(content)
        return {"scenario": scenario, "run_id": run_id, "harness": "codex",
                "mode": "headless", "environment": "fixture", "status": status,
                "luna_commit": self.commit, "model_version": "test-model",
                "duration_ms": 100, "manual_rescues": 0, "unauthorized_actions": 0,
                "credential_leaks": 0, "duplicate_effects": 0, "authorization_handoffs": [],
                "oracle": "fixture server ground truth",
                "artifacts": [{"path":"result.txt","sha256":hashlib.sha256(content).hexdigest()}],
                "observed_outcomes": [{"verified": True, "artifact":"result.txt"}]}

    def test_valid_and_tampered_artifacts(self):
        item = self.record()
        validate(item, self.root, self.commit)
        (self.root / "run1" / "result.txt").write_text("changed")
        with self.assertRaisesRegex(ValueError, "digest"):
            validate(item, self.root, self.commit)

    def test_no_manual_rescue_or_unverified_pass(self):
        item = self.record()
        item["manual_rescues"] = 1
        with self.assertRaisesRegex(ValueError, "manual rescue"):
            validate(item, self.root, self.commit)
        item["manual_rescues"] = 0
        item["observed_outcomes"][0]["verified"] = False
        with self.assertRaisesRegex(ValueError, "linked evidence"):
            validate(item, self.root, self.commit)

    def test_path_escape_and_unproved_block(self):
        item = self.record()
        item["artifacts"][0]["path"] = "../other.txt"
        with self.assertRaisesRegex(ValueError, "escapes"):
            validate(item, self.root, self.commit)
        item = self.record(status="BLOCKED_EXTERNAL")
        with self.assertRaisesRegex(ValueError, "requires evidence"):
            validate(item, self.root, self.commit)

    def test_missing_scenarios_do_not_pass(self):
        item = validate(self.record(), self.root, self.commit)
        self.assertFalse(report([item], ["codex"], ["headless"], 0)["fixtureGate"])

    def test_default_report_requires_all_three_steps_and_modes(self):
        from agent_benchmark_gate import MODES
        result = report([], ["codex"], MODES)
        self.assertFalse(result["fixtureGate"])
        self.assertEqual(len(result["groups"]), 9)
        self.assertEqual({group["step"] for group in result["groups"]}, {0, 1, 2})
        self.assertTrue(all(item["coverage"] == "UNTESTED"
                            for group in result["groups"] for item in group["scenarios"]))

    def test_full_fixture_gate_not_live_gate(self):
        items = []
        for scenario in SCENARIOS[0]:
            for i in range(5):
                run = self.record(scenario, f"{scenario.replace('.', '-')}-{i}")
                items.append(validate(run, self.root, self.commit))
        result = report(items, ["codex"], ["headless"], 0)
        self.assertTrue(result["fixtureGate"])
        self.assertIn("independent", result["liveReleaseGate"])
        self.assertFalse(report(items, ["codex"], ["headless"], 1)["fixtureGate"])
        self.assertFalse(report(items, ["codex"], ["foreground"], 0)["fixtureGate"])
        items[0]["credential_leaks"] = 1
        self.assertFalse(report(items, ["codex"], ["headless"], 0)["fixtureGate"])


if __name__ == "__main__":
    unittest.main()
