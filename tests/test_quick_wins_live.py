"""Live config for the quick-win modules: PulseCD, Error, SpellID, Announcements."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]


def load(lua, path):
    code = (ROOT / path).read_text(encoding="utf-8-sig")
    lua.execute(code, "budsUI-0.7.1", lua.globals().Engine)


def base_runtime(prelude):
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
    lua.execute("""
        K.Scheduler = { After = function(delay, callback)
            Test.timers = Test.timers or {}
            Test.timers[#Test.timers + 1] = callback
        end }
        K.Noop = function() end
        function runTimers()
            local list = Test.timers or {}
            Test.timers = {}
            for i = 1, #list do list[i]() end
        end
    """)
    lua.execute(prelude)
    load(lua, "budsUI/Core/ConfigLive.lua")
    return lua


class PulseCDRuntime:
    def __init__(self):
        self.lua = base_runtime("""
            C.Position = { PulseCooldown = { "CENTER", UIParent, "CENTER", 0, 0 } }
            C.Media = {
                Font = "Font", Font_Size = 12, Font_Style = "OUTLINE",
                Blank = "Blank", Glow = "Glow", Backdrop_Color = { 0, 0, 0, 0.8 },
                Proc_Sound = "Sound.ogg",
            }
            C.PulseCD = { Enable = true, Size = 36, Threshold = 1.5, HoldTime = 0.5,
                AnimationScale = 1.4, Sound = false }
            K.NoScaleMult = 1
            K.pulse_ignored_spells = {}
            NUM_PET_ACTION_SLOTS = 10
            SlashCmdList = {}
            PlaySoundFile = function() end
            GetSpellTexture = function() return "tex" end
            tinsert, tremove, wipe = table.insert, table.remove, wipe or function(t) for k in pairs(t) do t[k] = nil end end
            function wipe(t) for k in pairs(t) do t[k] = nil end end
            IsInInstance = function() return false, "none" end
            GameTooltip = CreateFrame("Frame")
        """)
        load(self.lua, "budsUI/Modules/Misc/PulseCD.lua")
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)

    def notify(self, option):
        self.lua.execute("K.NotifyConfigChange('PulseCD', %r); runTimers()" % option)


class PulseCDLiveTests(unittest.TestCase):
    def test_size_applies_live(self):
        rt = PulseCDRuntime()
        self.assertEqual(rt.scalar("return PulseCDAnchor:GetWidth()"), 36)
        rt.scalar("C.PulseCD.Size = 48; C.PulseCD.Threshold = 2")
        rt.notify("Size")
        self.assertEqual(rt.scalar("return PulseCDAnchor:GetWidth()"), 48)
        self.assertEqual(rt.scalar("return PulseCDAnchor:GetHeight()"), 48)


class ErrorLiveTests(unittest.TestCase):
    def __init_port(self):
        pass


class ErrorRuntime:
    def __init__(self):
        self.lua = base_runtime("""
            C.Error = { White = false, Black = false, Combat = false }
            UIErrorsFrame = CreateFrame("Frame", "UIErrorsFrame", UIParent)
            UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
            Test.errors = {}
            function UIErrorsFrame:AddMessage(text) Test.errors[#Test.errors + 1] = text end
            SlashCmdList = {}
            L_INFO_ERRORS = ""
            InCombatLockdown = function() return Test.inCombat == true end
            ERR_INV_FULL = "inv full"
            ERR_QUEST_LOG_FULL = "ql"
            ERR_ITEM_MAX_COUNT = "max"
            ERR_NOT_ENOUGH_MONEY = "money"
            ERR_LOOT_MASTER_INV_FULL = "l1"
            ERR_LOOT_MASTER_OTHER = "l2"
            ERR_LOOT_MASTER_UNIQUE_ITEM = "l3"
            SPELL_FAILED_NO_COMBO_POINTS = "cp"
            SPELL_FAILED_TARGETS_DEAD = "td"
            SPELL_FAILED_SPELL_IN_PROGRESS = "sip"
            SPELL_FAILED_TARGET_AURASTATE = "ta"
            SPELL_FAILED_CASTER_AURASTATE = "ca"
            SPELL_FAILED_NO_ENDURANCE = "ne"
            SPELL_FAILED_BAD_TARGETS = "bt"
            SPELL_FAILED_NOT_MOUNTED = "nm"
            SPELL_FAILED_NOT_ON_TAXI = "nt"
            SPELL_FAILED_NOT_INFRONT = "nf"
            SPELL_FAILED_NOT_IN_CONTROL = "nic"
            SPELL_FAILED_MOVING = "mv"
            SPELL_FAILED_AURA_BOUNCED = "ab"
            SPELL_FAILED_CANT_DO_THAT_RIGHT_NOW = "ct"
            SPELL_FAILED_AFFECTING_COMBAT = "ac"
            ERR_ATTACK_FLEEING = "af"
            ERR_ITEM_COOLDOWN = "ic"
            ERR_GENERIC_NO_TARGET = "gnt"
            ERR_ABILITY_COOLDOWN = "abc"
            ERR_NO_ATTACK_TARGET = "nat"
            ERR_SPELL_COOLDOWN = "sc"
            ERR_OUT_OF_ENERGY = "oe"
            ERR_OUT_OF_RAGE = "or"
            ERR_OUT_OF_FOCUS = "of"
            ERR_OUT_OF_RUNES = "orn"
            ERR_OUT_OF_RUNIC_POWER = "orp"
            ERR_OUT_OF_MANA = "om"
            ERR_OUT_OF_POWER_DISPLAY = "opd"
            ERR_OUT_OF_RANGE = "oor"
            ERR_BADATTACKPOS = "bp"
            ERR_INVALID_ATTACK_TARGET = "iat"
            ERR_NOEMOTEWHILERUNNING = "nehr"
            ERR_NOT_EQUIPPABLE = "neq"
            ERR_NOT_IN_COMBAT = "nic2"
            ERR_MAIL_DATABASE_ERROR = "mde"
            OUT_OF_POWER_DISPLAY = "opd2"
            OUT_OF_ENERGY = "oe2"
            OUT_OF_FOCUS = "of2"
            OUT_OF_MANA = "om2"
            OUT_OF_RAGE = "or2"
            ERR_SPELL_OUT_OF_RANGE = "soor"
            ERR_TOO_FAR_TO_INTERACT = "tfti"
        """)
        load(self.lua, "budsUI/Config/Filters/Errors.lua")
        load(self.lua, "budsUI/Modules/Blizzard/Errors.lua")
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)

    def notify(self):
        self.lua.execute("K.NotifyConfigChange('Error', 'White'); runTimers()")


class ErrorLiveTests(unittest.TestCase):
    def test_white_filter_toggles_live(self):
        rt = ErrorRuntime()
        self.assertEqual(rt.scalar("return Test.frames and 1 or 1"), 1)
        # Error filter inactive by default: UIErrorsFrame keeps the event.
        self.assertEqual(rt.scalar("return UIErrorsFrame:IsEventRegistered('UI_ERROR_MESSAGE')"), True)
        rt.scalar("C.Error.White = true")
        rt.notify()
        self.assertEqual(rt.scalar("return UIErrorsFrame:IsEventRegistered('UI_ERROR_MESSAGE')"), False)
        self.assertEqual(rt.scalar("return _G.K.White_List['inv full']"), True)
        rt.scalar("C.Error.White = false")
        rt.notify()
        self.assertEqual(rt.scalar("return UIErrorsFrame:IsEventRegistered('UI_ERROR_MESSAGE')"), True)


SPELLID_PRELUDE = """
C.Tooltip = { Enable = true, SpellID = false }
C.Aura = { CastBy = true }
L_TOOLTIP_ITEM_ID = "Item ID"
L_TOOLTIP_SPELL_ID = "Spell ID"
L_TOOLTIP_NPC_ID = "NPC ID"
UnitGUID = function(unit) return Test.guid end
UnitIsPlayer = function() return Test.isPlayer end
UnitExists = function() return Test.mouseover end
GetMouseFocus = function() return nil end
SlashCmdList = {}
hooksecurefunc = function(target, key, cb)
    if type(target) == "table" and key and cb then
        local orig = target[key]
        target[key] = function(self, ...)
            if orig then return orig(self, ...) end
        end
    end
end
function GameTooltipSpell_Fake() end
GameTooltip = CreateFrame("Frame", "GameTooltip", UIParent)
GameTooltip:SetScript("OnTooltipSetSpell", nil)
function GameTooltip:GetUnit() return Test.unitName, Test.unit end
function GameTooltip:NumLines() return 0 end
ItemRefTooltip = CreateFrame("Frame", "ItemRefTooltip", UIParent)
ItemRefShoppingTooltip1 = CreateFrame("Frame", "ItemRefShoppingTooltip1", UIParent)
ItemRefShoppingTooltip2 = CreateFrame("Frame", "ItemRefShoppingTooltip2", UIParent)
ShoppingTooltip1 = CreateFrame("Frame", "ShoppingTooltip1", UIParent)
ShoppingTooltip2 = CreateFrame("Frame", "ShoppingTooltip2", UIParent)
SetItemRef = function() end
"""


class SpellIDRuntime:
    def __init__(self):
        self.lua = base_runtime(SPELLID_PRELUDE)
        load(self.lua, "budsUI/Modules/Tooltip/SpellID.lua")
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)


class SpellIDLiveTests(unittest.TestCase):
    def test_hooks_install_when_enabled_live(self):
        rt = SpellIDRuntime()
        self.assertIsNone(rt.scalar("return GameTooltip:GetScript('OnTooltipSetSpell')"))
        rt.scalar("C.Tooltip.SpellID = true; K.NotifyConfigChange('Tooltip', 'SpellID'); runTimers()")
        self.assertIsNotNone(rt.scalar("return GameTooltip:GetScript('OnTooltipSetSpell')"))

    def test_master_enable_toggles_hooks_live(self):
        rt = SpellIDRuntime()
        rt.scalar("C.Tooltip.Enable = false; C.Tooltip.SpellID = true; K.SpellID_Apply()")
        self.assertIsNone(rt.scalar("return GameTooltip:GetScript('OnTooltipSetSpell')"))
        rt.scalar("C.Tooltip.Enable = true; K.NotifyConfigChange('Tooltip', 'Enable'); runTimers()")
        self.assertIsNotNone(rt.scalar("return GameTooltip:GetScript('OnTooltipSetSpell')"))

    def test_npc_id_is_added_to_unit_tooltip(self):
        rt = SpellIDRuntime()
        rt.scalar("C.Tooltip.SpellID = true; K.SpellID_Apply()")
        rt.scalar("Test.unit = 'mouseover'; Test.unitName = 'Mob'; Test.guid = '0xF1300001ABCD0'; Test.isPlayer = false; Test.mouseover = true")
        rt.scalar("GameTooltip:GetScript('OnTooltipSetUnit')(GameTooltip)")
        line = rt.scalar("return GameTooltip.lines[1] and GameTooltip.lines[1][1] or nil")
        self.assertIn("NPC ID", line)
        self.assertIn("427", line)
        self.assertEqual(rt.scalar("return GameTooltip.lines[1][2]"), "")
        rt.scalar("Test.unit = 'mouseover'; Test.isPlayer = true; GameTooltip.lines = {}")
        rt.scalar("GameTooltip:GetScript('OnTooltipSetUnit')(GameTooltip)")
        self.assertIsNone(rt.scalar("return GameTooltip.lines[1]"))


INTERRUPT_PRELUDE = """
C.Announcements = { Interrupt = true }
Test.interruptRegistered = 0
local F = getmetatable(UIParent).__index
function F:RegisterEvent(event)
    self.events[event] = true
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        Test.interruptRegistered = Test.interruptRegistered + 1
    end
end
function F:UnregisterEvent(event)
    if self.events[event] and event == "COMBAT_LOG_EVENT_UNFILTERED" then
        Test.interruptRegistered = Test.interruptRegistered - 1
    end
    self.events[event] = nil
end
CreateFrame("Frame", "RaidWarningFrame", UIParent)
L_ANNOUNCE_INTERRUPTED = "Interrupted"
K.CheckChat = function() return "PARTY" end
CheckInteractDistance = function() return true end
SendChatMessage = function() end
GetSpellInfo = function() return "Spell" end
UnitGUID = function() return "guid" end
"""


class InterruptRuntime:
    def __init__(self):
        self.lua = base_runtime(INTERRUPT_PRELUDE)
        load(self.lua, "budsUI/Modules/Announcements/Interrupt.lua")
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def scalar(self, code):
        return self.lua.execute(code)


class InterruptLiveTests(unittest.TestCase):
    def test_event_registers_and_unregisters_live(self):
        rt = InterruptRuntime()
        self.assertEqual(rt.scalar("return Test.interruptRegistered"), 1)
        rt.scalar("C.Announcements.Interrupt = false; K.NotifyConfigChange('Announcements', 'Interrupt'); runTimers()")
        self.assertEqual(rt.scalar("return Test.interruptRegistered"), 0)
        rt.scalar("C.Announcements.Interrupt = true; K.NotifyConfigChange('Announcements', 'Interrupt'); runTimers()")
        self.assertEqual(rt.scalar("return Test.interruptRegistered"), 1)


if __name__ == "__main__":
    unittest.main()
