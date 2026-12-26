"""svgkit — small SVG toolkit for the Merge Meadow UI redesign art.

Everything is plain Python (no deps). Geometry is kept as cubic Bezier
segments so that shapes can be transformed and merged into ONE <path>
(fewer nodes = cheaper in Godot's ThorVG importer and in the browser).

Rules the output follows (checked by `validate`):
  * root <svg> has a viewBox, no width/height surprises
  * no <image>, <filter>, <mask>, <text>, <style>, <foreignObject>, <script>, <use>
  * no filter=/mask=/style= attributes (Godot cannot rasterize them reliably)
  * gradients only as userSpaceOnUse linear/radial (ThorVG supports these)
  * layer groups are <g id="layer-...">
"""
from __future__ import annotations

import math
import os
import random
import re
import xml.etree.ElementTree as ET

INK = "#2D3436"        # UI outline ink (UiPalette.OUTLINE)
INK_DARK = "#1A1A14"   # dark text / shadows
CREAM = "#FFF8F0"      # warm white
MINT = "#A8E6CF"
LAVENDER = "#D4A5FF"
PEACH = "#FFB88C"
GOLD = "#FFD56B"
GOLD_UI = "#E8C44A"
PEACH_EDGE = "#E8A374"
RARITY_BG = {1: "#B8D4F0", 2: "#DCC2FB", 3: "#FFDB80"}
RARITY_DEEP = {1: "#3F86D1", 2: "#8A56D6", 3: "#E0A21C"}


# ----------------------------------------------------------------- numbers / colors

def n(v: float) -> str:
    s = f"{v:.1f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "", "-") else s


def rgb(h: str):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def hx(c) -> str:
    r, g, b = (max(0, min(255, round(x * 255))) for x in c)
    return f"#{r:02X}{g:02X}{b:02X}"


def mix(a: str, b: str, t: float) -> str:
    ca, cb = rgb(a), rgb(b)
    return hx(tuple(x + (y - x) * t for x, y in zip(ca, cb)))


def shade(c: str, t: float) -> str:
    return mix(c, "#000000", t)


def tint(c: str, t: float) -> str:
    return mix(c, "#FFFFFF", t)


def lum(c: str) -> float:
    def ch(x):
        return x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(x) for x in rgb(c))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def mul(c: str, k) -> str:
    """Multiply a color by an RGB factor (same math as Godot `modulate`)."""
    return hx(tuple(x * f for x, f in zip(rgb(c), k)))


def hue_shift(c: str, deg: float, sat: float = 1.0, light: float = 0.0) -> str:
    import colorsys
    r, g, b = rgb(c)
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    h = (h + deg / 360.0) % 1.0
    s = max(0, min(1, s * sat))
    l = max(0, min(1, l + light))
    return hx(colorsys.hls_to_rgb(h, l, s))


# ----------------------------------------------------------------- geometry

K = 0.5522847498  # circle -> cubic


class Geo:
    """A path made of subpaths with M/L/C/Z commands, absolute coordinates."""

    def __init__(self, cmds=None):
        self.cmds = list(cmds or [])

    # building
    def M(self, x, y):
        self.cmds.append(("M", (x, y)))
        return self

    def L(self, x, y):
        self.cmds.append(("L", (x, y)))
        return self

    def C(self, x1, y1, x2, y2, x, y):
        self.cmds.append(("C", (x1, y1), (x2, y2), (x, y)))
        return self

    def Q(self, x1, y1, x, y):
        px, py = self._cur()
        return self.C(px + 2 / 3 * (x1 - px), py + 2 / 3 * (y1 - py),
                      x + 2 / 3 * (x1 - x), y + 2 / 3 * (y1 - y), x, y)

    def Z(self):
        self.cmds.append(("Z",))
        return self

    def _cur(self):
        start = (0, 0)
        cur = (0, 0)
        for c in self.cmds:
            if c[0] == "M":
                start = cur = c[1]
            elif c[0] == "Z":
                cur = start
            else:
                cur = c[-1]
        return cur

    def __add__(self, other: "Geo") -> "Geo":
        return Geo(self.cmds + other.cmds)

    def __iadd__(self, other: "Geo"):
        self.cmds += other.cmds
        return self

    def empty(self) -> bool:
        return not self.cmds

    # transforms (affine, baked into coordinates)
    def affine(self, a, b, c, d, e, f) -> "Geo":
        def tp(p):
            x, y = p
            return (a * x + c * y + e, b * x + d * y + f)
        out = []
        for cmd in self.cmds:
            if cmd[0] == "Z":
                out.append(cmd)
            else:
                out.append((cmd[0],) + tuple(tp(p) for p in cmd[1:]))
        return Geo(out)

    def move(self, dx, dy) -> "Geo":
        return self.affine(1, 0, 0, 1, dx, dy)

    def scale(self, sx, sy=None, cx=0.0, cy=0.0) -> "Geo":
        sy = sx if sy is None else sy
        return self.affine(sx, 0, 0, sy, cx - sx * cx, cy - sy * cy)

    def rot(self, deg, cx=0.0, cy=0.0) -> "Geo":
        r = math.radians(deg)
        co, si = math.cos(r), math.sin(r)
        return self.affine(co, si, -si, co, cx - co * cx + si * cy, cy - si * cx - co * cy)

    def flipx(self, cx=0.0) -> "Geo":
        return self.affine(-1, 0, 0, 1, 2 * cx, 0)

    def flipy(self, cy=0.0) -> "Geo":
        return self.affine(1, 0, 0, -1, 0, 2 * cy)

    def place(self, x, y, s=1.0, deg=0.0, sx=None) -> "Geo":
        """Local shape (origin = anchor) -> scaled, rotated, moved."""
        g = self.scale(s if sx is None else sx, s)
        if deg:
            g = g.rot(deg)
        return g.move(x, y)

    def bbox(self):
        xs, ys = [], []
        for cmd in self.cmds:
            for p in cmd[1:]:
                xs.append(p[0])
                ys.append(p[1])
        if not xs:
            return (0, 0, 0, 0)
        return (min(xs), min(ys), max(xs), max(ys))

    def d(self) -> str:
        out = []
        for cmd in self.cmds:
            k = cmd[0]
            if k == "Z":
                out.append("Z")
            elif k in ("M", "L"):
                out.append(f"{k}{n(cmd[1][0])} {n(cmd[1][1])}")
            else:
                (x1, y1), (x2, y2), (x, y) = cmd[1:]
                out.append(f"C{n(x1)} {n(y1)} {n(x2)} {n(y2)} {n(x)} {n(y)}")
        return "".join(out)


def merge(geos) -> Geo:
    g = Geo()
    for x in geos:
        g += x
    return g


# primitives ------------------------------------------------------------

def ellipse(cx, cy, rx, ry, deg=0.0) -> Geo:
    kx, ky = rx * K, ry * K
    g = (Geo().M(cx + rx, cy)
         .C(cx + rx, cy + ky, cx + kx, cy + ry, cx, cy + ry)
         .C(cx - kx, cy + ry, cx - rx, cy + ky, cx - rx, cy)
         .C(cx - rx, cy - ky, cx - kx, cy - ry, cx, cy - ry)
         .C(cx + kx, cy - ry, cx + rx, cy - ky, cx + rx, cy).Z())
    return g.rot(deg, cx, cy) if deg else g


def circle(cx, cy, r) -> Geo:
    return ellipse(cx, cy, r, r)


def rrect(x, y, w, h, r=0.0) -> Geo:
    r = max(0.0, min(r, w / 2, h / 2))
    if r <= 0:
        return Geo().M(x, y).L(x + w, y).L(x + w, y + h).L(x, y + h).Z()
    k = r * (1 - K)
    return (Geo().M(x + r, y).L(x + w - r, y)
            .C(x + w - k, y, x + w, y + k, x + w, y + r).L(x + w, y + h - r)
            .C(x + w, y + h - k, x + w - k, y + h, x + w - r, y + h).L(x + r, y + h)
            .C(x + k, y + h, x, y + h - k, x, y + h - r).L(x, y + r)
            .C(x, y + k, x + k, y, x + r, y).Z())


def poly(pts, close=True) -> Geo:
    g = Geo().M(*pts[0])
    for p in pts[1:]:
        g.L(*p)
    if close:
        g.Z()
    return g


def line(x1, y1, x2, y2) -> Geo:
    return Geo().M(x1, y1).L(x2, y2)


def smooth(pts, closed=True, t=1.0) -> Geo:
    """Catmull-Rom spline through points, as cubic Beziers."""
    m = len(pts)
    if m < 3:
        return poly(pts, closed)
    g = Geo().M(*pts[0])
    rng = range(m) if closed else range(m - 1)
    for i in rng:
        p0 = pts[(i - 1) % m] if (closed or i > 0) else pts[i]
        p1 = pts[i]
        p2 = pts[(i + 1) % m]
        p3 = pts[(i + 2) % m] if (closed or i + 2 < m) else p2
        c1 = (p1[0] + (p2[0] - p0[0]) * t / 6, p1[1] + (p2[1] - p0[1]) * t / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) * t / 6, p2[1] - (p3[1] - p1[1]) * t / 6)
        g.C(c1[0], c1[1], c2[0], c2[1], p2[0], p2[1])
    if closed:
        g.Z()
    return g


def star(cx, cy, ro, ri, pts=5, deg=-90.0, round_k=0.0) -> Geo:
    out = []
    for i in range(pts * 2):
        a = math.radians(deg + 180.0 * i / pts)
        r = ro if i % 2 == 0 else ri
        out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    if round_k > 0:
        return smooth(out, True, round_k)
    return poly(out)


def sparkle(cx, cy, s, k=0.16, sy=None) -> Geo:
    """Four-point twinkle (same recipe as flowers_gen.p_sparkle)."""
    sy = s if sy is None else sy
    return (Geo().M(cx, cy - sy).Q(cx + s * k, cy - sy * k, cx + s, cy)
            .Q(cx + s * k, cy + sy * k, cx, cy + sy)
            .Q(cx - s * k, cy + sy * k, cx - s, cy)
            .Q(cx - s * k, cy - sy * k, cx, cy - sy).Z())


def petal(r0, r1, w, bk=0.8, by=0.2, tk=1.2, ty=0.04) -> Geo:
    """Petal pointing up (-y) from r0 to r1 (flowers_gen.p_petal)."""
    L = r1 - r0
    x1, y1 = -w * bk, -(r0 + L * by)
    x2, y2 = -w * tk, -(r1 - L * ty)
    return (Geo().M(0, -r0).C(x1, y1, x2, y2, 0, -r1)
            .C(-x2, y2, -x1, y1, 0, -r0).Z())


OVAL = dict(bk=0.55, by=0.25, tk=1.25, ty=0.02)
POINTED = dict(bk=1.1, by=0.18, tk=0.85, ty=0.4)
FLAME = dict(bk=1.0, by=0.0, tk=1.15, ty=0.45)
BUD = dict(bk=1.1, by=0.0, tk=0.95, ty=0.22)
ROUND = dict(bk=0.9, by=0.15, tk=1.35, ty=-0.05)


def leaf(L, W, tipk=0.55) -> Geo:
    """Leaf pointing up from origin, length L, half-width W."""
    return (Geo().M(0, 0).C(W * 1.1, -L * 0.2, W * 0.9, -L * tipk - L * 0.2, 0, -L)
            .C(-W * 0.9, -L * tipk - L * 0.2, -W * 1.1, -L * 0.2, 0, 0).Z())


def blade(L, W, bend=0.0) -> Geo:
    """Grass blade from origin up, slight bend (positive = right)."""
    return (Geo().M(-W, 0).Q(-W * 0.4 + bend * 0.5, -L * 0.55, bend, -L)
            .Q(W * 0.4 + bend * 0.5, -L * 0.55, W, 0).Z())


def heart(W, H) -> Geo:
    return (Geo().M(0, 0).C(-W * 0.2, -H * 0.25, -W, -H * 0.45, -W * 0.55, -H * 0.9)
            .C(-W * 0.3, -H * 1.1, 0, -H * 0.95, 0, -H * 0.75)
            .C(0, -H * 0.95, W * 0.3, -H * 1.1, W * 0.55, -H * 0.9)
            .C(W, -H * 0.45, W * 0.2, -H * 0.25, 0, 0).Z())


def radial(g: Geo, cx, cy, count, offset=0.0) -> Geo:
    return merge(g.rot(offset + 360.0 * i / count).move(cx, cy) for i in range(count))


def ridge(x0, x1, y, waves, step=20.0, phase=0.0):
    """Hill line: list of points. waves = [(amp, wavelength), ...]."""
    pts = []
    x = x0
    while x <= x1 + 0.01:
        yy = y
        for i, (a, wl) in enumerate(waves):
            yy += a * math.sin((x / wl) * 2 * math.pi + phase * (i + 1) + i * 1.7)
        pts.append((x, yy))
        x += step
    return pts


def hill(x0, x1, y, waves, bottom, step=24.0, phase=0.0) -> Geo:
    pts = ridge(x0, x1, y, waves, step, phase)
    g = smooth(pts, closed=False, t=1.0)
    g.L(x1, bottom).L(x0, bottom).Z()
    return g


def cloud(cx, cy, w, h=None) -> Geo:
    """Flat cartoon cloud: union of circles (same winding -> union)."""
    h = h or w * 0.42
    parts = [ellipse(cx - w * 0.24, cy, w * 0.28, h * 0.42),
             ellipse(cx + w * 0.04, cy - h * 0.18, w * 0.27, h * 0.55),
             ellipse(cx + w * 0.3, cy + h * 0.02, w * 0.2, h * 0.36),
             rrect(cx - w * 0.5, cy, w, h * 0.3, h * 0.15)]
    return merge(parts)


# ----------------------------------------------------------------- document

class Layer:
    def __init__(self, lid: str):
        self.id = lid
        self.items = []  # strings or Layer

    def raw(self, s: str):
        self.items.append(s)
        return self

    def sub(self, lid: str) -> "Layer":
        lay = Layer(lid)
        self.items.append(lay)
        return lay

    def path(self, g: Geo, fill="none", stroke=None, sw=None, op=None, fop=None,
             cap="round", join="round", eid=None, extra=""):
        if g.empty():
            return self
        a = [f'd="{g.d()}"', f'fill="{fill}"']
        if fop is not None and fop < 1:
            a.append(f'fill-opacity="{n2(fop)}"')
        if stroke:
            a.append(f'stroke="{stroke}" stroke-width="{n(sw or 2)}"')
            a.append(f'stroke-linejoin="{join}"')
            if cap:
                a.append(f'stroke-linecap="{cap}"')
        if op is not None and op < 1:
            a.append(f'opacity="{n2(op)}"')
        if eid:
            a.insert(0, f'id="{eid}"')
        if extra:
            a.append(extra)
        self.items.append("<path " + " ".join(a) + "/>")
        return self

    def fill(self, g: Geo, color, op=None, eid=None):
        return self.path(g, fill=color, op=op, eid=eid)

    def line(self, g: Geo, color, w, op=None, cap="round", eid=None):
        return self.path(g, fill="none", stroke=color, sw=w, op=op, cap=cap, eid=eid)

    def ink(self, g: Geo, fill, w=3.0, color=INK, op=None, eid=None):
        """Fill + ink outline in one element (UI ornament style)."""
        return self.path(g, fill=fill, stroke=color, sw=w, op=op, eid=eid)

    def sticker(self, g: Geo, fill, ow=5.0, out=None, eid=None, op=None):
        """Flower-style sticker: thick underlay in a darker tone + clean fill."""
        oc = out or shade(fill, 0.45)
        self.path(g, fill=oc, stroke=oc, sw=ow * 2, eid=(eid + "-o") if eid else None, op=op)
        self.path(g, fill=fill, eid=eid, op=op)
        return self

    def under(self, g: Geo, color, ow):
        """Only the outline underlay (draw several fills on top later)."""
        return self.path(g, fill=color, stroke=color, sw=ow * 2)

    def render(self, depth=1) -> str:
        ind = ""
        body = []
        for it in self.items:
            if isinstance(it, Layer):
                if it.items:
                    body.append(it.render(depth + 1))
            else:
                body.append(it)
        return f'<g id="{self.id}">' + "".join(body) + "</g>"

    def count(self) -> int:
        c = 0
        for it in self.items:
            if isinstance(it, Layer):
                c += 1 + it.count()
            else:
                c += 1
        return c


def n2(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return s or "0"


class Doc:
    def __init__(self, w, h, vb=None, note=""):
        self.w, self.h = w, h
        self.vb = vb or (0, 0, w, h)
        self.note = note
        self.layers: list[Layer] = []
        self.defs: dict[str, str] = {}

    def layer(self, lid: str) -> Layer:
        lay = Layer(lid if lid.startswith("layer-") else "layer-" + lid)
        self.layers.append(lay)
        return lay

    def get(self, lid: str) -> Layer:
        for l in self.layers:
            if l.id == lid or l.id == "layer-" + lid:
                return l
        raise KeyError(lid)

    # gradients (userSpaceOnUse only)
    def lin(self, gid, x1, y1, x2, y2, stops):
        st = "".join(_stop(o, c) for o, c in stops)
        self.defs[gid] = (f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" '
                          f'x1="{n(x1)}" y1="{n(y1)}" x2="{n(x2)}" y2="{n(y2)}">{st}</linearGradient>')
        return f"url(#{gid})"

    def rad(self, gid, cx, cy, r, stops, fx=None, fy=None):
        st = "".join(_stop(o, c) for o, c in stops)
        f = f' fx="{n(fx)}" fy="{n(fy)}"' if fx is not None else ""
        self.defs[gid] = (f'<radialGradient id="{gid}" gradientUnits="userSpaceOnUse" '
                          f'cx="{n(cx)}" cy="{n(cy)}" r="{n(r)}"{f}>{st}</radialGradient>')
        return f"url(#{gid})"

    def svg(self, layers=None, vb=None, note=None) -> str:
        layers = self.layers if layers is None else layers
        vb = vb or self.vb
        body = "".join(l.render() for l in layers if l.items)
        used = [d for gid, d in self.defs.items() if f"url(#{gid})" in body]
        defs = f"<defs>{''.join(used)}</defs>" if used else ""
        w = vb[2]
        h = vb[3]
        note = self.note if note is None else note
        cm = f"<!-- {note} -->" if note else ""
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{n(w)}" height="{n(h)}" '
                f'viewBox="{n(vb[0])} {n(vb[1])} {n(w)} {n(h)}">{cm}{defs}{body}</svg>\n')


def _stop(o, c):
    if isinstance(c, tuple):
        col, op = c
        return f'<stop offset="{n2(o)}" stop-color="{col}" stop-opacity="{n2(op)}"/>'
    return f'<stop offset="{n2(o)}" stop-color="{c}"/>'


# ----------------------------------------------------------------- writing + validation

FORBIDDEN_TAGS = {"image", "filter", "mask", "text", "style", "foreignObject", "script", "use",
                  "pattern", "symbol", "tspan"}
FORBIDDEN_ATTRS = {"filter", "mask", "style", "href", "{http://www.w3.org/1999/xlink}href"}

WRITTEN: list[dict] = []


def write(path: str, svg: str, kind: str = ""):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(svg)
    info = validate(path, svg)
    info["kind"] = kind
    WRITTEN.append(info)
    return info


def validate(path: str, svg: str) -> dict:
    root = ET.fromstring(svg)
    tag = lambda e: e.tag.split("}")[-1]
    assert tag(root) == "svg", path
    assert root.get("viewBox"), f"{path}: no viewBox"
    nodes = 0
    layers = []
    for e in root.iter():
        t = tag(e)
        if t in FORBIDDEN_TAGS:
            raise ValueError(f"{path}: forbidden <{t}>")
        for a in e.attrib:
            if a in FORBIDDEN_ATTRS:
                raise ValueError(f"{path}: forbidden attribute {a}")
        if t in ("radialGradient", "linearGradient") and e.get("gradientUnits") != "userSpaceOnUse":
            raise ValueError(f"{path}: gradient must be userSpaceOnUse")
        if t not in ("svg", "defs", "stop") and t != "radialGradient" and t != "linearGradient":
            nodes += 1
        if t == "g" and (e.get("id") or "").startswith("layer-"):
            layers.append(e.get("id"))
    return {"path": path, "bytes": len(svg.encode("utf-8")), "nodes": nodes, "layers": layers,
            "viewBox": root.get("viewBox")}


def rng(seed) -> random.Random:
    return random.Random(seed)
