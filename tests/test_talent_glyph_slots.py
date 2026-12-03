"""Glyph panel must draw 6 rows even when the client has no glyph data yet.

After a cross-BG the client can answer GetGlyphSocketInfo with no type at all
(nil) or with type 0, and 3.3.5 keeps the socket count at 6. The old loop
skipped every socket then, so the panel came up with headers only.
"""
import io
import unittest
from pathlib import Path

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
SRC = io.open(ROOT / "budsUI/Modules/Blizzard/TalentFrame.lua", encoding="utf-8-sig").read()

start = SRC.index("local function updateGlyphs(height, numGroups)")
end = SRC.index("\nend\n", start) + len("\nend\n")
FUNC = SRC[start:end].replace("local function updateGlyphs", "function updateGlyphs", 1)

STUBS = r"""
frame = {}
SPECS = { [1] = { glyphName = "TALENT_SPEC_PRIMARY_GLYPH" }, [2] = { glyphName = "TALENT_SPEC_SECONDARY_GLYPH" } }
G = { 1, 2, 2, 1, 2, 1 }
GLYPHS = "Glyphs"
TALENT_SPEC_PRIMARY_GLYPH = "Primary"
view = { pet = false, group = 1 }
PANE_BORDER, PANE_HEADER, GLYPH_INDENT, GLYPH_PADDING = 4, 20, 18, 8
GLYPH_ICON_SIZES, GLYPH_ROW_GAP = { 32, 26 }, 8
GLYPH_TYPES = G
glyphEditable = function() return true end
showGlyphTooltip = function() end
GameTooltip = { GetOwner = function() return nil end }

Test = { sockets = {}, numSockets = 6, created = 0, updated = {} }

function GetNumGlyphSockets() return Test.numSockets end
function GetGlyphSocketInfo(socket, group)
    local s = Test.sockets[socket]
    if not s then return nil end
    return s.enabled, s.type, s.spell
end

function MakePanel()
    local panel = {
        sockets = {},
        headers = { { SetPoint = function() end }, { SetPoint = function() end } },
        title = { SetText = function() end },
        background = { SetDesaturated = function() end },
    }
    function panel:SetHeight() end
    function panel:GetFrameLevel() return 130 end
    return panel
end

function MakeButton(panel, socket, glyphType)
    local b = { socket = socket, glyphType = glyphType, points = 0, shown = false, parent = panel,
                level = 128, alpha = 0, slot = { SetFrameLevel = function() end, SetSize = function() end,
                SetPoint = function() end, EnableMouse = function() end } }
    function b:GetParent() return self.parent end
    function b:SetPoint() self.points = self.points + 1 end
    function b:Show() self.shown = true end
    function b:SetFrameLevel(level) self.level = level end
    function b:GetFrameLevel() return self.level end
    function b:SetAlpha(a) self.alpha = a end
    return b
end

function createGlyphRow(panel, socket, glyphType)
    Test.created = Test.created + 1
    local b = MakeButton(panel, socket, glyphType)
    panel.sockets[socket] = b
    return b
end

function updateGlyphRow(button, glyphType, editable)
    Test.updated[button.socket] = glyphType
end

function ResetState(numSockets)
    Test.numSockets = numSockets or 6
    Test.created = 0
    Test.updated = {}
    Test.sockets = {}
    frame.glyphPanel = MakePanel()
end
"""


def boot():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(STUBS)
    lua.execute(FUNC)
    return lua


def run(lua):
    lua.execute("updateGlyphs(538, 1)")
    return lua.eval("Test.created"), lua.eval("frame.glyphPanel.sockets")


class GlyphSlotsTests(unittest.TestCase):
    def test_all_cases(self):
        failed = [name for name, ok in cases() if not ok]
        self.assertEqual(failed, [])


def cases():
    out = []
    # no data at all: socket API returns nothing
    lua = boot()
    lua.execute("ResetState(6)")
    created, sockets = run(lua)
    out.append(("six sockets, no data -> six rows", created == 6))
    majors = [lua.eval(f"frame.glyphPanel.sockets[{i}] and frame.glyphPanel.sockets[{i}].glyphType") for i in range(1, 7)]
    out.append(("fallback layout 1,4,6 major / 2,3,5 minor", majors == [1, 2, 2, 1, 2, 1]))
    out.append(("row raised above the panel art", lua.eval("frame.glyphPanel.sockets[1].level") == 132))
    out.append(("row shown and opaque",
                lua.eval("frame.glyphPanel.sockets[1].shown") and lua.eval("frame.glyphPanel.sockets[1].alpha") == 1))

    # real data: same layout the client reports on a 3.3.5 character
    lua = boot()
    lua.execute("ResetState(6)")
    for i, t in zip(range(1, 7), [1, 2, 2, 1, 2, 1]):
        lua.execute(f"Test.sockets[{i}] = {{ enabled = 1, type = {t}, spell = 5568{i} }}")
    created, _ = run(lua)
    out.append(("real types -> six rows", created == 6))

    # socket count reported as zero -> still six rows, not none
    lua = boot()
    lua.execute("ResetState(0)")
    created, _ = run(lua)
    out.append(("socket count 0 -> six rows", created == 6))

    # second pass reuses rows and only repositions them
    lua2 = boot()
    lua2.execute("ResetState(6)")
    run(lua2)
    before = lua2.eval("Test.created")
    created2, _ = run(lua2)
    out.append(("second pass reuses rows", created2 == before and lua2.eval("frame.glyphPanel.sockets[1].points") >= 2))
    return out


if __name__ == "__main__":
    results = cases()
    for name, ok in results:
        print(("PASS " if ok else "FAIL ") + name)
    print("ALL PASS" if all(ok for _, ok in results) else "FAILED")
