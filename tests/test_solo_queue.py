"""Solo queue button (WoWCircle) ported from FrostAtomUI.

The button is a plain UIParent frame driven by battlefield status: join (whisper
`.soloq join`), queued (pulse, tooltip waits, search range under the button),
enter (accept the port) and arena (Leave Arena, locked until the fight starts).
"""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
Test.instanceType = "none"
Test.queue = {}
Test.waited = 90000
Test.preparing = false
Test.sent, Test.leaveCalls, Test.accepted = nil, 0, 0

K.IsWowCircle = true
K.IsWarmane = false

C.Media.Blank = "Blank"
C.Misc.SoloQueue = true
C.Misc.SoloQueueSize = 26
C.Misc.SoloQueueQueuedSize = 34
C.Misc.SoloQueueMouseover = true

LEAVE_QUEUE, ENTER_BATTLE, LEAVE_ARENA = "Leave queue", "Enter battle", "Leave arena"
Minimap = CreateFrame("Frame", "Minimap", UIParent)
MiniMapBattlefieldFrame = CreateFrame("Frame", "MiniMapBattlefieldFrame", UIParent)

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

function SecondsToTime(seconds) return math.floor(seconds / 60) .. " min" end

Test.hooks = {}
function hooksecurefunc(name, func)
	Test.hooks[name] = Test.hooks[name] or {}
	Test.hooks[name][#Test.hooks[name] + 1] = func
end
function UnitBuff(unit, name) return Test.preparing and name or nil end
function GetNumPartyMembers() return 0 end
function GetBattlefieldWinner() return nil end
function GetBattlefieldTimeWaited(index) return Test.waited end
function GetBattlefieldEstimatedWaitTime(index) return 0 end
function AcceptBattlefieldPort(index, accept)
	Test.accepted = Test.accepted + 1
	Test.acceptedIndex = index
end
function LeaveBattlefield() Test.leaveCalls = Test.leaveCalls + 1 end
function SendChatMessage(message, chat, language, target) Test.sent = { message, chat, target } end

function GetBattlefieldStatus(index)
	local status = Test.queue[index]
	if not status then return "none" end
	return status, "Alterac Valley", 0, 0, 0, 0
end

function Test.findButton()
	for _, frame in ipairs(Test.frames) do
		if frame.glyph and frame.glow and frame.icon then
			return frame
		end
	end
end

function Test.click()
	local button = Test.findButton()
	button.scripts.OnClick(button)
end
"""


class SoloQueueRuntime:
    def __init__(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        self.lua.execute(
            (ROOT / "budsUI/Modules/Misc/SoloQueue.lua").read_text(encoding="utf-8-sig"),
            "budsUI-0.8",
            self.lua.eval("Engine"),
        )

    def fire(self, event, *args):
        self.lua.execute("Fire(...)", event, *args)

    def button(self, expr):
        return self.lua.eval("(function() local b = Test.findButton() return %s end)()" % expr)

    def state(self):
        return self.lua.eval("Test.findButton().state")

    def click(self):
        self.lua.execute("Test.click()")

    def run(self, code):
        self.lua.execute(code)


class SoloQueueTests(unittest.TestCase):
    def test_idle_button_registers_the_queue(self):
        rt = SoloQueueRuntime()
        self.assertEqual(rt.state(), "join")
        self.assertTrue(rt.button("b:IsShown()"))
        self.assertEqual(rt.button("b:GetWidth()"), 26)
        rt.click()
        self.assertEqual(rt.lua.eval("Test.sent[1]"), ".soloq join")
        self.assertEqual(rt.lua.eval("Test.sent[2]"), "WHISPER")

    def test_queued_state_pulses_and_shows_wait(self):
        rt = SoloQueueRuntime()
        rt.run("Test.queue = { 'queued' }")
        rt.fire("UPDATE_BATTLEFIELD_STATUS")
        self.assertEqual(rt.state(), "queued")
        self.assertEqual(rt.button("b:GetWidth()"), 34)  # queued size
        self.assertIsNotNone(rt.button("b.scripts.OnUpdate"))  # pulse driver attached
        self.assertFalse(rt.lua.eval("MiniMapBattlefieldFrame:IsShown()"))

    def test_search_range_comes_from_system_messages(self):
        rt = SoloQueueRuntime()
        rt.run("Test.queue = { 'queued' }")
        rt.fire("UPDATE_BATTLEFIELD_STATUS")
        rt.fire("CHAT_MSG_SYSTEM", "We are looking for the best team for you on the selection rating [1900-2000]")
        self.assertEqual(rt.button("b.range:GetText()"), "1900-2000")
        self.assertTrue(rt.button("b.range:IsShown()"))

    def test_confirm_turns_into_enter(self):
        rt = SoloQueueRuntime()
        rt.run("Test.queue = { 'confirm' }")
        rt.fire("UPDATE_BATTLEFIELD_STATUS")
        self.assertEqual(rt.state(), "enter")
        rt.click()
        self.assertEqual(rt.lua.eval("Test.accepted"), 1)

    def test_arena_button_leaves_the_game_unless_preparing(self):
        rt = SoloQueueRuntime()
        rt.run('Test.instanceType = "arena"; Test.preparing = true')
        rt.fire("PLAYER_ENTERING_WORLD")
        self.assertEqual(rt.state(), "arena")
        self.assertTrue(rt.button("b.locked"))
        rt.click()
        self.assertEqual(rt.lua.eval("Test.leaveCalls"), 0)  # locked during preparation
        rt.run("Test.preparing = false")
        rt.fire("UNIT_AURA", "player")
        self.assertFalse(rt.button("b.locked"))
        rt.click()
        self.assertEqual(rt.lua.eval("Test.leaveCalls"), 1)

    def test_battleground_hides_the_button(self):
        rt = SoloQueueRuntime()
        rt.run('Test.instanceType = "pvp"')
        rt.fire("PLAYER_ENTERING_WORLD")
        self.assertIsNone(rt.state())
        self.assertFalse(rt.button("b:IsShown()"))

    def test_disabled_setting_hides_the_button(self):
        rt = SoloQueueRuntime()
        rt.run("C.Misc.SoloQueue = false")
        rt.fire("UPDATE_BATTLEFIELD_STATUS")
        self.assertFalse(rt.button("b:IsShown()"))


if __name__ == "__main__":
    unittest.main()
