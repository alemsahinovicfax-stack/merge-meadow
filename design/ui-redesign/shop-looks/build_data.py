"""Shop · Looks mockup — podaci iz igre → gen/looks_data.js (window.MM_LOOKS).

Pokreni iz root-a repoa:  python design/ui-redesign/shop-looks/build_data.py

Čita (ništa ne mijenja u game/):
  game/data/seasons/seasons_kit.json            run kit svih 8 sezona + oblici + mjere staze
  game/assets/sprites/seasons/<id>/obstacle_*   prepreke runa (SVG)
  game/assets/pickups/coin.png                  coin u runu
  game/data/cosmetics/cosmetics.json            katalog (paket 2: build 24)
  grana claude/b24-cosmetics-3 (git show):      paket 3 — slot Trail, trail_decor.json, SVG ukrasa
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


def read_json(rel: str):
    return json.loads((GAME / rel).read_text(encoding="utf-8"))


def git_show(path: str) -> str:
    return subprocess.run(["git", "show", f"{PACK3}:{path}"], cwd=REPO, capture_output=True,
                          check=True).stdout.decode("utf-8")


def clean_svg(text: str) -> str:
    text = re.sub(r"<\?xml[^>]*>", "", text)
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    return text.strip()


def res_rel(res: str) -> str:
    return res.replace("res://", "game/")


def main() -> int:
    kit = read_json("data/seasons/seasons_kit.json")
    seasons = []
    obstacles = {}
    for sid, k in sorted(kit["kits"].items(), key=lambda kv: kv[1].get("order", 0)):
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
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
