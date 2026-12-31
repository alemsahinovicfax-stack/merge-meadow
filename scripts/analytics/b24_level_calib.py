"""Build 24 · BAL-01: prolaz po levelu 15-25 i pokušaji do prolaza, sa i bez pomoći (levels.json "assist").

Model igrača i runa je scripts/analytics/b24_economy_sim.py (dizajn build 24, grana
claude/design-next-wave-f58516; isti folder poslije merge-a). Pomoć se primjenjuje kao u igri
(game/scripts/run/run_level_library.gd):
  * blaža kriva: obstacle_scale množi samo tok prepreka (redova u s), pair_chance zamijeni red tabele;
    brzina, rampa, trajanje i plijen isti;
  * Second wind: stepenice "second_wind_steps" [{fails, cut, pairs}] — od `fails` padova zaredom tok
    prepreka ×(1 - cut) i pair_chance ×pairs (najviše 95 % manje). Build 25 (adaptivna težina,
    katalog #411): 2 / 3 / 5 / 7 padova → ×0,75 / ×0,55 / ×0,30 bez parova / ×0,05 bez parova.
    Prije (N-28, build 24): 3 / 6 / 9 padova → ×0,9 / ×0,8 / ×0,7 (OLD_STEPS, kolona „prije").
Pokušaji: geometrijski niz po pokušaju; stepenica važi od pokušaja poslije `fails` padova zaredom.

  python scripts/analytics/b24_level_calib.py --n 1000              # prolaz po stepenici + prije / poslije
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
# Stres profil za adaptivnu težinu: 1,5 × casual hazard (slabiji od najslabijeg profila modela).
EXTRA_PROFILES = {"weak": {"collect": 0.5, "hazard": 0.015}}
WALL = range(15, 26)
# Kao RunLevelLibrary.SECOND_WIND_MAX_CUT / SECOND_WIND_DEFAULT_STEPS (rezerva kad je blok pokvaren).
MAX_CUT = 0.95
DEFAULT_STEPS = [
    {"fails": 2, "cut": 0.25, "pairs": 1.0}, {"fails": 3, "cut": 0.45, "pairs": 1.0},
    {"fails": 5, "cut": 0.7, "pairs": 0.0}, {"fails": 7, "cut": 0.95, "pairs": 0.0},
]
# Second wind do build 25 (review N-28): 3 / 6 / 9 padova → 10 / 20 / 30 % manje, parovi isti.
OLD_STEPS = [
    {"fails": 3, "cut": 0.1, "pairs": 1.0}, {"fails": 6, "cut": 0.2, "pairs": 1.0},
    {"fails": 9, "cut": 0.3, "pairs": 1.0},
]


# --- čiste funkcije (testovi bez modela) --------------------------------------------------

def read_assist(path: str = LEVELS_JSON) -> dict:
    """Blok "assist" iz levels.json: {"gentle": {lv: {...}}, "steps": [{fails, cut, pairs}], ...}."""
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    a = data.get("assist", {})
    return {
        "gentle_on": bool(a.get("gentle_curve", False)),
        "second_wind_on": bool(a.get("second_wind", False)),
        "gentle": {int(k): dict(v) for k, v in a.get("gentle", {}).items()},
        "steps": parse_steps(a.get("second_wind_steps")),
    }


def parse_steps(raw) -> list:
    """Kao RunLevelLibrary.parse_second_wind_steps: fails ≥ 1 i strogo raste, cut u (0, MAX_CUT] i ne
    pada, pairs u [0, 1] i ne raste. Red koji krši pravilo se preskoči; bez ijednog → DEFAULT_STEPS."""
    out, last_f, last_c, last_p = [], 0, 0.0, 1.0
    for s in raw if isinstance(raw, list) else []:
        if not isinstance(s, dict):
            continue
        try:
            f, c, p = int(s.get("fails", 0)), float(s.get("cut", 0.0)), float(s.get("pairs", 1.0))
        except (TypeError, ValueError):
            continue
        if f <= last_f or c <= 0.0 or c > MAX_CUT or c < last_c or p < 0.0 or p > last_p:
            continue
        out.append({"fails": f, "cut": c, "pairs": p})
        last_f, last_c, last_p = f, c, p
    return out or [dict(s) for s in DEFAULT_STEPS]


def ladder(steps: list) -> list:
    """[(cut, pairs)] po stepenici, [0] = bez pomoći: [(0, 1), (0.25, 1), …]."""
    return [(0.0, 1.0)] + [(float(s["cut"]), float(s["pairs"])) for s in steps]


def fails_at(steps: list) -> list:
    """Padova zaredom od kojih vrijedi stepenica 1…N: [2, 3, 5, 7]."""
    return [int(s["fails"]) for s in steps]


def apply_assist(cfg: dict, row: dict = None, cut: float = 0.0, pairs: float = 1.0) -> dict:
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
    c["obstacle_chance"] = float(cfg["obstacle_chance"]) * scale * (1.0 - min(MAX_CUT, cut))
    c["pair_chance"] = float(c["pair_chance"]) * min(1.0, max(0.0, pairs))
    return c


def attempts(p_by_step: list, fails: list = (), horizon: int = 400) -> dict:
    """Očekivani broj pokušaja do prolaza, P(prolaz u 5 / 10 / 15) i `plain` = P(prolaz prije ikakve
    pomoći). p_by_step[0] bez pomoći, p_by_step[i] od fails[i-1] padova zaredom (zadnja važi do
    kraja). Jedan element = bez Second winda."""
    alive, exp, within, plain = 1.0, 0.0, {}, None
    for k in range(1, horizon + 1):
        st = min(len(p_by_step) - 1, sum(1 for f in fails if k - 1 >= f))
        if st > 0 and plain is None:
            plain = 1.0 - alive
        p = p_by_step[st]
        exp += alive
        alive *= 1.0 - p
        if k in (5, 10, 15):
            within[k] = 1.0 - alive
    return {"exp": exp, "w5": within[5], "w10": within[10], "w15": within[15],
            "plain": 1.0 - alive if plain is None else plain, "stuck": alive}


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


def _steps_text(steps: list) -> str:
    def one(s):
        t = f"×{1 - s['cut']:.2f}".replace(".", ",")
        return t + (" bez parova" if s["pairs"] <= 0.0 else (f", parovi ×{s['pairs']:.1f}" if s["pairs"] < 1.0 else ""))
    return " / ".join(str(s["fails"]) for s in steps) + " padova → " + " / ".join(one(s) for s in steps)


def _exp(a: dict) -> str:
    return "∞" if a["stuck"] > 0.01 else f"{a['exp']:.1f}".replace(".", ",")


def report(n: int, seed0: int, levels: list, profiles: list = None, curve: bool = False) -> list:
    """Prolaz po pokušaju na svakoj stepenici i pokušaji do prolaza: bez pomoći / prije (OLD_STEPS) /
    poslije (levels.json). curve=True: i blaža kriva + Second wind iz levels.json."""
    sim = _sim()
    for name, prof in EXTRA_PROFILES.items():
        sim.PROFILES.setdefault(name, dict(prof))
    profiles = list(profiles or (list(EXTRA_PROFILES) + list(PROFILES)))
    assist = read_assist()
    new, old = assist["steps"], OLD_STEPS
    cells = sorted(set(ladder(new) + ladder(old)))
    res = {}
    for prof in profiles:
        for lv in levels:
            base = sim.D["levels"][lv]
            for cut, pairs in cells:
                res[(prof, lv, cut, pairs, False)] = pass_rate(sim, prof, lv, apply_assist(base, None, cut, pairs), n, seed0 + lv)
            if curve:
                for cut, pairs in ladder(new):
                    res[(prof, lv, cut, pairs, True)] = pass_rate(
                        sim, prof, lv, apply_assist(base, assist["gentle"].get(lv), cut, pairs), n, seed0 + lv)
    out = [f"# Second wind po levelu (model b24_economy_sim, {n} runova po ćeliji, bez Revivea)", "",
           f"- **Prije** (build 24, N-28): {_steps_text(old)}.",
           f"- **Poslije** (levels.json): {_steps_text(new)}.",
           f"- Profili: {', '.join(profiles)} (`weak` = stres profil, hazard 1,5 × casual).", "",
           "## Prolaz po pokušaju na stepenici (poslije)", "",
           "| Level | " + " | ".join(f"{p} 0…{len(new)}" for p in profiles) + " |", "|---|" + "---|" * len(profiles)]
    for lv in levels:
        out.append(f"| {lv} | " + " | ".join(" / ".join(f"{100 * res[(p, lv, c, q, False)]:.0f}" for c, q in ladder(new))
                                            for p in profiles) + " |")
    out += ["", "## Pokušaja do prolaza (očekivano · P u 10 · P u 15)", ""]
    for prof in profiles:
        head = ["Level", "bez pomoći", "prije", "poslije", "bez pomoći do prolaza"] + (["kriva + poslije"] if curve else [])
        out += [f"### {prof}", "", "| " + " | ".join(head) + " |", "|---" * len(head) + "|"]
        for lv in levels:
            row = [str(lv)]
            for steps in ([], old, new):
                a = attempts([res[(prof, lv, c, q, False)] for c, q in ladder(steps)], fails_at(steps))
                row.append(f"{_exp(a)} · {100 * a['w10']:.0f} % · {100 * a['w15']:.0f} %")
            row.append(f"{100 * a['plain']:.0f} %")
            if curve:
                a = attempts([res[(prof, lv, c, q, True)] for c, q in ladder(new)], fails_at(new))
                row.append(f"{_exp(a)} · {100 * a['w10']:.0f} %")
            out.append("| " + " | ".join(row) + " |")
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
    ap.add_argument("--profiles", default="weak,casual,average,skilled", help="profili za izvještaj")
    ap.add_argument("--curve", action="store_true", help="izvještaj: i blaža kriva + Second wind")
    ap.add_argument("--targets", default="15=.35,20=.30,25=.20")
    a = ap.parse_args(argv)
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")  # izlaz u fajl na Windowsu (cp1252 ne zna č / ć)
    if a.fit:
        curve = fit(a.profile, targets(a.targets), a.n, a.seed0)
        print(json.dumps({str(k): v for k, v in curve.items()}, ensure_ascii=False))
        return 0
    lo, _, hi = a.levels.partition("-")
    print("\n".join(report(a.n, a.seed0, list(range(int(lo), int(hi or lo) + 1)),
                           [p for p in a.profiles.split(",") if p], a.curve)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
