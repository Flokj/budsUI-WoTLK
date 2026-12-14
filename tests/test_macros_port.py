"""FrostAtomUI macro manager port: the ported files load and the engine works.

The window chrome needs the real client (templates, animation groups), so the
harness stops at module init and drives the macro engine directly.
"""
from pathlib import Path
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
C.General = { UIScale = 1, Resolution = "1920x1080", DeveloperMode = true }
C.Macros = {}
C.Name = "budsUI"
C.Media = { Font = "Fonts\\FRIZQT__.TTF", Blank = "Interface\\Buttons\\WHITE8x8", Texture = "Interface\\Buttons\\WHITE8x8" }
Test.now = 0

SECURE_COMMANDS = { CAST = true, USE = true, EQUIP = true, STARTATTACK = true }
ChatTypeInfo = { SAY = {}, YELL = {}, PARTY = {}, RAID = {}, WHISPER = {}, EMOTE = {} }
SLASH_CAST1, SLASH_USE1, SLASH_EQUIP1 = "/cast", "/use", "/equip"
SLASH_EQUIPSET1 = "/equipset"

GetRealmName = function() return "Realm" end
GetMacroInfo = function() return nil end
GetNumMacros = function() return 0, 0 end
GetNumMacroIcons = function() return 0 end
GetMacroIconInfo = function() return nil end
GetBindingKey = function() return nil end
GetBindingText = function(value) return value end
GetBindingAction = function() return nil end
GetCurrentBindingSet = function() return 1 end
GetCursorInfo = function() return nil end
GetContainerItemInfo = function() return nil end
GetInventoryItemTexture = function() return nil end
GetInventoryItemLink = function() return nil end
GetContainerItemLink = function() return nil end
GetItemCount = function() return 0 end
IsEquippedItem = function() return false end
GetNumCompanions = function() return 0 end
GetCompanionInfo = function() return nil end
GetModifiedClick = function() return nil end
GetEquipmentSetInfoByName = function() return nil end
GetClickFrame = function() return nil end
local clientGetSpellInfo = GetSpellInfo
GetSpellInfo = function(id)
	if id == "Fireball" then return "Fireball", nil, "Interface\\Icons\\Spell_Fire_FlameBolt" end
	return clientGetSpellInfo(id)
end
SecureCmdOptionParse = function(text) return text end
SecureCmdItemParse = function(text) return text end
QueryCastSequence = function() return nil, nil end
MAX_ACCOUNT_MACROS, MAX_CHARACTER_MACROS = 36, 18
strtrim = function(s) return s:match("^%s*(.-)%s*$") end
tinsert = table.insert
FauxScrollFrame_GetOffset = function() return 0 end
FauxScrollFrame_Update = function() end
"""

FILES = (["budsUI/Modules/Macros/Init.lua"]
         + ["budsUI/Modules/Macros/Kit/%s.lua" % n for n in ("Util", "Scheduler", "Encode", "Serialize", "Skin")]
         + ["budsUI/Modules/Macros/%s.lua" % n for n in ("Parser", "Macros", "SecureList", "Sharing", "Window")])


def boot():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
    lua.execute(PRELUDE)
    engine = lua.eval("Engine")
    for name in FILES:
        lua.execute((ROOT / name).read_text(encoding="utf-8-sig"), "budsUI-0.8", engine)
    return lua


class MacroPortLoadTests(unittest.TestCase):
    def test_every_ported_file_loads(self):
        lua = boot()
        for key in ("MacroParser", "Mixin", "Storage", "E", "NewModule", "Serialize", "Encode"):
            self.assertIsNotNone(lua.eval("K.Macros[%r]" % key), key)

    def test_module_framework_creates_the_macros_module(self):
        lua = boot()
        self.assertTrue(lua.eval("K.Macros:GetModule('Macros') ~= nil"))
        self.assertEqual(lua.eval("type(K.Macros:GetModule('Macros').Toggle)"), "function")

    def test_macro_lists_start_empty(self):
        lua = boot()
        # the window chrome needs real client templates, the macro lists do not
        lua.execute("pcall(Fire, 'PLAYER_LOGIN')")
        self.assertEqual(lua.eval("#K.Macros:GetModule('Macros').GetList('account')"), 0)
        self.assertEqual(lua.eval("#K.Macros:GetModule('Macros').GetList('char')"), 0)


class MacroParserTests(unittest.TestCase):
    def analyze(self, text):
        lua = boot()
        return lua.eval("""
            (function()
                local result = K.Macros.MacroParser.Analyze(%r)
                local first = result.issues[1]
                return { count = #result.issues, level = first and first.level, text = first and first.text }
            end)()
        """ % text)

    def test_valid_cast_has_no_issues(self):
        self.assertEqual(self.analyze("/cast Fireball")["count"], 0)

    def test_line_without_slash_is_reported(self):
        result = self.analyze("cast Fireball")
        self.assertGreaterEqual(result["count"], 1)
        self.assertEqual(result["level"], 2)  # Parser.WARNING

    def test_unknown_condition_is_reported(self):
        result = self.analyze("/cast [nomanaclass] Fireball")
        self.assertGreaterEqual(result["count"], 1)

    def test_condition_options_are_accepted(self):
        self.assertEqual(self.analyze("/cast [harm,nodead][] Fireball")["count"], 0)

    def test_render_round_trips_the_text(self):
        lua = boot()
        self.assertEqual(lua.eval("""
            (function()
                local text = "/cast [harm] Fireball"
                local result = K.Macros.MacroParser.Analyze(text)
                local rendered = (K.Macros.MacroParser.Render(text, result.spans, 3))
                local plain = rendered:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                return (plain)
            end)()
        """), "/cast [harm] Fireball")


if __name__ == "__main__":
    unittest.main()
