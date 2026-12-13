"""Pet-icon plates survive a cast: the icon stays and the castbar stays compact.

The 3.3.5 client blanks a plate's name text for a moment when the unit starts
casting and re-lays the stock castbar on show; both used to drop the plate back
to a full nameplate with a huge default castbar.
"""
from pathlib import Path
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = """
C.Nameplate = {
	Enable = true,
	TotemIcons = true, TotemFilter = "important", TotemIconSize = 24,
	TotemTimer = false, TotemPulse = false, TotemPulseHeight = 4,
	PetIcons = true, PetIconsEnemy = true, PetIconsFriendly = true, PetIconSize = 22,
}
C.Media.Blank = "Blank"
COMBATLOG_OBJECT_REACTION_HOSTILE = 64

Test.instanceType = "arena"
Test.units = {}
Test.hitRectCalls = {}
K.NameplateHitRect_Update = function(plate, w, h, hidden)
	Test.hitRectCalls[#Test.hitRectCalls + 1] = { w = w, h = h, hidden = hidden }
end

function Test.set(unit, name, class, family)
	Test.units[unit] = { name = name, class = class, family = family }
end
UnitName = function(unit)
	local data = Test.units[unit]
	if data then return data.name end
	return Test.unitNames and Test.unitNames[unit] or nil
end
UnitClass = function(unit)
	local data = Test.units[unit]
	return data and data.class, data and data.class
end
UnitCreatureFamily = function(unit)
	local data = Test.units[unit]
	return data and data.family
end
UnitExists = function(unit) return Test.units[unit] ~= nil end
UnitIsFriend = function() return false end
IsInInstance = function() return Test.instanceType ~= "none", Test.instanceType end
"""

PLATE = """
local plate = CreateFrame("Frame")
plate.width, plate.height = 120, 40
local hp = CreateFrame("Frame")
hp.oldname = hp:CreateFontString()
hp.oldname:SetText(Test.plateName)
hp.name = hp:CreateFontString()
hp.name:SetText(Test.plateName)
plate.hp = hp
plate.overlay = CreateFrame("Frame")
local cb = CreateFrame("Frame")
cb:SetHeight(18)
cb.name = cb:CreateFontString()
cb.name:SetText("Cast")
cb.target = cb:CreateFontString()
cb.target:SetText("Victim")
cb.time = cb:CreateFontString()
cb.time:SetText("1.5")
cb.icon = cb:CreateTexture()
cb.shield = cb:CreateTexture()
plate.cb = cb
Test.plate = plate
K.NameplateTotems_Setup(plate)
"""


def boot():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
    lua.execute(PRELUDE)
    for rel in ("budsUI/Modules/Blizzard/NameplateTotemData.lua",
                "budsUI/Modules/Blizzard/NameplateTotems.lua",
                "budsUI/Modules/Blizzard/NameplatePetIcons.lua"):
        lua.execute((ROOT / rel).read_text(encoding="utf-8-sig"), "budsUI-0.8", lua.globals().Engine)
    lua.execute("Fire('PLAYER_LOGIN')")
    return lua


class PetIconCastTests(unittest.TestCase):
    def enter_icon_mode(self):
        lua = boot()
        lua.execute("Test.set('arena1', 'Enemy', 'HUNTER', nil); Test.set('arenapet1', 'Kks', 'HUNTER', 'Wolf')")
        lua.execute("Fire('UNIT_PET', 'arenapet1')")
        lua.globals().Test.plateName = "Kks"
        lua.execute(PLATE)
        lua.execute("K.NameplateTotems_Update(Test.plate)")
        return lua

    def test_pet_plate_starts_as_an_icon(self):
        lua = self.enter_icon_mode()
        self.assertIsNotNone(lua.execute("return Test.plate.unitIcon"))
        self.assertTrue(lua.execute("return Test.plate.totem:IsShown()"))
        self.assertAlmostEqual(lua.execute("return Test.plate.hp:GetAlpha()"), 0)

    def test_cast_with_blank_name_keeps_the_icon(self):
        lua = self.enter_icon_mode()
        # cast start: the client blanks the name and re-shows the stock castbar
        lua.execute("Test.plate.hp.oldname:SetText('')")
        lua.execute("Test.plate.cb:Hide(); Test.plate.cb:Show()")
        lua.execute("K.NameplateTotems_Update(Test.plate)")
        self.assertIsNotNone(lua.execute("return Test.plate.unitIcon"))
        self.assertTrue(lua.execute("return Test.plate.totem:IsShown()"))
        self.assertAlmostEqual(lua.execute("return Test.plate.hp:GetAlpha()"), 0)

    def test_shown_castbar_is_hidden_again(self):
        lua = self.enter_icon_mode()
        lua.execute("Test.plate.cb:SetHeight(72)")
        lua.execute("Test.plate.cb:Hide(); Test.plate.cb:Show()")
        # pet icons never show a castbar: the OnShow hook suppresses it again
        self.assertFalse(lua.execute("return Test.plate.cb:IsShown()"))
        self.assertAlmostEqual(lua.execute("return Test.plate.cb:GetAlpha()"), 0)

    def test_castbar_returns_when_the_plate_leaves_icon_mode(self):
        lua = self.enter_icon_mode()
        lua.execute("Test.plate.hp.oldname:SetText('Other')")
        lua.execute("K.NameplateTotems_Update(Test.plate)")
        self.assertAlmostEqual(lua.execute("return Test.plate.cb:GetAlpha()"), 1)

    def test_player_plate_castbar_is_untouched(self):
        lua = self.enter_icon_mode()
        lua.execute("""
            Test.units['arenapet2'] = nil
            local plate = CreateFrame("Frame")
            plate.width, plate.height = 120, 40
            local hp = CreateFrame("Frame")
            hp.oldname = hp:CreateFontString()
            hp.oldname:SetText("Enemy")
            plate.hp = hp
            plate.overlay = CreateFrame("Frame")
            local cb = CreateFrame("Frame")
            cb:SetHeight(18)
            plate.cb = cb
            Test.other = plate
            K.NameplateTotems_Setup(plate)
            K.NameplateTotems_Update(plate)
        """)
        self.assertEqual(lua.execute("return Test.other.cb:GetHeight()"), 18)
        self.assertTrue(lua.execute("return Test.other.cb:IsShown()"))
        self.assertAlmostEqual(lua.execute("return Test.other.hp:GetAlpha()"), 1)

    def test_targeted_pet_icon_gets_white_border(self):
        lua = self.enter_icon_mode()
        lua.execute("Test.set('target', 'Kks', nil, nil)")
        lua.execute("K.NameplateTotems_Update(Test.plate)")
        self.assertTrue(lua.execute("return Test.plate.totem.targetEdge:IsShown()"))
        self.assertAlmostEqual(lua.execute("return Test.plate.totem.backdropColor[1]"), 1)

    def test_untargeted_pet_icon_has_no_target_edge(self):
        lua = self.enter_icon_mode()
        lua.execute("Test.set('target', 'SomeoneElse', nil, nil)")
        lua.execute("K.NameplateTotems_Update(Test.plate)")
        self.assertFalse(lua.execute("return Test.plate.totem.targetEdge:IsShown()"))

    def test_icon_is_anchored_top_left_with_snapped_offsets(self):
        lua = self.enter_icon_mode()
        anchor = lua.eval("""
            (function()
                local point, relativeTo, relativePoint, x, y = Test.plate.totem:GetPoint(1)
                return { point = point, relative = relativeTo == Test.plate, relativePoint = relativePoint, x = x, y = y }
            end)()
        """)
        self.assertEqual(anchor.point, "TOPLEFT")
        self.assertTrue(anchor.relative)
        self.assertEqual(anchor.relativePoint, "TOPLEFT")
        # icon 22 + 2*BORDER_INSET, centered on a 120 wide plate; y centers the base size
        self.assertAlmostEqual(anchor.x, (120 - 28) / 2)
        self.assertAlmostEqual(anchor.y, 4 + (28 - 22) / 2)

    def test_plate_reused_with_another_name_leaves_icon_mode(self):
        lua = self.enter_icon_mode()
        lua.execute("Test.plate.hp.oldname:SetText('Other')")
        lua.execute("K.NameplateTotems_Update(Test.plate)")
        self.assertIsNone(lua.execute("return Test.plate.unitIcon"))
        self.assertAlmostEqual(lua.execute("return Test.plate.hp:GetAlpha()"), 1)

    def test_leaving_the_arena_drops_the_icon_on_the_next_pass(self):
        lua = self.enter_icon_mode()
        # arena exit wipes the pet maps; the version bump is what re-identifies
        lua.execute("Test.instanceType = 'none'; Fire('PLAYER_ENTERING_WORLD')")
        lua.execute("K.NameplateTotems_Update(Test.plate)")
        self.assertIsNone(lua.execute("return Test.plate.unitIcon"))


if __name__ == "__main__":
    unittest.main()
