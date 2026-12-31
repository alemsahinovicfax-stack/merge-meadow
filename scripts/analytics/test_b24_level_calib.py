"""Testovi čistih funkcija b24_level_calib.py (bez modela b24_economy_sim).

  python -m unittest scripts/analytics/test_b24_level_calib.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import b24_level_calib as lc  # noqa: E402
import retention_forecast as rf  # noqa: E402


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
        # #411: stepenice u podacima = rezerva u kodu (GUT provjeri isto za RunLevelLibrary).
        self.assertEqual(a["steps"], lc.DEFAULT_STEPS)
        self.assertEqual(lc.fails_at(a["steps"]), [2, 3, 5, 7])
        self.assertIn(a["steps"][0]["fails"], (2, 3), "first help after 2-3 fails (owner)")
        self.assertEqual(a["steps"][-1], {"fails": 7, "cut": lc.MAX_CUT, "pairs": 0.0}, "the last step is the net")
        self.assertEqual(rf.SECOND_WIND_STEPS, len(a["steps"]), "retention_forecast step columns")

    def test_steps_parse_like_the_game(self):
        self.assertEqual(lc.parse_steps(None), lc.DEFAULT_STEPS)
        self.assertEqual(lc.parse_steps([]), lc.DEFAULT_STEPS)
        self.assertEqual(lc.parse_steps([{"fails": 0, "cut": 0.5}, "x"]), lc.DEFAULT_STEPS)
        got = lc.parse_steps([
            {"fails": 2, "cut": 0.3}, {"fails": 2, "cut": 0.5}, {"fails": 4, "cut": 0.2},
            {"fails": 5, "cut": 0.99}, {"fails": 6, "cut": 0.6, "pairs": 0.5},
            {"fails": 7, "cut": 0.7, "pairs": 0.8}, {"fails": 8, "cut": 0.9, "pairs": 0.0},
        ])
        self.assertEqual(got, [{"fails": 2, "cut": 0.3, "pairs": 1.0}, {"fails": 6, "cut": 0.6, "pairs": 0.5},
                               {"fails": 8, "cut": 0.9, "pairs": 0.0}])
        self.assertEqual(lc.ladder(got), [(0.0, 1.0), (0.3, 1.0), (0.6, 0.5), (0.9, 0.0)])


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

    def test_the_net_drops_pairs_and_caps_the_cut(self):
        c = lc.apply_assist(self.CFG, None, 0.95, 0.0)
        self.assertAlmostEqual(self.rows(c), self.rows(self.CFG) * 0.05)
        self.assertEqual(c["pair_chance"], 0.0)
        self.assertAlmostEqual(self.rows(lc.apply_assist(self.CFG, None, 1.0)), self.rows(self.CFG) * 0.05, msg="max 95 %")
        self.assertAlmostEqual(lc.apply_assist(self.CFG, None, 0.25, 1.0)["pair_chance"], 0.4)


class AttemptsTest(unittest.TestCase):
    def test_plain_geometric(self):
        a = lc.attempts([0.25])
        self.assertAlmostEqual(a["exp"], 4.0, places=6)
        self.assertAlmostEqual(a["w5"], 1 - 0.75 ** 5)
        self.assertAlmostEqual(a["w10"], 1 - 0.75 ** 10)

    def test_second_wind_helps_from_the_fourth_try(self):
        a = lc.attempts([0.0, 0.5], [3])
        self.assertAlmostEqual(a["exp"], 5.0, places=6, msg="3 sure fails, then 2 on average")
        self.assertAlmostEqual(a["w5"], 0.75)
        stuck = lc.attempts([0.1])
        helped = lc.attempts([0.1, 0.15, 0.2, 0.25], [3, 6, 9])
        self.assertLess(helped["exp"], stuck["exp"])
        self.assertGreater(helped["w10"], stuck["w10"])

    def test_ladder_steps_and_the_net(self):
        a = lc.attempts([0.0, 0.0, 0.0, 0.0, 1.0], [2, 3, 5, 7])
        self.assertAlmostEqual(a["exp"], 8.0, places=6, msg="7 sure fails, the net passes the 8th try")
        self.assertEqual((a["w5"], a["w10"], a["w15"], a["plain"], a["stuck"]), (0.0, 1.0, 1.0, 0.0, 0.0))
        b = lc.attempts([0.5, 1.0], [2])
        self.assertAlmostEqual(b["plain"], 0.75, msg="passes in the first 2 tries never see help")
        self.assertAlmostEqual(b["exp"], 1.75)
        self.assertGreater(lc.attempts([0.0])["stuck"], 0.99)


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
