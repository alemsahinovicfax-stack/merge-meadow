"""Flower glyphs in the game's sticker style (see scripts/art/flowers_gen.py):
one thick underlay in the outline color, then clean fills, then 1-2 highlights.

Every glyph is built in local units (head radius ~= 1) and returns a list of
(Geo, fill) parts. `draw_flower` scales, places and renders it on a Layer with
a stem; ~4-7 nodes per flower.
"""
from __future__ import annotations

import math

from svgkit import (BUD, FLAME, OVAL, POINTED, ROUND, Geo, circle, ellipse, heart, leaf, merge,
                    petal, poly, radial, rrect, shade, smooth, sparkle, tint, mix, blade, lum)


def _c(f):
    """Center color with the best contrast vs the petal."""
    best, bd = f["center"], -1
    for c in (f["center"], f["petal2"], f["accent"]):
        d = abs(lum(c) - lum(f["petal"]))
        if d > bd:
            best, bd = c, d
    return best


def glyph(shape, f, crystal=False):
    """Return (parts, highlights) in local units. parts = [(Geo, fill)]."""
    p1 = f["crystal"] if crystal else f["petal"]
    p2 = f["crystal2"] if crystal else f["petal2"]
    cc = _c(f) if not crystal else tint(p1, 0.55)
    hl = []
    parts = []
    if shape == "daisy":
        parts.append((radial(petal(0.18, 1.0, 0.19, **OVAL), 0, 0, 12), p1))
        parts.append((circle(0, 0, 0.33), cc))
        hl.append((circle(-0.1, -0.1, 0.1), tint(cc, 0.6)))
    elif shape == "sunflower":
        parts.append((radial(petal(0.3, 1.0, 0.2, **POINTED), 0, 0, 14, 12), shade(p1, 0.08)))
        parts.append((radial(petal(0.3, 0.92, 0.18, **POINTED), 0, 0, 14), p1))
        parts.append((circle(0, 0, 0.42), cc))
        hl.append((merge(circle(math.cos(a) * 0.22, math.sin(a) * 0.22, 0.05)
                         for a in [i * 1.26 for i in range(5)]), shade(cc, 0.3)))
    elif shape == "round5":
        parts.append((radial(petal(0.08, 1.0, 0.46, **ROUND), 0, 0, 5), p1))
        parts.append((circle(0, 0, 0.3), cc))
        hl.append((circle(-0.38, -0.5, 0.12), tint(p1, 0.55)))
    elif shape == "star":
        parts.append((radial(petal(0.1, 1.0, 0.33, **POINTED), 0, 0, 5), p1))
        parts.append((circle(0, 0, 0.22), cc))
        hl.append((sparkle(0.0, -0.55, 0.16), tint(p1, 0.7)))
    elif shape == "lily":
        parts.append((radial(petal(0.1, 1.0, 0.3, **POINTED), 0, 0, 3, 60), p2))
        parts.append((radial(petal(0.1, 0.95, 0.3, **POINTED), 0, 0, 3), p1))
        parts.append((merge(circle(math.cos(a) * 0.3, math.sin(a) * 0.3 - 0.1, 0.07)
                            for a in (-2.2, -1.57, -0.94)), cc))
        hl.append((circle(0, 0, 0.12), tint(cc, 0.4)))
    elif shape == "lotus":
        back = merge(petal(0.0, 1.0, 0.34, **POINTED).rot(a).move(0, 0.45) for a in (-62, -31, 31, 62))
        front = merge(petal(0.0, 0.95, 0.36, **POINTED).rot(a).move(0, 0.45) for a in (-16, 16))
        parts.append((ellipse(0, 0.5, 1.05, 0.26), f["leaf"]))
        parts.append((back, p2))
        parts.append((front, p1))
        hl.append((ellipse(-0.08, -0.1, 0.07, 0.22, -16), tint(p1, 0.6)))
    elif shape == "cup":
        back = merge([petal(0, 1.0, 0.36, **BUD).rot(-24).move(0, 0.45),
                      petal(0, 1.0, 0.36, **BUD).rot(24).move(0, 0.45)])
        parts.append((back, p2))
        parts.append((petal(0, 1.02, 0.42, **BUD).move(0, 0.45), p1))
        hl.append((ellipse(-0.12, -0.08, 0.07, 0.25, -8), tint(p1, 0.55)))
    elif shape == "bell":
        bell = (Geo().M(-0.18, -0.85).C(-0.62, -0.7, -0.68, 0.05, -0.78, 0.45)
                .Q(-0.52, 0.3, -0.39, 0.52).Q(-0.2, 0.32, 0, 0.55).Q(0.2, 0.32, 0.39, 0.52)
                .Q(0.52, 0.3, 0.78, 0.45).C(0.68, 0.05, 0.62, -0.7, 0.18, -0.85).Z())
        parts.append((rrect(-0.14, -1.05, 0.28, 0.3, 0.1), f["leaf"]))
        parts.append((bell, p1))
        parts.append((circle(0, 0.62, 0.11), cc))
        hl.append((ellipse(-0.3, -0.25, 0.08, 0.3, 12), tint(p1, 0.6)))
    elif shape == "rose":
        parts.append((merge(circle(math.cos(a) * 0.55, math.sin(a) * 0.55, 0.45)
                            for a in [i * math.pi / 3 + 0.5 for i in range(6)]), p2))
        parts.append((merge(circle(math.cos(a) * 0.3, math.sin(a) * 0.3, 0.42)
                            for a in [i * math.pi * 2 / 5 for i in range(5)]), p1))
        parts.append((ellipse(0.02, -0.04, 0.36, 0.33), shade(p1, 0.1)))
        hl.append((Geo().M(-0.25, -0.05).C(-0.25, -0.35, 0.25, -0.35, 0.25, -0.05)
                   .C(0.25, 0.15, -0.05, 0.18, -0.08, 0).C(-0.08, -0.12, 0.1, -0.12, 0.1, -0.02).Z(),
                   tint(p1, 0.35)))
    elif shape == "puff":
        pts = [(0, 0, 0.5)] + [(math.cos(a) * 0.55, math.sin(a) * 0.5, 0.38)
                                for a in [i * math.pi / 3 + 0.3 for i in range(6)]]
        parts.append((merge(circle(x, y, r) for x, y, r in pts), p1))
        hl.append((merge(circle(x * 0.9 - 0.1, y * 0.9 - 0.12, 0.09) for x, y, _ in pts[1:5]), tint(p1, 0.55)))
    elif shape == "clover":
        parts.append((radial(heart(0.5, 0.95), 0, 0.05, 3), p1))
        hl.append((circle(0, 0.0, 0.12), tint(p1, 0.5)))
    elif shape == "spike":
        bl = merge([blade(1.4, 0.13, -0.3).move(-0.25, 0.7), blade(1.7, 0.14, 0.05).move(0, 0.7),
                    blade(1.3, 0.13, 0.35).move(0.25, 0.7)])
        parts.append((bl, f["leaf"]))
        tips = merge([circle(-0.55, -0.7, 0.2), circle(0.05, -1.0, 0.24), circle(0.6, -0.6, 0.19)])
        parts.append((tips, p1))
        hl.append((merge([circle(-0.6, -0.76, 0.07), circle(0.0, -1.07, 0.08)]), tint(p1, 0.7)))
    elif shape == "lantern":
        body = ellipse(0, 0.05, 0.62, 0.82)
        parts.append((rrect(-0.3, -0.95, 0.6, 0.28, 0.1), f["leaf"]))
        parts.append((body, p1))
        parts.append((ellipse(0, 0.05, 0.26, 0.82), tint(p1, 0.25)))
        hl.append((ellipse(0, 0.12, 0.14, 0.4), tint(p1, 0.7)))
    elif shape == "wisteria":
        pts = []
        for i in range(6):
            y = -0.9 + i * 0.36
            w = 0.62 * (1 - i * 0.14)
            pts.append((-w * 0.55, y, 0.24 - i * 0.02))
            pts.append((w * 0.55, y + 0.12, 0.23 - i * 0.02))
        parts.append((merge(circle(x, y, r) for x, y, r in pts[:6]), p1))
        parts.append((merge(circle(x, y, r) for x, y, r in pts[6:]), p2))
        hl.append((merge(circle(x - 0.06, y - 0.07, 0.06) for x, y, r in pts[:6:2]), tint(p1, 0.6)))
    elif shape == "pumpkin":
        parts.append((rrect(-0.1, -0.95, 0.2, 0.35, 0.06), f["leaf"]))
        parts.append((merge([ellipse(-0.45, 0.05, 0.48, 0.66), ellipse(0.45, 0.05, 0.48, 0.66)]), p2))
        parts.append((ellipse(0, 0.05, 0.46, 0.72), p1))
        hl.append((ellipse(-0.14, -0.2, 0.07, 0.28), tint(p1, 0.5)))
    elif shape == "crown":
        parts.append((merge(petal(0.0, 1.05, 0.26, **FLAME).rot(a).move(0, 0.4) for a in (-60, -30, 0, 30, 60)), p1))
        parts.append((ellipse(0, 0.42, 0.62, 0.3), p2))
        hl.append((merge(circle(math.sin(math.radians(a)) * 0.95, 0.4 - math.cos(math.radians(a)) * 0.95, 0.09)
                         for a in (-60, 0, 60)), tint(p1, 0.7)))
    elif shape == "leafy":
        mp = smooth([(0, -1.0), (0.22, -0.55), (0.75, -0.62), (0.52, -0.2), (0.85, 0.1), (0.3, 0.15),
                     (0.1, 0.55), (-0.1, 0.55), (-0.3, 0.15), (-0.85, 0.1), (-0.52, -0.2), (-0.75, -0.62),
                     (-0.22, -0.55)], True, 0.6)
        parts.append((mp, p1))
        hl.append((merge([Geo().M(0, 0.5).L(0, -0.75), Geo().M(0, 0).L(0.5, -0.35), Geo().M(0, 0).L(-0.5, -0.35)]),
                   "LINE:" + shade(p1, 0.3)))
    else:
        parts.append((circle(0, 0, 1.0), p1))
    return parts, hl


def draw_flower(layer, f, x, y, size, stem=0.0, deg=0.0, crystal=False, ow=None, out=None,
                shape=None, leaves=True, stem_bend=0.0):
    """Head centered at (x, y), radius `size` px. Stem goes down `stem` px."""
    shape = shape or f["shape"]
    ow = ow if ow is not None else max(2.2, size * 0.11)
    oc = out or f["out"]
    parts, hl = glyph(shape, f, crystal)
    T = lambda g: g.scale(size).rot(deg).move(x, y)
    # stem + leaves
    if stem > 0:
        sx = x + stem_bend
        sg = Geo().M(x, y + size * 0.3).Q(x + stem_bend * 1.4, y + stem * 0.5, sx, y + stem)
        lw = max(3.0, size * 0.16)
        layer.path(sg, fill="none", stroke=oc, sw=lw + ow * 2)
        lv = []
        if leaves:
            ly = y + stem * 0.62
            lx = x + stem_bend * 0.9
            lv = [leaf(size * 0.95, size * 0.3).rot(-55).move(lx, ly),
                  leaf(size * 0.8, size * 0.26).rot(50).move(lx, ly + stem * 0.16)]
            layer.under(merge(lv), oc, ow)
        layer.path(sg, fill="none", stroke=f["leaf"], sw=lw)
        if lv:
            layer.fill(merge(lv), f["leaf_lt"] if lum(f["leaf_lt"]) < 0.75 else f["leaf"])
    geos = [T(g) for g, _ in parts]
    layer.under(merge(geos), oc, ow)
    for g, (_, col) in zip(geos, parts):
        layer.fill(g, col)
    for g, col in hl:
        if isinstance(col, str) and col.startswith("LINE:"):
            layer.line(T(g), col[5:], max(1.5, size * 0.06), op=0.8)
        else:
            layer.fill(T(g), col, op=0.95)
    return layer


def tuft(x, y, h, rnd, n=3, spread=None):
    """Grass tuft (3 blades) as one Geo, base at (x, y)."""
    spread = spread or h * 0.35
    g = Geo()
    for i in range(n):
        t = (i - (n - 1) / 2) / max(1, (n - 1) / 2)
        L = h * (0.75 + 0.3 * rnd.random()) * (1 - 0.25 * abs(t))
        g += blade(L, h * 0.07, t * spread * 0.9).move(x + t * spread * 0.45, y)
    return g


def leaf_shape(kind="oak"):
    """Falling-leaf glyphs (unit size, stem at origin pointing down)."""
    if kind == "maple":
        return smooth([(0, -1.0), (0.2, -0.6), (0.62, -0.78), (0.5, -0.32), (0.95, -0.18), (0.55, 0.05),
                       (0.62, 0.38), (0.15, 0.22), (0.06, 0.6), (-0.06, 0.6), (-0.15, 0.22), (-0.62, 0.38),
                       (-0.55, 0.05), (-0.95, -0.18), (-0.5, -0.32), (-0.62, -0.78), (-0.2, -0.6)], True, 0.45)
    if kind == "oak":
        pts = []
        for i in range(13):
            t = i / 12
            ang = math.pi * t
            r = 0.42 + (0.12 if i % 2 else 0)
            pts.append((math.sin(ang) * r * (1.1 - t * 0.3), -1 + t * 1.7))
        back = [(-x, y) for x, y in reversed(pts[1:-1])]
        return smooth(pts + back, True, 0.8)
    # birch / round
    return leaf(1.6, 0.55).move(0, 0.6)
