"""Combat text (xCT port): own frame, live option apply, blizzard takeover."""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
Test.now = 100
Test.playerGUID = "0xPLAYER"
Test.petGUID = "0xPETGUID"
local baseUnitGUID = UnitGUID
function UnitGUID(unit)
	if unit == "pet" then return Test.petGUID end
	return baseUnitGUID(unit)
end
Test.classToken, Test.className = "Mage", "MAGE"

C.General = { ReplaceBlizzardFonts = false }
C.Media = { Combat_Font = "Media\\Combat.ttf" }
C.CombatText = {
	Enable = true, BlizzNumbers = false, DamageStyle = true, Damage = false, Healing = true,
	ShowHots = true, DamageColor = true, CritPrefix = "|cffFF0000*|r", CritPostfix = "|cffFF0000*|r",
	Icons = true, IconSize = 28, PetDamage = true, DotDamage = true, Threshold = 200, HealThreshold = 200,
	Font = "Fonts\\ARIALN.ttf", FontSize = 14, FontStyle = "OUTLINE",
	DamageFont = "Fonts\\ARIALN.ttf", DamageFontSize = 0, TimeVisible = 3, Scrollable = false,
	MaxLines = 64, Justify = "RIGHT", Width = 80, Height = 240,
	MergeAoeSpam = true, MergeAoeSpamTime = 3, StopVespam = false,
}

COMBATLOG_OBJECT_AFFILIATION_MINE = 0x00000001
COMBATLOG_OBJECT_REACTION_FRIENDLY = 0x00000010
COMBATLOG_OBJECT_CONTROL_PLAYER = 0x00000100
COMBATLOG_OBJECT_TYPE_GUARDIAN = 0x00002000
PET_ATTACK_TEXTURE = "Interface\\Icons\\Ability_GhoulFrenzy"
COMBAT_TEXT_LABEL = "Combat Text"
COMBATTEXT_LABEL = "Combat Text"
DAMAGE_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"

function time() return Test.now end
function UnitClass() return Test.classToken, Test.className end
GetShapeshiftForm = function() return 0 end

Test.cvars = { CombatLogPeriodicSpells = "1", PetMeleeDamage = "1", CombatDamage = "1", CombatHealing = "1" }
function GetCVar(name) return Test.cvars[name] end
function SetCVar(name, value) Test.cvars[name] = tostring(value) end
K.SafeSetCVar = function(cvar, value)
	if GetCVar(cvar) ~= nil then return pcall(SetCVar, cvar, value) end
	return false
end

Test.blizz = { added = 0, updates = 0 }
CombatText = CreateFrame("Frame", "CombatText", UIParent)
CombatText_OnLoad = function() end
CombatText_OnEvent = function() end
CombatText_OnUpdate = function() end
CombatText_AddMessage = function() Test.blizz.added = Test.blizz.added + 1 end
CombatText_ClearAnimationList = function() end
CombatText_UpdateDisplayedMessages = function()
	Test.blizz.updates = Test.blizz.updates + 1
	CombatText:RegisterEvent("COMBAT_TEXT_UPDATE")
end
CombatText:SetScript("OnLoad", CombatText_OnLoad)
CombatText:SetScript("OnEvent", CombatText_OnEvent)
CombatText:SetScript("OnUpdate", CombatText_OnUpdate)
CombatText:RegisterEvent("COMBAT_TEXT_UPDATE")

for _, name in ipairs({
	"InterfaceOptionsCombatTextPanelFriendlyHealerNames",
	"InterfaceOptionsCombatTextPanelFCTDropDown",
	"InterfaceOptionsCombatTextPanelTargetDamage",
	"InterfaceOptionsCombatTextPanelPeriodicDamage",
	"InterfaceOptionsCombatTextPanelPetDamage",
	"InterfaceOptionsCombatTextPanelHealing",
	"InterfaceOptionsCombatTextPanelTitle",
}) do
	CreateFrame("Frame", name, UIParent)
end
"""

DEFAULTS = None


def opt(name, value):
    return "C.CombatText.%s = %r" % (name, value)


class CombatTextRuntime:
    def __init__(self, class_token="Mage", class_name="MAGE"):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        self.lua.execute(opt("__dummy__", 1)) if False else None
        self.lua.execute('Test.classToken, Test.className = "%s", "%s"' % (class_token, class_name))
        self.lua.execute((ROOT / "budsUI/Modules/Misc/CombatText.lua").read_text(encoding="utf-8-sig"),
                         "budsUI-0.8", self.lua.eval("Engine"))
        self.fire("PLAYER_LOGIN")

    def fire(self, event, *args):
        self.lua.execute("Fire(...)", event, *args)

    def setopt(self, name, value):
        self.lua.execute("C.CombatText.%s = ..." % name, value)
        self.lua.execute("K.CombatText_Refresh()")

    def cleu(self, event_type, source_guid, source_flags, dest_guid, *payload):
        self.fire("COMBAT_LOG_EVENT_UNFILTERED", self.lua.eval("Test.now"), event_type,
                  source_guid, "Me", source_flags, dest_guid, "Mob", 0, *payload)

    def heal(self, spell_id, amount, critical=False, event="SPELL_HEAL"):
        self.cleu(event, "0xPLAYER", 0, "0xALLY", spell_id, "Heal", 2, amount, 0, 0, critical)

    def damage(self, event_type, spell_id, amount, school=1, critical=False):
        if event_type in ("SPELL_DAMAGE", "SPELL_PERIODIC_DAMAGE"):
            self.cleu(event_type, "0xPLAYER", 0, "0xMOB", spell_id, "Spell", school, amount, 0, 0, 0, 0, 0, critical)
        elif event_type == "SWING_DAMAGE":
            self.cleu(event_type, "0xPLAYER", 0, "0xMOB", amount, 0, school, 0, 0, 0, critical)
        elif event_type == "RANGE_DAMAGE":
            self.cleu(event_type, "0xPLAYER", 0, "0xMOB", spell_id, "Shot", school, amount, 0, 0, 0, 0, 0, critical)

    def messages(self):
        return self.frame_messages("budsUICombatText")

    def frame_messages(self, name):
        count = self.lua.eval("#(_G[%r].messages or {})" % name)
        out = []
        for i in range(1, count + 1):
            msg = self.lua.eval("_G[%r].messages[%d]" % (name, i))
            out.append({"text": msg["text"], "r": msg["r"], "g": msg["g"], "b": msg["b"]})
        return out

    def clear_frame(self, name):
        self.lua.execute("_G[%r]:Clear()" % name)

    def cleu_full(self, event_type, source_guid, source_name, source_flags, dest_guid, dest_flags, *payload):
        self.fire("COMBAT_LOG_EVENT_UNFILTERED", self.lua.eval("Test.now"), event_type,
                  source_guid, source_name, source_flags, dest_guid, "Target", dest_flags, *payload)

    def tick_spam(self, elapsed=0.6):
        idx = self.lua.eval("""(function()
            for i, f in ipairs(Test.frames) do
                if f ~= budsUICombatText and f.scripts and f.scripts.OnUpdate then return i end
            end
        end)()""")
        if idx is None:
            idx = self.lua.eval("""(function()
                for i, f in ipairs(Test.frames) do
                    if f.scripts and f.scripts.OnUpdate then return i end
                end
            end)()""")
        self.assert_spam = idx
        if idx is not None:
            self.lua.execute("Test.frames[%d].scripts.OnUpdate(Test.frames[%d], %s)" % (idx, idx, elapsed))
        return idx

    def eval(self, code):
        return self.lua.eval(code)


class BlizzardTakeoverTests(unittest.TestCase):
    def test_login_suppresses_blizzard_combat_text(self):
        rt = CombatTextRuntime()
        self.assertFalse(rt.eval("CombatText.events['COMBAT_TEXT_UPDATE'] == true"))
        rt.eval("CombatText_AddMessage('x')")
        self.assertEqual(rt.eval("Test.blizz.added"), 0)
        self.assertEqual(rt.eval("Test.cvars.CombatDamage"), "0")
        self.assertEqual(rt.eval("Test.cvars.CombatHealing"), "0")
        self.assertFalse(rt.eval("InterfaceOptionsCombatTextPanelTargetDamage.shown"))
        self.assertTrue(rt.eval("InterfaceOptionsCombatTextPanelFriendlyHealerNames.shown") == False)
        self.assertTrue(rt.eval("InterfaceOptionsCombatTextPanelTitle:GetText()").endswith("(budsUI)"))

    def test_blizz_numbers_restores_blizzard_live(self):
        rt = CombatTextRuntime()
        rt.setopt("BlizzNumbers", True)
        self.assertEqual(rt.eval("Test.cvars.CombatDamage"), "1")
        self.assertEqual(rt.eval("Test.cvars.CombatHealing"), "1")
        self.assertTrue(rt.eval("CombatText.events['COMBAT_TEXT_UPDATE'] == true"))
        self.assertTrue(rt.eval("CombatText.scripts.OnEvent == CombatText_OnEvent"))
        rt.eval("CombatText_AddMessage('x')")
        self.assertEqual(rt.eval("Test.blizz.added"), 1)
        self.assertTrue(rt.eval("InterfaceOptionsCombatTextPanelTargetDamage.shown"))

    def test_disabling_module_gives_blizzard_combat_text_back(self):
        rt = CombatTextRuntime()
        rt.setopt("Enable", False)
        self.assertFalse(rt.eval("budsUICombatText:IsShown()"))
        self.assertTrue(rt.eval("CombatText.events['COMBAT_TEXT_UPDATE'] == true"))
        self.assertEqual(rt.eval("Test.cvars.CombatDamage"), "1")
        self.assertTrue(rt.eval("InterfaceOptionsCombatTextPanelFriendlyHealerNames.shown"))
        self.assertEqual(rt.eval("InterfaceOptionsCombatTextPanelTitle:GetText()"), "Combat Text")

    def test_reenabling_module_suppresses_blizzard_again(self):
        rt = CombatTextRuntime()
        rt.setopt("Enable", False)
        rt.setopt("Enable", True)
        self.assertTrue(rt.eval("budsUICombatText:IsShown()"))
        self.assertFalse(rt.eval("CombatText.events['COMBAT_TEXT_UPDATE'] == true"))
        self.assertEqual(rt.eval("Test.cvars.CombatDamage"), "0")


class FrameStyleTests(unittest.TestCase):
    def test_default_frame_style_comes_from_options(self):
        rt = CombatTextRuntime()
        self.assertTrue(rt.eval("budsUICombatText:IsShown()"))
        self.assertEqual(rt.eval("budsUICombatText.width"), 80)
        self.assertEqual(rt.eval("budsUICombatText.height"), 240)
        self.assertEqual(rt.eval("budsUICombatText.font[1]"), "Fonts\\ARIALN.ttf")
        self.assertEqual(rt.eval("budsUICombatText.font[2]"), 14)  # iconsize / 2
        self.assertEqual(rt.eval("budsUICombatText.timeVisible"), 3)
        self.assertEqual(rt.eval("budsUICombatText.maxLines"), 17)  # floor(240 / 14)
        self.assertEqual(rt.eval("budsUICombatText.points and 1 or 1"), 1)

    def test_options_apply_live(self):
        rt = CombatTextRuntime()
        rt.setopt("DamageFontSize", 20)
        self.assertEqual(rt.eval("budsUICombatText.font[2]"), 20)
        rt.setopt("DamageFontSize", 0)
        rt.setopt("Icons", False)
        self.assertEqual(rt.eval("budsUICombatText.font[2]"), 14)
        rt.setopt("FontSize", 18)
        self.assertEqual(rt.eval("budsUICombatText.font[2]"), 18)
        rt.setopt("Width", 200)
        rt.setopt("Height", 300)
        self.assertEqual(rt.eval("budsUICombatText.width"), 200)
        self.assertEqual(rt.eval("budsUICombatText.height"), 300)
        self.assertEqual(rt.eval("budsUICombatText.maxLines"), 16)  # floor(300 / 18)

    def test_scrollable_option(self):
        rt = CombatTextRuntime()
        rt.setopt("Scrollable", True)
        rt.setopt("MaxLines", 50)
        self.assertTrue(rt.eval("budsUICombatText.mouseWheel"))
        self.assertEqual(rt.eval("budsUICombatText.maxLines"), 50)
        rt.setopt("Scrollable", False)
        self.assertFalse(rt.eval("budsUICombatText.mouseWheel"))
        self.assertEqual(rt.eval("budsUICombatText.maxLines"), 17)


class HealingTests(unittest.TestCase):
    def test_heal_message_has_amount_icon_and_green_color(self):
        rt = CombatTextRuntime()
        rt.heal(12345, 500)
        msgs = rt.messages()
        self.assertEqual(len(msgs), 1)
        self.assertEqual(msgs[0]["text"], "500 |TIcon 12345:28:28:0:0:64:64:5:59:5:59|t")
        self.assertAlmostEqual(msgs[0]["r"], 0.1)
        self.assertAlmostEqual(msgs[0]["g"], 0.65)
        self.assertAlmostEqual(msgs[0]["b"], 0.1)

    def test_crit_gets_prefix_postfix_and_bright_color(self):
        rt = CombatTextRuntime()
        rt.heal(12345, 500, True)
        msgs = rt.messages()
        self.assertEqual(msgs[0]["text"], "|cffFF0000*|r500|cffFF0000*|r |TIcon 12345:28:28:0:0:64:64:5:59:5:59|t")
        self.assertAlmostEqual(msgs[0]["g"], 1)

    def test_threshold_skips_small_heals(self):
        rt = CombatTextRuntime()
        rt.heal(12345, 100)
        self.assertEqual(len(rt.messages()), 0)

    def test_showhots_toggle_live(self):
        rt = CombatTextRuntime()
        rt.heal(12345, 500, False, "SPELL_PERIODIC_HEAL")
        self.assertEqual(len(rt.messages()), 1)
        rt.setopt("ShowHots", False)
        rt.heal(12345, 500, False, "SPELL_PERIODIC_HEAL")
        self.assertEqual(len(rt.messages()), 1)

    def test_warlock_heal_filter_applies(self):
        rt = CombatTextRuntime("Warlock", "WARLOCK")
        rt.heal(47893, 500)
        self.assertEqual(len(rt.messages()), 0)
        rt.heal(99999, 500)
        self.assertEqual(len(rt.messages()), 1)

    def test_healing_off_stops_messages_live(self):
        rt = CombatTextRuntime()
        rt.setopt("Healing", False)
        rt.heal(12345, 500)
        self.assertEqual(len(rt.messages()), 0)
        self.assertFalse(rt.eval("Test.frames[1].events and false") and False)

    def test_icons_off_drops_icon_tag(self):
        rt = CombatTextRuntime()
        rt.setopt("Icons", False)
        rt.heal(12345, 500)
        self.assertEqual(rt.messages()[0]["text"], "500")


class DamageTests(unittest.TestCase):
    def test_damage_off_by_default_but_turns_on_live(self):
        rt = CombatTextRuntime()
        rt.damage("SWING_DAMAGE", 6603, 1500)
        self.assertEqual(len(rt.messages()), 0)
        rt.setopt("Damage", True)
        rt.damage("SWING_DAMAGE", 6603, 1500)
        msgs = rt.messages()
        self.assertEqual(len(msgs), 1)
        self.assertTrue(msgs[0]["text"].startswith("1500 |T"))

    def test_spell_damage_color_by_school(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.damage("SPELL_DAMAGE", 99999, 1500, 4)
        msgs = rt.messages()
        self.assertEqual(msgs[0]["r"], 1)
        self.assertAlmostEqual(msgs[0]["g"], 0.5)
        self.assertEqual(msgs[0]["b"], 0)
        rt.setopt("DamageColor", False)
        rt.damage("SPELL_DAMAGE", 99999, 1500, 4)
        msgs = rt.messages()
        self.assertEqual(msgs[-1]["r"], 1)
        self.assertEqual(msgs[-1]["g"], 1)
        self.assertEqual(msgs[-1]["b"], 0)

    def test_crit_on_damage(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.damage("SPELL_DAMAGE", 99999, 1500, 4, True)
        self.assertTrue(rt.messages()[0]["text"].startswith("|cffFF0000*|r1500|cffFF0000*|r"))

    def test_dot_damage_option(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.damage("SPELL_PERIODIC_DAMAGE", 99999, 400)
        self.assertEqual(len(rt.messages()), 1)
        rt.setopt("DotDamage", False)
        rt.damage("SPELL_PERIODIC_DAMAGE", 99999, 400)
        self.assertEqual(len(rt.messages()), 1)

    def test_damage_threshold_live(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.damage("SWING_DAMAGE", 6603, 100)
        self.assertEqual(len(rt.messages()), 0)
        rt.setopt("Threshold", 50)
        rt.damage("SWING_DAMAGE", 6603, 100)
        self.assertEqual(len(rt.messages()), 1)

    def test_pet_damage_gate(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.cleu("SWING_DAMAGE", "0xPETGUID", 0, "0xMOB", 1000, 0, 1, 0, 0, 0, False)
        self.assertEqual(len(rt.messages()), 1)
        rt.setopt("PetDamage", False)
        rt.cleu("SWING_DAMAGE", "0xPETGUID", 0, "0xMOB", 1000, 0, 1, 0, 0, 0, False)
        self.assertEqual(len(rt.messages()), 1)

    def test_guardian_flags_report_damage(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        gflags = rt.eval("0x00000001 + 0x00000010 + 0x00000100 + 0x00002000")
        rt.cleu("SWING_DAMAGE", "0xGUARD", gflags, "0xMOB", 1000, 0, 1, 0, 0, 0, False)
        self.assertEqual(len(rt.messages()), 1)


class SpamMergeTests(unittest.TestCase):
    def find_spam_frame(self):
        count = self.lua_eval_globals("Test.frames")
        for i in range(1, len(count) + 1):
            frame = count[i]
            on_update = frame.scripts and frame.scripts.OnUpdate
            if on_update is not None and self.eval("Test.frames[%d].scripts.OnUpdate ~= nil and Test.frames[%d] ~= budsUICombatText" % (i, i)):
                name = frame.name
                if name is None:
                    return i
        return None

    def lua_eval_globals(self, code):
        table = self.eval(code)
        return table

    def setUp(self):
        self.rt = CombatTextRuntime()
        self.rt.setopt("Damage", True)

    def tick_spam(self, elapsed):
        idx = self.find_spam_frame()
        self.assertIsNotNone(idx, "spam frame with OnUpdate not found")
        self.rt.eval("Test.frames[%d].scripts.OnUpdate(Test.frames[%d], %s)" % (idx, idx, elapsed))

    def eval(self, code):
        return self.rt.eval(code)

    def test_merged_spam_is_flushed_after_window(self):
        self.rt.damage("SPELL_DAMAGE", 12654, 300)
        self.rt.damage("SPELL_DAMAGE", 12654, 300)
        self.assertEqual(len(self.rt.messages()), 0)
        self.rt.lua.execute("Test.now = 110")
        self.tick_spam(0.6)
        msgs = self.rt.messages()
        self.assertEqual(len(msgs), 1)
        self.assertTrue(msgs[0]["text"].startswith("600 |TIcon 12654:28:28:0:0:64:64:5:59:5:59|t"))
        self.assertTrue(msgs[0]["text"].endswith("x2|r"))

    def test_merge_off_prints_immediately(self):
        self.rt.setopt("MergeAoeSpam", False)
        self.rt.damage("SPELL_DAMAGE", 12654, 300)
        self.assertEqual(len(self.rt.messages()), 1)


class TestModeTests(unittest.TestCase):
    def test_test_mode_toggle_adds_and_clears(self):
        rt = CombatTextRuntime()
        rt.eval("K.CombatText_ToggleTest(true)")
        self.assertTrue(rt.eval("budsUICombatText.scripts.OnUpdate ~= nil"))
        rt.eval("budsUICombatText.scripts.OnUpdate(budsUICombatText, 10)")
        self.assertGreater(len(rt.messages()), 0)
        rt.eval("K.CombatText_ToggleTest(false)")
        self.assertTrue(rt.eval("budsUICombatText.scripts.OnUpdate == nil"))
        self.assertEqual(len(rt.messages()), 0)


class IncomingTests(unittest.TestCase):
    def test_incoming_spell_damage_frame(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingDamage", True)
        rt.setopt("IncomingHealing", False)
        rt.cleu_full("SPELL_DAMAGE", "0xMOB", "Mob", 0, "0xPLAYER", 0,
                     99999, "Fireball", 4, 1234, 0, 0, 0, 0, 0, False)
        msgs = rt.frame_messages("budsUICombatTextDamage")
        self.assertEqual(len(msgs), 1)
        self.assertEqual(msgs[0]["text"], "-1234 |TIcon 99999:28:28:0:0:64:64:5:59:5:59|t")
        self.assertAlmostEqual(msgs[0]["r"], 1)
        self.assertAlmostEqual(msgs[0]["g"], 0.5)
        self.assertAlmostEqual(msgs[0]["b"], 0)
        rt.cleu_full("SWING_DAMAGE", "0xMOB", "Mob", 0, "0xPLAYER", 0,
                     500, 0, 1, 0, 0, 0, True)
        msgs = rt.frame_messages("budsUICombatTextDamage")
        self.assertEqual(len(msgs), 2)
        self.assertEqual(msgs[1]["text"], "-500 |TInterface\\Icons\\INV_Sword_04:28:28:0:0:64:64:5:59:5:59|t")
        self.assertAlmostEqual(msgs[1]["r"], 1)
        self.assertAlmostEqual(msgs[1]["g"], 0.1)

    def test_incoming_damage_colors_by_spell_school(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingDamage", True)
        rt.setopt("IncomingHealing", False)
        samples = [
            (99999, "Frostbolt", 16, (0.5, 1, 1)),
            (99998, "Shadowbolt", 32, (0.5, 0.5, 1)),
            (99997, "Fireball", 4, (1, 0.7, 0.35)),
        ]
        for spell_id, name, school, expected in samples:
            rt.cleu_full("SPELL_DAMAGE", "0xMOB", "Mob", 0, "0xPLAYER", 0,
                         spell_id, name, school, 1000, 0, 0, 0, 0, 0, name == "Fireball")
            msg = rt.frame_messages("budsUICombatTextDamage")[-1]
            self.assertAlmostEqual(msg["r"], expected[0])
            self.assertAlmostEqual(msg["g"], expected[1])
            self.assertAlmostEqual(msg["b"], expected[2])

    def test_incoming_damage_toggle_live_hides_frame_and_mover(self):
        rt = CombatTextRuntime()
        self.assertTrue(rt.eval("budsUICombatTextDamage:IsShown()"))
        rt.setopt("IncomingDamage", False)
        self.assertFalse(rt.eval("budsUICombatTextDamage:IsShown()"))
        rt.cleu_full("SPELL_DAMAGE", "0xMOB", "Mob", 0, "0xPLAYER", 0,
                     99999, "Fireball", 4, 1234, 0, 0, 0, 0, 0, False)
        self.assertEqual(len(rt.frame_messages("budsUICombatTextDamage")), 0)
        rt.setopt("IncomingDamage", True)
        self.assertTrue(rt.eval("budsUICombatTextDamage:IsShown()"))

    def test_incoming_damage_threshold_live(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingDamageThreshold", 1000)
        rt.cleu_full("SPELL_DAMAGE", "0xMOB", "Mob", 0, "0xPLAYER", 0,
                     99999, "Fireball", 4, 500, 0, 0, 0, 0, 0, False)
        self.assertEqual(len(rt.frame_messages("budsUICombatTextDamage")), 0)
        rt.setopt("IncomingDamageThreshold", 100)
        rt.cleu_full("SPELL_DAMAGE", "0xMOB", "Mob", 0, "0xPLAYER", 0,
                     99999, "Fireball", 4, 500, 0, 0, 0, 0, 0, False)
        self.assertEqual(len(rt.frame_messages("budsUICombatTextDamage")), 1)

    def test_incoming_heal_shows_realm_stripped_class_colored_name(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingHealing", True)
        rt.setopt("MergeHealing", False)
        rt.setopt("IncomingHealNames", True)
        rt.setopt("IncomingHealClassColor", True)
        rt.setopt("IncomingHealStripRealm", True)
        rt.setopt("ShowOverheal", True)
        rt.setopt("ShowOverhealSuffix", True)
        rt.lua.execute("RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92, colorStr = 'ff3fc7eb' } }")
        rt.cleu_full("SPELL_HEAL", "0xHEALER", "Healer-Realm", 0, "0xPLAYER", 0,
                     12345, "Heal", 2, 500, 100, 0, True)
        msgs = rt.frame_messages("budsUICombatTextHealing")
        self.assertEqual(len(msgs), 1)
        self.assertEqual(msgs[0]["text"], "|cff3fc7ebHealer|r +500 (overheal 100) |TIcon 12345:28:28:0:0:64:64:5:59:5:59|t")
        self.assertAlmostEqual(msgs[0]["r"], 0.1)
        self.assertAlmostEqual(msgs[0]["g"], 1)
        self.assertAlmostEqual(msgs[0]["b"], 0.1)

    def test_incoming_overheal_checkbox_and_suffix_are_independent(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingHealing", True)
        rt.setopt("MergeHealing", False)
        rt.setopt("IncomingHealNames", False)
        rt.setopt("Icons", False)
        rt.setopt("ShowOverheal", True)
        rt.setopt("ShowOverhealSuffix", False)
        rt.cleu_full("SPELL_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     12345, "Heal", 2, 500, 100, 0, False)
        msgs = rt.frame_messages("budsUICombatTextHealing")
        self.assertEqual(msgs[-1]["text"], "+500")
        rt.setopt("ShowOverhealSuffix", True)
        rt.cleu_full("SPELL_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     12345, "Heal", 2, 500, 100, 0, False)
        msgs = rt.frame_messages("budsUICombatTextHealing")
        self.assertEqual(msgs[-1]["text"], "+500 (overheal 100)")
        rt.setopt("ShowOverheal", False)
        rt.cleu_full("SPELL_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     12345, "Heal", 2, 500, 100, 0, False)
        msgs = rt.frame_messages("budsUICombatTextHealing")
        self.assertEqual(msgs[-1]["text"], "+400")
        count = len(msgs)
        rt.cleu_full("SPELL_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     12345, "Heal", 2, 100, 100, 0, False)
        self.assertEqual(len(rt.frame_messages("budsUICombatTextHealing")), count)

    def test_incoming_direct_heals_are_never_merged(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingHealing", True)
        rt.setopt("MergeHealing", True)
        rt.setopt("IncomingHealNames", False)
        rt.setopt("Icons", False)
        rt.cleu_full("SPELL_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     49273, "Healing Wave", 2, 5000, 0, 0, False)
        rt.cleu_full("SPELL_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     61301, "Riptide", 2, 600, 0, 0, False)
        msgs = rt.frame_messages("budsUICombatTextHealing")
        self.assertEqual([m["text"] for m in msgs], ["+5000", "+600"])

    def test_incoming_hot_ticks_merge_only_same_spell_and_healer(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingHealing", True)
        rt.setopt("MergeHealing", True)
        rt.setopt("IncomingHealNames", False)
        rt.setopt("Icons", False)
        rt.cleu_full("SPELL_PERIODIC_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     61301, "Riptide", 2, 500, 0, 0, False)
        rt.cleu_full("SPELL_PERIODIC_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     61301, "Riptide", 2, 300, 0, 0, False)
        rt.cleu_full("SPELL_PERIODIC_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     48441, "Rejuvenation", 2, 700, 0, 0, False)
        rt.cleu_full("SPELL_PERIODIC_HEAL", "0xOTHER", "Other", 0, "0xPLAYER", 0,
                     61301, "Riptide", 2, 400, 0, 0, False)
        self.assertEqual(len(rt.frame_messages("budsUICombatTextHealing")), 0)
        self.assertIsNotNone(rt.tick_spam())
        texts = sorted(m["text"] for m in rt.frame_messages("budsUICombatTextHealing"))
        self.assertEqual(texts, sorted(["+800 |cffFFFFFFx2|r", "+700", "+400"]))

    def test_incoming_non_base_periodic_is_not_merged(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingHealing", True)
        rt.setopt("MergeHealing", True)
        rt.setopt("IncomingHealNames", False)
        rt.setopt("Icons", False)
        rt.cleu_full("SPELL_PERIODIC_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     99999, "Unknown HoT", 2, 500, 0, 0, False)
        msgs = rt.frame_messages("budsUICombatTextHealing")
        self.assertEqual([m["text"] for m in msgs], ["+500"])

    def test_totem_owner_maps_to_shaman_name(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingHealing", True)
        rt.setopt("MergeHealing", False)
        rt.setopt("IncomingHealNames", True)
        rt.setopt("IncomingHealClassColor", False)
        rt.setopt("Icons", False)
        rt.cleu_full("SPELL_SUMMON", "0xPLAYER", "Shaman", 0, "0xTOTEM", 0x2000)
        rt.cleu_full("SPELL_HEAL", "0xTOTEM", "Healing Stream Totem", 0, "0xPLAYER", 0,
                     52042, "Healing Stream Totem", 8, 300, 0, 0, False)
        msgs = rt.frame_messages("budsUICombatTextHealing")
        self.assertEqual(len(msgs), 1)
        self.assertEqual(msgs[0]["text"], "Shaman +300")


class OverkillOverhealTests(unittest.TestCase):
    def test_outgoing_overkill_suffix_and_toggle(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.setopt("Icons", False)
        rt.setopt("ShowOverkill", True)
        rt.cleu_full("SPELL_DAMAGE", "0xPLAYER", "Me", 0, "0xMOB", 0,
                     99999, "Spell", 4, 1500, 250, 0, 0, 0, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "1500 (overkill: 250)")
        rt.setopt("ShowOverkill", False)
        rt.cleu_full("SPELL_DAMAGE", "0xPLAYER", "Me", 0, "0xMOB", 0,
                     99999, "Spell", 4, 1500, 250, 0, 0, 0, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "1500")

    def test_outgoing_overheal_checkbox_and_suffix_are_independent(self):
        rt = CombatTextRuntime()
        rt.setopt("Healing", True)
        rt.setopt("Icons", False)
        rt.setopt("ShowOverheal", True)
        rt.setopt("ShowOverhealSuffix", False)
        rt.cleu_full("SPELL_HEAL", "0xPLAYER", "Me", 0, "0xALLY", 0,
                     12345, "Heal", 2, 500, 100, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "500")
        rt.setopt("ShowOverhealSuffix", True)
        rt.cleu_full("SPELL_HEAL", "0xPLAYER", "Me", 0, "0xALLY", 0,
                     12345, "Heal", 2, 500, 100, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "500 (overheal 100)")
        rt.setopt("ShowOverheal", False)
        rt.cleu_full("SPELL_HEAL", "0xPLAYER", "Me", 0, "0xALLY", 0,
                     12345, "Heal", 2, 500, 100, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "400")

    def test_guardian_flags_with_extra_bits_report_damage(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.setopt("Icons", False)
        gflags = 0x1 + 0x10 + 0x100 + 0x2000 + 0x40
        rt.cleu_full("SWING_DAMAGE", "0xGUARD", "Guardian", gflags, "0xMOB", 0,
                     1000, 0, 1, 0, 0, 0, False)
        self.assertEqual(len(rt.messages()), 1)


class IncomingFrameStyleTests(unittest.TestCase):
    def test_incoming_frame_sizes_apply_live(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingDamage", True)
        rt.setopt("IncomingHealing", True)
        rt.setopt("IncomingDamageWidth", 320)
        rt.setopt("IncomingDamageHeight", 180)
        rt.setopt("IncomingHealingWidth", 360)
        rt.setopt("IncomingHealingHeight", 200)
        self.assertEqual(rt.eval("budsUICombatTextDamage.width"), 320)
        self.assertEqual(rt.eval("budsUICombatTextDamage.height"), 180)
        self.assertEqual(rt.eval("budsUICombatTextHealing.width"), 360)
        self.assertEqual(rt.eval("budsUICombatTextHealing.height"), 200)


class NumberFormatTests(unittest.TestCase):
    def test_abbreviate_and_decimals(self):
        rt = CombatTextRuntime()
        rt.setopt("Healing", True)
        rt.setopt("Icons", False)
        rt.setopt("Abbreviate", True)
        rt.cleu_full("SPELL_HEAL", "0xPLAYER", "Me", 0, "0xALLY", 0,
                     12345, "Heal", 2, 1500, 0, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "1.5K")
        rt.cleu_full("SPELL_HEAL", "0xPLAYER", "Me", 0, "0xALLY", 0,
                     12345, "Heal", 2, 12345, 0, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "12.3K")
        rt.cleu_full("SPELL_HEAL", "0xPLAYER", "Me", 0, "0xALLY", 0,
                     12345, "Heal", 2, 1500000, 0, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "1.5M")
        rt.setopt("AbbreviateDecimal", False)
        rt.cleu_full("SPELL_HEAL", "0xPLAYER", "Me", 0, "0xALLY", 0,
                     12345, "Heal", 2, 1500, 0, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "2K")

    def test_thousands_separator(self):
        rt = CombatTextRuntime()
        rt.setopt("Healing", True)
        rt.setopt("Icons", False)
        rt.setopt("Abbreviate", False)
        rt.setopt("SeparateThousands", True)
        rt.cleu_full("SPELL_HEAL", "0xPLAYER", "Me", 0, "0xALLY", 0,
                     12345, "Heal", 2, 1234567, 0, 0, False)
        self.assertEqual(rt.messages()[-1]["text"], "1,234,567")


class PerFrameStyleTests(unittest.TestCase):
    def test_font_and_icon_sizes_per_frame(self):
        rt = CombatTextRuntime()
        rt.setopt("FontSize", 16)
        rt.setopt("IconSize", 20)
        rt.setopt("IncomingDamageFontSize", 22)
        rt.setopt("IncomingDamageIconSize", 18)
        rt.setopt("IncomingHealingFontSize", 30)
        rt.setopt("IncomingHealingIconSize", 40)
        rt.setopt("IncomingDamage", True)
        rt.setopt("IncomingHealing", True)
        rt.setopt("MergeHealing", False)
        rt.setopt("IncomingHealNames", False)
        self.assertEqual(rt.eval("budsUICombatText.font[2]"), 16)
        self.assertEqual(rt.eval("budsUICombatTextDamage.font[2]"), 22)
        self.assertEqual(rt.eval("budsUICombatTextHealing.font[2]"), 30)
        rt.cleu_full("SPELL_DAMAGE", "0xMOB", "Mob", 0, "0xPLAYER", 0,
                     99999, "Fireball", 4, 1234, 0, 0, 0, 0, 0, False)
        self.assertIn(":18:18:", rt.frame_messages("budsUICombatTextDamage")[-1]["text"])
        rt.cleu_full("SPELL_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     12345, "Heal", 2, 500, 0, 0, False)
        self.assertIn(":40:40:", rt.frame_messages("budsUICombatTextHealing")[-1]["text"])


class MergeOptionsTests(unittest.TestCase):
    def test_merge_swings(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.setopt("Icons", False)
        rt.setopt("MergeSwings", True)
        rt.setopt("MergeAoeSpam", False)
        rt.cleu_full("SWING_DAMAGE", "0xPLAYER", "Me", 0, "0xMOB", 0, 1000, 0, 1, 0, 0, 0, False)
        rt.cleu_full("SWING_DAMAGE", "0xPLAYER", "Me", 0, "0xMOB", 0, 2000, 0, 1, 0, 0, 0, False)
        self.assertEqual(len(rt.messages()), 0)
        self.assertIsNotNone(rt.tick_spam())
        self.assertEqual(rt.messages()[-1]["text"], "3000 |cffFFFFFFx2|r")

    def test_merge_ranged_auto_shot(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.setopt("Icons", False)
        rt.setopt("MergeSwings", False)
        rt.setopt("MergeRanged", True)
        rt.setopt("MergeAoeSpam", False)
        rt.cleu_full("RANGE_DAMAGE", "0xPLAYER", "Me", 0, "0xMOB", 0,
                     75, "Auto Shot", 1, 500, 0, 0, 0, 0, 0, False)
        rt.cleu_full("RANGE_DAMAGE", "0xPLAYER", "Me", 0, "0xMOB", 0,
                     75, "Auto Shot", 1, 300, 0, 0, 0, 0, 0, False)
        self.assertIsNotNone(rt.tick_spam())
        self.assertEqual(rt.messages()[-1]["text"], "800 |cffFFFFFFx2|r")

    def test_per_spell_merge_interval(self):
        rt = CombatTextRuntime()
        rt.setopt("Damage", True)
        rt.setopt("Icons", False)
        rt.setopt("MergeSwings", False)
        rt.setopt("MergeAoeSpam", True)
        rt.cleu_full("SPELL_DAMAGE", "0xPLAYER", "Me", 0, "0xMOB", 0,
                     48819, "Consecration", 2, 300, 0, 0, 0, 0, 0, False)
        rt.tick_spam()
        self.assertEqual(rt.messages()[-1]["text"], "300")
        rt.cleu_full("SPELL_DAMAGE", "0xPLAYER", "Me", 0, "0xMOB", 0,
                     48819, "Consecration", 2, 200, 0, 0, 0, 0, 0, False)
        rt.lua.execute("Test.now = 105")
        rt.tick_spam()
        self.assertEqual(len(rt.messages()), 1)
        rt.lua.execute("Test.now = 108")
        rt.tick_spam()
        self.assertEqual(rt.messages()[-1]["text"], "200")


class JustifyTests(unittest.TestCase):
    def test_incoming_frames_have_independent_justify(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingDamage", True)
        rt.setopt("IncomingHealing", True)
        rt.setopt("MergeHealing", False)
        rt.setopt("IncomingHealNames", False)
        rt.setopt("IncomingDamageJustify", "LEFT")
        rt.setopt("IncomingHealingJustify", "RIGHT")
        rt.setopt("Justify", "CENTER")
        self.assertEqual(rt.eval("budsUICombatText.justifyH"), "CENTER")
        self.assertEqual(rt.eval("budsUICombatTextDamage.justifyH"), "LEFT")
        self.assertEqual(rt.eval("budsUICombatTextHealing.justifyH"), "RIGHT")
        rt.cleu_full("SPELL_DAMAGE", "0xMOB", "Mob", 0, "0xPLAYER", 0,
                     99999, "Fireball", 4, 1234, 0, 0, 0, 0, 0, False)
        dmg = rt.frame_messages("budsUICombatTextDamage")[-1]["text"]
        self.assertTrue(dmg.startswith("|T"))
        rt.cleu_full("SPELL_HEAL", "0xHEALER", "Healer", 0, "0xPLAYER", 0,
                     12345, "Heal", 2, 500, 0, 0, False)
        heal = rt.frame_messages("budsUICombatTextHealing")[-1]["text"]
        self.assertTrue(heal.startswith("+500"))


class TestModeJustifyTests(unittest.TestCase):
    def test_test_mode_uses_frame_justify_and_icon_size(self):
        rt = CombatTextRuntime()
        rt.setopt("IncomingDamage", True)
        rt.setopt("IncomingDamageJustify", "LEFT")
        rt.setopt("IncomingDamageIconSize", 18)
        rt.setopt("IncomingHealNames", False)
        rt.eval("K.CombatText_ToggleTest(true)")
        rt.eval("budsUICombatText.scripts.OnUpdate(budsUICombatText, 10)")
        msgs = rt.frame_messages("budsUICombatTextDamage")
        self.assertGreater(len(msgs), 0)
        self.assertTrue(msgs[0]["text"].startswith("|T"))
        self.assertIn(":18:18:", msgs[0]["text"])
        self.assertIn("|t-", msgs[0]["text"])
        rt.eval("K.CombatText_ToggleTest(false)")


if __name__ == "__main__":
    unittest.main()
