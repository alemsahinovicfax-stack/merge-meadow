"""Shop · Looks mockup — podaci iz igre → gen/looks_data.js (window.MM_LOOKS).

Pokreni iz root-a repoa:  python design/ui-redesign/shop-looks/build_data.py

Čita (ništa ne mijenja u game/):
  game/data/seasons/seasons_kit.json            run kit svih 8 sezona + oblici + mjere staze
  game/assets/sprites/seasons/<id>/obstacle_*   prepreke runa (SVG)
  game/assets/pickups/coin.png                  coin u runu
  game/data/cosmetics/cosmetics.json            katalog (paket 2: build 24)
  grana claude/b24-cosmetics-3 (git show):      paket 3 — slot Trail, trail_decor.json, SVG ukrasa
  design/ui-redesign/art/skin_stages/ (ili grana claude/ui-art-0421fe): bine skinova → gen/stage_art.js
  design/ui-redesign/art/season_cards/ + meadow_tint/motifs (ista grana): pejzaži sezona za
      „snimak runa" (lijevi/desni rub oko kadra) i swish promjene trake → gen/season_land.js
"""
from __future__ import annotations

import base64
import json
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
GAME = REPO / "game"
OUT = HERE / "gen" / "looks_data.js"
PACK3 = "claude/b24-cosmetics-3"
ART_BRANCH = "claude/ui-art-0421fe"
ART_DIR = "design/ui-redesign/art/skin_stages"
STAGE_OUT = HERE / "gen" / "stage_art.js"
LAND_OUT = HERE / "gen" / "season_land.js"
LAND_LAYERS = ["sky", "far", "mid", "near", "rim", "fx"]
SEASON_IDS = ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy", "moonlit_warren",
              "coral_tide", "starfall_glade", "ember_fen"]
SKINS = ["classic", "blossom", "sky", "knight", "frost", "lantern", "acorn", "honey", "gardener"]
LAYERS = ["sky", "back", "ground", "side", "front", "fx"]


def read_json(rel: str):
    return json.loads((GAME / rel).read_text(encoding="utf-8"))


def git_show(path: str) -> str:
    return subprocess.run(["git", "show", f"{PACK3}:{path}"], cwd=REPO, capture_output=True,
                          check=True).stdout.decode("utf-8")


def clean_svg(text: str) -> str:
    text = re.sub(r"<\?xml[^>]*>", "", text)
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    return text.strip()


def art_text(rel: str, art_dir: str = ART_DIR) -> str:
    """Art iz radnog stabla (kad je ui-art spojen), inače iz grane ui-art."""
    p = REPO / art_dir / rel
    if p.exists():
        return p.read_text(encoding="utf-8")
    return subprocess.run(["git", "show", f"{ART_BRANCH}:{art_dir}/{rel}"], cwd=REPO, capture_output=True,
                          check=True).stdout.decode("utf-8")


def build_land() -> None:
    """gen/season_land.js: window.MM_SEASON_LAND = {seasons: {id: {sky, far, mid, near, rim, fx, top}}, swish}.
    Slojevi sezone su 1240 × 720 (viewBox -80 0 1240 720: 80 px preklopa za parallax); top = boja vrha neba.
    swish = meadow_tint/motifs/lane_swish.svg (300 × 160, nacrtan za pomak udesno)."""
    seasons = {}
    for sid in SEASON_IDS:
        d = {}
        for layer in LAND_LAYERS:
            d[layer] = clean_svg(art_text(f"{sid}/layers/{layer}.svg", "design/ui-redesign/art/season_cards"))
        m = re.search(r'stop-color="(#[0-9A-Fa-f]{6})"', d["sky"])
        d["top"] = m.group(1) if m else "#DCEBF5"
        seasons[sid] = d
    swish = clean_svg(art_text("motifs/lane_swish.svg", "design/ui-redesign/art/meadow_tint"))
    body = json.dumps({"seasons": seasons, "swish": swish}, ensure_ascii=False, separators=(",", ":"))
    LAND_OUT.write_text("/* GENERISANO: design/ui-redesign/shop-looks/build_data.py iz design/ui-redesign/art/season_cards"
                        " + meadow_tint/motifs (ui-art) — ne mijenjaj ručno */\n"
                        f"window.MM_SEASON_LAND = {body};\n", encoding="utf-8")
    print(f"{LAND_OUT.relative_to(REPO)}  {len(body) / 1024:.0f} KB  · pejzaži {len(seasons)}")


def build_stages() -> None:
    """gen/stage_art.js: window.MM_STAGE_ART[skin] = {sky, back, ground, side, front, fx, top}.
    Slojevi su 1080 × 1080 (viewBox -60 0 1080 1080, Pip stopala na (480, 880)); top = boja vrha neba."""
    out = {}
    for skin in SKINS:
        d = {}
        for layer in LAYERS:
            d[layer] = clean_svg(art_text(f"{skin}/layers/{layer}.svg"))
        m = re.search(r'stop-color="(#[0-9A-Fa-f]{6})"', d["sky"])
        d["top"] = m.group(1) if m else "#DCEBF5"
        out[skin] = d
    body = json.dumps(out, ensure_ascii=False, separators=(",", ":"))
    STAGE_OUT.write_text("/* GENERISANO: design/ui-redesign/shop-looks/build_data.py iz design/ui-redesign/art/skin_stages"
                         " (ui-art) — ne mijenjaj ručno */\n"
                         f"window.MM_STAGE_ART = {body};\n", encoding="utf-8")
    print(f"{STAGE_OUT.relative_to(REPO)}  {len(body) / 1024:.0f} KB  · bine {len(out)}")


def res_rel(res: str) -> str:
    return res.replace("res://", "game/")


def main() -> int:
    kit = read_json("data/seasons/seasons_kit.json")
    seasons = []
    obstacles = {}
    play = ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy", "moonlit_warren",
            "coral_tide", "starfall_glade", "ember_fen"]
    for sid, k in sorted(kit["kits"].items(), key=lambda kv: play.index(kv[0]) if kv[0] in play else 99):
        run = k["run"]
        for ob in run.get("obstacles", []):
            p = GAME / ob["svg"].replace("assets/seasons/", "assets/sprites/seasons/")
            if not p.exists():
                p = GAME / ob["svg"]
            if p.exists():
                obstacles[f"{sid}/{ob['id']}"] = clean_svg(p.read_text(encoding="utf-8"))
        seasons.append({
            "id": sid, "name": k["name"], "order": k.get("order", 0),
            "palette": k.get("palette", {}), "run": run,
            "roster": [r["id"] if isinstance(r, dict) else r for r in k.get("roster", [])],
        })

    # Katalog: paket 3 (grana) sadrži paket 2 + Trail. Ako grana ne postoji, HEAD katalog.
    try:
        catalog = json.loads(git_show("game/data/cosmetics/cosmetics.json"))
        trail = json.loads(git_show("game/data/cosmetics/trail_decor.json"))
        trail_svg = {}
        for did, d in trail["decor"].items():
            for key in ("base", "part"):
                if key in d:
                    trail_svg[d[key]] = clean_svg(git_show(res_rel(d[key])))
        slot_trail = clean_svg(git_show("game/assets/ui/wardrobe/slot_trail.svg"))
    except subprocess.CalledProcessError:
        catalog = read_json("data/cosmetics/cosmetics.json")
        trail, trail_svg, slot_trail = {"decor": {}}, {}, ""

    icons = {}
    for slot in catalog["slots"]:
        res = slot.get("icon", "")
        p = GAME / res.replace("res://", "")
        if p.exists():
            icons[res] = clean_svg(p.read_text(encoding="utf-8"))
    if slot_trail:
        icons["res://assets/ui/wardrobe/slot_trail.svg"] = slot_trail

    coin = base64.b64encode((GAME / "assets/pickups/coin.png").read_bytes()).decode("ascii")

    payload = {
        "seasons": seasons,
        "shapes": kit["shapes"],
        "run_surface": kit["surfaces"]["run"],
        "obstacles": obstacles,
        "catalog": catalog,
        "trail": trail,
        "trail_svg": trail_svg,
        "icons": icons,
        "coin_png": "data:image/png;base64," + coin,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    body = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
    OUT.write_text("/* GENERISANO: design/ui-redesign/shop-looks/build_data.py — ne mijenjaj ručno */\n"
                   f"window.MM_LOOKS = {body};\n", encoding="utf-8")
    print(f"{OUT.relative_to(REPO)}  {len(body) / 1024:.0f} KB  · sezone {len(seasons)} · prepreke {len(obstacles)}"
          f" · stavke {len(catalog['items'])} · ukrasi {len(trail['decor'])}")
    build_stages()
    build_land()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
