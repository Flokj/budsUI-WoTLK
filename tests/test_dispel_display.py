"""Dispel display: live config, on-screen feed and test mode."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = """
Test.combat = false
Test.loggedIn = false
Test.now = 100
COMBATLOG_OBJECT_AFFILIATION_MINE = 1
GetSpellInfo = function(id) return "Spell " .. id, nil, "Icon " .. id end
UnitGUID = function(unit)
    if unit == "player" then return "Player-1" end
    if unit == "pet" then return "Pet-1" end
end
UnitName = function(unit) return unit == "player" and "Player" or nil end
K.Print = function(...) Test.messages[#Test.messages + 1] = table.concat({ ... }, " ") end
K.CreateMover = function(frame, key, label, point, width, height)
    local mover = CreateFrame("Frame", "budsUI_Mover_" .. key, UIParent)
    mover:SetSize(width, height)
    frame.budsUI_Mover = mover
    return mover
end
L_DISPEL_TEST_ON = "on"
L_DISPEL_TEST_OFF = "off"
L_DISPEL_REMOVED = "Removed"
L_DISPEL_FAILED = "FAILED"
L_DISPEL_INTERRUPTED = "Interrupted"
K.Scheduler = { After = function(delay, callback)
    Test.timers = Test.timers or {}
    Test.timers[#Test.timers + 1] = callback
end }
function runTimers()
    local list = Test.timers or {}
    Test.timers = {}
    for i = 1, #list do list[i]() end
end
"""


def load(lua, directory, files, namespace):
    for name in files:
        path = ROOT / directory / name
        lua.execute(path.read_text(encoding="utf-8-sig"), directory, namespace)


class DispelDisplayTests(unittest.TestCase):
    def boot(self):
        lua: Any = LuaRuntime(unpack_returned_tuples=True)
        load(lua, "tests", ("wow_stub.lua", "config_stub.lua"), None)
        lua.execute(PRELUDE)
        engine = lua.globals().Engine
        lua.execute("budsUIData = nil")
        load(lua, "budsUI",
             ("Config/Settings.lua", "Config/Positions.lua", "Modules/Profiles/Core.lua",
              "Core/ConfigLive.lua"), engine)
        load(lua, "budsUI", ("Modules/Misc/Dispel.lua",), engine)
        lua.execute("budsUIData = { ActiveProfiles = { ['Realm-Player'] = 'Default' }, Profiles = { Default = {} } }")
        lua.execute("Test.loggedIn = true; Fire('ADDON_LOADED', 'budsUI'); Fire('PLAYER_LOGIN')")
        return lua

    def enable(self, lua):
        lua.execute("C.Dispel.Enable = true; K.NotifyConfigChange('Dispel', 'Enable'); runTimers()")
        return lua.globals().budsUIDispelDisplay

    def fire_dispel(self, lua, subevent="SPELL_DISPEL", extra=118, extra_name="Polymorph", source="Player-1"):
        lua.execute("""
            Fire('COMBAT_LOG_EVENT_UNFILTERED', Test.now, %r,
                %r, 'Player', 1, 'Target-1', 'Healer-Realm', 64,
                527, 'Dispel', 1, %d, %r, 2, 'Magic')
        """ % (subevent, source, extra, extra_name))

    def test_enable_and_disable_live(self):
        lua = self.boot()
        holder = lua.eval("budsUIDispelDisplay")
        self.assertIsNotNone(holder)
        self.assertTrue(holder.IsShown(holder))
        lua.execute("C.Dispel.Enable = false; K.NotifyConfigChange('Dispel', 'Enable'); runTimers()")
        self.assertFalse(holder.IsShown(holder))
        lua.execute("C.Dispel.Enable = true; K.NotifyConfigChange('Dispel', 'Enable'); runTimers()")
        self.assertTrue(holder.IsShown(holder))

    def test_live_layout_options_resize_holder_and_mover(self):
        lua = self.boot()
        holder = self.enable(lua)
        lua.execute("C.Dispel.Width = 200; C.Dispel.FontSize = 12; C.Dispel.MaxLines = 2")
        lua.execute("K.NotifyConfigChange('Dispel', 'Width'); runTimers()")
        self.assertEqual(lua.eval("budsUIDispelDisplay:GetWidth()"), 200)
        self.assertEqual(lua.eval("budsUIDispelDisplay:GetHeight()"), 60)
        self.assertEqual(lua.eval("budsUIDispelDisplay.budsUI_Mover:GetWidth()"), 200)

    def test_dispel_message_shows_and_expires(self):
        lua = self.boot()
        self.enable(lua)
        self.fire_dispel(lua)
        state = lua.eval("""(function()
            local holder = budsUIDispelDisplay
            local row = holder.rows[1]
            local icon = row and row.icon
            return row and row.text, row and row.shown, holder.shown,
                icon and icon.shown, icon and icon.texture, icon and icon.width,
                icon and icon.points[1] and icon.points[1][1]
        end)()""")
        self.assertEqual(state[0], "Removed")
        self.assertTrue(state[1])
        self.assertTrue(state[2])
        self.assertTrue(state[3])
        self.assertEqual(state[4], "Icon 118")
        self.assertEqual(state[5], 26)
        self.assertEqual(state[6], "RIGHT")
        lua.execute("Test.now = 103; local h = budsUIDispelDisplay; h.scripts.OnUpdate(h, 1)")
        self.assertFalse(lua.eval("budsUIDispelDisplay.rows[1].shown"))

    def test_filters_and_interrupt_message(self):
        lua = self.boot()
        self.enable(lua)
        self.fire_dispel(lua, "SPELL_DISPEL_FAILED")
        self.assertFalse(lua.eval("budsUIDispelDisplay.rows[1].shown"))
        lua.execute("C.Dispel.ShowInterrupts = true; K.NotifyConfigChange('Dispel', 'ShowInterrupts'); runTimers()")
        self.fire_dispel(lua, "SPELL_INTERRUPT", 2139, "Counterspell", "Pet-1")
        text = lua.eval("budsUIDispelDisplay.rows[1].text")
        icon = lua.eval("budsUIDispelDisplay.rows[1].icon.texture")
        self.assertEqual(text, "Interrupted")
        self.assertEqual(icon, "Icon 2139")

    def test_default_dispel_mover_width_and_position(self):
        lua = self.boot()
        self.enable(lua)
        self.assertEqual(lua.eval("C.Dispel.Width"), 170)
        self.assertEqual(lua.eval("C.Dispel.IconSize"), 26)
        self.assertEqual(lua.eval("C.Dispel.FontSize"), 18)
        self.assertFalse(lua.eval("C.Dispel.ShowFailed"))
        self.assertFalse(lua.eval("C.Dispel.ShowInterrupts"))
        self.assertEqual(lua.eval("budsUIDispelDisplay:GetWidth()"), 170)

    def test_icon_size_and_side_apply_live(self):
        lua = self.boot()
        self.enable(lua)
        lua.execute("C.Dispel.IconSize = 30; C.Dispel.IconSide = 'right'; C.Dispel.IconGap = 10; C.Dispel.LineSpacing = 8")
        lua.execute("K.NotifyConfigChange('Dispel', 'IconSize'); runTimers()")
        self.fire_dispel(lua)
        state = lua.eval("""(function()
            local row = budsUIDispelDisplay.rows[1]
            local icon = row.icon
            local p = icon.points[1]
            return row.text, icon.width, p[1], p[4],
                budsUIDispelDisplay:GetHeight()
        end)()""")
        self.assertEqual(state[0], "Removed")
        self.assertEqual(state[1], 30)
        self.assertEqual(state[2], "LEFT")
        self.assertEqual(state[3], 10)
        self.assertEqual(state[4], (30 + 8) * 3)

    def test_test_mode_uses_samples_and_stops(self):
        lua = self.boot()
        self.enable(lua)
        lua.execute("C.Dispel.ShowFailed = true; C.Dispel.ShowInterrupts = true; K.Dispel_ApplyConfig()")
        lua.execute("K.Dispel_ToggleTest(); local h = budsUIDispelDisplay; h.scripts.OnUpdate(h, 0.6)")
        state = lua.eval("""(function()
            local holder = budsUIDispelDisplay
            local n = 0
            for _, row in ipairs(holder.rows) do
                if row.shown then n = n + 1 end
            end
            return n, holder.shown
        end)()""")
        self.assertEqual(state[0], 3)
        self.assertTrue(state[1])
        self.assertTrue(lua.eval("Test.messages[#Test.messages] == 'on'"))
        lua.execute("K.Dispel_ToggleTest()")
        self.assertIsNone(lua.eval("budsUIDispelDisplay.scripts.OnUpdate"))


if __name__ == "__main__":
    unittest.main()
