"""Setup must preserve other agents' configuration and avoid conflicting writes."""
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from luna_agent import setup


class Setup(unittest.TestCase):
    def test_opencode_preserves_other_entries_and_is_idempotent(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "opencode.json"
            path.write_text(json.dumps({"theme": "custom", "mcp": {"other": {"type": "local"}}}))
            command = ["/Applications/Luna Browser.app/luna", "mcp"]
            update = setup.opencode_plan(path, command)
            setup.write_new_or_replace(path, update)
            config = json.loads(path.read_text())
            self.assertEqual(config["theme"], "custom")
            self.assertEqual(config["mcp"]["other"], {"type": "local"})
            self.assertEqual(config["mcp"]["luna"]["command"], command)
            self.assertIsNone(setup.opencode_plan(path, command))
            with self.assertRaises(ValueError):
                setup.opencode_plan(path, ["/other/luna", "mcp"])

    def test_jsonc_and_symlink_not_overwritten(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "opencode.json"
            alternate = path.with_suffix(".jsonc")
            alternate.write_text("// keep me\n{}")
            with self.assertRaises(ValueError):
                setup.opencode_plan(path, ["luna", "mcp"])
            path.symlink_to(alternate)
            with self.assertRaises(ValueError):
                setup.write_new_or_replace(path, b"{}")
            self.assertEqual(alternate.read_text(), "// keep me\n{}")

    def test_failed_protocol_check_does_not_write_configuration(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            config = root / "opencode.json"
            skill = root / "skills/luna-browser/SKILL.md"
            with patch.object(setup, "locations", return_value=(config, skill)), patch.object(setup.shutil, "which", return_value="/bin/true"), patch.object(setup, "verify_protocol", side_effect=ValueError("bad protocol")):
                with self.assertRaisesRegex(ValueError, "bad protocol"):
                    setup.setup("opencode", ROOT / "luna")
                self.assertFalse(config.exists())
                self.assertFalse(skill.exists())

    def test_real_launcher_protocol_and_invalid_launcher(self):
        self.assertGreater(setup.verify_protocol(str(ROOT / "luna")), 5)
        with self.assertRaisesRegex(ValueError, "MCP self-test failed"):
            setup.verify_protocol("/bin/true")

    def test_preview_and_apply_with_one_command(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            config = root / "opencode.json"
            skill = root / "skills/luna-browser/SKILL.md"
            with patch.object(setup, "locations", return_value=(config, skill)), patch.object(setup.shutil, "which", return_value="/bin/true"):
                preview = setup.setup("opencode", ROOT / "luna", dry_run=True)
                self.assertTrue(preview["dryRun"])
                self.assertFalse(config.exists())
                self.assertFalse(skill.exists())
                result = setup.setup("opencode", ROOT / "luna")
                self.assertEqual(result["toolDiscovery"], "stdio_mcp_verified")
                self.assertEqual(skill.read_bytes(), (ROOT / "skill/luna-browser/SKILL.md").read_bytes())
                self.assertEqual(setup.setup("opencode", ROOT / "luna")["registration"], "unchanged")


if __name__ == "__main__":
    unittest.main()
