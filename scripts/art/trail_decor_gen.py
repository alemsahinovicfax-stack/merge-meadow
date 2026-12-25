#!/usr/bin/env python3
"""Kozmetika paket 3 (build 24 · Trail) — prva verzija arta i podataka ukrasa pored staze.

Piše:
  * osnovu i pokretni dio ukrasa  game/assets/run/trail/<decor>[_<part>].svg
  * ikonu slota                    game/assets/ui/wardrobe/slot_trail.svg
  * game/data/cosmetics/trail_decor.json (crtež, pokret, veličina, stopa po ukrasu)

Pravila (docs/06-production/build-23/kozmetika-paket-3.md § 4, § 5):
  * okvir najviše 150 × 220 px (baza 1080 × 1920), viewBox = `size`, stopa dolje u sredini;
  * jedan crtež za svih 8 sezona: tinta #2D3436 (vidi se na svijetlom tlu) + svijetle, mirne
    boje (vide se na tamnom tlu); ništa zlatno ni žuto kao coin, bez teksta i brojeva;
  * najviše JEDAN pokretni dio; on ima isti viewBox kao osnova, pa se crta na isto mjesto i
    okreće / skalira oko `part_pivot` (Claude Design može zamijeniti fajl istog viewBoxa);
  * mirna poza (Reduce motion) = poza u fajlu: lampioni uspravni, krila u „X“, odsjaj ugašen.

Pokretanje (iz korijena repoa):  python scripts/art/trail_decor_gen.py
Poslije: scripts/godot-import.ps1 (novi SVG-ovi, svg/scale 1.25 kao grm u runu).
Detalji: docs/06-production/build-24/kozmetika-3.md
"""
from __future__ import annotations

import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "game"
OUT = GAME / "assets" / "run" / "trail"
RES = "res://assets/run/trail/"
INK = "#2D3436"
SHADOW = '<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="#121C16" fill-opacity="0.3"/>'

# Mirne boje (pickupi su zasićeni: coin zlatan, sjeme jarko) — ukras ih ne ponavlja.
WOOD = "#B58A62"
WOOD_DK = "#8C6646"
WOOD_LT = "#D2AE86"
CREAM = "#FFF4E2"
LEAF = "#7FA86F"
LEAF_DK = "#5E8A55"
STONE = "#B7B0A6"
STONE_DK = "#938B80"
STONE_LT = "#D3CDC4"


def fmt(v: float) -> str:
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def svg(w: float, h: float, body: str) -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{fmt(w)}" height="{fmt(h)}" '
            f'viewBox="0 0 {fmt(w)} {fmt(h)}">{body}</svg>\n')


def p(d: str, fill: str = "none", sw: float = 4.0, stroke: str = INK, extra: str = "") -> str:
    st = f' stroke="{stroke}" stroke-width="{fmt(sw)}" stroke-linejoin="round" stroke-linecap="round"' if sw > 0 else ""
    return f'<path d="{d}" fill="{fill}"{st}{extra}/>'


def c(cx: float, cy: float, r: float, fill: str, sw: float = 3.0, stroke: str = INK, extra: str = "") -> str:
    st = f' stroke="{stroke}" stroke-width="{fmt(sw)}"' if sw > 0 else ""
    return f'<circle cx="{fmt(cx)}" cy="{fmt(cy)}" r="{fmt(r)}" fill="{fill}"{st}{extra}/>'


def el(cx: float, cy: float, rx: float, ry: float, fill: str, sw: float = 3.0, stroke: str = INK,
       rot: float = 0.0) -> str:
    st = f' stroke="{stroke}" stroke-width="{fmt(sw)}"' if sw > 0 else ""
    tr = f' transform="rotate({fmt(rot)} {fmt(cx)} {fmt(cy)})"' if rot else ""
    return f'<ellipse cx="{fmt(cx)}" cy="{fmt(cy)}" rx="{fmt(rx)}" ry="{fmt(ry)}" fill="{fill}"{st}{tr}/>'


def shadow(cx: float, cy: float, rx: float, ry: float) -> str:
    return SHADOW.format(cx=fmt(cx), cy=fmt(cy), rx=fmt(rx), ry=fmt(ry))


def flower(cx: float, cy: float, r: float, petal: str, center: str = "#F7E3B5", sw: float = 2.0) -> str:
    out = []
    for i in range(5):
        a = math.radians(-90 + i * 72)
        out.append(c(cx + math.cos(a) * r * 0.62, cy + math.sin(a) * r * 0.62, r * 0.48, petal, sw))
    out.append(c(cx, cy, r * 0.36, center, sw * 0.8))
    return "".join(out)


def leaf(cx: float, cy: float, rot: float, s: float = 1.0) -> str:
    return el(cx, cy, 9 * s, 4.5 * s, LEAF, 2.2, rot=rot)


def stick(d: str, w: float, col: str = WOOD) -> str:
    """Drvo / pruće: tamna kontura pa svijetla ispuna istim potezom."""
    return p(d, "none", w + 5.0) + p(d, "none", w, col)


# ── 1 · Flower Arches (bez pokreta) ───────────────────────────────────────────

def flower_arch() -> dict:
    w, h = 150, 220
    arch = "M24 206 C22 120 40 44 75 40 C110 44 128 120 126 206"
    body = [shadow(75, 208, 60, 8)]
    body.append(stick(arch, 9, WOOD_LT))
    body.append(p("M30 150 C40 140 32 128 42 116 M120 150 C110 140 118 128 108 116", "none", 2.4, WOOD_DK))
    for (x, y, r) in [(26, 182, 0), (30, 150, -30), (124, 166, 30), (118, 128, 40), (40, 96, -50), (110, 90, 50)]:
        body.append(leaf(x + (8 if x < 75 else -8), y + 4, r + (20 if x < 75 else -20)))
    pal = ["#F1A9B8", "#FFF4E2", "#C9B6E8", "#F1A9B8", "#9CC7E0", "#FFF4E2", "#C9B6E8", "#F1A9B8"]
    spots = [(25, 170), (28, 132), (36, 96), (52, 62), (75, 44), (98, 62), (114, 96), (122, 132), (125, 170)]
    for i, (x, y) in enumerate(spots):
        body.append(flower(x, y, 12 if i % 2 == 0 else 10, pal[i % len(pal)]))
    body.append(p("M20 206 h12 M118 206 h12", "none", 5, INK))
    return {"base": ("flower_arch", svg(w, h, "".join(body))), "size": [w, h], "foot": [75, 210]}


# ── 2 · Paper Lanterns (lampioni se njišu oko kuke) ────────────────────────────

LANTERN = "#E7A08C"
LANTERN_LT = "#F6C9B9"
LANTERN_RIB = "#C97F6B"
LANTERN_2 = "#AFC8E4"
LANTERN_2_LT = "#D7E5F4"
LANTERN_2_RIB = "#86A4C6"


def lantern(cx: float, cy: float, rx: float, ry: float, fill: str, lt: str, rib: str) -> str:
    out = [p(f"M{fmt(cx - rx * 0.42)} {fmt(cy - ry - 4)} h{fmt(rx * 0.84)} v6 h{fmt(-rx * 0.84)} Z", WOOD_DK, 3)]
    out.append(el(cx, cy, rx, ry, fill, 3.2))
    out.append(el(cx - rx * 0.3, cy - ry * 0.25, rx * 0.34, ry * 0.5, lt, 0))
    for k in (-0.55, 0.0, 0.55):
        out.append(p(f"M{fmt(cx + rx * k)} {fmt(cy - ry + 3)} Q{fmt(cx + rx * k * 1.35)} {fmt(cy)} "
                     f"{fmt(cx + rx * k)} {fmt(cy + ry - 3)}", "none", 2.0, rib))
    out.append(p(f"M{fmt(cx - rx * 0.42)} {fmt(cy + ry - 2)} h{fmt(rx * 0.84)} v6 h{fmt(-rx * 0.84)} Z", WOOD_DK, 3))
    out.append(p(f"M{fmt(cx)} {fmt(cy + ry + 4)} v9", "none", 2.6))
    out.append(c(cx, cy + ry + 15, 3.2, LANTERN_RIB if fill == LANTERN else LANTERN_2_RIB, 2.2))
    return "".join(out)


def paper_lanterns() -> dict:
    w, h = 150, 220
    hook = (108, 40)
    base = [shadow(46, 210, 34, 7)]
    base.append(p("M30 208 l8 -10 h16 l8 10 Z", WOOD_DK, 3.5))
    base.append(stick("M46 200 V34", 10))
    base.append(stick("M40 40 H116", 7))
    base.append(stick("M46 66 L72 40", 5, WOOD_DK))
    base.append(c(46, 32, 6, WOOD_LT, 3))
    base.append(p(f"M{hook[0]} 40 v8", "none", 3.2))
    part = [p(f"M{hook[0]} 46 v12", "none", 2.6)]
    part.append(lantern(hook[0], 82, 21, 22, LANTERN, LANTERN_LT, LANTERN_RIB))
    part.append(p(f"M{hook[0]} 120 v10", "none", 2.6))
    part.append(lantern(hook[0], 152, 17, 18, LANTERN_2, LANTERN_2_LT, LANTERN_2_RIB))
    return {
        "base": ("paper_lanterns_base", svg(w, h, "".join(base))),
        "part": ("paper_lanterns_part", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [46, 208], "part_pivot": [hook[0], 46],
        "anim": "sway", "amp": 4.0, "period": 2.0,
    }


# ── 3 · Little Windmills (krila: 1 krug u 3 s) ─────────────────────────────────

def windmill() -> dict:
    w, h = 150, 220
    hub = (75, 86)
    base = [shadow(75, 210, 46, 8)]
    base.append(p("M50 208 L58 92 H92 L100 208 Z", CREAM, 4))
    base.append(p("M53 170 H97 M55 132 H95", "none", 2.4, "#D9C7AE"))
    base.append(p("M66 208 V184 Q75 174 84 184 V208 Z", WOOD, 3.5))
    base.append(c(75, 124, 7, "#9CB8D4", 3))
    base.append(p("M52 96 L75 66 L98 96 Z", "#C98F7A", 4))
    blades = []
    for k in range(4):
        a = math.radians(45 + 90 * k)
        ca, sa = math.cos(a), math.sin(a)
        # lopatica: rešetka od pruća + platno; korijen kod glavčine, vrh na 60 px
        def pt(r: float, off: float) -> tuple:
            return (hub[0] + ca * r - sa * off, hub[1] + sa * r + ca * off)
        a0, a1, a2, a3 = pt(16, -2), pt(60, -2), pt(60, 14), pt(16, 14)
        blades.append(p(f"M{fmt(a0[0])} {fmt(a0[1])} L{fmt(a1[0])} {fmt(a1[1])} L{fmt(a2[0])} {fmt(a2[1])} "
                        f"L{fmt(a3[0])} {fmt(a3[1])} Z", "#F3E6CF", 3))
        for r in (30, 45):
            q0, q1 = pt(r, -2), pt(r, 14)
            blades.append(p(f"M{fmt(q0[0])} {fmt(q0[1])} L{fmt(q1[0])} {fmt(q1[1])}", "none", 1.8, WOOD_DK))
        s0, s1 = pt(6, -2), pt(62, -2)
        blades.append(p(f"M{fmt(s0[0])} {fmt(s0[1])} L{fmt(s1[0])} {fmt(s1[1])}", "none", 4.4, WOOD_DK))
    blades.append(c(hub[0], hub[1], 8, WOOD, 3.2))
    blades.append(c(hub[0], hub[1], 2.6, INK, 0))
    return {
        "base": ("windmill_base", svg(w, h, "".join(base))),
        "part": ("windmill_blades", svg(w, h, "".join(blades))),
        "size": [w, h], "foot": [75, 208], "part_pivot": [hub[0], hub[1]],
        "anim": "spin", "period": 3.0,
    }


# ── 4 · Mushroom Rings (bez pokreta) ───────────────────────────────────────────

CAP = "#B993CF"
CAP_LT = "#D7BFE6"
STEM = "#F6EBDD"


def mushroom(cx: float, foot: float, s: float) -> str:
    out = [p(f"M{fmt(cx - 6 * s)} {fmt(foot)} Q{fmt(cx - 7 * s)} {fmt(foot - 12 * s)} {fmt(cx - 5 * s)} {fmt(foot - 20 * s)} "
             f"H{fmt(cx + 5 * s)} Q{fmt(cx + 7 * s)} {fmt(foot - 12 * s)} {fmt(cx + 6 * s)} {fmt(foot)} Z", STEM, 2.6)]
    top = foot - 20 * s
    out.append(p(f"M{fmt(cx - 17 * s)} {fmt(top + 2 * s)} Q{fmt(cx - 16 * s)} {fmt(top - 17 * s)} {fmt(cx)} {fmt(top - 18 * s)} "
                 f"Q{fmt(cx + 16 * s)} {fmt(top - 17 * s)} {fmt(cx + 17 * s)} {fmt(top + 2 * s)} Z", CAP, 3))
    out.append(el(cx - 6 * s, top - 9 * s, 4.2 * s, 2.6 * s, CAP_LT, 0, rot=-20))
    for (dx, dy, r) in ((-9, -5, 2.6), (3, -11, 2.2), (10, -3, 2.4)):
        out.append(c(cx + dx * s, top + dy * s, r * s, STEM, 0))
    return "".join(out)


def mushroom_ring() -> dict:
    w, h = 150, 150
    body = [shadow(75, 124, 66, 18)]
    body.append(el(75, 120, 62, 17, "#8DB07C", 3.5))
    body.append(el(75, 118, 50, 11, "#A3C391", 0))
    for (x, y) in ((40, 120), (66, 124), (98, 118), (112, 124)):
        body.append(p(f"M{x} {y} l-3 -7 M{x + 4} {y} l2 -8", "none", 2.0, LEAF_DK))
    # zadnje gljive (manje, više) pa prednje (veće, niže) — krug gledan sprijeda
    for (x, foot, s) in ((44, 110, 0.78), (75, 104, 0.72), (106, 110, 0.78)):
        body.append(mushroom(x, foot, s))
    for (x, foot, s) in ((22, 128, 0.95), (128, 128, 0.95), (56, 138, 1.08), (96, 138, 1.08)):
        body.append(mushroom(x, foot, s))
    return {"base": ("mushroom_ring", svg(w, h, "".join(body))), "size": [w, h], "foot": [75, 140]}


# ── 5 · Bunting Flags (zastavice vijore oko konopca) ──────────────────────────

FLAGS = ["#E39A8B", "#9CC3A2", "#C7A9DD", "#9DB8DE", "#EBC2A0"]


def bunting() -> dict:
    w, h = 150, 180
    rope_y0, sag = 58, 16
    base = [shadow(75, 172, 64, 7)]
    for x in (14, 136):
        base.append(stick(f"M{x} 170 V50", 7))
        base.append(c(x, 48, 5.5, WOOD_LT, 3))
    rope = f"M14 {rope_y0} Q75 {rope_y0 + sag * 2} 136 {rope_y0}"
    base.append(p(rope, "none", 3.0))
    part = []
    for i, col in enumerate(FLAGS):
        x = 30 + i * 22.5
        t = (x - 14) / 122.0
        y = rope_y0 + 2 * sag * 2 * t * (1 - t)  # kvadratna Bezier krivulja konopca
        part.append(p(f"M{fmt(x - 9)} {fmt(y)} L{fmt(x + 9)} {fmt(y)} L{fmt(x)} {fmt(y + 26)} Z", col, 3))
    return {
        "base": ("bunting_base", svg(w, h, "".join(base))),
        "part": ("bunting_flags", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [75, 172], "part_pivot": [75, rope_y0 + sag],
        "anim": "flutter", "amp": 6.0, "period": 1.2,
    }


# ── 6 · Crystal Posts (odsjaj svake 2 s) ──────────────────────────────────────

CRYSTAL = "#A9DCD6"
CRYSTAL_LT = "#DDF3F0"
CRYSTAL_2 = "#BFB0E8"
CRYSTAL_2_LT = "#E4DCF8"


def crystal(pts: list, fill: str, lt: str) -> str:
    d = "M" + " L".join(f"{fmt(x)} {fmt(y)}" for x, y in pts) + " Z"
    (x0, y0), (x1, y1), (x2, y2) = pts[0], pts[1], pts[2]
    shine = f"M{fmt((x0 + x1) / 2)} {fmt((y0 + y1) / 2)} L{fmt(x1)} {fmt(y1 + 8)} L{fmt((x1 + x2) / 2 - 2)} {fmt((y1 + y2) / 2 + 6)} Z"
    return p(d, fill, 3.2) + p(shine, lt, 0)


def crystal_post() -> dict:
    w, h = 150, 220
    glint = (90, 44)
    base = [shadow(75, 210, 42, 8)]
    base.append(p("M46 208 L50 128 Q75 118 100 128 L104 208 Z", STONE, 4))
    base.append(p("M52 150 Q75 144 98 150 M51 180 Q75 174 99 180", "none", 2.4, STONE_DK))
    base.append(el(66, 160, 5, 3, STONE_LT, 0))
    base.append(p("M56 128 L60 92 L72 98 L74 126 Z", CRYSTAL_2, 3.2))
    base.append(crystal([(62, 130), (74, 58), (84, 64), (88, 128)], CRYSTAL, CRYSTAL_LT))
    base.append(crystal([(80, 128), (92, 40), (104, 50), (98, 128)], CRYSTAL_2, CRYSTAL_2_LT))
    base.append(p("M96 128 L104 96 L114 104 L104 130 Z", CRYSTAL, 3.0))
    # odsjaj: zvjezdica s 4 kraka, mala (manja od sjaja coina)
    gx, gy = glint
    star = (f"M{gx} {gy - 15} Q{gx + 2.5} {gy - 2.5} {gx + 15} {gy} Q{gx + 2.5} {gy + 2.5} {gx} {gy + 15} "
            f"Q{gx - 2.5} {gy + 2.5} {gx - 15} {gy} Q{gx - 2.5} {gy - 2.5} {gx} {gy - 15} Z")
    part = [p(star, "#FFFFFF", 2.0, "#8E7FC4"), c(gx, gy, 2.6, "#F3EEFF", 0)]
    return {
        "base": ("crystal_post_base", svg(w, h, "".join(base))),
        "part": ("crystal_post_glint", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [75, 208], "part_pivot": [gx, gy],
        "anim": "glint", "period": 2.0, "glint_sec": 0.6,
    }


# ── ikona slota (stil slot_meadow / slot_album: 128, tinta 7, krem) ─────────────

def slot_icon() -> str:
    body = ('<path d="M18 112V34M110 112V34"/>'
            '<path d="M18 42Q64 74 110 42"/>'
            '<path d="M32 50l8 26 10-22Z" fill="#FFF8F0"/>'
            '<path d="M56 58l8 26 8-26Z" fill="#FFF8F0"/>'
            '<path d="M78 54l10 22 8-26Z" fill="#FFF8F0"/>')
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128" fill="none" '
            'stroke="#2D3436" stroke-width="7" stroke-linecap="round" stroke-linejoin="round">' + body + '</svg>\n')


DECOR = {
    "flower_arch": flower_arch,
    "paper_lanterns": paper_lanterns,
    "windmill": windmill,
    "mushroom_ring": mushroom_ring,
    "bunting": bunting,
    "crystal_post": crystal_post,
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    data: dict = {}
    for key, fn in DECOR.items():
        d = fn()
        name, text = d.pop("base")
        (OUT / f"{name}.svg").write_text(text, encoding="utf-8", newline="\n")
        entry = {"base": RES + name + ".svg"}
        if "part" in d:
            pname, ptext = d.pop("part")
            (OUT / f"{pname}.svg").write_text(ptext, encoding="utf-8", newline="\n")
            entry["part"] = RES + pname + ".svg"
        entry.update(d)
        entry.setdefault("anim", "none")
        data[key] = entry
    icon = GAME / "assets" / "ui" / "wardrobe" / "slot_trail.svg"
    icon.write_text(slot_icon(), encoding="utf-8", newline="\n")
    doc = {
        "_comment": "Kozmetika paket 3 (Trail): crtež i pokret po ukrasu. Pravi scripts/art/trail_decor_gen.py; "
                    "pravila u docs/06-production/build-23/kozmetika-paket-3.md § 4-5.",
        "decor": data,
    }
    path = GAME / "data" / "cosmetics" / "trail_decor.json"
    path.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    print(f"[trail] {sum(1 + ('part' in v) for v in data.values())} SVG + ikona slota, trail_decor.json zapisan")


if __name__ == "__main__":
    main()
