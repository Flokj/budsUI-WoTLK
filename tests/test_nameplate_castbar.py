"""Stuck nameplate castbar regression (the Searing Totem case).

budsUI skins the stock Blizzard nameplate castbar and relied on the client's
UNIT_SPELLCAST_STOP to hide it. On 3.3.5 totem casts that STOP never reaches
the plate bar (or the bar is shown on a plate with no live cast), leaving it
permanently on screen. The fix: the 0.2s pass force-hides a shown stock bar
(and its icon) only after STALE_CAST_GRACE (1s) with no live cast on the
plate's unit, so normal player casts keep the client's own instant hide;
Blizzard re-shows it on the next real cast start.

Boots the real Nameplate.lua in the harness and drives the real OnUpdate pass.
"""
from pathlib import Path
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = """
C.Nameplate = {
    Enable = true, GoodColor = { 0, 1, 0 }, BadColor = { 1, 0, 0 }, NearColor = { 1, 1, 0 },
    Height = 12, Width = 100, AdditionalWidth = 0, AdditionalHeight = 0,
    HealthValue = false, Auras = false, ClassIcons = false, EnhanceThreat = false,
    CastBarName = true, Combat = false, BlacklistEnable = false, Blacklist = {},
}
C.Media.Blank = "Blank"
C.Media.Texture = "Blank"
C.General = { DeveloperMode = true }
C.Media.Font = "Font"; C.Media.Font_Size = 12; C.Media.Font_Style = "OUTLINE"
C.Media.Backdrop_Color = { 0.02, 0.02, 0.02, 0.9 }

K.SafeOnUpdate = function(fn, tag) return fn end
K.ShortenString = function(s) return s end
K.NoScaleMult = 1
K.TexCoords = { 0.08, 0.92, 0.08, 0.92 }
K.NameplateHitRect_Update = nil
K.NameplateTotems_Update = nil
K.NameplateTotems_Setup = nil
K.NameplateTotems_OnPlateHide = nil
K.NameplateTotems_OnBlacklisted = nil

RAID_CLASS_COLORS = { MAGE = { r = 0.69, g = 0.83, b = 0.9 } }
CUSTOM_CLASS_COLORS = nil
COMBATLOG_OBJECT_TYPE_PLAYER = 0x400
COMBATLOG_OBJECT_REACTION_HOSTILE = 0x40
SetCVar = function() end
WorldFrame = CreateFrame("Frame", "WorldFrame")
UnitName = function(unit) return (Test.unitNames or {})[unit] end
GetUnitName = function(unit) return (Test.unitNames or {})[unit] end
UnitExists = function(unit) return (Test.unitNames or {})[unit] ~= nil end
UnitGUID = function(unit) return (Test.unitGUIDs or {})[unit] end
UnitCastingInfo = function(unit)
    local c = (Test.casting or {})[unit]
    if not c then return nil end
    return c.name, c.text, c.text, c.texture, c.start, c.finish, c.trade, c.id, c.locked
end
UnitChannelInfo = function(unit)
    local c = (Test.channeling or {})[unit]
    if not c then return nil end
    return c.name, c.text, c.text, c.texture, c.start, c.finish, c.trade, c.locked
end
UnitIsPlayer = function() return false end
UnitIsFriend = function() return false end
UnitCanAttack = function() return true end
UnitIsUnit = function() return false end
UnitClass = function() return "Mage", "MAGE" end
GetNumRaidMembers = function() return 0 end
GetNumPartyMembers = function() return 0 end
IsInInstance = function() return false, "none" end
"""

PLATE = """
local OVERLAY = "Interface\\\\TargetingFrame\\\\UI-TargetingFrame-Flash"
local plate = CreateFrame("Frame")
plate:SetParent(Test.plateParent)
local hp = CreateFrame("StatusBar")
local cb = CreateFrame("StatusBar")
hp:SetParent(plate)
cb:SetParent(plate)
local threat = CreateFrame("Texture"); threat:SetTexture(OVERLAY)
local hpborder = CreateFrame("Texture")
local cbshield = CreateFrame("Texture")
local cbborder = CreateFrame("Texture")
local cbicon = CreateFrame("Texture")
local overlay = CreateFrame("Texture")
local oldname = CreateFrame("FontString"); oldname:SetText(Test.plateName)
local oldlevel = CreateFrame("FontString")
local bossicon = CreateFrame("Texture")
local raidicon = CreateFrame("Texture")
local elite = CreateFrame("Texture")
plate.GetChildren = function() return hp, cb end
plate.GetRegions = function() return threat, hpborder, cbshield, cbborder, cbicon, overlay, oldname, oldlevel, bossicon, raidicon, elite end
plate.hp = hp
plate.cb = cb
Test.plate = plate
WorldFrame.GetChildren = function() return plate end
"""

TICK = """
for i = 1, #Test.frames do
    local f = Test.frames[i]
    if f.scripts and f.scripts.OnUpdate then
        f.scripts.OnUpdate(f, Test.elapsed or 0.25)
        break
    end
end
"""


def boot(lua=None):
    if lua is None:
        lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
    lua.execute(PRELUDE)
    lua.execute((ROOT / "budsUI/Modules/Blizzard/Nameplate.lua").read_text(encoding="utf-8-sig"),
                "budsUI-0.7.1", lua.globals().Engine)
    lua.execute("Fire('PLAYER_LOGIN')")
    # A parent with GetAlpha so AdjustNameLevel's GetAlpha()==1 branch is safe.
    lua.execute("Test.plateParent = CreateFrame('Frame')")
    return lua


def make_plate(lua, name):
    lua.globals().Test.plateName = name
    lua.execute(PLATE)


class NameplateCastbarTests(unittest.TestCase):
    def setUp(self):
        self.lua = boot()
        # Clear state between scenarios.
        self.lua.execute("Test.unitNames, Test.unitGUIDs, Test.casting, Test.channeling = nil, nil, nil, nil")

    def test_unresolved_plate_bar_is_left_to_the_client(self):
        # A totem or a non-target mob casting: the plate has no resolvable unit,
        # so the pass must not judge the cast and must not blink the bar.
        make_plate(self.lua, "Searing Totem")
        self.assertEqual(self.lua.execute("return Test.plate.cb.shown"), True)
        self.lua.execute(TICK)
        self.lua.execute("Test.now = 101.5")
        self.lua.execute(TICK)
        self.assertEqual(self.lua.execute("return Test.plate.cb.shown"), True)

    def test_recent_bar_with_no_live_cast_is_kept(self):
        # A player cast just ended: the client hides bar+icon on its own; the
        # pass must not yank the bar the moment the cast drops from UnitCastingInfo.
        make_plate(self.lua, "Shammy")
        self.assertEqual(self.lua.execute("return Test.plate.cb.shown"), True)
        self.lua.execute(TICK)
        self.assertEqual(self.lua.execute("return Test.plate.cb.shown"), True)
        self.assertEqual(self.lua.execute("return Test.plate.cb.icon.shown"), True)
        self.lua.execute(TICK)
        self.assertEqual(self.lua.execute("return Test.plate.cb.shown"), True)

    def test_stale_bar_on_resolved_unit_is_hidden_after_grace(self):
        # The plate still resolves to a unit that is not casting: the bar is
        # stale (the client missed the stop) and gets hidden.
        make_plate(self.lua, "Shammy")
        self.lua.execute("Test.unitNames = { target = 'Shammy' }")
        self.lua.execute("Test.unitGUIDs = { target = '0xF13000000010E259' }")
        self.lua.execute("Test.plate.guid = '0xF13000000010E259'")
        self.lua.execute(TICK)
        self.assertEqual(self.lua.execute("return Test.plate.cb.shown"), True)
        self.lua.execute("Test.now = 101.5")
        self.lua.execute(TICK)
        self.assertEqual(self.lua.execute("return Test.plate.cb.shown"), False)
        self.assertEqual(self.lua.execute("return Test.plate.cb.icon.shown"), False)

    def test_live_cast_on_resolved_unit_keeps_bar(self):
        make_plate(self.lua, "Shammy")
        self.lua.execute("Test.unitNames = { target = 'Shammy' }")
        self.lua.execute("Test.unitGUIDs = { target = '0xF13000000010E259' }")
        self.lua.execute("Test.plate.guid = '0xF13000000010E259'")
        self.lua.execute(
            "Test.casting = { target = { name = 'Searing Totem', texture = 'Icon 3599', start = 100000, finish = 2500 } }")
        self.lua.execute(TICK)
        self.assertEqual(self.lua.execute("return Test.plate.cb.shown"), True)
        self.assertEqual(self.lua.execute("return Test.plate.cb.name.text"), "Searing Totem")

    def test_cast_icon_is_own_texture_and_blizzard_icon_is_parked(self):
        make_plate(self.lua, "Shammy")
        self.lua.execute(TICK)
        state = self.lua.execute("""
            local cb = Test.plate.cb
            local stock = cb.blizzardIcon
            return cb.icon ~= stock, stock:GetParent() ~= Test.plate,
                stock:GetParent():IsShown(), cb.icon:GetParent() == cb,
                cb.icon:GetDrawLayer(), cb.iconBorder:GetDrawLayer(),
                cb.iconBorder:GetParent() == cb,
                cb.iconBorder.allPoints == cb.icon,
                cb.iconBorder:GetTexture()
        """)
        self.assertTrue(state[0])
        self.assertTrue(state[1])
        self.assertFalse(state[2])
        self.assertTrue(state[3])
        self.assertEqual(state[4], "BORDER")
        self.assertEqual(state[5], "ARTWORK")
        self.assertTrue(state[6])
        self.assertTrue(state[7])
        self.assertIn("CastIconBorder.tga", state[8])

    def test_custom_cast_icon_mirrors_blizzard_texture_and_keeps_position(self):
        make_plate(self.lua, "Shammy")
        self.lua.execute(TICK)
        self.lua.execute("""
            Test.plate.cb.blizzardIcon:SetTexture("Icon 3599")
            Test.plate.cb.blizzardIcon:ClearAllPoints()
            Test.plate.cb.blizzardIcon:SetPoint("LEFT", 111, 222)
            Test.plate.cb.scripts.OnUpdate(Test.plate.cb, 0.1)
        """)
        self.assertEqual(self.lua.execute("return Test.plate.cb.icon:GetTexture()"), "Icon 3599")
        anchor = self.lua.eval("""(function()
            local point, relative, relativePoint, x, y = Test.plate.cb.icon:GetPoint(1)
            return { point = point, holder = relative == Test.plate.cb.castHolder,
                relativePoint = relativePoint, x = x, y = y }
        end)()""")
        self.assertEqual(anchor.point, "RIGHT")
        self.assertTrue(anchor.holder)
        self.assertEqual(anchor.relativePoint, "LEFT")
        self.assertEqual(anchor.x, -2)
        self.assertEqual(anchor.y, 0)

    def test_custom_cast_icon_uses_unit_cast_texture(self):
        make_plate(self.lua, "Shammy")
        self.lua.execute("Test.unitNames = { target = 'Shammy' }")
        self.lua.execute("Test.unitGUIDs = { target = '0xF13000000010E259' }")
        self.lua.execute("Test.plate.guid = '0xF13000000010E259'")
        self.lua.execute(
            "Test.casting = { target = { name = 'Fireball', texture = 'Icon 133', start = 100000, finish = 2500 } }")
        self.lua.execute(TICK)
        self.assertEqual(self.lua.execute("return Test.plate.cb.icon:GetTexture()"), "Icon 133")

    def test_live_channel_on_resolved_unit_keeps_bar(self):
        make_plate(self.lua, "Enemy")
        self.lua.execute("Test.unitNames = { target = 'Enemy' }")
        self.lua.execute("Test.unitGUIDs = { target = '0xF13000000010E259' }")
        self.lua.execute("Test.plate.guid = '0xF13000000010E259'")
        self.lua.execute(
            "Test.channeling = { target = { name = 'Mind Flay', texture = 'Icon 15407', start = 100000, finish = 3000 } }")
        self.lua.execute(TICK)
        self.assertEqual(self.lua.execute("return Test.plate.cb.shown"), True)
        self.assertEqual(self.lua.execute("return Test.plate.cb.isChannel"), True)


if __name__ == "__main__":
    unittest.main()
