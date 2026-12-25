"""Build 24 · BAL-01: prolaz po levelu 15-25 i pokušaji do prolaza, sa i bez pomoći (levels.json "assist").

Model igrača i runa je scripts/analytics/b24_economy_sim.py (dizajn build 24, grana
claude/design-next-wave-f58516; isti folder poslije merge-a). Pomoć se primjenjuje kao u igri
(game/scripts/run/run_level_library.gd):
  * blaža kriva: obstacle_scale množi samo tok prepreka (redova u s), pair_chance zamijeni red tabele;
    brzina, rampa, trajanje i plijen isti;
  * Second wind: poslije after_fails padova zaredom tok prepreka ×(1 - cut), cut raste po stepenici
    do max_cut (3 / 6 / 9 padova → ×0,9 / ×0,8 / ×0,7).
Pokušaji: geometrijski niz po pokušaju, Second wind mijenja vjerovatnoću od 4., 7. i 10. pokušaja.

  python scripts/analytics/b24_level_calib.py --n 1000              # tabele: tabela / kriva / Second wind
  python scripts/analytics/b24_level_calib.py --fit --profile average --targets "15=.35,20=.30,25=.20"
      # bisekcija obstacle_scale po levelu prema cilju (linearno između tačaka); ispiše red za levels.json

Pod-plan i rezultati: docs/06-production/build-24/tezina-levela.md.
"""
from __future__ import annotations

import argparse
import json
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
LEVELS_JSON = os.path.normpath(os.path.join(HERE, "..", "..", "game", "data", "run_levels", "levels.json"))
PROFILES = ("casual", "average", "skilled")
WALL = range(15, 26)


# --- čiste funkcije (testovi bez modela) --------------------------------------------------

def read_assist(path: str = LEVELS_JSON) -> dict:
    """Blok "assist" iz levels.json: {"gentle": {lv: {...}}, "after": 3, "step": 0.1, "max": 0.3, ...}."""
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    a = data.get("assist", {})
    return {
        "gentle_on": bool(a.get("gentle_curve", False)),
        "second_wind_on": bool(a.get("second_wind", False)),
        "gentle": {int(k): dict(v) for k, v in a.get("gentle", {}).items()},
        "after": max(1, int(a.get("second_wind_after_fails", 3))),
        "step": float(a.get("second_wind_cut_per_step", 0.1)),
        "max": float(a.get("second_wind_max_cut", 0.3)),
    }


def second_wind_cuts(assist: dict) -> list:
    """Cut po stepenici: [0, 0.1, 0.2, 0.3] za 3 / 0.1 / 0.3."""
    steps = round(assist["max"] / assist["step"]) if assist["step"] > 0 else 0
    return [min(assist["max"], i * assist["step"]) for i in range(steps + 1)]


def apply_assist(cfg: dict, row: dict = None, cut: float = 0.0) -> dict:
    """Red levela (b24_economy_sim D["levels"][lv]) s krivom i Second windom, kao u igri.

    Igra množi tok prepreka (redova u s) posebnim brojem i tok ostaje uključen. Model računa isti tok
    kao spawn_chance × obstacle_chance / spawn_interval × orm, ali ga ugasi kad je orm ≤ 1 — zato se
    ovdje skalira obstacle_chance (isti broj redova; u modelu utiče još samo na skupljanje plijena,
    ne na pad)."""
    c = dict(cfg)
    scale = 1.0
    if row:
        scale = min(1.0, max(0.2, float(row.get("obstacle_scale", 1.0))))
        if "pair_chance" in row:
            c["pair_chance"] = min(float(cfg["pair_chance"]), float(row["pair_chance"]))
    c["obstacle_chance"] = float(cfg["obstacle_chance"]) * scale * (1.0 - cut)
    return c


def attempts(p_by_step: list, after: int = 3, horizon: int = 400) -> dict:
    """Očekivani broj pokušaja do prolaza i P(prolaz u 5 / 10). p_by_step[0] bez pomoći, [i] poslije
    i × after padova (posljednja stepenica važi do kraja). Jedan element = bez Second winda."""
    alive, exp, within = 1.0, 0.0, {}
    for k in range(1, horizon + 1):
        p = p_by_step[min(len(p_by_step) - 1, (k - 1) // after)]
        exp += alive
        alive *= 1.0 - p
        if k in (5, 10):
            within[k] = 1.0 - alive
    return {"exp": exp, "w5": within[5], "w10": within[10]}


def targets(spec: str) -> dict:
    """"15=.35,20=.30,25=.20" → cilj po levelu 15-25, linearno između tačaka."""
    pts = sorted((int(k), float(v)) for k, v in (x.split("=") for x in spec.split(",") if x.strip()))
    out = {}
    for lv in WALL:
        if lv <= pts[0][0]:
            out[lv] = pts[0][1]
        elif lv >= pts[-1][0]:
            out[lv] = pts[-1][1]
        else:
            for (a, va), (b, vb) in zip(pts, pts[1:]):
                if a <= lv <= b:
                    out[lv] = va + (vb - va) * (lv - a) / (b - a)
                    break
    return out


# --- model ---------------------------------------------------------------------------

def _sim():
    sys.path.insert(0, HERE)
    try:
        import b24_economy_sim as sim
    except ImportError:
        sys.exit("Treba scripts/analytics/b24_economy_sim.py (dizajn build 24, grana "
                 "claude/design-next-wave-f58516) u istom folderu.")
    if sim.D is None:
        sim.D = sim.load_data()
    return sim


def pass_rate(sim, prof: str, lv: int, cfg: dict, n: int, seed: int) -> float:
    base = sim.D["levels"][lv]
    sim.D["levels"][lv] = cfg
    rng = random.Random(seed)
    up = {"twin": 0, "magnet": 0, "loot": 0, "automerge": 0}
    ok = 0
    try:
        for _ in range(n):
            ok += 0 if sim.sim_run(rng, sim.PROFILES[prof], lv, False, up, ["a", "b", "c"], [1, 2, 3], {}, "")["failed"] else 1
    finally:
        sim.D["levels"][lv] = base
    return ok / n


def report(n: int, seed0: int, levels: list) -> list:
    sim = _sim()
    assist = read_assist()
    cuts = second_wind_cuts(assist)
    out = [f"# Prolaz po pokušaju (model b24_economy_sim, {n} runova po ćeliji, bez Revivea)", ""]
    res = {}
    for curve in ("tabela", "kriva"):
        for prof in PROFILES:
            for lv in levels:
                row = assist["gentle"].get(lv) if curve == "kriva" else None
                res[(curve, prof, lv)] = [pass_rate(sim, prof, lv, apply_assist(sim.D["levels"][lv], row, c), n,
                                                    seed0 + lv) for c in cuts]
    out.append("| Level | " + " | ".join(f"{p} tabela / kriva" for p in PROFILES) + " |")
    out.append("|---|" + "---|" * len(PROFILES))
    for lv in levels:
        out.append(f"| {lv} | " + " | ".join(
            f"{100 * res[('tabela', p, lv)][0]:.0f} % / {100 * res[('kriva', p, lv)][0]:.0f} %" for p in PROFILES) + " |")
    out += ["", f"## Pokušaja do prolaza (očekivano · P u 10), Second wind {assist['after']} / "
            f"{2 * assist['after']} / {3 * assist['after']} padova → "
            + " / ".join(f"×{1 - c:.1f}".replace(".", ",") for c in cuts[1:]), ""]
    for prof in PROFILES:
        out += [f"### {prof}", "", "| Level | tabela | tabela + SW | kriva | kriva + SW |", "|---|---|---|---|---|"]
        for lv in levels:
            cells = []
            for curve in ("tabela", "kriva"):
                for sw in (False, True):
                    ps = res[(curve, prof, lv)] if sw else res[(curve, prof, lv)][:1]
                    a = attempts(ps, assist["after"])
                    exp = "∞" if max(ps) <= 0.0 else f"{a['exp']:.1f}".replace(".", ",")
                    cells.append(f"{exp} · {100 * a['w10']:.0f} %")
            out.append(f"| {lv} | " + " | ".join(cells) + " |")
        out.append("")
    return out


def fit(profile: str, goal: dict, n: int, seed0: int) -> dict:
    sim = _sim()
    assist = read_assist()
    curve, prev = {}, 1.0
    for lv in WALL:
        row = dict(assist["gentle"].get(lv, {}))
        lo, hi = 0.2, prev
        for _ in range(9):
            row["obstacle_scale"] = (lo + hi) / 2
            p = pass_rate(sim, profile, lv, apply_assist(sim.D["levels"][lv], row), n, seed0 + lv)
            lo, hi = (lo, row["obstacle_scale"]) if p < goal[lv] else (row["obstacle_scale"], hi)
        row["obstacle_scale"] = round(min(prev, (lo + hi) / 2), 2)
        prev = row["obstacle_scale"]
        curve[lv] = row
        print(f"L{lv}: cilj {100 * goal[lv]:.0f} % → {row}", flush=True)
    return curve


def main(argv: list = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--n", type=int, default=1000, help="runova po ćeliji")
    ap.add_argument("--seed0", type=int, default=11000)
    ap.add_argument("--levels", default="14-25")
    ap.add_argument("--fit", action="store_true", help="bisekcija obstacle_scale prema --targets")
    ap.add_argument("--profile", default="average", choices=PROFILES)
    ap.add_argument("--targets", default="15=.35,20=.30,25=.20")
    a = ap.parse_args(argv)
    if a.fit:
        curve = fit(a.profile, targets(a.targets), a.n, a.seed0)
        print(json.dumps({str(k): v for k, v in curve.items()}, ensure_ascii=False))
        return 0
    lo, _, hi = a.levels.partition("-")
    print("\n".join(report(a.n, a.seed0, list(range(int(lo), int(hi or lo) + 1)))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
