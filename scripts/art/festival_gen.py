"""Bloom festival art (E5, build 25): 6 festival flowers x T1/T2/T3, seed wreath, 3 reward icons,
Journal emblem, Journal ornament strip and the Journal page scene, all as SVG.

Run from repo root:  python scripts/art/festival_gen.py
Then import:         .\\scripts\\godot-import.ps1   (flowers and festival icons use svg/scale=2.0)
Plan:                docs/06-production/build-25/festival-plan.md

Same sticker recipe as scripts/art/flowers_gen.py (its helpers are loaded from that file, not
copied): one thick plum outline pass per group, then fills with thin inner strokes; T1 = sprout,
T2 = flower, T3 = faceted crystal with sparkles; rarity -> complexity (3 x 1 star, 2 x 2 stars,
1 x 3 stars). Art rules of design/ui-redesign/art: viewBox on the root, no rasters, filters,
masks, <text>, <style> or <use>; gradients only userSpaceOnUse; layer groups <g id="layer-...">.
"""
import math
import os
import random
import re

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
FLOWERS_OUT = os.path.join(REPO, "game", "assets", "sprites", "flowers")
FEST_OUT = os.path.join(REPO, "game", "assets", "festival")

# ---------- reuse the flower recipe (everything above BUILDERS in flowers_gen.py) ----------
_src = open(os.path.join(HERE, "flowers_gen.py"), encoding="utf-8").read()
_src = _src[: _src.index("\nBUILDERS = ")]
_src = re.sub(r"\nOUT = .*\n", "\n", _src)
_src = re.sub(r"\nos\.makedirs\(OUT.*\n", "\n", _src)
_fg = {"__name__": "flowers_gen_parts"}
exec(compile(_src, "flowers_gen.py", "exec"), _fg)  # noqa: S102 - our own repo file
F, S, DF, DS = _fg["F"], _fg["S"], _fg["DF"], _fg["DS"]
render_group, svg, tr, facet_flip = _fg["render_group"], _fg["svg"], _fg["tr"], _fg["facet_flip"]
p_petal, p_broad, p_crescent = _fg["p_petal"], _fg["p_broad"], _fg["p_crescent"]
p_ellipse, p_circle, p_poly, p_sparkle = _fg["p_ellipse"], _fg["p_circle"], _fg["p_poly"], _fg["p_sparkle"]
leaf, cotyledons, disc, gem, radial = _fg["leaf"], _fg["cotyledons"], _fg["disc"], _fg["gem"], _fg["radial"]
sparkle, glint = _fg["sparkle"], _fg["glint"]
tint, shade, mix, n = _fg["tint"], _fg["shade"], _fg["mix"], _fg["n"]
OVAL, POINTED, FLAME, BUD = _fg["OVAL"], _fg["POINTED"], _fg["FLAME"], _fg["BUD"]
PLUM, STEM, LEAF, GOLD, SW_OUT = _fg["PLUM"], _fg["STEM"], _fg["LEAF"], _fg["GOLD"], _fg["SW_OUT"]

INK = "2D3436"  # UI ink (journal emblems, wardrobe icons)

# Festival palette: the game's UiPalette pastels (pink FFCCD5 / F2899F, gold FFD56B, mint A8E6CF,
# lavender D4A5FF, peach FFB88C, cream FFF8F0), pushed one step deeper so T2 reads at 45-70 px.
PAL = {
    "ribbon_bell":    {"petal": "FFB0C4", "seed": "E8B3C2", "crystal": "F07FA6", "ribbon": "FFD56B"},
    "confetti_daisy": {"petals": ["FFB0C4", "FFE07A", "9EE0C4", "CDB4FF"], "center": "FFB88C",
                       "seed": "F1E2C2", "crystal": ["F07FA6", "F2C14E"]},
    "lantern_tuft":   {"petal": "FFAC78", "glow": "FFE3B8", "seed": "E6B78C", "crystal": "F59A4E"},
    "garland_rose":   {"petal": "F2899F", "center": "C9506E", "seed": "D98A9C", "crystal": "E85C86"},
    "parade_tulip":   {"petal": "C9A2F7", "stripe": "FFD56B", "seed": "BFA3E0", "crystal": "A877F0"},
    "crown_bloom":    {"back": "F2899F", "crown": "FFD050", "center": "F06C8E",
                       "jewels": ["9EE0C4", "CDB4FF", "FFFFFF"], "seed": "E3C25A",
                       "crystal": "F2B33D", "back_crystal": "F59AB6"},
}

FLOWERS = [  # id, display name (proposal from the Journal mockup data.js), rarity
    ("fest_ribbon_bell", "Ribbon Bell", 1),
    ("fest_confetti_daisy", "Confetti Daisy", 1),
    ("fest_lantern_tuft", "Lantern Tuft", 1),
    ("fest_garland_rose", "Garland Rose", 2),
    ("fest_parade_tulip", "Parade Tulip", 2),
    ("fest_crown_bloom", "Crown Bloom", 3),
]


# ---------- extra shapes ----------

def p_bell(W, H, half=False):
    """Hanging bell, attach point at origin, mouth down (+y)."""
    left = (f"M0,0 C{n(-W * 0.55)},0 {n(-W * 0.62)},{n(H * 0.45)} {n(-W * 0.7)},{n(H * 0.78)} "
            f"Q{n(-W * 1.04)},{n(H * 1.02)} {n(-W * 0.6)},{n(H)} Q{n(-W * 0.3)},{n(H * 0.9)} 0,{n(H * 0.97)}")
    if half:
        return left + "Z"
    return left + (f" Q{n(W * 0.3)},{n(H * 0.9)} {n(W * 0.6)},{n(H)} Q{n(W * 1.04)},{n(H * 1.02)} "
                   f"{n(W * 0.7)},{n(H * 0.78)} C{n(W * 0.62)},{n(H * 0.45)} {n(W * 0.55)},0 0,0Z")


def p_scallop(cx, cy, r, k=10, depth=0.13):
    pts = []
    for i in range(k + 1):
        a = math.radians(-90 + 360.0 * i / k)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d = f"M{n(pts[0][0])},{n(pts[0][1])}"
    for i in range(k):
        am = math.radians(-90 + 360.0 * (i + 0.5) / k)
        qx, qy = cx + r * (1 + depth * 2) * math.cos(am), cy + r * (1 + depth * 2) * math.sin(am)
        d += f" Q{n(qx)},{n(qy)} {n(pts[i + 1][0])},{n(pts[i + 1][1])}"
    return d + "Z"


def p_rrect(x0, y0, x1, y1, r):
    return (f"M{n(x0 + r)},{n(y0)} L{n(x1 - r)},{n(y0)} A{n(r)},{n(r)} 0 0,1 {n(x1)},{n(y0 + r)} "
            f"L{n(x1)},{n(y1 - r)} A{n(r)},{n(r)} 0 0,1 {n(x1 - r)},{n(y1)} L{n(x0 + r)},{n(y1)} "
            f"A{n(r)},{n(r)} 0 0,1 {n(x0)},{n(y1 - r)} L{n(x0)},{n(y0 + r)} A{n(r)},{n(r)} 0 0,1 {n(x0 + r)},{n(y0)}Z")


def p_pennant(x, y, w, h, a=0):
    """Bunting flag hanging from (x, y) on a string."""
    ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))

    def rot(px, py):
        return x + px * ca - py * sa, y + px * sa + py * ca
    return p_poly([rot(-w / 2, 0), rot(w / 2, 0), rot(0, h)])


def bow(x, y, col, s=1.0, ow=4.2):
    """Ribbon bow: two loops, two tails, a knot."""
    loops = [F(p_petal(3 * s, 24 * s, 10 * s, **OVAL), col, tr(x, y, a), ow=ow,
               det=[DF(p_petal(9 * s, 21 * s, 5 * s, **OVAL), tint(col, 0.45))]) for a in (-64, 64)]
    tails = [F(p_petal(2 * s, 21 * s, 5.5 * s, **FLAME), col, tr(x, y + 2 * s, a), ow=ow) for a in (-158, 158)]
    return tails + loops + [disc(x, y, 5.5 * s, col, ow=ow)]


def blossom5(x, y, r, col, tier=2, ow=3.6, center=None):
    parts = radial(x, y, 5, p_petal(r * 0.18, r, r * 0.42, **OVAL), p_petal(r * 0.18, r, r * 0.42, half=True, **OVAL),
                   col, tier, offset=random.Random(int(x * 7 + y)).uniform(0, 72))
    for p in parts:
        p["ow"] = ow
    c = center or ("F2A61A" if tier == 2 else tint(col, 0.4))
    parts.append(disc(x, y, r * 0.3, c, ow=ow * 0.8) if tier == 2 else gem(x, y, r * 0.34, c, 6, ow=ow * 0.8))
    return parts


def confetti(x, y, s, col, kind, ang=0, ow=2.6):
    if kind == 0:
        return F(p_circle(x, y, s), col, ow=ow)
    if kind == 1:
        return F(p_poly([(-s, -s * 0.55), (s, -s * 0.55), (s, s * 0.55), (-s, s * 0.55)]), col, tr(x, y, ang), ow=ow)
    return F(p_poly([(0, -s * 1.1), (s, s * 0.7), (-s, s * 0.7)]), col, tr(x, y, ang), ow=ow)


# ---------- RIBBON BELL (1 star) ----------

BELLS = ((136, 98, 8, 15, 31), (170, 94, -2, 18, 37), (206, 112, -10, 13, 27))  # x, y, tilt, W, H

def ribbon_bell(tier):
    p = PAL["ribbon_bell"]
    if tier == 1:
        g1 = [S("M128,244 C125,222 131,190 128,166 C126,148 136,136 148,138", STEM, 8, ow=5)] + cotyledons(210)
        bud = F(p_bell(11, 24), p["seed"], tr(150, 140, -8), ow=5,
                det=[DF(p_bell(11, 24, True), tint(p["seed"], 0.35))])
        return svg(render_group(g1) + render_group([bud]) + render_group(bow(128, 178, p["ribbon"], 0.62, ow=3.6)))
    col = p["petal"] if tier == 2 else p["crystal"]
    rib = p["ribbon"] if tier == 2 else GOLD
    body = render_group([S("M128,244 C122,206 134,160 126,120 C120,90 150,66 182,76 C198,81 206,94 204,108", STEM, 8),
                         S("M140,82 C138,88 138,94 139,100", STEM, 4.5), S("M168,74 C170,82 170,90 168,96", STEM, 4.5),
                         S("M204,106 L204,114", STEM, 4.5),
                         leaf(128, 214, -32, 44, 18), leaf(127, 224, -150, 38, 16)])
    bells = []
    for (x, y, a, W, H) in BELLS:
        if tier == 2:
            det = [DF(p_crescent(W * 0.9, -H * 0.9), tint(col, 0.45)),
                   DF(p_ellipse(0, H * 0.95, W * 0.42, H * 0.07), shade(col, 0.32))]
        else:
            det = [DF(p_bell(W, H, True), tint(col, 0.45)),
                   DS(f"M0,{n(H * 0.08)} L0,{n(H * 0.9)}", shade(col, 0.3), 1.6, 0.6),
                   DS(f"M{n(-W * 0.62)},{n(H * 0.62)} L{n(W * 0.62)},{n(H * 0.62)}", shade(col, 0.3), 1.6, 0.5)]
        bells.append(F(p_bell(W, H), col, tr(x, y, a), det=det))
    clappers = [disc(x + 1.5, y + H + 3, 4.2, rib, ow=3.2) for (x, y, a, W, H) in
                BELLS]
    body += render_group(clappers) + render_group(bells) + render_group(bow(128, 166, rib, 0.95))
    if tier == 3:
        oc = shade(col, 0.5)
        body += glint(160, 112, 8) + sparkle(86, 92, 11, oc) + sparkle(222, 152, 9, oc)
    return svg(body)


# ---------- CONFETTI DAISY (1 star) ----------

def confetti_daisy(tier):
    p = PAL["confetti_daisy"]
    if tier == 1:
        g1 = [S("M128,244 C125,222 131,196 128,170", STEM, 8, ow=5)] + cotyledons(208)
        bud = F(p_petal(0, 52, 21, **BUD), p["seed"], tr(128, 176), ow=5,
                det=[DF(p_petal(29, 52.7, 12, bk=1.25, by=0.1, tk=0.95, ty=0.2), p["petals"][0]),
                     DS("M-7,-34 L-9,-46", p["petals"][1], 3.4), DS("M7,-34 L9,-46", p["petals"][2], 3.4)])
        dots = [confetti(96, 150, 4, p["petals"][1], 0, ow=2.4), confetti(162, 140, 4, p["petals"][3], 1, 30, ow=2.4)]
        return svg(render_group(g1) + render_group([bud]) + render_group(dots))
    body = render_group([S("M128,244 C124,212 133,170 128,112", STEM, 8), leaf(128, 206, -35, 42, 17),
                         leaf(127, 222, -146, 34, 14)])
    cols = p["petals"] if tier == 2 else [p["crystal"][0], p["crystal"][1], tint(p["crystal"][0], 0.25),
                                          tint(p["crystal"][1], 0.2)]
    petals = []
    for i in range(12):
        a = 360.0 * i / 12
        c = cols[i % 4]
        d = p_petal(14, 60, 11, **OVAL)
        if tier == 3:
            petals.append(F(d, c, tr(128, 108, a, flipx=facet_flip(a)), det=[DF(p_petal(14, 60, 11, half=True, **OVAL), tint(c, 0.45))]))
        else:
            petals.append(F(d, c, tr(128, 108, a), det=[DS("M0,-20 L0,-50", shade(c, 0.18), 2.2, 0.5)]))
    body += render_group(petals)
    if tier == 2:
        body += render_group([disc(128, 108, 19, p["center"])])
        bits = [(62, 74, 5.5, 0, 0, 0), (200, 66, 5.5, 2, 1, 20), (188, 160, 5, 3, 2, 10),
                (58, 150, 5, 1, 1, -25), (212, 118, 4.5, 0, 0, 0)]
    else:
        body += render_group([gem(128, 108, 20, tint(p["crystal"][1], 0.15), 8)])
        bits = [(62, 74, 5, 0, 2, 0), (188, 160, 5, 3, 1, 10), (58, 150, 4.5, 1, 2, -25)]
    body += render_group([confetti(x, y, s, cols[c], k, a) for (x, y, s, c, k, a) in bits])
    if tier == 3:
        oc = shade(p["crystal"][0], 0.5)
        body += glint(104, 60, 8) + sparkle(198, 58, 11, oc) + sparkle(210, 120, 8, oc)
    return svg(body)


# ---------- LANTERN TUFT (1 star) ----------

def tuft(cx, base, h, ow=SW_OUT, col=LEAF, k=5):
    blades = []
    for i in range(k):
        t = (i - (k - 1) / 2) / max(1, (k - 1) / 2)
        a = -90 + t * 38
        L = h * (1.0 - 0.28 * abs(t))
        x = cx + t * 10
        blades.append(F(p_petal(0, L, 7.5, **FLAME), shade(col, 0.08) if i % 2 else col, tr(x, base, a + 90), ow=ow,
                        det=[DF(p_petal(0, L, 7.5, half=True, **FLAME), tint(col, 0.28))]))
    return blades


def pompom(cx, cy, r, col, glow, tier, ow=SW_OUT):
    if tier == 3:
        return [gem(cx, cy, r, col, 8, ow=ow)]
    det = [DF(p_circle(cx - r * 0.12, cy - r * 0.1, r * 0.66), glow, 0.85),
           DS(f"M{n(cx)},{n(cy - r * 0.92)} Q{n(cx - r * 0.62)},{n(cy)} {n(cx)},{n(cy + r * 0.92)}", shade(col, 0.25), 2.2, 0.6),
           DS(f"M{n(cx)},{n(cy - r * 0.92)} Q{n(cx + r * 0.62)},{n(cy)} {n(cx)},{n(cy + r * 0.92)}", shade(col, 0.25), 2.2, 0.6),
           DF(p_circle(cx - r * 0.38, cy - r * 0.4, r * 0.16), "FFFFFF", 0.85)]
    cap = F(p_rrect(cx - r * 0.3, cy - r * 1.18, cx + r * 0.3, cy - r * 0.86, 2.5), shade(col, 0.4), ow=ow * 0.7)
    return [F(p_scallop(cx, cy, r, 10, 0.08), col, det=det, ow=ow), cap]


def lantern_tuft(tier):
    p = PAL["lantern_tuft"]
    if tier == 1:
        g1 = [S("M128,232 C126,210 130,190 128,170", STEM, 5.5, ow=4.5)]
        return svg(render_group(tuft(128, 244, 46, ow=5, k=3)) + render_group(g1)
                   + render_group(pompom(128, 160, 15, p["seed"], tint(p["seed"], 0.5), 2, ow=5)))
    col = p["petal"] if tier == 2 else p["crystal"]
    stems = [S("M128,236 C126,196 132,150 128,120", STEM, 6), S("M120,238 C110,206 92,178 84,150", STEM, 5.5),
             S("M136,238 C150,210 166,190 176,160", STEM, 5.5)]
    body = render_group(stems)
    heads = []
    for (x, y, r) in ((128, 104, 24), (82, 136, 18), (178, 146, 17)):
        heads += pompom(x, y, r, col if tier == 3 or r == 24 else shade(col, 0.06), p["glow"], tier)
    body += render_group(heads) + render_group(tuft(128, 246, 64, k=5))
    if tier == 3:
        oc = shade(col, 0.5)
        body += glint(118, 92, 8) + sparkle(64, 96, 10, oc) + sparkle(204, 112, 11, oc)
    return svg(body)


# ---------- GARLAND ROSE (2 stars) ----------

def rose(cx, cy, r, col, tier, ow=SW_OUT):
    parts = radial(cx, cy, 5, p_broad(r * 0.1, r, r * 0.52), p_broad(r * 0.1, r, r * 0.52, True), col, tier,
                   offset=18)
    for pp in parts:
        pp["ow"] = ow
    if tier == 3:
        parts.append(gem(cx, cy, r * 0.48, tint(col, 0.2), 6, ow=ow))
        return parts
    inner = shade(col, 0.1)
    spiral = (f"M{n(cx - r * 0.3)},{n(cy + r * 0.06)} Q{n(cx - r * 0.3)},{n(cy - r * 0.36)} {n(cx + r * 0.04)},{n(cy - r * 0.34)} "
              f"Q{n(cx + r * 0.36)},{n(cy - r * 0.28)} {n(cx + r * 0.28)},{n(cy + r * 0.08)} "
              f"Q{n(cx + r * 0.14)},{n(cy + r * 0.3)} {n(cx - r * 0.06)},{n(cy + r * 0.18)} "
              f"Q{n(cx - r * 0.18)},{n(cy + r * 0.02)} {n(cx - r * 0.02)},{n(cy - r * 0.1)}")
    parts.append(F(p_circle(cx, cy, r * 0.5), inner, ow=ow,
                   det=[DS(spiral, PAL["garland_rose"]["center"], 2.6, 0.9),
                        DF(p_circle(cx - r * 0.22, cy - r * 0.24, r * 0.1), tint(col, 0.55), 0.9)]))
    return parts


def garland_rose(tier):
    p = PAL["garland_rose"]
    if tier == 1:
        g1 = [S("M128,244 C125,222 131,196 128,172", STEM, 7.5, ow=5),
              S("M129,206 C146,204 152,190 144,184 C138,180 133,188 139,191", STEM, 3.2, ow=3)] + cotyledons(222, 34, 17)
        c = p["seed"]
        bud = F(p_petal(0, 44, 16, **FLAME), c, tr(128, 176), ow=5, det=[DF(p_crescent(16, 44), tint(c, 0.4))])
        sep = F(p_petal(0, 16, 7, **POINTED), LEAF, tr(128, 178, -150), ow=3.5)
        sep2 = F(p_petal(0, 16, 7, **POINTED), LEAF, tr(128, 178, 150), ow=3.5)
        return svg(render_group(g1) + render_group([bud]) + render_group([sep, sep2]))
    col = p["petal"] if tier == 2 else p["crystal"]
    vine_c = STEM if tier == 2 else mix(STEM, GOLD, 0.55)
    body = render_group([S("M128,244 C124,216 130,186 128,150", STEM, 8),
                         S("M44,96 C70,158 186,158 212,96", vine_c, 6.5),
                         S("M44,96 C40,84 46,74 56,76", vine_c, 4), S("M212,96 C216,84 210,74 200,76", vine_c, 4),
                         leaf(128, 214, -30, 40, 16), leaf(127, 226, -152, 34, 14),
                         leaf(84, 136, -152, 30, 13), leaf(172, 136, -28, 30, 13),
                         leaf(64, 120, 120, 26, 11), leaf(192, 120, 60, 26, 11)])
    roses = rose(46, 92, 24, col, tier) + rose(210, 92, 24, col, tier) + rose(128, 140, 30, col, tier)
    body += render_group(roses)
    buds = [F(p_petal(0, 22, 9, **FLAME), col, tr(x, y, a), ow=4.2, det=[DF(p_crescent(9, 22), tint(col, 0.4))])
            for (x, y, a) in ((90, 150, -150), (166, 150, 150))]
    body += render_group(buds)
    if tier == 3:
        oc = shade(col, 0.5)
        body += glint(118, 128, 8) + sparkle(128, 64, 11, oc) + sparkle(84, 196, 9, oc) + sparkle(180, 196, 9, oc)
    return svg(body)


# ---------- PARADE TULIP (2 stars) ----------

def tulip_head(cx, cy, s, col, stripe, tier, lean=0):
    back = shade(col, 0.16)
    parts = []
    for a, W, H, c in ((-20, 28, 72, back), (20, 28, 72, back), (0, 32, 80, col)):
        W, H = W * s, H * s
        d = p_petal(0, H, W, **FLAME)
        if tier == 2:
            det = [DS(f"M0,{n(-H * 0.1)} Q{n(W * 0.12)},{n(-H * 0.5)} 0,{n(-H * 0.86)}", stripe, 3.4 * s + 0.6),
                   DS(f"M{n(-W * 0.42)},{n(-H * 0.22)} Q{n(-W * 0.62)},{n(-H * 0.55)} {n(-W * 0.36)},{n(-H * 0.8)}", stripe, 2.6 * s + 0.4, 0.9),
                   DS(f"M{n(W * 0.42)},{n(-H * 0.22)} Q{n(W * 0.62)},{n(-H * 0.55)} {n(W * 0.36)},{n(-H * 0.8)}", stripe, 2.6 * s + 0.4, 0.9)]
            if a == 0:
                det.insert(0, DF(p_crescent(W, H), tint(c, 0.4)))
            parts.append(F(d, c, tr(cx, cy, a + lean), det=det))
        else:
            parts.append(F(d, c, tr(cx, cy, a + lean, flipx=facet_flip(a + lean)),
                           det=[DF(p_petal(0, H, W, half=True, **FLAME), tint(c, 0.42)),
                                DS(f"M0,0 L0,{n(-H)}", stripe, 2.2, 0.8)]))
    return parts


def parade_tulip(tier):
    p = PAL["parade_tulip"]
    if tier == 1:
        g1 = [S("M128,244 C126,222 130,200 128,178", STEM, 8, ow=5),
              leaf(126, 243, -120, 74, 16, ow=5), leaf(130, 243, -58, 68, 15, ow=5)]
        c = p["seed"]
        bud = F(p_petal(0, 60, 20, **FLAME), c, tr(128, 182), ow=5,
                det=[DF(p_crescent(20, 60), tint(c, 0.4)), DS("M0,-8 Q3,-30 0,-50", p["stripe"], 3.4)])
        return svg(render_group(g1) + render_group([bud]))
    col = p["petal"] if tier == 2 else p["crystal"]
    stripe = p["stripe"] if tier == 2 else tint(GOLD, 0.2)
    body = render_group([S("M140,244 C138,214 146,182 144,146", STEM, 9), S("M120,244 C116,218 100,196 92,176", STEM, 7),
                         leaf(136, 242, -116, 96, 19), leaf(142, 242, -64, 84, 17), leaf(118, 236, -150, 52, 14)])
    body += render_group(tulip_head(92, 174, 0.62, shade(col, 0.04), stripe, tier, lean=-16))
    body += render_group(tulip_head(144, 144, 1.0, col, stripe, tier))
    if tier == 3:
        oc = shade(col, 0.5)
        body += glint(132, 98, 9) + sparkle(204, 92, 12, oc) + sparkle(64, 106, 10, oc)
    return svg(body)


# ---------- CROWN BLOOM (3 stars) ----------

def crown_bloom(tier):
    p = PAL["crown_bloom"]
    if tier == 1:
        g1 = [S("M128,244 C125,222 131,194 128,170", STEM, 8, ow=5)] + cotyledons(212, 38, 19)
        c = p["seed"]
        tips = [F(p_petal(2, 26, 8, **POINTED), c, tr(128, 166, a), ow=4.5,
                  det=[DF(p_petal(2, 26, 8, half=True, **POINTED), tint(c, 0.35))]) for a in (-34, 34, 0)]
        band = F(p_rrect(114, 160, 142, 174, 6), shade(c, 0.1), ow=4.5,
                 det=[DF(p_circle(121, 167, 2.6), p["jewels"][0]), DF(p_circle(128, 167, 2.6), p["jewels"][1]),
                      DF(p_circle(135, 167, 2.6), p["center"])])
        return svg(render_group(g1) + render_group(tips + [band]))
    back = p["back"] if tier == 2 else p["back_crystal"]
    crown = p["crown"] if tier == 2 else p["crystal"]
    cx, cy = 128, 108
    body = render_group([S("M128,244 C121,208 135,166 128,118", STEM, 11),
                         S("M126,190 C104,176 88,170 70,170", STEM, 5), S("M131,176 C152,160 170,154 188,156", STEM, 5),
                         leaf(129, 204, -24, 64, 26), leaf(127, 222, -156, 56, 23)])
    side = blossom5(68, 166, 15, back, tier, ow=4) + blossom5(190, 152, 14, back, tier, ow=4)
    body += render_group(side)
    backs = radial(cx, cy, 10, p_petal(18, 64, 14, **OVAL), p_petal(18, 64, 14, half=True, **OVAL), back, tier, offset=18)
    body += render_group(backs)
    fan = []
    for a in (-64, -32, 0, 32, 64):
        L = 74 if a == 0 else (68 if abs(a) == 32 else 58)
        d = p_petal(10, L, 13, **POINTED)
        if tier == 2:
            fan.append(F(d, crown, tr(cx, cy, a), det=[DF(p_petal(10, L, 13, half=True, **POINTED), tint(crown, 0.35)),
                                                         DF(p_circle(0, -(L - 9), 4.4), p["jewels"][abs(a) // 32 % 3])]))
        else:
            fan.append(F(d, crown, tr(cx, cy, a, flipx=facet_flip(a)),
                         det=[DF(p_petal(10, L, 13, half=True, **POINTED), tint(crown, 0.45)),
                              DS(f"M0,-10 L0,{n(-L)}", shade(crown, 0.3), 1.6, 0.6)]))
    body += render_group(fan)
    if tier == 2:
        jewels = []
        for i in range(8):
            a = math.radians(-90 + 45 * i + 22.5)
            jewels.append(F(p_circle(cx + 27 * math.cos(a), cy + 27 * math.sin(a), 5.2), p["jewels"][i % 2], ow=3.2,
                            det=[DF(p_circle(cx + 27 * math.cos(a) - 1.6, cy + 27 * math.sin(a) - 1.6, 1.8), "FFFFFF", 0.9)]))
        body += render_group([F(p_circle(cx, cy, 31), shade(crown, 0.08), ow=SW_OUT,
                                det=[DF(p_circle(cx - 2, cy - 2, 26), tint(crown, 0.12))])])
        body += render_group(jewels) + render_group([disc(cx, cy, 17, p["center"])])
    else:
        body += render_group([gem(cx, cy, 31, tint(crown, 0.12), 8)])
        oc = shade(crown, 0.55)
        body += (glint(104, 58, 9) + glint(150, 96, 6) + sparkle(56, 60, 11, oc) + sparkle(206, 62, 12, oc)
                 + sparkle(214, 196, 9, oc) + sparkle(40, 200, 9, oc))
    return svg(body)


BUILDERS = {"fest_ribbon_bell": ribbon_bell, "fest_confetti_daisy": confetti_daisy,
            "fest_lantern_tuft": lantern_tuft, "fest_garland_rose": garland_rose,
            "fest_parade_tulip": parade_tulip, "fest_crown_bloom": crown_bloom}


def inner(svg_text):
    """Body of a generated <svg> (to embed with a transform)."""
    return svg_text[svg_text.index(">") + 1: svg_text.rindex("</svg>")]


def embed(svg_text, x, y, s):
    return f'<g transform="matrix({n(s)} 0 0 {n(s)} {n(x)} {n(y)})">{inner(svg_text)}</g>'


# ---------- seed wreath (run pickup overlay) ----------

def seed_wreath():
    """Static ring drawn around a festival seed in runs (and on its Arena chip).
    Centre (128,128); keep-clear radius 64 for the seed itself; outer radius ~108."""
    cols = ["FFB0C4", "FFF3D6", "FFD56B", "CDB4FF"]
    ring = [S(p_circle(128, 128, 76), STEM, 7, ow=4.2)]
    leaves = []
    for i in range(8):
        a = 360.0 * i / 8 + 22.5
        rad = math.radians(a - 90)
        x, y = 128 + 76 * math.cos(rad), 128 + 76 * math.sin(rad)
        leaves.append(F(_fg["p_leaf"](24, 9), LEAF, tr(x, y, a + 60), ow=3.8,
                        det=[DF(_fg["p_leaf_top"](24, 9), tint(LEAF, 0.3))]))
    petals = []
    for i in range(16):
        a = 360.0 * i / 16
        c = cols[i % 4]
        petals.append(F(p_petal(70, 106, 11, **OVAL), c, tr(128, 128, a), ow=4.2,
                        det=[DF(p_petal(74, 102, 5.5, **OVAL), tint(c, 0.5))]))
    dots = [F(p_circle(128 + 72 * math.cos(math.radians(360 * i / 16 + 11.25 - 90)),
                       128 + 72 * math.sin(math.radians(360 * i / 16 + 11.25 - 90)), 4.2), "FFD56B", ow=2.6)
            for i in range(16)]
    body = '<g id="layer-wreath">' + render_group(petals) + render_group(ring + leaves) + render_group(dots) + "</g>"
    body += '<g id="layer-fx">' + sparkle(206, 40, 10, shade("FFD56B", 0.5)) + sparkle(46, 214, 8, shade("FFB0C4", 0.5)) + "</g>"
    return svg(body)


# ---------- reward icons (Journal reward track, Shop, Wardrobe) ----------

def reward_album():
    """Festival Album (journal_frame): the Bloom Album with bunting and a confetti daisy."""
    cover, spine, page = "F7A8BC", "E77F9C", "FFF8F0"
    parts = [F(p_rrect(66, 44, 214, 222, 16), page, ow=SW_OUT),
             F(p_rrect(46, 36, 202, 216, 18), cover, ow=SW_OUT,
               det=[DF(p_rrect(46, 36, 78, 216, 14), spine), DS("M78,40 L78,212", shade(cover, 0.35), 2.4, 0.7),
                    DF(p_rrect(92, 54, 192, 66, 6), tint(cover, 0.35))])]
    corners = [F(p_poly([(202, 172), (202, 216), (158, 216)]), GOLD, ow=4, det=[DF(p_poly([(198, 182), (198, 212), (168, 212)]), tint(GOLD, 0.35))]),
               F(p_poly([(202, 80), (202, 36), (158, 36)]), GOLD, ow=4, det=[DF(p_poly([(198, 70), (198, 40), (168, 40)]), tint(GOLD, 0.35))])]
    bunt_cols = ["FFD56B", "9EE0C4", "FFF3D6", "CDB4FF", "FFD56B"]
    flags = []
    for i, x in enumerate((96, 118, 140, 162, 184)):
        y = 78 + 7 * math.sin(math.pi * (x - 84) / 112)
        flags.append(F(p_pennant(x, y, 18, 22), bunt_cols[i], ow=3.4))
    string = [S("M84,76 Q140,96 196,76", "8C5A6E", 2.6, ow=2.4)]
    rib = [F("M168,206 L190,206 L190,244 L179,234 L168,244Z", "FFD56B", ow=4.2,
             det=[DF("M168,206 L178,206 L178,236 L168,244Z", tint("FFD56B", 0.35))])]
    body = render_group(rib) + render_group(parts) + render_group(corners) + render_group(string) + render_group(flags)
    body += embed(confetti_daisy(2), 76, 82, 0.5)
    body += sparkle(222, 32, 10, shade(GOLD, 0.5))
    return svg('<g id="layer-icon">' + body + "</g>")


def tinted(c, mult):
    r, g, b = _fg["_rgb"](c)
    return _fg["_hex"]([r * mult[0], g * mult[1], b * mult[2]])


PETAL_TINT = [1.06, 0.93, 1.02]  # same value as cosmetics.json meadow_petal look.tint


def reward_meadow():
    """Petal Meadow (meadow_bg tint): a Country Bloom meadow window with the festival tint applied
    the way Godot modulate does it (colour x multiplier), plus drifting petals."""
    m = PETAL_TINT
    x0, y0, x1, y1, r = 34, 40, 222, 220, 26
    tile = p_rrect(x0, y0, x1, y1, r)
    sky = "FFE6EE"  # festival sky (the tint only touches the meadow)
    oc = shade(tinted("B4D497", m), 0.5)
    body = f'<path d="{tile}" fill="#{oc}" stroke="#{oc}" stroke-width="{n(SW_OUT * 2)}" stroke-linejoin="round"/>'
    body += f'<path d="{tile}" fill="#{sky}"/>'
    body += f'<path d="{p_circle(176, 82, 18)}" fill="#{tinted("FBFCF4", m)}"/>'
    body += f'<path d="M58,92 Q70,80 84,90 Q96,82 106,94 Z" fill="#{tinted("FBFCF4", m)}"/>'
    hills = [("D3E7C0", f"M{x0},124 C70,104 104,112 132,118 C164,124 192,100 {x1},108 L{x1},160 L{x0},160Z"),
             ("C3DDA8", f"M{x0},146 C76,128 120,136 150,142 C180,148 204,132 {x1},134 L{x1},172 L{x0},172Z"),
             ("B4D497", f"M{x0},166 C80,152 150,156 {x1},150 L{x1},194 L{x0},194Z")]
    for c, d in hills:
        body += f'<path d="{d}" fill="#{tinted(c, m)}"/>'
    ground = f"M{x0},180 L{x1},180 L{x1},{y1 - r} A{r},{r} 0 0,1 {x1 - r},{y1} L{x0 + r},{y1} A{r},{r} 0 0,1 {x0},{y1 - r}Z"
    body += f'<path d="{ground}" fill="#{tinted("C3E0A8", m)}"/>'
    body += (f'<path d="M58,188 L196,188 M70,202 L186,202" fill="none" stroke="#{tinted("ACD18F", m)}" '
             f'stroke-width="5" stroke-linecap="round"/>')
    body += f'<path d="{tile}" fill="none" stroke="#{shade(tinted("B4D497", m), 0.34)}" stroke-width="{n(_fg["SW_IN"])}"/>'
    flowers = blossom5(66, 176, 9, "FFB0C4", 2, ow=3) + blossom5(196, 170, 8, "FFF3D6", 2, ow=3) + blossom5(132, 196, 8, "CDB4FF", 2, ow=3)
    petals = [F(p_petal(0, 20, 8, **OVAL), c, tr(x, y, a), ow=3.6, det=[DF(p_petal(4, 17, 3.6, **OVAL), tint(c, 0.5))])
              for (x, y, a, c) in ((118, 70, 40, "FFB0C4"), (204, 126, -30, "F7A8BC"), (60, 128, 70, "FFCCD5"),
                                   (150, 100, -60, "FFF3D6"), (92, 160, 20, "F7A8BC"), (170, 150, 80, "FFB0C4"))]
    body += render_group(flowers) + render_group(petals)
    body += sparkle(224, 34, 10, shade("FFB0C4", 0.5))
    return svg('<g id="layer-icon">' + body + "</g>")


def pip_hud_body():
    t = open(os.path.join(REPO, "game", "assets", "pip", "hud", "pip_hud_classic.svg"), encoding="utf-8").read()
    t = re.sub(r"<metadata>.*?</metadata>", "", t, flags=re.S)
    return t[t.index(">") + 1: t.rindex("</svg>")]


def reward_crown():
    """Flower Crown (pip_skin): Pip's head (the real HUD art) wearing a crown of festival blossoms."""
    s = 1.16
    body = f'<g transform="matrix({n(s)} 0 0 {n(s)} {n(128 - 128 * s)} {n(30 - 40 * s)})">'
    body += pip_hud_body()
    cols = ["FFB0C4", "FFF3D6", "FFD56B", "CDB4FF", "FFB0C4", "FFF3D6", "FFD56B"]
    leaves, blooms = [], []
    pts = []
    for i in range(7):
        a = math.radians(196 + 148 * i / 6)
        pts.append((128 + 60 * math.cos(a), 112 + 30 * math.sin(a)))
    vine = "M" + " L".join(f"{n(x)},{n(y)}" for x, y in pts)
    for i in range(6):
        (xa, ya), (xb, yb) = pts[i], pts[i + 1]
        mx, my = (xa + xb) / 2, (ya + yb) / 2
        ang = math.degrees(math.atan2(yb - ya, xb - xa))
        leaves.append(leaf(mx, my, ang - 70 if i % 2 else ang + 250, 15, 6, ow=3))
    for i, (x, y) in enumerate(pts):
        blooms += blossom5(x, y, 11 if i in (0, 6) else 12.5, cols[i], 2, ow=3.2,
                           center="F2A61A" if cols[i] != "FFD56B" else "F28FB0")
    body += render_group([S(vine, STEM, 3.6, ow=2.6)] + leaves) + render_group(blooms)
    body += "</g>"
    body += sparkle(214, 40, 10, shade("FFD56B", 0.5)) + sparkle(40, 66, 8, shade("FFB0C4", 0.5))
    return svg('<g id="layer-icon">' + body + "</g>")


# ---------- Journal: emblem (rail tab / index header) ----------

def journal_emblem():
    """Same recipe as design/ui-redesign/art/journal/headers/<season>/emblem.svg (ui-capture):
    180 x 180, viewBox -90 -90 180 180, season colour ring, light disc, the season's 3-star flower."""
    ring, inner_c, edge = "F2899F", "FFF4F6", "B8607A"
    body = (f'<path d="{p_circle(0, 6, 76)}" fill="#{INK}" opacity="0.22"/>'
            f'<path d="{p_circle(0, 0, 74)}" fill="#{ring}" stroke="#{INK}" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>'
            f'<path d="{p_circle(0, 0, 60)}" fill="#{inner_c}" stroke="#{edge}" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>')
    for i in range(12):
        a = math.radians(360 * i / 12)
        c = ["FFD56B", "FFF3D6", "9EE0C4"][i % 3]
        body += f'<path d="{p_circle(67 * math.cos(a), 67 * math.sin(a), 3.2)}" fill="#{c}" stroke="#{INK}" stroke-width="1.6"/>'
    body += embed(crown_bloom(2), -66, -74, 0.52)
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="180" height="180" viewBox="-90 -90 180 180">'
            '<g id="layer-emblem">' + body + "</g></svg>")


# ---------- Journal: ornament strip (title of the festival page / "Festival rewards") ----------

def journal_ornament():
    """1032 x 200 like headers/<season>/ornament.svg: calm centre x 260-772 for the title the UI draws;
    bunting sprays at both ends (mirrored)."""
    cols = ["FFB0C4", "FFD56B", "9EE0C4", "CDB4FF", "FFF3D6"]
    out = []
    for side in (0, 1):
        def X(x):
            return x if side == 0 else 1032 - x
        string = f"M{X(8)},64 C{X(80)},128 {X(180)},132 {X(252)},96"
        out.append(S(string, "8C5A6E", 3, ow=2.6))
        for i, t in enumerate((0.1, 0.27, 0.44, 0.61, 0.78, 0.93)):
            x = X(8 + 244 * t)
            y = 64 + (1 - (1 - 2 * t) ** 2) * 52 - t * 10
            out.append(F(p_pennant(x, y, 26, 34), cols[(i + side) % 5], ow=3.6,
                         det=[DF(p_pennant(x - 3, y + 3, 10, 16), "FFFFFF", 0.35)]))
        out += blossom5(X(26), 150, 18, "FFB0C4", 2, ow=3.6) + blossom5(X(72), 168, 13, "FFD56B", 2, ow=3.4,
                                                                         center="F28FB0")
        out += [leaf(X(46), 172, -20 if side == 0 else -160, 28, 11, ow=3.4)]
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="1032" height="200" viewBox="0 0 1032 200">'
            '<g id="layer-ornament">' + render_group(out) + "</g></svg>")


# ---------- Journal: page scene (header of the festival page) ----------

def journal_header():
    """Festival page scene for the new Journal (spec 3.3 'Scena': 104 CSS px high = 1080 x 312 game px).
    Layers back to front: sky, far, mid (bunting along the top, maypole), near, rim, fx.
    Calm zone for 'Festival' + tagline (the UI draws them over a veil): x 40-640, y 70-250.
    Right zone x 780-1060 is kept for the 3-star flower the UI draws (Crown Bloom T3).
    16:9 phones show 80 CSS px: crop to y 72-312 (only sky is lost)."""
    rnd = random.Random(318)
    W, H = 1080, 312
    cols = ["FFB0C4", "FFD56B", "9EE0C4", "CDB4FF", "FFF3D6", "F7A8BC"]
    defs = ('<linearGradient id="fest-sky" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="230">'
            '<stop offset="0" stop-color="#FFDCE5"/><stop offset="0.65" stop-color="#FFEDE6"/>'
            '<stop offset="1" stop-color="#FFF6EC"/></linearGradient>'
            '<radialGradient id="fest-sun" gradientUnits="userSpaceOnUse" cx="900" cy="92" r="120">'
            '<stop offset="0" stop-color="#FFF6D6"/><stop offset="0.45" stop-color="#FFF6D6" stop-opacity="0.7"/>'
            '<stop offset="1" stop-color="#FFF6D6" stop-opacity="0"/></radialGradient>')
    L = {}
    clouds = ""
    for ci, (cx, cy, s) in enumerate(((250, 112, 0.62), (640, 84, 0.5), (1010, 150, 0.45))):
        d = (f"M{n(cx - 90 * s)},{n(cy + 26 * s)} Q{n(cx - 96 * s)},{n(cy - 10 * s)} {n(cx - 52 * s)},{n(cy - 6 * s)} "
             f"Q{n(cx - 40 * s)},{n(cy - 48 * s)} {n(cx)},{n(cy - 40 * s)} Q{n(cx + 34 * s)},{n(cy - 64 * s)} {n(cx + 58 * s)},{n(cy - 20 * s)} "
             f"Q{n(cx + 100 * s)},{n(cy - 18 * s)} {n(cx + 96 * s)},{n(cy + 26 * s)}Z")
        clouds += f'<path id="cloud-{ci + 1}" d="{d}" fill="#FFFBF6"/>'
    L["sky"] = (f'<rect x="0" y="0" width="{W}" height="{H}" fill="url(#fest-sky)"/>'
                f'<path d="{p_circle(900, 92, 120)}" fill="url(#fest-sun)"/>'
                f'<path d="{p_circle(900, 92, 40)}" fill="#FFF3C4"/>' + clouds)
    L["far"] = (f'<path d="M0,214 C140,180 300,196 470,202 C650,208 820,170 1080,190 L1080,{H} L0,{H}Z" fill="#E6EFD4"/>'
                f'<path d="M0,236 C160,212 360,226 560,224 C760,222 900,204 1080,214 L1080,{H} L0,{H}Z" fill="#D7E9C4"/>')
    mid = []
    mx, mtop, mbase = 700, 128, 232
    for i, c in enumerate(("FFB0C4", "FFD56B", "9EE0C4", "CDB4FF")):
        x2 = mx - 54 + i * 36
        mid.append(f'<path d="M{mx},{mtop + 4} Q{n((mx + x2) / 2 - 4)},{mtop + 50 + i * 3} {x2},{mbase}" stroke="#{c}" '
                   f'stroke-width="4" fill="none" stroke-linecap="round"/>')
    mid.append(f'<path d="M{mx},{mbase + 4} L{mx},{mtop}" stroke="#E8D9BE" stroke-width="7" stroke-linecap="round" fill="none"/>')
    mid.append(f'<path d="{p_circle(mx, mtop - 4, 8)}" fill="#FFD56B" stroke="#{shade("FFD56B", 0.4)}" stroke-width="3"/>')
    parts, flags = [], []
    for row, (x0, ya, x1, yb, sag, k, fw, fh) in enumerate(((-20, 10, 1100, 6, 34, 17, 40, 50),)):
        cy = (ya + yb) / 2 + sag * 2
        parts.append(S(f"M{x0},{ya} Q{(x0 + x1) / 2},{cy} {x1},{yb}", "8C5A6E", 3.2, ow=2.4))
        for i in range(1, k):
            t = i / k
            x = (1 - t) ** 2 * x0 + 2 * (1 - t) * t * (x0 + x1) / 2 + t * t * x1
            y = (1 - t) ** 2 * ya + 2 * (1 - t) * t * cy + t * t * yb
            dx = 2 * (1 - t) * ((x0 + x1) / 2 - x0) + 2 * t * (x1 - (x0 + x1) / 2)
            dy = 2 * (1 - t) * (cy - ya) + 2 * t * (yb - cy)
            ang = math.degrees(math.atan2(dy, dx))
            c = cols[(i + row * 3) % len(cols)]
            flags.append(F(p_pennant(x, y, fw, fh, ang), c, ow=3.6, det=[DF(p_pennant(x, y + 4, fw * 0.35, fh * 0.4, ang), "FFFFFF", 0.3)]))
    L["mid"] = "".join(mid) + render_group(parts + flags)
    near = (f'<path d="M0,252 C140,236 380,246 560,250 C760,254 920,238 1080,246 L1080,{H} L0,{H}Z" fill="#C6E2AA"/>'
            f'<path d="M0,286 C200,274 460,280 700,278 C880,276 1000,270 1080,274 L1080,{H} L0,{H}Z" fill="#B7D99A"/>')
    tufts = ""
    for i in range(14):
        x, y = rnd.uniform(10, 1060), rnd.uniform(258, 306)
        tufts += f"M{n(x)},{n(y)} q3,-10 6,0 q3,-13 6,0 q3,-9 6,0"
    near += f'<path d="{tufts}" fill="none" stroke="#9FC983" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'
    dots = ""
    for i in range(18):
        x, y = rnd.uniform(10, 1070), rnd.uniform(262, 308)
        c = rnd.choice(["FFFFFF", "FFCCD5", "FFE07A", "E7DAFF"])
        dots += f'<path d="{p_circle(x, y, rnd.uniform(2.6, 4.4))}" fill="#{c}"/>'
    L["near"] = near + dots
    rim = ""
    for fid, x, y, s in (("fest_parade_tulip", -34, 168, 0.62), ("fest_confetti_daisy", 40, 200, 0.46),
                         ("fest_lantern_tuft", 560, 226, 0.34), ("fest_ribbon_bell", 610, 214, 0.38),
                         ("fest_garland_rose", 990, 198, 0.42)):
        rim += embed(BUILDERS[fid](2), x, y, s)
    L["rim"] = rim
    fx = ""
    for i in range(12):
        x, y = rnd.uniform(60, 1040), rnd.uniform(80, 230)
        c = rnd.choice(cols)
        k = i % 3
        if k == 0:
            d = p_circle(x, y, rnd.uniform(4, 5.5))
        elif k == 1:
            w = rnd.uniform(6, 8)
            d = p_poly([(x - w, y - w * 0.5), (x + w, y - w * 0.3), (x + w, y + w * 0.5), (x - w, y + w * 0.3)])
        else:
            d = p_pennant(x, y, 11, 13, rnd.uniform(-40, 40))
        fx += f'<path id="fx-confetti-{i}" d="{d}" fill="#{c}" stroke="#{shade(c, 0.4)}" stroke-width="2" stroke-linejoin="round"/>'
    L["fx"] = fx
    body = f"<defs>{defs}</defs>" + "".join(f'<g id="layer-{k}">{L[k]}</g>' for k in ("sky", "far", "mid", "near", "rim", "fx"))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
            f"<!-- Bloom festival page scene for the Journal: sky, far, mid, near, rim, fx -->{body}</svg>")


# ---------- validation (art rules) ----------

FORBIDDEN = ("<image", "<filter", "<mask", "<text", "<style", "<use", "objectBoundingBox")


def validate(name, text):
    for f in FORBIDDEN:
        if f in text:
            raise SystemExit(f"{name}: forbidden {f}")
    for g in re.findall(r"<(?:linear|radial)Gradient[^>]*>", text):
        if 'gradientUnits="userSpaceOnUse"' not in g:
            raise SystemExit(f"{name}: gradient without userSpaceOnUse")
    if "viewBox=" not in text[:300]:
        raise SystemExit(f"{name}: no viewBox")
    if "--" in "".join(re.findall(r"<!--(.*?)-->", text)):
        raise SystemExit(f"{name}: '--' inside a comment")
    return len(re.findall(r"<(?:path|rect|circle|ellipse|g)\b", text))


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    nodes = validate(os.path.basename(path), text)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    return nodes


def main():
    report = []
    for type_id, fn in BUILDERS.items():
        for tier in (1, 2, 3):
            p = os.path.join(FLOWERS_OUT, f"{type_id}_t{tier}.svg")
            report.append((p, write(p, fn(tier))))
    for name, fn in (("seed_wreath", seed_wreath), ("reward_album", reward_album),
                     ("reward_meadow", reward_meadow), ("reward_crown", reward_crown),
                     ("journal_emblem", journal_emblem), ("journal_ornament", journal_ornament),
                     ("journal_header", journal_header)):
        p = os.path.join(FEST_OUT, f"{name}.svg")
        report.append((p, write(p, fn())))
    for p, nodes in report:
        print(f"{os.path.relpath(p, REPO)}  {os.path.getsize(p) // 1024} KB  {nodes} nodes")


if __name__ == "__main__":
    main()
