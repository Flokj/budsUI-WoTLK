"""Pet bar layout and hide toggle apply live."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = """
C.ActionBar = {
	Enable = true, PetBarHide = false, PetBarHorizontal = true, PetBarScale = 0.7,
	ButtonSize = 32, ButtonSpace = 4,
}
PetActionBarFrame = CreateFrame("Frame", "PetActionBarFrame", UIParent)
CreateFrame("Frame", "PetActionBarAnchor", UIParent)
for i = 1, 10 do
	CreateFrame("Button", "PetActionButton" .. i, UIParent)
end
Test.drivers = {}
RegisterStateDriver = function(frame, key, condition)
	Test.drivers[frame:GetName()] = condition
end
UnregisterStateDriver = function(frame, key)
	Test.drivers[frame:GetName()] = nil
end
InCombatLockdown = function() return Test.inCombat == true end
PetHasActionBar = function() return Test.hasPet ~= false end
PetActionBar_Update = function() end
PetActionBar_UpdateCooldowns = function() end
hooksecurefunc = function() end
K.StylePet = function()
	Test.stylePet = (Test.stylePet or 0) + 1
	for i = 1, 10 do
		local button = _G["PetActionButton" .. i]
		button:SetSize(C.ActionBar.ButtonSize, C.ActionBar.ButtonSize)
	end
end
local F = getmetatable(UIParent).__index
function F:SetScale(value) self.scale = value end
function F:GetScale() return self.scale or 1 end
K.PetBarUpdate = function() Test.petUpdates = (Test.petUpdates or 0) + 1 end
"""


class PetBarRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        code = (ROOT / "budsUI/Modules/ActionBars/PetBar.lua").read_text(encoding="utf-8-sig")
        self.lua.execute(code, "budsUI-0.7.1", self.lua.globals().Engine)
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)


class PetBarTests(unittest.TestCase):
    def test_initial_orientation_and_scale(self):
        rt = PetBarRuntime()
        self.assertTrue(rt.scalar("return PetHolder:IsShown()"))
        self.assertEqual(rt.scalar("return PetActionButton1:GetParent() == PetHolder"), True)
        self.assertEqual(rt.scalar("return PetActionButton1:GetWidth()"), 32)
        self.assertEqual(rt.scalar("return PetActionButton1:GetScale()"), 0.7)
        self.assertEqual(rt.scalar("return PetActionButton2.points[1][1]"), "LEFT")
        self.assertEqual(rt.scalar("return PetActionButton2.points[1][4]"), 4)

    def test_live_orientation_scale_and_hide(self):
        rt = PetBarRuntime()
        rt.lua.execute("""
            C.ActionBar.PetBarHorizontal = false
            C.ActionBar.PetBarScale = 0.8
            K.ActionBarLayoutPet(true)
        """)
        self.assertEqual(rt.scalar("return PetActionButton2.points[1][1]"), "TOP")
        self.assertEqual(rt.scalar("return PetActionButton2.points[1][5]"), -4)
        self.assertEqual(rt.scalar("return PetActionButton1:GetScale()"), 0.8)
        rt.lua.execute("C.ActionBar.PetBarHide = true; K.ActionBarLayoutPet(true)")
        self.assertFalse(rt.scalar("return PetHolder:IsShown()"))
        self.assertEqual(rt.scalar("return Test.drivers.PetHolder"), None)
        rt.lua.execute("C.ActionBar.PetBarHide = false; K.ActionBarLayoutPet(true)")
        self.assertTrue(rt.scalar("return PetHolder:IsShown()"))
        self.assertIsNotNone(rt.scalar("return Test.drivers.PetHolder"))


if __name__ == "__main__":
    unittest.main()
