"""ActionBar live configuration: layout, anchoring and combat deferral."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = """
C.Position = {
	BottomBars = { "BOTTOM", UIParent, "BOTTOM", 0, 40 },
	RightBars = { "RIGHT", UIParent, "RIGHT", -40, 0 },
	PetHorizontal = { "CENTER", UIParent, "CENTER", 0, 420 },
	StanceBar = { "BOTTOM", UIParent, "BOTTOM", 0, 100 },
	VehicleBar = { "TOPRIGHT", MultiBarRightButton12, "TOPLEFT", -6, 0 },
}
C.ActionBar = {
	Enable = true, BottomBars = 1, RightBars = 0, SplitBars = false,
	ButtonSize = 30, ButtonSpace = 4, PetBarHorizontal = true, PetBarScale = 0.7,
	PetBarHide = false, StanceBarHorizontal = true, StanceBarHide = false,
}
K.Scheduler = { After = function(delay, callback)
	Test.timers = Test.timers or {}
	Test.timers[#Test.timers + 1] = callback
end }
K.Noop = function() end
floor = math.floor

local F = getmetatable(UIParent).__index
function F:SetFrameRef() end
function F:Execute() end
NUM_ACTIONBAR_BUTTONS = 12
MainMenuBar_OnEvent = function() end
HasVehicleActionBar = function() return false end
HasOverrideActionBar = function() return false end
ActionButton_Update = function() end

function F:SetAttribute(k, v)
	self.attributes = self.attributes or {}
	self.attributes[k] = v
end
function F:GetAttribute(k) return self.attributes and self.attributes[k] end
function F:CreateBackdrop()
	self.backdrop = { SetOutside = function() end, SetBackdropBorderColor = function() end }
end
function F:StyleButton() end
function F:SetNormalTexture() end
function F:GetNormalTexture()
	self.normalTexture = self.normalTexture or CreateFrame("Frame", nil, self)
	return self.normalTexture
end
format = string.format
SetActionBarToggles = function() end
SetCVar = function(k, v) Test.cvars = Test.cvars or {}; Test.cvars[k] = tostring(v) end
ActionButton_ShowGrid = function(button)
	Test.gridShows = (Test.gridShows or 0) + 1
	local n = tonumber(button:GetAttribute("showgrid") or 0)
	button:SetAttribute("showgrid", n + 1)
end
ActionButton_HideGrid = function(button)
	Test.gridHides = (Test.gridHides or 0) + 1
	local n = tonumber(button:GetAttribute("showgrid") or 0)
	if n > 0 then button:SetAttribute("showgrid", n - 1) end
end
VehicleExit = function() end
HasAction = function() return false end

function F:CreatePanel(kind, w, h, ...)
	self.panel = { kind, w, h, ... }
	self.width, self.height = w, h
end

InCombatLockdown = function() return Test.inCombat == true end
RegisterStateDriver = function() end
UnregisterStateDriver = function() end

local bases = {
	"ActionButton", "BonusActionButton", "MultiBarBottomLeftButton",
	"MultiBarBottomRightButton", "MultiBarLeftButton", "MultiBarRightButton",
}
for _, base in ipairs(bases) do
	for i = 1, 12 do
		CreateFrame("Button", base .. i, UIParent)
	end
end
CreateFrame("Frame", "PetActionBarFrame", UIParent)
for _, name in ipairs({ "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft", "MultiBarRight" }) do
	CreateFrame("Frame", name, UIParent)
end
"""


class ActionBarLiveRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        self.load("budsUI/Core/ConfigLive.lua")
        self.load("budsUI/Core/Panels.lua")
        for name in ("Bar1", "Bar2", "Bar3", "Bar4", "Bar5", "Others", "Live"):
            self.load("budsUI/Modules/ActionBars/%s.lua" % name)
        self.lua.execute("Fire('PLAYER_LOGIN'); Fire('PLAYER_ENTERING_WORLD')")

    def load(self, path):
        code = (ROOT / path).read_text(encoding="utf-8-sig")
        self.lua.execute(code, "budsUI-0.7.1", self.lua.globals().Engine)

    def scalar(self, code):
        return self.lua.execute(code)

    def notify(self, option):
        self.lua.execute(
            "K.NotifyConfigChange('ActionBar', %r); "
            "if Test.timers then Test.timers[#Test.timers]() end" % option)


class ActionBarLiveTests(unittest.TestCase):
    def test_initial_layout_uses_profile_values(self):
        rt = ActionBarLiveRuntime()
        self.assertEqual(rt.scalar("return ActionBarAnchor:GetWidth()"), 404)
        self.assertEqual(rt.scalar("return ActionBarAnchor:GetHeight()"), 30)
        self.assertEqual(rt.scalar("return ActionButton1:GetWidth()"), 30)
        self.assertFalse(rt.scalar("return Bar2Holder:IsShown()"))
        self.assertFalse(rt.scalar("return Bar3Holder:IsShown()"))
        self.assertFalse(rt.scalar("return Bar4Holder:IsShown()"))
        self.assertFalse(rt.scalar("return Bar5Holder:IsShown()"))

    def test_button_size_and_space_apply_live(self):
        rt = ActionBarLiveRuntime()
        rt.lua.execute("""
            C.ActionBar.ButtonSize = 40
            C.ActionBar.ButtonSpace = 6
            C.ActionBar.BottomBars = 3
            C.ActionBar.SplitBars = true
        """)
        rt.notify("ButtonSize")
        rt.notify("ButtonSpace")
        rt.notify("BottomBars")
        rt.notify("SplitBars")
        self.assertEqual(rt.scalar("return ActionButton1:GetWidth()"), 40)
        self.assertEqual(rt.scalar("return ActionButton2:GetWidth()"), 40)
        self.assertEqual(rt.scalar("return ActionBarAnchor:GetWidth()"), 40 * 12 + 6 * 11)
        self.assertEqual(rt.scalar("return ActionBarAnchor:GetHeight()"), 2 * 40 + 6)
        self.assertEqual(rt.scalar("return SplitBarLeft:GetWidth()"), 3 * 40 + 2 * 6)
        self.assertTrue(rt.scalar("return SplitBarLeft:IsShown()"))
        self.assertTrue(rt.scalar("return SplitBarRight:IsShown()"))
        self.assertTrue(rt.scalar("return Bar2Holder:IsShown()"))
        self.assertTrue(rt.scalar("return Bar5Holder:IsShown()"))
        self.assertTrue(rt.scalar("return Bar5Holder.allPoints == SplitBarLeft"))
        self.assertEqual(rt.scalar("return MultiBarBottomRightButton1:GetWidth()"), 40)

    def test_right_bars_cap_at_two_and_bars_show_live(self):
        rt = ActionBarLiveRuntime()
        rt.lua.execute("""
            C.ActionBar.ButtonSize = 40
            C.ActionBar.ButtonSpace = 6
            C.ActionBar.RightBars = 3
        """)
        rt.notify("RightBars")
        self.assertTrue(rt.scalar("return RightActionBarAnchor == nil or not RightActionBarAnchor:IsShown()"))
        self.assertTrue(rt.scalar("return Bar3Holder:IsShown()"))
        self.assertTrue(rt.scalar("return Bar4Holder:IsShown()"))
        self.assertEqual(rt.scalar("return MultiBarLeftButton1:GetWidth()"), 40)
        self.assertFalse(rt.scalar("return Bar5Holder:IsShown()"))
        rt.lua.execute("C.ActionBar.BottomBars = 3; C.ActionBar.SplitBars = true")
        rt.notify("BottomBars")
        rt.notify("SplitBars")
        self.assertTrue(rt.scalar("return Bar5Holder:IsShown()"))
        self.assertTrue(rt.scalar("return Bar5Holder.allPoints == SplitBarLeft"))
        self.assertEqual(rt.scalar("return MultiBarBottomRightButton1.points[1][1]"), "TOPLEFT")
        self.assertTrue(rt.scalar("return MultiBarBottomRightButton1.points[1][2] == SplitBarLeft"))

    def test_changes_defer_in_combat_until_regen(self):
        rt = ActionBarLiveRuntime()
        rt.lua.execute("Test.inCombat = true; C.ActionBar.ButtonSize = 50")
        rt.notify("ButtonSize")
        self.assertEqual(rt.scalar("return ActionButton1:GetWidth()"), 30)
        self.assertEqual(rt.scalar("return ActionBarAnchor:GetWidth()"), 404)
        rt.lua.execute("Test.inCombat = false; Fire('PLAYER_REGEN_ENABLED')")
        self.assertEqual(rt.scalar("return ActionButton1:GetWidth()"), 50)
        self.assertEqual(rt.scalar("return ActionBarAnchor:GetWidth()"), 50 * 12 + 4 * 11)

    def test_show_grid_and_vehicle_size_apply_live(self):
        rt = ActionBarLiveRuntime()
        rt.lua.execute("C.ActionBar.ShowGrid = true; C.ActionBar.ButtonSize = 44")
        rt.notify("ShowGrid")
        self.assertEqual(rt.scalar("return Test.cvars.alwaysShowActionBars"), "1")
        self.assertGreater(rt.scalar("return ActionButton1:GetAttribute('showgrid')"), 0)
        self.assertGreater(rt.scalar("return Test.gridShows or 0"), 0)
        self.assertTrue(rt.scalar("return ActionButton1:IsShown()"))
        self.assertEqual(rt.scalar("return VehicleButton:GetWidth()"), 44)
        rt.lua.execute("C.ActionBar.ShowGrid = false")
        rt.notify("ShowGrid")
        self.assertEqual(rt.scalar("return Test.cvars.alwaysShowActionBars"), "0")
        self.assertEqual(rt.scalar("return ActionButton1:GetAttribute('showgrid')"), 0)
        self.assertGreater(rt.scalar("return Test.gridHides or 0"), 0)
        self.assertFalse(rt.scalar("return ActionButton1:IsShown()"))

    def test_master_enable_still_requires_reload(self):
        rt = ActionBarLiveRuntime()
        applied = rt.scalar("return K.NotifyConfigChange('ActionBar', 'Enable')")
        self.assertFalse(applied)


if __name__ == "__main__":
    unittest.main()
