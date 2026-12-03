"""TabBinder must never call SetBinding in combat (it is protected).

The module swaps Tab to TARGETNEARESTENEMYPLAYER inside PvP instances. A duel
event or a zone change that lands mid-combat used to run SetBinding, which is
protected: the call was blocked and tainted INTERFACE_ACTION_BLOCKED_SHOWN.
"""
import unittest
from pathlib import Path

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
Test.calls = {}
Test.saves = 0
Test.combat = false
function InCombatLockdown() return Test.combat end
function GetCurrentBindingSet() return 1 end
function GetBindingKey(action)
    if action == "TARGETNEARESTENEMY" then return "TAB" end
    return nil
end
function GetBindingAction() return "SOMETHINGELSE" end
function SetBinding(key, action)
    Test.calls[#Test.calls + 1] = key .. "=" .. action
    return 1
end
function SaveBindings() Test.saves = Test.saves + 1 end
function GetZonePVPInfo() return "combat" end
function IsInInstance() return true, "pvp" end
ERR_DUEL_REQUESTED = "ERR_DUEL_REQUESTED"
C.Automation = { TabBinder = true }
"""


def boot():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
    lua.execute(PRELUDE)
    lua.execute((ROOT / "budsUI/Modules/Automation/TabBinder.lua").read_text(encoding="utf-8-sig"),
                "budsUI-0.7.1", lua.eval("Engine"))
    return lua


class TabBinderCombatTests(unittest.TestCase):
    def setUp(self):
        self.lua = boot()

    def calls(self):
        return int(self.lua.eval("#Test.calls"))

    def test_zone_change_out_of_combat_rebinds_tab(self):
        self.lua.execute("Fire('ZONE_CHANGED_NEW_AREA')")
        self.assertEqual(self.calls(), 2)
        self.assertEqual(int(self.lua.eval("Test.saves")), 1)

    def test_zone_change_in_combat_is_deferred(self):
        self.lua.execute("Test.combat = true; Fire('ZONE_CHANGED_NEW_AREA')")
        self.assertEqual(self.calls(), 0)
        self.lua.execute("Test.combat = false; Fire('PLAYER_REGEN_ENABLED')")
        self.assertEqual(self.calls(), 2)

    def test_duel_event_in_combat_does_not_bind(self):
        self.lua.execute("Test.combat = true; Fire('DUEL_REQUESTED')")
        self.assertEqual(self.calls(), 0)
        self.lua.execute("Fire('DUEL_FINISHED')")
        self.assertEqual(self.calls(), 0)

    def test_duel_event_out_of_combat_binds(self):
        self.lua.execute("Fire('DUEL_REQUESTED')")
        self.assertEqual(self.calls(), 2)


if __name__ == "__main__":
    unittest.main()
