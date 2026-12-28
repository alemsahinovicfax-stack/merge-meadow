"""Arena pieces for the booster scenes, read from the game:

* field     the Arena meadow behind the seeds (UiArenaV2.FIELDS + the season kit's arena
            override, polygons in % of the field, R2 scatter, SHAPES primitives) - the same
            recipe ArenaMeadowBg draws, so every season works.
* seed_chip a seed as ArenaChipDraw draws it (SeedBase, hard shadow, rim in rarity colour,
            dark well, the real flower sprite); hint rings PULSE / PARTNER.
* hand      a pointing hand (new art, sticker style) for drag / tap tutorials.
* digits    single-stroke rounded digits (no <text> allowed): "+5", "+60" ...
"""
from __future__ import annotations

import json
import math
import os
import re

from svgkit import (INK, Geo, circle, ellipse, merge, poly, rrect, shade, tint, mix, rgb, n2, sparkle)
from palettes import REPO
import embed

GAME = os.path.join(REPO, "game")
RARITY_BG = {1: "#B8D4F0", 2: "#DCC2FB", 3: "#FFDB80"}
RARITY_DEEP = {1: "#3F86D1", 2: "#8A56D6", 3: "#E0A21C"}

# ------------------------------------------------------------------ game constants (ui_arena*.gd)
CHIP_R = 48.0 * 1.4          # ArenaSeedChip.CHIP_RADIUS
SEED_BASE = "#2D3436"        # UiArenaV2.SEED_BASE (4 px ring under the rim)
SEED_BASE_W = 4.0
SEED_BASE_T2_R = 42.0
SEED_WELL = "#22342A"
SEED_WELL_EDGE = "#16211B"
CHIP_T2_R = 38.0
CHIP_T2_WELL_R = 27.0
RIM_BORDER = 3.0
RIM_BAND = {1: 5.0, 2: 8.0}
WELL_BORDER = 2.0
T2_HAIR_INSET, T2_HAIR_R, T2_HAIR_W = 5.0, 33.0, 2.0
FLOWER_BOX = {1: 80.0, 2: 88.0, 3: 140.0}
SHADOW = ("#14201A", 0.42)    # CHIP_SHADOW (0.078, 0.125, 0.102, 0.42)
SHADOW_OFF = 6.0
SHADOW_OFF_DRAG = 18.0
HINT_RING = "#FFF8F0"
HINT_INK = ("#2D3436", 0.85)
HINT_INK_W = 3.0
HINT = {"pulse": (10.0, 12.0), "partner": (12.0, 14.0)}   # (out, width)
FLASH = "#FFF5D1"
MOUTH, MOUTH_EDGE = "#FFCCD5", "#E89AAA"   # chomp bite
EATEN_SCALE = 0.62
DRAG_SCALE, DRAG_ROT = 1.12, -3.0
MERGE_POP_SCALE, MERGE_POP_SEC = 1.3, 0.26


def _gd_const(path, name):
    src = open(os.path.join(GAME, path), encoding="utf-8").read()
    m = re.search(rf"^const {name} := (\{{.*?|\[.*?)\n(?=\S)", src, re.M | re.S)
    return json.loads(m.group(1))


_F = None


def _data():
    global _F
    if _F is None:
        _F = {
            "fields": _gd_const("scripts/visual/ui_arena_v2.gd", "FIELDS"),
            "shapes": _gd_const("scripts/visual/ui_arena_v2.gd", "SHAPES"),
            "avoid": _gd_const("scripts/visual/ui_arena_v2.gd", "AVOID"),
            "kit": json.load(open(os.path.join(GAME, "data/seasons/seasons_kit.json"), encoding="utf-8")),
        }
    return _F


def field_recipe(sid):
    """UiArenaV2.field(): FIELDS[sid] merged with the kit's arena override (_merge_kit)."""
    D = _data()
    f = json.loads(json.dumps(D["fields"].get(sid, D["fields"]["country_bloom"])))
    a = D["kit"]["kits"].get(sid, {}).get("arena", {})
    if "base" in a:
        f["base"] = list(a["base"])
    over = a.get("layers", {})
    for L in f["layers"]:
        if L.get("id") in over:
            L["fill"] = list(over[L["id"]])
    for nl in a.get("addLayers", []):
        at = len(f["layers"]) - 1
        for i, L in enumerate(f["layers"]):
            if L.get("id") == nl["after"]:
                at = i
        polys = [[[-2, s0], [102, s0], [102, s1], [-2, s1]] for s0, s1 in nl["stripes"]]
        f["layers"].insert(at + 1, {"id": nl["id"], "kind": "poly", "fill": nl["fill"], "polys": polys})
    pal = a.get("scatter", {})
    for sc in f["scatter"]:
        if sc.get("id") in pal:
            sc["palette"] = list(pal[sc["id"]])
            sc.pop("variants", None)
    for sc in a.get("addScatter", []):
        add = {"grow": [1, 1], "rot": [0, 0]}
        add.update(sc)
        f["scatter"].append(add)
    return f


def col(v):
    """'#RRGGBB' / '#RRGGBBAA' / 'rgba(r,g,b,a)' -> (hex, alpha)."""
    v = v.strip()
    if v.startswith("rgba("):
        p = [float(x) for x in v[5:-1].split(",")]
        return "#%02X%02X%02X" % (int(p[0]), int(p[1]), int(p[2])), p[3]
    if len(v) == 9:
        return v[:7].upper(), int(v[7:9], 16) / 255.0
    return v.upper(), 1.0


def lerp_col(pair, level):
    a, aa = col(pair[0])
    b, ba = col(pair[-1])
    t = level / 4.0
    return mix(a, b, t), aa + (ba - aa) * t


R2_A1, R2_A2 = 0.7548776662466927, 0.5698402909980532
R2_SIZE, R2_ROT = 0.6180339887498949, 0.41421356237309515


def scatter_instance(s, i):
    ph = s["phase"]
    if "at" in s:
        x, y = s["at"][i % len(s["at"])]
    elif s.get("even"):
        z = s["zones"][0]
        x = z[0] + (i + 0.5) / float(s["n"][1]) * z[2]
        y = z[1] + z[3] * 0.5
    else:
        zones = s["zones"]
        z = zones[i % len(zones)]
        k = i // len(zones)
        x = z[0] + ((ph[0] + R2_A1 * (k + 1)) % 1.0) * z[2]
        y = z[1] + ((ph[1] + R2_A2 * (k + 1)) % 1.0) * z[3]
    sz, rt = s["size"], s["rot"]
    size = sz[0] + (sz[1] - sz[0]) * ((ph[2] + R2_SIZE * (i + 1)) % 1.0)
    rot = rt[0] + (rt[1] - rt[0]) * ((ph[3] + R2_ROT * (i + 1)) % 1.0)
    pal = s["variants"][i % len(s["variants"])] if "variants" in s else s["palette"]
    avoided = False
    if not s.get("noAvoid"):
        for a in _data()["avoid"]:
            if a[0] <= x <= a[0] + a[2] and a[1] <= y <= a[1] + a[3]:
                avoided = True
    return x, y, size, rot, pal, avoided


def _stroke_geo(pts, w):
    g = Geo()
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        dx, dy = bx - ax, by - ay
        L = math.hypot(dx, dy)
        if L < 1e-6:
            continue
        nx, ny = -dy / L * w * 0.5, dx / L * w * 0.5
        g += poly([(ax + nx, ay + ny), (bx + nx, by + ny), (bx - nx, by - ny), (ax - nx, ay - ny)])
    return g


def shape_parts(shape_id):
    """[(ci, Geo in unit space)] for an Arena scatter shape (same primitives as _shape_mesh)."""
    D = _data()
    prims = D["shapes"].get(shape_id) or D["kit"]["shapes"].get(shape_id, [])
    out = []
    for p in prims:
        ci = int(p[-1])
        k = p[0]
        if k == "c":
            g = circle(p[1], p[2], p[3])
        elif k == "e":
            g = ellipse(p[1], p[2], p[3], p[4])
        elif k == "p":
            g = poly([tuple(q) for q in p[1]])
        elif k == "r":
            g = rrect(p[1], p[2], p[3], p[4], min(p[5], min(p[3], p[4]) * 0.5))
        elif k == "l":
            g = _stroke_geo([(p[1], p[2]), (p[3], p[4])], p[5])
        elif k == "a":
            arc = [(p[1] + math.cos(math.radians(p[4] + (p[5] - p[4]) * j / 8)) * p[3],
                    p[2] + math.sin(math.radians(p[4] + (p[5] - p[4]) * j / 8)) * p[3]) for j in range(9)]
            g = _stroke_geo(arc, p[6])
        else:
            continue
        out.append((ci, g))
    return out


def draw_field(ground, scatter, sid, W, H, level=2.0, y_from=None, y_to=None):
    """Arena meadow of season `sid` on a W x H field (game px). `ground` gets the base and the
    layer polygons, `scatter` the R2 scatter. y_from/y_to skip scatter outside a band."""
    f = field_recipe(sid)
    c, a = lerp_col(f["base"], level)
    ground.fill(rrect(-4, -4, W + 8, H + 8), c, op=a)
    for L in f["layers"]:
        kind = L.get("kind")
        if kind == "shape":
            at = L["at"]
            pal = L["palette"]
            x, y = at[0] * W / 100.0, at[1] * H / 100.0
            for ci, g in shape_parts(L["shape"]):
                cc, ca = col(pal[min(ci, len(pal) - 1)])
                ground.fill(g.scale(L["size"]).move(x, y), cc, op=ca)
            continue
        cc, ca = lerp_col(L["fill"], level)
        for pts in L.get("polys", []):
            P = [(q[0] * W / 100.0, q[1] * H / 100.0) for q in pts]
            if kind == "line":
                g = Geo().M(*P[0])
                for q in P[1:]:
                    g.L(*q)
                ground.path(g, fill="none", stroke=cc, sw=float(L.get("w", 4.0)), op=ca, cap="butt")
            else:
                ground.fill(poly(P), cc, op=ca)
    # scatter: per set, merge same colour/alpha per part order (fewer nodes, same look)
    for s in f["scatter"]:
        parts = shape_parts(s["shape"])
        grow = s["grow"][0] + (s["grow"][1] - s["grow"][0]) * level / 4.0
        buckets: dict = {}
        for i in range(int(s["n"][1])):
            alpha = max(0.0, min(1.0, s["n"][0] + (s["n"][1] - s["n"][0]) * level / 4.0 - i))
            if alpha <= 0:
                continue
            x, y, size, rot, pal, avoided = scatter_instance(s, i)
            if avoided:
                continue
            px, py = x * W / 100.0, y * H / 100.0
            if y_from is not None and not (y_from - 80 <= py <= y_to + 80):
                continue
            for j, (ci, g) in enumerate(parts):
                cc, ca = col(pal[min(ci, len(pal) - 1)])
                key = (j, cc, round(ca * alpha, 2))
                buckets.setdefault(key, Geo())
                buckets[key] += g.scale(size * grow).rot(rot).move(px, py)
        for (j, cc, ca) in sorted(buckets, key=lambda k: k[0]):
            scatter.fill(buckets[(j, cc, ca)], cc, op=ca)
    return f


# ------------------------------------------------------------------ seed chip

def _ring(cx, cy, r, w):
    """Circle centreline for a stroke of width w whose outer edge is r."""
    return circle(cx, cy, r - w / 2)


def _sq(cx, cy, half, rad):
    return rrect(cx - half, cy - half, half * 2, half * 2, rad)


def seed_chip(layer, fid, tier, rarity, cx, cy, k=1.0, eid=None, ring=None, ring_op=1.0,
              dragging=False, eaten=False, deg=0.0):
    """ArenaChipDraw.draw_chip at (cx, cy), scale k. ring: None / 'pulse' / 'partner' / 'merge'."""
    sub = layer.sub(eid or f"seed-{fid}-t{tier}")
    R = CHIP_R * k
    if eaten:
        k *= EATEN_SCALE
        R *= EATEN_SCALE
    if dragging:
        k *= DRAG_SCALE
        R *= DRAG_SCALE
    if tier >= 3:
        sub.raw(embed.flower(fid, 3, cx, cy, FLOWER_BOX[3] * k, deg))
        return sub
    rr = rarity
    drop = (SHADOW_OFF_DRAG if dragging else SHADOW_OFF) * k
    if tier == 1:
        sub.fill(circle(cx, cy, R + SEED_BASE_W * k), SEED_BASE)
        sub.fill(circle(cx, cy + drop, R), SHADOW[0], op=SHADOW[1] - (0.08 if dragging else 0))
        sub.path(_ring(cx, cy, R, RIM_BORDER * k), fill=RARITY_BG[rr], stroke=RARITY_DEEP[rr],
                 sw=RIM_BORDER * k)
        wr = R - (RIM_BORDER + RIM_BAND[1]) * k
        sub.path(_ring(cx, cy, wr, WELL_BORDER * k), fill=SEED_WELL, stroke=SEED_WELL_EDGE, sw=WELL_BORDER * k)
    else:
        h = R
        sub.fill(_sq(cx, cy, h + SEED_BASE_W * k, SEED_BASE_T2_R * k), SEED_BASE)
        sub.fill(_sq(cx, cy + drop, h, CHIP_T2_R * k), SHADOW[0], op=SHADOW[1] - (0.08 if dragging else 0))
        bw = RIM_BORDER * k
        sub.path(_sq(cx, cy, h - bw / 2, CHIP_T2_R * k - bw / 2), fill=RARITY_BG[rr], stroke=RARITY_DEEP[rr], sw=bw)
        wi = (RIM_BORDER + RIM_BAND[2]) * k
        ww = WELL_BORDER * k
        sub.path(_sq(cx, cy, h - wi - ww / 2, CHIP_T2_WELL_R * k - ww / 2), fill=SEED_WELL,
                 stroke=SEED_WELL_EDGE, sw=ww)
        hw = T2_HAIR_W * k
        sub.path(_sq(cx, cy, h - T2_HAIR_INSET * k - hw / 2, T2_HAIR_R * k - hw / 2), fill="none",
                 stroke=RARITY_DEEP[rr], sw=hw)
    sub.raw(embed.flower(fid, tier, cx, cy, FLOWER_BOX[tier] * k, deg))
    if eaten:
        s = 54.0 * k
        x0, y0 = cx + R + 4 * k - s, cy - R + 30 * k
        g = Geo().M(x0 + s / 2, y0).L(x0 + s, y0).L(x0 + s, y0 + s / 2)
        g.C(x0 + s, y0 + s * 0.776, x0 + s * 0.776, y0 + s, x0 + s / 2, y0 + s)
        g.C(x0 + s * 0.224, y0 + s, x0, y0 + s * 0.776, x0, y0 + s / 2)
        g.C(x0, y0 + s * 0.224, x0 + s * 0.224, y0, x0 + s / 2, y0).Z()
        sub.path(g, fill=MOUTH, stroke=MOUTH_EDGE, sw=3 * k)
    if ring:
        hint_ring(sub, cx, cy, tier, ring, k, ring_op)
    return sub


def hint_ring(layer, cx, cy, tier, kind="pulse", k=1.0, op=1.0, eid=None):
    """_draw_hint_ring: cream ring + thin ink band just outside it."""
    R = CHIP_R * k
    if kind == "merge":
        layer.path(_ring(cx, cy, R + 26 * k, 10 * k), fill="none", stroke=FLASH, sw=10 * k, op=0.55 * op, eid=eid)
        return
    out, w = HINT[kind]
    out *= k
    w *= k
    iw = HINT_INK_W * k
    if tier == 1:
        gi = _ring(cx, cy, R + out + iw, iw)
        gc = _ring(cx, cy, R + out, w)
    else:
        gi = _sq(cx, cy, R + out + iw / 2, CHIP_T2_R * k + out + iw / 2)
        gc = _sq(cx, cy, R + out - w / 2, CHIP_T2_R * k + out - w / 2)
    g = layer.sub(eid) if eid else layer
    g.path(gi, fill="none", stroke=HINT_INK[0], sw=iw, op=HINT_INK[1] * op)
    g.path(gc, fill="none", stroke=HINT_RING, sw=w, op=op)


def hint_brackets(layer, cx, cy, frame=156.0, arm=40.0, k=1.0, eid=None):
    """Shop Merge Hint marker (UiShopV2.draw_merge_hint): 4 corner brackets, ink 18 then mint 10."""
    h = frame * k / 2
    a = arm * k
    g = Geo()
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = cx + sx * h, cy + sy * h
            g += Geo().M(x - sx * a, y).L(x, y).L(x, y - sy * a)
    sub = layer.sub(eid) if eid else layer
    sub.line(g, INK, 18 * k)
    sub.line(g, "#DCF5EC", 10 * k)
    return sub


# ------------------------------------------------------------------ hand (new art)

HAND_FILL = "#FFF8F0"
HAND_SHADE = "#EBDCCB"
HAND_NAIL = "#FFE3CF"
HAND_CUFF = "#FFB88C"
HAND_CUFF_SHADE = "#E8A374"


def capsule(x1, y1, x2, y2, w):
    L = math.hypot(x2 - x1, y2 - y1)
    ang = math.degrees(math.atan2(y2 - y1, x2 - x1))
    return rrect(-w / 2, -w / 2, L + w, w, w / 2).rot(ang).move(x1, y1)


def _hand_parts(press=0.0):
    """Unit hand, fingertip at (0, 0) pointing up, ~200 px tall. press 0..1 bends the finger."""
    fl = 112 - 16 * press
    finger = rrect(-21, -2 + 10 * press, 42, fl, 21)
    palm = rrect(-30, 66, 98, 104, 38)
    knuckles = [circle(34, 80, 20), circle(57, 93, 18), circle(70, 114, 16)]
    thumb = capsule(-16, 140, -52, 104, 34)
    cuff = rrect(-24, 150, 90, 34, 12)
    return finger, palm, knuckles, thumb, cuff


def hand(layer, x, y, s=1.0, deg=-16.0, press=0.0, eid="hand", shadow=True, lift=1.0):
    """Pointing hand with the fingertip at (x, y). Sticker style: one ink underlay, cream fills,
    a shade crescent, nail, knuckle creases, peach cuff."""
    finger, palm, knuckles, thumb, cuff = _hand_parts(press)
    T = lambda g: g.scale(s).rot(deg).move(x, y)
    sub = layer.sub(eid)
    body = merge([finger, palm, thumb] + knuckles)
    if shadow:
        off = (8 + 10 * lift) * s
        sub.fill(T(merge([body, cuff])).move(off * 0.6, off), "#1A1A14", op=0.16)
    ow = 5.0 * s
    sub.under(T(merge([body, cuff])), INK, ow)
    sub.fill(T(cuff), HAND_CUFF)
    sub.fill(T(rrect(-24, 173, 90, 11, 5.5)), HAND_CUFF_SHADE)
    sub.line(T(Geo().M(-14, 161).L(56, 161)), "#FFF8F0", 4 * s, op=0.7)
    # shade: same shapes, slightly smaller cream copy shifted up-left on top
    sub.fill(T(merge([palm, thumb] + knuckles)), HAND_SHADE)
    sub.fill(T(merge([palm.scale(0.93, 0.92, 14, 112), thumb.scale(0.9, 0.9, -34, 122)] +
                     [c.scale(0.86, 0.86, *_cxy(c)) for c in knuckles]).move(-4, -5)), HAND_FILL)
    sub.fill(T(finger), HAND_SHADE)
    sub.fill(T(finger.scale(0.82, 0.97, 0, 50).move(-3, -2)), HAND_FILL)
    # nail + creases
    sub.fill(T(rrect(-11, 6 + 10 * press, 22, 24, 10)), HAND_NAIL)
    cre = Geo().M(40, 99).Q(46, 104, 52, 103) + Geo().M(58, 113).Q(63, 118, 68, 118)
    sub.line(T(cre), INK, 3.2 * s, op=0.7)
    return sub


def _cxy(g):
    x0, y0, x1, y1 = g.bbox()
    return ((x0 + x1) / 2, (y0 + y1) / 2)


def tap_ripple(layer, x, y, r, s=1.0, op=1.0, eid=None):
    sub = layer.sub(eid) if eid else layer
    sub.path(circle(x, y, r + 3 * s), fill="none", stroke=INK, sw=2.5 * s, op=0.5 * op)
    sub.path(circle(x, y, r), fill="none", stroke="#FFF8F0", sw=7 * s, op=op)
    return sub


# ------------------------------------------------------------------ digits (no <text>)

_W = {"1": 0.42, "+": 0.6, "-": 0.5, "×": 0.55, "N": 0.66, "E": 0.52, "W": 0.9, "!": 0.12, "K": 0.54}


def _glyph(ch):
    g = Geo()
    if ch == "0":
        return ellipse(0.3, 0.5, 0.29, 0.5)
    if ch == "1":
        return g.M(0.06, 0.2).L(0.3, 0.0).L(0.3, 1.0)
    if ch == "2":
        return g.M(0.03, 0.24).C(0.05, 0.0, 0.57, -0.04, 0.58, 0.27).C(0.59, 0.47, 0.3, 0.63, 0.03, 1.0).L(0.6, 1.0)
    if ch == "3":
        g.M(0.04, 0.12).C(0.2, -0.04, 0.57, -0.02, 0.56, 0.24).C(0.55, 0.4, 0.4, 0.46, 0.24, 0.46)
        return g.C(0.47, 0.46, 0.61, 0.57, 0.6, 0.74).C(0.58, 1.04, 0.16, 1.06, 0.02, 0.86)
    if ch == "4":
        return g.M(0.44, 1.0).L(0.44, 0.0).L(0.0, 0.68).L(0.62, 0.68)
    if ch == "5":
        g.M(0.56, 0.0).L(0.1, 0.0).L(0.06, 0.45).C(0.24, 0.35, 0.6, 0.37, 0.6, 0.68)
        return g.C(0.6, 1.04, 0.14, 1.06, 0.02, 0.86)
    if ch in "69":
        g.M(0.52, 0.02).C(0.22, 0.06, 0.02, 0.34, 0.02, 0.66).C(0.02, 0.9, 0.16, 1.0, 0.31, 1.0)
        g.C(0.5, 1.0, 0.6, 0.86, 0.6, 0.68).C(0.6, 0.48, 0.46, 0.38, 0.31, 0.38).C(0.16, 0.38, 0.06, 0.48, 0.03, 0.6)
        return g if ch == "6" else g.rot(180, 0.31, 0.5)
    if ch == "7":
        return g.M(0.0, 0.0).L(0.6, 0.0).L(0.2, 1.0)
    if ch == "8":
        return ellipse(0.3, 0.25, 0.24, 0.24) + ellipse(0.3, 0.72, 0.29, 0.28)
    if ch == "+":
        return g.M(0.05, 0.55).L(0.55, 0.55).M(0.3, 0.3).L(0.3, 0.8)
    if ch == "-":
        return g.M(0.05, 0.55).L(0.45, 0.55)
    if ch == "×":
        return g.M(0.08, 0.34).L(0.48, 0.74).M(0.48, 0.34).L(0.08, 0.74)
    if ch == "N":
        return g.M(0.0, 1.0).L(0.0, 0.0).L(0.66, 1.0).L(0.66, 0.0)
    if ch == "E":
        return g.M(0.52, 0.0).L(0.0, 0.0).L(0.0, 1.0).L(0.52, 1.0).M(0.0, 0.5).L(0.44, 0.5)
    if ch == "W":
        return g.M(0.0, 0.0).L(0.2, 1.0).L(0.45, 0.32).L(0.7, 1.0).L(0.9, 0.0)
    if ch == "K":
        return g.M(0.0, 0.0).L(0.0, 1.0).M(0.52, 0.0).L(0.04, 0.56).M(0.2, 0.4).L(0.54, 1.0)
    if ch == "!":
        return g.M(0.06, 0.0).L(0.06, 0.62).M(0.06, 0.98).L(0.06, 1.0)
    return g


def text_geo(s, x, y, h, anchor="middle"):
    """Centrelines of `s` with cap height h, baseline box top at y. -> (Geo, width)."""
    gap = 0.3 * h
    ws = [_W.get(c, 0.6) * h for c in s]
    total = sum(ws) + gap * (len(s) - 1)
    x0 = x - total / 2 if anchor == "middle" else (x - total if anchor == "end" else x)
    g = Geo()
    cx = x0
    for c, w in zip(s, ws):
        g += _glyph(c).scale(h).move(cx, y)
        cx += w + gap
    return g, total


def draw_text(layer, s, x, y, h, fill="#FFF8F0", ink=INK, ow=None, sw=None, anchor="middle", eid=None):
    """Chunky rounded numerals (ink underlay + fill stroke), like Nunito Black on a pill."""
    sw = sw or h * 0.24
    ow = ow if ow is not None else h * 0.1
    g, w = text_geo(s, x, y, h, anchor)
    sub = layer.sub(eid) if eid else layer
    if ink:
        sub.path(g, fill="none", stroke=ink, sw=sw + ow * 2)
    sub.path(g, fill="none", stroke=fill, sw=sw)
    return w


def pill(layer, x, y, w, h, fill=INK, edge="#FFF8F0", ew=4.0, eid=None, shadow=True):
    sub = layer.sub(eid) if eid else layer
    if shadow:
        sub.fill(rrect(x - w / 2, y - h / 2 + 6, w, h, h / 2), "#1A1A14", op=0.22)
    sub.path(rrect(x - w / 2 + ew / 2, y - h / 2 + ew / 2, w - ew, h - ew, (h - ew) / 2), fill=fill, stroke=edge, sw=ew)
    return sub


def badge_text(layer, s, x, y, h=76.0, fill=INK, ink_text="#FFF8F0", edge="#FFF8F0", eid=None):
    """The game's '+5' badge: ink pill, cream rim 4, cream numerals (Loot Burst _draw_plus)."""
    th = h * 0.5
    g, tw = text_geo(s, x, 0, th)
    w = max(h * 1.6, tw + h * 0.9)
    sub = layer.sub(eid) if eid else layer
    pill(sub, x, y, w, h, fill, edge, ew=h * 0.07)
    draw_text(sub, s, x, y - th / 2, th, fill=ink_text, ink=None, sw=th * 0.26)
    return sub
