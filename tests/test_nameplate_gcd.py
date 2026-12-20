"""Enemy nameplate GCD icon (SarychUI port)."""
from pathlib import Path
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = """
C.Nameplate = {
    Enable = true, GCD = true, GCDSize = 22, GCDShowPets = true,
    GoodColor = { 0, 1, 0 }, BadColor = { 1, 0, 0 }, NearColor = { 1, 1, 0 },
    Height = 12, Width = 100, AdditionalWidth = 0, AdditionalHeight = 0,
    HealthValue = false, Auras = false, ClassIcons = false, EnhanceThreat = false,
    CastBarName = true, Combat = false, BlacklistEnable = false, Blacklist = {},
}
C.Media = {
    Blank = "Blank", Texture = "Blank", Font = "Font", Font_Size = 12,
    Font_Style = "OUTLINE", Backdrop_Color = { 0.02, 0.02, 0.02, 0.9 },
}
C.General = { DeveloperMode = true }
K.Directory = "budsUI"
K.NoScaleMult = 1
K.TexCoords = { 0.08, 0.92, 0.08, 0.92 }
K.SafeOnUpdate = function(fn) return fn end
K.ShortenString = function(s) return s end
UnitClass = function(unit) return "Mage", "MAGE" end
UnitExists = function(unit) return (Test.unitNames or {})[unit] ~= nil end
UnitAura = function() return nil end
UnitIsPlayer = function() return true end
UnitIsFriend = function() return false end
UnitCanAttack = function() return true end
UnitIsUnit = function(a, b) return a == b end
GetNumRaidMembers = function() return 0 end
GetNumPartyMembers = function() return 0 end
IsInInstance = function() return false, "none" end
RAID_CLASS_COLORS = { MAGE = { r = 0.69, g = 0.83, b = 0.9 } }
COMBATLOG_OBJECT_TYPE_PLAYER = 0x400
COMBATLOG_OBJECT_REACTION_HOSTILE = 0x40
SetCVar = function() end
WorldFrame = CreateFrame("Frame", "WorldFrame")
"""

PLATE = """
local plate = CreateFrame("Frame")
plate.width, plate.height = 120, 40
local hp = CreateFrame("Frame")
hp.oldname = hp:CreateFontString()
hp.oldname:SetText(Test.plateName)
plate.hp = hp
plate:Show()
Test.plate = plate
"""


def boot():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
    lua.execute(PRELUDE)
    for rel in ("budsUI/Modules/Blizzard/NameplateGCDData.lua",
                "budsUI/Modules/Blizzard/NameplateGCD.lua"):
        lua.execute((ROOT / rel).read_text(encoding="utf-8-sig"),
                    "budsUI-0.7.1", lua.globals().Engine)
    return lua


def make_plate(lua, name="Enemy"):
    lua.globals().Test.plateName = name
    lua.execute(PLATE)


def cast_success(lua, guid="0xENEMY", name="Enemy-Realm", spell_id=42833, spell_name=None):
    if spell_name is None:
        spell_name = f"Spell {spell_id}"
    lua.eval("Fire")("COMBAT_LOG_EVENT_UNFILTERED", lua.eval("Test.now"), "SPELL_CAST_SUCCESS",
                     guid, name, 0x548, "0x0", "", 0, spell_id, spell_name, 0)


def update(lua):
    lua.execute("K.NameplateGCD_Update(Test.plate)")


class NameplateGCDTests(unittest.TestCase):
    def setUp(self):
        self.lua = boot()
        make_plate(self.lua)
        self.lua.execute("K.NameplateGCD_Update(Test.plate)")

    def test_catalogue_contains_class_spells(self):
        self.assertIsNotNone(self.lua.eval("K.NameplateGCDSpells.MAGE"))
        self.assertEqual(self.lua.eval("(function() for _, id in ipairs(K.NameplateGCDSpells.MAGE) do if id == 42833 then return true end end return false end)()"), True)

    def test_cast_shows_spell_icon_left_of_healthbar_with_class_gcd(self):
        self.lua.execute("Test.now = 100")
        cast_success(self.lua)
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), True)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.icon.texture"), "Icon 42833")
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.width"), 22)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.cd == nil"), True)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.gcdAnchor == Test.plate.hp"), True)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.points[1][1]"), "RIGHT")
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.points[1][4]"), -4)

    def test_rogue_gcd_is_one_second(self):
        self.lua.execute("Test.now = 100")
        cast_success(self.lua, spell_id=2094)
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), True)
        self.lua.execute("Test.now = 100.9")
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), True)
        self.lua.execute("Test.now = 101.05")
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), False)

    def test_unknown_or_triggered_spell_is_ignored(self):
        self.lua.execute("Test.now = 100")
        cast_success(self.lua, spell_id=123456)
        update(self.lua)
        self.assertNotEqual(self.lua.eval("Test.plate.gcdIcon and Test.plate.gcdIcon.shown"), True)
        cast_success(self.lua, spell_id=62658)
        update(self.lua)
        self.assertNotEqual(self.lua.eval("Test.plate.gcdIcon and Test.plate.gcdIcon.shown"), True)

    def test_repeated_success_within_window_does_not_restart_gcd(self):
        self.lua.execute("Test.now = 100")
        cast_success(self.lua)
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), True)
        self.lua.execute("Test.now = 100.14")
        cast_success(self.lua)
        self.lua.execute("Test.now = 101.35")
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), False)

    def test_cast_time_spells_do_not_show_gcd_icon(self):
        self.lua.execute("Test.now = 100")
        self.lua.eval("Fire")("COMBAT_LOG_EVENT_UNFILTERED", 100, "SPELL_CAST_START",
                              "0xENEMY", "Enemy", 0x548, "0x0", "", 0, 42891, "Spell 42891", 0)
        update(self.lua)
        self.assertNotEqual(self.lua.eval("Test.plate.gcdIcon and Test.plate.gcdIcon.shown"), True)
        self.lua.execute("Test.now = 100.5")
        cast_success(self.lua, spell_id=42891)
        update(self.lua)
        self.assertNotEqual(self.lua.eval("Test.plate.gcdIcon and Test.plate.gcdIcon.shown"), True)
        self.lua.execute("Test.now = 101")
        cast_success(self.lua, spell_id=42833)
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), True)

    def test_expiry_and_death_hide_icon(self):
        self.lua.execute("Test.now = 100")
        cast_success(self.lua)
        update(self.lua)
        self.lua.execute("Test.now = 101.4")
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), False)
        self.lua.execute("Test.now = 200")
        cast_success(self.lua)
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), True)
        self.lua.eval("Fire")("COMBAT_LOG_EVENT_UNFILTERED", 200, "UNIT_DIED",
                              "0x0", "", 0, "0xENEMY", "Enemy", 0x548)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), False)

    def test_icon_sits_left_of_arena_number_when_present(self):
        self.lua.execute("""
            Test.plate.arenaLabel = Test.plate.hp:CreateFontString()
            Test.plate.arenaLabel:SetText("2")
        """)
        self.lua.execute("Test.now = 100")
        cast_success(self.lua)
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.gcdAnchor == Test.plate.arenaLabel"), True)

    def test_pet_gcd_can_be_disabled_and_player_still_shows(self):
        self.lua.execute('Test.plate.hp.oldname:SetText("Wolf")')
        self.lua.execute("Test.now = 100")
        cast_success(self.lua, guid="0xF140000000000001", name="Wolf")
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), True)
        self.lua.execute("C.Nameplate.GCDShowPets = false")
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), False)
        self.lua.execute('Test.plate.hp.oldname:SetText("Enemy")')
        self.lua.execute("Test.now = 200")
        cast_success(self.lua, guid="0xENEMY", name="Enemy")
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), True)

    def test_disabled_option_hides_icon_and_clears_state(self):
        self.lua.execute("Test.now = 100")
        cast_success(self.lua)
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), True)
        self.lua.execute("C.Nameplate.GCD = false")
        update(self.lua)
        self.assertEqual(self.lua.eval("Test.plate.gcdIcon.shown"), False)


if __name__ == "__main__":
    unittest.main()
