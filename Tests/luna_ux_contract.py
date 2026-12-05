"""Fast asset and contract checks. No claim of rendering or audible UX."""
from pathlib import Path
import math
import struct
import wave
import unittest

ROOT = Path(__file__).resolve().parents[1]

class UXContract(unittest.TestCase):
    def test_bundled_cues(self):
        for name, expected in (("click-soft-contact", .044), ("classic-hover", .25)):
            with self.subTest(name=name), wave.open(str(ROOT / "Assets" / "Sounds" / (name + ".wav")), "rb") as f:
                self.assertEqual(f.getsampwidth(), 2)
                self.assertEqual(f.getframerate(), 48000)
                self.assertEqual(f.getnchannels(), 1)
                self.assertAlmostEqual(f.getnframes() / f.getframerate(), expected, places=3)
                samples = struct.unpack("<" + "h" * f.getnframes(), f.readframes(f.getnframes()))
                peak = max(abs(x) for x in samples) / 32768
                rms = math.sqrt(sum((x / 32768) ** 2 for x in samples) / len(samples))
                self.assertGreater(peak, .05)
                self.assertLess(peak, .9)
                self.assertGreater(rms, .005)

    def test_compact_surface_contract(self):
        src = ROOT / "Sources" / "Luna"
        design = (src / "Design.swift").read_text()
        self.assertIn("case .badge:", design)
        self.assertRegex(design, r"case \.badge:\s+return \([^\n]+, 4, 4, -2\)")
        for name, start in (
            ("UnreadBadge.swift", "struct UnreadBadge: View"),
            ("Profiles.swift", "struct ProfileBadge: View"),
            ("Peek.swift", "struct PeekBadge: View"),
            ("Extensions.swift", "private struct ExtensionIcon: View"),
        ):
            with self.subTest(name=name):
                body = (src / name).read_text().split(start, 1)[1].split("\n}", 1)[0]
                self.assertIn("depth: .badge", body)
                self.assertNotIn(".strokeBorder(", body)
                self.assertNotIn(".shadow(color:", body)

    def test_part_one_chrome(self):
        src = ROOT / "Sources" / "Luna"
        settings = (src / "Settings.swift").read_text()
        row = settings.split("struct SettingRow<Control: View>: View {", 1)[1].split("\n}", 1)[0]
        self.assertNotIn("Text(detail)", row)
        self.assertIn(".accessibilityHint(explanation)", row)
        self.assertIn("on ? Palette.action : Palette.nested", settings)
        self.assertNotIn(".toggleStyle(.checkbox)", settings)
        self.assertIn("LunaTypographyControls()", settings)
        self.assertIn("luna.font.weight", (src / "LunaTypography.swift").read_text())
        self.assertIn("LunaChoice(selection:", settings)
        self.assertIn("device.fit(in: available.size)", (src / "DevToolsPackages.swift").read_text())
        self.assertIn("browser.pin(tab)", (src / "Side.swift").read_text())
        self.assertIn("LunaHomeArt.image", (src / "HomeTheme.swift").read_text())

    def test_integration_contract(self):
        src = ROOT / "Sources" / "Luna"
        interaction = (src / "LunaInteraction.swift").read_text()
        self.assertIn("volume: Swift.Float", interaction)
        self.assertIn("player.prepareToPlay()", interaction)
        self.assertIn("lunaSurfacePressed", interaction)
        design = (src / "Design.swift").read_text()
        self.assertIn("@Environment(\\.isEnabled)", design)
        self.assertIn("@Environment(\\.lunaSurfacePressed)", design)
        self.assertIn("radius: 12", design)
        for name in ("Side.swift", "TabBar.swift"):
            code = (src / name).read_text()
            self.assertIn("LunaSounds.press()", code)
            self.assertIn("LunaSounds.hover()", code)
        self.assertIn("Resources/Sounds", (ROOT / "build.sh").read_text())
        frame = (src / "LunaMobilePreview.swift").read_text()
        self.assertNotIn(".strokeBorder(", frame)
        self.assertNotIn(".shadow(", frame)
        self.assertNotIn(".border(", frame)

if __name__ == "__main__":
    unittest.main()
