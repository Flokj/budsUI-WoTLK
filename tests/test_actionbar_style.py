"""ActionBar style live toggles: hotkeys, macro names and button sizes."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = """
C.ActionBar = {
	Enable = true, ButtonSize = 32, ButtonSpace = 4, Hotkey = true, Macro = true, EquipBorder = true,
}
C.Media.Font_Size = 12
C.Media.Border_Color = { 0.5, 0.5, 0.5, 1 }
K.Noop = function() end
K.TexCoords = { 0.08, 0.92, 0.08, 0.92 }
NUM_PET_ACTION_SLOTS = 10
NUM_SHAPESHIFT_SLOTS = 10

local F = getmetatable(UIParent).__index
function F:SetNormalTexture() end
function F:GetNormalTexture()
	self.normalTexture = self.normalTexture or CreateFrame("Frame", nil, self)
	return self.normalTexture
end
function F:CreateBackdrop()
	self.backdrop = {
		SetOutside = function() end,
		SetBackdropBorderColor = function() end,
	}
end
function F:CreateBlizzShadow() end
function F:Kill() self:Hide() end
function F:SetInside() end
function F:SetOutside() end
function F:StyleButton() end
function F:GetAttribute(k) return self.attributes and self.attributes[k] end
function F:SetAttribute(k, v)
	self.attributes = self.attributes or {}
	self.attributes[k] = v
end
ActionButton_Update = function() end
ActionButton_UpdateHotkeys = function(button)
	Test.hotkeyUpdates = (Test.hotkeyUpdates or 0) + 1
	local hotkey = _G[button:GetName().."HotKey"]
	if hotkey then hotkey:SetText("Q"); hotkey:Show() end
end
RANGE_INDICATOR = "?"
for _, name in ipairs({
	"KEY_MOUSEWHEELDOWN", "KEY_MOUSEWHEELUP", "KEY_BUTTON3", "KEY_BUTTON4", "KEY_BUTTON5",
	"KEY_NUMPAD0", "KEY_NUMPAD1", "KEY_NUMPAD2", "KEY_NUMPAD3", "KEY_NUMPAD4", "KEY_NUMPAD5",
	"KEY_NUMPAD6", "KEY_NUMPAD7", "KEY_NUMPAD8", "KEY_NUMPAD9", "KEY_NUMPADDECIMAL",
	"KEY_NUMPADDIVIDE", "KEY_NUMPADMINUS", "KEY_NUMPADMULTIPLY", "KEY_NUMPADPLUS",
	"KEY_PAGEUP", "KEY_PAGEDOWN", "KEY_SPACE", "KEY_INSERT", "KEY_HOME", "KEY_DELETE", "KEY_INSERT_MAC",
}) do _G[name] = name end
InCombatLockdown = function() return false end

local function addChildren(name)
	local button = CreateFrame("Button", name, UIParent)
	for _, child in ipairs({ "Icon", "Count", "Flash", "HotKey", "Border", "Name",
		"NormalTexture", "FloatingBG", "Cooldown", "NormalTexture2", "AutoCastable", "Shine" }) do
		CreateFrame("Frame", name .. child, button)
	end
	return button
end

for _, base in ipairs({ "ActionButton", "BonusActionButton", "MultiBarBottomLeftButton",
	"MultiBarBottomRightButton", "MultiBarLeftButton", "MultiBarRightButton" }) do
	for i = 1, 12 do
		addChildren(base .. i)
	end
end
for i = 1, 10 do
	addChildren("ShapeshiftButton" .. i)
	addChildren("PetActionButton" .. i)
end
"""


class StyleRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        code = (ROOT / "budsUI/Modules/ActionBars/Style.lua").read_text(encoding="utf-8-sig")
        self.lua.execute(code, "budsUI-0.7.1", self.lua.globals().Engine)
        self.lua.execute("K.ActionBarRestyle()")

    def scalar(self, code):
        return self.lua.execute(code)


class ActionBarStyleTests(unittest.TestCase):
    def test_hotkey_toggles_live(self):
        rt = StyleRuntime()
        self.assertTrue(rt.scalar("return ActionButton1HotKey:IsShown()"))
        self.assertIsNotNone(rt.scalar("return ActionButton1HotKey.font"))
        rt.scalar("C.ActionBar.Hotkey = false; K.ActionBarRestyle()")
        self.assertFalse(rt.scalar("return ActionButton1HotKey:IsShown()"))
        self.assertEqual(rt.scalar("return ActionButton1HotKey:GetText()"), "")
        rt.scalar("C.ActionBar.Hotkey = true; K.ActionBarRestyle(); K.ActionBarRelabel()")
        self.assertTrue(rt.scalar("return ActionButton1HotKey:IsShown()"))
        self.assertEqual(rt.scalar("return ActionButton1HotKey:GetText()"), "Q")
        self.assertIsNotNone(rt.scalar("return ActionButton1HotKey.font"))

    def test_macro_name_toggles_live(self):
        rt = StyleRuntime()
        self.assertTrue(rt.scalar("return ActionButton1Name:IsShown()"))
        rt.scalar("C.ActionBar.Macro = false; K.ActionBarRestyle()")
        self.assertFalse(rt.scalar("return ActionButton1Name:IsShown()"))
        self.assertEqual(rt.scalar("return ActionButton1Name:GetText()"), "")
        rt.scalar("C.ActionBar.Macro = true; K.ActionBarRestyle()")
        self.assertTrue(rt.scalar("return ActionButton1Name:IsShown()"))

    def test_button_size_updates_all_bars_live(self):
        rt = StyleRuntime()
        rt.scalar("C.ActionBar.ButtonSize = 44; K.ActionBarRestyle()")
        self.assertEqual(rt.scalar("return ActionButton1:GetWidth()"), 44)
        self.assertEqual(rt.scalar("return ShapeshiftButton1:GetWidth()"), 44)
        self.assertEqual(rt.scalar("return PetActionButton1:GetWidth()"), 44)
        self.assertEqual(rt.scalar("return PetActionButton1AutoCastable:GetWidth()"), 78)
        self.assertEqual(rt.scalar("return PetActionButton1Cooldown:GetWidth()"), 42)


if __name__ == "__main__":
    unittest.main()
