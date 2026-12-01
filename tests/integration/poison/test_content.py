from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[3] / "mods-unpacked/Local-Starter/paths/poison"


class PoisonContentTest(unittest.TestCase):
    def test_four_persistent_weapon_qualities(self):
        for tier in range(1, 5):
            resource = (ROOT / ("weapon_%d.tres" % tier)).read_text(encoding="utf-8")
            self.assertIn('weapon_id = "weapon_ri_poison"', resource)
            self.assertIn("tier = %d" % (tier - 1), resource)
            if tier < 4:
                self.assertIn("weapon_%d.tres" % (tier + 1), resource)

    def test_public_registration_and_owned_combat(self):
        registration = (ROOT / "register.gd").read_text(encoding="utf-8")
        self.assertIn("static func register_content(item_set)", registration)
        self.assertIn("static func create_runtime()", registration)
        self.assertTrue((ROOT / "weapon.gd").exists())


if __name__ == "__main__":
    unittest.main()
