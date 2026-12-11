"""Filger aura lookup: own DoTs must survive identical copies from other casters.

3.3.5 UnitAura(unit, i, filter) returns every aura instance (11 values,
spellId at the end), so a name-only first match can hide the player's own
copy behind a raidmate's — and a rank-shifted copy carries a different id.
Filger scans "HARMFUL|PLAYER"/"HELPFUL|PLAYER" first: the unfiltered list is
truncated by the client (~40 slots) and can push a fresh player DoT out of it.
"""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
Test.spells = {
    [589] = "Shadow Word: Pain", [594] = "Shadow Word: Pain",
    [2944] = "Devouring Plague", [34914] = "Vampiric Touch",
    [118] = "Polymorph", [28271] = "Polymorph",
    [139] = "Renew",
    [3355] = "Freezing Trap Effect",
}
Test.auras = {}

function GetSpellInfo(id)
    local name = Test.spells[id]
    if not name then return nil end
    return name, "", "Icon " .. id
end
local function aura_at(list, index)
    local aura = list and list[index]
    if not aura then return nil end
    return aura.name, aura.rank, aura.icon, aura.count, aura.debuffType,
        aura.duration, aura.expires, aura.caster, nil, nil, aura.spellID
end
-- 3.3.5: the client truncates the unfiltered aura list (~40 slots); the
-- "|PLAYER" filter returns only the player's auras, so nothing is lost.
local MAX_UNFILTERED = 40
local function scan_auras(unit, index, filter)
    local entry = Test.auras[unit]
    local kind = "debuff"
    if filter and filter:find("HELPFUL", 1, true) then kind = "buff" end
    local list = entry and entry[kind]
    if not list then return nil end
    if filter and filter:find("PLAYER", 1, true) then
        local own = {}
        for i = 1, #list do
            if list[i].caster == "player" then own[#own + 1] = list[i] end
        end
        return aura_at(own, index)
    end
    if index > MAX_UNFILTERED then return nil end
    return aura_at(list, index)
end
function UnitAura(unit, index, filter)
    return scan_auras(unit, index, filter)
end
function UnitDebuff(unit, index)
    return scan_auras(unit, index, "HARMFUL")
end
function UnitBuff(unit, index)
    return scan_auras(unit, index, "HELPFUL")
end
function IsAddOnLoaded() return false end
function UnitIsUnit(a, b)
    if not a or not b then return false end
    return a == b
end
function UnitCanAttack(a, b)
    return b == "target"
end
CooldownFrame_SetTimer = function() end

local FrameMT = getmetatable(UIParent).__index
function FrameMT:CreateBackdrop() end
function FrameMT:CreateBlizzShadow() end
function FrameMT:SetInside() end
function FrameMT:SetReverse() end
"""

ANCHORS = {
    "PlayerBuffIcon": "P_BUFF_ICON_Anchor",
    "PlayerProcIcon": "P_PROC_ICON_Anchor",
    "SpecialProcIcon": "SPECIAL_P_BUFF_ICON_Anchor",
    "TargetDebuffIcon": "T_DEBUFF_ICON_Anchor",
    "TargetBuffIcon": "T_BUFF_Anchor",
    "PvEDebuff": "PVE_PVP_DEBUFF_Anchor",
    "PvECC": "PVE_PVP_CC_Anchor",
    "Cooldown": "COOLDOWN_Anchor",
    "TargetBar": "T_DE_BUFF_BAR_Anchor",
}

PRIEST_GROUP = """
{
    Name = "T_DE/BUFF_BAR",
    Direction = "RIGHT",
    Mode = "ICON",
    Interval = 3,
    Alpha = 1,
    IconSize = 34,
    Position = { "CENTER" },
    { spellID = 589, unitID = "target", caster = "player", filter = "DEBUFF" },
    { spellID = 3355, unitID = "target", caster = "player", filter = "DEBUFF" },
    { spellID = 139, unitID = "target", caster = "player", filter = "BUFF" },
    { spellID = 139, unitID = "player", caster = "player", filter = "BUFF" },
    { spellID = 118, unitID = "player", caster = "all", filter = "DEBUFF" },
}
"""

PVP_GROUP = """
{
    Name = "PVE/PVP_DEBUFF",
    Direction = "UP",
    Mode = "ICON",
    Interval = 3,
    Alpha = 1,
    IconSize = 42,
    Position = { "CENTER" },
    { spellID = 1001, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1002, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1003, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1004, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1005, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1006, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1007, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1008, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1009, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1010, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1011, unitID = "player", caster = "all", filter = "DEBUFF" },
    { spellID = 1012, unitID = "player", caster = "all", filter = "DEBUFF" },
}
"""


def boot() -> Any:
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests" / "wow_stub.lua").read_text(encoding="utf-8"))
    lua.execute(PRELUDE)

    lua.execute("K.Class = 'PRIEST'; K.Name = 'Player'; K.Color = { r = 1, g = 1, b = 1 }")
    lua.execute("C.Media.Texture = 'Blank'")
    lua.execute(
        "C.Filger = { Enable = true, BuffsSize = 34, PvPSize = 42, CooldownSize = 24,"
        " MaxTestIcon = 5, TestMode = false, ShowTooltip = false }"
    )
    lua.execute("C.Position = { Filger = {} }")
    for key in ANCHORS:
        lua.execute(f"C.Position.Filger.{key} = {{ 'CENTER' }}")
    lua.execute("K.Frames = {}")
    for name in ANCHORS.values():
        lua.execute(f"K.Frames.{name} = CreateFrame('Frame', 'budsUI_{name}', UIParent)")
    lua.execute("C['filger_spells'] = { PRIEST = { " + PRIEST_GROUP + ", " + PVP_GROUP + " } }")
    for spell_id in range(1001, 1013):
        lua.execute("Test.spells[%d] = 'Debuff %d'" % (spell_id, spell_id))

    engine = lua.eval("Engine")
    lua.execute(
        (ROOT / "budsUI" / "Modules" / "Misc" / "Filger.lua").read_text(encoding="utf-8-sig"),
        "Filger.lua",
        engine,
    )
    lua.execute("Fire('PLAYER_LOGIN')")
    return lua


def shown_icons(lua: Any, frame_name: str = "FilgerFrame1_T_DE/BUFF_BAR") -> list:
    result = []
    frame = lua.eval(f"_G['{frame_name}']")
    if frame is None:
        return result
    bars = lua.eval("function(f) local r = {} if f.bars then for i = 1, #f.bars do"
                    " if f.bars[i].shown then r[#r + 1] = f.bars[i].icon.texture end"
                    " end end return r end")(frame)
    for i in range(1, len(bars) + 1):
        result.append(bars[i])
    return result


class FilgerOwnAuraTests(unittest.TestCase):
    def event(self, lua: Any, unit: str = "target", frame: str = "FilgerFrame1_T_DE/BUFF_BAR") -> list:
        lua.execute("Fire('UNIT_AURA', '%s')" % unit)
        return shown_icons(lua, frame)

    def test_own_dot_next_to_raidmate_copy(self) -> None:
        lua = boot()
        lua.execute("""
            Test.auras.target = { debuff = {
                { name = "Shadow Word: Pain", icon = "IconSWP", count = 1,
                  debuffType = "Magic", duration = 18, expires = 118,
                  caster = "raid3", spellID = 48125 },
                { name = "Shadow Word: Pain", icon = "IconSWP", count = 1,
                  debuffType = "Magic", duration = 18, expires = 118,
                  caster = "player", spellID = 48125 },
            } }
        """)
        self.assertEqual(self.event(lua), ["IconSWP"])

    def test_raidmate_copy_alone_is_not_shown(self) -> None:
        lua = boot()
        lua.execute("""
            Test.auras.target = { debuff = {
                { name = "Shadow Word: Pain", icon = "IconSWP", count = 1,
                  debuffType = "Magic", duration = 18, expires = 118,
                  caster = "raid3", spellID = 48125 },
            } }
        """)
        self.assertEqual(self.event(lua), [])

    def test_unknown_caster_on_enemy_target_is_hidden(self) -> None:
        # an enemy's Renew from another priest must not pass as the player's
        lua = boot()
        lua.execute("""
            Test.auras.target = { buff = {
                { name = "Renew", icon = "IconRenew", count = 1,
                  debuffType = nil, duration = 15, expires = 115,
                  caster = nil, spellID = 139 },
            } }
        """)
        self.assertEqual(self.event(lua), [])

    def test_unknown_caster_on_player_is_shown(self) -> None:
        # on a friendly unit an unknown caster may still be ours (items, totems)
        lua = boot()
        lua.execute("""
            Test.auras.player = { buff = {
                { name = "Renew", icon = "IconRenew", count = 1,
                  debuffType = nil, duration = 15, expires = 115,
                  caster = nil, spellID = 139 },
            } }
        """)
        self.assertEqual(self.event(lua, "player"), ["IconRenew"])

    def test_unknown_caster_on_enemy_target_hides_raidmate_copy(self) -> None:
        lua = boot()
        lua.execute("""
            Test.auras.target = { debuff = {
                { name = "Shadow Word: Pain", icon = "IconRaid", count = 1,
                  debuffType = "Magic", duration = 18, expires = 118,
                  caster = "raid3", spellID = 48125 },
                { name = "Shadow Word: Pain", icon = "IconSWP", count = 1,
                  debuffType = "Magic", duration = 18, expires = 202,
                  caster = nil, spellID = 48125 },
            } }
        """)
        self.assertEqual(self.event(lua), [])

    def test_aura_found_by_spell_id_when_name_differs(self) -> None:
        lua = boot()
        lua.execute("""
            Test.auras.target = { debuff = {
                { name = "Freezing Trap", icon = "IconTrap", count = 1,
                  debuffType = "Magic", duration = 10, expires = 110,
                  caster = "player", spellID = 3355 },
            } }
        """)
        self.assertEqual(self.event(lua), ["IconTrap"])

    def test_downranked_aura_found_by_name(self) -> None:
        lua = boot()
        lua.execute("""
            Test.auras.target = { debuff = {
                { name = "Shadow Word: Pain", icon = "IconSWP", count = 1,
                  debuffType = "Magic", duration = 18, expires = 118,
                  caster = "player", spellID = 589 },
            } }
        """)
        self.assertEqual(self.event(lua), ["IconSWP"])

    def test_icon_only_aura_does_not_stop_the_scan(self) -> None:
        lua = boot()
        lua.execute("""
            Test.auras.target = { debuff = {
                { name = nil, icon = "IconUnknown", count = 1,
                  debuffType = "Magic", duration = 18, expires = 118,
                  caster = "raid3", spellID = nil },
                { name = "Shadow Word: Pain", icon = "IconSWP", count = 1,
                  debuffType = "Magic", duration = 18, expires = 118,
                  caster = "player", spellID = 48125 },
            } }
        """)
        self.assertEqual(self.event(lua), ["IconSWP"])

    def test_all_caster_control_on_player(self) -> None:
        lua = boot()
        lua.execute("""
            Test.auras.player = { debuff = {
                { name = "Polymorph", icon = "IconSheep", count = 1,
                  debuffType = "Magic", duration = 10, expires = 110,
                  caster = "raid7", spellID = 28271 },
            } }
        """)
        self.assertEqual(self.event(lua, "player"), ["IconSheep"])

    def test_lower_rank_control_on_player(self) -> None:
        lua = boot()
        lua.execute("""
            Test.auras.player = { debuff = {
                { name = "Polymorph", icon = "IconSheep", count = 1,
                  debuffType = "Magic", duration = 10, expires = 110,
                  caster = "raid7", spellID = 118 },
            } }
        """)
        self.assertEqual(self.event(lua, "player"), ["IconSheep"])

    def test_own_dot_past_unfiltered_scan_limit_is_shown(self) -> None:
        # the client shows only the first ~40 debuffs without a "|PLAYER"
        # filter; a fresh DoT on a fully dotted boss must still appear
        lua = boot()
        auras = []
        for i in range(1, 55):
            auras.append(
                "{ name = 'Raid Debuff %d', icon = 'IconRaid%d', count = 1,"
                " debuffType = 'Magic', duration = 10, expires = 110,"
                " caster = 'raid%d', spellID = %d }" % (i, i, (i % 25) + 1, 100000 + i)
            )
        auras.append(
            "{ name = 'Shadow Word: Pain', icon = 'IconSWP', count = 1,"
            " debuffType = 'Magic', duration = 18, expires = 118,"
            " caster = 'player', spellID = 48125 }"
        )
        lua.execute("Test.auras.target = { debuff = { %s } }" % ", ".join(auras))
        self.assertEqual(self.event(lua), ["IconSWP"])

    def test_icon_cap_keeps_config_order(self) -> None:
        lua = boot()
        auras = []
        for spell_id in range(1001, 1013):
            auras.append(
                "{ name = 'Debuff %d', icon = 'Icon%d', count = 1,"
                " debuffType = 'Magic', duration = 10, expires = 110,"
                " caster = 'raid7', spellID = %d }" % (spell_id, spell_id, spell_id)
            )
        lua.execute("Test.auras.player = { debuff = { %s } }" % ", ".join(auras))
        shown = self.event(lua, "player", "FilgerFrame2_PVE/PVP_DEBUFF")
        self.assertEqual(shown, ["Icon%d" % i for i in range(1001, 1010)])


if __name__ == "__main__":
    unittest.main()
