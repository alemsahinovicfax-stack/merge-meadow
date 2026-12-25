"""Season 9 economy simulation (2026-12-25): free 5th season vs 5th coin theme.

Does not touch the real game data. It writes a patched copy of b24_economy_sim.py into a scratch
folder, with a 9th season added in memory:
  * s9_free - 5th free season right after Amber Canopy: 8500 coins + 55 Amber Magnolia (rule of the
    free row 2500/40 -> 4500/45 -> 6500/50 -> 8500/55);
  * s9_paid - 5th coin theme after Ember Fen: 10 000 coins (THEME_COINS), bought in order like the
    other themes;
  * 6 flower types, rarity 1/1/1/2/2/3 like every season; field spots copied from Ember Fen.
Variants: s9_base (no season 9), s9_paid, s9_free. All three are the build 23 economy (daily goals,
streak, Pip gift) + the recommended build 24 package (rec_one) + Ember Fen + cosmetics pack 3, i.e.
b23_rec_one_p3.

Usage (from the repo root; scratch dir outside the repo):
  python scripts/analytics/season9_sim.py make  <scratch_dir>
  python <scratch_dir>/s9_sim.py --reps=12 --seed0=2000 --profiles=casual,average,skilled \
      --variants=s9_base,s9_paid,s9_free --workers=3 --day-min=25 --out=<scratch_dir>/s9_full.json
  python scripts/analytics/season9_sim.py table <scratch_dir>/s9_full.json

Results and notes: docs/06-production/wip/season-9-sim.md.
"""
from __future__ import annotations

import json
import os
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, "..", ".."))

S9_FREE_COINS = 8500
S9_FREE_T3 = 55


def make(out_dir: str) -> str:
    src = open(os.path.join(HERE, "b24_economy_sim.py"), encoding="utf-8").read()

    def sub(old: str, new: str) -> None:
        nonlocal src
        if src.count(old) != 1:
            raise SystemExit("b24_economy_sim.py changed, patch point not found once: %r" % old[:80])
        src = src.replace(old, new)

    game = os.path.join(REPO, "game").replace("\\", "/")
    sub('GAME = os.path.normpath(os.path.join(HERE, "..", "..", "game"))', "GAME = %r" % game)
    sub(
        '    return {"levels": levels, "endless": en, "orm": orm, "seasons": seasons, "rarity": rarity}',
        '''    s9_types = ["kw_t1a", "kw_t1b", "kw_t1c", "kw_t2a", "kw_t2b", "kw_t3"]
    s9_rar = [1, 1, 1, 2, 2, 3]
    for t, r in zip(s9_types, s9_rar):
        rarity[t] = r
    s9_spots = [int(sp[3]) for sp in kit["ember_fen"]["spots"]]
    amber_i = next(i for i, s in enumerate(seasons) if s["id"] == "amber_canopy")
    seasons.insert(amber_i + 1, {
        "id": "s9_free", "order": 8, "paid": False, "coins": S9_FREE_COINS, "t3": S9_FREE_T3,
        "types": list(s9_types), "rar": list(s9_rar), "star3": "kw_t3",
        "slots": ["kw_t2a", "kw_t2b", "kw_t3"], "spots": s9_spots,
    })
    seasons.append({
        "id": "s9_paid", "order": 8, "paid": True, "coins": THEME_COINS, "t3": 0,
        "types": list(s9_types), "rar": list(s9_rar), "star3": "kw_t3",
        "slots": ["kw_t2a", "kw_t2b", "kw_t3"], "spots": s9_spots,
    })
    return {"levels": levels, "endless": en, "orm": orm, "seasons": seasons, "rarity": rarity}''')
    sub(
        '        S = [s for s in D["seasons"] if s["id"] != "ember_fen" or opt.get("ember")]',
        '''        S = [s for s in D["seasons"] if s["id"] != "ember_fen" or opt.get("ember")]
        S = [s for s in S if (s["id"] != "s9_free" or opt.get("s9") == "free")
             and (s["id"] != "s9_paid" or opt.get("s9") == "paid")]''')
    base = ('{"b23": True, "ember": True, "pack3": True, "golden": 1.0, "gold_win": (0.25, 0.5), '
            '"gold_endless": (45.0, 60.0), "combo": True, "combo_top": 1.5, "weekly": 1.5, '
            '"bloom": 150, "bloom_once": True')
    sub("VARIANTS = {", "S9_FREE_COINS = %d\nS9_FREE_T3 = %d\n\nVARIANTS = {\n"
        '    "s9_base": %s},\n    "s9_paid": %s, "s9": "paid"},\n    "s9_free": %s, "s9": "free"},'
        % (S9_FREE_COINS, S9_FREE_T3, base, base, base))
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, "s9_sim.py")
    with open(out, "w", encoding="utf-8") as f:
        f.write(src)
    return out


MILESTONES = [
    ("amber_canopy otključan", "Amber"),
    ("s9_free otključan", "S9 besplatna"),
    ("ember_fen otključan", "Ember (4. tema)"),
    ("s9_paid otključan", "S9 tema"),
    ("teme kupljene", "sve teme"),
    ("paket 2 počeo", "paket 2 počeo"),
    ("sve kupljeno", "sve kupljeno"),
]


def table(path: str) -> None:
    res = json.load(open(path, encoding="utf-8"))
    print("| profil | varijanta | " + " | ".join(m[1] for m in MILESTONES) + " |")
    print("|---|---|" + "---|" * len(MILESTONES))
    for prof in ("casual", "average", "skilled"):
        for var in ("s9_base", "s9_paid", "s9_free"):
            xs = [x for x in res if x["profile"] == prof and x["variant"] == var]
            if not xs:
                continue
            cells = []
            for key, _ in MILESTONES:
                vals = [x["ms"][key] for x in xs if key in x["ms"]]
                cells.append("%.0f" % statistics.median(vals) if len(vals) == len(xs) else "—")
            print("| %s | %s | %s |" % (prof, var, " | ".join(cells)))


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "make":
        print("written", make(sys.argv[2]))
    elif len(sys.argv) == 3 and sys.argv[1] == "table":
        table(sys.argv[2])
    else:
        raise SystemExit(__doc__)
