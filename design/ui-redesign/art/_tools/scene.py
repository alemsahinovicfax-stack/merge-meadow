"""Shared scenery recipes (flat background planes + sticker props)."""
from __future__ import annotations

import math

from svgkit import (Geo, blade, circle, cloud, ellipse, hill, leaf, merge, mix, petal, poly, rrect,
                    shade, smooth, sparkle, star, tint, ridge, POINTED, OVAL)


def vgrad(doc, gid, y0, y1, colors):
    stops = [(i / (len(colors) - 1), c) for i, c in enumerate(colors)]
    return doc.lin(gid, 0, y0, 0, y1, stops)


def glow(layer, x, y, r, color, op=0.5, rings=3, eid=None):
    """Cheap glow: concentric circles with falling opacity (no gradient/filter)."""
    g = Geo()
    for i in range(rings):
        rr = r * (1 - i / rings)
        layer.fill(circle(x, y, rr), color, op=op / rings * (1 if i else 0.8),
                   eid=(f"{eid}-{i}" if eid else None))
    return layer


def radial_glow(doc, layer, gid, x, y, r, color, op=0.6, eid=None):
    url = doc.rad(gid, x, y, r, [(0, (color, op)), (0.55, (color, op * 0.35)), (1, (color, 0))])
    layer.fill(circle(x, y, r), url, eid=eid)


def starfield(rng, n, x0, y0, x1, y1, r0, r1, avoid=None):
    g = Geo()
    pts = []
    for _ in range(n):
        for _try in range(10):
            x, y = rng.uniform(x0, x1), rng.uniform(y0, y1)
            if avoid and any((x - ax) ** 2 + (y - ay) ** 2 < ar * ar for ax, ay, ar in avoid):
                continue
            break
        r = rng.uniform(r0, r1)
        pts.append((x, y, r))
        g += circle(x, y, r)
    return g, pts


def fir(x, y, h, w=None) -> Geo:
    """Fir tree silhouette, base at (x, y), height h (kit shape `fir`)."""
    w = w or h * 0.72
    s = w / 0.72
    tiers = [(-0.12, -0.52, 0.36), (-0.4, -0.78, 0.29), (-0.68, -1.0, 0.2)]
    g = rrect(x - 0.04 * s, y - 0.14 * h, 0.08 * s, 0.14 * h, 2)
    for yb, yt, hw in tiers:
        g += smooth([(x - hw * s, y + yb * h), (x - hw * s * 0.5, y + (yb + yt) * 0.5 * h + 0.03 * h),
                     (x, y + yt * h), (x + hw * s * 0.5, y + (yb + yt) * 0.5 * h + 0.03 * h),
                     (x + hw * s, y + yb * h), (x, y + (yb + 0.04) * h)], True, 0.35)
    return g


def round_tree(x, y, h):
    """Orchard tree: (trunk, crown) Geos, base at (x, y)."""
    trunk = Geo().M(x - h * 0.05, y).L(x - h * 0.035, y - h * 0.5).L(x + h * 0.035, y - h * 0.5).L(x + h * 0.05, y).Z()
    crown = merge([circle(x - h * 0.19, y - h * 0.56, h * 0.22), circle(x + h * 0.19, y - h * 0.56, h * 0.22),
                   circle(x, y - h * 0.7, h * 0.28)])
    return trunk, crown


def snowcap(x, y, h):
    return merge([ellipse(x, y - h * 0.9, h * 0.2, h * 0.075), ellipse(x - h * 0.24, y - h * 0.74, h * 0.13, h * 0.055),
                  ellipse(x + h * 0.24, y - h * 0.74, h * 0.13, h * 0.055)])


def catenary(x0, y0, x1, y1, sag, steps=24):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        x = x0 + (x1 - x0) * t
        y = y0 + (y1 - y0) * t + sag * 4 * t * (1 - t)
        pts.append((x, y))
    return pts


def polyline(pts) -> Geo:
    g = Geo().M(*pts[0])
    for p in pts[1:]:
        g.L(*p)
    return g


def grass_band(rng, x0, x1, y, h, dens=14.0, bend=0.35) -> Geo:
    """Row of grass blades along y (base), one Geo."""
    g = Geo()
    x = x0
    while x < x1:
        L = h * rng.uniform(0.55, 1.0)
        g += blade(L, rng.uniform(3.0, 5.5) * h / 60, rng.uniform(-bend, bend) * L).move(x, y + rng.uniform(0, 6))
        x += rng.uniform(dens * 0.6, dens * 1.3)
    return g


def scallop_edge(x0, x1, y, r, down=True) -> Geo:
    """Row of semicircles (cloud bank / foam / bunting edge) as one closed shape."""
    g = Geo().M(x0, y)
    x = x0
    sgn = 1 if down else -1
    while x < x1:
        g.C(x, y + sgn * r * 1.33, x + 2 * r, y + sgn * r * 1.33, x + 2 * r, y)
        x += 2 * r
    return g


def lantern(x, y, s, lit=True, body="#FFB88C", glowc="#FFE3B8", cap="#3B2F55", dim="#7E6698"):
    """Paper lantern hanging at (x, y) (top of cord). Returns list of (Geo, fill, op)."""
    out = []
    col = body if lit else dim
    cy = y + s * 1.2
    out.append((Geo().M(x, y).L(x, y + s * 0.42), "CORD", 1))
    out.append((ellipse(x, cy, s * 0.62, s * 0.75), col, 1))
    if lit:
        out.append((ellipse(x, cy + s * 0.05, s * 0.3, s * 0.5), glowc, 1))
    out.append((merge([Geo().M(x - s * 0.36, cy - s * 0.6).Q(x - s * 0.62, cy, x - s * 0.36, cy + s * 0.6),
                       Geo().M(x + s * 0.36, cy - s * 0.6).Q(x + s * 0.62, cy, x + s * 0.36, cy + s * 0.6)]),
                "RIB", 1))
    out.append((rrect(x - s * 0.34, cy - s * 0.86, s * 0.68, s * 0.2, s * 0.06), cap, 1))
    out.append((rrect(x - s * 0.28, cy + s * 0.68, s * 0.56, s * 0.16, s * 0.05), cap, 1))
    return out


def bunting(x0, y0, x1, y1, sag, colors, size=34, gap=1.0):
    """Pennant flags along a catenary: (cord_pts, [(Geo, color)])."""
    pts = catenary(x0, y0, x1, y1, sag, 60)
    flags = []
    total = 0
    seg = []
    for a, b in zip(pts, pts[1:]):
        total += math.dist(a, b)
        seg.append(total)
    step = size * (1 + gap)
    d = step * 0.5
    i = 0
    k = 0
    while d < total - size * 0.5:
        while seg[i] < d:
            i += 1
        a, b = pts[i], pts[i + 1]
        ang = math.atan2(b[1] - a[1], b[0] - a[0])
        cx, cy = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        tri = poly([(-size / 2, 0), (size / 2, 0), (0, size * 1.15)])
        flags.append((tri.rot(math.degrees(ang)).move(cx, cy), colors[k % len(colors)]))
        k += 1
        d += step
    return pts, flags


def ice_frame(x0, x1, rnd, y=34, hmin=34, hmax=96):
    """Snow ledge with chunky icicles hanging below it.

    Returns (snow, icicles, highlights) Geos. Draw: icicles (under + fill),
    highlights, then the snow ledge on top so it covers the icicle roots.
    """
    snow = Geo().M(x0, -30).L(x0, y)
    x = x0
    while x < x1:
        w = rnd.uniform(46, 80)
        dep = rnd.uniform(8, 18)
        snow.C(x + w * 0.15, y + dep, x + w * 0.85, y + dep, x + w, y)
        x += w
    snow.L(x, -30).Z()
    ice, hl = Geo(), Geo()
    x = x0 + rnd.uniform(10, 30)
    while x < x1:
        w = rnd.uniform(24, 40)
        h = rnd.uniform(hmin, hmax) if rnd.random() < 0.65 else rnd.uniform(16, 28)
        cx = x + w / 2
        top = y - 6
        ice += (Geo().M(cx - w / 2, top).C(cx - w / 2, top + h * 0.45, cx - w * 0.14, top + h * 0.85, cx, top + h)
                .C(cx + w * 0.14, top + h * 0.85, cx + w / 2, top + h * 0.45, cx + w / 2, top).Z())
        hl += ellipse(cx - w * 0.2, top + h * 0.32, w * 0.07, h * 0.2)
        x += w + rnd.uniform(4, 26)
    return snow, ice, hl


def draw_ice_frame(layer, x0, x1, rnd, y=34, out="#6F8FB8", ice="#C9DFF5", snow="#FFFFFF", hmin=34, hmax=96):
    s, i, h = ice_frame(x0, x1, rnd, y, hmin, hmax)
    layer.under(i, out, 2.6)
    layer.fill(i, ice)
    layer.fill(h, "#FFFFFF", op=0.85)
    layer.under(s, out, 2.8)
    layer.fill(s, snow)
    layer.fill(merge(ellipse(x, y - 14, 18, 4) for x in range(int(x0) + 40, int(x1), 140)), "#E4EEFA")
    return layer
