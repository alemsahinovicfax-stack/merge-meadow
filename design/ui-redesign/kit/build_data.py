"""UI kit · build_data.py — izvlači prave podatke i SVG-ove igre u JS fajlove kita.

Zašto: mockupi se otvaraju kao file:// (i Edge headless ih tako snima), a file:// ne smije
fetch()-ati JSON. Zato sve što kit treba ide u gen/*.js kao `window.MM_DATA_*`.

Izvor (samo čita, ništa ne mijenja u game/):
  game/data/pip/{rig,animations,skins}.json      -> gen/pip_data.js   (+ SVG dijelovi Pipa)
  game/data/muncher/{rig,animations}.json        -> gen/pip_data.js   (+ SVG dijelovi Munchera)
  game/data/cosmetics/cosmetics.json             -> gen/ui_data.js
  game/data/seasons/{seasons,seasons_kit}.json   -> gen/ui_data.js    (paleta, roster, ambijent)
  game/assets/ui/**.svg (ikone, chrome)          -> gen/ui_data.js
  game/assets/sprites/flowers/*_t{1,2,3}.svg     -> gen/flower_data.js
  game/assets/fonts/nunito/Nunito-Variable.ttf   -> fonts/ (kopija + OFL)

Pokretanje (iz bilo kojeg foldera):  python design/ui-redesign/kit/build_data.py
Ponovi kad se promijene SVG-ovi / rig / katalog u igri.
"""
from __future__ import annotations

import json
import re
import shutil
import sys
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

KIT = Path(__file__).resolve().parent
REPO = KIT.parents[2]
GAME = REPO / "game"
GEN = KIT / "gen"


def res_to_path(res: str) -> Path:
    assert res.startswith("res://"), res
    return GAME / res[len("res://"):]


def read_json(rel: str):
    return json.loads((GAME / rel).read_text(encoding="utf-8"))


def clean_svg(text: str) -> str:
    text = re.sub(r"<\?xml[^>]*\?>", "", text)
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    text = re.sub(r"<metadata>.*?</metadata>", "", text, flags=re.S)  # c2pa manifest = ~50 % fajla
    text = re.sub(r">\s+<", "><", text)
    return text.strip()


def collect_files(obj, out: set[str]) -> None:
    """Svaki "res://...svg" string bilo gdje u strukturi."""
    if isinstance(obj, str):
        if obj.startswith("res://") and obj.endswith(".svg"):
            out.add(obj)
    elif isinstance(obj, dict):
        for v in obj.values():
            collect_files(v, out)
    elif isinstance(obj, list):
        for v in obj:
            collect_files(v, out)


def svg_map(paths: set[str]) -> dict[str, str]:
    out: dict[str, str] = {}
    missing = []
    for res in sorted(paths):
        p = res_to_path(res)
        if not p.exists():
            missing.append(res)
            continue
        out[res] = clean_svg(p.read_text(encoding="utf-8"))
    if missing:
        print(f"  ! nema fajla za {len(missing)} putanja (npr. {missing[:3]})")
    return out


def write_js(name: str, var: str, payload) -> None:
    GEN.mkdir(exist_ok=True)
    body = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
    (GEN / name).write_text(
        f"/* GENERISANO: design/ui-redesign/kit/build_data.py — ne mijenjaj ručno */\n"
        f"window.{var} = {body};\n",
        encoding="utf-8",
    )
    print(f"  gen/{name}: {len(body) / 1024:.0f} KB")


def build_pip() -> None:
    rig = read_json("data/pip/rig.json")
    anims = read_json("data/pip/animations.json")
    skins = read_json("data/pip/skins.json")
    m_rig = read_json("data/muncher/rig.json")
    m_anims = read_json("data/muncher/animations.json")
    files: set[str] = set()
    for o in (rig, skins, m_rig):
        collect_files(o, files)
    # HUD portreti (glava za chipove / avatar)
    for p in sorted((GAME / "assets/pip/hud").glob("*.svg")):
        files.add("res://assets/pip/hud/" + p.name)
    write_js("pip_data.js", "MM_DATA_PIP", {
        "pip": {"rig": rig, "anims": anims, "skins": skins},
        "muncher": {"rig": m_rig, "anims": m_anims},
        "svg": svg_map(files),
    })


def build_flowers(kit: dict) -> None:
    flowers = kit.get("flowers", {})
    files = {f["path"] for f in flowers.values() if "path" in f}
    # i ono što nije u kitu (nove sezone)
    for p in sorted((GAME / "assets/sprites/flowers").glob("*_t[123].svg")):
        files.add("res://assets/sprites/flowers/" + p.name)
    meta = {}
    for p in sorted(files):
        key = Path(p).stem  # clover_t1
        m = re.match(r"(.+)_t([123])$", key)
        if not m:
            continue
        info = dict(flowers.get(key, {}))
        info["flower"] = m.group(1)
        info["tier"] = int(m.group(2))
        info["path"] = p
        meta[key] = info
    write_js("flower_data.js", "MM_DATA_FLOWERS", {"flowers": meta, "svg": svg_map(files)})


def build_ui(kit: dict) -> None:
    seasons = read_json("data/seasons/seasons.json")["seasons"]
    cosmetics = read_json("data/cosmetics/cosmetics.json")
    kits = kit.get("kits", {})
    out_seasons = []
    for s in seasons:
        k = kits.get(s["id"], {})
        out_seasons.append({
            "id": s["id"],
            "name": s["display_name"],
            "tagline": s.get("tagline", ""),
            "kind": s.get("kind", "free"),
            "order": s.get("order", 0),
            "coins_cost": s.get("coins_cost", 0),
            "t3_flowers_required": s.get("t3_flowers_required", 0),
            "roster": s.get("roster", []),
            "palette": k.get("palette", {}),
            "ambient": k.get("ambient", {}),
            "motifs": k.get("motifs", []),
            "place": k.get("place", ""),
        })
    files: set[str] = set()
    for folder in ("assets/ui/chrome", "assets/ui/wardrobe", "assets/ui/album", "assets/ui/camp",
                   "assets/ui/home", "assets/home"):
        for p in sorted((GAME / folder).glob("*.svg")):
            files.add("res://" + folder + "/" + p.name)
    write_js("ui_data.js", "MM_DATA_UI", {
        "seasons": out_seasons,
        "season_tokens": kit.get("tokens", {}),
        "cosmetics": cosmetics,
        "svg": svg_map(files),
    })


def copy_font() -> None:
    dst = KIT / "fonts"
    dst.mkdir(exist_ok=True)
    src = GAME / "assets/fonts/nunito"
    for name in ("Nunito-Variable.ttf", "OFL.txt"):
        shutil.copy2(src / name, dst / name)
    print("  fonts/Nunito-Variable.ttf (+ OFL.txt)")


def main() -> int:
    if not GAME.exists():
        print(f"Nema game/ u {REPO}")
        return 1
    print(f"Kit: {KIT}")
    kit = read_json("data/seasons/seasons_kit.json")
    build_pip()
    build_flowers(kit)
    build_ui(kit)
    copy_font()
    return 0


if __name__ == "__main__":
    sys.exit(main())
