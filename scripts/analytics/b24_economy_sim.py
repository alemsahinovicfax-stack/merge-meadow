"""Build 24 economy sim (Python port of game/scripts/dev/economy_sim.gd, 2026-12-25).

Runs without Godot. Reads the real game data (levels.json, seasons.json, seasons_kit.json) and the
constants listed below (copied from the GDScript sources named next to each one).

Differences from economy_sim.gd (which still models build 20):
  * 25 levels per season (LevelPathDomain.LEVELS), Endless from level 15;
  * 4 upgrade tracks (magnet, loot, twin, automerge), level costs in coins AND flowers by slot
    (level 1 = first rare type, level 2 = second rare type, levels 3-4 = epic type);
  * Level Path chest flowers go to the slot type (REWARDS[n][2]), not always the epic type;
  * flowers are sold only above what the player still needs (Camp reserve floor);
  * after the free content the player buys the 3 paid themes (10 000 each), plays their paths and
    upgrades, then Sir Pip and Merge Hint, then cosmetics pack 2 (build 24 proposal).

Build 24 proposals are switched per variant (VARIANTS below); option keys:
  golden=P             golden bush chance per level run (P=1.0: always one per level run)
  gold_win=(a, b)      golden bush window as a fraction of the level (default 0.4-0.7)
  gold_endless=(f, e)  Endless: first golden bush at f s, then every e s (default 120 / 120)
                       Reward: 1 seed of the rarest type in the spawn pool + 5 coins (Loot Boost at the end).
  combo=True           bush combo: 2nd bush in a row x1.5 coins (ceil), 3rd+ x combo_top (default 2.0)
  weekly=M             seed of the week: one rare/epic type per season per 7 days, weight xM
  bloom=C              first T3 of a weekly type gives C coins, once per week per season
  bloom_once=True      ... or once per week in total
  order="pack2_first"  buy cosmetics pack 2 before the paid themes
  b23=True             build 23 daily rewards: G2 7-day streak, G1 daily goals (goals_share 0-1), G4 Pip gift
  ember=True           Ember Fen as the 4th paid theme (released in build 23)
  pack3=True           cosmetics pack 3 (trail decor, 14 500 coins) after pack 2
Recommended build 24 package (docs/06-production/build-23/dizajn-sljedeci-talas.md section 11.6):
  variant "rec_one" = golden 1.0 at 25-50 % / Endless 45 s then every 60 s, combo x1.5, weekly x1.5,
  bloom 150 once per week. "b23_rec_one" adds the build 23 daily rewards; "b23_rec_one_p3" also
  Ember Fen and cosmetics pack 3 (docs/06-production/build-23/kozmetika-paket-3.md).

Build 25 proposals (docs/06-production/build-25/dizajn-build-25.md, 2026-12-25), extra option keys:
  assist=True          build 24 level help switched on: gentle curve L15-25 (obstacle_scale from
                       levels.json "assist", branch claude/build24-integration). Second wind is not modelled.
  festival=dict        E5 Bloom festival: every `period` days for `len` days (offset random per journey);
                       petals = extra pickups (share `petal_p` of pickup ticks), +1 per bush, +`gold` per
                       golden bush; never halved; garland `steps` [(petals, coins, rare_seeds, epic_seeds)].
  basket2=dict         B7 basket with two seed types: second slot opens when `unlock` seasons are unlocked;
                       with two slots each type gets `per` (one slot keeps LOADOUT_SEED_BONUS).
  weather=dict         B3 weather per run: `sun` / `rain` / `breeze` chances; sun = run coins x`sun_coin`,
                       rain = rare and epic weight x`rain_rare`, breeze = bush gap x`breeze_bush`.
  extra_items=list     coin items bought after pack 3, e.g. [("Bramble", 6000)] (H1 third pet).
Variants "b2324" (build 23 + recommended build 24 + Ember Fen + pack 3) and "b25_*" (b2324 + build 25).

Usage:
  python scripts/analytics/b24_economy_sim.py --reps=40 --seed0=2000 --day-min=25 \
      --profiles=casual,average,skilled --variants=base,rec_one --stop-at="amber_canopy otključan" \
      --out=C:/path/out.json
  python scripts/analytics/b24_sim_report.py C:/path/out.json
"""
from __future__ import annotations

import argparse
import json
import math
import os
import random
import statistics
import sys
from collections import deque
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", "..", "game"))

# --- constants (game/scripts/...) ---
BASE_SPEED = 400.0            # run_controller BASE_SCROLL_SPEED
RAMP_EVERY = 15.0             # RunBalance.RAMP_EVERY
TRAVEL_PX = 1654.0            # economy_sim.gd
LANE_PITCH = 270.0
PICKUP_R = 22.0
PAIR_HAZARD = 1.8
MIN_ROW_GAP_PX = 300.0
MIN_ROW_GAP_SEC = 0.35
CLUTTER = 0.35
CLUTTER_SEC = 2.0
ENDLESS_CAP_SEC = 1800.0
RUN_OVERHEAD_SEC = 20.0
MERGE_SEC_PER_SEED = 0.5
FIELD_SEC_PER_PICK = 0.5
FIELD_PICK_SHARE = 0.5
MAX_LEVEL_SEC = 120.0         # RunLevelLibrary
ENDLESS_TIER_SEC = 10.0
ENDLESS_KEY_SEC_PER_TIER = 20.0

BUSH_FIRST_AFTER = 6.0        # ui_run.gd
BUSH_GAP = (8.0, 12.0)
BUSH_COIN_WEIGHT = 0.6
BUSH_COINS = (3, 5)
BUSH_SEEDS = (1, 2)

MULTIPLIER_VALUES = [1.0, 1.25, 1.5, 1.75, 2.0]   # game_state.gd
MAGNET_BASE_RADIUS = 40.0
MAGNET_RADIUS_PER_LEVEL = 55.0
LOADOUT_SEED_BONUS = 0.20
DAILY_CHEST_COINS = 75
DAILY_CHEST_SEEDS = 5
B23_STREAK_COINS = [75, 80, 85, 90, 100, 110, 150]  # G2 plan (branch claude/daily-streak-b30d57)
B23_STREAK_SEEDS = [5, 5, 6, 6, 7, 7, 8]
FIELD_ENDLESS_MIN_SEC = 120.0
CRYSTAL_EXCHANGE = {1: 5, 2: 10, 3: 20}

UP_LEVELS = 4                 # ui_camp.gd
UP_FLOWER_COSTS = [5, 10, 2, 5]
UP_FLOWER_SLOT = [0, 1, 2, 2]
UP_COIN_COST = [100, 250, 500, 800]
TWIN_STEP = 0.08
TRACKS = ["loot", "twin", "magnet", "automerge"]

LEVELS = 25                   # level_path.gd
REWARDS = {5: (10, 200, 0), 10: (15, 400, 1), 15: (20, 600, 1), 20: (5, 1000, 2), 25: (10, 2000, 2)}

ARENA_COMBO_PER_DAY = 15      # economy_sim: half of COMBO_COIN_DAILY_CAP 30
FIELD_READY = 2               # field_harvest.gd
FIELD_SEED_CHANCE = 0.6
FIELD_COINS = {1: 2, 2: 3, 3: 5}

CHAIN = ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin"]   # seed_unlock_config.gd
CHAIN_NEED = [8, 8, 8, 6, 6, 15]

THEME_COINS = 10000           # monetization_config PREMIUM_SEASON_COINS
SIR_PIP = 3000
MERGE_HINT = 1500
OLD_LOOKS = [800, 1000, 1200, 2000, 2500]            # cosmetics.json shop items with coin_cost
PACK2 = [1200, 1200, 1200, 1500, 1500, 2500, 2500, 2500, 3000, 6000]   # cd-brief-kozmetika-2 §3.1
PACK3 = [1500, 2000, 2000, 2500, 2500, 4000]   # kozmetika-paket-3.md (trail decor), opt "pack3"

# --- build 25 proposals (docs/06-production/build-25/dizajn-build-25.md) ---
# Gentle curve L15-25 from game/data/run_levels/levels.json "assist" on branch claude/build24-integration
# (build 24, switched off in the game until analytics v2 shows the wall). obstacle_scale, pair_chance.
ASSIST_GENTLE = {15: (0.87, None), 16: (0.81, 0.31), 17: (0.74, 0.32), 18: (0.66, 0.33), 19: (0.58, 0.34),
                 20: (0.53, 0.35), 21: (0.48, 0.36), 22: (0.46, 0.37), 23: (0.43, 0.38), 24: (0.42, 0.39),
                 25: (0.40, 0.40)}
FESTIVAL = {"period": 91, "len": 14, "petal_p": 0.10, "bush": 1, "gold": 5,
            # (cumulative petals, coins, rare seeds, epic seeds); the last step also gives the festival look
            "steps": [(40, 50, 0, 0), (100, 0, 6, 0), (180, 100, 0, 0), (280, 0, 0, 3), (400, 150, 0, 0)]}
BASKET2 = {"unlock": 2, "per": 0.15}
WEATHER = {"sun": 0.15, "rain": 0.15, "breeze": 0.15, "sun_coin": 1.10, "rain_rare": 1.15, "breeze_bush": 0.8}
B2324 = {"b23": True, "ember": True, "pack3": True, "golden": 1.0, "gold_win": (0.25, 0.5),
         "gold_endless": (45.0, 60.0), "combo": True, "combo_top": 1.5, "weekly": 1.5, "bloom": 150,
         "bloom_once": True}

PROFILES = {
    "casual": {"collect": 0.55, "hazard": 0.010},
    "average": {"collect": 0.70, "hazard": 0.005},
    "skilled": {"collect": 0.85, "hazard": 0.0025},
}

VARIANTS = {
    "base": {},
    "gold": {"golden": 0.5},
    "gold33": {"golden": 0.33},
    "combo": {"combo": True},
    "goldcombo": {"golden": 0.5, "combo": True},
    "weekly": {"weekly": 1.5, "bloom": 150},
    "all": {"golden": 0.5, "combo": True, "weekly": 1.5, "bloom": 150},
    "all33": {"golden": 0.33, "combo": True, "weekly": 1.5, "bloom": 150},
    "combo15": {"combo": True, "combo_top": 1.5},
    "weekly_w": {"weekly": 1.5},
    "weekly_b100": {"weekly": 1.5, "bloom": 100},
    "all_b100": {"golden": 0.5, "combo": True, "weekly": 1.5, "bloom": 100},
    "all_c15": {"golden": 0.5, "combo": True, "combo_top": 1.5, "weekly": 1.5, "bloom": 150},
    "all_c15_b100": {"golden": 0.5, "combo": True, "combo_top": 1.5, "weekly": 1.5, "bloom": 100},
    "all_c15_b75": {"golden": 0.5, "combo": True, "combo_top": 1.5, "weekly": 1.5, "bloom": 75},
    "gold_hi": {"golden": 1.0, "gold_win": (0.25, 0.5), "gold_endless": (45.0, 60.0)},
    "rec": {"golden": 1.0, "gold_win": (0.25, 0.5), "gold_endless": (45.0, 60.0), "combo": True,
            "combo_top": 1.5, "weekly": 1.5, "bloom": 100},
    "rec75": {"golden": 1.0, "gold_win": (0.25, 0.5), "gold_endless": (45.0, 60.0), "combo": True,
              "combo_top": 1.5, "weekly": 1.5, "bloom": 75},
    "rec_one": {"golden": 1.0, "gold_win": (0.25, 0.5), "gold_endless": (45.0, 60.0), "combo": True,
                "combo_top": 1.5, "weekly": 1.5, "bloom": 150, "bloom_once": True},
    "rec_one100": {"golden": 1.0, "gold_win": (0.25, 0.5), "gold_endless": (45.0, 60.0), "combo": True,
                   "combo_top": 1.5, "weekly": 1.5, "bloom": 100, "bloom_once": True},
    "rec_nob": {"golden": 1.0, "gold_win": (0.25, 0.5), "gold_endless": (45.0, 60.0), "combo": True,
                "combo_top": 1.5, "weekly": 1.5},
    "lean_one": {"golden": 1.0, "gold_win": (0.25, 0.5), "gold_endless": (45.0, 60.0), "combo": True,
                 "combo_top": 1.5, "weekly": 1.0, "bloom": 150, "bloom_once": True},
    "b23": {"b23": True},
    "b23_half": {"b23": True, "goals_share": 0.5},
    "b23_rec_one": {"b23": True, "golden": 1.0, "gold_win": (0.25, 0.5), "gold_endless": (45.0, 60.0),
                    "combo": True, "combo_top": 1.5, "weekly": 1.5, "bloom": 150, "bloom_once": True},
    "b23_rec_one_p3": {"b23": True, "ember": True, "pack3": True, "golden": 1.0, "gold_win": (0.25, 0.5),
                       "gold_endless": (45.0, 60.0), "combo": True, "combo_top": 1.5, "weekly": 1.5,
                       "bloom": 150, "bloom_once": True},
    "p2first": {"order": "pack2_first"},
    "all_p2first": {"golden": 0.5, "combo": True, "weekly": 1.5, "bloom": 150, "order": "pack2_first"},
    # build 25 (b2324 = build 23 + recommended build 24 + Ember Fen + pack 3)
    "b2324": dict(B2324),
    "b2324_assist": dict(B2324, assist=True),
    "b25_fest": dict(B2324, festival=FESTIVAL),
    "b25_basket": dict(B2324, basket2=BASKET2),
    "b25_basket10": dict(B2324, basket2=dict(BASKET2, per=0.10)),
    "b25_weather": dict(B2324, weather=WEATHER),
    "b25_all": dict(B2324, festival=FESTIVAL, basket2=BASKET2, weather=WEATHER, extra_items=[("Bramble", 6000)]),
    "b25_all_assist": dict(B2324, festival=FESTIVAL, basket2=BASKET2, weather=WEATHER,
                           extra_items=[("Bramble", 6000)], assist=True),
}


def rnd(x: float) -> int:
    """GDScript roundi for x >= 0 (half away from zero)."""
    return int(math.floor(x + 0.5))


# --- data ---

def load_data():
    with open(os.path.join(GAME, "data", "run_levels", "levels.json"), encoding="utf-8") as f:
        lv = json.load(f)
    orm = max(1.0, float(lv.get("obstacle_rate_mult", 1.0)))
    levels = {}
    for e in lv["levels"]:
        c = dict(e)
        c["duration_sec"] = min(float(c["duration_sec"]), MAX_LEVEL_SEC)
        c["orm"] = orm
        levels[int(c["id"])] = c
    en = lv["endless"]
    with open(os.path.join(GAME, "data", "seasons", "seasons.json"), encoding="utf-8") as f:
        seasons_json = json.load(f)["seasons"]
    with open(os.path.join(GAME, "data", "seasons", "seasons_kit.json"), encoding="utf-8") as f:
        kit = json.load(f)["kits"]
    rarity = {}
    seasons = []
    free_ids = ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy"]
    paid_ids = ["moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"]   # Ember Fen: build 23 (opt "ember")
    by_id = {s["id"]: s for s in seasons_json}
    for order, sid in enumerate(free_ids + paid_ids):
        s = by_id[sid]
        types = list(s["seed_type_ids"])
        rar = [int(r.get("rarity", 1)) for r in kit[sid]["roster"]]
        for t, r in zip(types, rar):
            rarity[t] = r
        rare2 = [t for t, r in zip(types, rar) if r == 2]
        star3 = next(t for t, r in zip(types, rar) if r >= 3)
        spots = [int(sp[3]) for sp in kit[sid]["spots"]]
        paid = sid in paid_ids
        seasons.append({
            "id": sid, "order": order, "paid": paid,
            "coins": THEME_COINS if paid else int(s["coins_cost"]),
            "t3": 0 if paid else int(s["t3_flowers_required"]),
            "types": types, "rar": rar, "star3": star3, "slots": rare2 + [star3], "spots": spots,
        })
    return {"levels": levels, "endless": en, "orm": orm, "seasons": seasons, "rarity": rarity}


D = None
D_BASE = None
D_ASSIST = None


def with_assist(data):
    """Copy of the data with the build 24 gentle curve (as scripts/analytics/b24_level_calib.apply_assist:
    obstacle_chance x obstacle_scale = same obstacle rows per second as the game, pair_chance capped)."""
    out = dict(data)
    levels = {}
    for lv, cfg in data["levels"].items():
        c = dict(cfg)
        row = ASSIST_GENTLE.get(lv)
        if row:
            scale, pair = row
            c["obstacle_chance"] = float(cfg["obstacle_chance"]) * scale
            if pair is not None:
                c["pair_chance"] = min(float(cfg["pair_chance"]), pair)
        levels[lv] = c
    out["levels"] = levels
    return out


def endless_cfg(elapsed: float) -> dict:
    en = D["endless"]
    keys = sorted(en["keys"], key=lambda k: float(k["t"]))
    fields = ["scroll_speed_mult", "spawn_interval", "spawn_chance", "obstacle_chance",
              "pair_chance", "pickup_seed_chance", "rare2_mult", "rare3_mult"]
    tier = max(0, int(math.floor(elapsed / ENDLESS_TIER_SEC)))
    t = tier * ENDLESS_KEY_SEC_PER_TIER * float(en.get("pace_strength", 1.0)) + float(en.get("difficulty_offset_sec", 0.0))
    cfg = {"speed_ramp": 0.0, "orm": D["orm"], "duration_sec": math.inf}
    last = keys[-1]
    if t >= float(last["t"]):
        for f in fields:
            cfg[f] = float(last[f])
        extra = (t - float(last["t"])) / ENDLESS_KEY_SEC_PER_TIER
        cfg["scroll_speed_mult"] = float(last["scroll_speed_mult"]) + float(en.get("after_last_speed_per_tier", 0.0)) * extra
    else:
        i = 0
        while i + 1 < len(keys) and float(keys[i + 1]["t"]) <= t:
            i += 1
        a, b = keys[i], keys[min(i + 1, len(keys) - 1)]
        span = float(b["t"]) - float(a["t"])
        k = 0.0 if span <= 0 else (t - float(a["t"])) / span
        for f in fields:
            va = float(a[f])
            cfg[f] = va + (float(b[f]) - va) * k
    for f, mx in en.get("max", {}).items():
        cfg[f] = min(cfg[f], float(mx))
    cfg["spawn_interval"] = cfg["spawn_interval"] / max(0.1, float(en.get("spawn_rate_mult", 1.0)))
    return cfg


_ENDLESS_CACHE: dict = {}


def endless_at(elapsed: float) -> dict:
    tier = max(0, int(math.floor(elapsed / ENDLESS_TIER_SEC)))
    c = _ENDLESS_CACHE.get(tier)
    if c is None:
        c = endless_cfg(tier * ENDLESS_TIER_SEC)
        _ENDLESS_CACHE[tier] = c
    return c


def speed(cfg: dict, t: float) -> float:
    return BASE_SPEED * float(cfg["scroll_speed_mult"]) * pow(1.0 + float(cfg.get("speed_ramp", 0.0)), math.floor(t / RAMP_EVERY))


def magnet_r(level: int) -> float:
    return MAGNET_BASE_RADIUS + MAGNET_RADIUS_PER_LEVEL * level


def collect_p(prof: dict, v: float, obstacle_chance: float, magnet: int) -> float:
    p = prof["collect"] * pow(BASE_SPEED / v, 0.35) * (1.0 - 0.5 * obstacle_chance)
    if magnet_r(magnet) + PICKUP_R >= LANE_PITCH:
        p += (1.0 - p) * 0.65
    else:
        p += (1.0 - p) * 0.03 * magnet
    return max(0.0, min(0.98, p))


def pick_w(r: int, r2: float, r3: float) -> float:
    return 1.0 if r <= 1 else (r2 if r == 2 else r3)


def pick(rng, pool, rar, cfg, boosts: dict) -> str:
    r2, r3 = float(cfg["rare2_mult"]), float(cfg["rare3_mult"])
    ws = [pick_w(rar[i], r2, r3) * boosts.get(pool[i], 1.0) for i in range(len(pool))]
    roll = rng.random() * sum(ws)
    for i, w in enumerate(ws):
        roll -= w
        if roll < 0:
            return pool[i]
    return pool[-1]


def share(pool, rar, cfg, bk) -> float:
    if not bk:
        return 0.0
    r2, r3 = float(cfg["rare2_mult"]), float(cfg["rare3_mult"])
    total = part = 0.0
    for i in range(len(pool)):
        w = pick_w(rar[i], r2, r3)
        total += w
        if pool[i] == bk:
            part += w
    return 0.0 if total <= 0 else part / total


def row_gap(rng, cfg, v) -> float:
    rate = float(cfg["spawn_chance"]) * float(cfg["obstacle_chance"]) / max(float(cfg["spawn_interval"]), 0.1) * float(cfg["orm"])
    base = 1.0 / max(rate, 0.01)
    return max(base * rng.uniform(0.6, 1.4), max(MIN_ROW_GAP_SEC, MIN_ROW_GAP_PX / max(v, 1.0)))


def sim_run(rng, prof, level, endless, up, pool, rar, opt, weekly_type, basket=None, weather="", fest=None,
            xrng=None):
    """basket: [(type, bonus)] or None (one slot: the epic type, LOADOUT_SEED_BONUS). weather: "", "sun",
    "rain", "breeze" (opt["weather"] holds the numbers). fest: festival dict or None. xrng: separate random
    stream for build 25 extras, so the base run keeps the same random numbers (common random numbers)."""
    cfg = endless_at(0.0) if endless else D["levels"][level]
    duration = ENDLESS_CAP_SEC if endless else float(cfg["duration_sec"])
    tier = 0
    t = 0.0
    next_bush = BUSH_FIRST_AFTER
    recent = deque()
    coins = 0
    seeds = {}
    failed = False
    end_t = duration
    twin_p = TWIN_STEP * up["twin"]
    magnet = up["magnet"]
    stream = float(cfg["orm"]) > 1.0
    next_obs = row_gap(rng, cfg, speed(cfg, 0.0)) if stream else math.inf
    if basket is None:
        bk = ""
        for i in range(len(pool)):
            if rar[i] >= 3:
                bk = pool[i]
                break
        basket = [(bk, LOADOUT_SEED_BONUS)] if bk else []
    boosts = {}
    for bt_, bb_ in basket:
        boosts[bt_] = boosts.get(bt_, 1.0) * (1.0 + bb_)

    def bshare(c):
        return sum(bb_ * share(pool, rar, c, bt_) for bt_, bb_ in basket)

    wx = opt.get("weather") or {}
    if weather == "rain":
        for i in range(len(pool)):
            if rar[i] >= 2:
                boosts[pool[i]] = boosts.get(pool[i], 1.0) * float(wx.get("rain_rare", 1.0))
    bush_gap = BUSH_GAP
    if weather == "breeze":
        m = float(wx.get("breeze_bush", 1.0))
        bush_gap = (BUSH_GAP[0] * m, BUSH_GAP[1] * m)
    petals = 0
    if weekly_type and opt.get("weekly"):
        boosts[weekly_type] = boosts.get(weekly_type, 1.0) * float(opt["weekly"])
    golden_p = float(opt.get("golden", 0.0))
    gold_at = None
    next_gold = math.inf
    gold_win = opt.get("gold_win", (0.4, 0.7))
    gold_first, gold_every = opt.get("gold_endless", (120.0, 120.0))
    if golden_p > 0.0:
        if endless:
            next_gold = gold_first
        elif rng.random() < golden_p:
            gold_at = rng.uniform(gold_win[0], gold_win[1]) * duration
    gold_type = ""
    for want in (3, 2, 1):
        cands = [pool[i] for i in range(len(pool)) if rar[i] == want]
        if cands:
            gold_type = cands[-1]
            break
    combo_on = bool(opt.get("combo"))
    chain = 0
    stats = {"bush": 0, "gold_seen": 0, "gold_taken": 0, "combo_max": 0, "bush_coins": 0}
    while True:
        if endless and int(t / ENDLESS_TIER_SEC) != tier:
            tier = int(t / ENDLESS_TIER_SEC)
            cfg = endless_at(t)
        t += float(cfg["spawn_interval"])
        v = speed(cfg, t)
        arrive = t + TRAVEL_PX / v
        if arrive >= duration:
            break
        while stream and next_obs <= t:
            ov = speed(cfg, next_obs)
            o_arrive = next_obs + TRAVEL_PX / ov
            next_obs += row_gap(rng, cfg, ov)
            if o_arrive >= duration:
                continue
            opair = rng.random() < float(cfg["pair_chance"])
            while recent and recent[0] < o_arrive - CLUTTER_SEC:
                recent.popleft()
            oh = prof["hazard"] * pow(ov / BASE_SPEED, 2.0) * (PAIR_HAZARD if opair else 1.0) * (1.0 + CLUTTER * len(recent))
            recent.append(o_arrive)
            if rng.random() < oh:
                failed = True
                end_t = o_arrive
                break
        if failed:
            break
        while next_bush <= t:
            bush_t = next_bush
            b_arrive = next_bush + TRAVEL_PX / v
            next_bush += rng.uniform(*bush_gap)
            if b_arrive >= duration:
                continue
            golden = False
            if golden_p > 0.0:
                if endless and bush_t >= next_gold:
                    golden = True
                    while next_gold <= bush_t:
                        next_gold += gold_every
                elif gold_at is not None and bush_t >= gold_at:
                    golden = True
                    gold_at = None
            if golden:
                stats["gold_seen"] += 1
            stats["bush"] += 1
            if rng.random() >= prof["collect"] * 0.85:
                chain = 0
                continue
            chain += 1
            stats["combo_max"] = max(stats["combo_max"], chain)
            if fest:
                petals += int(fest["gold"]) if golden else int(fest["bush"])
            mult = 1.0
            if combo_on and chain >= 2:
                mult = 1.5 if chain == 2 else float(opt.get("combo_top", 2.0))
            if golden:
                stats["gold_taken"] += 1
                c = int(math.ceil(5 * mult))
                coins += c
                stats["bush_coins"] += c
                seeds[gold_type] = seeds.get(gold_type, 0) + 1
                continue
            sc = (1.0 - BUSH_COIN_WEIGHT) * (1.0 + bshare(cfg))
            roll, amount_roll = rng.random(), rng.random()
            if roll < 1.0 - sc:
                n = BUSH_COINS[0] + min(int(amount_roll * (BUSH_COINS[1] - BUSH_COINS[0] + 1)), BUSH_COINS[1] - BUSH_COINS[0])
                c = int(math.ceil(n * mult))
                coins += c
                stats["bush_coins"] += c
            else:
                n = BUSH_SEEDS[0] + min(int(amount_roll * (BUSH_SEEDS[1] - BUSH_SEEDS[0] + 1)), BUSH_SEEDS[1] - BUSH_SEEDS[0])
                bt = pick(rng, pool, rar, cfg, boosts)
                seeds[bt] = seeds.get(bt, 0) + n
        if rng.random() > float(cfg["spawn_chance"]):
            continue
        if rng.random() < float(cfg["obstacle_chance"]):
            continue
        p = collect_p(prof, v, float(cfg["obstacle_chance"]), magnet)
        seed_chance = float(cfg["pickup_seed_chance"]) * (1.0 + bshare(cfg))
        if rng.random() < min(seed_chance, 0.85):
            if rng.random() < p:
                st = pick(rng, pool, rar, cfg, boosts)
                seeds[st] = seeds.get(st, 0) + (2 if rng.random() < twin_p else 1)
        elif rng.random() < p:
            coins += 1
        if fest and xrng is not None and xrng.random() < float(fest["petal_p"]) and xrng.random() < p:
            petals += 1
    if weather == "sun":
        coins = int(math.ceil(coins * float(wx.get("sun_coin", 1.0))))
    return {"elapsed": end_t, "failed": failed, "coins": coins, "seeds": seeds, "stats": stats, "petals": petals}


def final_loot(res, endless, loot_lvl):
    m = MULTIPLIER_VALUES[max(0, min(loot_lvl, 4))]
    coins = max(res["coins"], rnd(res["coins"] * m))
    half = res["failed"] and not endless
    seeds = {}
    for k, n0 in res["seeds"].items():
        n = max(n0, rnd(n0 * m))
        seeds[k] = int(math.ceil(n * 0.5)) if half else n
    if half:
        coins = int(math.ceil(coins * 0.5))
    return coins, seeds


# --- journey ---

class Journey:
    def __init__(self, prof, opt, day_min, rng, max_runs, xrng=None):
        self.prof, self.opt, self.day_min, self.rng, self.max_runs = prof, opt, day_min, rng, max_runs
        self.xrng = xrng if xrng is not None else random.Random(12345)
        self.fest = opt.get("festival")
        self.fest_offset = self.xrng.randrange(int(self.fest["period"])) if self.fest else 0
        self.garland = {}               # festival index -> {"start", "petals", "step", "done_day"}
        self.weather_n = {}
        S = [s for s in D["seasons"] if s["id"] != "ember_fen" or opt.get("ember")]
        self.S = S
        self.n_free = sum(1 for s in S if not s["paid"])
        self.wallet = 0
        self.earned = 0
        self.bag, self.stash, self.life, self.grown = {}, {}, {}, {}
        self.levels = {s["id"]: 1 for s in S}
        self.claimed = {s["id"]: set() for s in S}
        self.up = {s["id"]: {tr: 0 for tr in TRACKS} for s in S}
        self.unlocked = 1
        self.chain = 0
        self.sec = 0.0
        self.runs = 0
        self.day = 0
        self.ms = {}
        self.flow = {}
        self.daily_earned = []          # coins earned per finished day
        self._earned_at_day_start = 0
        self.field_picks = {}
        self.field_coin_frac = 0.0
        self.field_seed_frac = {}
        self.extras = []                # bought after free content: themes, Sir Pip, Merge Hint, pack 2
        self.looks_old = 0
        self.pack2 = 0
        self.bloomed = {}               # week -> set(season)
        self.stop_at = ""
        self.stats = {"gold_seen": 0, "gold_taken": 0, "bush": 0, "combo_max_sum": 0, "bush_coins": 0, "bloom": 0,
                      "fest_runs": 0, "fest_petals": 0}

    # build 25: festival, basket with two types, weather
    def festival_now(self):
        """(index, start day, day inside) of the running festival, or None."""
        if not self.fest:
            return None
        day = self.sec / 60.0 / self.day_min
        period, length = int(self.fest["period"]), int(self.fest["len"])
        k, pos = divmod(day + self.fest_offset, period)
        if pos >= length:
            return None
        return int(k), day - pos, pos

    def festival_add(self, petals, now):
        """now: festival_now() taken when the run started."""
        if now is None:
            return
        k, start, pos = now
        g = self.garland.setdefault(k, {"start": start, "petals": 0, "step": 0, "done_day": None})
        self.stats["fest_runs"] += 1
        self.stats["fest_petals"] += petals
        g["petals"] += petals
        steps = self.fest["steps"]
        si = self.pick_play_season()
        s = self.S[si]
        while g["step"] < len(steps) and g["petals"] >= steps[g["step"]][0]:
            _, coins, rare_n, epic_n = steps[g["step"]]
            g["step"] += 1
            if coins:
                self.earn("festival", coins)
            if rare_n:
                t = s["slots"][0]
                self.bag[t] = self.bag.get(t, 0) + rare_n
            if epic_n:
                self.bag[s["star3"]] = self.bag.get(s["star3"], 0) + epic_n
            if g["step"] == len(steps):
                g["done_day"] = pos

    def festival_report(self):
        """Festivals the player saw from the first day to the last (not cut by the journey start or end)."""
        out = []
        days = self.sec / 60.0 / self.day_min
        length = int(self.fest["len"]) if self.fest else 0
        for k, g in sorted(self.garland.items()):
            if g["start"] >= 0 and days >= g["start"] + length:
                out.append({"petals": g["petals"], "step": g["step"], "done_day": g["done_day"]})
        return out

    def basket_for(self, si):
        b2 = self.opt.get("basket2")
        if not b2 or self.unlocked < int(b2["unlock"]):
            return None
        types, rar = self.pool(si)
        epic = [t for t, r in zip(types, rar) if r >= 3]
        need = self.need()
        rare = sorted([t for t, r in zip(types, rar) if r == 2], key=lambda t: -need.get(t, 0))
        slots = (epic[:1] + rare)[:2]
        return [(t, float(b2["per"])) for t in slots]

    def roll_weather(self):
        w = self.opt.get("weather")
        if not w:
            return ""
        r = self.xrng.random()
        for name in ("sun", "rain", "breeze"):
            r -= float(w.get(name, 0.0))
            if r < 0:
                self.weather_n[name] = self.weather_n.get(name, 0) + 1
                return name
        return ""

    # helpers
    def mark(self, key):
        if key not in self.ms:
            self.ms[key] = {"runs": self.runs, "min": self.sec / 60.0}

    def earn(self, src, n):
        self.wallet += n
        self.earned += n
        self.flow[src] = self.flow.get(src, 0) + n

    def rarity(self, t):
        return D["rarity"].get(t, 1)

    def pool(self, si):
        s = self.S[si]
        if si != 0:
            return s["types"], s["rar"]
        types = CHAIN[: min(self.chain + 1, len(CHAIN))]
        return types, [self.rarity(t) for t in types]

    def path_done(self, sid):
        return self.levels[sid] > LEVELS

    def cheapest_track(self, sid):
        best, best_lvl = "", 999
        for tr in TRACKS:
            lvl = self.up[sid][tr]
            if lvl < UP_LEVELS and lvl < best_lvl:
                best, best_lvl = tr, lvl
        return best

    def free_done(self):
        for s in self.S[: self.n_free]:
            if not self.path_done(s["id"]) or self.cheapest_track(s["id"]):
                return False
        return self.unlocked >= self.n_free and self.looks_old >= len(OLD_LOOKS)

    def weekly_type(self, si):
        if not self.opt.get("weekly") and not self.opt.get("bloom"):
            return ""
        types, rar = self.pool(si)
        cands = [t for t, r in zip(types, rar) if r >= 2]
        if not cands:
            return ""
        week = self.day // 7
        return cands[(week + self.S[si]["order"]) % len(cands)]

    def pick_play_season(self):
        top = self.unlocked - 1
        nxt_locked = self.unlocked < len(self.S)
        if not self.path_done(self.S[top]["id"]):
            return top
        # Free phase: while the next free season is locked, grind the top one.
        if self.unlocked < self.n_free:
            return top
        best, best_left = top, 0
        for i in range(self.unlocked):
            left = sum(UP_LEVELS - self.up[self.S[i]["id"]][tr] for tr in TRACKS)
            if left > best_left:
                best_left, best = left, i
        if best_left == 0:
            for i in range(self.unlocked):
                if not self.path_done(self.S[i]["id"]):
                    return i
        return best

    def advance_chain(self):
        while self.chain < len(CHAIN) - 1:
            cur = CHAIN[self.chain]
            if self.life.get(cur, 0) < CHAIN_NEED[self.chain]:
                break
            self.chain += 1

    # day / field
    def daily(self):
        day = int(self.sec / 60.0 / self.day_min)
        while self.day < day:
            self.daily_earned.append(self.earned - self._earned_at_day_start)
            self._earned_at_day_start = self.earned
            self.day += 1
            gift_c, gift_s = DAILY_CHEST_COINS, DAILY_CHEST_SEEDS
            if self.opt.get("b23"):
                # Build 23 (other branches): G2 7-day streak replaces the flat chest, G1 daily goals
                # (3 x 20 + bonus 40 coins and 3 seeds, share = how much of it the player does),
                # G4 Pip's small gift (20 coins + 1 seed). Upper bound: the player comes every day.
                k = (self.day - 1) % 7
                gift_c, gift_s = B23_STREAK_COINS[k], B23_STREAK_SEEDS[k]
                share = float(self.opt.get("goals_share", 1.0))
                self.earn("dnevni zadaci (G1)", round(100 * share))
                self.earn("Pipov poklon (G4)", 20)
                gift_s += round(3 * share) + 1
            self.earn("dnevni poklon", gift_c)
            self.earn("arena combo", ARENA_COMBO_PER_DAY)
            self.field_picks = {}
            self.field_harvest(FIELD_PICK_SHARE)
            t = CHAIN[self.rng.randrange(self.chain + 1)]
            self.bag[t] = self.bag.get(t, 0) + gift_s

    def field_harvest(self, per_spot):
        si = self.pick_play_season()
        s = self.S[si]
        miss = 1.0 - FIELD_SEED_CHANCE
        picks_now = 0.0
        for i, ti in enumerate(s["spots"]):
            t = s["types"][min(max(ti, 0), len(s["types"]) - 1)]
            if t not in self.grown:
                continue
            picks_now += per_spot
            self.field_coin_frac += per_spot * FIELD_COINS[self.rarity(t)]
            key = (s["id"], i)
            before = self.field_picks.get(key, 0.0)
            self.field_picks[key] = before + per_spot
            self.field_seed_frac[t] = self.field_seed_frac.get(t, 0.0) + pow(miss, before) - pow(miss, before + per_spot)
        c = int(math.floor(self.field_coin_frac))
        if c > 0:
            self.field_coin_frac -= c
            self.earn("berba polja", c)
        seeds = 0
        for t in list(self.field_seed_frac):
            n = int(math.floor(self.field_seed_frac[t]))
            if n > 0:
                self.field_seed_frac[t] -= n
                self.bag[t] = self.bag.get(t, 0) + n
                seeds += n
        self.sec += FIELD_SEC_PER_PICK * picks_now + MERGE_SEC_PER_SEED * seeds

    # flowers
    def need(self):
        """Flowers the player still needs, by type (upgrades of every unlocked season + next free unlock)."""
        need = {}
        for i in range(self.unlocked):
            s = self.S[i]
            for tr in TRACKS:
                for lvl in range(self.up[s["id"]][tr], UP_LEVELS):
                    t = s["slots"][min(UP_FLOWER_SLOT[lvl], len(s["slots"]) - 1)]
                    need[t] = need.get(t, 0) + UP_FLOWER_COSTS[lvl]
        if self.unlocked < self.n_free:
            prev = self.S[self.unlocked - 1]
            need[prev["star3"]] = need.get(prev["star3"], 0) + self.S[self.unlocked]["t3"]
        return need

    def merge_and_sell(self, seeds_n):
        self.sec += MERGE_SEC_PER_SEED * seeds_n
        week = self.day // 7
        bloomed = self.bloomed.setdefault(week, set())
        weekly = {}
        if self.opt.get("bloom"):
            for i in range(self.unlocked):
                wt = self.weekly_type(i)
                if wt:
                    weekly[wt] = i
        for k in list(self.bag):
            groups = self.bag[k] // 4
            if groups <= 0:
                continue
            self.bag[k] -= groups * 4
            self.stash[k] = self.stash.get(k, 0) + groups
            if k not in self.grown:
                self.grown[k] = True
            once_done = bool(self.opt.get("bloom_once")) and len(bloomed) > 0
            if k in weekly and weekly[k] not in bloomed and not once_done:
                bloomed.add(weekly[k])
                self.stats["bloom"] += 1
                self.earn("weekly bloom", int(self.opt["bloom"]))
        need = self.need()
        for k in list(self.stash):
            have = self.stash[k]
            keep = max(1, need.get(k, 0))
            if have > keep:
                self.stash[k] = keep
                self.earn("prodaja cvijeća", (have - keep) * CRYSTAL_EXCHANGE[self.rarity(k)])

    def claim(self):
        for i in range(self.unlocked):
            s = self.S[i]
            for n, (fl, co, slot) in REWARDS.items():
                if self.levels[s["id"]] > n and n not in self.claimed[s["id"]]:
                    self.claimed[s["id"]].add(n)
                    t = s["slots"][min(slot, len(s["slots"]) - 1)]
                    self.stash[t] = self.stash.get(t, 0) + fl
                    if fl > 0:
                        self.grown[t] = True
                    self.earn("Level Path", co)

    def sequence(self):
        """What the player buys with coins once the free seasons are open, upgraded and the old looks
        are bought. themes_first: 3 paid themes (each opens its own path and upgrades), Sir Pip,
        Merge Hint, then pack 2. pack2_first: pack 2 before the themes."""
        themes = [("theme", s["id"], s["coins"]) for s in self.S if s["paid"]]
        rest = [("item", "Sir Pip", SIR_PIP), ("item", "Merge Hint", MERGE_HINT)]
        pack = [("pack2", "paket 2 #%d" % (j + 1), c) for j, c in enumerate(PACK2)]
        p3 = [("pack3", "paket 3 #%d" % (j + 1), c) for j, c in enumerate(PACK3)] if self.opt.get("pack3") else []
        more = [("item", name, cost) for name, cost in self.opt.get("extra_items", [])]
        if self.opt.get("order") == "pack2_first":
            return pack + p3 + more + themes + rest
        return themes + rest + pack + p3 + more

    def shop(self):
        bought = True
        while bought:
            bought = False
            nxt = self.unlocked
            if nxt < self.n_free:
                ns = self.S[nxt]
                top = self.S[nxt - 1]
                if self.wallet >= ns["coins"] and self.stash.get(top["star3"], 0) >= ns["t3"]:
                    self.wallet -= ns["coins"]
                    self.stash[top["star3"]] = self.stash.get(top["star3"], 0) - ns["t3"]
                    self.unlocked += 1
                    self.mark("%s otključan" % ns["id"])
                    bought = True
                    continue
            for i in range(self.unlocked - 1, -1, -1):
                s = self.S[i]
                tr = self.cheapest_track(s["id"])
                if not tr:
                    continue
                lvl = self.up[s["id"]][tr]
                cc = UP_COIN_COST[lvl]
                t = s["slots"][min(UP_FLOWER_SLOT[lvl], len(s["slots"]) - 1)]
                cf = UP_FLOWER_COSTS[lvl]
                if self.wallet >= cc and self.stash.get(t, 0) >= cf:
                    self.wallet -= cc
                    self.stash[t] -= cf
                    self.up[s["id"]][tr] = lvl + 1
                    if not self.cheapest_track(s["id"]):
                        self.mark("%s nadogradnje max" % s["id"])
                    bought = True
                    break
            if bought:
                continue
            # Old looks (cheapest first) during the free phase, like the "boost" policy.
            if self.looks_old < len(OLD_LOOKS) and self.wallet >= OLD_LOOKS[self.looks_old]:
                self.wallet -= OLD_LOOKS[self.looks_old]
                self.looks_old += 1
                if self.looks_old == len(OLD_LOOKS):
                    self.mark("stari izgledi kupljeni")
                bought = True
                continue
            ready = self.unlocked >= self.n_free and self.looks_old >= len(OLD_LOOKS) \
                and all(not self.cheapest_track(self.S[i]["id"]) for i in range(self.unlocked))
            seq = self.sequence()
            idx = len(self.extras)
            if ready and idx < len(seq) and self.wallet >= seq[idx][2]:
                kind, name, cost = seq[idx]
                self.wallet -= cost
                self.extras.append(name)
                if kind == "theme":
                    self.unlocked += 1
                    self.mark("%s otključan" % name)
                    if self.unlocked == len(self.S):
                        self.mark("teme kupljene")
                else:
                    self.mark(name)
                    if name == "Merge Hint":
                        self.mark("Sir Pip i Merge Hint")
                    for pk, label in (("pack2", "paket 2"), ("pack3", "paket 3")):
                        if kind == pk and all(x[1] in self.extras for x in seq if x[0] == pk):
                            self.mark("%s kompletan" % label)
                for pk, label in (("pack2", "paket 2"), ("pack3", "paket 3")):
                    if kind == pk and not any(x[0] == pk for x in seq[:idx]):
                        self.mark("%s počeo" % label)
                if len(self.extras) == len(seq):
                    self.mark("sve kupljeno")
                bought = True

    def done(self):
        if self.stop_at and self.stop_at in self.ms:
            return True
        return "sve kupljeno" in self.ms

    def run(self):
        while self.runs < self.max_runs:
            si = self.pick_play_season()
            s = self.S[si]
            lv = self.levels[s["id"]]
            endless = lv > LEVELS
            types, rar = self.pool(si)
            fnow = self.festival_now()
            res = sim_run(self.rng, self.prof, min(lv, LEVELS), endless, self.up[s["id"]], types, rar, self.opt,
                          self.weekly_type(si), basket=self.basket_for(si), weather=self.roll_weather(),
                          fest=self.fest if fnow is not None else None, xrng=self.xrng)
            self.festival_add(res["petals"], fnow)
            for k in ("gold_seen", "gold_taken", "bush", "bush_coins"):
                self.stats[k] += res["stats"][k]
            self.stats["combo_max_sum"] += res["stats"]["combo_max"]
            coins, seeds = final_loot(res, endless, self.up[s["id"]]["loot"])
            self.runs += 1
            self.sec += res["elapsed"] + RUN_OVERHEAD_SEC
            self.earn("run", coins)
            seeds_n = 0
            for k, n in seeds.items():
                self.bag[k] = self.bag.get(k, 0) + n
                seeds_n += n
            if si == 0:
                for k, n in res["seeds"].items():
                    self.life[k] = self.life.get(k, 0) + n
            self.advance_chain()
            if self.chain == len(CHAIN) - 1:
                self.mark("pumpkin u igri")
            if not res["failed"] and not endless:
                self.levels[s["id"]] = lv + 1
                if lv == LEVELS:
                    self.mark("%s put pređen" % s["id"])
                    if all(self.path_done(x["id"]) for x in self.S[: self.n_free]):
                        self.mark("sve besplatne sezone pređene")
            self.daily()
            counts = (res["elapsed"] >= FIELD_ENDLESS_MIN_SEC) if endless else (not res["failed"])
            if counts:
                self.field_harvest(FIELD_PICK_SHARE / FIELD_READY)
            self.merge_and_sell(seeds_n)
            self.claim()
            for x in self.S:
                if all(t in self.grown for t in x["types"]):
                    self.mark("%s polje puno" % x["id"])
            self.shop()
            if self.free_done():
                self.mark("kraj besplatnog sadržaja")
            if self.done():
                break
        return {
            "ms": {k: v["min"] / self.day_min for k, v in self.ms.items()},
            "runs": self.runs, "days": self.sec / 60.0 / self.day_min,
            "daily": self.daily_earned, "flow": self.flow, "stats": self.stats,
            "free_done_day": self.ms.get("kraj besplatnog sadržaja", {}).get("min", math.inf) / self.day_min,
            "fest": self.festival_report(), "weather": self.weather_n,
        }


def one(args):
    global D, D_BASE, D_ASSIST
    prof_name, variant, day_min, seed, max_runs = args[:5]
    stop_at = args[5] if len(args) > 5 else ""
    if D_BASE is None:
        D_BASE = load_data()
    opt = VARIANTS[variant]
    if opt.get("assist"):
        if D_ASSIST is None:
            D_ASSIST = with_assist(D_BASE)
        D = D_ASSIST
    else:
        D = D_BASE
    rng = random.Random(seed)
    xrng = random.Random(seed * 7919 + 17)   # build 25 extras; the base stream stays the same per seed
    j = Journey(PROFILES[prof_name], opt, day_min, rng, max_runs, xrng)
    j.stop_at = stop_at
    out = j.run()
    out.update({"profile": prof_name, "variant": variant, "day_min": day_min, "seed": seed})
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--reps", type=int, default=12)
    ap.add_argument("--day-min", default="25")
    ap.add_argument("--profiles", default="casual,average,skilled")
    ap.add_argument("--variants", default="base,gold,combo,goldcombo,weekly,all")
    ap.add_argument("--max-runs", type=int, default=9000)
    ap.add_argument("--workers", type=int, default=3)
    ap.add_argument("--stop-at", default="", help="end each journey at this milestone, e.g. 'amber_canopy otključan'")
    ap.add_argument("--seed0", type=int, default=1000)
    ap.add_argument("--out", default="")
    a = ap.parse_args()
    jobs = []
    for dm in [float(x) for x in a.day_min.split(",")]:
        for p in a.profiles.split(","):
            for v in a.variants.split(","):
                for r in range(a.reps):
                    # Same seeds across variants (common random numbers) so differences are the change, not noise.
                    jobs.append((p, v, dm, a.seed0 + r, a.max_runs, a.stop_at))
    with Pool(a.workers) as pool:
        res = pool.map(one, jobs, chunksize=1)
    if a.out:
        with open(a.out, "w", encoding="utf-8") as f:
            json.dump(res, f)
    print("b24_economy_sim OK: %d journeys" % len(res))


if __name__ == "__main__":
    main()
