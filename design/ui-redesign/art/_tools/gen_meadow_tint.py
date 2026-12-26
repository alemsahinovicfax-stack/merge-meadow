"""4 · Meadow tint preview: the run track as the game draws it, with every Meadow tint.

Source of truth (read live): game/data/seasons/seasons_kit.json -> kits.country_bloom.run
(ground, lane, laneEdge, seam, material_tile, far, near, ambient) and its `shapes`,
drawn with the same numbers as game/scripts/visual/lane_background.gd:
lanes at x 270 / 540 / 810 (UiRun.lane_x 25/50/75 %), 200 px wide, 4 px edges,
seams at x 405 / 675 (6 px, 46 on / 62 off), stripes 192 x 40 every 124 px,
far patches every 720 px (scroll x 0.35), near posts/tufts/daisies every 480 px.
Pip runs at y = 0.82 x 1920 = 1574 (UiRun.PLAYER_Y_RATIO), seen from the back.

A Meadow tint is Godot `modulate` on the whole track (CosmeticCatalog.get_meadow_modulate),
i.e. every color x [r, g, b]; alpha stays. Pip, pickups and obstacles are NOT tinted.

Output: design/ui-redesign/art/meadow_tint/<variant>/
  scene.svg                 1080 x 1920, the full run screen
  card.svg                  1080 x 720, the bottom part (Pip row at y 574) for Shop / Wardrobe cards
  layers/<plane>.svg        card-size planes: ground, far, lanes, stripes, edges, near, fx
variants: season_colors (no tint) + sunset, lavender, moon, peach, mint
"""
from __future__ import annotations

import json
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from svgkit import Doc, Geo, circle, ellipse, merge, mul, poly, rng, rrect, sparkle, write
from palettes import ART, REPO, SEASON_IDS, TINTS

W, H = 1080, 1920
LANES = (270, 540, 810)
LANE_W = 200
EDGE = 4.0
SEAMS = (405, 675)
SEAM_W, SEAM_ON, SEAM_OFF = 6.0, 46.0, 62.0
PIP_Y = round(H * 0.82)  # 1574
CARD_H, CARD_Y0 = 720, 1000  # card = rows 1000..1720 of the run screen
PLANES = ("ground", "far", "lanes", "stripes", "edges", "near", "fx")
OUT = os.path.join(ART, "meadow_tint")

_KIT = json.load(open(os.path.join(REPO, "game", "data", "seasons", "seasons_kit.json"), encoding="utf-8"))
SHAPES = _KIT["shapes"]


def run_def(sid="country_bloom"):
    return _KIT["kits"][sid]["run"]


def rgba(s):
    """'#RRGGBB' or 'rgba(r,g,b,a)' -> (hex, alpha)."""
    s = s.strip()
    if s.startswith("#"):
        return s, 1.0
    m = re.match(r"rgba?\(([^)]*)\)", s)
    p = [float(v) for v in m.group(1).split(",")]
    return "#%02X%02X%02X" % tuple(int(round(v)) for v in p[:3]), (p[3] if len(p) > 3 else 1.0)


def _area(pts):
    return sum(pts[i][0] * pts[i - 1][1] - pts[i - 1][0] * pts[i][1] for i in range(len(pts)))


def _geo_sign(g):
    pts = [c[-1] for c in g.cmds if c[0] != "Z"]
    return 1 if _area(pts) > 0 else -1


_CIRCLE_SIGN = _geo_sign(circle(0, 0, 1))


def _poly(pts):
    """Polygon wound like svgkit circles (so merged same-color paths never punch holes)."""
    pts = [tuple(q) for q in pts]
    a = _area(pts)
    if (a > 0) != (_CIRCLE_SIGN > 0):
        pts = pts[::-1]
    return poly(pts)


def _stroke(line, w):
    """Polyline -> closed band of width w (SeasonBackdrop._append_stroke)."""
    left, right = [], []
    for i, (x, y) in enumerate(line):
        x0, y0 = line[max(i - 1, 0)]
        x1, y1 = line[min(i + 1, len(line) - 1)]
        dx, dy = x1 - x0, y1 - y0
        ln = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / ln * w / 2, dx / ln * w / 2
        left.append((x + nx, y + ny))
        right.append((x - nx, y - ny))
    return _poly(left + right[::-1])


def shape_geo(sid, x, y, size, rot=0.0):
    """Kit shape (same primitives as SeasonBackdrop.shape_mesh) -> {pal index: Geo}."""
    out = {}
    for p in SHAPES[sid]:
        k, ci = p[0], int(p[-1])
        if k == "c":
            g = circle(p[1], p[2], p[3])
        elif k == "e":
            g = ellipse(p[1], p[2], p[3], p[4])
        elif k == "r":
            g = rrect(p[1], p[2], p[3], p[4], p[5])
        elif k == "p":
            g = _poly(p[1])
        elif k == "l":
            g = _stroke([(p[1], p[2]), (p[3], p[4])], p[5])
        elif k == "a":
            arc = [(p[1] + math.cos(math.radians(p[4] + (p[5] - p[4]) * i / 12)) * p[3],
                    p[2] + math.sin(math.radians(p[4] + (p[5] - p[4]) * i / 12)) * p[3]) for i in range(13)]
            g = _stroke(arc, p[6])
        else:
            continue
        g = g.scale(size).rot(rot).move(x, y)
        out[ci] = out.get(ci, Geo()) + g
    return out


def build(tint, h, y0, note, sid="country_bloom"):
    """Track for screen rows y0 .. y0 + h (local y = screen y - y0). tint = [r, g, b] or None."""
    RUN = run_def(sid)
    T = (lambda c: mul(c, tint)) if tint else (lambda c: c)
    d = Doc(W, h, note=note)
    L = {p: d.layer(p) for p in PLANES}

    def col(s):
        c, a = rgba(s)
        return T(c), a

    def rows(period):  # tile origins covering [-period, h] in local coords (one period overscan on top)
        k = math.floor((y0 - period) / period)
        while k * period - y0 < h + period:
            yield k * period - y0
            k += 1

    # ground (static)
    g, _ = col(RUN["ground"])
    L["ground"].fill(rrect(0, -200, W, h + 400), g)
    # far patches (scroll x 0.35, period 720)
    far = RUN["far"]
    per = float(far.get("period", 720))
    acc = {}
    for oy in rows(per):
        for it in far["items"]:
            for a in it["at"]:
                for ci, geo in shape_geo(it["shape"], a[0], a[1] + oy, a[2], a[3] if len(a) > 3 else 0).items():
                    c = it["pal"][min(ci, len(it["pal"]) - 1)]
                    acc[c] = acc.get(c, Geo()) + geo
    for i, (c, geo) in enumerate(acc.items()):
        cc, al = col(c)
        L["far"].fill(geo, cc, op=al, eid=f"far-patches-{i + 1}")
    # lanes (static fill)
    lane, _ = col(RUN["lane"])
    L["lanes"].fill(merge(rrect(x - LANE_W / 2, -200, LANE_W, h + 400) for x in LANES), lane, eid="lanes")
    # stripes (material tile, period 124, scrolls with the run)
    tile = RUN["material_tile"]
    per_s = float(tile["period"])
    acc = {}
    for oy in rows(per_s):
        for it in tile["items"]:
            for x in LANES:
                left = x - LANE_W / 2 + EDGE + it["x"]
                if it["k"] == "circle":
                    geo = circle(left, oy + it["y"], it["r"])
                else:
                    geo = rrect(left, oy + it["y"], it["w"], it["h"], it.get("r", 0))
                acc[it["f"]] = acc.get(it["f"], Geo()) + geo
    for i, (f, geo) in enumerate(acc.items()):
        cc, al = col(f)
        L["stripes"].fill(geo, cc, op=al, eid=f"stripes-{i + 1}")
    # edges + seams (static)
    ec, ea = col(RUN["laneEdge"])
    L["edges"].fill(merge(rrect(x - LANE_W / 2 + dx, -200, EDGE, h + 400)
                          for x in LANES for dx in (0, LANE_W - EDGE)), ec, op=ea, eid="lane-edges")
    sc, sa = col(RUN["seam"])
    dashes = Geo()
    for x in SEAMS:
        y = -y0 % (SEAM_ON + SEAM_OFF) - (SEAM_ON + SEAM_OFF)  # same phase as the full screen
        while y < h:
            dashes += rrect(x - SEAM_W / 2, y, SEAM_W, SEAM_ON)
            y += SEAM_ON + SEAM_OFF
    L["edges"].fill(dashes, sc, op=sa, eid="seams")
    # near: fence posts, tufts, daisies (period 480, scroll x 1)
    near = RUN["near"]
    per_n = float(near.get("period", 480))
    acc = {}
    for oy in rows(per_n):
        for it in near["items"]:
            for a in it["at"]:
                for ci, geo in shape_geo(it["shape"], a[0], a[1] + oy, a[2], a[3] if len(a) > 3 else 0).items():
                    c = it["pal"][min(ci, len(it["pal"]) - 1)]
                    acc[(it["shape"], c)] = acc.get((it["shape"], c), Geo()) + geo
    seen = {}
    for (sh, c), geo in acc.items():
        cc, al = col(c)
        seen[sh] = seen.get(sh, 0) + 1
        L["near"].fill(geo, cc, op=al, eid=f"near-{sh}-{seen[sh]}")
    # fx: ambient particles (the game animates them: drift / fall / rise / float / twinkle; one still frame here)
    r = rng(1574 + y0)
    k = 0
    for amb in RUN["ambient"].get("layers", []):
        if amb.get("motion") == "streak":  # transient (meteors): only drawn while animating, not in a still
            continue
        zx, zy, zw, zh = amb["zone"]
        n = max(3, round(amb["n"] * h / H))
        pal = amb["pal"]
        lo, hi = amb["size"] if isinstance(amb["size"], list) else (amb["size"], amb["size"])
        for i in range(n):
            x = (zx + r.uniform(0, zw)) / 100 * W
            y = r.uniform(0, h)
            sz = r.uniform(lo, hi)
            k += 1
            g = L["fx"].sub(f"fx-{amb['shape']}-{k}")
            for ci, geo in shape_geo(amb["shape"], x, y, sz, r.uniform(0, 180)).items():
                c, a = col(pal[(i + ci) % len(pal)])
                g.fill(geo, c, op=0.85 * a)
    return d


def lane_swish(note):
    """Motif for a lane change: two swoosh arcs + grass bits, drawn for a move to the RIGHT
    (flip x for left). Pip's feet sit at (0, 0) of the box center-bottom."""
    d = Doc(300, 160, note=note)
    sw = d.layer("swish")
    arc = Geo().M(40, 120).C(90, 128, 170, 120, 250, 70)
    arc2 = Geo().M(70, 140).C(120, 146, 180, 140, 240, 104)
    sw.line(arc, "#FFF8F0", 10, op=0.85, eid="swish-1")
    sw.line(arc2, "#FFF8F0", 6, op=0.6, eid="swish-2")
    bits = d.layer("bits")
    r = rng(7)
    g = Geo()
    for i in range(6):
        x, y = 30 + r.uniform(0, 70), 100 + r.uniform(0, 50)
        g += ellipse(x, y, 7, 3, r.uniform(-40, 40))
    bits.fill(g, "#93C27A", eid="grass-bits")
    bits.fill(merge(sparkle(60 + i * 40, 60 + (i % 2) * 20, 9) for i in range(3)), "#FFFFFF", eid="glints")
    return d


def variants():
    vs = [("season_colors", None, "Season colors (no tint)")]
    for cid, t in TINTS.items():
        vs.append((cid.replace("meadow_", ""), t, cid))
    return vs


def main():
    for vid, tint, label in variants():
        base = os.path.join(OUT, vid)
        tag = f"tint {tint}" if tint else "no tint"
        d = build(tint, H, 0, f"Merge Meadow · run track · {label} · {tag} · 1080x1920 · lanes x 270/540/810, "
                              f"Pip feet at y {PIP_Y} · _tools/gen_meadow_tint.py")
        write(os.path.join(base, "scene.svg"), d.svg(), "meadow_tint")
        d = build(tint, CARD_H, CARD_Y0, f"Merge Meadow · run track card · {label} · {tag} · rows {CARD_Y0}-"
                                         f"{CARD_Y0 + CARD_H} of the run screen, Pip feet at y {PIP_Y - CARD_Y0} · "
                                         f"_tools/gen_meadow_tint.py")
        write(os.path.join(base, "card.svg"), d.svg(), "meadow_tint")
        for p in PLANES:
            write(os.path.join(base, "layers", f"{p}.svg"),
                  d.svg(layers=[d.get(p)], note=f"Merge Meadow · run track card plane `{p}` · {label} · {tag}"),
                  "meadow_tint")
    # every other season's run track, untinted (a tint multiplies whichever season the run is in)
    for sid in SEASON_IDS:
        if sid == "country_bloom":
            continue
        base = os.path.join(OUT, "seasons", sid)
        d = build(None, CARD_H, CARD_Y0, f"Merge Meadow · run track card · {sid} · season colors (no tint) · "
                                         f"Pip feet at y {PIP_Y - CARD_Y0} · _tools/gen_meadow_tint.py", sid)
        write(os.path.join(base, "card.svg"), d.svg(), "meadow_tint")
        d = build(None, H, 0, f"Merge Meadow · run track · {sid} · season colors (no tint) · 1080x1920 · "
                              f"_tools/gen_meadow_tint.py", sid)
        write(os.path.join(base, "scene.svg"), d.svg(), "meadow_tint")
    write(os.path.join(OUT, "motifs", "lane_swish.svg"),
          lane_swish("Merge Meadow · lane change swish (move right; flip x for left) · not tinted").svg(), "meadow_tint")


if __name__ == "__main__":
    main()
