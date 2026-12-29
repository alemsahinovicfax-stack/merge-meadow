"""Palettes read live from the game data, so the art follows the game.

* seasons: game/data/seasons/seasons.json (names, rosters)
* season colors: game/data/seasons/seasons_kit.json (kits.<id>.palette)
* flower colors: extracted from game/assets/sprites/flowers/<id>_t2/_t3.svg
  (colors shared by t2 and t3 = foliage; the rest = petals, by drawn area)
* Pip skins: game/data/pip/skins.json (tokens)
* cosmetics (titles, tints): game/data/cosmetics/cosmetics.json
"""
from __future__ import annotations

import colorsys
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))


def _find_repo():
    d = HERE
    for _ in range(8):
        if os.path.isdir(os.path.join(d, "game", "data")):
            return d
        d = os.path.dirname(d)
    raise RuntimeError("repo root not found")


REPO = _find_repo()
ART = os.path.dirname(HERE)  # design/ui-redesign/art


def _json(rel):
    with open(os.path.join(REPO, rel), encoding="utf-8") as f:
        return json.load(f)


_SEASONS = _json("game/data/seasons/seasons.json")["seasons"]
_KIT = _json("game/data/seasons/seasons_kit.json")["kits"]

SEASON_IDS = ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
              "moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"]
SEASON = {s["id"]: s for s in _SEASONS}
KIT = {k: v["palette"] for k, v in _KIT.items()}
NIGHT = {"lantern_meadow", "moonlit_warren", "starfall_glade", "ember_fen"}


# ---------------------------------------------------------------- flowers

def _rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def _areas(path):
    s = open(path, encoding="utf-8").read()
    s = re.sub(r"<metadata>.*?</metadata>", "", s, flags=re.S)
    acc = {}
    for m in re.finditer(r"<(path|ellipse|circle|rect)([^>]*)>", s):
        a = m.group(2)
        f = re.search(r'fill="#([0-9A-Fa-f]{6})"', a)
        if not f:
            continue
        col = "#" + f.group(1).upper()
        st = re.search(r'stroke="#([0-9A-Fa-f]{6})"', a)
        if st and "#" + st.group(1).upper() == col:
            continue  # sticker underlay
        if m.group(1) == "path":
            dm = re.search(r' d="([^"]*)"', a)
            nums = [float(x) for x in re.findall(r"-?\d+\.?\d*", dm.group(1))] if dm else []
            if len(nums) < 4:
                continue
            xs, ys = nums[0::2], nums[1::2]
            area = (max(xs) - min(xs)) * (max(ys) - min(ys))
        else:
            rs = [float(x) for x in re.findall(r'\br[xy]?="([\d.]+)"', a)]
            area = (sum(rs) / max(1, len(rs))) ** 2 * 3.1 if rs else 50
        acc[col] = acc.get(col, 0.0) + area
    return acc


def _sorted(acc, skip):
    return [c for c, _ in sorted(acc.items(), key=lambda kv: -kv[1]) if c not in skip]


def _is_white(c):
    r, g, b = _rgb(c)
    return min(r, g, b) > 0.93


SHAPES = [  # keyword -> glyph used by flora.py
    ("grass", "spike"), ("rush", "spike"), ("sprig", "spike"), ("copper_leaf", "leafy"),
    ("clover", "clover"), ("moss", "puff"), ("wisteria", "wisteria"), ("lantern", "lantern"),
    ("pumpkin", "pumpkin"), ("tulip", "cup"), ("crocus", "cup"), ("iris", "cup"),
    ("snowdrop", "bell"), ("harebell", "bell"), ("lily", "lily"), ("lotus", "lotus"),
    ("orchid", "lily"), ("daisy", "daisy"), ("sunburst", "daisy"), ("aster", "daisy"),
    ("sunflower", "sunflower"), ("rose", "rose"), ("peony", "rose"), ("camellia", "rose"),
    ("dahlia", "daisy"), ("hibiscus", "round5"), ("mallow", "round5"), ("magnolia", "lotus"),
    ("crown", "crown"), ("nova", "star"), ("jasmine", "star"), ("anemone", "round5"),
    ("thrift", "puff"), ("primrose", "round5"), ("violet", "round5"), ("buttercup", "round5"),
    ("aconite", "round5"), ("nightshade", "star"), ("oak_bloom", "puff"), ("waterlily", "lotus"),
    ("bloom", "round5"),
]


def shape_for(fid):
    for k, sh in SHAPES:
        if k in fid:
            return sh
    return "round5"


def _flower(fid, season, rarity, name):
    base = os.path.join(REPO, "game", "assets", "sprites", "flowers")
    a2 = _areas(os.path.join(base, f"{fid}_t2.svg"))
    a3 = _areas(os.path.join(base, f"{fid}_t3.svg"))
    foliage = set(a2) & set(a3)
    p2 = _sorted(a2, foliage)
    p3 = _sorted(a3, foliage)

    def greenish(c):
        h, l, s = colorsys.rgb_to_hls(*_rgb(c))
        return 0.14 <= h <= 0.56 and l < 0.9

    leafs = _sorted({c: a2[c] for c in foliage if greenish(c)}, set())
    if not leafs:
        leafs = ["#6E9F7A", "#A9D3B4"]
    # petal = biggest non-white if the flower is not basically white
    petal = p2[0] if p2 else "#FFCCD5"
    rest = [c for c in p2[1:]]
    petal2 = rest[0] if rest else petal
    accent = rest[1] if len(rest) > 1 else petal2
    # center: the most saturated small color (yellow/orange eye) if any
    sat = sorted(p2[1:], key=lambda c: -colorsys.rgb_to_hls(*_rgb(c))[2]) if len(p2) > 1 else [petal]
    center = sat[0]
    crystal = p3[0] if p3 else petal
    crystal2 = p3[1] if len(p3) > 1 else crystal
    leaf = leafs[0] if leafs else "#72C266"
    leaf_lt = leafs[1] if len(leafs) > 1 else leaf
    # make sure leaf is the darker one
    if sum(_rgb(leaf)) > sum(_rgb(leaf_lt)):
        leaf, leaf_lt = leaf_lt, leaf
    return {"id": fid, "name": name, "season": season, "rarity": rarity, "shape": shape_for(fid),
            "petal": petal, "petal2": petal2, "accent": accent, "center": center,
            "crystal": crystal, "crystal2": crystal2, "leaf": leaf, "leaf_lt": leaf_lt,
            "out": KIT[season].get("flower_out", "#3D2B3D")}


FLOWERS = {}
for sid in SEASON_IDS:
    for r in SEASON[sid]["roster"]:
        FLOWERS[r["id"]] = _flower(r["id"], sid, r["rarity"], r["display_name"])


def season_flowers(sid):
    return [FLOWERS[r["id"]] for r in SEASON[sid]["roster"]]


# ---------------------------------------------------------------- skins / cosmetics

_SKINS = _json("game/data/pip/skins.json")
SKIN_TOKENS = {}
for _s in (_SKINS["skins"] if isinstance(_SKINS, dict) and "skins" in _SKINS else _SKINS):
    if isinstance(_s, dict) and "key" in _s:
        SKIN_TOKENS[_s["key"]] = _s["tokens"]

COSMETICS = {it["id"]: it for it in _json("game/data/cosmetics/cosmetics.json")["items"]}
TINTS = {k: v["look"]["tint"] for k, v in COSMETICS.items() if v["slot"] == "meadow_bg"}


def dump(path):
    """Write the extracted palettes so mockups / Godot can reuse them."""
    data = {
        "_note": "Generated by design/ui-redesign/art/_tools/palettes.py from the game data. "
                 "flowers: petal/petal2/accent/center from the T2 sprite, crystal/crystal2 from T3, "
                 "leaf/leaf_lt = foliage shared by T2 and T3.",
        "seasons": {sid: {"name": SEASON[sid]["display_name"], "kit": KIT[sid],
                          "night": sid in NIGHT,
                          "flowers": [f["id"] for f in season_flowers(sid)]} for sid in SEASON_IDS},
        "flowers": FLOWERS,
        "skins": SKIN_TOKENS,
        "meadow_tints": TINTS,
    }
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    for fid, f in FLOWERS.items():
        print(f"{fid:22s} {f['shape']:9s} petal {f['petal']} {f['petal2']} c {f['center']} "
              f"cr {f['crystal']} leaf {f['leaf']}")
    print(list(SKIN_TOKENS))
    print(TINTS)
