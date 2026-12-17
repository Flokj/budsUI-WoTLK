"""Unit-frame toggles must survive the client's SavedVariables load order."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

CLIENT = """
Test.loggedIn = false
budsUIData = nil
K.Scheduler = { After = function(delay, callback) Test.scheduled = callback end }
function RegisterUnitWatch(frame) frame.unitWatch = true end
function UnregisterUnitWatch(frame) frame.unitWatch = false end
function UnitExists() return true end
function UnitClass() return 'Mage', 'MAGE' end
function GetAddOnMetadata() end
function GetNumRaidMembers() return 0 end
function RegisterStateDriver(frame, state, condition)
    assert(not InCombatLockdown(), 'cannot register a state driver in combat')
    frame:SetAttribute('state-' .. state, condition)
end
local Frame = getmetatable(UIParent).__index
function Frame:SetAttribute(key, value)
    self.attributes = self.attributes or {}
    self.attributes[key] = value
end
function Frame:GetAttribute(key) return self.attributes and self.attributes[key] end
function Frame:SetShadowColor(...) self.shadowColor = { ... } end
function Frame:SetShadowOffset(...) self.shadowOffset = { ... } end
function Frame:SetUserPlaced() end
function Frame:SetDontSavePosition() end
"""


def load(lua, directory, files, namespace):
    for name in files:
        path = ROOT / directory / name
        lua.execute(path.read_text(encoding="utf-8-sig"), directory, namespace)


def boot(saved=None, *, combat=False) -> Any:
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    load(lua, "tests", ("wow_stub.lua", "config_stub.lua"), None)
    lua.execute(CLIENT)
    lua.globals().Test.combat = combat
    engine = lua.globals().Engine
    load(lua, "budsUI", ("Config/Settings.lua", "Modules/Profiles/Serialize.lua",
                         "Modules/Profiles/Migrations.lua", "Modules/Profiles/Core.lua",
                         "Modules/Profiles/Options.lua", "Core/ConfigLive.lua",
                         "Libs/oUF/init.lua", "Libs/oUF/private.lua",
                         "Libs/oUF/ouf.lua", "Libs/oUF/events.lua", "Libs/oUF/combatevents.lua",
                         "Libs/oUF/units.lua", "Libs/oUF/blizzard.lua",
                         "Modules/UnitFrames/Compat.lua", "Modules/UnitFrames/Core.lua",
                         "Modules/UnitFrames/Units/Group.lua"), engine)
    # Only the secure group headers are exercised; the client creates their children.
    lua.execute("Engine.UnitFrames.UnitDefs = {}; C.Unitframe.Boss.Enable = false")
    load(lua, "budsUI", ("Modules/UnitFrames/Init.lua",), engine)
    if saved is not None:
        lua.globals().budsUIData = lua.eval("K.Deserialize")(saved)
    lua.execute("Fire('ADDON_LOADED', 'budsUI'); Test.loggedIn = true; Fire('PLAYER_LOGIN')")
    return lua


CLICK_GROUP = """
    local group = ...
    for _, widget in ipairs(Test.frames) do
        local parent = widget:GetParent()
        local entry = parent and parent.entry
        if widget.kind == 'CheckButton' and entry and entry.group == 'Unitframe'
                and entry.option == group and entry.key == 'Enable' then
            widget:SetChecked(not widget:GetChecked())
            widget:Click()
            return
        end
    end
    error('Missing Enable checkbox for ' .. group)
"""


def open_unitframe_page(lua):
    load(lua, "budsUI_Config", ("Locales/enUS.lua", "Controls.lua", "Pages/Unitframe.lua", "Core.lua"),
         lua.globals().configNS)
    lua.execute("configNS.pages[1].activeTabKey = 'Group'; configNS.Toggle('Unitframe')")


def click_group_frames(lua, group):
    lua.execute(CLICK_GROUP, group)
    lua.execute("if Test.scheduled then local f = Test.scheduled; Test.scheduled = nil; f() end")


def toggle_group_frames(lua, group):
    open_unitframe_page(lua)
    click_group_frames(lua, group)


class UnitFrameConfigTests(unittest.TestCase):
    def test_enabled_group_frames_spawn_after_ui_reload(self):
        for group, other in (("Party", "Raid"), ("Raid", "Party")):
            with self.subTest(group=group):
                lua = boot()
                self.assertIsNone(lua.globals()["budsUI_" + group])
                toggle_group_frames(lua, group)
                saved = lua.eval("K.Serialize(budsUIData)")

                reloaded = boot(saved).globals()
                self.assertIs(reloaded.C.Unitframe[group].Enable, True)
                self.assertIsNotNone(reloaded["budsUI_" + group])
                self.assertIsNone(reloaded["budsUI_" + other])

    def test_login_in_combat_defers_group_frames_until_combat_ends(self):
        lua = boot()
        toggle_group_frames(lua, "Party")
        reloaded = boot(lua.eval("K.Serialize(budsUIData)"), combat=True)
        self.assertIsNone(reloaded.globals().budsUI_Party)
        reloaded.execute("Test.combat = false; Fire('PLAYER_REGEN_ENABLED'); Fire('PLAYER_REGEN_ENABLED')")
        self.assertIsNotNone(reloaded.globals().budsUI_Party)
        self.assertEqual(reloaded.eval("#Engine.oUF.headers"), 1)

    def test_group_toggle_applies_live(self):
        for group, other in (("Party", "Raid"), ("Raid", "Party")):
            with self.subTest(group=group):
                lua = boot()
                toggle_group_frames(lua, group)
                self.assertIsNotNone(lua.eval("Engine.UnitFrames." + group))
                self.assertIsNone(lua.eval("Engine.UnitFrames." + other))
                reload_button = lua.globals().budsUIConfigFrame.reloadButton
                self.assertFalse(reload_button.IsShown(reload_button))

    def test_group_toggle_off_removes_frames_live(self):
        lua = boot()
        toggle_group_frames(lua, "Party")
        self.assertIsNotNone(lua.eval("Engine.UnitFrames.Party"))
        toggle_group_frames(lua, "Party")
        self.assertIsNone(lua.eval("Engine.UnitFrames.Party"))
        self.assertFalse(lua.globals().budsUIConfigFrame.reloadButton.IsShown(
            lua.globals().budsUIConfigFrame.reloadButton))

    def test_live_change_defers_in_combat_until_regen(self):
        lua = boot()
        open_unitframe_page(lua)
        lua.execute("Test.combat = true")
        click_group_frames(lua, "Party")
        self.assertIsNone(lua.eval("Engine.UnitFrames.Party"))
        lua.execute("Test.combat = false; Fire('PLAYER_REGEN_ENABLED')")
        self.assertIsNotNone(lua.eval("Engine.UnitFrames.Party"))
        self.assertGreater(lua.eval("#Engine.oUF.headers"), 0)

    def test_live_option_change_rebuilds_headers(self):
        lua = boot()
        toggle_group_frames(lua, "Party")
        lua.execute("configNS.Set({ group = 'Unitframe', option = 'Party', key = 'Width' }, 200)")
        lua.execute("if Test.scheduled then local f = Test.scheduled; Test.scheduled = nil; f() end")
        self.assertEqual(lua.eval("Engine.UnitFrames.Party.width"), 200)
        self.assertEqual(lua.eval("Engine.UnitFrames.generation"), 3)

    def test_rebuilt_frame_updates_elements_on_spawn(self):
        lua = boot()
        lua.execute("""
            local Module = Engine.UnitFrames
            local oUF = Engine.oUF
            PlayerFrame = CreateFrame('Frame')
            oUF:AddElement('LiveSpawnProbe',
                function(self, event)
                    if event == 'budsUI_Spawn' then
                        Test.spawnUpdated = (Test.spawnUpdated or 0) + 1
                    end
                end,
                function() return true end,
                function() end)
            Module.Styles.Single = function(self, unit) self.styled = true end
            oUF:RegisterStyle('budsUI_Single', Module.Styles.Single)
            Module.UnitDefs = {
                { unit = 'player', key = 'Player', style = 'Single', mover = 'PlayerFrame',
                  point = { 'TOPLEFT', 'UIParent', 'TOPLEFT', 0, 0 } },
            }
            C.Unitframe.Player.Enable = true
            Module:ApplyConfig()
        """)
        self.assertIsNotNone(lua.eval("Engine.UnitFrames.Player"))
        self.assertTrue(lua.eval("Engine.UnitFrames.Player.styled"))
        self.assertGreater(lua.eval("Test.spawnUpdated or 0"), 0)

    def test_master_enable_still_requires_reload(self):
        lua = boot()
        load(lua, "budsUI_Config", ("Locales/enUS.lua", "Controls.lua", "Pages/Unitframe.lua", "Core.lua"),
             lua.globals().configNS)
        lua.globals().configNS.Toggle("Unitframe")
        lua.execute("""
            for _, widget in ipairs(Test.frames) do
                local parent = widget:GetParent()
                local entry = parent and parent.entry
                if widget.kind == 'CheckButton' and entry and entry.group == 'Unitframe'
                        and entry.option == 'Enable' and entry.key == nil then
                    widget:SetChecked(not widget:GetChecked())
                    widget:Click()
                    return
                end
            end
            error('Missing master Enable checkbox')
        """)
        reload_button = lua.globals().budsUIConfigFrame.reloadButton
        self.assertTrue(reload_button.IsShown(reload_button))


if __name__ == "__main__":
    unittest.main()
