"""Builds js/game-data.js for the Shop · Boosters / Support mockup.

Reads the real game data (Muncher + Pip rigs and animations, Pip skins, flower crop table)
and the SVG art from game/assets, strips the c2pa <metadata> blocks and writes one JS file
the prototype can load from file:// (no fetch needed).

Run from anywhere:  python design/ui-redesign/shop-boosters/tools/build_data.py
"""
from __future__ import annotations

import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT_DIR = HERE.parent
REPO = OUT_DIR.parents[2]
GAME = REPO / "game"
ASSETS = GAME / "assets"

FLOWERS = ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin",
           "frost_snowdrop", "ice_crocus", "crystal_peony", "midnight_lotus"]
RARITY = {"clover": 1, "daisy": 1, "buttercup": 1, "tulip": 2, "sunflower": 2, "pumpkin": 3,
          "frost_snowdrop": 1, "ice_crocus": 1, "crystal_peony": 3, "midnight_lotus": 3}

ICONS = [
    "ui/chrome/icon_coin.svg", "ui/chrome/icon_seed.svg", "ui/chrome/icon_flower.svg",
    "ui/chrome/icon_settings_light.svg", "ui/chrome/icon_lock.svg", "ui/chrome/icon_lock_ink.svg",
    "ui/chrome/icon_video.svg", "ui/chrome/check_confirm.svg", "ui/chrome/check_ink.svg",
    "ui/chrome/icon_close_light.svg", "ui/chrome/icon_chevron.svg", "ui/chrome/icon_external.svg",
    "ui/chrome/icon_special.svg",
    "ui/chrome/tab_shop.svg", "ui/chrome/tab_journal_light.svg", "ui/chrome/tab_home_light.svg", "ui/chrome/tab_home.svg",
    "ui/chrome/tab_camp_light.svg", "ui/chrome/tab_arena_light.svg",
    "ui/arena/icon_auto_merge.svg", "ui/arena/icon_target.svg", "ui/arena/icon_crystal.svg",
    "ui/arena/icon_check.svg",
    # round 7: Home Boosts, Camp, run preview
    "ui/chrome/tab_camp.svg", "ui/chrome/tab_arena.svg", "ui/chrome/tab_journal.svg",
    "ui/camp/icon_reserved.svg", "ui/camp/icon_mergeable.svg",
]
# Run pickup art (design_handoff_run_pickups = the sources of game/assets/run/pickup_fx_atlas.png)
HANDOFF = REPO / "design_handoff_run_pickups" / "assets"
HANDOFF_SVG = ["fx/fx_x2.svg", "fx/fx_ring_gold.svg", "fx/fx_ring_lav.svg", "fx/fx_ring_peach.svg",
               "pickups/coin.svg", "pickups/coin_edge.svg", "pickups/seed_soil.svg", "pickups/pickup_shadow.svg",
               "pickups/seed_halo_r2.svg", "pickups/seed_halo_r3.svg"]

META_RE = re.compile(r"<metadata>.*?</metadata>", re.S)
C2PA_NS_RE = re.compile(r'\s+xmlns:c2pa="[^"]*"')


def res_to_rel(res: str) -> str:
    return res.replace("res://assets/", "")


def svg_text(rel: str, root: Path = ASSETS) -> str:
    raw = (root / rel).read_text(encoding="utf-8")
    raw = META_RE.sub("", raw)
    raw = C2PA_NS_RE.sub("", raw)
    raw = re.sub(r"<\?xml[^>]*\?>", "", raw)
    raw = re.sub(r"<!--.*?-->", "", raw, flags=re.S)
    return re.sub(r">\s+<", "><", raw).strip()


def collect_sprite_files(obj, out: set[str]) -> None:
    if isinstance(obj, dict):
        f = obj.get("file")
        if isinstance(f, str) and f.startswith("res://assets/") and f.endswith(".svg"):
            out.add(res_to_rel(f))
        for v in obj.values():
            collect_sprite_files(v, out)
    elif isinstance(obj, list):
        for v in obj:
            collect_sprite_files(v, out)


def load(p: Path):
    return json.loads(p.read_text(encoding="utf-8"))


def crop_table() -> dict[str, list[int]]:
    src = (GAME / "scripts/visual/flower_crop_table.gd").read_text(encoding="utf-8")
    out: dict[str, list[int]] = {}
    for m in re.finditer(r'"res://assets/sprites/flowers/([a-z_]+_t[123])\.svg": \[([0-9, ]+)\]', src):
        out[m.group(1)] = [int(x) for x in m.group(2).split(",")]
    return out


def cropped_flower(name: str, crop: list[int]) -> str:
    text = svg_text(f"sprites/flowers/{name}.svg")
    x, y, w, h, tw, th = crop
    # Textures are imported at 256 px; the SVG viewBox is 256 too (scale 1).
    m = re.search(r'viewBox="([0-9. -]+)"', text)
    vb = [float(v) for v in m.group(1).split()] if m else [0, 0, tw, th]
    sx, sy = vb[2] / tw, vb[3] / th
    nvb = f'{vb[0] + x * sx:g} {vb[1] + y * sy:g} {w * sx:g} {h * sy:g}'
    text = re.sub(r'viewBox="[^"]*"', f'viewBox="{nvb}"', text, count=1)
    text = re.sub(r'(<svg[^>]*?)\swidth="[^"]*"', rf'\1 width="{w}"', text, count=1)
    text = re.sub(r'(<svg[^>]*?)\sheight="[^"]*"', rf'\1 height="{h}"', text, count=1)
    return text


def main() -> None:
    m_rig = load(GAME / "data/muncher/rig.json")
    m_anim = load(GAME / "data/muncher/animations.json")
    p_rig = load(GAME / "data/pip/rig.json")
    p_anim = load(GAME / "data/pip/animations.json")
    p_skins = load(GAME / "data/pip/skins.json")

    files: set[str] = set()
    collect_sprite_files(m_rig, files)
    # Pip: only the views we draw (front, three_q, top = run) + fx frames + the blossom overlays.
    keep_views = {k: v for k, v in p_rig["views"].items() if k in ("front", "three_q", "top")}
    for view in keep_views.values():
        for n in view["nodes"]:
            if n.get("skin"):
                continue
            if n.get("overlay") and n["overlay"] not in ("ov_sprig", "ov_btail"):
                continue
            collect_sprite_files(n, files)
    collect_sprite_files(p_rig.get("fx_frames", {}), files)
    skins = {"classic": p_skins.get("classic"),
             "blossom": next(s for s in p_skins["skins"] if s["key"] == "blossom")}
    collect_sprite_files(skins["blossom"].get("overlays", []), files)
    files.update(ICONS)

    svg = {}
    missing = []
    for rel in sorted(files):
        if (ASSETS / rel).exists():
            svg[rel] = svg_text(rel)
        else:
            missing.append(rel)
    for rel in HANDOFF_SVG:
        svg["run/" + rel.split("/")[-1]] = svg_text(rel, HANDOFF)

    crops = crop_table()
    flowers = {}
    for f in FLOWERS:
        for t in (1, 2, 3):
            key = f"{f}_t{t}"
            if key in crops:
                flowers[key] = cropped_flower(key, crops[key])

    p_rig_small = dict(p_rig)
    p_rig_small["views"] = keep_views
    # Pip animations we use in the Arena preview.
    want = {"arena_idle", "merge_t2", "merge_t3", "muncher_eat", "card_idle", "idle", "greet", "apply",
            "run_gallop", "lane_left", "lane_right", "pickup_coin", "pickup_seed", "pickup_seed_rare", "pickup_twin"}
    p_anim_small = dict(p_anim)
    p_anim_small["list"] = [a for a in p_anim["list"] if a["id"] in want]

    data = {
        "svg": svg,
        "flowers": flowers,
        "rarity": RARITY,
        "rigs": {"muncher": m_rig, "pip": p_rig_small},
        "anims": {"muncher": m_anim, "pip": p_anim_small},
        "pipSkins": skins,
    }
    js = "/* GENERATED by tools/build_data.py from game/ — do not edit. */\nwindow.GAME = " + \
        json.dumps(data, ensure_ascii=False, separators=(",", ":")) + ";\n"
    out = OUT_DIR / "js" / "game-data.js"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(js, encoding="utf-8")
    print(f"wrote {out.relative_to(REPO)}  {len(js) / 1024:.0f} KB  svg={len(svg)} flowers={len(flowers)}")
    if missing:
        print("missing:", missing)


if __name__ == "__main__":
    main()
