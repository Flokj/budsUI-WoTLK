"""Arena opponent number left of enemy nameplates (FrostAtomUI Identity port)."""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
C.Nameplate = { ArenaNumbers = true }
C.Media = { Font = "Fonts\\FRIZQT__.TTF", Font_Size = 12, Font_Style = "OUTLINE" }
K.NoScaleMult = 1

Test.now = 100
Test.arena = {}

function UnitExists(unit) return Test.arena[unit] ~= nil end
function UnitGUID(unit) local u = Test.arena[unit]; return u and u.guid end
function UnitName(unit) local u = Test.arena[unit]; return u and u.name end
function UnitHealth(unit) local u = Test.arena[unit]; return u and u.health or 0 end
function UnitHealthMax(unit) local u = Test.arena[unit]; return u and u.maxHealth or 100 end

Test.plate = CreateFrame("Frame", nil, UIParent)
Test.plate.hp = CreateFrame("StatusBar", nil, Test.plate)
Test.plate.hp:SetMinMaxValues(0, 100)
Test.plate.hp:SetValue(50)
Test.plate.hp.oldname = Test.plate.hp:CreateFontString()
Test.plate.hp.oldname:SetText("Enemy")
"""


class ArenaNumbersTests(unittest.TestCase):
    def setUp(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        self.lua.execute((ROOT / "budsUI/Modules/Blizzard/NameplateArenaNumbers.lua").read_text(encoding="utf-8-sig"),
                         "budsUI-0.8", self.lua.eval("Engine"))
        self.lua.execute("""
            Test.arena = {
                arena2 = { name = "Enemy", guid = "0x2", health = 50, maxHealth = 100 },
                arenapet2 = { name = "Wolf", guid = "0x22", health = 100, maxHealth = 100 },
            }
        """)

    def update(self):
        self.lua.execute("K.NameplateArenaNumbers_Update(Test.plate)")
        return self.lua.eval("Test.plate.arenaLabel and Test.plate.arenaLabel:GetText() or ''")

    def test_unit_token_marks_the_number(self):
        self.lua.execute("Test.plate.unit = 'arena2'")
        self.assertEqual(self.update(), "2")

    def test_guid_marks_the_number_when_unit_is_unknown(self):
        self.lua.execute("Test.plate.guid = '0x2'")
        self.assertEqual(self.update(), "2")

    def test_name_and_health_mark_the_number(self):
        self.assertEqual(self.update(), "2")

    def test_health_mismatch_clears_the_number(self):
        self.assertIsNotNone(self.lua.eval("K.NameplateArenaNumbers_Update(Test.plate) or true"))
        self.assertEqual(self.update(), "2")
        self.lua.execute("Test.plate.hp:SetValue(90)")
        self.assertEqual(self.update(), "")

    def test_arena_pet_token_is_not_numbered(self):
        self.lua.execute("Test.plate.unit = 'arenapet2'")
        self.assertEqual(self.update(), "")

    def test_icon_mode_hides_the_number(self):
        self.lua.execute("Test.plate.unit = 'arena2'; Test.plate.unitIcon = 'Interface\\\\Icons\\\\inv_pet'")
        self.assertEqual(self.update(), "")
        self.lua.execute("Test.plate.unitIcon = nil")
        self.assertEqual(self.update(), "2")

    def test_totem_icon_hides_the_number(self):
        self.lua.execute("""
            Test.plate.unit = 'arena2'
            Test.plate.totem = CreateFrame("Frame", nil, Test.plate)
            Test.plate.totem:Show()
        """)
        self.assertEqual(self.update(), "")
        self.lua.execute("Test.plate.totem:Hide()")
        self.assertEqual(self.update(), "2")

    def test_option_off_hides_the_number(self):
        self.lua.execute("Test.plate.unit = 'arena2'")
        self.assertEqual(self.update(), "2")
        self.lua.execute("C.Nameplate.ArenaNumbers = false")
        self.assertEqual(self.update(), "")

    def test_label_sits_left_of_the_bar_in_gold(self):
        self.lua.execute("Test.plate.unit = 'arena2'")
        self.assertEqual(self.update(), "2")
        point = self.lua.eval("Test.plate.arenaLabel.points[1]")
        self.assertEqual(point[1], "RIGHT")
        self.assertEqual(point[3], "LEFT")
        self.assertEqual(point[4], -2)
        color = self.lua.eval("Test.plate.arenaLabel.textColor")
        self.assertEqual([color[1], color[2], color[3]], [1, 0.82, 0])


if __name__ == "__main__":
    unittest.main()
