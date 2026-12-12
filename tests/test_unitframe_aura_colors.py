"""Unit frame auras: school-less debuffs are red, and the debuff block sits lower.

School-less (physical) debuffs used to reset the border to the default colour,
which reads as grey; BuffFrame paints them with Blizzard's "none" colour (red).
With DebuffsBelow the buff and debuff blocks also shared the in-row spacing, so
the second block needs a slightly bigger gap.
"""
import re
import unittest
from pathlib import Path
from typing import Any

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
AURAS = ROOT / "budsUI/Modules/UnitFrames/Elements/Auras.lua"


def stack_gap():
    """The extra gap is a tuning constant; tests follow whatever is in the source."""
    match = re.search(r"local STACK_GAP = ([\d.]+)", AURAS.read_text(encoding="utf-8-sig"))
    return float(match.group(1)) if match else 0.0

PRELUDE = r"""
Engine.UnitFrames = { Build = {}, GAP = 2 }
C.Unitframe = { Auras = { PerRow = 7, Spacing = 6, NumBuffs = 12, NumDebuffs = 8 } }
DebuffTypeColor = {
    none = { r = 0.80, g = 0, b = 0 },
    Magic = { r = 0.20, g = 0.60, b = 1.00 },
    Curse = { r = 0.60, g = 0, b = 1.00 },
    Disease = { r = 0.60, g = 0.40, b = 0 },
    Poison = { r = 0, g = 0.60, b = 0 },
}
Test.button = CreateFrame("Frame", nil, UIParent)
"""


class AuraRuntime:
    def __init__(self, debuffs_below=True, order="debuffs"):
        self.lua: Any = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / "tests/wow_stub.lua").read_text(encoding="utf-8-sig"))
        self.lua.execute(PRELUDE)
        self.lua.execute(AURAS.read_text(encoding="utf-8-sig"),
                         "budsUI-0.7.1", self.lua.eval("Engine"))
        self.lua.execute("""
            C.Unitframe.Auras.DebuffsBelow = %s
            C.Unitframe.Auras.AuraOrder = %r
            Test.frame = CreateFrame("Frame", nil, UIParent)
            Engine.UnitFrames.Build.Auras(Test.frame,
                { Width = 220, Buffs = true, Debuffs = true, DebuffsBelow = %s })
        """ % ("true" if debuffs_below else "false", order, "true" if debuffs_below else "false"))

    def border(self, element, debuff_type):
        self.lua.execute("""
            Test.button.borderColor = nil
            Test.frame[%r].PostUpdateIcon(nil, "target", Test.button, 1, 1, 10, 20, %s, false)
        """ % (element, "nil" if debuff_type is None else repr(debuff_type)))
        return self.lua.eval("Test.button.borderColor")

    def stack_offset(self):
        self.lua.execute("""
            Test.frame.Debuffs.visibleDebuffs = 7
            Test.frame.Debuffs.PostUpdate(Test.frame.Debuffs)
        """)
        return self.lua.eval("Test.frame.Buffs.points[1][5]")


class AuraBorderTests(unittest.TestCase):
    def test_school_less_debuff_is_red(self):
        rt = AuraRuntime()
        border = rt.border("Debuffs", None)
        self.assertAlmostEqual(border[1], 0.8)
        self.assertAlmostEqual(border[2], 0.0)
        self.assertAlmostEqual(border[3], 0.0)

    def test_magic_debuff_keeps_its_school_colour(self):
        rt = AuraRuntime()
        border = rt.border("Debuffs", "Magic")
        self.assertAlmostEqual(border[1], 0.2)
        self.assertAlmostEqual(border[2], 0.6)
        self.assertAlmostEqual(border[3], 1.0)

    def test_buffs_do_not_take_the_debuff_colour(self):
        rt = AuraRuntime()
        border = rt.border("Buffs", None)
        self.assertEqual(len(border), 0)


class AuraStackGapTests(unittest.TestCase):
    def test_debuff_block_sits_below_the_buff_block_plus_the_gap(self):
        rt = AuraRuntime()
        size = (220 - 6 * 6) / 7
        expected = -(2 + (size + 6) + stack_gap())  # GAP + one row + the extra stack gap
        self.assertAlmostEqual(rt.stack_offset(), expected, places=4)

    def test_buffs_first_order_gets_the_same_gap(self):
        rt = AuraRuntime(order="buffs")
        size = (220 - 6 * 6) / 7
        rt.lua.execute("""
            Test.frame.Buffs.visibleBuffs = 14
            Test.frame.Buffs.PostUpdate(Test.frame.Buffs)
        """)
        offset = rt.lua.eval("Test.frame.Debuffs.points[1][5]")
        self.assertAlmostEqual(offset, -(2 + 2 * (size + 6) + stack_gap()), places=4)


if __name__ == "__main__":
    unittest.main()
