"""Number rows must display their current value.

3.3.5 EditBox:SetNumeric(true) silently drops text that carries a percent sign,
a unit suffix or a decimal separator, so rows like UI Scale ("0.71"),
Cooldown threshold ("3s") and Pet bar scale ("90%") opened with an empty box
while plain integers (chat bubble font size) were fine. FrostAtomUI never sets
the numeric filter; the port did.
"""
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

PRELUDE = r"""
Test.boxes = {}
local originalCreateFrame = CreateFrame
CreateFrame = function(kind, ...)
    local frame = originalCreateFrame(kind, ...)
    if kind == "EditBox" then Test.boxes[#Test.boxes + 1] = frame end
    return frame
end
C.General = { UIScale = 0.71 }
C.Cooldown = { Enable = true, FontSize = 15, Threshold = 3 }
C.ActionBar = { PetBarScale = 0.9 }
C.Chat = { FontSize = 14 }
"""

CASES = r"""
local cases = {
    { group = "General", option = "UIScale", label = "UI Scale", type = "number", min = 0.4, max = 1.2, step = 0.01 },
    { group = "Cooldown", option = "Threshold", label = "Threshold", type = "number", min = 0, max = 30, step = 1, unit = "s" },
    { group = "ActionBar", option = "PetBarScale", label = "Pet bar scale", type = "number", min = 0.5, max = 1.5, step = 0.05, percent = true },
    { group = "Chat", option = "FontSize", label = "Chat font size", type = "number", min = 8, max = 32, step = 1 },
}
Test.rows = {}
for index, entry in ipairs(cases) do
    Test.rows[index] = configNS.creators.number(UIParent, entry)
    Test.rows[index].Refresh()
end
"""


class NumberRowTests(unittest.TestCase):
    def setUp(self):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute((ROOT / "tests/config_stub.lua").read_text(encoding="utf-8-sig"))
        for name in ("Locales/enUS.lua", "Controls.lua"):
            self.lua.execute((ROOT / "budsUI_Config" / name).read_text(encoding="utf-8-sig"),
                             "budsUI_Config", self.lua.globals().configNS)
        self.lua.execute(PRELUDE)
        self.lua.execute(CASES)

    def box_text(self, index):
        return self.lua.execute("return Test.boxes[%d]:GetText()" % index)

    def test_box_shows_decimal_percent_and_unit_values(self):
        self.assertEqual(self.box_text(1), "0.71")
        self.assertEqual(self.box_text(2), "3s")
        self.assertEqual(self.box_text(3), "90%")
        self.assertEqual(self.box_text(4), "14")

    def test_value_box_keeps_free_text_so_suffixes_survive(self):
        numeric = [self.lua.execute("return Test.boxes[%d].numeric" % i) for i in (1, 2, 3, 4)]
        self.assertEqual(numeric, [None, None, None, None])

    def test_commit_parses_the_displayed_value(self):
        self.lua.execute("Test.boxes[2].OnCommit(Test.boxes[2])")
        self.assertEqual(self.lua.execute("return C.Cooldown.Threshold"), 3)
        self.lua.execute("""
            Test.boxes[3]:SetText("75%")
            Test.boxes[3].OnCommit(Test.boxes[3])
        """)
        self.assertEqual(self.lua.execute("return C.ActionBar.PetBarScale"), 0.75)


if __name__ == "__main__":
    unittest.main()
