"""Cooldown text size: action bars and auras are configurable separately.

Buffs/BuffFrame marks its cooldown frames with isAuraCooldown, so the shared
tullaCC-style renderer picks C.Cooldown.AuraFontSize for them and
C.Cooldown.FontSize for everything else (action bars, paperdoll slots, bags).
"""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
C.Cooldown = { Enable = true, FontSize = 17, AuraFontSize = 25, Threshold = 3 }
IsAddOnLoaded = function() return false end
function hooksecurefunc(tbl, key, fn)
    local orig = tbl[key]
    tbl[key] = function(...) orig(...) fn(...) end
end
getmetatable(UIParent).__index.SetCooldown = function() end
ActionButton1Cooldown = CreateFrame("Cooldown", "ActionButton1Cooldown", UIParent)
K.TimeColors = { "|cffff0000", "|cffffff00", "|cffffffff" }
K.TimeFormats = { { 1, "%.1f" }, { 1, "%d" }, { 60, "%dm" } }
K.GetTimeInfo = function(value) return value, 2, 0 end
"""


class CooldownRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        self.lua.execute((ROOT / "budsUI/Modules/ActionBars/Cooldowns.lua").read_text(encoding="utf-8-sig"),
                         "budsUI-0.7.1", self.lua.eval("Engine"))

    def cooldown(self, name, size=36, aura=False):
        self.lua.execute("""
            Test.%s = CreateFrame("Cooldown", %r, UIParent)
            Test.%s:SetSize(%d, %d)
            Test.%s.isAuraCooldown = %s
        """ % (name, "Test" + name, name, size, size, name, "true" if aura else "nil"))
        return self.lua.eval("Test." + name)

    def start(self, name, duration=30):
        self.lua.execute("Test.%s:SetCooldown(GetTime(), %d)" % (name, duration))

    def font_size(self, name):
        return self.lua.eval("Test.%s.timer.text.font[2]" % name)

    def run(self, code):
        self.lua.execute(code)


class CooldownTextSizeTests(unittest.TestCase):
    def test_action_bar_and_aura_sizes_are_independent(self):
        rt = CooldownRuntime()
        rt.cooldown("cd")
        rt.cooldown("aura", aura=True)
        rt.start("cd")
        rt.start("aura")
        self.assertEqual(rt.font_size("cd"), 17)
        self.assertEqual(rt.font_size("aura"), 25)

    def test_size_follows_the_icon_size(self):
        rt = CooldownRuntime()
        rt.cooldown("cd", size=18)  # half of the 36px reference icon
        rt.start("cd")
        self.assertEqual(rt.font_size("cd"), 8.5)

    def test_config_change_refreshes_live(self):
        rt = CooldownRuntime()
        rt.cooldown("cd")
        rt.cooldown("aura", aura=True)
        rt.start("cd")
        rt.start("aura")
        rt.run("C.Cooldown.AuraFontSize = 30; K.CooldownText_Refresh()")
        self.assertEqual(rt.font_size("aura"), 30)
        self.assertEqual(rt.font_size("cd"), 17)
        rt.run("C.Cooldown.FontSize = 22; K.CooldownText_Refresh()")
        self.assertEqual(rt.font_size("cd"), 22)

    def test_size_override_wins(self):
        rt = CooldownRuntime()
        rt.cooldown("aura", aura=True)
        rt.run("Test.aura.SizeOverride = 12")
        rt.start("aura")
        self.assertEqual(rt.font_size("aura"), 12)

    def test_enable_toggles_live(self):
        rt = CooldownRuntime()
        rt.run("C.Cooldown.Enable = false")
        rt.cooldown("cd")
        rt.start("cd")
        self.assertFalse(rt.lua.eval("Test.cd.timer:IsShown()"))
        rt.run("C.Cooldown.Enable = true; K.CooldownText_Refresh()")
        self.assertTrue(rt.lua.eval("Test.cd.timer:IsShown()"))
        self.assertEqual(rt.font_size("cd"), 17)
        rt.run("C.Cooldown.Enable = false; K.CooldownText_Refresh()")
        self.assertFalse(rt.lua.eval("Test.cd.timer:IsShown()"))


if __name__ == "__main__":
    unittest.main()
