"""Chat live configuration: filters, sounds, frames, tabs."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]


def load(lua, path):
    code = (ROOT / path).read_text(encoding="utf-8-sig")
    lua.execute(code, "budsUI-0.7.1", lua.globals().Engine)


class FiltersRuntime:
    def __init__(self, filter_on=False, spam_on=False):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute("""
            C.Chat = { Enable = true, Filter = %s, Spam = %s }
            K.Name = "Me"
            Test.filters = {}
            ChatFrame_AddMessageEventFilter = function(event, filter)
                Test.filters[event] = Test.filters[event] or {}
                table.insert(Test.filters[event], filter)
            end
            IsResting = function() return Test.resting == true end
            UnitIsInMyGuild = function() return false end
            IsInInstance = function() return false, "none" end
            GetTime = function() return 0 end
            DUEL_WINNER_KNOCKOUT = "duel-orig"
            ERR_CHAT_THROTTLED = "throttle-orig"
            DRUNK_MESSAGE_OTHER1 = "drunk-orig"
            for _, name in ipairs({
                "ERR_BG_PLAYER_JOINED_SS", "ERR_BG_PLAYER_LEFT_S", "ERR_SET_LOOT_FREEFORALL",
                "ERR_SET_LOOT_GROUP", "ERR_SET_LOOT_MASTER", "ERR_SET_LOOT_ROUNDROBIN",
                "ERR_SET_LOOT_THRESHOLD_S", "ERR_RAID_YOU_JOINED", "ERR_RAID_YOU_LEFT",
                "ERR_RAID_MEMBER_ADDED_S", "ERR_RAID_MEMBER_REMOVED_S", "ERR_PLAYER_DIED_S",
                "ERR_LEFT_GROUP_S", "ERR_NEW_LEADER_YOU", "ERR_NEW_LEADER_S",
            }) do _G[name] = "msg" end
        """ % ("true" if filter_on else "false", "true" if spam_on else "false"))
        load(self.lua, "budsUI/Modules/Chat/Filters.lua")
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)


class ChatFiltersTests(unittest.TestCase):
    def test_filters_registered_and_toggled_live(self):
        rt = FiltersRuntime()
        self.assertEqual(rt.scalar("return Test.filters['CHAT_MSG_CHANNEL_JOIN'] ~= nil"), True)
        self.assertEqual(rt.scalar("return Test.filters['CHAT_MSG_SYSTEM'] ~= nil"), True)
        # Off by default: filters pass messages, strings untouched
        self.assertFalse(rt.scalar("return Test.filters['CHAT_MSG_CHANNEL_JOIN'][1]()"))
        self.assertIsNone(rt.scalar("return Test.filters['CHAT_MSG_SYSTEM'][1](nil, 'CHAT_MSG_SYSTEM', 'wowcircle.net')"))
        self.assertEqual(rt.scalar("return DUEL_WINNER_KNOCKOUT"), "duel-orig")
        # Enable live
        rt.scalar("C.Chat.Filter = true; K.ChatApplyFilterGlobals()")
        self.assertTrue(rt.scalar("return Test.filters['CHAT_MSG_CHANNEL_JOIN'][1]()"))
        self.assertTrue(rt.scalar("return Test.filters['CHAT_MSG_SYSTEM'][1](nil, 'CHAT_MSG_SYSTEM', 'wowcircle.net')"))
        self.assertEqual(rt.scalar("return DUEL_WINNER_KNOCKOUT"), "")
        # Disable live restores original global strings
        rt.scalar("C.Chat.Filter = false; K.ChatApplyFilterGlobals()")
        self.assertEqual(rt.scalar("return DUEL_WINNER_KNOCKOUT"), "duel-orig")
        self.assertEqual(rt.scalar("return ERR_CHAT_THROTTLED"), "throttle-orig")
        self.assertEqual(rt.scalar("return DRUNK_MESSAGE_OTHER1"), "drunk-orig")
        self.assertFalse(rt.scalar("return Test.filters['CHAT_MSG_CHANNEL_JOIN'][1]()"))

    def test_spam_filter_toggles_live(self):
        rt = FiltersRuntime()
        # CHAT_MSG_CHANNEL filters: repeat, trade
        rt.scalar("Test.senderFrame = {}")
        self.assertIsNone(rt.scalar(
            "return Test.filters['CHAT_MSG_CHANNEL'][1](Test.senderFrame, 'CHAT_MSG_CHANNEL', 'hello', 'Bob')"))
        rt.scalar("C.Chat.Spam = true")
        self.assertIsNone(rt.scalar(
            "return Test.filters['CHAT_MSG_CHANNEL'][1](Test.senderFrame, 'CHAT_MSG_CHANNEL', 'hello', 'Bob')"))
        self.assertTrue(rt.scalar(
            "return Test.filters['CHAT_MSG_CHANNEL'][1](Test.senderFrame, 'CHAT_MSG_CHANNEL', 'hello', 'Bob')"))
        rt.scalar("C.Chat.Spam = false")
        self.assertIsNone(rt.scalar(
            "return Test.filters['CHAT_MSG_CHANNEL'][1](Test.senderFrame, 'CHAT_MSG_CHANNEL', 'hello', 'Bob')"))


class SoundsRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute("""
            C.Chat = { Enable = true, WhispSound = false }
            C.Media.Whisp_Sound = "Sound.ogg"
            Test.sounds = 0
            PlaySoundFile = function() Test.sounds = Test.sounds + 1 end
        """)
        load(self.lua, "budsUI/Modules/Chat/Sounds.lua")
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)


class ChatSoundsTests(unittest.TestCase):
    def test_whisper_sound_toggles_live(self):
        rt = SoundsRuntime()
        rt.scalar("Fire('CHAT_MSG_WHISPER')")
        self.assertEqual(rt.scalar("return Test.sounds"), 0)
        rt.scalar("C.Chat.WhispSound = true; Fire('CHAT_MSG_WHISPER')")
        self.assertEqual(rt.scalar("return Test.sounds"), 1)
        rt.scalar("C.Chat.WhispSound = false; Fire('CHAT_MSG_WHISPER')")
        self.assertEqual(rt.scalar("return Test.sounds"), 1)


FRAMES_PRELUDE = """
C.Chat = {
	Enable = true, ClassColorMentions = false, Width = 400, Height = 200,
	BigWidth = 600, BigHeight = 400, TimestampFormat = 1, Sticky = true,
	Fading = true, FadeTime = 15, EditBoxPosition = "above", ScrollButton = true,
	SocialButton = false, ChatBar = false, HideTextures = false, TabsMouseover = false,
	TabsOutline = false, Outline = false, CombatLog = true, WhispSound = false,
	ClassColorMentionsSpeech = false, Filter = false, Spam = false, DamageMeterSpam = false,
	SavedHistoryLines = 100, SavedCommands = 50, BubbleShowSender = true, BubbleTypeBorder = true,
	BubbleMaxWidth = 300,
}
C.Position = { BnetPopup = { "TOP", UIParent, "TOP", 0, -20 } }
K.Noop = function() end
K.Color = { r = 0.4, g = 0.6, b = 1 }
K.Mult = 1
K.CreateGlyph = function(parent)
	return CreateFrame("FontString", nil, parent)
end
NUM_CHAT_WINDOWS = 10
CHAT_FRAME_TEXTURES = { "Background" }
CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA = 1
CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA = 1
CHAT_FRAME_TAB_ALERTING_NOMOUSE_ALPHA = 1
CHAT_FRAME_TAB_SELECTED_MOUSEOVER_ALPHA = 1
CHAT_FRAME_TAB_NORMAL_MOUSEOVER_ALPHA = 1
CHAT_FRAME_TAB_ALERTING_MOUSEOVER_ALPHA = 1
AFK = "AFK"
DND = "DND"
RAID_WARNING = "RW"
HELP_TEXT_SIMPLE = "help"
SELECTED_CHAT_FRAME = nil
SlashCmdList = {}
strfind = string.find
date = function(fmt) return "12:00" end
GetCVar = function() return "none" end
ChatTypeInfo = { SAY = {}, PARTY = {}, PARTY_LEADER = {}, GUILD = {}, OFFICER = {}, RAID = {}, RAID_WARNING = {}, WHISPER = {}, BN_WHISPER = {}, CHANNEL = {}, BATTLEGROUND = {} }
ChatFrame_AddMessageEventFilter = function() end
ChatFrameMenuButton = CreateFrame("Frame", "ChatFrameMenuButton", UIParent)
FriendsMicroButton = CreateFrame("Button", "FriendsMicroButton", UIParent)
FriendsMicroButtonCount = CreateFrame("Frame", "FriendsMicroButtonCount", UIParent)
BNToastFrame = CreateFrame("Frame", "BNToastFrame", UIParent)

local F = getmetatable(UIParent).__index
function F:SetFading(value) self.fading = value end
function F:SetTimeVisible(value) self.timeVisible = value end
function F:Kill() self:Hide(); self.killed = true end
function F:StripTextures() end
function F:CreateBackdrop() self.backdrop = { SetPoint = function() end, SetOutside = function() end, SetBackdropBorderColor = function() end } end
function F:GetPushedTexture() return self.pushed or CreateFrame("Texture", nil, self) end
function F:GetNormalTexture() return self.normalTexture or CreateFrame("Texture", nil, self) end
function F:GetHighlightTexture() return self.highlight or CreateFrame("Texture", nil, self) end
function F:SetNormalTexture() end
function F:SetHighlightTexture() end

for i = 1, NUM_CHAT_WINDOWS do
	local chat = CreateFrame("Frame", "ChatFrame" .. i, UIParent)
	chat:SetID(i)
	chat.AddMessage = function() end
	chat.ScrollToBottom = function() end
	chat.AtBottom = function() return true end
	CreateFrame("Frame", "ChatFrame" .. i .. "Tab", UIParent):SetID(i)
	CreateFrame("EditBox", "ChatFrame" .. i .. "EditBox", chat)
	CreateFrame("Texture", "ChatFrame" .. i .. "Background", chat):SetTexture("bg.blp")
	CreateFrame("Frame", "ChatFrame" .. i .. "TabLeft", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabMiddle", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabRight", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabSelectedLeft", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabSelectedMiddle", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabSelectedRight", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabHighlightLeft", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabHighlightMiddle", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabHighlightRight", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "ButtonFrameUpButton", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "ButtonFrameDownButton", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "ButtonFrameBottomButton", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "ButtonFrameMinimizeButton", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "ButtonFrame", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "EditBoxFocusLeft", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "EditBoxFocusMid", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "EditBoxFocusRight", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabFlash", UIParent)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabGlow", UIParent)
end
SELECTED_CHAT_FRAME = ChatFrame1
IsAddOnLoaded = function() return false end
FCF_GetChatWindowInfo = function() return "chat", 14 end
FCF_OpenTemporaryWindow = function() end
FCF_GetCurrentChatFrame = function() return ChatFrame1 end
FCF_Close = function() end
FCF_SetChatWindowFontSize = function() end
UIParent = UIParent
"""


class ChatFramesRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(FRAMES_PRELUDE)
        load(self.lua, "budsUI/Modules/Chat/ChatFrames.lua")
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)


class ChatFramesTests(unittest.TestCase):
    def test_size_fading_and_outline_apply_live(self):
        rt = ChatFramesRuntime()
        rt.scalar("C.Chat.Width = 500; C.Chat.Height = 300; K.ChatApplySize()")
        self.assertEqual(rt.scalar("return ChatFrame1:GetWidth()"), 500)
        self.assertEqual(rt.scalar("return ChatFrame1:GetHeight()"), 300)
        rt.scalar("C.Chat.Fading = false; K.ChatApplyFading()")
        self.assertEqual(rt.scalar("return ChatFrame1.fading"), False)
        rt.scalar("C.Chat.Fading = true; C.Chat.FadeTime = 25; K.ChatApplyFading()")
        self.assertEqual(rt.scalar("return ChatFrame1.fading"), True)
        self.assertEqual(rt.scalar("return ChatFrame1.timeVisible"), 25)
        rt.scalar("C.Chat.Outline = true; K.ChatApplyFonts()")
        self.assertEqual(rt.scalar("return ChatFrame1.font[3]"), "OUTLINE")

    def test_bigchat_size_applies_live_while_active(self):
        rt = ChatFramesRuntime()
        rt.scalar("SlashCmdList.BIGCHAT()")
        self.assertEqual(rt.scalar("return ChatFrame1:GetWidth()"), 600)
        self.assertEqual(rt.scalar("return ChatFrame1:GetHeight()"), 400)
        rt.scalar("C.Chat.BigWidth = 700; C.Chat.BigHeight = 350; K.ChatApplySize()")
        self.assertEqual(rt.scalar("return ChatFrame1:GetWidth()"), 700)
        self.assertEqual(rt.scalar("return ChatFrame1:GetHeight()"), 350)
        rt.scalar("SlashCmdList.BIGCHAT()")
        self.assertEqual(rt.scalar("return ChatFrame1:GetWidth()"), 400)
        self.assertEqual(rt.scalar("return ChatFrame1:GetHeight()"), 200)

    def test_hide_textures_toggles_and_restores_live(self):
        rt = ChatFramesRuntime()
        self.assertEqual(rt.scalar("return ChatFrame1Background:GetTexture()"), "bg.blp")
        rt.scalar("C.Chat.HideTextures = true; K.ChatApplyHideTextures()")
        self.assertIsNone(rt.scalar("return ChatFrame1Background:GetTexture()"))
        rt.scalar("C.Chat.HideTextures = false; K.ChatApplyHideTextures()")
        self.assertEqual(rt.scalar("return ChatFrame1Background:GetTexture()"), "bg.blp")

    def test_combat_log_tab_toggles_live(self):
        rt = ChatFramesRuntime()
        rt.scalar("""
            Test.closes, Test.docks = 0, 0
            GENERAL_CHAT_DOCK = { DOCKED_CHAT_FRAMES = {} }
            FCF_DockFrame = function(frame, index)
                Test.docks = Test.docks + 1
                frame.isDocked = true
            end
            FCF_Close = function(frame)
                Test.closes = Test.closes + 1
                frame.isDocked = false
                frame:Hide()
            end
            ChatFrame2.isDocked = true
            ChatFrame2:Show()
            C.Chat.CombatLog = false
            K.ChatApplyCombatLog()
        """)
        self.assertEqual(rt.scalar("return Test.closes"), 1)
        self.assertFalse(rt.scalar("return ChatFrame2.isDocked"))
        rt.scalar("C.Chat.CombatLog = true; K.ChatApplyCombatLog()")
        self.assertEqual(rt.scalar("return Test.docks"), 1)
        self.assertTrue(rt.scalar("return ChatFrame2.isDocked"))

    def test_social_button_toggles_live(self):
        rt = ChatFramesRuntime()
        self.assertFalse(rt.scalar("return FriendsMicroButton:IsShown()"))
        rt.scalar("C.Chat.SocialButton = true; K.ChatApplySocial()")
        self.assertTrue(rt.scalar("return FriendsMicroButton:IsShown()"))
        self.assertTrue(rt.scalar("return FriendsMicroButton:GetParent() == ChatFrame1"))
        rt.scalar("C.Chat.SocialButton = false; K.ChatApplySocial()")
        self.assertFalse(rt.scalar("return FriendsMicroButton:IsShown()"))


TABS_PRELUDE = """
C.Chat = { Enable = true, TabsMouseover = false, TabsOutline = false }
K.Color = { r = 0.4, g = 0.6, b = 1 }
K.Mult = 1
NUM_CHAT_WINDOWS = 2
CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA = 1
CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA = 1
CHAT_FRAME_TAB_ALERTING_NOMOUSE_ALPHA = 1
CHAT_FRAME_TAB_SELECTED_MOUSEOVER_ALPHA = 1
CHAT_FRAME_TAB_NORMAL_MOUSEOVER_ALPHA = 1
CHAT_FRAME_TAB_ALERTING_MOUSEOVER_ALPHA = 1
FCF_StartAlertFlash = function() end
FCFTab_UpdateColors = function() end
Test.tabAlphaUpdates = 0
FCFTab_UpdateAlpha = function(frame) Test.tabAlphaUpdates = Test.tabAlphaUpdates + 1 end
IsAddOnLoaded = function() return false end
CombatLogQuickButtonFrame_Custom = CreateFrame("Frame", "CombatLogQuickButtonFrame_Custom", UIParent)
local F = getmetatable(UIParent).__index
function F:GetFontString() return self.fontString end
for i = 1, NUM_CHAT_WINDOWS do
	local frame = CreateFrame("Frame", "ChatFrame" .. i, UIParent)
	frame:SetID(i)
	local tab = CreateFrame("Frame", "ChatFrame" .. i .. "Tab", UIParent)
	tab:SetID(i)
	tab.fontString = CreateFrame("FontString", nil, tab)
	CreateFrame("Frame", "ChatFrame" .. i .. "TabFlash", UIParent)
end
SELECTED_CHAT_FRAME = ChatFrame1
"""


class ChatTabsRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(TABS_PRELUDE)
        load(self.lua, "budsUI/Modules/Chat/ChatTabs.lua")
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)


class ChatTabsTests(unittest.TestCase):
    def test_mouseover_and_outline_toggle_live(self):
        rt = ChatTabsRuntime()
        self.assertEqual(rt.scalar("return CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA"), 1)
        rt.scalar("Test.tabAlphaUpdates = 0; C.Chat.TabsMouseover = true; K.ChatApplyTabs()")
        self.assertEqual(rt.scalar("return CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA"), 0)
        self.assertEqual(rt.scalar("return CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA"), 0)
        self.assertGreater(rt.scalar("return Test.tabAlphaUpdates"), 0)
        rt.scalar("C.Chat.TabsOutline = true; K.ChatApplyTabs()")
        self.assertEqual(rt.scalar("return ChatFrame1Tab.fontString.font[3]"), "OUTLINE")
        rt.scalar("C.Chat.TabsOutline = false; C.Chat.TabsMouseover = false; K.ChatApplyTabs()")
        self.assertEqual(rt.scalar("return ChatFrame1Tab.fontString.font[3]"), None)
        self.assertEqual(rt.scalar("return CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA"), 1)


BARS_PRELUDE = """
C.Chat = { Enable = true, ChatBar = false }
C.Media = { Blank = "Blank" }
SAY, YELL, WHISPER, PARTY, GUILD, OFFICER, EMOTE = "Say", "Yell", "Whisper", "Party", "Guild", "Officer", "Emote"
BATTLEGROUND, RAID, LOOT_ROLL = "BG", "Raid", "Roll"
BINDING_NAME_TOGGLECOMBATLOG = "Combat Log"
UNIT = nil
CreateFrame("Frame", "ChatFrame1", UIParent)
GameTooltip = { SetOwner = function() end, SetText = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
ChatFrame_OpenChat = function() end
ChatFrame_ReplyTell = function() end
UnitExists = function() return false end
UnitInBattleground = function() return false end
CanEditOfficerNote = function() return false end
CanViewOfficerNote = function() return false end
IsGuildLeader = function() return false end
local F = getmetatable(UIParent).__index
function F:RegisterForClicks() end
function F:SetHitRectInsets() end
function F:SetAttribute() end
a = nil
"""


class ChatBarsRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(BARS_PRELUDE)
        load(self.lua, "budsUI/Modules/Chat/ChatBars.lua")
        self.lua.execute("Fire('PLAYER_LOGIN'); Fire('PLAYER_ENTERING_WORLD')")

    def scalar(self, code):
        return self.lua.execute(code)


class ChatBarsTests(unittest.TestCase):
    def test_channel_bar_toggles_live(self):
        rt = ChatBarsRuntime()
        self.assertEqual(rt.scalar("return KkthnxUI_ChatBar == nil"), True)
        rt.scalar("C.Chat.ChatBar = true; K.ChatApplyBar()")
        self.assertTrue(rt.scalar("return KkthnxUI_ChatBar:IsShown()"))
        rt.scalar("C.Chat.ChatBar = false; K.ChatApplyBar()")
        self.assertFalse(rt.scalar("return KkthnxUI_ChatBar:IsShown()"))
        rt.scalar("C.Chat.ChatBar = true; K.ChatApplyBar()")
        self.assertTrue(rt.scalar("return KkthnxUI_ChatBar:IsShown()"))


SPAM_PRELUDE = """
C.Chat = { Enable = true, DamageMeterSpam = false }
Test.filters = {}
ChatFrame_AddMessageEventFilter = function(event, filter)
	Test.filters[event] = Test.filters[event] or {}
	table.insert(Test.filters[event], filter)
end
UIParent = UIParent
BY_SOURCE = "By source"
SetItemRef = function() end
ItemRefTooltip = CreateFrame("Frame", "ItemRefTooltip", UIParent)
ShowUIPanel = function() end
time = function() return 100 end
local _fmt = string.format
string.format = function(f, ...)
	return _fmt((f:gsub("%%(%d+)%$([ds])", "%%%2")), ...)
end
format = string.format
strsplit = string.split
strsplit = function(sep, str)
	local out = {}
	for part in string.gmatch(str, "([^" .. sep .. "]+)") do out[#out + 1] = part end
	return unpack(out)
end
"""


class ChatSpamMetersRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(SPAM_PRELUDE)
        load(self.lua, "budsUI/Modules/Chat/SpamageMeters.lua")
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)


class ChatSpamMetersTests(unittest.TestCase):
    def test_meter_spam_filter_toggles_live(self):
        rt = ChatSpamMetersRuntime()
        self.assertEqual(rt.scalar("return Test.filters['CHAT_MSG_CHANNEL'] ~= nil"), True)
        off = rt.scalar("return Test.filters['CHAT_MSG_CHANNEL'][1]"
                        "(nil, 'CHAT_MSG_CHANNEL', 'Recount - Test', 'Bob')")
        self.assertIsNone(off)
        rt.scalar("""
            C.Chat.DamageMeterSpam = true
            local a, b, c = Test.filters['CHAT_MSG_CHANNEL'][1](nil, 'CHAT_MSG_CHANNEL', 'Recount - Test', 'Bob')
            Test.lastResult = { a, b, c }
        """)
        self.assertEqual(rt.scalar("return Test.lastResult[1]"), False)
        self.assertEqual(rt.scalar("return Test.lastResult[3]"), "Bob")
        self.assertEqual(rt.scalar("return string.find(Test.lastResult[2], 'MergeSpamMeter') ~= nil"), True)


if __name__ == "__main__":
    unittest.main()
