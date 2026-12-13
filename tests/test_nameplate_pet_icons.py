"""Pet plates become icons in arenas, ported from FrostAtomUI ArenaIcons.

The donor identifies a plate by its NAME (a plate has no unit token), against
maps built by scanning arena/party/pet units. These tests pin that mechanism.
"""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
C.Nameplate = C.Nameplate or {}
C.Nameplate.PetIcons = true
C.Nameplate.PetIconsEnemy = true
C.Nameplate.PetIconsFriendly = true
C.Nameplate.PetIconSize = 22

Test.instanceType = "arena"
Test.units = {}

function Test.set(unit, name, class, family, friendly)
	Test.units[unit] = { name = name, class = class, family = family, friendly = friendly }
end

UnitName = function(unit)
	local data = Test.units[unit]
	return data and data.name
end
UnitClass = function(unit)
	local data = Test.units[unit]
	return data and data.class, data and data.class
end
UnitCreatureFamily = function(unit)
	local data = Test.units[unit]
	return data and data.family
end
UnitExists = function(unit) return Test.units[unit] ~= nil end
UnitIsFriend = function(a, b)
	local data = Test.units[a]
	return data ~= nil and data.friendly == true
end
IsInInstance = function() return Test.instanceType ~= "none", Test.instanceType end

function Test.fire(...)
	Fire(...)
end

function Test.plate(name, reaction)
	return {
		plateReaction = reaction or "hostile",
		hp = { oldname = { GetText = function() return name end } },
	}
end
"""


class PetIconRuntime:
    """Loads the icons module against the stub and exposes its identify call."""

    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        self.lua.execute(
            (ROOT / "budsUI/Modules/Blizzard/NameplatePetIcons.lua").read_text(encoding="utf-8-sig"),
            "budsUI-0.8", self.lua.eval("Engine"))

    def run(self, code):
        return self.lua.execute(code)

    def icon(self, name, reaction="hostile"):
        return self.lua.eval(
            "(function() local icon = select(1, K.NameplateUnitIcons_Identify(Test.plate(%r, %r))) return icon end)()"
            % (name, reaction))

    def size(self, name, reaction="hostile"):
        return self.lua.eval(
            "(function() local _, _, size = K.NameplateUnitIcons_Identify(Test.plate(%r, %r)) return size end)()"
            % (name, reaction))


class PetIconIdentityTests(unittest.TestCase):
    def test_enemy_hunter_pet_gets_family_icon(self):
        rt = PetIconRuntime()
        rt.run("Test.set('arena1', 'Enemy', 'HUNTER', nil); Test.set('arenapet1', 'Kks', 'HUNTER', 'Wolf'); Test.fire('UNIT_PET', 'arenapet1')")
        self.assertEqual(rt.icon("Kks"), "Interface\\Icons\\Ability_Hunter_Pet_Wolf")

    def test_unknown_hunter_family_falls_back_to_pet_icon(self):
        rt = PetIconRuntime()
        rt.run("Test.set('arena1', 'Enemy', 'HUNTER', nil); Test.set('arenapet1', 'Kks', 'HUNTER', 'NotAFamily'); Test.fire('UNIT_PET', 'arenapet1')")
        self.assertEqual(rt.icon("Kks"), "Icon 883")

    def test_enemy_warlock_demon_gets_demon_icon(self):
        rt = PetIconRuntime()
        rt.run("Test.set('arena1', 'Enemy', 'WARLOCK', nil); Test.set('arenapet1', 'Xyz', 'WARLOCK', 'Felguard'); Test.fire('UNIT_PET', 'arenapet1')")
        self.assertEqual(rt.icon("Xyz"), "Icon 30146")

    def test_death_knight_pet_gets_ghoul_icon(self):
        rt = PetIconRuntime()
        rt.run("Test.set('arena1', 'Enemy', 'DEATHKNIGHT', nil); Test.set('arenapet1', 'Grub', 'DEATHKNIGHT', nil); Test.fire('UNIT_PET', 'arenapet1')")
        self.assertEqual(rt.icon("Grub"), "Icon 46584")

    def test_mage_pet_gets_water_elemental_icon(self):
        rt = PetIconRuntime()
        rt.run("Test.set('arena1', 'Enemy', 'MAGE', nil); Test.set('arenapet1', 'Splash', 'MAGE', nil); Test.fire('UNIT_PET', 'arenapet1')")
        self.assertEqual(rt.icon("Splash"), "Icon 31687")

    def test_summoned_gargoyle_has_no_unit_and_still_works(self):
        rt = PetIconRuntime()
        # the gargoyle is a temporary guardian: no arena/party pet token exists
        self.assertEqual(rt.icon("Ebon Gargoyle"), "Icon 49206")
        self.assertEqual(rt.icon("Вороная горгулья"), "Icon 49206")

    def test_own_pet_gets_friendly_icon(self):
        rt = PetIconRuntime()
        rt.run("Test.set('player', 'Player', 'HUNTER', nil, true); Test.set('pet', 'Wolfie', 'HUNTER', 'Cat'); Test.fire('UNIT_PET', 'player')")
        self.assertEqual(rt.icon("Wolfie", "friendly"), "Interface\\Icons\\Ability_Hunter_Pet_Cat")

    def test_party_pet_is_friendly_side(self):
        rt = PetIconRuntime()
        rt.run("Test.set('party1', 'Mate', 'WARLOCK', nil); Test.set('partypet1', 'Zzz', 'WARLOCK', 'Imp'); Test.fire('UNIT_PET', 'party1')")
        self.assertEqual(rt.icon("Zzz", "friendly"), "Icon 688")
        self.assertIsNone(rt.icon("Zzz", "hostile"))


class PetIconGateTests(unittest.TestCase):
    def test_nothing_outside_arenas(self):
        rt = PetIconRuntime()
        rt.run("Test.set('arena1', 'Enemy', 'HUNTER', nil); Test.set('arenapet1', 'Kks', 'HUNTER', 'Wolf')")
        rt.run("Test.instanceType = 'pvp'; Test.fire('PLAYER_ENTERING_WORLD')")
        self.assertIsNone(rt.icon("Kks"))
        self.assertIsNone(rt.icon("Ebon Gargoyle"))

    def test_master_toggle(self):
        rt = PetIconRuntime()
        rt.run("C.Nameplate.PetIcons = false")
        self.assertIsNone(rt.icon("Ebon Gargoyle"))

    def test_enemy_and_friendly_toggles(self):
        rt = PetIconRuntime()
        rt.run("Test.set('arenapet1', 'Kks', 'HUNTER', 'Wolf'); Test.set('arena1', 'Enemy', 'HUNTER', nil); Test.fire('UNIT_PET', 'arenapet1')")
        rt.run("C.Nameplate.PetIconsEnemy = false")
        self.assertIsNone(rt.icon("Kks"))
        rt.run("C.Nameplate.PetIconsEnemy = true; C.Nameplate.PetIconsFriendly = false")
        self.assertEqual(rt.icon("Kks"), "Interface\\Icons\\Ability_Hunter_Pet_Wolf")
        self.assertIsNone(rt.icon("Ebon Gargoyle", "friendly"))

    def test_icon_size_comes_from_config(self):
        rt = PetIconRuntime()
        self.assertEqual(rt.size("Ebon Gargoyle"), 22)
        rt.run("C.Nameplate.PetIconSize = 34")
        self.assertEqual(rt.size("Ebon Gargoyle"), 34)

    def test_arena_exit_wipes_the_maps(self):
        rt = PetIconRuntime()
        rt.run("Test.set('arena1', 'Enemy', 'HUNTER', nil); Test.set('arenapet1', 'Kks', 'HUNTER', 'Wolf'); Test.fire('UNIT_PET', 'arenapet1')")
        self.assertEqual(rt.icon("Kks"), "Interface\\Icons\\Ability_Hunter_Pet_Wolf")
        rt.run("Test.instanceType = 'none'; Test.fire('PLAYER_ENTERING_WORLD')")
        self.assertIsNone(rt.icon("Kks"))


class PetIconDefaultsTests(unittest.TestCase):
    def test_settings_defaults(self):
        lua: Any = LuaRuntime(unpack_returned_tuples=True)
        lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        lua.execute('Test.faction = "Alliance"')
        lua.execute(
            (ROOT / "budsUI/Config/Settings.lua").read_text(encoding="utf-8-sig"),
            "budsUI-0.8", lua.eval("Engine"))
        expected = {
            "PetIcons": True, "PetIconsEnemy": False, "PetIconsFriendly": True, "PetIconSize": 22,
        }
        for key, value in expected.items():
            self.assertEqual(lua.eval("C.Nameplate[%r]" % key), value, key)


if __name__ == "__main__":
    unittest.main()
