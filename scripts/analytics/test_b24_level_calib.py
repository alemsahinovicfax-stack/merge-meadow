"""Testovi čistih funkcija b24_level_calib.py (bez modela b24_economy_sim).

  python -m unittest scripts/analytics/test_b24_level_calib.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import b24_level_calib as lc  # noqa: E402


class AssistDataTest(unittest.TestCase):
    def test_shipped_switches_and_curve_are_sane(self):
        # Review N-28 (2026-12-29): Second wind ON, gentle curve OFF.
        a = lc.read_assist()
        self.assertFalse(a["gentle_on"])
        self.assertTrue(a["second_wind_on"])
        self.assertEqual(sorted(a["gentle"]), list(range(15, 26)))
        prev = 1.0
        for lv in range(15, 26):
            s = a["gentle"][lv]["obstacle_scale"]
            self.assertLess(s, 1.0)
            self.assertLessEqual(s, prev, f"L{lv} not emptier than L{lv - 1}")
            prev = s
        self.assertEqual([round(c, 3) for c in lc.second_wind_cuts(a)], [0.0, 0.1, 0.2, 0.3])


class ApplyTest(unittest.TestCase):
    CFG = {"orm": 3.0, "pair_chance": 0.4, "obstacle_chance": 0.37}

    @staticmethod
    def rows(c: dict) -> float:
        return c["obstacle_chance"] * c["orm"]

    def test_curve_scales_only_the_stream_and_never_raises_pairs(self):
        c = lc.apply_assist(self.CFG, {"obstacle_scale": 0.5, "pair_chance": 0.35})
        self.assertAlmostEqual(self.rows(c), self.rows(self.CFG) * 0.5)
        self.assertAlmostEqual(c["orm"], 3.0, msg="the model keeps the stream on (orm > 1)")
        self.assertAlmostEqual(c["pair_chance"], 0.35)
        self.assertAlmostEqual(lc.apply_assist(self.CFG, {"pair_chance": 0.9})["pair_chance"], 0.4)
        floor = lc.apply_assist(self.CFG, {"obstacle_scale": 0.05})
        self.assertAlmostEqual(self.rows(floor), self.rows(self.CFG) * 0.2, msg="floor 0.2")

    def test_second_wind_stacks_and_never_turns_the_stream_off(self):
        c = lc.apply_assist(self.CFG, {"obstacle_scale": 0.4}, 0.3)
        self.assertAlmostEqual(self.rows(c), self.rows(self.CFG) * 0.4 * 0.7)
        self.assertGreater(c["orm"], 1.0, "orm * scale <= 1 would switch the model's stream off")
        self.assertAlmostEqual(self.rows(lc.apply_assist(self.CFG, None, 0.3)), self.rows(self.CFG) * 0.7)


class AttemptsTest(unittest.TestCase):
    def test_plain_geometric(self):
        a = lc.attempts([0.25])
        self.assertAlmostEqual(a["exp"], 4.0, places=6)
        self.assertAlmostEqual(a["w5"], 1 - 0.75 ** 5)
        self.assertAlmostEqual(a["w10"], 1 - 0.75 ** 10)

    def test_second_wind_helps_from_the_fourth_try(self):
        a = lc.attempts([0.0, 0.5])
        self.assertAlmostEqual(a["exp"], 5.0, places=6, msg="3 sure fails, then 2 on average")
        self.assertAlmostEqual(a["w5"], 0.75)
        stuck = lc.attempts([0.1])
        helped = lc.attempts([0.1, 0.15, 0.2, 0.25])
        self.assertLess(helped["exp"], stuck["exp"])
        self.assertGreater(helped["w10"], stuck["w10"])


class TargetsTest(unittest.TestCase):
    def test_linear_between_points(self):
        t = lc.targets("15=.35,20=.30,25=.20")
        self.assertAlmostEqual(t[15], 0.35)
        self.assertAlmostEqual(t[18], 0.32)
        self.assertAlmostEqual(t[20], 0.30)
        self.assertAlmostEqual(t[23], 0.24)
        self.assertAlmostEqual(t[25], 0.20)
        self.assertAlmostEqual(lc.targets("20=.3")[15], 0.3)


if __name__ == "__main__":
    unittest.main()
