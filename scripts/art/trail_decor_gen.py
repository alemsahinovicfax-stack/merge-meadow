#!/usr/bin/env python3
"""Kozmetika paket 3 (build 24 · Trail) + Trail v2 (sljedeći build) — art i podaci ukrasa pored staze.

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
Detalji: docs/06-production/build-24/kozmetika-3.md, docs/06-production/sljedeci-build/trail-ukrasi-v2.md
Trail v2: Mushroom Rings i Bunting Flags su izbačeni (povrat coina, cosmetics.json "retired").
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


# ══ Trail v2 (sljedeći build): 8 sezonskih ukrasa — po jedan za svaku sezonu ════════════
# Vide se samo u runu svoje sezone (cosmetics.json "season"). Isti stil kao paket 3: tinta, mirne
# boje, ništa zlatno ni žuto kao coin, jedan pokretni dio. Ne liče na prepreke svoje sezone
# (seasons_kit.json "obstacles"). Spec: docs/06-production/sljedeci-build/trail-ukrasi-v2.md § 6.

SHIRT = "#9DB8DE"
PATCH = "#E39A8B"
BURLAP = "#E8D6B4"
STRAW = "#D9C796"


# ── S1 · Meadow Scarecrows (Country Bloom; gornji dio se njiše oko prečke) ────────────────

def scarecrow() -> dict:
    w, h = 150, 220
    pivot = (75, 98)
    base = [shadow(75, 210, 40, 7)]
    base.append(stick("M75 208 V84", 8))
    base.append(p("M58 208 l6 -12 M92 208 l-6 -12 M66 208 l2 -15 M84 208 l-2 -15", "none", 2.4, LEAF_DK))
    part = [stick("M16 100 H134", 7)]
    for x, d in ((16, -1), (134, 1)):
        part.append(p(f"M{x} 100 l{d * 11} -7 M{x} 100 l{d * 13} 0 M{x} 100 l{d * 11} 7", "none", 3.0, STRAW))
        part.append(p(f"M{x} 100 l{d * 11} -7 M{x} 100 l{d * 13} 0 M{x} 100 l{d * 11} 7", "none", 1.2, WOOD_DK))
    part.append(p("M54 158 l-3 13 M64 158 l-1 15 M75 158 v13 M86 158 l1 15 M96 158 l3 13", "none", 3.2, STRAW))
    part.append(p("M44 92 L106 92 L116 112 L101 116 L103 158 L47 158 L49 116 L34 112 Z", SHIRT, 3.5))
    part.append(p("M84 124 h13 v13 h-13 Z", PATCH, 2.4))
    part.append(p("M49 142 H101", "none", 3.2, WOOD_DK))
    part.append(c(75, 70, 20, BURLAP, 3.2))
    part.append(p("M65 63 l6 6 M71 63 l-6 6 M79 63 l6 6 M85 63 l-6 6", "none", 2.4))
    part.append(p("M64 78 Q75 87 86 78", "none", 2.4))
    part.append(el(75, 53, 34, 7, WOOD, 3.2))
    part.append(p("M58 53 Q58 30 75 30 Q92 30 92 53 Z", WOOD, 3.2))
    part.append(p("M59 47 H91", "none", 4.2, "#C98F7A"))
    return {
        "base": ("scarecrow_base", svg(w, h, "".join(base))),
        "part": ("scarecrow_top", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [75, 208], "part_pivot": [pivot[0], pivot[1]],
        "anim": "sway", "amp": 3.5, "period": 2.6,
    }


# ── S2 · Little Icebergs (Frost Orchard; santa leda, odsjaj na vrhu) ─────────────────────

ICE = "#D7E8F6"
ICE_DK = "#B4CDE6"
ICE_LT = "#F2F8FD"
SNOW = "#FBFDFF"
ICE_RIM = "#A9C7E3"


def iceberg() -> dict:
    w, h = 150, 210
    glint = (80, 42)
    body = "M22 192 L34 120 L46 136 L70 46 L90 100 L104 86 L128 192 Z"
    base = [shadow(75, 200, 64, 8)]
    base.append(el(75, 194, 66, 12, ICE_RIM, 3.2))
    base.append(el(75, 191, 52, 6, "#CFE1F2", 0))
    base.append(p(body, ICE, 0))
    base.append(p("M70 46 L90 100 L96 122 L88 192 L72 192 L78 112 Z", ICE_DK, 0))
    base.append(p("M104 86 L128 192 L112 192 L110 140 Z", ICE_DK, 0))
    base.append(p("M34 120 L46 136 L40 192 L28 192 Z", ICE_DK, 0))
    base.append(p("M58 92 L64 74 M42 160 L48 140 M98 140 L102 124", "none", 3.2, ICE_LT))
    base.append(p("M70 46 L82 78 L77 72 L72 80 L67 73 L61 80 Z", SNOW, 2.4))
    base.append(p("M104 86 L108 104 L104 99 L100 104 L97 93 Z", SNOW, 2.2))
    base.append(p(body, "none", 4))
    base.append(p("M16 202 q8 -4 16 0 M118 202 q8 -4 16 0", "none", 2.2, "#7FA3C8"))
    gx, gy = glint
    star = (f"M{gx} {gy - 13} Q{gx + 2.2} {gy - 2.2} {gx + 13} {gy} Q{gx + 2.2} {gy + 2.2} {gx} {gy + 13} "
            f"Q{gx - 2.2} {gy + 2.2} {gx - 13} {gy} Q{gx - 2.2} {gy - 2.2} {gx} {gy - 13} Z")
    part = [p(star, "#FFFFFF", 2.0, "#7FA3C8"), c(gx, gy, 2.4, "#EEF5FC", 0)]
    return {
        "base": ("iceberg_base", svg(w, h, "".join(base))),
        "part": ("iceberg_glint", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [75, 198], "part_pivot": [gx, gy],
        "anim": "glint", "period": 2.4, "glint_sec": 0.6,
    }


# ── S3 · Firefly Jars (Lantern Meadow; tegla sa svicima na panju, svitac zatreperi) ──────

GLASS = "#DDEFF0"
FIREFLY = "#E3F3B0"
FIREFLY_DK = "#8FB07A"


def firefly_jar() -> dict:
    w, h = 150, 210
    blink = (86, 104)
    base = [shadow(75, 202, 54, 8)]
    base.append(p("M42 200 L47 146 H103 L108 200 Z", WOOD, 4))
    base.append(p("M56 166 v26 M94 162 v30", "none", 2.4, WOOD_DK))
    base.append(el(75, 146, 28, 8, WOOD_LT, 3.2))
    base.append(el(75, 146, 15, 4.5, "none", 1.8, WOOD_DK))
    jar = "M44 138 Q42 88 52 76 H98 Q108 88 106 138 Q106 145 98 145 H52 Q44 145 44 138 Z"
    base.append(p(jar, GLASS, 3.6))
    for (x, y, r) in ((62, 118, 12), (86, 104, 11), (82, 130, 10)):
        base.append(c(x, y, r, "#EEF8D2", 0))
        base.append(c(x, y, 4.4, FIREFLY, 1.8, FIREFLY_DK))
    base.append(p("M54 90 Q50 110 53 132", "none", 3.4, "#F7FCFC"))
    base.append(p("M50 76 V62 H100 V76 Z", STONE, 3.4))
    base.append(p("M50 69 H100", "none", 2.2, STONE_DK))
    base.append(p("M50 66 Q75 34 100 66", "none", 2.8))
    bx, by = blink
    star = (f"M{bx} {by - 14} Q{bx + 2.4} {by - 2.4} {bx + 14} {by} Q{bx + 2.4} {by + 2.4} {bx} {by + 14} "
            f"Q{bx - 2.4} {by + 2.4} {bx - 14} {by} Q{bx - 2.4} {by - 2.4} {bx} {by - 14} Z")
    part = [p(star, "#F7FCE8", 2.0, FIREFLY_DK), c(bx, by, 3.4, FIREFLY, 0)]
    return {
        "base": ("firefly_jar_base", svg(w, h, "".join(base))),
        "part": ("firefly_jar_blink", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [75, 200], "part_pivot": [bx, by],
        "anim": "glint", "period": 1.8, "glint_sec": 0.6,
    }


# ── S4 · Acorn Birdhouses (Amber Canopy; kućica-žir na stubu, bez pokreta) ───────────────

NUT = "#C98F5E"
NUT_LT = "#E2B88E"
ACORN_CAP = "#7F5A3C"
AUTUMN = "#E07B39"
AUTUMN_2 = "#F0A04B"


def acorn_house() -> dict:
    w, h = 150, 220
    body = [shadow(75, 210, 38, 7)]
    body.append(stick("M75 208 V130", 8))
    body.append(el(60, 178, 12, 5.5, AUTUMN, 2.4, rot=-30))
    body.append(el(90, 190, 11, 5, AUTUMN_2, 2.4, rot=25))
    body.append(p("M50 184 L70 172 M81 186 L99 194", "none", 1.6, WOOD_DK))
    body.append(p("M38 96 Q38 150 75 166 Q112 150 112 96 Z", NUT, 4))
    body.append(p("M50 112 Q52 140 70 154", "none", 3.2, NUT_LT))
    body.append(c(75, 120, 13, WOOD_DK, 3))
    body.append(c(75, 120, 8.5, INK, 0))
    body.append(c(75, 142, 3.6, WOOD_DK, 2.2))
    body.append(p("M30 100 Q30 62 75 56 Q120 62 120 100 Q75 110 30 100 Z", ACORN_CAP, 4))
    body.append(p("M42 70 L56 102 M56 62 L70 104 M72 58 L86 104 M90 60 L100 102 M104 66 L112 98", "none", 2.0, WOOD))
    body.append(p("M38 90 L60 64 M50 102 L82 58 M70 104 L104 62 M92 104 L116 76", "none", 2.0, WOOD))
    body.append(p("M30 100 Q30 62 75 56 Q120 62 120 100 Q75 110 30 100 Z", "none", 4))
    body.append(stick("M75 57 Q78 44 88 40", 5, WOOD_DK))
    return {"base": ("acorn_house", svg(w, h, "".join(body))), "size": [w, h], "foot": [75, 208]}


# ── S5 · Moon Chimes (Moonlit Warren; mjesec i zvjezdica se njišu na kuki) ──────────────

MOON = "#E9E6FF"
MOON_SH = "#C9C3F0"


def moon_chimes() -> dict:
    w, h = 150, 220
    hook = (104, 54)
    base = [shadow(48, 210, 30, 7)]
    base.append(p("M34 208 l8 -10 h12 l8 10 Z", WOOD_DK, 3.5))
    base.append(stick("M48 200 V60 Q48 34 76 34 Q104 34 104 48", 8))
    base.append(p("M104 46 v8", "none", 3.0))
    part = [p("M104 54 v10", "none", 2.4)]
    # cjevčice vise iza mjeseca (konac se vidi tek ispod donjeg ruba)
    for (x, y) in ((80, 128), (92, 134)):
        part.append(p(f"M{x} 100 V{y}", "none", 1.8))
        part.append(p(f"M{x - 3} {y} h6 v16 h-6 Z", MOON_SH, 2.0))
    crescent = "M106 62 C62 66 62 120 106 124 C84 112 84 74 106 62 Z"
    part.append(p(crescent, MOON, 3.4))
    part.append(p("M90 80 C80 92 80 100 88 112", "none", 3.0, MOON_SH))
    part.append(c(80, 86, 2.6, MOON_SH, 0))
    part.append(c(78, 104, 2.0, MOON_SH, 0))
    part.append(p("M106 124 L110 138", "none", 2.2))
    sx, sy, r1, r2 = 110, 150, 12, 5.2
    pts = []
    for i in range(10):
        a = math.radians(-90 + i * 36)
        rr = r1 if i % 2 == 0 else r2
        pts.append(f"{fmt(sx + math.cos(a) * rr)} {fmt(sy + math.sin(a) * rr)}")
    part.append(p("M" + " L".join(pts) + " Z", "#DCDDFF", 2.6))
    return {
        "base": ("moon_chimes_base", svg(w, h, "".join(base))),
        "part": ("moon_chimes_part", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [48, 208], "part_pivot": [hook[0], hook[1]],
        "anim": "sway", "amp": 5.0, "period": 2.4,
    }


# ── S6 · Tiny Lighthouses (Coral Tide Garden; svjetionik, svjetlo bljesne) ──────────────

CORAL = "#F59A8B"
CORAL_DK = "#C97F6B"
LAMP = "#DDF3F0"
SAND = "#F2D6BC"


def lighthouse() -> dict:
    w, h = 150, 220
    lamp = (75, 65)
    tower = "M54 186 L62 84 H88 L96 186 Z"

    def band(y0: float, y1: float) -> str:
        def xl(y: float) -> float:
            return 54 + 8 * (186 - y) / 102

        def xr(y: float) -> float:
            return 96 - 8 * (186 - y) / 102
        return (f"M{fmt(xl(y0))} {fmt(y0)} L{fmt(xr(y0))} {fmt(y0)} L{fmt(xr(y1))} {fmt(y1)} "
                f"L{fmt(xl(y1))} {fmt(y1)} Z")
    base = [shadow(75, 210, 58, 8)]
    base.append(p("M18 208 Q24 184 46 180 Q75 170 104 180 Q126 184 132 208 Z", SAND, 4))
    base.append(p("M30 197 q10 -6 20 0 M100 195 q10 -6 20 0", "none", 2.2, "#D8B898"))
    base.append(p(tower, CREAM, 0))
    base.append(p(band(168, 150), CORAL, 0))
    base.append(p(band(132, 114), CORAL, 0))
    base.append(p(tower, "none", 4))
    base.append(p("M68 186 V170 Q75 162 82 170 V186 Z", WOOD, 3))
    base.append(el(75, 100, 4, 6, LAMP, 2.4))
    base.append(p("M54 84 H96 V76 H54 Z", CORAL_DK, 3.2))
    base.append(p("M62 76 V54 H88 V76 Z", LAMP, 3.2))
    base.append(p("M75 54 V76", "none", 2.2))
    base.append(p("M58 56 Q75 30 92 56 Z", CORAL_DK, 3.4))
    base.append(c(75, 32, 3.5, CORAL_DK, 2.4))
    lx, ly = lamp
    star = (f"M{lx} {ly - 17} Q{lx + 3} {ly - 3} {lx + 17} {ly} Q{lx + 3} {ly + 3} {lx} {ly + 17} "
            f"Q{lx - 3} {ly + 3} {lx - 17} {ly} Q{lx - 3} {ly - 3} {lx} {ly - 17} Z")
    part = [p(star, "#FFFFFF", 2.0, "#6FA9B4"), c(lx, ly, 3.0, "#F2FBFA", 0)]
    return {
        "base": ("lighthouse_base", svg(w, h, "".join(base))),
        "part": ("lighthouse_light", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [75, 208], "part_pivot": [lx, ly],
        "anim": "glint", "period": 2.2, "glint_sec": 0.6,
    }


# ── S7 · Star Pinwheels (Starfall Glade; vjetrenjača-igračka, krug u 3 s) ────────────────

PIN_COLS = ["#C7A9DD", "#9DB8DE", "#F1A9B8", "#A9DCD6"]


def star_pinwheel() -> dict:
    w, h = 150, 220
    hub = (75, 84)
    rad = 50.0
    base = [shadow(75, 210, 30, 7)]
    base.append(stick("M75 208 V88", 7))
    base.append(p("M60 208 l5 -10 M90 208 l-5 -10", "none", 2.2, LEAF_DK))
    part = []
    for k in range(4):
        a = math.radians(-90 + 90 * k)
        tip = (hub[0] + math.cos(a) * rad, hub[1] + math.sin(a) * rad)
        side = (hub[0] + math.cos(a + math.radians(84)) * rad * 0.6, hub[1] + math.sin(a + math.radians(84)) * rad * 0.6)
        ctrl = (hub[0] + math.cos(a + math.radians(40)) * rad * 1.02, hub[1] + math.sin(a + math.radians(40)) * rad * 1.02)
        part.append(p(f"M{fmt(hub[0])} {fmt(hub[1])} L{fmt(tip[0])} {fmt(tip[1])} Q{fmt(ctrl[0])} {fmt(ctrl[1])} "
                      f"{fmt(side[0])} {fmt(side[1])} Z", PIN_COLS[k], 3.0))
        dot = (hub[0] + math.cos(a + math.radians(26)) * rad * 0.62, hub[1] + math.sin(a + math.radians(26)) * rad * 0.62)
        dx, dy = dot
        part.append(p(f"M{fmt(dx)} {fmt(dy - 5)} L{fmt(dx + 1.4)} {fmt(dy - 1.4)} L{fmt(dx + 5)} {fmt(dy)} "
                      f"L{fmt(dx + 1.4)} {fmt(dy + 1.4)} L{fmt(dx)} {fmt(dy + 5)} L{fmt(dx - 1.4)} {fmt(dy + 1.4)} "
                      f"L{fmt(dx - 5)} {fmt(dy)} L{fmt(dx - 1.4)} {fmt(dy - 1.4)} Z", "#FFF8F0", 0))
    part.append(c(hub[0], hub[1], 7, WOOD, 3))
    part.append(c(hub[0], hub[1], 2.4, INK, 0))
    return {
        "base": ("star_pinwheel_base", svg(w, h, "".join(base))),
        "part": ("star_pinwheel_blades", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [75, 208], "part_pivot": [hub[0], hub[1]],
        "anim": "spin", "period": 3.0,
    }


# ── S8 · Ember Braziers (Ember Fen; plamen treperi oko dna, žar preko njega) ────────────

FLAME = "#F08A6C"
FLAME_2 = "#F7B396"
FLAME_CORE = "#FFF1E6"
EMBER = "#E8805A"
EMBER_DK = "#C8643A"


def ember_brazier() -> dict:
    w, h = 150, 220
    pivot = (75, 118)
    base = [shadow(75, 210, 44, 7)]
    base.append(stick("M52 206 L66 134", 6, WOOD_DK))
    base.append(stick("M98 206 L84 134", 6, WOOD_DK))
    base.append(stick("M75 208 V138", 6, WOOD_DK))
    base.append(p("M38 118 H112 Q110 146 75 148 Q40 146 38 118 Z", STONE, 4))
    base.append(p("M46 130 Q75 138 104 130", "none", 2.4, STONE_DK))
    part = []
    part.append(p("M50 120 Q44 94 60 78 Q60 94 70 98 Q66 70 80 48 Q84 74 94 82 Q98 72 96 62 Q114 86 100 120 Z",
                  FLAME, 3.2))
    part.append(p("M60 120 Q58 102 68 92 Q70 104 78 106 Q76 88 84 76 Q88 94 96 102 Q100 112 92 120 Z", FLAME_2, 0))
    part.append(p("M70 120 Q68 110 76 102 Q80 110 86 112 Q88 118 84 120 Z", FLAME_CORE, 0))
    for (x, r, col) in ((52, 8, EMBER_DK), (66, 9.5, EMBER), (84, 9.5, EMBER_DK), (98, 8, EMBER)):
        part.append(c(x, 119, r, col, 2.6))
    part.append(c(62, 116, 2.4, FLAME_CORE, 0))
    part.append(c(88, 116, 2.4, FLAME_CORE, 0))
    return {
        "base": ("ember_brazier_base", svg(w, h, "".join(base))),
        "part": ("ember_brazier_flame", svg(w, h, "".join(part))),
        "size": [w, h], "foot": [75, 208], "part_pivot": [pivot[0], pivot[1]],
        "anim": "flutter", "amp": 7.0, "period": 0.9,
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
    "crystal_post": crystal_post,
    "scarecrow": scarecrow,
    "iceberg": iceberg,
    "firefly_jar": firefly_jar,
    "acorn_house": acorn_house,
    "moon_chimes": moon_chimes,
    "lighthouse": lighthouse,
    "star_pinwheel": star_pinwheel,
    "ember_brazier": ember_brazier,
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
