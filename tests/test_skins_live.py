"""Skins live handler wiring and combat deferral."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]


class SkinsLiveRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute("""
            C.Skins = { DBM = false, Skada = false, Recount = false, WeakAuras = false,
                Spy = false, CLCRet = false, CharacterStats = false, ChatBubble = false,
                MinimapButtons = false, WorldMap = false, WorldMapScale = 0.8, WorldMapScaleMini = 1.0 }
            K.Scheduler = { After = function(delay, callback)
                Test.timers = Test.timers or {}
                Test.timers[#Test.timers + 1] = callback
            end }
            InCombatLockdown = function() return Test.inCombat == true end
            Test.calls = {}
            local function rec(name)
                return function(...)
                    Test.calls[name] = (Test.calls[name] or 0) + 1
                    Test.calls[name .. "Arg"] = ...
                end
            end
            K.CharacterStats_Apply = rec("CharacterStats")
            K.WorldMap_Apply = rec("WorldMap")
            K.WorldMap_ApplyScale = rec("WorldMapScale")
            K.MinimapButtons_Apply = rec("MinimapButtons")
            K.BubbleRelayout = rec("BubbleRelayout")
            K.SkinsDBM_Apply = rec("DBM")
            K.SkinsRecount_Apply = rec("Recount")
            K.SkinsSkada_Apply = rec("Skada")
            K.SkinsWeakAuras_Apply = rec("WeakAuras")
            K.SkinsSpy_Apply = rec("Spy")
            K.SkinsCLCRet_Apply = rec("CLCRet")
            function runTimers()
                local list = Test.timers or {}
                Test.timers = {}
                for i = 1, #list do list[i]() end
            end
        """)
        code = (ROOT / "budsUI/Core/ConfigLive.lua").read_text(encoding="utf-8-sig")
        self.lua.execute(code, "budsUI", self.lua.globals().Engine)
        code = (ROOT / "budsUI/Modules/Skins/Live.lua").read_text(encoding="utf-8-sig")
        self.lua.execute(code, "budsUI", self.lua.globals().Engine)

    def scalar(self, code):
        return self.lua.execute(code)


class SkinsLiveTests(unittest.TestCase):
    def test_enabling_skin_applies_live(self):
        rt = SkinsLiveRuntime()
        rt.scalar("C.Skins.WorldMap = true; C.Skins.CharacterStats = true")
        rt.scalar("K.NotifyConfigChange('Skins', 'WorldMap'); runTimers()")
        self.assertEqual(rt.scalar("return Test.calls.WorldMap"), 1)
        self.assertEqual(rt.scalar("return Test.calls.WorldMapArg"), True)
        self.assertEqual(rt.scalar("return Test.calls.CharacterStats"), 1)
        self.assertEqual(rt.scalar("return Test.calls.CharacterStatsArg"), True)
        self.assertEqual(rt.scalar("return Test.calls.WorldMapScale"), 1)
        self.assertEqual(rt.scalar("return Test.calls.BubbleRelayout"), 1)

    def test_changes_defer_in_combat_until_regen(self):
        rt = SkinsLiveRuntime()
        rt.scalar("Test.inCombat = true; C.Skins.MinimapButtons = true")
        rt.scalar("K.NotifyConfigChange('Skins', 'MinimapButtons'); runTimers()")
        self.assertEqual(rt.scalar("return Test.calls.MinimapButtons or 0"), 0)
        rt.scalar("Test.inCombat = false; Fire('PLAYER_REGEN_ENABLED')")
        self.assertEqual(rt.scalar("return Test.calls.MinimapButtons"), 1)


if __name__ == "__main__":
    unittest.main()
