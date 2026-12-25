"""Run reward bush (RewardBush) as SVG: 8 seasons x 3 shapes x back/front + a burst leaf.

Run from repo root:  python scripts/art/run_bush_gen.py
Then import:         .\\scripts\\godot-import.ps1   (commit the *.import files too)
Plan: docs/06-production/plan-fix-tel-9a-grm.md (FIX-TEL-9a, 2026-12-10).

The bush is drawn in three layers by reward_bush.gd: BACK (shadow + rear foliage), the REWARD
(the real flower(s) / N coins, drawn by the game), FRONT (lower foliage clumps that hide the
flower stems and tuck the coins in). The CD bush (design_handoff_run_hud_v2) was the same blob in
every season with a new colour; here every season gets its own TEXTURE:
  country_bloom  - leafy scalloped clumps, leaf ticks, white daisies + pink clover heads
  frost_orchard  - icy teal, snow caps dripping over every clump, ice sparkles, frost berries
  lantern_meadow - deep dusk green, small scallops, fireflies, a paper lantern on a twig
  amber_canopy   - pointy maple-leaf edge, red/orange leaves over gold, acorns
  moonlit_warren - moonlit blue-teal, soft rim light, silver sparkles, a crescent, moonflowers
  coral_tide     - coral fingers rising from the back, polyp dots, a shell and bubbles
  starfall_glade - mint with violet speckles, gold stars, a tiny comet
  ember_fen      - olive fen bush, reeds + cattails behind, grass strokes, glowing embers
Every season has 3 shapes (v0 keeps the old file names, then _v1 / _v2); the game also flips the
bush and nudges its tint per spawn, so no two bushes in a run look the same.

Fixed geometry (UiRun.BUSH_* depends on it): canvas 120 x 140, pivot (60, 124), the back dome
top is ~y 28 and the front clumps start at ~y 76 in every shape, so the reward always sits the
same. Season decorations stay off the reward window (x 30-90, y 14-80) on the back layer.
Rules (CD run_hud_v2): flat colours, one outline pass, no blur / glow / gradients.
"""
import math
import os
import random
import sys
import zlib

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join("game", "assets", "run", "bush")
os.makedirs(OUT, exist_ok=True)

W, H = 120, 140
OUTLINE = 10            # stroke under the fill -> 5 px visible rim (same as the CD bush)
SHADOW = '<ellipse cx="60" cy="128" rx="48" ry="9" fill="#121C16" fill-opacity="0.3"/>'

# fill / edge (rim) / light (highlight) / tone (texture marks, a shade darker than fill)
SEASONS = {
    "country_bloom": {"fill": "8ED38A", "edge": "3F7A43", "light": "C6EDB4", "tone": "6DBA6B",
                      "edge_kind": "scallop", "bumps": 9, "depth": 3.0},
    "frost_orchard": {"fill": "A3D9D1", "edge": "3E7C74", "light": "DDF3EE", "tone": "86C3BA",
                      "edge_kind": "smooth", "bumps": 0, "depth": 0.0},
    "lantern_meadow": {"fill": "7FCB99", "edge": "2B6247", "light": "BFEBCF", "tone": "62B07F",
                       "edge_kind": "scallop", "bumps": 12, "depth": 2.4},
    "amber_canopy": {"fill": "F2B65A", "edge": "9A5E24", "light": "FBDDA0", "tone": "E39A3E",
                     "edge_kind": "point", "bumps": 10, "depth": 4.2},
    "moonlit_warren": {"fill": "98CFD6", "edge": "33627A", "light": "D6F0F2", "tone": "7DB8C2",
                       "edge_kind": "scallop", "bumps": 7, "depth": 2.2},
    "coral_tide": {"fill": "F7A796", "edge": "B4574E", "light": "FFD6CC", "tone": "EB8D7C",
                   "edge_kind": "smooth", "bumps": 0, "depth": 0.0},
    "starfall_glade": {"fill": "A6DDBF", "edge": "3A6E52", "light": "D6F2E0", "tone": "88C8A3",
                       "edge_kind": "scallop", "bumps": 8, "depth": 3.0},
    "ember_fen": {"fill": "CFD682", "edge": "6C7233", "light": "EEF1BC", "tone": "B6BE64",
                  "edge_kind": "smooth", "bumps": 0, "depth": 0.0},
    # Build 24 (B1): zlatni grm — ista paleta u svih 8 sezona (tamni ćilibarski rub drži ga čitljivim
    # i na noćnim sezonama); run_controller ga bira umjesto sezonskog lišća.
    "golden": {"fill": "FFD25E", "edge": "9A6410", "light": "FFF3C2", "tone": "F2B33A",
               "edge_kind": "scallop", "bumps": 10, "depth": 2.6},
}

# Shapes: circles (cx, cy, r) + one rounded base rect (x, y, w, h, rx).
BACK = [
    {"c": [(60, 62, 34), (28, 88, 22), (92, 88, 22)], "r": (16, 84, 88, 34, 17)},
    {"c": [(56, 61, 33), (90, 74, 21), (26, 90, 21), (95, 95, 18)], "r": (16, 86, 88, 32, 16)},
    {"c": [(46, 66, 28), (77, 62, 30), (22, 94, 18), (99, 94, 17)], "r": (14, 88, 92, 30, 15)},
]
FRONT = [
    {"c": [(36, 104, 20), (84, 104, 20), (60, 96, 22)], "r": (18, 100, 84, 24, 12)},
    {"c": [(31, 106, 19), (60, 97, 22), (88, 102, 21)], "r": (16, 102, 88, 22, 11)},
    {"c": [(28, 104, 18), (53, 99, 20), (80, 98, 21), (99, 108, 15)], "r": (14, 102, 92, 22, 11)},
]
# Back-layer area the reward covers: keep decorations and loud texture out of it.
REWARD_WIN = (30, 14, 90, 80)


def n(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def _rgb(h):
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def mix(a, b, t):
    A, B = _rgb(a), _rgb(b)
    return "".join(f"{max(0, min(255, round(A[i] + (B[i] - A[i]) * t))):02X}" for i in range(3))


# ---------- silhouettes ----------

def bump_circle(cx, cy, r, bumps, depth, kind, phase):
    """Circle with a leafy edge: 'scallop' = round bulges, 'point' = pointed leaf tips."""
    if kind == "smooth" or bumps <= 0:
        return (f"M{n(cx - r)},{n(cy)}a{n(r)},{n(r)} 0 1,0 {n(2 * r)},0"
                f"a{n(r)},{n(r)} 0 1,0 {n(-2 * r)},0Z")
    step = 2 * math.pi / bumps
    pts = []
    for i in range(bumps):
        a = phase + i * step
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d = f"M{n(pts[0][0])},{n(pts[0][1])}"
    for i in range(bumps):
        a0 = phase + i * step
        am = a0 + step / 2
        x1, y1 = pts[(i + 1) % bumps]
        if kind == "point":
            tip = r + depth
            tx, ty = cx + tip * math.cos(am), cy + tip * math.sin(am)
            c1 = (cx + (r + depth * 0.15) * math.cos(a0 + step * 0.22),
                  cy + (r + depth * 0.15) * math.sin(a0 + step * 0.22))
            c2 = (cx + (r + depth * 0.15) * math.cos(a0 + step * 0.78),
                  cy + (r + depth * 0.15) * math.sin(a0 + step * 0.78))
            d += f" Q{n(c1[0])},{n(c1[1])} {n(tx)},{n(ty)} Q{n(c2[0])},{n(c2[1])} {n(x1)},{n(y1)}"
        else:
            cr = r + depth * 2.0
            d += f" Q{n(cx + cr * math.cos(am))},{n(cy + cr * math.sin(am))} {n(x1)},{n(y1)}"
    return d + "Z"


def shape_paths(shape, pal, seed):
    rnd = random.Random(seed)
    out = []
    for (cx, cy, r) in shape["c"]:
        out.append(bump_circle(cx, cy, r, pal["bumps"], pal["depth"], pal["edge_kind"],
                               rnd.uniform(0, math.pi)))
    x, y, w, h, rx = shape["r"]
    out.append(f"M{n(x + rx)},{n(y)}H{n(x + w - rx)}A{n(rx)},{n(rx)} 0 0 1 {n(x + w)},{n(y + rx)}"
               f"V{n(y + h - rx)}A{n(rx)},{n(rx)} 0 0 1 {n(x + w - rx)},{n(y + h)}H{n(x + rx)}"
               f"A{n(rx)},{n(rx)} 0 0 1 {n(x)},{n(y + h - rx)}V{n(y + rx)}A{n(rx)},{n(rx)} 0 0 1 {n(x + rx)},{n(y)}Z")
    return out


def silhouette(paths, pal):
    rim = "".join(f'<path d="{d}"/>' for d in paths)
    body = "".join(f'<path d="{d}"/>' for d in paths)
    return (f'<g fill="#{pal["edge"]}" stroke="#{pal["edge"]}" stroke-width="{OUTLINE}" '
            f'stroke-linejoin="round">{rim}</g><g fill="#{pal["fill"]}">{body}</g>')


def inside(shape, x, y, margin):
    for (cx, cy, r) in shape["c"]:
        if (x - cx) ** 2 + (y - cy) ** 2 < (r - margin) ** 2:
            return True
    rx0, ry0, rw, rh, _ = shape["r"]
    return rx0 + margin < x < rx0 + rw - margin and ry0 + margin < y < ry0 + rh - margin


def in_window(x, y, win):
    return win[0] < x < win[2] and win[1] < y < win[3]


def scatter(shape, seed, step, margin, avoid=None, ymax=140):
    """Deterministic jittered grid of points inside the shape (texture marks)."""
    rnd = random.Random(seed)
    pts = []
    y = 20.0
    row = 0
    while y < ymax:
        x = 8.0 + (step * 0.5 if row % 2 else 0.0)
        while x < W - 6:
            px, py = x + rnd.uniform(-3.5, 3.5), y + rnd.uniform(-3.5, 3.5)
            if inside(shape, px, py, margin) and not (avoid and in_window(px, py, avoid)):
                pts.append((px, py, rnd.random()))
            x += step
        y += step * 0.82
        row += 1
    return pts


def clip(cid, paths, body):
    defs = "".join(f'<path d="{d}"/>' for d in paths)
    return f'<clipPath id="{cid}">{defs}</clipPath><g clip-path="url(#{cid})">{body}</g>'


def highlights(shape, pal, front):
    out = []
    big = max(shape["c"], key=lambda c: c[2])
    cx, cy, r = big
    rx, ry = (8, 5) if front else (10, 6)
    out.append(f'<ellipse cx="{n(cx - r * 0.38)}" cy="{n(cy - r * 0.5)}" rx="{rx}" ry="{ry}" '
               f'transform="rotate(-28 {n(cx - r * 0.38)} {n(cy - r * 0.5)})" fill="#{pal["light"]}"/>')
    left = min(shape["c"], key=lambda c: c[0])
    if left is not big:
        lx, ly, lr = left
        out.append(f'<ellipse cx="{n(lx - lr * 0.36)}" cy="{n(ly - lr * 0.4)}" rx="5.5" ry="3.6" '
                   f'transform="rotate(-30 {n(lx - lr * 0.36)} {n(ly - lr * 0.4)})" fill="#{pal["light"]}"/>')
    return "".join(out)


# ---------- texture marks ----------

def tex_leaf_ticks(pts, col, w=2.2):
    out = []
    for (x, y, k) in pts:
        a = -35 + k * 70
        out.append(f'<path d="M{n(x - 4)},{n(y + 1.5)} Q{n(x)},{n(y - 3.5)} {n(x + 4)},{n(y + 1.5)}" '
                   f'transform="rotate({n(a)} {n(x)} {n(y)})" fill="none" stroke="#{col}" '
                   f'stroke-width="{n(w)}" stroke-linecap="round"/>')
    return "".join(out)


def tex_v_marks(pts, col):
    out = []
    for (x, y, k) in pts:
        a = -20 + k * 40
        out.append(f'<path d="M{n(x - 3.5)},{n(y - 2.5)} L{n(x)},{n(y + 2)} L{n(x + 3.5)},{n(y - 2.5)}" '
                   f'transform="rotate({n(a)} {n(x)} {n(y)})" fill="none" stroke="#{col}" '
                   f'stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>')
    return "".join(out)


def tex_dots(pts, col, r=1.9, op=1.0):
    o = f' fill-opacity="{n(op)}"' if op < 1 else ""
    return "".join(f'<circle cx="{n(x)}" cy="{n(y)}" r="{n(r * (0.8 + 0.4 * k))}" fill="#{col}"{o}/>'
                   for (x, y, k) in pts)


def tex_maple(pts, col_a, col_b, edge):
    out = []
    for (x, y, k) in pts:
        col = col_a if k < 0.55 else col_b
        a = -40 + k * 80
        s = 4.2 + k * 1.4
        d = (f"M{n(x)},{n(y - s)} L{n(x + s * 0.45)},{n(y - s * 0.25)} L{n(x + s)},{n(y - s * 0.35)} "
             f"L{n(x + s * 0.6)},{n(y + s * 0.3)} L{n(x)},{n(y + s * 0.75)} L{n(x - s * 0.6)},{n(y + s * 0.3)} "
             f"L{n(x - s)},{n(y - s * 0.35)} L{n(x - s * 0.45)},{n(y - s * 0.25)}Z")
        out.append(f'<path d="{d}" transform="rotate({n(a)} {n(x)} {n(y)})" fill="#{col}" '
                   f'stroke="#{edge}" stroke-width="1.2" stroke-linejoin="round"/>')
    return "".join(out)


def tex_grass(pts, col):
    out = []
    for (x, y, k) in pts:
        lean = -3 + k * 6
        out.append(f'<path d="M{n(x)},{n(y + 4)} Q{n(x + lean * 0.3)},{n(y)} {n(x + lean)},{n(y - 5)}" '
                   f'fill="none" stroke="#{col}" stroke-width="2" stroke-linecap="round"/>')
    return "".join(out)


def tex_polyps(pts, fill, ring):
    return "".join(f'<circle cx="{n(x)}" cy="{n(y)}" r="{n(1.8 + k * 1.2)}" fill="#{fill}" '
                   f'stroke="#{ring}" stroke-width="1.1"/>' for (x, y, k) in pts)


# ---------- decorations ----------

def daisy(x, y, s, edge):
    petals = "".join(
        f'<ellipse cx="{n(x + math.cos(a) * s * 0.62)}" cy="{n(y + math.sin(a) * s * 0.62)}" '
        f'rx="{n(s * 0.42)}" ry="{n(s * 0.3)}" transform="rotate({n(math.degrees(a))} '
        f'{n(x + math.cos(a) * s * 0.62)} {n(y + math.sin(a) * s * 0.62)})" fill="#FFF8F0"/>'
        for a in [i * math.pi * 2 / 6 + 0.3 for i in range(6)])
    return (f'<circle cx="{n(x)}" cy="{n(y)}" r="{n(s * 1.02)}" fill="#{edge}"/>{petals}'
            f'<circle cx="{n(x)}" cy="{n(y)}" r="{n(s * 0.36)}" fill="#FFD56B"/>')


def clover_head(x, y, s):
    dots = "".join(f'<circle cx="{n(x + dx * s)}" cy="{n(y + dy * s)}" r="{n(s * 0.42)}" fill="#F7B8D2" '
                   f'stroke="#B0577F" stroke-width="1.1"/>'
                   for dx, dy in [(-0.35, 0.1), (0.35, 0.1), (0, -0.35), (0, 0.3)])
    return dots


def sparkle(x, y, s, fill, edge, sw=1.4):
    k = s * 0.28
    d = (f"M{n(x)},{n(y - s)} Q{n(x + k)},{n(y - k)} {n(x + s)},{n(y)} Q{n(x + k)},{n(y + k)} {n(x)},{n(y + s)} "
         f"Q{n(x - k)},{n(y + k)} {n(x - s)},{n(y)} Q{n(x - k)},{n(y - k)} {n(x)},{n(y - s)}Z")
    return f'<path d="{d}" fill="#{fill}" stroke="#{edge}" stroke-width="{n(sw)}" stroke-linejoin="round"/>'


def star5(x, y, r, fill, edge):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.47
        pts.append(f"{n(x + rr * math.cos(a))},{n(y + rr * math.sin(a))}")
    return (f'<path d="M{" L".join(pts)}Z" fill="#{fill}" stroke="#{edge}" stroke-width="1.5" '
            f'stroke-linejoin="round"/>')


def snow_cap(cx, cy, r, drips, seed):
    """White cap over the top of a clump, with rounded drips (frost_orchard)."""
    rnd = random.Random(seed)
    a0, a1 = math.radians(212), math.radians(328)
    x0, y0 = cx + r * math.cos(a0), cy + r * math.sin(a0)
    x1, y1 = cx + r * math.cos(a1), cy + r * math.sin(a1)
    top = f"M{n(x0)},{n(y0)} A{n(r)},{n(r)} 0 0 1 {n(x1)},{n(y1)}"
    base_y = cy - r * 0.66
    d = top
    xs = [x1 - (x1 - x0) * (i + 0.5) / drips for i in range(drips)]
    prev_x = x1
    for i, xd in enumerate(xs):
        dl = 2.0 + rnd.random() * 3.0
        d += (f" Q{n((prev_x + xd) / 2 + 2)},{n(base_y)} {n(xd + 2.6)},{n(base_y + 0.5)}"
              f" Q{n(xd)},{n(base_y + dl + 2)} {n(xd - 2.6)},{n(base_y + 0.5)}")
        prev_x = xd - 2.6
    d += f" Q{n((prev_x + x0) / 2)},{n(base_y - 1)} {n(x0)},{n(y0)}Z"
    return d


def acorn(x, y, s=1.0):
    return (f'<ellipse cx="{n(x)}" cy="{n(y + 1 * s)}" rx="{n(5.6 * s)}" ry="{n(6.8 * s)}" fill="#B07A44" '
            f'stroke="#5A3A1E" stroke-width="1.5"/>'
            f'<path d="M{n(x - 7 * s)},{n(y - 2 * s)} Q{n(x)},{n(y - 10 * s)} {n(x + 7 * s)},{n(y - 2 * s)}Z" '
            f'fill="#6E4524" stroke="#5A3A1E" stroke-width="1.5" stroke-linejoin="round"/>'
            f'<path d="M{n(x)},{n(y - 7 * s)} l1.5,-3" stroke="#5A3A1E" stroke-width="1.6" stroke-linecap="round"/>')


def lantern(x, y):
    return (f'<path d="M{n(x)},{n(y - 14)} L{n(x)},{n(y - 7)}" stroke="#3B2F55" stroke-width="2.2" '
            f'stroke-linecap="round"/>'
            f'<rect x="{n(x - 4.5)}" y="{n(y - 8)}" width="9" height="4" rx="1.5" fill="#3B2F55"/>'
            f'<ellipse cx="{n(x)}" cy="{n(y + 2)}" rx="6.6" ry="7.4" fill="#FFB88C" stroke="#3B2F55" '
            f'stroke-width="2.2"/>'
            f'<path d="M{n(x)},{n(y - 4.5)} L{n(x)},{n(y + 8.5)}" stroke="#E8894F" stroke-width="1.4"/>'
            f'<circle cx="{n(x - 1.6)}" cy="{n(y)}" r="2.2" fill="#FFE3B8"/>')


def firefly(x, y, s=1.0):
    return (f'<circle cx="{n(x)}" cy="{n(y)}" r="{n(4.6 * s)}" fill="#FFF3B0" fill-opacity="0.45"/>'
            f'<circle cx="{n(x)}" cy="{n(y)}" r="{n(2.3 * s)}" fill="#FFE066" stroke="#8A6A1E" '
            f'stroke-width="0.9"/>')


def crescent(x, y, r):
    return (f'<path d="M{n(x + r * 0.3)},{n(y - r)} A{n(r)},{n(r)} 0 1,0 {n(x + r * 0.3)},{n(y + r)} '
            f'A{n(r * 0.78)},{n(r * 0.78)} 0 1,1 {n(x + r * 0.3)},{n(y - r)}Z" fill="#F4F1FF" '
            f'stroke="#5A62A8" stroke-width="1.5" stroke-linejoin="round"/>')


def moonflower(x, y, s):
    petals = "".join(
        f'<circle cx="{n(x + math.cos(a) * s * 0.55)}" cy="{n(y + math.sin(a) * s * 0.55)}" '
        f'r="{n(s * 0.46)}" fill="#F4F1FF" stroke="#5A62A8" stroke-width="1.2"/>'
        for a in [i * math.pi * 2 / 5 - math.pi / 2 for i in range(5)])
    return petals + f'<circle cx="{n(x)}" cy="{n(y)}" r="{n(s * 0.3)}" fill="#C9C2FF"/>'


def shell(x, y):
    return (f'<path d="M{n(x - 9)},{n(y + 6)} Q{n(x)},{n(y - 14)} {n(x + 9)},{n(y + 6)} Z" fill="#FFF1E8" '
            f'stroke="#B4574E" stroke-width="2" stroke-linejoin="round"/>'
            f'<path d="M{n(x)},{n(y + 6)} L{n(x)},{n(y - 6)} M{n(x - 4.5)},{n(y + 6)} L{n(x - 2.6)},{n(y - 3)} '
            f'M{n(x + 4.5)},{n(y + 6)} L{n(x + 2.6)},{n(y - 3)}" stroke="#D99A8C" stroke-width="1.5" '
            f'stroke-linecap="round"/>')


def bubble(x, y, r):
    return (f'<circle cx="{n(x)}" cy="{n(y)}" r="{n(r)}" fill="#E9FBFF" fill-opacity="0.55" '
            f'stroke="#7FB9C9" stroke-width="1.4"/>'
            f'<circle cx="{n(x - r * 0.35)}" cy="{n(y - r * 0.35)}" r="{n(r * 0.25)}" fill="#FFFFFF"/>')


def ember(x, y, s=1.0):
    return (f'<circle cx="{n(x)}" cy="{n(y)}" r="{n(3.6 * s)}" fill="#FFB074" stroke="#9A4A24" '
            f'stroke-width="1.5"/><circle cx="{n(x - 0.8 * s)}" cy="{n(y - 0.9 * s)}" r="{n(1.2 * s)}" '
            f'fill="#FFE2B0"/>')


def coral_finger(x, y, h, w, lean, pal):
    tipx, tipy = x + lean, y - h
    d = (f"M{n(x - w)},{n(y)} Q{n(x - w + lean * 0.4)},{n(y - h * 0.6)} {n(tipx - w * 0.8)},{n(tipy + w * 0.3)} "
         f"A{n(w * 0.8)},{n(w * 0.8)} 0 0 1 {n(tipx + w * 0.8)},{n(tipy + w * 0.3)} "
         f"Q{n(x + w + lean * 0.4)},{n(y - h * 0.6)} {n(x + w)},{n(y)}Z")
    return d


def reed(x, y, h, lean, col, edge, cattail):
    tx, ty = x + lean, y - h
    out = (f'<path d="M{n(x)},{n(y)} Q{n(x + lean * 0.2)},{n(y - h * 0.5)} {n(tx)},{n(ty)}" fill="none" '
           f'stroke="#{edge}" stroke-width="6" stroke-linecap="round"/>'
           f'<path d="M{n(x)},{n(y)} Q{n(x + lean * 0.2)},{n(y - h * 0.5)} {n(tx)},{n(ty)}" fill="none" '
           f'stroke="#{col}" stroke-width="3" stroke-linecap="round"/>')
    if cattail:
        out += (f'<rect x="{n(tx - 3.6)}" y="{n(ty + 1)}" width="7.2" height="15" rx="3.6" fill="#8A5A32" '
                f'stroke="#4E3018" stroke-width="1.6" transform="rotate({n(lean * 0.9)} {n(tx)} {n(ty + 8)})"/>')
    return out


def blade(x, y, h, lean, col, edge):
    d = f"M{n(x - 3)},{n(y)} Q{n(x + lean * 0.3)},{n(y - h * 0.6)} {n(x + lean)},{n(y - h)} Q{n(x + lean * 0.2 + 2)},{n(y - h * 0.45)} {n(x + 3)},{n(y)}Z"
    return f'<path d="{d}" fill="#{col}" stroke="#{edge}" stroke-width="1.6" stroke-linejoin="round"/>'


# ---------- season layers ----------

def back_layer(season, v):
    pal = SEASONS[season]
    shape = BACK[v]
    paths = shape_paths(shape, pal, zlib.crc32(f"{season}:{v}:b".encode()))
    seed = 1000 + v * 37 + len(season)
    behind = ""      # drawn before the foliage (reeds, coral fingers)
    tex = ""
    deco = ""
    if season == "country_bloom":
        tex = tex_leaf_ticks(scatter(shape, seed, 13, 6, REWARD_WIN), pal["tone"])
        for (x, y) in [[(14, 82), (104, 86)], [(12, 86), (108, 80)], [(10, 90), (106, 90)]][v]:
            deco += clover_head(x, y, 6.5)
    elif season == "frost_orchard":
        tex = tex_dots(scatter(shape, seed, 15, 7, REWARD_WIN), "F2FBFF", 1.6)
        # Snow only on the big dome(s) and the side shoulders - a light dusting, not a cloud pile.
        caps = "".join(f'<path d="{snow_cap(cx, cy, r + 2, 3 if r > 25 else 1, seed + i)}"/>'
                       for i, (cx, cy, r) in enumerate(shape["c"]) if r >= 20)
        deco += (f'<g fill="#F7FAFE" stroke="#8FA5BE" stroke-width="2.4" stroke-linejoin="round">{caps}</g>')
        for (x, y, s) in [[(12, 70, 5), (110, 76, 4)], [(10, 78, 4.5), (112, 64, 5)], [(8, 82, 5), (112, 80, 4)]][v]:
            deco += sparkle(x, y, s, "FFFFFF", "8FA5BE")
        for (x, y) in [[(20, 98), (100, 100)], [(18, 100), (104, 104)], [(16, 102), (102, 100)]][v]:
            deco += f'<circle cx="{x}" cy="{y}" r="3.4" fill="#C9E4FF" stroke="#5E7FA8" stroke-width="1.4"/>'
    elif season == "lantern_meadow":
        tex = tex_v_marks(scatter(shape, seed, 13, 6, REWARD_WIN), pal["tone"])
        for (x, y, s) in [[(14, 76, 1.3), (106, 96, 1.15), (22, 104, 1.0)],
                          [(12, 84, 1.15), (110, 92, 1.3), (16, 106, 1.0)],
                          [(10, 92, 1.3), (108, 84, 1.15), (16, 72, 0.95)]][v]:
            deco += firefly(x, y, s)
        lx, ly = [(96, 72), (104, 76), (102, 74)][v]
        deco += (f'<path d="M{lx - 8},{ly - 16} Q{lx - 2},{ly - 18} {lx},{ly - 14}" fill="none" '
                 f'stroke="#5A3A2A" stroke-width="2.4" stroke-linecap="round"/>' + lantern(lx, ly))
    elif season == "amber_canopy":
        tex = tex_maple(scatter(shape, seed, 14, 7, REWARD_WIN), "E8743B", "D9532F", pal["edge"])
        tex += tex_leaf_ticks(scatter(shape, seed + 5, 19, 8, REWARD_WIN), "C97B2A", 1.8)
    elif season == "moonlit_warren":
        tex = tex_leaf_ticks(scatter(shape, seed, 14, 6, REWARD_WIN), pal["tone"], 2.0)
        for (x, y, s) in [[(14, 72, 5.5), (106, 82, 4.5)], [(10, 80, 4.5), (110, 66, 5.5)], [(12, 84, 5), (108, 78, 5)]][v]:
            deco += sparkle(x, y, s, "EDEBFF", "5A62A8")
        cx_, cy_ = [(104, 100), (18, 100), (100, 100)][v]
        deco += crescent(cx_, cy_, 6.5)
    elif season == "coral_tide":
        fingers = [[(20, 76, 22, 6, -6), (100, 76, 24, 6, 6), (32, 52, 12, 5, -3)],
                   [(18, 80, 20, 6, -7), (98, 68, 26, 6, 5), (86, 50, 12, 5, 3)],
                   [(16, 82, 22, 6, -5), (104, 82, 20, 6, 7), (30, 56, 14, 5, -4)]][v]
        fps = [coral_finger(x, y, h, w, l, pal) for (x, y, h, w, l) in fingers]
        behind = (f'<g fill="#{pal["edge"]}" stroke="#{pal["edge"]}" stroke-width="{OUTLINE}" '
                  f'stroke-linejoin="round">' + "".join(f'<path d="{d}"/>' for d in fps) + "</g>"
                  f'<g fill="#{mix(pal["fill"], "FF7F6B", 0.35)}">' + "".join(f'<path d="{d}"/>' for d in fps) + "</g>")
        tex = tex_polyps(scatter(shape, seed, 14, 7, REWARD_WIN), "FFF1E8", pal["tone"])
        for (x, y, r) in [[(10, 66, 4.5), (112, 92, 3.5)], [(110, 54, 4), (8, 74, 3.5)], [(112, 70, 4.5), (8, 92, 3.5)]][v]:
            deco += bubble(x, y, r)
    elif season == "starfall_glade":
        tex = tex_dots(scatter(shape, seed, 12, 6, REWARD_WIN), "B9A6F0", 1.7)
        for (x, y, r) in [[(14, 74, 6.5), (106, 86, 5)], [(10, 84, 5.5), (110, 68, 6.5)], [(12, 86, 6), (108, 80, 5.5)]][v]:
            deco += star5(x, y, r, "FFF2BF", "B8963A")
        tx, ty = [(98, 60), (22, 64), (100, 64)][v]
        sgn = -1 if v == 1 else 1
        deco += (f'<path d="M{tx},{ty} l{-12 * sgn},{-6}" stroke="#FFF2BF" stroke-width="2.4" '
                 f'stroke-linecap="round" stroke-opacity="0.8"/>' + sparkle(tx, ty, 3.6, "FFF8DC", "B8963A", 1.2))
    elif season == "golden":
        tex = tex_dots(scatter(shape, seed, 13, 6, REWARD_WIN), "FFF6D6", 1.8)
        for (x, y, s) in [[(12, 70, 6.5), (108, 80, 5.5)], [(10, 80, 5.5), (110, 66, 6.5)], [(12, 86, 6), (108, 76, 6)]][v]:
            deco += sparkle(x, y, s, "FFFDF2", "B8860B")
    elif season == "ember_fen":
        reeds = [[(26, 74, 44, -8, True), (92, 74, 50, 7, True), (104, 82, 30, 9, False), (14, 86, 28, -7, False)],
                 [(22, 78, 40, -9, False), (96, 70, 52, 6, True), (34, 62, 40, -5, True), (108, 86, 26, 8, False)],
                 [(18, 82, 46, -6, True), (100, 78, 44, 8, True), (86, 62, 34, 4, False), (12, 90, 24, -8, False)]][v]
        behind = "".join(reed(x, y, h, l, "A7B04E", "5A5F24", ct) for (x, y, h, l, ct) in reeds)
        tex = tex_grass(scatter(shape, seed, 12, 6, REWARD_WIN), pal["tone"])
        for (x, y, s) in [[(16, 90, 1.0), (104, 96, 0.9)], [(12, 96, 0.9), (108, 88, 1.0)], [(14, 98, 1.0), (104, 92, 0.85)]][v]:
            deco += ember(x, y, s)
    body = silhouette(paths, pal) + clip(f"b{v}", paths, tex) + highlights(shape, pal, False)
    return SHADOW + behind + body + deco


def front_layer(season, v):
    pal = SEASONS[season]
    shape = FRONT[v]
    paths = shape_paths(shape, pal, zlib.crc32(f"{season}:{v}:f".encode()))
    seed = 2000 + v * 41 + len(season)
    tex = ""
    deco = ""
    if season == "country_bloom":
        tex = tex_leaf_ticks(scatter(shape, seed, 12, 5), pal["tone"])
        for (x, y, s) in [[(38, 102, 6.5), (82, 96, 6.5), (62, 114, 6)],
                          [(30, 108, 6.5), (64, 100, 6), (90, 110, 6.5)],
                          [(26, 106, 6), (56, 112, 6.5), (84, 100, 6.5)]][v]:
            deco += daisy(x, y, s, pal["edge"])
    elif season == "frost_orchard":
        tex = tex_dots(scatter(shape, seed, 13, 6), "F2FBFF", 1.5)
        big = max(shape["c"], key=lambda c: c[2])
        caps = "".join(f'<path d="{snow_cap(cx, cy, r + 2, 2, seed + i)}"/>'
                       for i, (cx, cy, r) in enumerate(shape["c"]) if (cx, cy, r) == big or r <= 16)
        deco += f'<g fill="#F7FAFE" stroke="#8FA5BE" stroke-width="2.2" stroke-linejoin="round">{caps}</g>'
        for (x, y) in [[(46, 112), (74, 116)], [(44, 114), (78, 112)], [(40, 112), (68, 114)]][v]:
            deco += f'<circle cx="{x}" cy="{y}" r="3.2" fill="#C9E4FF" stroke="#5E7FA8" stroke-width="1.3"/>'
    elif season == "lantern_meadow":
        tex = tex_v_marks(scatter(shape, seed, 12, 5), pal["tone"])
        for (x, y, s) in [[(30, 110, 0.85), (86, 104, 0.8)], [(46, 112, 0.8), (92, 108, 0.85)], [(36, 112, 0.85), (76, 108, 0.8)]][v]:
            deco += firefly(x, y, s)
    elif season == "amber_canopy":
        tex = tex_maple(scatter(shape, seed, 12, 6), "E8743B", "D9532F", pal["edge"])
        for (x, y) in [[(36, 101), (84, 97)], [(30, 104), (88, 100)], [(28, 102), (80, 97)]][v]:
            deco += acorn(x, y)
    elif season == "moonlit_warren":
        tex = tex_leaf_ticks(scatter(shape, seed, 12, 5), pal["tone"], 2.0)
        for (x, y, s) in [[(40, 108, 6.5), (80, 102, 5.5)], [(34, 110, 6), (86, 106, 6.5)], [(30, 108, 5.5), (72, 104, 6.5)]][v]:
            deco += moonflower(x, y, s)
    elif season == "coral_tide":
        tex = tex_polyps(scatter(shape, seed, 12, 6), "FFF1E8", pal["tone"])
        deco += shell(*[(60, 110), (44, 112), (66, 112)][v])
    elif season == "starfall_glade":
        tex = tex_dots(scatter(shape, seed, 11, 5), "B9A6F0", 1.6)
        deco += star5(*[(40, 108, 5.5), (86, 106, 5.5), (32, 108, 5)][v], "FFF2BF", "B8963A")
    elif season == "golden":
        tex = tex_dots(scatter(shape, seed, 12, 5), "FFF6D6", 1.7)
        deco += star5(*[(38, 108, 5.5), (84, 106, 5.5), (30, 108, 5)][v], "FFFDF2", "B8860B")
        deco += sparkle(*[(84, 112, 4), (40, 114, 4), (78, 110, 4)][v], "FFFDF2", "B8860B", 1.2)
    elif season == "ember_fen":
        tex = tex_grass(scatter(shape, seed, 11, 5), pal["tone"])
        blades = [[(28, 92, 16, -5), (90, 92, 18, 5), (60, 84, 12, 2)],
                  [(24, 96, 16, -6), (62, 86, 14, -2), (94, 92, 17, 5)],
                  [(22, 94, 15, -5), (54, 88, 14, 3), (98, 100, 15, 6)]][v]
        deco += "".join(blade(x, y, h, l, "B6BE64", "6C7233") for (x, y, h, l) in blades)
        deco += ember(*[(70, 112), (40, 114), (76, 112)][v], 0.9)
    body = silhouette(paths, pal) + clip(f"f{v}", paths, tex) + highlights(shape, pal, True)
    return body + deco


def leaf_svg(season):
    pal = SEASONS[season]
    f, e = pal["fill"], pal["edge"]
    if season == "amber_canopy":
        body = (f'<path d="M3,12 L9,8 L10,3 L15,7 L18,2 L21,7 L26,3 L27,8 L33,12 L27,16 L26,21 L21,17 L18,22 '
                f'L15,17 L10,21 L9,16Z" fill="#E8743B" stroke="#9A4A24" stroke-width="2" stroke-linejoin="round"/>'
                f'<path d="M7,12 L29,12" stroke="#9A4A24" stroke-width="1.6" stroke-linecap="round"/>')
    elif season == "ember_fen":
        body = (f'<path d="M2,16 Q16,2 34,6 Q20,10 4,20Z" fill="#{f}" stroke="#{e}" stroke-width="2.4" '
                f'stroke-linejoin="round"/>')
    elif season == "coral_tide":
        body = (f'<path d="M5,18 Q4,8 12,7 Q14,2 20,4 Q27,2 29,9 Q34,12 31,18Z" fill="#{f}" stroke="#{e}" '
                f'stroke-width="2.4" stroke-linejoin="round"/><circle cx="14" cy="12" r="1.8" fill="#FFF1E8"/>'
                f'<circle cx="22" cy="10" r="1.6" fill="#FFF1E8"/>')
    elif season == "frost_orchard":
        body = (f'<path d="M3,12 Q18,-2 33,12 Q18,26 3,12Z" fill="#{f}" stroke="#{e}" stroke-width="3" '
                f'stroke-linejoin="round"/><path d="M22,6 Q30,7 33,12 Q27,10 22,6Z" fill="#F7FAFE"/>'
                f'<path d="M7,12 L27,12" stroke="#{e}" stroke-width="2" stroke-linecap="round"/>')
    else:
        body = (f'<path d="M3,12 Q18,-2 33,12 Q18,26 3,12Z" fill="#{f}" stroke="#{e}" stroke-width="3" '
                f'stroke-linejoin="round"/><path d="M7,12 L27,12" stroke="#{e}" stroke-width="2" '
                f'stroke-linecap="round"/>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="36" height="24" viewBox="0 0 36 24">{body}</svg>'


def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{body}</svg>'


def suffix(v):
    return "" if v == 0 else f"_v{v}"


def main():
    count = 0
    for season in SEASONS:
        for v in range(3):
            for part, fn in (("back", back_layer), ("front", front_layer)):
                path = os.path.join(OUT, f"bush_{season}_{part}{suffix(v)}.svg")
                with open(path, "w", encoding="utf-8", newline="\n") as fh:
                    fh.write(svg(fn(season, v)))
                count += 1
        with open(os.path.join(OUT, f"bush_{season}_leaf.svg"), "w", encoding="utf-8", newline="\n") as fh:
            fh.write(leaf_svg(season))
        count += 1
    print(f"run_bush_gen: {count} SVG -> {OUT}")


if __name__ == "__main__":
    main()
