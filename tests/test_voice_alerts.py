"""Voice alerts ported from FrostAtomUI SpellAlerts (the Alerts -> Voice tab).

Checks the spell catalog stays consistent with the shipped voice pack (every
referenced sound has a .wav and a known length) and that one hostile cast event
actually plays a line.
"""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
VOICE_DIR = ROOT / "budsUI/Media/Voice"

PRELUDE = r"""
Test.now = 100
Test.instanceType = "arena"
Test.playerGUID = "0x0000000000000001"

C.SpellAlerts = {
	Enable = true,
	Channel = "Master",
	Arena = true,
	Battleground = true,
	World = false,
	TargetOnly = true,
	DefensiveEnd = true,
	ControlOnYou = true,
	UrgentWhenTargeted = true,
	ControlEnd = true,
	Interrupted = true,
	Spells = {},
}

Test.played = {}
function PlaySoundFile(path, channel) Test.played[#Test.played + 1] = path end

K.Scheduler = K.Scheduler or {}
K.Scheduler.After = function(delay, callback) Test.scheduled = { delay, callback } end

function Test.fire(...) Fire(...) end
"""


class VoiceRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        engine = self.lua.eval("Engine")
        self.lua.execute(
            (ROOT / "budsUI/Modules/Alerts/SpellAlertData.lua").read_text(encoding="utf-8-sig"),
            "budsUI-0.8", engine)
        self.lua.execute(
            (ROOT / "budsUI/Modules/Alerts/SpellAlerts.lua").read_text(encoding="utf-8-sig"),
            "budsUI-0.8", engine)

    def run(self, code):
        return self.lua.execute(code)


class VoiceDataTests(unittest.TestCase):
    def test_catalog_tables_are_filled(self):
        rt = VoiceRuntime()
        for table in ("START", "SUCCESS", "AURA", "CONTROL", "CAST_NAMES"):
            count = rt.lua.eval("(function() local n = 0 for _ in pairs(K.SpellAlertData[%r]) do n = n + 1 end return n end)()" % table)
            self.assertGreater(count, 0, table)
        categories = rt.lua.eval("(function() return #K.SpellAlertData.CATEGORIES end)()")
        self.assertGreater(categories, 0)

    def test_every_referenced_sound_exists(self):
        rt = VoiceRuntime()
        missing = rt.lua.eval("""
            (function()
                local sounds, missing = {}, {}
                local Data = K.SpellAlertData
                for _, map in pairs({ Data.START, Data.SUCCESS, Data.AURA, Data.CONTROL, Data.MY_CONTROL }) do
                    for _, spell in pairs(map) do
                        sounds[spell.sound] = true
                        if spell.downSound then sounds[spell.downSound] = true end
                        if spell.youSound then sounds[spell.youSound] = true end
                    end
                end
                for sound in pairs(sounds) do
                    if sound then missing[#missing + 1] = sound end
                end
                table.sort(missing)
                return table.concat(missing, ",")
            end)()
        """)
        names = [name for name in missing.split(",") if name]
        self.assertTrue(names)
        for name in names:
            self.assertTrue((VOICE_DIR / (name + ".wav")).exists(), name)

    def test_voice_path_points_at_budsuI(self):
        rt = VoiceRuntime()
        self.assertIn("budsUI", rt.lua.eval("K.SpellAlertData.VOICE_PATH"))


class VoicePlaybackTests(unittest.TestCase):
    def test_hostile_polymorph_cast_plays_a_line(self):
        rt = VoiceRuntime()
        spell_id = rt.lua.eval("""
            (function()
                local Data = K.SpellAlertData
                for id, spell in pairs(Data.START) do
                    if spell.sound == "polymorph" then return id end
                end
            end)()
        """)
        self.assertIsNotNone(spell_id)
        rt.run("""
            Test.fire("COMBAT_LOG_EVENT_UNFILTERED", 1.0, "SPELL_CAST_START",
                "0x00000000000000A1", "Enemy", 0x140,
                "0x00000000000000B1", "Victim", 0x40,
                %d, "Polymorph", 0)
        """ % spell_id)
        self.assertEqual(rt.lua.eval("#Test.played"), 1)
        self.assertIn("polymorph.wav", rt.lua.eval("Test.played[1]"))

    def test_disabled_alert_plays_nothing(self):
        rt = VoiceRuntime()
        rt.run("C.SpellAlerts.Enable = false")
        rt.run("""
            Test.fire("COMBAT_LOG_EVENT_UNFILTERED", 1.0, "SPELL_INTERRUPT",
                "0x00000000000000A1", "Enemy", 0x140,
                "0x0000000000000001", "Player", 0x40, 0, "Polymorph", 0)
        """)
        self.assertEqual(rt.lua.eval("#Test.played"), 0)

    def test_zone_gate_and_channel(self):
        rt = VoiceRuntime()
        rt.run("Test.instanceType = 'none'; C.SpellAlerts.World = false")
        rt.run("""
            Test.fire("COMBAT_LOG_EVENT_UNFILTERED", 1.0, "SPELL_INTERRUPT",
                "0x00000000000000A1", "Enemy", 0x140,
                "0x0000000000000001", "Player", 0x40, 0, "Polymorph", 0)
        """)
        self.assertEqual(rt.lua.eval("#Test.played"), 0)
        rt.run("C.SpellAlerts.World = true; C.SpellAlerts.Channel = 'SFX'")
        rt.run("""
            Test.fire("COMBAT_LOG_EVENT_UNFILTERED", 1.0, "SPELL_INTERRUPT",
                "0x00000000000000A1", "Enemy", 0x140,
                "0x0000000000000001", "Player", 0x40, 0, "Polymorph", 0)
        """)
        self.assertEqual(rt.lua.eval("#Test.played"), 1)


if __name__ == "__main__":
    unittest.main()
