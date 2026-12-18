"""Threat meter can be enabled and disabled live from config."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = """
Test.combat = false
Test.loggedIn = false
CUSTOM_CLASS_COLORS = { MAGE = { r = 0.2, g = 0.4, b = 0.8 } }
RAID_CLASS_COLORS = CUSTOM_CLASS_COLORS
UnitDetailedThreatSituation = function() return 0, 0, 100 end
UnitIsVisible = function() return true end
UnitIsDead = function() return false end
UnitIsPlayer = function() return false end
UnitCanAttack = function() return true end
UnitName = function() return "Mob" end
GetNumRaidMembers = function() return 0 end
GetNumPartyMembers = function() return 0 end
K.CreateBorder = function() end
UnitClass = function() return "Mage", "MAGE" end
RegisterStateDriver = function() end
K.Scheduler = { After = function(delay, callback)
    Test.timers = Test.timers or {}
    Test.timers[#Test.timers + 1] = callback
end }
function runTimers()
    local list = Test.timers or {}
    Test.timers = {}
    for i = 1, #list do list[i]() end
end
local FrameMT = getmetatable(UIParent).__index
function FrameMT:CreatePanel(_, w, h, ...)
    if w and h then self:SetSize(w, h) end
    if select("#", ...) >= 3 then self:SetPoint(...) end
end
"""


def load(lua, directory, files, namespace):
    for name in files:
        path = ROOT / directory / name
        lua.execute(path.read_text(encoding="utf-8-sig"), directory, namespace)


class ThreatMeterLiveTests(unittest.TestCase):
    def boot(self):
        lua: Any = LuaRuntime(unpack_returned_tuples=True)
        load(lua, "tests", ("wow_stub.lua", "config_stub.lua"), None)
        lua.execute(PRELUDE)
        engine = lua.globals().Engine
        lua.execute("budsUIData = nil")
        load(lua, "budsUI",
             ("Config/Settings.lua", "Config/Positions.lua", "Modules/Profiles/Core.lua",
              "Core/ConfigLive.lua"), engine)
        load(lua, "budsUI", ("Core/Panels.lua", "Modules/Misc/ThreatMeter.lua"), engine)
        lua.execute("budsUIData = { ActiveProfiles = { ['Realm-Player'] = 'Default' }, Profiles = { Default = {} } }")
        lua.execute("Test.loggedIn = true; Fire('ADDON_LOADED', 'budsUI'); Fire('PLAYER_LOGIN')")
        return lua

    def test_toggle_enables_and_disables_live(self):
        lua = self.boot()
        self.assertIsNone(lua.globals().budsUIThreatMeter)
        lua.execute("C.ThreatMeter.Enable = true; K.NotifyConfigChange('ThreatMeter', 'Enable'); runTimers()")
        holder = lua.globals().budsUIThreatMeter
        self.assertIsNotNone(holder)
        self.assertTrue(holder.IsShown(holder))
        lua.execute("C.ThreatMeter.Enable = false; K.NotifyConfigChange('ThreatMeter', 'Enable'); runTimers()")
        self.assertFalse(holder.IsShown(holder))
        lua.execute("C.ThreatMeter.Enable = true; K.NotifyConfigChange('ThreatMeter', 'Enable'); runTimers()")
        self.assertTrue(holder.IsShown(holder))


if __name__ == "__main__":
    unittest.main()
