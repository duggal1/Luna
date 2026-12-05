"""Full-source candidate inventory and regression checks; not rendered UI evidence."""
from pathlib import Path
import json
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "Sources"
VISIBLE = re.compile(r"\b(?:Picker|Slider|Toggle|Menu|ColorPicker|DatePicker|Stepper|NSPopUpButton|NSSlider|NSComboBox)\s*(?:\(|\{)|\.contextMenu\s*(?:\(|\{)|\.(?:pickerStyle|toggleStyle|strokeBorder|border|shadow)\s*\(")

def inventory():
    report = []
    for path in sorted(SOURCES.rglob("*.swift")):
        if path.is_symlink():
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("//"):
                continue
            if VISIBLE.search(line):
                report.append({"path": str(path.relative_to(ROOT)), "line": number, "source": line.strip()})
    return report

class CustomUI(unittest.TestCase):
    def test_migrated_controls_do_not_reintroduce_stock_widgets(self):
        for filename in ("Settings", "SpaceGradient", "ThemesPage", "ImportPanel", "Proxy",
                         "Translate", "Recall", "AIAssist", "SpaceRoutes"):
            with self.subTest(file=filename):
                source = (SOURCES / "Luna" / (filename + ".swift")).read_text()
                self.assertNotRegex(source, r"\b(?:Picker|Slider|ColorPicker)\s*\(")
        self.assertNotRegex((SOURCES / "DevToolsFull" / "DeveloperSlider.swift").read_text(), r"\bSlider\s*\(")

    def test_welcome_has_three_production_pages(self):
        source = (SOURCES / "Luna" / "Welcome.swift").read_text()
        self.assertIn("private var pages: Int { 3 }", source)
        self.assertNotIn("OptInWelcomePage(", source)
        self.assertNotIn('Text("Shortcuts")', source)
        self.assertIn("SyncDefault.welcomeLeft", source)
        self.assertIn("Links.becomeDefault", source)
        self.assertIn("bringAll()", source)

    def test_consent_preserves_native_event_checks(self):
        banner = (SOURCES / "Luna" / "AgentBanner.swift").read_text()
        control = (SOURCES / "Luna" / "AgentControl.swift").read_text()
        for anchor in ("tabsBox", "profileBox", "alwaysBox"):
            self.assertIn("ClickSpot { AgentControl.shared." + anchor, banner)
            self.assertIn("clicked(event, on: " + anchor, control)
        self.assertNotIn(".toggleStyle(.checkbox)", banner)
        self.assertIn("event.timestamp > after", control)

if __name__ == "__main__":
    import sys
    if "--inventory" in sys.argv:
        print(json.dumps(inventory(), indent=2))
    else:
        unittest.main()
