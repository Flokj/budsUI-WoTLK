"""Gossip card skins for the PvP NPCs ported from FrostAtomUI.

The card builders only read the gossip button texts, so they are exercised here
with fake GossipTitleButtons: queue/stats parsing on the Solo Arena Battlemaster,
ladder rows on the Solo Arena Checkman, class options on Top Killers and both
Arena Spectator schemas (WoWCircle brackets/matches, Warmane live/replay lists).
"""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
Test.realm = "%s"
UnitName = function(unit) return unit == "npc" and Test.npcName or "Player" end
GetRealmName = function() return Test.realm end
K.IsWowCircle = Test.realm:find("WoWCircle") ~= nil
K.IsWarmane = Test.realm:find("Icecrown") ~= nil
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
REFRESH, BACK, PREV, NEXT = "Refresh", "Back", "Previous", "Next"
KILLS = "Kills"
NUMGOSSIPBUTTONS = 12

CLASS_ICON_TCOORDS = {
	MAGE = { 0, 0.25, 0, 0.25 }, WARRIOR = { 0.25, 0.5, 0, 0.25 },
	PALADIN = { 0.5, 0.75, 0, 0.25 }, PRIEST = { 0.75, 1, 0, 0.25 },
}
RAID_CLASS_COLORS = {
	MAGE = { r = 0.25, g = 0.78, b = 0.92 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
	PALADIN = { r = 0.96, g = 0.55, b = 0.73 }, PRIEST = { r = 1, g = 1, b = 1 },
}
LOCALIZED_CLASS_NAMES_MALE = { MAGE = "Mage", WARRIOR = "Warrior", PALADIN = "Paladin", PRIEST = "Priest" }
function SelectGossipOption() end
function GossipFrameUpdate() end

Test.hooks = {}
function hooksecurefunc(name, func)
	Test.hooks[name] = Test.hooks[name] or {}
	Test.hooks[name][#Test.hooks[name] + 1] = func
end
function FireHook(name, ...)
	for _, func in ipairs(Test.hooks[name] or {}) do
		func(...)
	end
end

K.CreateGlyph = function(parent, name, size, layer)
	local glyph = parent:CreateFontString(nil, layer or "OVERLAY")
	glyph:SetFont("fa-solid", size)
	if name then glyph:SetText(name) end
	return glyph
end
K.SetGlyph = function(region, name, size)
	if size then region:SetFont("fa-solid", size) end
	region:SetText(name or "")
end

GossipFrame = CreateFrame("Frame", "GossipFrame", UIParent)
GossipFrame:Hide()
GossipGreetingScrollChildFrame = CreateFrame("Frame", "GossipGreetingScrollChildFrame", GossipFrame)
GossipGreetingText = CreateFrame("FontString", "GossipGreetingText", GossipFrame)
GossipFrameGreetingPanel = CreateFrame("Frame", "GossipFrameGreetingPanel", GossipFrame)
GossipSpacerFrame = CreateFrame("Frame", "GossipSpacerFrame", GossipFrame)
for i = 1, NUMGOSSIPBUTTONS do
	local button = CreateFrame("Button", "GossipTitleButton" .. i, GossipFrame)
	button:SetWidth(200)
	button.type = "Gossip"
	CreateFrame("Texture", "GossipTitleButton" .. i .. "GossipIcon", button)
end

function Test.setGossip(npc, ...)
	Test.npcName = npc
	local count = select("#", ...)
	for i = 1, NUMGOSSIPBUTTONS do
		local button = _G["GossipTitleButton" .. i]
		local text = i <= count and select(i, ...) or nil
		button:SetID(i)
		button:SetText(text or "")
		if text then button:Show() else button:Hide() end
	end
end

function Test.card(index)
	return _G["GossipTitleButton" .. index].gossipCard
end

function Test.cardHeight(index)
	local card = Test.card(index)
	return card and card:GetHeight() or -1
end

function Test.buttonHeight(index)
	return _G["GossipTitleButton" .. index]:GetHeight()
end

function Test.cardField(index, field)
	local card = Test.card(index)
	if not card then return nil end
	for _, view in pairs(card.views) do
		local region = view[field]
		if region and region.GetText then
			return region:GetText()
		end
	end
end

function Test.roleIcons(index)
	local view
	for _, candidate in pairs(Test.card(index).views) do
		view = candidate
	end
	if not view or not view.roles then return 0, 0 end
	local shown = 0
	for i = 1, #view.roles do
		if view.roles[i].icon:IsShown() then
			shown = shown + 1
		end
	end
	return shown, #view.roles
end

function Test.findPanel()
	for _, frame in ipairs(Test.frames) do
		if frame.rows and frame.caption then
			return frame
		end
	end
end

function Test.panelField(index, field)
	local panel = Test.findPanel()
	local row = panel and panel.rows[index]
	local region = row and row[field]
	return region and region:GetText() or nil
end

function Test.roleDesaturated(index, role)
	local view
	for _, candidate in pairs(Test.card(index).views) do
		view = candidate
	end
	return view and view.roles[role] and view.roles[role].icon.desaturated
end
"""


class GossipRuntime:
    def __init__(self, realm="WoWCircle"):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE % realm)
        self.engine = self.lua.eval("Engine")
        for rel in (
            "budsUI/Core/ClassIcons.lua",
            "budsUI/Modules/Blizzard/GossipCards.lua",
            "budsUI/Modules/Blizzard/PvP/ArenaSpectator.lua",
            "budsUI/Modules/Blizzard/PvP/SoloBattlemaster.lua",
            "budsUI/Modules/Blizzard/PvP/SoloCheckman.lua",
            "budsUI/Modules/Blizzard/PvP/TopKillers.lua",
        ):
            self.load(rel)

    def load(self, rel):
        src = (ROOT / rel).read_text(encoding="utf-8-sig")
        self.lua.execute(src, "budsUI-0.8", self.engine)

    def show(self, npc, *texts):
        self.lua.execute("Test.setGossip(...)", npc, *texts)
        self.lua.execute("FireHook('GossipFrameUpdate')")

    def card_height(self, index):
        return self.lua.eval("Test.cardHeight(%d)" % index)

    def button_height(self, index):
        return self.lua.eval("Test.buttonHeight(%d)" % index)

    def field(self, index, name):
        value = self.lua.eval("Test.cardField(%d, %r)" % (index, name))
        return None if value is None else str(value)

    def role_icons(self, index):
        return self.lua.eval("Test.roleIcons(%d)" % index)

    def role_desaturated(self, index, role):
        return bool(self.lua.eval("Test.roleDesaturated(%d, %d)" % (index, role)))

    def panel_field(self, index, name):
        value = self.lua.eval("Test.panelField(%d, %r)" % (index, name))
        return None if value is None else str(value)

    def run(self, code):
        self.lua.execute(code)


class SoloBattlemasterTests(unittest.TestCase):
    QUEUE = "2v2\n\nQueued Players: 4\nQueued Melees: 1\nQueued Casters: 2\nQueued Healers: 1"

    def test_queue_card_shows_title_total_and_roles(self):
        rt = GossipRuntime()
        rt.show("Solo Arena Battlemaster", self.QUEUE, "Sign up 2v3")
        self.assertEqual(rt.card_height(1), 64)
        self.assertEqual(rt.field(1, "title"), "2v2")
        self.assertEqual(rt.field(1, "total"), "4")
        self.assertEqual(rt.role_icons(1), (3, 3))

    def test_empty_role_is_dimmed_and_desaturated(self):
        rt = GossipRuntime()
        rt.show("Solo Arena Battlemaster", "2v2\n\nQueued Players: 2\nQueued Healers: 0")
        self.assertEqual(rt.role_icons(1), (1, 1))
        self.assertTrue(rt.role_desaturated(1, 1))

    def test_action_cards_are_sized_by_priority(self):
        rt = GossipRuntime()
        rt.show("Solo Arena Battlemaster", "Sign up 2v3", "Create group", "Disband group")
        self.assertEqual(rt.card_height(1), 34)  # primary "Sign up"
        self.assertEqual(rt.card_height(2), 28)  # secondary "Create"
        self.assertEqual(rt.card_height(3), 28)  # secondary "Disband"

    def test_gossip_text_is_replaced_by_the_card(self):
        rt = GossipRuntime()
        rt.show("Solo Arena Battlemaster", self.QUEUE)
        self.assertEqual(rt.lua.eval("_G['GossipTitleButton1']:GetText()"), "")
        self.assertGreater(rt.button_height(1), 64)  # card plus row gap

    def test_stats_card_parses_wins_and_losses(self):
        rt = GossipRuntime()
        stats = "SoloQ 2v2 Wins: 12 / SoloQ 2v2 Losses: 7"
        rt.show("Solo Arena Battlemaster", stats)
        self.assertEqual(rt.field(1, "caption"), "2v2")
        self.assertIn("12", rt.field(1, "headline"))


class SoloCheckmanTests(unittest.TestCase):
    def test_ladder_row_gets_a_class_icon_and_rank(self):
        rt = GossipRuntime()
        rt.show("Solo Arena Checkman", "Show 2v2 stats", "1 - Vasya [Paladin] 65%")
        self.assertEqual(rt.card_height(1), 44)
        self.assertEqual(rt.card_height(2), 24)
        self.assertEqual(rt.field(2, "rank"), "1")
        self.assertEqual(rt.field(2, "name"), "Vasya")
        self.assertEqual(rt.field(2, "winrate"), "65%")
        self.assertEqual(rt.field(2, "rating"), "1")

    def test_rank_without_class_still_renders(self):
        rt = GossipRuntime()
        rt.show("Solo Arena Checkman", "2 - Anonymous 55%")
        self.assertEqual(rt.card_height(1), 24)
        self.assertEqual(rt.field(1, "rank"), "1")  # place in the list, not the ladder index
        self.assertEqual(rt.field(1, "rating"), "2")


class TopKillersTests(unittest.TestCase):
    def test_class_options_are_cards_in_two_columns(self):
        rt = GossipRuntime()
        rt.show("Top Killers", "Top 10 Warriors", "Top 10 Mages")
        self.assertEqual(rt.card_height(1), 26)
        self.assertEqual(rt.field(1, "label"), "Warrior")
        self.assertEqual(rt.lua.eval("_G['GossipTitleButton1']:GetWidth()"), 100)  # halved for 2 columns

    def test_death_list_fills_the_panel(self):
        rt = GossipRuntime()
        rt.show("Top Killers", "Top 10 Warriors")
        rt.run("""
            FireHook('SelectGossipOption', 1)
            Fire('CHAT_MSG_SYSTEM', 'Top 10 players by kills')
            Fire('CHAT_MSG_SYSTEM', 'Name: Vasya, Kills: 1234')
        """)
        self.assertEqual(rt.panel_field(1, "name"), "Vasya")
        self.assertEqual(rt.panel_field(1, "kills"), "1 234")


class ArenaSpectatorCircleTests(unittest.TestCase):
    def test_bracket_card(self):
        rt = GossipRuntime("WoWCircle")
        rt.show("Arena Spectator", "2v2 - Spectators count: 5")
        self.assertEqual(rt.card_height(1), 44)
        self.assertEqual(rt.field(1, "label"), "2v2")
        self.assertEqual(rt.field(1, "count"), "5")

    def test_match_card_has_two_class_icon_rows(self):
        rt = GossipRuntime("WoWCircle")
        rt.show(
            "Arena Spectator",
            "VasyaWarrior MashaPaladin [1900] - PetyaMage OlyaPriest [1850]",
        )
        self.assertEqual(rt.card_height(1), 27)
        self.assertEqual(rt.field(1, "left"), "1900")
        self.assertEqual(rt.field(1, "right"), "1850")

    def test_nav_options_become_buttons(self):
        rt = GossipRuntime("WoWCircle")
        rt.show("Arena Spectator", "Back", "Refresh")
        self.assertEqual(rt.lua.eval("Test.hooks and 1 or 0"), 1)
        nav = rt.lua.eval("(function() local n = 0; for i = 1, 12 do local b = _G['GossipTitleButton' .. i]; if b:IsShown() and b.gossipCard == nil then n = n + 1 end end; return n end)()")
        self.assertEqual(nav, 0)  # both option buttons turned into nav buttons


class ArenaSpectatorWarmaneTests(unittest.TestCase):
    def test_live_grid(self):
        rt = GossipRuntime("Icecrown")
        rt.show("Arena Spectator", "Spectate live 2vs2 games")
        self.assertEqual(rt.card_height(1), 30)
        self.assertEqual(rt.field(1, "label"), "2v2")

    def test_top_replay_grid_shows_hours(self):
        rt = GossipRuntime("Icecrown")
        rt.show("Arena Spectator", "Replay top 3vs3 of the last 24 hours")
        self.assertEqual(rt.card_height(1), 30)
        self.assertEqual(rt.field(1, "note"), "%d h" % 24)

    def test_live_match_card(self):
        rt = GossipRuntime("Icecrown")
        rt.show("Arena Spectator", "(1850) Alpha Beta -VS- Gamma Delta (1800)")
        self.assertEqual(rt.card_height(1), 40)  # 2 lines * 13 + 2 * 7
        self.assertEqual(rt.field(1, "vs"), "vs")

    def test_replay_card(self):
        rt = GossipRuntime("Icecrown")
        rt.show("Arena Spectator", "(1850) 'Alpha Beta' VS 'Gamma Delta' (1800)")
        self.assertEqual(rt.card_height(1), 27)

    def test_empty_back_button_keeps_the_card(self):
        rt = GossipRuntime("Icecrown")
        rt.show("Arena Spectator", "Back")
        self.assertEqual(rt.card_height(1), 44)  # empty-state card on the Back button


if __name__ == "__main__":
    unittest.main()
