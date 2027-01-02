"""Tables for docs from b24_economy_sim.py output (2026-12-25).

Usage: python scripts/analytics/b24_sim_report.py C:/path/simA.json [more.json ...]
Prints markdown: milestone medians (days) per profile and variant, change vs base, coin income per
day, golden bush / combo / weekly bloom counters, cosmetics pack 2 timing.
"""
from __future__ import annotations

import json
import math
import statistics
import sys
from collections import defaultdict

UNLOCKS = ["frost_orchard otključan", "lantern_meadow otključan", "amber_canopy otključan"]
FIELDS = ["country_bloom polje puno", "frost_orchard polje puno", "lantern_meadow polje puno", "amber_canopy polje puno"]
LATE = ["amber_canopy nadogradnje max", "stari izgledi kupljeni", "teme kupljene", "Sir Pip i Merge Hint",
        "paket 2 počeo", "paket 2 kompletan", "paket 3 počeo", "paket 3 kompletan"]
SHORT = {
    "frost_orchard otključan": "Frost",
    "lantern_meadow otključan": "Lantern",
    "amber_canopy otključan": "Amber",
    "country_bloom polje puno": "CB polje",
    "frost_orchard polje puno": "FO polje",
    "lantern_meadow polje puno": "LM polje",
    "amber_canopy polje puno": "AC polje",
    "amber_canopy nadogradnje max": "Amber max",
    "stari izgledi kupljeni": "stari izgledi",
    "teme kupljene": "3 teme",
    "Sir Pip i Merge Hint": "Sir Pip + Hint",
    "paket 2 počeo": "paket 2 počeo",
    "paket 2 kompletan": "paket 2 gotov",
    "paket 3 počeo": "paket 3 počeo",
    "paket 3 kompletan": "paket 3 gotov",
}


def med(xs):
    xs = [x for x in xs if x is not None]
    if not xs:
        return math.inf
    xs = sorted(xs)
    return xs[len(xs) // 2] if len(xs) % 2 else 0.5 * (xs[len(xs) // 2 - 1] + xs[len(xs) // 2])


def fmt(x):
    return "—" if x is None or math.isinf(x) else ("%.1f" % x).replace(".", ",")


def pct(a, b):
    if a is None or b is None or math.isinf(a) or math.isinf(b) or b == 0:
        return "—"
    return ("%+.0f %%" % ((a - b) / b * 100.0)).replace(".", ",")


def main(paths):
    rows = []
    for p in paths:
        with open(p, encoding="utf-8") as f:
            rows += json.load(f)
    groups = defaultdict(list)
    for r in rows:
        groups[(r["profile"], r["day_min"], r["variant"])].append(r)
    keys = sorted(groups, key=lambda k: (["casual", "average", "skilled"].index(k[0]), k[1], k[2] != "base", k[2]))

    def ms(rs, key):
        return med([r["ms"].get(key, math.inf) for r in rs])

    print("### Dani do otključavanja i punog polja (medijan)\n")
    cols = UNLOCKS + FIELDS
    print("| Profil · min/dan | Varijanta | " + " | ".join(SHORT[c] for c in cols) + " |")
    print("|---|---|" + "---|" * len(cols))
    for k in keys:
        rs = groups[k]
        base = groups.get((k[0], k[1], "base"))
        cells = []
        for c in cols:
            v = ms(rs, c)
            cells.append(fmt(v) if k[2] == "base" or not base else "%s (%s)" % (fmt(v), pct(v, ms(base, c))))
        print("| %s · %g | %s | %s |" % (k[0], k[1], k[2], " | ".join(cells)))

    print("\n### Kasna igra: dani (medijan)\n")
    print("| Profil · min/dan | Varijanta | " + " | ".join(SHORT[c] for c in LATE) + " | trajanje paketa 2 (dana) |")
    print("|---|---|" + "---|" * len(LATE) + "---|")
    for k in keys:
        rs = groups[k]
        dur = med([r["ms"].get("paket 2 kompletan", math.inf) - r["ms"].get("paket 2 počeo", math.inf)
                   if "paket 2 počeo" in r["ms"] and "paket 2 kompletan" in r["ms"] else None for r in rs])
        print("| %s · %g | %s | %s | %s |" % (k[0], k[1], k[2], " | ".join(fmt(ms(rs, c)) for c in LATE), fmt(dur)))

    print("\n### Coini po danu (prosjek putovanja)\n")
    print("| Profil · min/dan | Varijanta | dani 1–14 | dani 15–45 | dani 46+ | coini iz grmova po runu | zlatnih viđeno / uzeto na 100 runova | najduži niz grmova po runu (prosj.) | weekly bloom po sedmici |")
    print("|---|---|---|---|---|---|---|---|---|")
    for k in keys:
        rs = groups[k]

        def avg(a, b):
            vals = []
            for r in rs:
                d = r["daily"][a:b]
                if d:
                    vals.append(sum(d) / len(d))
            return statistics.mean(vals) if vals else math.inf

        runs = sum(r["runs"] for r in rs)
        st = defaultdict(float)
        for r in rs:
            for kk, v in r["stats"].items():
                st[kk] += v
        weeks = sum(max(1.0, r["days"] / 7.0) for r in rs)
        print("| %s · %g | %s | %s | %s | %s | %s | %s / %s | %s | %s |" % (
            k[0], k[1], k[2], fmt(avg(0, 14)), fmt(avg(14, 45)), fmt(avg(45, 100000)),
            fmt(st["bush_coins"] / max(runs, 1)),
            fmt(100.0 * st["gold_seen"] / max(runs, 1)), fmt(100.0 * st["gold_taken"] / max(runs, 1)),
            fmt(st["combo_max_sum"] / max(runs, 1)), fmt(st["bloom"] / weeks)))

    print("\n### Tok coina (prosjek po putovanju)\n")
    for k in keys:
        rs = groups[k]
        tot = defaultdict(float)
        for r in rs:
            for kk, v in r["flow"].items():
                tot[kk] += v / len(rs)
        print("- %s · %g · %s: %s" % (k[0], k[1], k[2], " · ".join("%s %d" % (kk, round(v)) for kk, v in sorted(tot.items()))))


if __name__ == "__main__":
    main(sys.argv[1:])
