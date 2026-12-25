"""Build 25 tables from b24_economy_sim.py output (2026-12-25, dizajn-build-25.md section 11).

Usage: python scripts/analytics/b25_sim_report.py C:/path/out.json [more.json ...]
Prints markdown: unlock days vs the "b24" baseline (same seeds), festival page progress (E5),
basket slots (B7), weather (B3) and late-game timing (cosmetics pack 3).
"""
from __future__ import annotations

import json
import math
import statistics
import sys
from collections import defaultdict

BASE = "b24"
UNLOCKS = [("frost_orchard otključan", "Frost"), ("lantern_meadow otključan", "Lantern"),
           ("amber_canopy otključan", "Amber")]
LATE = [("teme kupljene", "4 teme"), ("paket 2 kompletan", "paket 2 gotov"), ("paket 3 počeo", "paket 3 počeo"),
        ("paket 3 kompletan", "paket 3 gotov")]
PROF = ["casual", "average", "skilled"]


def med(xs):
    xs = sorted(x for x in xs if x is not None and not math.isinf(x))
    if not xs:
        return math.inf
    n = len(xs)
    return xs[n // 2] if n % 2 else 0.5 * (xs[n // 2 - 1] + xs[n // 2])


def fmt(x, d=1):
    if x is None or (isinstance(x, float) and math.isinf(x)):
        return "—"
    return (("%%.%df" % d) % x).replace(".", ",")


def paired(rs, bs, key):
    """Mean % change vs base over journeys with the same seed (common random numbers) and 95 % CI."""
    by = {b["seed"]: b for b in bs}
    d = []
    for r in rs:
        b = by.get(r["seed"])
        if b is None:
            continue
        x, y = r["ms"].get(key), b["ms"].get(key)
        if x is None or y is None or y <= 0:
            continue
        d.append((x - y) / y * 100.0)
    if len(d) < 2:
        return "—"
    m = statistics.mean(d)
    ci = 1.96 * statistics.stdev(d) / math.sqrt(len(d))
    return ("%+.0f %% (±%.0f)" % (m, ci)).replace(".", ",")


def main(paths):
    rows = []
    for p in paths:
        with open(p, encoding="utf-8") as f:
            rows += json.load(f)
    g = defaultdict(list)
    for r in rows:
        g[(r["profile"], r["day_min"], r["variant"])].append(r)
    keys = sorted(g, key=lambda k: (PROF.index(k[0]), k[1], k[2] != BASE, k[2]))

    print("### Dani do otključavanja (medijan) i promjena prema `b24` (isti seedovi)\n")
    print("| Profil · min/dan | Varijanta | " + " | ".join(n for _, n in UNLOCKS) + " | Amber Δ |")
    print("|---|---|" + "---|" * (len(UNLOCKS) + 1))
    for k in keys:
        rs = g[k]
        base = g.get((k[0], k[1], BASE), [])
        cells = [fmt(med([r["ms"].get(key, math.inf) for r in rs])) for key, _ in UNLOCKS]
        delta = "—" if k[2] == BASE else paired(rs, base, "amber_canopy otključan")
        print("| %s · %g | %s | %s | %s |" % (k[0], k[1], k[2], " | ".join(cells), delta))

    fest = [k for k in keys if any("festival počeo" in r["ms"] for r in g[k])]
    if fest:
        print("\n### Festival (E5): dani igre od početka festivala (medijan) i udio igrača koji završe\n")
        print("| Profil · min/dan | Varijanta | 2 / 6 | 4 / 6 | 6 / 6 | gotovo za 21 dan | gotovo za 9 dana igre (3× sedmično) | fest. sjemenki uzeto po runu |")
        print("|---|---|---|---|---|---|---|---|")
        for k in fest:
            rs = g[k]

            def since(r, key):
                if key not in r["ms"] or "festival počeo" not in r["ms"]:
                    return math.inf
                return r["ms"][key] - r["ms"]["festival počeo"]
            d6 = [since(r, "festival 6/6") for r in rs]
            in21 = sum(1 for x in d6 if x <= 21.0) / len(rs) * 100.0
            in9 = sum(1 for x in d6 if x <= 9.0) / len(rs) * 100.0
            fr = sum(r["stats"].get("fest_runs", 0) for r in rs)
            ft = sum(r["stats"].get("fest_taken", 0) for r in rs)
            print("| %s · %g | %s | %s | %s | %s | %.0f %% | %.0f %% | %s |" % (
                k[0], k[1], k[2], fmt(med([since(r, "festival 2/6") for r in rs])),
                fmt(med([since(r, "festival 4/6") for r in rs])), fmt(med(d6)), in21, in9,
                fmt(ft / max(fr, 1), 2)))

    bk = [k for k in keys if "bk" in k[2] or k[2] in ("b25_rec", BASE)]
    if bk:
        print("\n### Korpa (B7): prosječan broj vrsta u korpi po runu\n")
        print("| Profil · min/dan | Varijanta | vrsta po runu | coini po danu, dani 1–14 | dani 15–45 |")
        print("|---|---|---|---|---|")
        for k in bk:
            rs = g[k]
            runs = sum(r["runs"] for r in rs)
            slots = sum(r["stats"].get("basket_slots_sum", 0) for r in rs) / max(runs, 1)

            def avg(a, b):
                v = [sum(r["daily"][a:b]) / len(r["daily"][a:b]) for r in rs if r["daily"][a:b]]
                return statistics.mean(v) if v else math.inf
            print("| %s · %g | %s | %s | %s | %s |" % (k[0], k[1], k[2], fmt(slots, 2), fmt(avg(0, 14), 0), fmt(avg(14, 45), 0)))

    ups = [("country_bloom nadogradnje max", "CB max"), ("frost_orchard nadogradnje max", "FO max"),
           ("lantern_meadow nadogradnje max", "LM max"), ("amber_canopy nadogradnje max", "AC max")]
    upk = [k for k in keys if any(u in r["ms"] for r in g[k] for u, _ in ups)]
    if upk:
        print("\n### Nadogradnje do kraja po sezoni (medijan, dani) i promjena prema `b24`\n")
        print("| Profil · min/dan | Varijanta | " + " | ".join(n for _, n in ups) + " | FO max Δ |")
        print("|---|---|" + "---|" * (len(ups) + 1))
        for k in upk:
            rs = g[k]
            base = g.get((k[0], k[1], BASE), [])
            cells = [fmt(med([r["ms"].get(u, math.inf) for r in rs])) for u, _ in ups]
            delta = "—" if k[2] == BASE else paired(rs, base, "frost_orchard nadogradnje max")
            print("| %s · %g | %s | %s | %s |" % (k[0], k[1], k[2], " | ".join(cells), delta))

    late = [k for k in keys if any("teme kupljene" in r["ms"] for r in g[k])]
    if late:
        print("\n### Kasna igra (medijan, dani)\n")
        print("| Profil · min/dan | Varijanta | " + " | ".join(n for _, n in LATE) + " |")
        print("|---|---|" + "---|" * len(LATE))
        for k in late:
            rs = g[k]
            print("| %s · %g | %s | %s |" % (k[0], k[1], k[2], " | ".join(fmt(med([r["ms"].get(key, math.inf) for r in rs])) for key, _ in LATE)))


if __name__ == "__main__":
    main(sys.argv[1:])
