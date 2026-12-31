"""Shop > Seasons (U1): pakuje dijelove scene sezone koji se miču u JEDAN atlas po sezoni.

Zašto: kartica sezone pomjera dijelove kroz PartMotion (jedna mreža + shader, jedan draw poziv po
kartici, plan-ugradnje § 6.4, fps-budzet § 9 pravilo 1). PartMotion uzima jedan atlas. U5 je dijelove
ispekao kao zasebne slike (`game/assets/ui/redesign/common/season_scene/<sezona>/parts/<id>.png`,
pomak u `_bake.json`); ovaj alat ih slaže u `game/assets/ui/redesign/seasons/cards/<sezona>/parts.png`
(stranice i mjesta višekratnik 4, razmak 4 px → svaki ASTC / BPTC blok pripada jednom dijelu) i piše
`game/data/seasons/season_card_motions.json` (vrsta pokreta, parametri, položaj u jedinicama SVG-a
ui-arta 1080 × 720, region u atlasu).

Vrste i parametri su isti kao u benchu (`game/scripts/dev/redesign_bench_kit.gd`: NAMED, BREATHE,
card_parts) i mockupu (`design/ui-redesign/shop-seasons/app.js`): oblaci, fenjeri, padalice, dim,
snopovi / mrlje / zvijezde / Mliječni put / rosa (disanje), pjena, talasići, odsjaj; Moonlit: 8 faza
mjeseca (motivi ui-arta, pečeni na 172 px u privremeni folder, `--moon`); Frost: 5 iskri inja.

Upotreba (od korijena repoa):
  python design/ui-redesign/bake/pack_season_parts.py --moon <folder s moon_phase_*.png>
"""

from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys

from PIL import Image

SEASONS = [
    "country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
    "moonlit_warren", "coral_tide", "starfall_glade", "ember_fen",
]
LAYERS = ["sky", "far", "mid", "near", "rim"]
# Isti redoslijed kao NAMED u redesign_bench_kit.gd (indeks `i` dijela ide tim redom).
NAMED = [
    (r"cloud-\d+[^\"]*", "cloud"), (r"lantern-\d+[^\"]*", "lantern"), (r"meteor-\d+", "meteor"),
    (r"smoke-band-\d+", "smoke"), (r"light-beams", "breathe"), (r"dapples", "breathe"),
    (r"foam", "foam"), (r"ripples", "ripples"), (r"twinkles", "breathe"), (r"milky-way", "breathe"),
    (r"dew", "breathe"), (r"pond-shine", "pond"),
]
# Disanje: [srednja alfa, amplituda, period s, faza rad] (BREATHE u benchu).
BREATHE = {
    "light-beams": [0.55, 0.45, 8.0, 0.0], "dapples": [0.6, 0.4, 5.0, 1.0],
    "twinkles": [0.6, 0.4, 3.0, 0.0], "milky-way": [0.72, 0.28, 9.0, 0.0], "dew": [0.55, 0.45, 2.6, 0.0],
}
MOON_PHASES = [
    "moon_phase_0_new", "moon_phase_1_waxing_crescent", "moon_phase_2_first_quarter",
    "moon_phase_3_waxing_gibbous", "moon_phase_4_full", "moon_phase_5_waning_gibbous",
    "moon_phase_6_last_quarter", "moon_phase_7_waning_crescent",
]
# Scena: kadar [2, 0, 1076, 720] SVG-a na visini 680 px.
SCALE = 680.0 / 720.0
CROP_X = 2.0
ALIGN = 4
GAP = 4
MAX_W = 2048
RIME_X = [110.0, 300.0, 520.0, 760.0, 960.0]
RIME_SVG = 52.0


def svg_x(px: float) -> float:
    return px / SCALE + CROP_X


def svg_y(px: float) -> float:
    return px / SCALE


def up4(v: int) -> int:
    return (v + ALIGN - 1) // ALIGN * ALIGN


def ids_in(svg: str, pattern: str) -> list[str]:
    return re.findall(r'id="(' + pattern + r')"', svg)


def sparkle(px: int) -> Image.Image:
    """Ista iskra kao `sparkle_image()` u benchu (inje Frost Orcharda)."""
    img = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    c = px * 0.5
    for y in range(px):
        for x in range(px):
            dx = x + 0.5 - c
            dy = y + 0.5 - c
            r = abs(dx) * abs(dy) / (c * c) * 9.0 + math.hypot(dx, dy) / c
            a = max(0.0, min(1.0, 1.2 - r * 1.6))
            img.putpixel((x, y), (255, 255, 255, int(round(a * 255))))
    return img


def pad4(img: Image.Image) -> Image.Image:
    w, h = up4(img.width), up4(img.height)
    if (w, h) == img.size:
        return img
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(img, (0, 0))
    return out


def pack(images: list[Image.Image]) -> tuple[list[tuple[int, int]], tuple[int, int]]:
    """Police (red po red), najviši prvi; mjesta i stranice višekratnik 4, razmak GAP."""
    order = sorted(range(len(images)), key=lambda i: -images[i].height)
    pos: list[tuple[int, int]] = [(0, 0)] * len(images)
    x = y = row_h = w_used = 0
    for i in order:
        w, h = images[i].size
        if x > 0 and x + w > MAX_W:
            x = 0
            y += row_h + GAP
            row_h = 0
        pos[i] = (x, y)
        x += up4(w + GAP)
        w_used = max(w_used, x - GAP)
        row_h = max(row_h, h)
    return pos, (up4(max(4, w_used)), up4(max(4, y + row_h)))


def season_parts(repo: str, season: str, bake: dict, moon_dir: str | None) -> list[dict]:
    parts: list[dict] = []
    art = os.path.join(repo, "design", "ui-redesign", "art", "season_cards", season, "layers")
    scene = os.path.join(repo, "game", "assets", "ui", "redesign", "common", "season_scene", season, "parts")
    ni = 0
    for layer in LAYERS:
        path = os.path.join(art, layer + ".svg")
        if not os.path.isfile(path):
            continue
        svg = open(path, encoding="utf-8").read()
        for pattern, kind in NAMED:
            for pid in ids_in(svg, pattern):
                key = "season_scene/%s/parts/%s.png" % (season, pid)
                meta = bake.get(key)
                png = os.path.join(scene, pid + ".png")
                if meta is None or not os.path.isfile(png):
                    sys.exit("nema dijela %s (U5 _bake.json / PNG)" % key)
                img = Image.open(png).convert("RGBA")
                ox, oy = meta["offset"]
                w, h = img.size
                p = {
                    "id": pid, "kind": kind, "sec": 1.0, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0,
                    "cx": round(svg_x(ox + w * 0.5), 2), "cy": round(svg_y(oy + h * 0.5), 2),
                    "w": round(w / SCALE, 2), "h": round(h / SCALE, 2), "i": ni,
                    "n": int(pid.split("-")[1]) if pid.startswith("cloud-") else ni,
                    "img": img,
                }
                if pid in BREATHE:
                    a, b, period, phase = BREATHE[pid]
                    p.update({"a": a, "b": b, "sway": period, "rot": phase})
                parts.append(p)
                ni += 1
        if season == "moonlit_warren" and layer == "sky":
            # Krug mjeseca (#moon): d = „M desno C … dno …" → centar i poluprečnik, kao bbox u benchu.
            m = re.search(r'<path id="moon" d="M([\d.]+) ([\d.]+)C[\d.]+ [\d.]+ [\d.]+ [\d.]+ ([\d.]+) ([\d.]+)C', svg)
            if m is None:
                sys.exit("moonlit: nema #moon u sky.svg")
            right, cy, bottom_x, bottom_y = (float(g) for g in m.groups())
            cx = bottom_x
            if abs((right - cx) - (bottom_y - cy)) > 0.5:
                sys.exit("moonlit: #moon nije krug (%s)" % (m.groups(),))
            if moon_dir is None:
                sys.exit("moonlit: treba --moon <folder s pečenim fazama>")
            # Faza (motiv 120 × 120, disk 104) pokrije disk mjeseca: slika je pečena na 172 px (centar),
            # pa je u SVG jedinicama širina slike / SCALE.
            for k, name in enumerate(MOON_PHASES):
                png = os.path.join(moon_dir, name + ".png")
                if not os.path.isfile(png):
                    sys.exit("nema faze %s" % png)
                img = Image.open(png).convert("RGBA")
                parts.append({
                    "id": "moon-%d" % k, "kind": "moon", "sec": 2.4, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0,
                    "cx": round(cx, 2), "cy": round(cy, 2), "w": round(img.width / SCALE, 2),
                    "h": round(img.height / SCALE, 2), "i": k, "n": k, "img": img,
                })
    if season == "frost_orchard":
        px = int(round(RIME_SVG * SCALE))
        img = pad4(sparkle(px))
        for ri, x in enumerate(RIME_X):
            parts.append({
                "id": "rime-%d" % ri, "kind": "rime", "sec": 2.8, "a": 0.0, "b": 0.0, "sway": 0.0, "rot": 0.0,
                "cx": x, "cy": 52.0 + float(ri % 2) * 22.0, "w": round(img.width / SCALE, 2),
                "h": round(img.height / SCALE, 2), "i": ri, "n": ri, "img": img,
            })
    return parts


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=".")
    ap.add_argument("--moon", default=None, help="folder s pečenim moon_phase_*.png (Moonlit)")
    args = ap.parse_args()
    repo = os.path.abspath(args.repo)
    bake_path = os.path.join(repo, "game", "assets", "ui", "redesign", "common", "_bake.json")
    bake = json.load(open(bake_path, encoding="utf-8"))["items"]
    out_root = os.path.join(repo, "game", "assets", "ui", "redesign", "seasons", "cards")
    data: dict = {"about": "Shop > Seasons (U1): dijelovi kartice sezone koji se miču (PartMotion). Jedinice: SVG ui-arta 1080 x 720. Piše design/ui-redesign/bake/pack_season_parts.py.",
                  "units": [1080, 720], "seasons": {}}
    total = 0
    for season in SEASONS:
        parts = season_parts(repo, season, bake, args.moon)
        imgs = [p["img"] for p in parts]
        # Iste slike (inje) dijele jedno mjesto u atlasu.
        uniq: list[Image.Image] = []
        slot: list[int] = []
        for im in imgs:
            hit = next((j for j, u in enumerate(uniq) if u is im), -1)
            if hit < 0:
                uniq.append(im)
                hit = len(uniq) - 1
            slot.append(hit)
        pos, size = pack(uniq)
        atlas = Image.new("RGBA", size, (0, 0, 0, 0))
        for j, im in enumerate(uniq):
            atlas.paste(im, pos[j])
        d = os.path.join(out_root, season)
        os.makedirs(d, exist_ok=True)
        atlas.save(os.path.join(d, "parts.png"), optimize=True)
        rows = []
        for p, s in zip(parts, slot):
            im = uniq[s]
            q = {k: v for k, v in p.items() if k != "img"}
            q["region"] = [pos[s][0], pos[s][1], im.width, im.height]
            rows.append(q)
        data["seasons"][season] = {"atlas": "res://assets/ui/redesign/seasons/cards/%s/parts.png" % season,
                                   "size": list(size), "parts": rows}
        total += size[0] * size[1]
        print("%-15s %2d dijelova  atlas %4d x %4d" % (season, len(parts), size[0], size[1]))
    out_json = os.path.join(repo, "game", "data", "seasons", "season_card_motions.json")
    with open(out_json, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print("ukupno %.2f Mpx" % (total / 1e6))


if __name__ == "__main__":
    main()
