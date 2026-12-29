"""Nameplate blacklist toggle must be tracked against defaults.

The Enable blacklist toggle used custom get/set closures; IsModified() treats
any entry with a custom getter as untracked, so toggling it never showed the
modified marker or the reset button.
"""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]


def boot() -> Any:
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    for name in ("wow_stub.lua", "config_stub.lua"):
        lua.execute((ROOT / "tests" / name).read_text(encoding="utf-8-sig"))
    for name in ("Locales/enUS.lua", "Controls.lua", "Pages/Nameplate.lua"):
        lua.execute((ROOT / "budsUI_Config" / name).read_text(encoding="utf-8-sig"),
                    "budsUI_Config", lua.globals().configNS)
    lua.execute("""
        K.ConfigDefaults = { Nameplate = { BlacklistEnable = true } }
        for _, page in ipairs(configNS.pages) do
            if page.key == "Nameplate" then Test.page = page end
        end
        for _, tab in ipairs(Test.page.tabs) do
            if tab.key == "Blacklist" then Test.tab = tab end
        end
        for _, entry in ipairs(Test.tab.schema()) do
            if entry.option == "BlacklistEnable" then Test.entry = entry end
        end
        Test.row = configNS.creators.toggle(UIParent, Test.entry)
        Test.row.Refresh()
        Test.row.Update()
    """)
    return lua


class NameplateBlacklistModifiedTests(unittest.TestCase):
    def test_blacklist_toggle_is_tracked_against_default(self):
        lua = boot()
        self.assertIsNone(lua.eval("Test.entry.get"))
        self.assertEqual(lua.eval("configNS.IsModified(Test.entry)"), False)
        self.assertEqual(lua.eval("Test.row.changedDot:IsShown()"), False)

    def test_toggling_blacklist_shows_modified_marker_and_updates_profile(self):
        lua = boot()
        lua.execute("configNS.Set(Test.entry, false)")
        self.assertEqual(lua.eval("C.Nameplate.BlacklistEnable"), False)
        self.assertEqual(lua.eval("budsUIData.Profiles.Default.Nameplate.BlacklistEnable"), False)
        self.assertEqual(lua.eval("configNS.IsModified(Test.entry)"), True)
        lua.execute("Test.row.Update()")
        self.assertEqual(lua.eval("Test.row.changedDot:IsShown()"), True)

    def test_reset_restores_default_and_hides_marker(self):
        lua = boot()
        lua.execute("configNS.Set(Test.entry, false)")
        lua.execute("configNS.ResetEntry(Test.entry)")
        self.assertEqual(lua.eval("C.Nameplate.BlacklistEnable"), True)
        self.assertEqual(lua.eval("configNS.IsModified(Test.entry)"), False)
        lua.execute("Test.row.Update()")
        self.assertEqual(lua.eval("Test.row.changedDot:IsShown()"), False)


if __name__ == "__main__":
    unittest.main()
