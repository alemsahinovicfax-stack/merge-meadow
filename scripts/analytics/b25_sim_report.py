"""Build 25 tables from b24_economy_sim.py output (2026-12-25).

Usage:
  python scripts/analytics/b25_sim_report.py C:/path/tempo.json [more.json ...]

Prints markdown for docs/06-production/build-25/dizajn-build-25.md:
  * days to unlock Frost / Lantern / Amber (median) and the paired change vs "base" (build 22) and vs
    "b2324" (build 23 + build 24): mean of per-seed relative differences, +- 95 % interval;
  * coins per day (days 1-14, 15-45, 46+);
  * festival (E5): petals per run, garland finished, median day of the festival when finished;
  * late game: themes, pack 2, pack 3, Bramble, everything bought (median day).
Seeds are the same across variants (common random numbers), so the differences are the change.
"""
from __future__ import annotations

import json
import math
import statistics
import sys
from collections import defaultdict

UNLOCKS = [("frost_orchard otključan", "Frost"), ("lantern_meadow otključan", "Lantern"),
           ("amber_canopy otključan", "Amber")]
LATE = [("teme kupljene", "4 teme"), ("paket 2 počeo", "paket 2 počeo"), ("paket 2 kompletan", "paket 2 gotov"),
        ("paket 3 kompletan", "paket 3 gotov"), ("Bramble", "Bramble"), ("sve kupljeno", "sve kupljeno")]
ORDER = ["base", "b23", "b23_rec_one", "b2324", "b25_fest", "b25_basket", "b25_basket10", "b25_weather",
         "b25_all", "b2324_assist", "b25_all_assist"]
PROFILES = ["casual", "average", "skilled"]


def fmt(x, nd=1):
    if x is None or (isinstance(x, float) and (math.isinf(x) or math.isnan(x))):
        return "—"
    return ("%.*f" % (nd, x)).replace(".", ",")


def med(xs):
    xs = [x for x in xs if x is not None and not math.isinf(x)]
    return statistics.median(xs) if xs else math.inf


def paired(rows_v, rows_b, key):
    """Mean relative change by seed and the 95 % half-width, in percent."""
    b_by_seed = {r["seed"]: r["ms"].get(key) for r in rows_b}
    diffs = []
    for r in rows_v:
        b = b_by_seed.get(r["seed"])
        v = r["ms"].get(key)
        if b and v and not math.isinf(b) and not math.isinf(v):
            diffs.append((v - b) / b * 100.0)
    if len(diffs) < 2:
        return None, None
    m = statistics.mean(diffs)
    hw = 1.96 * statistics.stdev(diffs) / math.sqrt(len(diffs))
    return m, hw


def pct(m, hw):
    if m is None:
        return "—"
    return ("%+.0f %% (±%.0f)" % (m, hw)).replace(".", ",")


def main(paths):
    rows = []
    for p in paths:
        with open(p, encoding="utf-8") as f:
            rows += json.load(f)
    g = defaultdict(list)
    for r in rows:
        g[(r["profile"], r["day_min"], r["variant"])].append(r)
    variants = [v for v in ORDER if any(k[2] == v for k in g)] + sorted({k[2] for k in g} - set(ORDER))
    dms = sorted({k[1] for k in g})

    print("### Tempo sezona: dani do otključavanja (medijan) i promjena po istom seedu\n")
    for dm in dms:
        for prof in PROFILES:
            if not any(k[0] == prof and k[1] == dm for k in g):
                continue
            print("**%s · %g min dnevno**\n" % (prof, dm))
            print("| Varijanta | " + " | ".join(n for _, n in UNLOCKS) + " | Amber vs build 22 | Amber vs b23+b24 |")
            print("|---|" + "---|" * (len(UNLOCKS) + 2))
            base = g.get((prof, dm, "base"))
            b2324 = g.get((prof, dm, "b2324"))
            for v in variants:
                rs = g.get((prof, dm, v))
                if not rs:
                    continue
                cells = [fmt(med([r["ms"].get(k, math.inf) for r in rs])) for k, _ in UNLOCKS]
                vs_base = pct(*paired(rs, base, UNLOCKS[-1][0])) if base and v != "base" else "—"
                vs_24 = pct(*paired(rs, b2324, UNLOCKS[-1][0])) if b2324 and v not in ("base", "b2324") else "—"
                print("| %s | %s | %s | %s |" % (v, " | ".join(cells), vs_base, vs_24))
            print()

    print("### Coini po danu (prosjek putovanja)\n")
    print("| Profil · min/dan | Varijanta | dani 1–14 | dani 15–45 | dani 46+ | od toga festival po danu |")
    print("|---|---|---|---|---|---|")
    for dm in dms:
        for prof in PROFILES:
            for v in variants:
                rs = g.get((prof, dm, v))
                if not rs:
                    continue

                def avg(a, b):
                    vals = [sum(r["daily"][a:b]) / len(r["daily"][a:b]) for r in rs if r["daily"][a:b]]
                    return statistics.mean(vals) if vals else math.inf
                fest = statistics.mean([r["flow"].get("festival", 0) / max(r["days"], 1.0) for r in rs])
                print("| %s · %g | %s | %s | %s | %s | %s |" % (prof, dm, v, fmt(avg(0, 14), 0), fmt(avg(14, 45), 0),
                                                           fmt(avg(45, 100000), 0), fmt(fest, 0)))

    fest_rows = [(k, rs) for k, rs in g.items() if any(r.get("fest") for r in rs)]
    if fest_rows:
        print("\n### Festival (E5): cijeli festivali koje je igrač vidio od prvog do zadnjeg dana\n")
        print("| Profil · min/dan | Varijanta | latica po runu | festivala | vijenac završen | dan festivala kad je završen (medijan) | koraci (medijan) |")
        print("|---|---|---|---|---|---|---|")
        for (prof, dm, v), rs in sorted(fest_rows, key=lambda x: (x[0][1], PROFILES.index(x[0][0]), x[0][2])):
            fs = [f for r in rs for f in r.get("fest", [])]
            runs = sum(r["stats"].get("fest_runs", 0) for r in rs)
            pet = sum(r["stats"].get("fest_petals", 0) for r in rs)
            done = [f["done_day"] for f in fs if f["done_day"] is not None]
            share = 100.0 * len(done) / len(fs) if fs else math.inf
            print("| %s · %g | %s | %s | %d | %s %% | %s | %s |" % (
                prof, dm, v, fmt(pet / max(runs, 1)), len(fs), fmt(share, 0), fmt(med(done)),
                fmt(med([f["step"] for f in fs]), 0)))

    late = [(k, rs) for k, rs in g.items() if any("teme kupljene" in r["ms"] for r in rs)]
    if late:
        print("\n### Kasna igra: dan (medijan)\n")
        print("| Profil · min/dan | Varijanta | " + " | ".join(n for _, n in LATE) + " |")
        print("|---|---|" + "---|" * len(LATE))
        for (prof, dm, v), rs in sorted(late, key=lambda x: (x[0][1], PROFILES.index(x[0][0]), x[0][2])):
            print("| %s · %g | %s | %s |" % (prof, dm, v, " | ".join(fmt(med([r["ms"].get(k, math.inf) for r in rs]))
                                                                for k, _ in LATE)))

    print("\n### Tok coina (prosjek po putovanju)\n")
    for (prof, dm, v), rs in sorted(g.items(), key=lambda x: (x[0][1], PROFILES.index(x[0][0]), x[0][2])):
        tot = defaultdict(float)
        for r in rs:
            for kk, val in r["flow"].items():
                tot[kk] += val / len(rs)
        wx = defaultdict(int)
        for r in rs:
            for kk, val in (r.get("weather") or {}).items():
                wx[kk] += val
        extra = (" · vrijeme: " + ", ".join("%s %d" % kv for kv in sorted(wx.items()))) if wx else ""
        print("- %s · %g · %s: %s%s" % (prof, dm, v, " · ".join("%s %d" % (kk, round(val))
                                                             for kk, val in sorted(tot.items())), extra))


if __name__ == "__main__":
    main(sys.argv[1:])
