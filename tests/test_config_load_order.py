"""GUI toggles for default-off features (SplitBars, ThreatMeter) must survive the
3.3.5 SavedVariables load order: profile values land in C only at ADDON_LOADED,
so file-scope gates would always see the Settings.lua default."""
from pathlib import Path
from typing import Any
import unittest

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = """
Test.combat = false
Test.loggedIn = false
CUSTOM_CLASS_COLORS = { MAGE = { r = 0.2, g = 0.4, b = 0.8 } }
RAID_CLASS_COLORS = CUSTOM_CLASS_COLORS
UnitDetailedThreatSituation = function() return 0, 0, 100 end
UnitIsVisible = function() return true end
UnitIsDead = function() return false end
UnitIsPlayer = function() return false end
UnitCanAttack = function() return true end
UnitName = function() return "Mob" end
GetNumRaidMembers = function() return 0 end
GetNumPartyMembers = function() return 0 end
K.CreateBorder = function() end
UnitClass = function() return "Mage", "MAGE" end
RegisterStateDriver = function() end

-- Core/API.lua installs Frame:CreatePanel; emulate it here.
local FrameMT = getmetatable(UIParent).__index
function FrameMT:CreatePanel(_, w, h, ...)
    if w and h then self:SetSize(w, h) end
    if select("#", ...) >= 3 then self:SetPoint(...) end
end
PetActionBarFrame = CreateFrame("Frame", "PetActionBarFrame", UIParent)
PetHolder = nil
MultiBarBottomRight = CreateFrame("Frame", "MultiBarBottomRight", UIParent)
for i = 1, 12 do
    _G["MultiBarBottomRightButton" .. i] = CreateFrame("Button", "MultiBarBottomRightButton" .. i, MultiBarBottomRight)
end
Bar1Holder = CreateFrame("Frame", "Bar1Holder", UIParent)
"""


def load(lua, directory, files, namespace):
    for name in files:
        path = ROOT / directory / name
        lua.execute(path.read_text(encoding="utf-8-sig"), directory, namespace)


def boot(threat_enable=False, split_bars=False) -> Any:
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    load(lua, "tests", ("wow_stub.lua", "config_stub.lua"), None)
    lua.execute(PRELUDE)
    engine = lua.globals().Engine
    # File-load phase: in 3.3.5 SavedVariables are assigned only after the
    # addon's files ran, so budsUIData is nil here and the merge is a no-op.
    lua.execute("budsUIData = nil")
    load(lua, "budsUI",
         ("Config/Settings.lua", "Config/Positions.lua", "Modules/Profiles/Core.lua"), engine)
    load(lua, "budsUI",
         ("Core/Panels.lua", "Modules/ActionBars/Bar5.lua", "Modules/Misc/ThreatMeter.lua"), engine)
    # Client phase: SavedVariables assigned, then events fire in order.
    lua.execute(
        "budsUIData = { ActiveProfiles = { ['Realm-Player'] = 'Default' }, "
        "Profiles = { Default = { ThreatMeter = { Enable = %s }, "
        "ActionBar = { SplitBars = %s } } } }"
        % ("true" if threat_enable else "false", "true" if split_bars else "false"))
    lua.execute("Test.loggedIn = true; Fire('ADDON_LOADED', 'budsUI')")
    lua.execute("Fire('PLAYER_LOGIN')")
    return lua


PRELUDE_EXTRA = """
-- Battery-boot stubs: flattened globals + module init deps.
hooksecurefunc = function() end
MAX_PLAYER_LEVEL = 80
K.Level = 80
K.NoScaleMult = 1
K.CheckChat = function() return "PARTY" end
LoggingCombat = function() return false end
DurabilityFrame = CreateFrame("Frame", "DurabilityFrame", UIParent)
ItemRefShoppingTooltip1 = CreateFrame("GameTooltip", "ItemRefShoppingTooltip1", UIParent)
ItemRefShoppingTooltip2 = CreateFrame("GameTooltip", "ItemRefShoppingTooltip2", UIParent)
ShoppingTooltip1 = CreateFrame("GameTooltip", "ShoppingTooltip1", UIParent)
ShoppingTooltip2 = CreateFrame("GameTooltip", "ShoppingTooltip2", UIParent)
"""

PRELUDE_SCROLLBTN = """
-- ScrollButton.lua needs chat frames + animation stubs.
NUM_CHAT_WINDOWS = 7
for i = 1, NUM_CHAT_WINDOWS do
    _G["ChatFrame" .. i] = CreateFrame("Frame", "ChatFrame" .. i, UIParent)
end
local frameMT = getmetatable(UIParent).__index
function frameMT:IsShown() return self.shown or false end
function frameMT:AtBottom() return true end
function frameMT:ScrollToBottom() end
function frameMT:AddMessage() end
function frameMT:CreateAnimationGroup()
    local group = CreateFrame("Frame", nil, self)
    function group:CreateAnimation(_kind)
        local a = CreateFrame("Frame", nil, self)
        a.SetChange = function() end
        a.SetDuration = function() end
        return a
    end
    group.SetLooping = function() end
    group.Play = function() self.playing = true end
    group.Stop = function() self.playing = false end
    return group
end
K.CreateGlyph = function(parent, _glyph, _size, _layer, _outline)
    return CreateFrame("Frame", nil, parent)
end
-- Real hooking so AddMessage -> update() -> button:Show() can be exercised.
function hooksecurefunc(object, method, hook)
    local orig = object[method]
    object[method] = function(self, ...)
        if orig then orig(self, ...) end
        hook(self, ...)
    end
end
"""

LOAD_ORDER = ("Config/Settings.lua", "Config/Positions.lua", "Modules/Profiles/Core.lua",
              "Config/Filters/Announcements.lua",
              "Modules/Announcements/Interrupt.lua",
              "Modules/Automation/LoggingCombat.lua",
              "Modules/Misc/PulseCD.lua",
              "Modules/Loot/AutoGreed.lua",
              "Modules/Tooltip/SpellID.lua")


def load_battery(enabled) -> Any:
    """Boot the transformed module battery with the given profile toggles on."""
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    load(lua, "tests", ("wow_stub.lua", "config_stub.lua"), None)
    lua.execute(PRELUDE + PRELUDE_EXTRA)
    engine = lua.globals().Engine
    lua.execute("budsUIData = nil")
    load(lua, "budsUI", LOAD_ORDER, engine)
    profile = []
    for path in ("Announcements.Interrupt", "Automation.LoggingCombat",
                 "PulseCD.Enable", "Loot.AutoGreed", "Tooltip.SpellID"):
        group, key = path.split(".")
        profile.append("%s = { %s = %s }" % (group, key, "true" if enabled.get(path) else "false"))
    lua.execute(
        "budsUIData = { ActiveProfiles = { ['Realm-Player'] = 'Default' }, "
        "Profiles = { Default = { %s } } }" % ", ".join(profile))
    lua.execute("Test.loggedIn = true; Fire('ADDON_LOADED', 'budsUI')")
    lua.execute("Fire('PLAYER_LOGIN')")
    return lua


def registered_event(lua, event):
    return lua.eval(
        "(function()\n"
        "    local found = 0\n"
        "    for _, f in ipairs(Test.frames) do\n"
        "        if f.events and f.events[%s] then found = found + 1 end\n"
        "    end\n"
        "    return found\n"
        "end)()\n" % ("'" + event + "'"))


def boot_scroll(chat_enabled: bool) -> Any:
    """Boot the ScrollButton module with the merged profile's Chat.Enable."""
    lua: Any = LuaRuntime(unpack_returned_tuples=True)
    load(lua, "tests", ("wow_stub.lua", "config_stub.lua"), None)
    lua.execute(PRELUDE + PRELUDE_EXTRA + PRELUDE_SCROLLBTN)
    engine = lua.globals().Engine
    lua.execute("budsUIData = nil")
    load(lua, "budsUI",
         ("Config/Settings.lua", "Config/Positions.lua", "Modules/Profiles/Core.lua",
          "Modules/Chat/ScrollButton.lua"), engine)
    lua.execute(
        "budsUIData = { ActiveProfiles = { ['Realm-Player'] = 'Default' }, "
        "Profiles = { Default = { Chat = { Enable = %s } } } }" % ("true" if chat_enabled else "false"))
    lua.execute("Test.loggedIn = true; Fire('ADDON_LOADED', 'budsUI')")
    lua.execute("Fire('PLAYER_LOGIN')")
    return lua


def scroll_buttons(lua) -> int:
    """Count created scroll buttons (Buttons with a .glyph whose parent is a ChatFrameN)."""
    return lua.eval(
        "(function()\n"
        "    local n = 0\n"
        "    for _, f in ipairs(Test.frames) do\n"
        "        if f.kind == 'Button' and f.glyph and f.parent and f.parent.name\n"
        "           and f.parent.name:match('^ChatFrame%d+$') then\n"
        "            n = n + 1\n"
        "        end\n"
        "    end\n"
        "    return n\n"
        "end)()")


class ConfigLoadOrderTests(unittest.TestCase):
    def test_threat_meter_initializes_when_profile_enables_it(self):
        # Bug: file-scope gate saw the Settings.lua default (false) and returned,
        # so the PLAYER_LOGIN loader was never registered even after the profile
        # merge set C.ThreatMeter.Enable = true.
        lua = boot(threat_enable=True)
        self.assertIsNotNone(lua.globals().budsUIThreatMeter)

    def test_threat_meter_stays_off_at_default(self):
        lua = boot(threat_enable=False)
        self.assertIsNone(lua.globals().budsUIThreatMeter)

    def test_split_bars_layout_applies_from_profile_after_reload(self):
        lua = boot(split_bars=True)
        g = lua.globals()
        self.assertTrue(g.SplitBarLeft.IsShown(g.SplitBarLeft))
        self.assertTrue(g.SplitBarRight.IsShown(g.SplitBarRight))
        # Two rows of buttons instead of three: (34*2 + 3) == 71.
        self.assertEqual(g.ActionBarAnchor.GetHeight(g.ActionBarAnchor), 71)
        self.assertEqual(g.Bar5Holder.allPoints.name, "SplitBarLeft")
        # Button 1 anchors to the left split block.
        self.assertEqual(g.MultiBarBottomRightButton1.points[1][2].name, "SplitBarLeft")
        self.assertEqual(g.MultiBarBottomRightButton1.points[1][3], "TOPLEFT")

    def test_default_layout_unaffected_when_split_off(self):
        lua = boot(split_bars=False)
        g = lua.globals()
        self.assertFalse(g.SplitBarLeft.IsShown(g.SplitBarLeft))
        self.assertFalse(g.SplitBarRight.IsShown(g.SplitBarRight))
        self.assertEqual(g.ActionBarAnchor.GetHeight(g.ActionBarAnchor), 108)
        self.assertEqual(g.Bar5Holder.allPoints.name, "ActionBarAnchor")

    def test_class_battery_initializes_when_profile_enables(self):
        lua = load_battery({
            "Announcements.Interrupt": True, "Automation.LoggingCombat": True,
            "PulseCD.Enable": True, "Loot.AutoGreed": True, "Tooltip.SpellID": True,
        })
        g = lua.globals()
        # Announcement module armed its CLEU listener.
        self.assertGreater(registered_event(lua, "COMBAT_LOG_EVENT_UNFILTERED"), 0)
        # Combat-log auto-logger armed its PEW listener.
        self.assertGreater(registered_event(lua, "PLAYER_ENTERING_WORLD"), 0)
        # PulseCD frame (named, created at login when enabled).
        self.assertIsNotNone(g.PulseCDFrame)
        # Auto-greed armed its loot-roll listener.
        self.assertGreater(registered_event(lua, "START_LOOT_ROLL"), 0)
        # Spell-ID tooltip hook installed.
        self.assertIsNotNone(g.GameTooltip.scripts.OnTooltipSetSpell)

    def test_class_battery_stays_off_at_defaults(self):
        lua = load_battery({})
        g = lua.globals()
        self.assertEqual(registered_event(lua, "COMBAT_LOG_EVENT_UNFILTERED"), 0)
        self.assertEqual(registered_event(lua, "PLAYER_ENTERING_WORLD"), 0)
        self.assertIsNone(g.PulseCDFrame)
        self.assertEqual(registered_event(lua, "START_LOOT_ROLL"), 0)
        self.assertIsNone(g.GameTooltip.scripts.OnTooltipSetSpell)

    def test_scroll_button_created_for_every_chat_window(self):
        # Bug: the module registered its own PLAYER_LOGIN inside the deferred
        # Init body; on a real client same-pass events do not re-dispatch, so
        # the buttons were never created. Now built directly at the end of Init.
        lua = boot_scroll(chat_enabled=True)
        self.assertEqual(scroll_buttons(lua), 7)
        # Not at the bottom -> a new message shows the scroll-down button.
        lua.execute("ChatFrame1.AtBottom = function() return false end")
        lua.execute("ChatFrame1:AddMessage('hello')")
        shown = lua.eval(
            "(function()\n"
            "    for _, f in ipairs(Test.frames) do\n"
            "        if f.kind == 'Button' and f.glyph and f.parent and f.parent.name == 'ChatFrame1' then\n"
            "            return f:IsShown()\n"
            "        end\n"
            "    end\n"
            "    return false\n"
            "end)()")
        self.assertTrue(shown)

    def test_scroll_button_skipped_when_chat_disabled(self):
        lua = boot_scroll(chat_enabled=False)
        self.assertEqual(scroll_buttons(lua), 0)

    def test_no_double_wrapped_or_pre_login_event_regs_in_deferred_bodies(self):
        # Guard the re-gate transform class: a body deferred to PLAYER_LOGIN must
        # not be wrapped twice (nested Init -> inner loader never fires, module dead)
        # and must not register events that fire before/during PLAYER_LOGIN
        # (same-pass events do not re-dispatch on 3.3.5). Known-benign exceptions
        # are listed with the reason they stay safe.
        import re as _re
        allowed = {
            ("Modules/Blizzard/Bags.lua", "PLAYER_LOGIN"): "money header, event-agnostic; PLAYER_MONEY re-fires",
            ("Modules/Blizzard/TalentFrame.lua", "PLAYER_LOGIN"): "generic queueRefresh; PLAYER_ENTERING_WORLD re-fires",
            ("Modules/Class/Shaman.lua", "PLAYER_LOGIN"): "event-agnostic handler; UNIT_AURA re-fires",
            ("Modules/Chat/ChatFrames.lua", "ADDON_LOADED"): "direct SetupChat call added; the reg is inert",
            ("Modules/Chat/ChatTabs.lua", "ADDON_LOADED"): "direct quick-button alpha call added; the reg is inert",
            ("Modules/Misc/AlreadyKnown.lua", "ADDON_LOADED"): "waits for LOD Blizzard GuildBank/Auction UI (fires on open)",
            ("Modules/Tooltip/ItemCount.lua", "ADDON_LOADED"): "no-op handler",
        }
        bad = []
        for p in (ROOT / "budsUI").rglob("*.lua"):
            if "Libs" in p.parts:
                continue
            src = p.read_text(encoding="utf-8-sig", errors="replace")
            if not _re.search(r"^local function Init\(\)", src, _re.M):
                continue
            if len(_re.findall(r"^local function Init\(\)", src, _re.M)) > 1:
                bad.append("%s: nested Init" % p.relative_to(ROOT / "budsUI").as_posix())
                continue
            lines = src.splitlines()
            init_i = next(i for i, ln in enumerate(lines) if _re.match(r"^local function Init\(\)", ln))
            loader = [i for i, ln in enumerate(lines) if ln.startswith("local initFrame = CreateFrame")]
            end_i = loader[-1] if loader else len(lines)
            for ev in ("ADDON_LOADED", "VARIABLES_LOADED", "PLAYER_LOGIN"):
                for j in range(init_i + 1, end_i):
                    if _re.search(r'RegisterEvent\("' + ev + r'"\)', lines[j]):
                        key = (p.relative_to(ROOT / "budsUI").as_posix(), ev)
                        if key not in allowed:
                            bad.append("%s:%d RegisterEvent(%s)" % (key[0], j + 1, ev))
        self.assertEqual(bad, [], "mis-deferred registrations: %s" % bad)


if __name__ == "__main__":
    unittest.main()
