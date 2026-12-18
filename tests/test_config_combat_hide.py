"""Configuration window hides in combat and comes back afterwards."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]


def boot():
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    for name in ("wow_stub.lua", "config_stub.lua"):
        lua.execute((ROOT / "tests" / name).read_text(encoding="utf-8-sig"))
    lua.globals().Test.locale = "enUS"
    for name in ("Locales/enUS.lua", "Locales/ruRU.lua", "Controls.lua"):
        lua.execute((ROOT / "budsUI_Config" / name).read_text(encoding="utf-8-sig"),
                    "budsUI_Config", lua.globals().configNS)
    for path in sorted((ROOT / "budsUI_Config/Pages").glob("*.lua")):
        lua.execute(path.read_text(encoding="utf-8-sig"), "budsUI_Config", lua.globals().configNS)
    lua.execute((ROOT / "budsUI_Config/Core.lua").read_text(encoding="utf-8-sig"),
                "budsUI_Config", lua.globals().configNS)
    return lua


class ConfigCombatHideTests(unittest.TestCase):
    def test_window_hides_in_combat_and_returns_after(self):
        lua = boot()
        g = lua.globals()
        ns = g.configNS
        ns.Toggle("General")
        frame = g.budsUIConfigFrame
        self.assertTrue(frame.IsShown(frame))
        lua.execute("Test.combat = true; Fire('PLAYER_REGEN_DISABLED')")
        self.assertFalse(frame.IsShown(frame))
        lua.execute("Test.combat = false; Fire('PLAYER_REGEN_ENABLED')")
        self.assertTrue(frame.IsShown(frame))

    def test_closed_window_stays_closed_after_combat(self):
        lua = boot()
        g = lua.globals()
        ns = g.configNS
        ns.Toggle("General")
        frame = g.budsUIConfigFrame
        ns.Toggle()
        self.assertFalse(frame.IsShown(frame))
        lua.execute("Test.combat = true; Fire('PLAYER_REGEN_DISABLED')")
        lua.execute("Test.combat = false; Fire('PLAYER_REGEN_ENABLED')")
        self.assertFalse(frame.IsShown(frame))


if __name__ == "__main__":
    unittest.main()
