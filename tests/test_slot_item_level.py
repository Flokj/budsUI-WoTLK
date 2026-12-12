"""Per-slot item level must come back after leaving an arena.

Leaving an arena fires a burst of inventory events while GetInventoryItemID /
GetInventoryItemLink read as nil, so the module blanked every slot and no later
event ever repainted them. The display now refreshes on zone-in and on every
character frame show.
"""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
C.Misc.ItemLevel = true

NumberFontNormal = { GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "OUTLINE" end }
CharacterFrame = CreateFrame("Frame", "CharacterFrame", UIParent)
CharacterFrame:Hide()

local slotNames = {
    "HeadSlot", "NeckSlot", "ShoulderSlot", "BackSlot", "ChestSlot", "WristSlot",
    "MainHandSlot", "SecondaryHandSlot", "RangedSlot", "HandsSlot", "WaistSlot",
    "LegsSlot", "FeetSlot", "Finger0Slot", "Finger1Slot", "Trinket0Slot", "Trinket1Slot",
}
Test.slotIDs = {}
for index, name in ipairs(slotNames) do
    CreateFrame("Button", "Character" .. name, CharacterFrame)
    Test.slotIDs[name] = index
end

IsAddOnLoaded = function() return false end
InCombatLockdown = function() return Test.combat == true end

Test.ilevel = { [51310] = 264, [51311] = 200 }
Test.items, Test.links, Test.textures = {}, {}, {}

function GetInventorySlotInfo(name) return Test.slotIDs[name] end
function GetInventoryItemID(unit, slotID) return Test.items[slotID] end
function GetInventoryItemLink(unit, slotID)
    local itemID = Test.links[slotID]
    if itemID then
        return "|cffa335ee|Hitem:" .. itemID .. ":0:0:0:0:0:0:0|h[Item]|h|r"
    end
end
function GetInventoryItemTexture(unit, slotID) return Test.textures[slotID] end
function GetItemInfo(itemID) return "Item", "link", 4, Test.ilevel[itemID] end
function GetItemQualityColor() return 0.6, 0.1, 0.9 end
"""


class SlotItemLevelRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        self.lua.execute((ROOT / "budsUI/Modules/Misc/SlotItemLevel.lua").read_text(encoding="utf-8-sig"),
                         "budsUI-0.7.1", self.lua.eval("Engine"))
        self.equip(51310)
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def equip(self, item_id):
        self.lua.execute("""
            Test.items, Test.links, Test.textures = {}, {}, {}
            for _, slotID in pairs(Test.slotIDs) do
                Test.items[slotID] = %d
                Test.links[slotID] = %d
                Test.textures[slotID] = "Interface\\\\Icons\\\\inv_helmet"
            end
        """ % (item_id, item_id))

    def unequip_data(self):
        self.lua.execute("Test.items, Test.links, Test.textures = {}, {}, {}")

    def fire(self, event, *args):
        self.lua.execute("Fire(...)", event, *args)

    def text(self, slot="HeadSlot"):
        value = self.lua.eval("_G['Character%s'].t:GetText()" % slot)
        return "" if value is None else str(value)

    def run(self, code):
        self.lua.execute(code)


class SlotItemLevelTests(unittest.TestCase):
    def test_login_paints_every_slot(self):
        rt = SlotItemLevelRuntime()
        self.assertEqual(rt.text("HeadSlot"), "264")
        self.assertEqual(rt.text("Trinket1Slot"), "264")

    def test_arena_exit_restores_the_numbers(self):
        rt = SlotItemLevelRuntime()
        # Arena exit: inventory reads as empty for a moment, the old code wiped every slot.
        rt.unequip_data()
        rt.fire("UNIT_INVENTORY_CHANGED", "player")
        self.assertEqual(rt.text("HeadSlot"), "")
        # The zone-in event now repaints once the data is back.
        rt.equip(51310)
        rt.fire("PLAYER_ENTERING_WORLD")
        self.assertEqual(rt.text("HeadSlot"), "264")

    def test_missing_item_id_keeps_the_last_number(self):
        rt = SlotItemLevelRuntime()
        # GetInventoryItemID/Link return nil but the slot still holds an item: never wipe.
        rt.run("Test.items = {}")
        rt.fire("UNIT_INVENTORY_CHANGED", "player")
        self.assertEqual(rt.text("HeadSlot"), "264")

    def test_link_fallback_survives_a_dead_item_id(self):
        rt = SlotItemLevelRuntime()
        rt.lua.execute("""
            Test.items = {}
            for slotID = 1, 17 do Test.links[slotID] = 51311 end
        """)
        rt.fire("GET_ITEM_INFO_RECEIVED")
        self.assertEqual(rt.text("HeadSlot"), "200")

    def test_reopening_the_frame_repaints(self):
        rt = SlotItemLevelRuntime()
        rt.unequip_data()
        rt.fire("UNIT_INVENTORY_CHANGED", "player")
        self.assertEqual(rt.text("HeadSlot"), "")
        rt.equip(51310)
        rt.run("CharacterFrame:Show()")
        self.assertEqual(rt.text("HeadSlot"), "264")

    def test_combat_update_is_deferred_not_lost(self):
        rt = SlotItemLevelRuntime()
        rt.run("Test.combat = true")
        rt.equip(51311)
        rt.fire("UNIT_INVENTORY_CHANGED", "player")
        self.assertEqual(rt.text("HeadSlot"), "264")
        rt.run("Test.combat = false")
        rt.fire("PLAYER_REGEN_ENABLED")
        self.assertEqual(rt.text("HeadSlot"), "200")


if __name__ == "__main__":
    unittest.main()
