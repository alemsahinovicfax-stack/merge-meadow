"""Build 25 · B6 formacije prepreka: provjera da je svaka formacija fer, plus mjerenje današnjeg nasumičnog generatora.

Dizajn alat (nije kod igre). Spec: docs/06-production/build-25/formacije-prepreka.md.
Podaci: scripts/analytics/b25_formations_draft.json (u igri bi bili game/data/run/formations.json).

Model sudara (game/scenes/run/run_scene.tscn, obstacle.tscn, player.gd, run_controller.gd):
  * staze na 25 / 50 / 75 % širine (UiRun.lane_x); Pip prelazi stazu za 0,12 s (LANE_TWEEN_DURATION);
  * Pip 56 × 92, prepreka 64 × 92 → po visini se dodiruju dok je razmak centara < 92 px, tj. red prepreke
    „drži" Pipa 184 px puta (overlap_px) = 184 / v sekundi;
  * slobodno vrijeme između dva reda = razmak − 184 / v; u njemu Pip mora preći d staza (0,12 s po stazi,
    dvije staze 0,24 s) i još imati rezervu R (lako 0,50 · normalno 0,35 · teško 0,25 s);
  * „zamka" = staza koja je sigurna u nekom redu, ali iz nje se dalje ne može proći s rezervom R.
    Fer formacija nema nijednu zamku: igrač ne može izabrati pogrešno.

  python scripts/analytics/b25_formations_check.py                 # provjera + tabela
  python scripts/analytics/b25_formations_check.py --draw          # ASCII crteži za dokument
  python scripts/analytics/b25_formations_check.py --random 4000   # današnji generator: koliko je tijesnih prelaza
  python scripts/analytics/b25_formations_check.py --levels path/to/levels.json
"""
from __future__ import annotations

import argparse
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DRAFT = os.path.join(HERE, "b25_formations_draft.json")
LEVELS_JSON = os.path.normpath(os.path.join(HERE, "..", "..", "game", "data", "run_levels", "levels.json"))

BASE_SPEED = 400.0          # run_controller.BASE_SCROLL_SPEED
RAMP_EVERY = 15.0           # RunBalance.RAMP_EVERY
MAX_LEVEL_SEC = 120.0       # RunLevelLibrary.MAX_LEVEL_SEC
ENDLESS_TIER_SEC = 10.0     # RunLevelLibrary.ENDLESS_TIER_SEC
ENDLESS_KEY_SEC = 20.0      # RunLevelLibrary.ENDLESS_KEY_SEC_PER_TIER
MIN_ROW_GAP_PX = 366.0      # run_controller.MIN_ROW_GAP_PX
MIN_ROW_GAP_SEC = 0.35      # run_controller.MIN_ROW_GAP_SEC
ROW_GAP_JITTER = (0.6, 1.4)  # run_controller.ROW_GAP_JITTER
GUST_JOLT_PX = 50.0         # UiLevels.GUST_JOLT_PX (× jačina, najviše 2,5)
VARIANTS = ("easy", "normal", "hard")
VNAME = {"easy": "lako", "normal": "normalno", "hard": "teško"}


# --- brzine i gustina iz levels.json -------------------------------------------------------------

def load_levels(path: str) -> dict:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    return {
        "orm": max(1.0, float(data.get("obstacle_rate_mult", 1.0))),
        "levels": {int(r["id"]): r for r in data.get("levels", [])},
        "endless": data.get("endless", {}),
        "assist": data.get("assist", {}),
    }


def level_speed(lv: dict, level: int, t: float) -> float:
    r = lv["levels"][level]
    return BASE_SPEED * float(r["scroll_speed_mult"]) * (1.0 + float(r["speed_ramp"])) ** math.floor(t / RAMP_EVERY)


def level_duration(lv: dict, level: int) -> float:
    return min(float(lv["levels"][level]["duration_sec"]), MAX_LEVEL_SEC)


def level_v_range(lv: dict, level: int) -> tuple:
    dur = level_duration(lv, level)
    return level_speed(lv, level, 0.0), level_speed(lv, level, dur - 1e-6)


def level_rows_per_sec(lv: dict, level: int, cut: float = 0.0) -> float:
    r = lv["levels"][level]
    return float(r["spawn_chance"]) * float(r["obstacle_chance"]) / float(r["spawn_interval"]) * lv["orm"] * (1.0 - cut)


def level_pickups_per_sec(lv: dict, level: int) -> float:
    r = lv["levels"][level]
    return float(r["spawn_chance"]) * (1.0 - float(r["obstacle_chance"])) / float(r["spawn_interval"])


def endless_cfg(lv: dict, clock: float) -> dict:
    """Isto kao RunLevelLibrary.get_endless_config_at (stepenica, offset, pace_strength, max, spawn_rate_mult)."""
    e = lv["endless"]
    keys = sorted(e.get("keys", []), key=lambda k: float(k["t"]))
    tier = max(0, int(math.floor(clock / ENDLESS_TIER_SEC)))
    t = tier * ENDLESS_KEY_SEC * float(e.get("pace_strength", 1.0)) + float(e.get("difficulty_offset_sec", 0.0))
    fields = ("scroll_speed_mult", "spawn_interval", "spawn_chance", "obstacle_chance", "pair_chance")
    last = keys[-1]
    if t >= float(last["t"]):
        cfg = {f: float(last[f]) for f in fields}
        cfg["scroll_speed_mult"] = float(last["scroll_speed_mult"]) + float(e.get("after_last_speed_per_tier", 0.0)) * (t - float(last["t"])) / ENDLESS_KEY_SEC
    else:
        i = 0
        while i + 1 < len(keys) and float(keys[i + 1]["t"]) <= t:
            i += 1
        a, b = keys[i], keys[min(i + 1, len(keys) - 1)]
        span = float(b["t"]) - float(a["t"])
        k = 0.0 if span <= 0 else (t - float(a["t"])) / span
        cfg = {f: float(a[f]) + (float(b[f]) - float(a[f])) * k for f in fields}
    for f, mx in e.get("max", {}).items():
        if f in cfg:
            cfg[f] = min(cfg[f], float(mx))
    cfg["spawn_interval"] /= float(e.get("spawn_rate_mult", 1.0))
    cfg["v"] = BASE_SPEED * cfg["scroll_speed_mult"]
    cfg["rows_per_sec"] = cfg["spawn_chance"] * cfg["obstacle_chance"] / cfg["spawn_interval"] * lv["orm"]
    return cfg


# --- formacija: redovi, sigurne staze, rezerva ---------------------------------------------------

def parse_lines(lines: list) -> list:
    """[(index, kind, payload)] — kind: 'row' (set blokiranih staza), 'pick' ({lane: znak}), 'bush' (šav)."""
    out = []
    for i, s in enumerate(lines):
        if s.startswith("b") and len(s) == 2 and s[1] in "01":
            out.append((i, "bush", int(s[1])))
            continue
        if len(s) != 3:
            raise ValueError("red mora imati 3 znaka: %r" % s)
        blocked = {l for l, c in enumerate(s) if c == "X"}
        picks = {l: c for l, c in enumerate(s) if c in "o*?"}
        if blocked:
            out.append((i, "row", blocked))
        if picks:
            out.append((i, "pick", picks))
    return out


def slack(dt: float, d: int, v: float, rules: dict) -> float:
    """Slobodno vrijeme poslije prelaza d staza (s); dvostruki potez traži još double_move_extra_sec.
    Ostati u istoj stazi ne traži nikakvu reakciju (beskonačna rezerva)."""
    if d == 0:
        return math.inf
    s = dt - rules["overlap_px"] / v - rules["move_sec"][d]
    if d == 2:
        s -= rules["double_move_extra_sec"]
    return s


def analyse(var: dict, v: float, rules: dict, margin: float) -> dict:
    """Rezerva najgoreg izbora igrača (adversarno: bilo koja sigurna staza do koje stigne), najbolji put, zamke."""
    gap = float(var["gap"])
    items = parse_lines(var["lines"])
    rows = [(i * gap / 2.0, b) for i, k, b in items if k == "row"]
    res = {"rows": len(rows), "ok": True, "errors": [], "worst": math.inf, "best": math.inf}
    for t, b in rows:
        if len(b) >= 3:
            res["ok"] = False
            res["errors"].append("red zatvara sve 3 staze")
    if not rows or not res["ok"]:
        return res
    safe = [{l for l in range(3) if l not in b} for _, b in rows]
    n = len(rows)
    # Najbolja rezerva od reda k u stazi a do kraja (max-min put).
    best = [dict() for _ in range(n)]
    for a in safe[-1]:
        best[-1][a] = math.inf
    for k in range(n - 2, -1, -1):
        dt = rows[k + 1][0] - rows[k][0]
        for a in safe[k]:
            val = -math.inf
            for b in safe[k + 1]:
                val = max(val, min(slack(dt, abs(a - b), v, rules), best[k + 1][b]))
            best[k][a] = val
    # Staze do kojih igrač stvarno stigne (s rezervom ≥ margin), počevši od bilo koje sigurne u prvom redu.
    reach = [set(safe[0])]
    for k in range(n - 1):
        dt = rows[k + 1][0] - rows[k][0]
        nxt = {b for b in safe[k + 1] for a in reach[k] if slack(dt, abs(a - b), v, rules) >= margin}
        reach.append(nxt)
        if not nxt:
            res["ok"] = False
            res["errors"].append("red %d: nema prolaza" % (k + 2))
            return res
    worst = min(best[k][a] for k in range(n) for a in reach[k])
    res["worst"] = worst
    res["best"] = max(best[0].values())
    if worst < margin - 1e-9:
        res["ok"] = False
        traps = sorted({(k + 1, a) for k in range(n) for a in reach[k] if best[k][a] < margin - 1e-9})
        res["errors"].append("zamka (red, staza): %s" % traps[:4])
    res["alive"] = [{a for a in reach[k] if best[k][a] >= margin - 1e-9} for k in range(n)]
    res["row_t"] = [t for t, _ in rows]
    return res


def check_pickups(var: dict, v_lo: float, rules: dict, margin_hard: float, v_for_dare: float, alive: list, row_t: list) -> list:
    errs = []
    gap = float(var["gap"])
    items = parse_lines(var["lines"])
    obstacles = [(i, l) for i, k, b in items if k == "row" for l in b]
    for i, k, p in items:
        if k == "pick":
            t = i * gap / 2.0
            for lane, c in p.items():
                for j, l in obstacles:
                    if l == lane and abs(i - j) * gap / 2.0 * v_lo < rules["pickup_clear_px"] - 1e-6:
                        errs.append("%s u stazi %d preblizu prepreke (%.0f px)" % (c, lane, abs(i - j) * gap / 2.0 * v_lo))
                if c in "o*" and alive:
                    # na sigurnom putu: staza mora biti živa u redu prije ili poslije
                    before = [k2 for k2, rt in enumerate(row_t) if rt <= t]
                    after = [k2 for k2, rt in enumerate(row_t) if rt > t]
                    ok = (before and lane in alive[before[-1]]) or (after and lane in alive[after[0]])
                    if not ok:
                        errs.append("%s u stazi %d nije na sigurnom putu" % (c, lane))
                if c == "?":
                    before = [k2 for k2, rt in enumerate(row_t) if rt <= t]
                    after = [k2 for k2, rt in enumerate(row_t) if rt > t]
                    if not before or not after:
                        continue
                    kb, ka = before[-1], after[0]
                    half = rules["overlap_px"] / 2.0 / v_for_dare
                    feas = False
                    for a in alive[kb]:
                        for b in alive[ka]:
                            s1 = (t - row_t[kb]) - half - rules["move_sec"][abs(a - lane)]
                            s2 = (row_t[ka] - t) - half - rules["move_sec"][abs(lane - b)]
                            if min(s1, s2) >= margin_hard:
                                feas = True
                    if not feas:
                        errs.append("? u stazi %d: izazov nije izvodljiv s rezervom teškog" % lane)
        if k == "bush":
            for j, l in obstacles:
                if l in (p, p + 1) and abs(i - j) * gap / 2.0 * v_lo < rules["bush_fair_px"] - 1e-6:
                    errs.append("grm preblizu prepreke (%.0f px)" % (abs(i - j) * gap / 2.0 * v_lo))
    return errs


def variant_levels(f: dict, vname: str, rules: dict) -> list:
    lo = max(int(f.get("min_level", 1)), int(rules["bands"][vname]["from_level"]))
    return list(range(lo, 26))


def duration(var: dict) -> float:
    return (len(var["lines"]) - 1) * float(var["gap"]) / 2.0


def count_picks(var: dict) -> dict:
    c = {"o": 0, "*": 0, "?": 0, "b": 0}
    for s in var["lines"]:
        if s.startswith("b") and len(s) == 2:
            c["b"] += 1
            continue
        for ch in s:
            if ch in c:
                c[ch] += 1
    return c


def check_all(draft: dict, lv: dict, verbose: bool = True) -> bool:
    rules = draft["rules"]
    all_ok = True
    print("Formacija        težina    redova  traje  pickupi  rezerva@vmin  rezerva@vmax  E10min   brzine (px/s)    status")
    for f in draft["formations"]:
        for vn in VARIANTS:
            var = f["variants"][vn]
            margin = rules["margin_sec"][vn]
            levels = variant_levels(f, vn, rules)
            vmins = [level_v_range(lv, L)[0] for L in levels]
            vmaxs = [level_v_range(lv, L)[1] for L in levels]
            e_from = float(rules["bands"][vn]["endless_from"])
            ve = endless_cfg(lv, e_from)["v"]
            v_lo = min(vmins + [ve])
            v_hi = max(vmaxs)
            v_e10 = endless_cfg(lv, 600.0)["v"]
            a_lo = analyse(var, v_lo, rules, margin)
            a_hi = analyse(var, v_hi, rules, margin)
            a_e = analyse(var, v_e10, rules, margin)
            errs = list(dict.fromkeys(a_lo["errors"] + a_hi["errors"] + a_e["errors"]))
            if a_lo["ok"]:
                errs += check_pickups(var, v_lo, rules, rules["margin_sec"]["hard"], v_lo, a_lo["alive"], a_lo["row_t"])
            ok = not errs
            all_ok = all_ok and ok
            pk = count_picks(var)
            pks = "%do %d* %d? %db" % (pk["o"], pk["*"], pk["?"], pk["b"])
            print("%-16s  %-8s  %5d  %5.1fs  %-8s  %10.2fs  %10.2fs  %6.2fs  %4.0f–%4.0f        %s" % (
                f["name"], VNAME[vn], a_lo["rows"], duration(var), pks, a_lo["worst"], a_hi["worst"], a_e["worst"],
                v_lo, v_hi, "OK" if ok else "GREŠKA: " + "; ".join(errs[:3])))
    return all_ok


# --- ritam: predah i plijen -----------------------------------------------------------------------

def rhythm(draft: dict, lv: dict) -> None:
    rules = draft["rules"]
    print("\nPredah poslije formacije (isti broj redova u minuti kao nasumični tok) i plijen prema budžetu")
    print("level  redova/s  pickupa/s   formacija (normalno)  redova  traje  predah  plijen/budžet")
    for L in (10, 15, 20, 25):
        r = level_rows_per_sec(lv, L)
        p = level_pickups_per_sec(lv, L)
        for fid in ("slalom", "stairs", "gate"):
            f = next(x for x in draft["formations"] if x["id"] == fid)
            var = f["variants"]["normal"]
            n = sum(1 for _, k, _b in parse_lines(var["lines"]) if k == "row")
            d = duration(var)
            b = max(rules["breather_min_sec"], n / r - d)
            pk = count_picks(var)
            budget = p * (d + b)
            print("L%-4d  %7.2f  %8.2f   %-20s  %6d  %4.1fs  %5.1fs  %d / %.1f" % (
                L, r, p, f["name"], n, d, b, pk["o"] + pk["*"], budget))


# --- ASCII crteži ---------------------------------------------------------------------------------

CELL = {"X": "[#]", "o": " o ", "*": " * ", "?": " ? ", ".": " · "}


def draw_variant(var: dict) -> list:
    out = []
    gap = float(var["gap"])
    for i in range(len(var["lines"]) - 1, -1, -1):
        s = var["lines"][i]
        t = i * gap / 2.0
        if s.startswith("b") and len(s) == 2:
            seam = int(s[1])
            body = " (grm)     " if seam == 0 else "     (grm) "
            out.append("|%s| %4.1f" % (body, t))
        else:
            out.append("|%s| %4.1f" % ("".join(CELL[c] for c in s) + "  ", t))
    out.append("|" + "~" * 11 + "| Pip")
    return out


def draw(draft: dict) -> None:
    for f in draft["formations"]:
        cols = [draw_variant(f["variants"][vn]) for vn in VARIANTS]
        h = max(len(c) for c in cols)
        cols = [[" " * 18] * (h - len(c)) + c for c in cols]
        print("### %s (`%s`) — %s" % (f["name"], f["id"], f["teaches"]))
        print("```")
        print("   ".join("%-18s" % ("%s, takt %.2f s" % (VNAME[vn], float(f["variants"][vn]["gap"]))) for vn in VARIANTS))
        for row in zip(*cols):
            print("   ".join("%-18s" % c for c in row))
        print("```")


# --- današnji nasumični generator -----------------------------------------------------------------

def random_tightness(lv: dict, rules: dict, n_runs: int, seed: int = 1) -> None:
    """Redovi kao _spawn_obstacle_row + _next_row_gap (bez pickupa i grma, optimistično za igrača)."""
    rng = random.Random(seed)
    # Stepenice Second winda iz levels.json (#411: assist.second_wind_steps); bez njih stari 10 / 20 / 30 %.
    steps = [{"cut": 0.0, "pairs": 1.0}] + [
        {"cut": float(s["cut"]), "pairs": float(s.get("pairs", 1.0))}
        for s in lv.get("assist", {}).get("second_wind_steps", [])] or [{"cut": 0.0, "pairs": 1.0}, {"cut": 0.3, "pairs": 1.0}]
    print("\nDanašnji nasumični generator: prelazi između dva reda (optimistično: igrač je već u najboljoj stazi)")
    print("level  SW step (cut, parovi)  prelaza/run  nemoguće  <0,10 s  <0,20 s  <0,25 s   po runu: nemoguće / <0,10 s")
    cases = [(10, 0), (15, 0), (20, 0)] + [(20, i) for i in range(1, min(3, len(steps)))] + [(25, i) for i in range(len(steps))]
    for L, si in cases:
        cut = steps[si]["cut"]
        r = lv["levels"][L]
        dur = level_duration(lv, L)
        base = 1.0 / max(level_rows_per_sec(lv, L, cut), 0.01)
        pair = float(r["pair_chance"]) * steps[si]["pairs"]
        tot = imp = t10 = t20 = t25 = 0
        for _ in range(n_runs):
            t = 0.0
            prev = None
            while True:
                v = level_speed(lv, L, t)
                g = max(base * rng.uniform(*ROW_GAP_JITTER), max(MIN_ROW_GAP_SEC, MIN_ROW_GAP_PX / v))
                t += g
                if t >= dur:
                    break
                v = level_speed(lv, L, t)
                lane = rng.randrange(3)
                blocked = {lane}
                if rng.random() < pair:
                    others = [x for x in range(3) if x != lane]
                    blocked.add(others[min(int(rng.random() * 2.0), 1)])
                safe = {x for x in range(3) if x not in blocked}
                if prev is not None:
                    best = max(slack(g, abs(a - b), v, {**rules, "double_move_extra_sec": 0.0}) for a in prev for b in safe)
                    tot += 1
                    imp += best < 0.0
                    t10 += best < 0.10
                    t20 += best < 0.20
                    t25 += best < 0.25
                prev = safe
        if tot == 0:
            print("L%-4d  %d (%.2f, %.1f)  bez prelaza" % (L, si, cut, steps[si]["pairs"]))
            continue
        print("L%-4d  %d (%.2f, %.1f)        %10.1f  %7.2f%%  %6.2f%%  %6.2f%%  %6.2f%%   %5.2f / %5.2f" % (
            L, si, cut, steps[si]["pairs"], tot / n_runs, 100.0 * imp / tot, 100.0 * t10 / tot, 100.0 * t20 / tot,
            100.0 * t25 / tot, imp / n_runs, t10 / n_runs))


def main(argv: list) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--draft", default=DRAFT)
    ap.add_argument("--levels", default=LEVELS_JSON)
    ap.add_argument("--draw", action="store_true")
    ap.add_argument("--random", type=int, default=0, help="broj runova po levelu za mjerenje nasumičnog generatora")
    a = ap.parse_args(argv)
    with open(a.draft, encoding="utf-8") as f:
        draft = json.load(f)
    lv = load_levels(a.levels)
    if a.draw:
        draw(draft)
        return 0
    ok = check_all(draft, lv)
    rhythm(draft, lv)
    if a.random:
        random_tightness(lv, draft["rules"], a.random)
    print("\nb25_formations_check %s" % ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
