"""Testovi kalkulatora retencije:  python -m unittest discover scripts/analytics"""
import contextlib
import csv
import io
import json
import math
import os
import sys
import tempfile
import unittest
from collections import Counter
from datetime import date, datetime

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import retention_forecast as rf  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
TODAY = date(2026, 11, 20)


def row(first_day: str, days: str, last_day: int, tut: int = 0, end: int = -1, merge: int = 60,
        late: int = 0) -> str:
    return (f"mm1,0.1.0,{first_day},{days},5,40,10,country_bloom,3,{tut},{end},{merge},{late},"
            f"{last_day}")


class FitTest(unittest.TestCase):
    def test_power_fit_recovers_known_curve(self):
        a, b = 0.31, 0.62
        fa, fb = rf.fit_power([(t, a * t ** -b) for t in (1, 3, 7, 14, 30)])
        self.assertAlmostEqual(fa, a, places=9)
        self.assertAlmostEqual(fb, b, places=9)

    def test_closed_form_matches_two_point_fit(self):
        a, b = rf.fit_d1_d7(0.25, 0.06)
        self.assertAlmostEqual(a, 0.25)
        self.assertAlmostEqual(b, math.log(0.25 / 0.06) / math.log(7))
        la, lb = rf.fit_power([(1, 0.25), (7, 0.06)])
        self.assertAlmostEqual(la, a, places=12)
        self.assertAlmostEqual(lb, b, places=12)

    def test_extra_points_use_least_squares(self):
        a, b = 0.28, 0.8
        c = rf.make_curve(a, a * 7 ** -b, d14=a * 14 ** -b, d30=a * 30 ** -b)
        self.assertIn("najmanji kvadrati", c.method)
        self.assertAlmostEqual(c.a, a, places=9)
        self.assertAlmostEqual(c.b, b, places=9)

    def test_curve_must_fall(self):
        with self.assertRaises(ValueError):
            rf.fit_d1_d7(0.05, 0.10)
        with self.assertRaises(ValueError):
            rf.fit_power([(1, 0.1), (7, 0.2), (30, 0.3)])

    def test_r_of_day_zero_is_one(self):
        c = rf.make_curve(0.25, 0.06)
        self.assertEqual(c.r(0), 1.0)
        self.assertAlmostEqual(c.r(1), 0.25)
        self.assertAlmostEqual(c.r(7), 0.06)


class WilsonTest(unittest.TestCase):
    def test_six_of_fifteen(self):
        lo, hi = rf.wilson(6, 15)
        self.assertAlmostEqual(lo, 0.198, places=3)
        self.assertAlmostEqual(hi, 0.643, places=3)

    def test_edges(self):
        self.assertAlmostEqual(rf.wilson(0, 12)[0], 0.0, places=12)
        self.assertAlmostEqual(rf.wilson(12, 12)[1], 1.0, places=12)
        with self.assertRaises(ValueError):
            rf.wilson(0, 0)


class MultiplierTest(unittest.TestCase):
    def test_scenarios_90_days(self):
        for d1, d7, expected in ((0.25, 0.06, 3.3), (0.22, 0.04, 2.4), (0.15, 0.025, 1.9)):
            m = rf.make_curve(d1, d7).active_days(90)
            self.assertAlmostEqual(m, expected, delta=0.1, msg=f"{d1}/{d7}")

    def test_constant_installs_dau_equals_multiplier(self):
        c = rf.make_curve(0.25, 0.06)
        dau = rf.simulate_dau(c, rf.install_schedule(91, installs=20))
        self.assertAlmostEqual(dau[90], 20 * c.active_days(90), places=9)
        self.assertEqual(dau[0], 20)

    def test_launch_schedule_decays_to_floor(self):
        s = rf.install_schedule(60, launch=200, decay=0.9, floor=5)
        self.assertEqual(s[0], 200)
        self.assertAlmostEqual(s[1], 180)
        self.assertAlmostEqual(s[2], 162)
        self.assertEqual(s[-1], 5)
        self.assertTrue(all(x >= 5 for x in s))


class CohortParseTest(unittest.TestCase):
    def setUp(self):
        self.t1 = row("2026-11-01", "1101" + "0001" + "0" * 7 + "1" + "-" * 15, 15)
        self.t2 = row("2026-11-05", "--1011" + "0" * 8 + "1" + "-" * 16, 14, tut=2, merge=12)
        # Prozor nije prošao: prvi dan prije 3 dana, red kopiran na dan 2.
        self.t3 = row("2026-11-17", "111" + "-" * 28, 2)
        form = f'2026-11-17 10:00,5,"{row("2026-11-02", "1" + "0" * 14 + "1" + "-" * 15, 15, merge=-1)}"'
        text = "\n".join([",".join(rf.HEADER), "# komentar", self.t1, self.t2, self.t3, form, "",
                          "mm1,0.1.0,2026-13-01," + "1" * 31 + ",1,1,1,x,1,0,-1,5,0,0",
                          "mm1,0.1.0,2026-11-01,1.1E+30,1,1,1,x,1,0,-1,5,0,0",
                          "nesto,drugo"])
        self.testers, self.warnings = rf.parse_csv_text(text)

    def test_rows_and_warnings(self):
        self.assertEqual(len(self.testers), 4)
        self.assertEqual(len(self.warnings), 3)
        self.assertIn("first_day", self.warnings[0])
        self.assertIn("Excel", self.warnings[1])

    def test_unknown_days_and_copy_day(self):
        t2 = self.testers[1]
        self.assertFalse(t2.fresh)
        self.assertEqual(t2.copy_day, 14)
        self.assertIsNone(t2.day_status(1, TODAY))
        self.assertEqual(t2.day_status(3, TODAY), "0")
        self.assertIsNone(t2.day_status(14, TODAY))
        self.assertEqual(t2.day_status(14, TODAY, count_copy_day=True), "1")

    def test_window_not_passed(self):
        t1, t3 = self.testers[0], self.testers[2]
        self.assertEqual(t3.day_status(1, TODAY), "1")
        self.assertIsNone(t3.day_status(3, TODAY))
        self.assertIsNone(t3.day_status(7, TODAY))
        # Dan 7 je u redu poznat, ali danas = prvi dan + 5 → još ne broji.
        self.assertEqual(t1.day_status(7, TODAY), "1")
        self.assertIsNone(t1.day_status(7, date(2026, 11, 6)))

    def test_retention_counts(self):
        ret = rf.cohort_retention(self.testers, TODAY)
        self.assertEqual(ret[1], (2, 3))
        self.assertEqual(ret[3], (1, 3))
        self.assertEqual(ret[7], (1, 3))
        self.assertEqual(ret[14], (0, 2))
        self.assertEqual(ret[30], (0, 0))
        self.assertEqual(rf.cohort_retention(self.testers, TODAY, count_copy_day=True)[14], (1, 3))

    def test_example_file(self):
        testers, warnings = rf.read_testers(os.path.join(HERE, "testeri-primjer.csv"))
        self.assertEqual(warnings, [])
        self.assertEqual(len(testers), 6)
        ret = rf.cohort_retention(testers, TODAY)
        self.assertEqual(ret[1], (3, 5))
        self.assertEqual(ret[7], (1, 4))
        self.assertEqual(ret[30], (0, 1))


class CliTest(unittest.TestCase):
    def run_main(self, *argv) -> str:
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf), contextlib.redirect_stderr(io.StringIO()):
            rf.main(list(argv))
        return buf.getvalue()

    def test_rate_parser(self):
        for text in ("0.25", "0,25", "25%", "25"):
            self.assertAlmostEqual(rf.rate(text), 0.25)

    def test_scenarios(self):
        out = self.run_main("scenarios", "--d1", "28%", "--d7", "7%")
        for name in ("slaba", "prosječna", "dobra", "tvoja"):
            self.assertIn(f"| {name} |", out)

    def test_forecast_writes_csv(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "dau.csv")
            out = self.run_main("forecast", "--d1", "0.25", "--d7", "0.06", "--launch", "200",
                                "--days", "40", "--csv", path)
            with open(path, encoding="utf-8") as f:
                self.assertEqual(len(f.read().splitlines()), 41)
        self.assertIn("DAU po danu", out)
        self.assertIn("| 39 |", out)

    def test_cohort_with_forecast(self):
        out = self.run_main("cohort", "--csv", os.path.join(HERE, "testeri-primjer.csv"),
                            "--today", "2026-11-20", "--forecast", "--installs", "20", "--days", "90")
        self.assertIn("| D1 | 3/5 |", out)
        self.assertIn("Prognoza s izmjerenim D1/D7", out)
        self.assertIn("Izmjereno vs kriva", out)


# --- Aptabase export (analitika v2) ------------------------------------------

APTA_HEADER = ["timestamp", "user_id", "session_id", "event_name", "string_props", "numeric_props",
               "os_name", "os_version", "locale", "app_version", "app_build_number", "engine_name",
               "engine_version", "country_code", "country_name", "region_name"]
APTA_TODAY = date(2026, 12, 24)


def apta_row(ts: str, name: str, strings: dict = None, numbers: dict = None, country: str = "BA",
             version: str = "1.0.4") -> list:
    """Red kao u Aptabase exportu: string_props s jednostrukim navodnicima, numeric_props JSON."""
    s = json.dumps(strings or {}, separators=(",", ":")).replace('"', "'")
    n = json.dumps(numbers or {}, separators=(",", ":"))
    return [ts, "", "176600000012345678", name, s, n, "Android", "14", "bs", version, "23", "Godot", "4.7",
            country, "", ""]


def day_rows(cohort: str, d: int, count: int) -> list:
    return [apta_row(f"{cohort} 09:00:00", "day", {"c": cohort, "se": "country_bloom"}, {"d": d, "lv": 3})
            for _ in range(count)]


def apta_csv(rows: list) -> str:
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator="\n")
    w.writerow(APTA_HEADER)
    w.writerows(rows)
    return buf.getvalue()


def apta_fixture() -> str:
    rows = []
    # Kohorta A (10. 12.): 4 instalacije; kohorta B (20. 12.): 2; stara kohorta bez d = 0.
    rows += day_rows("2026-12-10", 0, 4) + day_rows("2026-12-10", 1, 2) + day_rows("2026-12-10", 3, 1)
    rows += day_rows("2026-12-10", 7, 1) + day_rows("2026-12-10", 14, 3)
    rows += day_rows("2026-12-20", 0, 2) + day_rows("2026-12-20", 1, 1) + day_rows("2026-12-20", 3, 2)
    rows += day_rows("2026-11-01", 30, 1)
    rows += [apta_row("2026-12-10 09:05:00", "tutorial_done", numbers={"d": 0, "m": 3}) for _ in range(3)]
    rows += [apta_row("2026-12-10 09:10:00", "level_1", numbers={"d": 0, "m": 6}) for _ in range(2)]
    rows += [
        apta_row("2026-12-11 10:00:00", "summary", {"rc": "USD"},
                 {"d": 1, "bal": 40, "e_run": 100, "e_ad": 50, "s_upgrade": 80, "cf": 3, "cx": 2, "f12": 3,
                  "p12": 1, "r_double_loot": 12000, "n_double_loot": 2, "rp": 1}),
        apta_row("2026-12-21T11:00:00.000Z", "summary", {"rc": "USD"},
                 {"d": 1, "bal": 10, "e_run": 200, "s_season": 150, "p12": 1, "f15": 2, "sw": 2, "swr": 3, "swp": 1,
                  "r_double_loot": 30000, "n_double_loot": 1, "r_revive": 5000, "n_revive": 1, "rp": 3,
                  "late": 30, "q_revive": 4, "x_revive": 1, "w_revive": 3, "q_double_loot": 6,
                  "w_double_loot": 6, "o_chest_double": 5, "q_chest_double": 2, "w_chest_double": 2},
                 country="DE"),
        apta_row("2026-12-10 09:20:00", "first_fail", numbers={"l": 3, "r": 1, "d": 0, "m": 8}),
        apta_row("2026-12-10 09:30:00", "first_fail", numbers={"l": 3, "r": 2, "d": 0, "m": 12}),
        apta_row("2026-12-20 09:30:00", "first_fail", numbers={"l": 1, "r": 0, "d": 0, "m": 2}),
        apta_row("2026-12-11 09:00:00", "guide_skip", {"g": "boost_intro"}, {"st": 2, "n": 4, "d": 1}),
        apta_row("2026-12-12 09:00:00", "guide_skip", {"g": "boost_intro"}, {"st": 1, "n": 4, "d": 2}),
        apta_row("2026-12-12 09:00:00", "guide_skip", {"g": "camp"}, {"st": 3, "n": 3, "d": 2}),
        apta_row("2026-12-10 09:01:00", "consent", {"o": "required"}, {"f": 1, "ok": 0, "d": 0}),
        apta_row("2026-12-10 09:02:00", "consent", {"o": "obtained"}, {"f": 1, "ok": 1, "d": 0}),
        apta_row("2026-12-20 09:02:00", "consent", {"o": "not_required"}, {"f": 0, "ok": 1, "d": 0}),
        apta_row("2026-12-13 09:00:00", "err_unclean", numbers={"d": 3, "n": 2, "sb": 1}),
        apta_row("2026-12-14 09:00:00", "err_save_restored", {"src": "bak"}, {"d": -1, "n": 1}),
        apta_row("2026-12-12 09:00:00", "ad_fail", {"r": "no_fill", "p": "revive"}, {"d": 2}),
        apta_row("2026-12-22 09:00:00", "update_prompt_shown", numbers={"d": 1}),
        apta_row("2026-12-13 09:00:00", "boost_up", {"b": "twin", "se": "country_bloom"}, {"lv": 2, "d": 3}),
        apta_row("2026-12-14 09:00:00", "season_unlock", {"se": "winter"}, {"paid": 1, "n": 2, "d": 4, "m": 120}),
        apta_row("2026-12-21 10:00:00", "second_wind", numbers={"l": 15, "st": 1, "f": 3, "g": 0, "d": 1}),
    ]
    rows += [
        ["nije-datum"] + apta_row("2026-12-14 09:00:00", "day")[1:],
        apta_row("2026-12-14 09:00:00", "day")[:4] + ["{oops", "{}"] + apta_row("x", "day")[6:],
        apta_row("2026-12-14 09:00:00", ""),
    ]
    return apta_csv(rows)


class AptabaseParseTest(unittest.TestCase):
    def test_props_formats(self):
        self.assertEqual(rf.parse_props('{"d":1,"lv":3}'), {"d": 1, "lv": 3})
        self.assertEqual(rf.parse_props("{'c':'2026-12-10','se':'country_bloom'}"),
                         {"c": "2026-12-10", "se": "country_bloom"})
        self.assertEqual(rf.parse_props(""), {})
        for bad in ("{oops", "[1, 2]"):
            with self.assertRaises(ValueError):
                rf.parse_props(bad)

    def test_when_formats(self):
        self.assertEqual(rf.parse_when("2026-12-20 10:11:12"), datetime(2026, 12, 20, 10, 11, 12))
        self.assertEqual(rf.parse_when("2026-12-20T10:11:12.123Z").replace(microsecond=0),
                         datetime(2026, 12, 20, 10, 11, 12))
        self.assertEqual(rf.parse_when("2026-12-20T10:00:00+01:00").hour, 9)
        with self.assertRaises(ValueError):
            rf.parse_when("juče")

    def test_missing_columns(self):
        events, warnings = rf.parse_aptabase_text("a,b\n1,2\n")
        self.assertEqual(events, [])
        self.assertIn("nema kolona", warnings[0])

    def test_rows_warnings_and_merge(self):
        events, warnings = rf.parse_aptabase_text(apta_fixture())
        self.assertEqual(len(warnings), 3)
        self.assertIn("timestamp", warnings[0])
        self.assertIn("JSON", warnings[1])
        self.assertIn("event_name", warnings[2])
        self.assertEqual([e.when for e in events], sorted(e.when for e in events))
        day = next(e for e in events if e.name == "day")
        self.assertEqual(day.text("c"), "2026-11-01")
        self.assertEqual(day.inum("d"), 30)
        de = next(e for e in events if e.country == "DE")
        self.assertEqual(de.text("rc"), "USD")
        self.assertEqual(de.inum("r_double_loot"), 30000)


class AptabaseReportTest(unittest.TestCase):
    def setUp(self):
        self.events, self.warnings = rf.parse_aptabase_text(apta_fixture())
        lines, self.ret = rf.aptabase_lines(self.events, self.warnings, "export.csv", APTA_TODAY)
        self.out = "\n".join(lines)

    def test_retention_counts_only_passed_days(self):
        self.assertEqual(self.ret[1], (3, 6))
        self.assertEqual(self.ret[3], (3, 6))
        self.assertEqual(self.ret[7], (1, 4))
        self.assertEqual(self.ret[14], (0, 0))
        self.assertIn("| D1 | 3/6 | 50,0 % |", self.out)
        self.assertIn("preskočene: 1", self.out)

    def test_retention_caps_k_at_installs(self):
        ret = rf.apta_retention({date(2026, 12, 1): Counter({0: 1, 1: 3})}, APTA_TODAY)
        self.assertEqual(ret[1], (1, 1))

    def test_since_filters_cohorts(self):
        _, ret = rf.aptabase_lines(self.events, [], "export.csv", APTA_TODAY, date(2026, 12, 15))
        self.assertEqual(ret[1], (1, 2))
        self.assertEqual(ret[7], (0, 0))

    def test_funnel_and_budget(self):
        self.assertIn("| `tutorial_done` | 3 | 50,0 % | 0 | 3 |", self.out)
        self.assertIn("| `first_fail` | 3 | 50,0 % |", self.out)
        self.assertIn("besplatni Aptabase: 20 000", self.out)

    def test_revenue_by_country_and_placement(self):
        self.assertIn("| DE | double_loot | USD | 1 | 0,0300 | 30,00 |", self.out)
        self.assertIn("| BA | double_loot | USD | 2 | 0,0120 | 6,00 |", self.out)
        self.assertIn("| double_loot | USD | 3 | 0,0420 | 14,00 |", self.out)
        self.assertIn("| revive | USD | 1 | 0,0050 | 5,00 |", self.out)
        self.assertIn("procjena 1, tačna 1", self.out)

    def test_rewarded_by_placement(self):
        self.assertIn("## Rewarded po mjestu", self.out)
        self.assertIn("| revive | — | 4 | 1 | 75,0 % (3/4) · ", self.out)
        self.assertIn("| double_loot | — | 6 | 0 | 100,0 % (6/6) · ", self.out)
        self.assertIn("| chest_double | 5 | 2 | 0 | 100,0 % (2/2) · 34,2–100,0 % | 2 | 40,0 % (2/5) |", self.out)
        self.assertIn("**Presuda (`data`):**", self.out)
        self.assertNotIn("| free_coins |", self.out)

    def test_rewarded_verdict(self):
        self.assertEqual(rf.rewarded_verdict(299, 0, 30)[0], "data")
        self.assertEqual(rf.rewarded_verdict(1000, 0, 6)[0], "data")
        self.assertEqual(rf.rewarded_verdict(1000, 300, 7)[0], "on")
        self.assertEqual(rf.rewarded_verdict(1000, 301, 7)[0], "chest")
        self.assertEqual(rf.rewarded_verdict(1000, 500, 7)[0], "chest")
        self.assertEqual(rf.rewarded_verdict(1000, 501, 7)[0], "off")
        self.assertEqual(rf.rewarded_verdict(1000, 0, 30, config_errors=1)[0], "fix")
        self.assertEqual(rf.rewarded_verdict(10, 50, 7)[0], "data")

    def test_economy_levels_and_progress(self):
        self.assertIn("| run | 300 | 85,7 % |", self.out)
        self.assertIn("| season | 150 | 65,2 % |", self.out)
        self.assertIn("prodano 3 cvjetova i 2 sjemenki", self.out)
        self.assertIn("| 12 | 2 | 3 | 40,0 % |", self.out)
        self.assertIn("| 15 | 0 | 2 | 0,0 % |", self.out)
        self.assertIn("| twin | 2 | 1 |", self.out)
        self.assertIn("| winter | 1 | 1 | 4 | 120 |", self.out)

    def test_second_wind_and_wall_verdict(self):
        self.assertIn("Niz padova stigao do nove stepenice (`sw`; build 24: 3 / 6 / 9, od #411: 2 / 3 / 5 / 7 "
                      "padova zaredom): 2 — 40,0 na 100 padova.", self.out)
        self.assertIn("Pokušaja s manje prepreka (`swr`): 3, prelaza (`swp`): 1 (33,3 % po pokušaju).", self.out)
        self.assertIn("| Level | stepenica 1 | stepenica 2 | stepenica 3 | stepenica 4 |", self.out)
        self.assertIn("| 15 | 1 | 0 | 0 | 0 |", self.out)
        self.assertIn("**Presuda (data):** Premalo podataka: level 15 ima 2 pokušaja, treba 200.", self.out)

    def test_tutorial_errors_and_other(self):
        self.assertIn("| 3 | 2 | 66,7 % | 1,5 | 10 |", self.out)
        self.assertIn("| boost_intro | 2 | 1: 1 · 2: 1 | 4 |", self.out)
        self.assertIn("| required | ne | da | 1 |", self.out)
        self.assertIn("| `err_unclean` | 1.0.4 | 1 | 2 |", self.out)
        self.assertIn("save vraćen iz bak 1", self.out)
        self.assertIn("| no_fill | revive | 1 |", self.out)
        self.assertIn("| `update_prompt_shown` | 1 |", self.out)
        self.assertIn("medijan kašnjenja 30 h", self.out)

    def test_empty_file(self):
        lines, ret = rf.aptabase_lines([], ["prazno"], "x.csv")
        self.assertIn("Nema ispravnih redova.", lines)
        self.assertEqual(ret[1], (0, 0))


class LevelWallVerdictTest(unittest.TestCase):
    """Build 24 · tezina-levela § 6: padova po prelazu na L15 i najgorem od 16–20."""

    @staticmethod
    def verdict(l15: tuple, rest: dict = None) -> tuple:
        f, p = Counter(), Counter()
        f[15], p[15] = l15
        for lv, (fl, ps) in (rest or {}).items():
            f[lv], p[lv] = fl, ps
        return rf.level_wall_verdict(f, p)

    def test_too_little_data(self):
        self.assertEqual(self.verdict((120, 30))[0], "data")

    def test_no_wall_keeps_switches_off(self):
        code, text = self.verdict((300, 100), {lv: (200, 50) for lv in range(16, 21)})
        self.assertEqual(code, "none")
        self.assertIn("L15 3,0", text)

    def test_border_turns_on_second_wind_only(self):
        self.assertEqual(self.verdict((400, 100), {18: (300, 50)})[0], "second_wind")
        self.assertEqual(self.verdict((200, 100), {19: (700, 100)})[0], "second_wind")

    def test_wall_turns_on_both(self):
        self.assertEqual(self.verdict((600, 100))[0], "both")
        code, text = self.verdict((200, 100), {17: (100, 50), 18: (900, 100)})
        self.assertEqual(code, "both")
        self.assertIn("L18 9,0", text)
        self.assertEqual(self.verdict((250, 0))[0], "both", "nobody passes 15 = wall")

    def test_levels_with_too_few_tries_are_ignored(self):
        code, text = self.verdict((250, 100), {20: (90, 1)})
        self.assertEqual(code, "none")
        self.assertIn("gleda se samo L15", text)


class AptabaseCliTest(unittest.TestCase):
    run_main = CliTest.run_main

    def test_aptabase_with_forecast(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "export.csv")
            with open(path, "w", encoding="utf-8", newline="") as f:
                f.write(apta_fixture())
            out = self.run_main("aptabase", "--csv", path, "--today", "2026-12-24", "--forecast",
                                "--installs", "20", "--days", "60")
        self.assertIn("# Aptabase izvještaj", out)
        self.assertIn("Prognoza s izmjerenim D1/D7", out)


if __name__ == "__main__":
    unittest.main()
