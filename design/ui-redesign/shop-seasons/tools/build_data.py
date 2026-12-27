"""Shop · Seasons mockup — gradi data.js i vendor/kit_render.js iz pravih podataka igre.

Ulaz (samo čita):
  game/data/seasons/seasons.json        imena, tagline, cijene, roster (id, ime, rijetkost)
  game/data/seasons/seasons_kit.json    paleta, recepti scena (field / shop / camp), ambijent, spotovi, oblici
  game/assets/sprites/flowers/*_t3.svg  boje cvijeta (za pozadinu koja prati cvijet)
  design_handoff_seasons/design/seasons_kit.js   renderer recepata (ES modul -> obična skripta)
  game/scripts/monetization/monetization_config.gd  PREMIUM_SEASON_COINS

Izlaz:
  design/ui-redesign/shop-seasons/data.js
  design/ui-redesign/shop-seasons/vendor/kit_render.js

Pokretanje (iz korijena repoa):  python design/ui-redesign/shop-seasons/tools/build_data.py
"""
from __future__ import annotations

import colorsys
import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
OUT = Path(__file__).resolve().parents[1]
SEASONS = ROOT / "game/data/seasons/seasons.json"
KIT = ROOT / "game/data/seasons/seasons_kit.json"
FLOWERS = ROOT / "game/assets/sprites/flowers"
KIT_JS = ROOT / "design_handoff_seasons/design/seasons_kit.js"
MONEY_GD = ROOT / "game/scripts/monetization/monetization_config.gd"

INK = (0x2D, 0x34, 0x36)


def hex_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def rgb_hex(c) -> str:
    return "#%02X%02X%02X" % tuple(max(0, min(255, round(v))) for v in c)


def flower_palette(fid: str) -> list[str]:
    """3 boje cvijeta: glavna (latica), druga (akcent), meka (za nebo). Bez obruba, bijele i zelene peteljke."""
    svg = (FLOWERS / f"{fid}_t3.svg").read_text(encoding="utf-8", errors="ignore")
    svg = re.sub(r"<metadata>.*?</metadata>", "", svg, flags=re.S)
    fills = Counter(m.upper() for m in re.findall(r'fill="(#[0-9A-Fa-f]{6})"', svg))
    scored = []
    greens = []
    for col, n in fills.items():
        r, g, b = hex_rgb(col)
        h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        if l < 0.22 or l > 0.93:  # obrub, sjene, bijeli odsjaj
            continue
        if s < 0.18:
            continue
        hue = h * 360
        # težina: koliko puta se boja javlja × zasićenost × blizina srednjoj svjetlini (blijedi odsjaji gube)
        w = n * (s ** 1.2) * max(0.12, 1.0 - abs(l - 0.6) * 1.8)
        if 75 <= hue <= 165:  # peteljke i listovi — samo ako nema ničeg drugog
            greens.append((w, col))
            continue
        scored.append((w, col))
    scored.sort(reverse=True)
    greens.sort(reverse=True)
    picks = [c for _, c in scored] or [c for _, c in greens] or ["#FFB88C"]
    main = picks[0]
    # akcent: prva boja koja se dovoljno razlikuje po nijansi ili svjetlini
    mh, ml, _ = colorsys.rgb_to_hls(*[v / 255 for v in hex_rgb(main)])
    accent = None
    for c in picks[1:]:
        h, l, _ = colorsys.rgb_to_hls(*[v / 255 for v in hex_rgb(c)])
        dh = min(abs(h - mh), 1 - abs(h - mh))
        if dh > 0.06 or abs(l - ml) > 0.18:
            accent = c
            break
    accent = accent or rgb_hex([v * 0.82 for v in hex_rgb(main)])
    soft = rgb_hex([v + (255 - v) * 0.72 for v in hex_rgb(main)])
    return [main, accent, soft]


AREA_COLORS = Path(__file__).resolve().parent / "flower_colors.json"
# Mjerenje po površini (flower_colors.py) uhvati koru/deblo kod ova dva — za njih vrijedi brojanje fill-ova.
AREA_SKIP = {"glow_wisteria", "golden_oak_bloom"}


def best_palette(fid: str, area: dict) -> list[str]:
    by_fill = flower_palette(fid)
    if fid in AREA_SKIP or fid not in area:
        return by_fill
    main, accent = area[fid]
    soft = rgb_hex([v + (255 - v) * 0.72 for v in hex_rgb(main)])
    return [main, accent, soft]


def flower_crop() -> dict:
    """FlowerCropTable (game/scripts/visual/flower_crop_table.gd): vidljivi crtež svake teksture cvijeta
    [x, y, w, h, tw, th] — Home ga koristi da cvijet puni mjesto po dužoj strani (season_field_flower.gd:616)."""
    txt = (ROOT / "game/scripts/visual/flower_crop_table.gd").read_text(encoding="utf-8")
    rx = r'"res://assets/sprites/flowers/(\w+)\.svg": \[(\d+), (\d+), (\d+), (\d+), (\d+), (\d+)\]'
    return {m.group(1): [int(m.group(i)) for i in range(2, 8)] for m in re.finditer(rx, txt)}


def premium_coins() -> int:
    m = re.search(r"PREMIUM_SEASON_COINS\s*:=\s*(\d+)", MONEY_GD.read_text(encoding="utf-8"))
    return int(m.group(1)) if m else 10000


# 9. sezona (prijedlog, docs/06-production/build-25/sezona-9.md, grana cloud/season-9): još nema kita
# ni crteža cvijeća. Mala ručna scena samo za „Coming soon" karticu: kiša u udolini, lokve, paprat.
RAINPETAL = {
    "id": "rainpetal_hollow",
    "name": "Rainpetal Hollow",
    "tagline": "Soft rain wakes the hollow.",
    "kind": "free",
    "soon": True,
    "coins_cost": 8500,
    "t3_required": 55,
    "prev_free": "amber_canopy",
    "palette": {"ink_field": "#1A1A14", "page": "#E6F0EC", "sky": ["#C9D8E0", "#D6E2E6"], "ground": "#BFDDB0"},
    "roster": [
        {"id": "puddle_cress", "name": "Puddle Cress", "rarity": 1},
        {"id": "cloud_bluet", "name": "Cloud Bluet", "rarity": 1},
        {"id": "drip_fern", "name": "Drip Fern", "rarity": 1},
        {"id": "rain_lily", "name": "Rain Lily", "rarity": 2},
        {"id": "parasol_poppy", "name": "Parasol Poppy", "rarity": 2},
        {"id": "prism_hydrangea", "name": "Prism Hydrangea", "rarity": 3},
    ],
    "card": {"w": 1032, "h": 364, "layers": [
        {"k": "band", "y0": 0, "y1": 40, "c": "#C9D8E0"},
        {"k": "band", "y0": 40, "y1": 100, "c": "#D3E0E3"},
        {"k": "ridge", "r": {"y": 38, "tilt": 2, "w": [[3.2, 1.3, 0.2], [1.4, 3.1, 1.1]]}, "c": "#B4CDB8"},
        {"k": "ridge", "r": {"y": 52, "tilt": -3, "w": [[2.4, 1.7, 2.2], [1.1, 3.7, 0.4]]}, "c": "#A7CFA0"},
        {"k": "ridge", "r": {"y": 64, "tilt": 0, "w": [[1.6, 2.1, 0.9]]}, "c": "#BFDDB0"},
        {"k": "shape", "shape": "puddle", "at": [[22, 80, 150], [70, 86, 190], [48, 74, 110]], "pal": ["#9CC6CF", "#E1F1F4"]},
        {"k": "shape", "shape": "ripple", "at": [[70, 85, 80], [22, 79, 60]], "pal": ["#E9F6F8"]},
        {"k": "shape", "shape": "fern", "at": [[4, 100, 150, -8], [96, 100, 160, 8], [88, 100, 110, 4]], "pal": ["#7FB58A"]},
        {"k": "shape", "shape": "pad", "at": [[10, 92, 70, 0], [84, 96, 90, 0]], "pal": ["#8FC49A", "#6E9E78"]},
    ]},
    "ambient": {"id": "rain", "layers": [
        {"motion": "fall", "n": 16, "shape": "drop", "size": [10, 16], "pal": ["#FFFFFF"], "pal2": ["#9CC6CF"],
         "zone": [0, -8, 100, 60], "drift": [-30, 420], "sec": 1.6, "rot": 0, "angle": [8, 8], "alpha": [0, 0.8], "fade": 0.1, "ph": [0.31, 0.77]},
        {"motion": "twinkle", "n": 4, "shape": "ripple", "size": [40, 70], "pal": ["#F2FAFB"], "zone": [16, 72, 66, 16], "sec": 2.2, "alpha": [0, 0.9], "pulse": 0.5, "ph": [0.2, 0.5]},
    ]},
}

EXTRA_SHAPES = {
    # kap kiše (Rainpetal Hollow) — isti primitivi kao kit
    "drop": [["c", 0, 0.16, 0.3, 0], ["p", [[-0.27, 0.06], [0, -0.5], [0.27, 0.06]], 0], ["c", -0.08, 0.12, 0.08, 1]],
    # zvijezda padalica (glava + rep) za Starfall karticu
    "comet": [["p", [[0.5, -0.05], [-0.5, -0.012], [-0.5, 0.012], [0.5, 0.05]], 1], ["c", 0.46, 0, 0.07, 0]],
}


def kit_js_classic() -> str:
    """ES modul seasons_kit.js -> obična skripta (file:// ne učitava module): window.SK = {...}."""
    src = KIT_JS.read_text(encoding="utf-8")
    names = re.findall(r"^export (?:const|function|let) (\w+)", src, flags=re.M)
    body = re.sub(r"^export (const|function|let) ", r"\1 ", src, flags=re.M)
    exports = ", ".join(names)
    return (
        "// GENERISANO iz design_handoff_seasons/design/seasons_kit.js (tools/build_data.py) — ne mijenjati ručno.\n"
        "// Renderer recepata sezona (buildScene, ambientLayers, ambientAt …) kao obična skripta za file://.\n"
        "(function (G) {\n'use strict';\n" + body + f"\nG.SK = {{ {exports} }};\n}})(window);\n"
    )


def main() -> None:
    seasons = json.loads(SEASONS.read_text(encoding="utf-8"))["seasons"]
    kit = json.loads(KIT.read_text(encoding="utf-8"))
    price = premium_coins()
    area = json.loads(AREA_COLORS.read_text(encoding="utf-8")) if AREA_COLORS.exists() else {}
    out_seasons = []
    flower_pal = {}
    free_order = [s["id"] for s in sorted((s for s in seasons if s["kind"] == "free"), key=lambda s: s["order"])]
    for s in seasons:
        k = kit["kits"][s["id"]]
        prev = None
        if s["kind"] == "free" and s["id"] in free_order:
            i = free_order.index(s["id"])
            prev = free_order[i - 1] if i > 0 else None
        roster = []
        for r in s["roster"]:
            flower_pal[r["id"]] = best_palette(r["id"], area)
            roster.append({"id": r["id"], "name": r["display_name"], "rarity": r["rarity"]})
        out_seasons.append({
            "id": s["id"],
            "name": s["display_name"],
            "tagline": s["tagline"],
            "kind": s["kind"],
            "coins_cost": s["coins_cost"] if s["kind"] == "free" else 0,
            "t3_required": s["t3_flowers_required"],
            "coin_price": price if s["kind"] == "paid" else 0,
            "sku": s["iap_product_id"],
            "prev_free": prev,
            "roster": roster,
            "card_order": k.get("card_order"),
            "palette": k["palette"],
            "ambient": k["ambient"],
            "field": k["field"],
            "spots": k["spots"],
            "shop": k.get("shop"),
            "camp": k.get("camp"),
        })
    data = {
        "generated_from": ["game/data/seasons/seasons.json", "game/data/seasons/seasons_kit.json", "game/assets/sprites/flowers/*_t3.svg"],
        "tokens": kit["tokens"],
        "shapes": {**kit["shapes"], **EXTRA_SHAPES},
        "seasons": out_seasons,
        "soon": [RAINPETAL],
        "flower_palette": flower_pal,
        "crop": flower_crop(),
        "premium_coins": price,
    }
    # Boje cvijeta iz ui-art palettes.json (T3 kristal = glavna, T2 latica = druga) imaju prednost.
    if ART_PAL.exists():
        art = json.loads(ART_PAL.read_text(encoding="utf-8")).get("flowers", {})
        for fid, f in art.items():
            if fid in flower_pal and f.get("crystal"):
                main = f["crystal"].upper()
                soft = rgb_hex([v + (255 - v) * 0.72 for v in hex_rgb(main)])
                flower_pal[fid] = [main, (f.get("petal") or main).upper(), soft]
    js = "// GENERISANO: tools/build_data.py — ne mijenjati ručno.\nwindow.SS_DATA = " + json.dumps(data, ensure_ascii=False, separators=(",", ":")) + ";\n"
    (OUT / "data.js").write_text(js, encoding="utf-8")
    (OUT / "vendor").mkdir(exist_ok=True)
    (OUT / "vendor/kit_render.js").write_text(kit_js_classic(), encoding="utf-8")
    art_js = build_art()
    (OUT / "art_data.js").write_text(art_js, encoding="utf-8")
    fbg_js, n_fbg = build_fbg()
    (OUT / "flower_bg_data.js").write_text(fbg_js, encoding="utf-8")
    print(f"data.js {len(js) // 1024} KB · art_data.js {len(art_js) // 1024} KB · flower_bg_data.js {len(fbg_js) // 1024} KB ({n_fbg}) · "
          f"{len(out_seasons)} sezona + {len(data['soon'])} soon · {len(flower_pal)} cvjetova")


ART = ROOT / "design/ui-redesign/art/season_cards"
ART_PAL = ROOT / "design/ui-redesign/art/palettes.json"
LAYERS = ["sky", "far", "mid", "near", "rim", "fx"]


def svg_parts(txt: str) -> dict:
    """SVG fajl -> {vb, inner}: bez <?xml>, komentara i vanjskog <svg> taga (inline u karticu)."""
    txt = re.sub(r"<\?xml.*?\?>", "", txt, flags=re.S)
    txt = re.sub(r"<!--.*?-->", "", txt, flags=re.S)
    m = re.search(r"<svg\b([^>]*)>(.*)</svg>", txt, flags=re.S)
    vb = re.search(r'viewBox="([^"]+)"', m.group(1)).group(1)
    return {"vb": vb, "inner": m.group(2).strip()}


def build_art() -> str:
    """ui-art kartice sezona (claude/ui-art*, design/ui-redesign/art/season_cards) -> art_data.js (file:// ne čita fajlove)."""
    out = {}
    if ART.exists():
        for sdir in sorted(p for p in ART.iterdir() if p.is_dir()):
            layers = {}
            for name in LAYERS:
                f = sdir / "layers" / f"{name}.svg"
                if f.exists():
                    layers[name] = svg_parts(f.read_text(encoding="utf-8"))
            motifs = {f.stem: svg_parts(f.read_text(encoding="utf-8")) for f in sorted((sdir / "motifs").glob("*.svg"))}
            out[sdir.name] = {"layers": layers, "motifs": motifs}
    return ("// GENERISANO: tools/build_data.py iz design/ui-redesign/art/season_cards (ui-art, 48e71bf) — ne mijenjati ručno.\n"
            "window.SS_ART = " + json.dumps(out, ensure_ascii=False, separators=(",", ":")) + ";\n")


FBG = ROOT / "design/ui-redesign/art/flower_bg"


def _round_d(m: re.Match) -> str:
    """Koordinate u d="…" na cijele brojeve (960 jedinica → pločica od ~116 px: greška < 0,1 px)."""
    return 'd="' + re.sub(r"-?\d+\.\d+", lambda q: str(round(float(q.group(0)))), m.group(1)) + '"'


def build_fbg() -> tuple[str, int]:
    """ui-art pozadine cvijeta (claude/ui-art*, art/flower_bg/<sezona>/<cvijet>_t<n>.svg, 960×960) -> flower_bg_data.js.
    Gradijent `fbg` dobija ime po fajlu, da se dvije pozadine u pretapanju ne miješaju."""
    out = {}
    if FBG.exists():
        for f in sorted(FBG.glob("*/*_t[123].svg")):
            if f.stem.startswith("_"):
                continue
            inner = svg_parts(f.read_text(encoding="utf-8"))["inner"]
            gid = "fbg_" + f.stem
            inner = inner.replace('id="fbg"', f'id="{gid}"').replace("url(#fbg)", f"url(#{gid})")
            inner = re.sub(r'd="([^"]*)"', _round_d, inner)
            out[f.stem] = inner
    return ("// GENERISANO: tools/build_data.py iz design/ui-redesign/art/flower_bg (ui-art, 74b7e8a) — ne mijenjati ručno.\n"
            "// Ključ <cvijet>_t<tier>, viewBox 0 0 960 960, cvijet u (480, 450), stoji na y 700.\n"
            "window.SS_FBG = " + json.dumps(out, ensure_ascii=False, separators=(",", ":")) + ";\n"), len(out)


if __name__ == "__main__":
    main()
