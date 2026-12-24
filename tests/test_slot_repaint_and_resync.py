"""Slots track Blizzard's own repaint, cooldown text re-syncs from the action bar.

The paperdoll repaints a slot through PaperDollItemSlotButton_Update on every
equip/cooldown event, so the item level text follows that hook instead of a
hand-picked event list. Action bars only push SetCooldown sometimes (reload,
page flip), so the timer re-reads GetActionCooldown on bar events.
"""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

ITEM_LEVEL_PRELUDE = r"""
C.Misc.ItemLevel = true
C.Cooldown = { Enable = true, FontSize = 17, AuraFontSize = 25, Threshold = 3 }

NumberFontNormal = { GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "OUTLINE" end }
CharacterFrame = CreateFrame("Frame", "CharacterFrame", UIParent)
CharacterFrame:Hide()
CreateFrame("Button", "CharacterHeadSlot", CharacterFrame)
CreateFrame("Button", "CharacterTrinket0Slot", CharacterFrame)

IsAddOnLoaded = function() return false end
Test.ilevel = { [51310] = 264, [51311] = 200 }
Test.items, Test.links, Test.textures = {}, {}, {}

function GetInventorySlotInfo(name)
	if name == "HeadSlot" then return 1 end
	if name == "Trinket0Slot" then return 13 end
end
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

-- Blizzard paints slots through this global; the module hooks it.
function PaperDollItemSlotButton_Update(button) Test.painted = (Test.painted or 0) + 1 end
"""

COOLDOWN_PRELUDE = r"""
C.Cooldown = { Enable = true, FontSize = 17, AuraFontSize = 25, Threshold = 3 }
IsAddOnLoaded = function() return false end
function hooksecurefunc(tbl, key, fn)
	local orig = tbl[key]
	tbl[key] = function(...) orig(...) fn(...) end
end
getmetatable(UIParent).__index.SetCooldown = function() end
ActionButton1Cooldown = CreateFrame("Cooldown", "ActionButton1Cooldown", UIParent)
ActionButton1 = CreateFrame("Button", "ActionButton1", UIParent)
ActionButton1.action = 1
ActionButton1.cooldown = ActionButton1Cooldown
K.TimeColors = { "|cffff0000", "|cffffff00", "|cffffffff" }
K.TimeFormats = { { 1, "%.1f" }, { 1, "%d" }, { 60, "%dm" } }
K.GetTimeInfo = function(value) return value, 2, 0 end
Test.actionCooldown = { 0, 0 }
function GetActionCooldown(action) return Test.actionCooldown[1], Test.actionCooldown[2], 1 end
"""


def boot(prelude):
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
    lua.execute(prelude)
    return lua


class ItemLevelRepaintTests(unittest.TestCase):
    def setUp(self):
        self.lua = boot(ITEM_LEVEL_PRELUDE)
        self.lua.execute((ROOT / "budsUI/Modules/Misc/SlotItemLevel.lua").read_text(encoding="utf-8-sig"),
                         "budsUI-0.7.1", self.lua.eval("Engine"))
        self.lua.execute("""
            Test.items = { [1] = 51310 }
            Test.links = { [1] = 51310 }
            Test.textures = { [1] = "Interface\\\\Icons\\\\inv_helmet" }
        """)
        self.lua.execute("Fire('PLAYER_LOGIN')")

    def head_slot_text(self):
        return self.lua.eval("tostring(CharacterHeadSlot.t:GetText())")

    def repaint(self, item_id):
        self.lua.execute("""
            Test.items[1], Test.links[1], Test.textures[1] = %d, %d, "Interface\\\\Icons\\\\inv_helmet"
        """ % (item_id, item_id))
        self.lua.execute("PaperDollItemSlotButton_Update(CharacterHeadSlot)")

    def test_slot_text_follows_the_blizzard_repaint(self):
        self.assertEqual(self.head_slot_text(), "264")
        self.repaint(51311)
        self.assertEqual(self.head_slot_text(), "200")

    def test_repaint_happens_without_any_inventory_event(self):
        painted_before = self.lua.eval("Test.painted or 0")
        self.repaint(51311)
        self.assertGreater(self.lua.eval("Test.painted"), painted_before)
        self.assertEqual(self.head_slot_text(), "200")

    def test_empty_slot_clears_the_text(self):
        self.lua.execute("""
            Test.items[1], Test.links[1], Test.textures[1] = nil, nil, nil
            PaperDollItemSlotButton_Update(CharacterHeadSlot)
        """)
        self.assertEqual(self.head_slot_text(), "")

    def test_bag_slot_buttons_are_not_painted(self):
        self.lua.execute("""
            CreateFrame("Button", "CharacterBag0Slot", CharacterFrame)
            CharacterBag0Slot:SetID(20)
            CreateFrame("Button", "StuffingFBag0Slot", CharacterFrame)
            StuffingFBag0Slot:SetID(20)
            Test.items[20], Test.links[20], Test.textures[20] = 51310, 51310, "Interface\\\\Icons\\\\inv_misc_bag"
            PaperDollItemSlotButton_Update(CharacterBag0Slot)
            PaperDollItemSlotButton_Update(StuffingFBag0Slot)
        """)
        self.assertTrue(self.lua.eval("CharacterBag0Slot.t == nil"))
        self.assertTrue(self.lua.eval("StuffingFBag0Slot.t == nil"))


class CooldownResyncTests(unittest.TestCase):
    def setUp(self):
        self.lua = boot(COOLDOWN_PRELUDE)
        self.lua.execute((ROOT / "budsUI/Modules/ActionBars/Cooldowns.lua").read_text(encoding="utf-8-sig"),
                         "budsUI-0.7.1", self.lua.eval("Engine"))

    def fire(self, event):
        self.lua.execute("Fire(%r)" % event)

    def test_bar_event_starts_a_missing_timer(self):
        self.lua.execute("Test.actionCooldown = { GetTime() - 10, 120 }")
        self.fire("ACTIONBAR_UPDATE_COOLDOWN")
        self.assertIsNotNone(self.lua.eval("ActionButton1Cooldown.timer"))
        self.assertTrue(self.lua.eval("ActionButton1Cooldown.timer:IsShown()"))
        self.assertEqual(self.lua.eval("ActionButton1Cooldown.timer.duration"), 120)

    def test_finished_cooldown_hides_the_timer(self):
        self.lua.execute("Test.actionCooldown = { GetTime() - 10, 120 }")
        self.fire("ACTIONBAR_UPDATE_COOLDOWN")
        self.lua.execute("Test.actionCooldown = { 0, 0 }")
        self.fire("ACTIONBAR_UPDATE_COOLDOWN")
        self.assertFalse(self.lua.eval("ActionButton1Cooldown.timer:IsShown()"))


if __name__ == "__main__":
    unittest.main()
