"""Live config dispatcher + live Unitframe/Nameplate settings (no reload)."""
import importlib.util
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

_spec = importlib.util.spec_from_file_location("np_cast", ROOT / "tests" / "test_nameplate_castbar.py")
np_cast = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(np_cast)


def boot_config():
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
    lua.execute("""
        K.Scheduler = { After = function(delay, callback)
            Test.timers = Test.timers or {}
            Test.timers[#Test.timers + 1] = callback
        end }
        C.TestGroup = { Foo = false, Bar = false }
    """)
    lua.execute((ROOT / "budsUI/Core/ConfigLive.lua").read_text(encoding="utf-8-sig"),
                "budsUI", lua.globals().Engine)
    lua.execute((ROOT / "budsUI_Config/Controls.lua").read_text(encoding="utf-8-sig"),
                "budsUI_Config", lua.globals().configNS)
    lua.execute("""
        Test.flagged = 0
        configNS.FlagReload = function() Test.flagged = Test.flagged + 1 end
    """)
    return lua


class ConfigLiveDispatcherTests(unittest.TestCase):
    def test_handler_receives_change_and_marks_live(self):
        lua = boot_config()
        lua.execute("""
            Test.calls = {}
            K.OnConfigChange("TestGroup", function(group, option, key, value)
                Test.calls[#Test.calls + 1] = { group, option, key, value }
                return true
            end)
        """)
        lua.execute("configNS.Set({ group = 'TestGroup', option = 'Foo', reload = true }, true)")
        self.assertEqual(lua.eval("C.TestGroup.Foo"), True)
        self.assertEqual(lua.eval("#Test.calls"), 1)
        self.assertEqual(lua.eval("Test.calls[1][1]"), "TestGroup")
        self.assertEqual(lua.eval("Test.calls[1][2]"), "Foo")
        self.assertEqual(lua.eval("Test.flagged"), 0)

    def test_handler_returning_false_keeps_reload_flag(self):
        lua = boot_config()
        lua.execute("""
            K.OnConfigChange("TestGroup", function(group, option)
                if option == "Foo" then return false end
                return true
            end)
        """)
        lua.execute("configNS.Set({ group = 'TestGroup', option = 'Foo', reload = true }, true)")
        self.assertEqual(lua.eval("Test.flagged"), 1)
        lua.execute("configNS.Set({ group = 'TestGroup', option = 'Bar', reload = true }, true)")
        self.assertEqual(lua.eval("Test.flagged"), 1)

    def test_group_without_handler_keeps_reload_flag(self):
        lua = boot_config()
        lua.execute("configNS.Set({ group = 'TestGroup', option = 'Foo', reload = true }, true)")
        self.assertEqual(lua.eval("Test.flagged"), 1)

    def test_schedule_config_apply_debounces_to_last_call(self):
        lua = boot_config()
        lua.execute("""
            Test.applied = 0
            K.ScheduleConfigApply("k", 0.1, function() Test.applied = Test.applied + 1 end)
            K.ScheduleConfigApply("k", 0.1, function() Test.applied = Test.applied + 10 end)
        """)
        self.assertEqual(lua.eval("#Test.timers"), 2)
        lua.execute("Test.timers[1]()")
        self.assertEqual(lua.eval("Test.applied"), 0)
        lua.execute("Test.timers[2]()")
        self.assertEqual(lua.eval("Test.applied"), 10)
        self.assertEqual(lua.eval("Test.timers[1]()"), None)


class NameplateLiveTests(unittest.TestCase):
    def boot(self):
        lua: Any = LuaRuntime(unpack_returned_tuples=True)
        lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        prelude = np_cast.PRELUDE.replace(
            "SetCVar = function() end",
            "SetCVar = function(name, value) Test.cvars = Test.cvars or {}; Test.cvars[name] = tostring(value) end",
        )
        lua.execute(prelude)
        lua.execute("""
            K.Scheduler = { After = function(delay, callback)
                Test.scheduled = callback
            end }
            K.ShortValue = function(value) return tostring(value) end
            K.ClassIcons = {
                TEXTURE = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes",
                coords = { MAGE = { 0.2, 0.4, 0.05, 0.25 } },
            }
            Test.cvars = {}
        """)
        lua.execute((ROOT / "budsUI/Core/ConfigLive.lua").read_text(encoding="utf-8-sig"),
                    "budsUI", lua.globals().Engine)
        lua.execute((ROOT / "budsUI/Modules/Blizzard/Nameplate.lua").read_text(encoding="utf-8-sig"),
                    "budsUI-0.7.1", lua.globals().Engine)
        lua.execute("Fire('PLAYER_LOGIN')")
        lua.execute("Test.plateParent = CreateFrame('Frame')")
        lua.execute("Test.unitNames, Test.unitGUIDs, Test.casting, Test.channeling = nil, nil, nil, nil")
        lua.execute("Test.plateName = 'Shammy'")
        lua.execute(np_cast.PLATE)
        lua.execute("Test.plate.hp:SetMinMaxValues(0, 100); Test.plate.hp:SetValue(50)")
        lua.execute(np_cast.TICK)
        return lua

    def notify(self, lua, option):
        lua.execute("K.NotifyConfigChange('Nameplate', ...)", option)
        lua.execute("if Test.scheduled then local f = Test.scheduled; Test.scheduled = nil; f() end")

    def test_health_value_applies_live(self):
        lua = self.boot()
        self.assertFalse(lua.eval("Test.plate.hp.value:IsShown()"))
        lua.execute("C.Nameplate.HealthValue = true")
        self.notify(lua, "HealthValue")
        self.assertTrue(lua.eval("Test.plate.hp.value:IsShown()"))
        self.assertIn("50", lua.eval("Test.plate.hp.value:GetText()"))
        lua.execute("C.Nameplate.HealthValue = false")
        self.notify(lua, "HealthValue")
        self.assertFalse(lua.eval("Test.plate.hp.value:IsShown()"))

    def test_class_icons_apply_live(self):
        lua = self.boot()
        self.assertFalse(lua.eval("Test.plate.class:IsShown()"))
        lua.execute("C.Nameplate.ClassIcons = true")
        self.notify(lua, "ClassIcons")
        # Non-class plate keeps the icon hidden.
        self.assertFalse(lua.eval("Test.plate.class:IsShown()"))
        # Class-coloured plate shows one cropped class icon.
        lua.execute("Test.plate.hp.GetStatusBarColor = function() return 0.69, 0.83, 0.9 end")
        self.notify(lua, "ClassIcons")
        self.assertTrue(lua.eval("Test.plate.class:IsShown()"))
        self.assertEqual(lua.eval("Test.plate.class.texCoord[1]"), 0.2)
        self.assertEqual(lua.eval("Test.plate.class.texCoord[2]"), 0.4)
        self.assertTrue(lua.eval("Test.plate.class.Glow:IsShown()"))
        # Turning the option off hides it again live.
        lua.execute("C.Nameplate.ClassIcons = false")
        self.notify(lua, "ClassIcons")
        self.assertFalse(lua.eval("Test.plate.class:IsShown()"))
        self.assertFalse(lua.eval("Test.plate.class.Glow:IsShown()"))

    def test_combat_only_option_applies_live_and_restores(self):
        lua = self.boot()
        lua.execute("C.Nameplate.Combat = true")
        self.notify(lua, "Combat")
        self.assertEqual(lua.eval("Test.cvars.ShowNameplates"), "0")
        lua.execute("Fire('PLAYER_REGEN_DISABLED')")
        self.assertEqual(lua.eval("Test.cvars.ShowNameplates"), "1")
        lua.execute("Fire('PLAYER_REGEN_ENABLED')")
        self.assertEqual(lua.eval("Test.cvars.ShowNameplates"), "0")
        lua.execute("C.Nameplate.Combat = false")
        self.notify(lua, "Combat")
        self.assertEqual(lua.eval("Test.cvars.ShowNameplates"), "1")
        lua.execute("Fire('PLAYER_REGEN_DISABLED')")
        self.assertEqual(lua.eval("Test.cvars.ShowNameplates"), "1")

    def test_size_options_apply_live(self):
        lua = self.boot()
        lua.execute("C.Nameplate.Width = 160; C.Nameplate.Height = 18")
        self.notify(lua, "Width")
        self.assertEqual(lua.eval("Test.plate.hp:GetWidth()"), 160)
        self.assertEqual(lua.eval("Test.plate.hp:GetHeight()"), 18)

    def test_master_enable_still_reports_reload(self):
        lua = self.boot()
        self.assertFalse(lua.eval("K.NotifyConfigChange('Nameplate', 'Enable', nil, false)"))


if __name__ == "__main__":
    unittest.main()
