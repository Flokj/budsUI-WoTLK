"""Class-colored chat names must be registered at file load, not on PLAYER_LOGIN.

Chat message filters run in registration order and each one can replace the
message for the next. Skada's spam meter (Module\\Tweaks) stores what it sees
and prints it verbatim in ItemRefTooltip, so if this filter registered late the
collected meter lines stay plain; it has to be in the chain before Skada's.
"""
from pathlib import Path
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]


def boot():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
    lua.execute("""
        C.Chat.ClassColorMentions = true
        C.Chat.ClassColorMentionsSpeech = true
        RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
        Test.hooked = {}
        function hooksecurefunc(name, fn) Test.hooked[name] = fn end
        function GetNumRaidMembers() return 0 end
        function GetNumPartyMembers() return 0 end
    """)
    lua.execute((ROOT / "budsUI/Modules/Chat/ClassColorMentions.lua").read_text(encoding="utf-8-sig"),
                "budsUI-0.7.1", lua.eval("Engine"))
    return lua


def log_in(lua):
    # Init runs on PLAYER_LOGIN, the roster scan fills ClassNames on
    # PLAYER_ENTERING_WORLD/PARTY_MEMBERS_CHANGED/RAID_ROSTER_UPDATE.
    lua.execute("Fire('PLAYER_LOGIN') Fire('PLAYER_ENTERING_WORLD')")


def filter_count(lua, event="CHAT_MSG_CHANNEL"):
    lua.execute(f"""
        local f = Test.chatFilters and Test.chatFilters.{event}
        Test.filterCount = f and #f or 0
    """)
    return lua.globals().Test.filterCount


def run_filter(lua, message):
    lua.globals().Test.filterInput = message
    lua.execute("""
        local f = Test.chatFilters and Test.chatFilters.CHAT_MSG_CHANNEL
        Test.filterOutput = nil
        if f then
            local _, newMsg = f[1](ChatFrame1, "CHAT_MSG_CHANNEL", Test.filterInput, 7)
            Test.filterOutput = newMsg
        end
    """)
    return lua.globals().Test.filterOutput


class ChatClassColorMentionsTests(unittest.TestCase):
    def test_filter_is_registered_at_load(self):
        # No PLAYER_LOGIN fired: the filter must already be in the chain so that
        # addons loading after budsUI (Skada) see the recolored text.
        lua = boot()
        self.assertEqual(filter_count(lua), 1)

    def test_player_login_does_not_register_a_second_filter(self):
        lua = boot()
        before = filter_count(lua)
        log_in(lua)
        self.assertEqual(filter_count(lua), before)

    def test_known_name_is_class_colored(self):
        lua = boot()
        log_in(lua)  # caches the local player into K.ClassNames
        result = run_filter(lua, "инк Player плз")
        self.assertIsNotNone(result)
        self.assertIn("|cff", result)
        self.assertIn("Player|r", result)

    def test_unknown_name_is_left_alone(self):
        lua = boot()
        lua.execute("Fire('PLAYER_LOGIN')")
        self.assertIsNone(run_filter(lua, "инк Stranger плз"))

    def test_option_off_disables_coloring(self):
        lua = boot()
        lua.execute("Fire('PLAYER_LOGIN')")
        lua.execute("C.Chat.ClassColorMentions = false")
        self.assertIsNone(run_filter(lua, "инк Player плз"))

    def test_chat_module_disabled_disables_coloring(self):
        lua = boot()
        lua.execute("Fire('PLAYER_LOGIN')")
        lua.execute("C.Chat.ClassColorMentions = true; C.Chat.Enable = false")
        self.assertIsNone(run_filter(lua, "инк Player плз"))


if __name__ == "__main__":
    unittest.main()
