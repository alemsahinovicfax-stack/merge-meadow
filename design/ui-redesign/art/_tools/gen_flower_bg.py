"""3 · Backgrounds per flower for the season pop-up and the buy sheet (960 x 960).

Output: design/ui-redesign/art/flower_bg/<season>/
  <flower>_t1.svg / _t2.svg / _t3.svg   colors from that flower (T1/T2 petals, T3 crystal colors)
  _season_t1.svg / _t2.svg / _t3.svg    season-wide version (colors of the season's Epic flower)

Tier changes how RICH the background is (rays, rings, scattered blooms, sparkles),
never a tier color (UiPalette rule: tier frames are neutral, color = rarity only).
The flower art goes in the middle: center (480, 450), about 520 px; it stands on the
`pedestal` (layer-ground) at y = 700.

Layers: bg · rays · deco · halo · ground · fx
"""
from __future__ import annotations

import math
import os
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from svgkit import Doc, Geo, circle, ellipse, leaf, lum, merge, mix, petal, rng, rrect, shade, sparkle, tint, write, OVAL
from palettes import ART, FLOWERS, KIT, NIGHT, SEASON_IDS, season_flowers
from flora import glyph

S = 960
CX, CY = 480, 450
OUT = os.path.join(ART, "flower_bg")


def sunburst(cx, cy, R, n, a0=0.0) -> Geo:
    g = Geo()
    for i in range(0, n * 2, 2):
        a1 = math.radians(a0 + 180 * i / n)
        a2 = math.radians(a0 + 180 * (i + 1) / n)
        g += Geo().M(cx, cy).L(cx + math.cos(a1) * R, cy + math.sin(a1) * R).L(cx + math.cos(a2) * R, cy + math.sin(a2) * R).Z()
    return g


def colors(f, tier, sid):
    """bg colors for a flower + tier: (center, edge, ray, accent, accent2, leaf, out)."""
    p1 = f["crystal"] if tier == 3 else f["petal"]
    p2 = f["crystal2"] if tier == 3 else f["petal2"]
    if lum(p1) > 0.8 and lum(p2) < lum(p1):  # white flowers: lean on the second color
        p1, p2 = p2, p1
    kit = KIT[sid]
    night = sid in NIGHT
    if night:
        sky = kit["sky"]  # night: keep the season's own night sky, the flower only glows in it
        center = mix(mix(sky[-1], "#5A5A8A", 0.35), p1, 0.28)
        edge = sky[0]
        ray = tint(p1, 0.25)
    else:
        page = kit.get("page", "#FFF8F0")
        center = mix(tint(p1, 0.78), "#FFFFFF", 0.3)
        edge = mix(tint(p1, 0.42), page, 0.25)
        ray = "#FFFFFF"
    return center, edge, ray, p1, p2, f["leaf"], f["out"], night


def build(f, tier, sid, note):
    r = rng(zlib.crc32(f"{f['id']}:{tier}".encode()))
    center, edge, ray, p1, p2, lf, out, night = colors(f, tier, sid)
    d = Doc(S, S, note=note)
    bg, rays, deco, halo, ground, fx = (d.layer(n) for n in ("bg", "rays", "deco", "halo", "ground", "fx"))
    bg.fill(rrect(0, 0, S, S), d.rad("fbg", CX, CY, 700, [(0, center), (0.55, mix(center, edge, 0.55)), (1, edge)]))
    # rays: count and layering grow with tier
    n = {1: 10, 2: 14, 3: 18}[tier]
    rays.fill(sunburst(CX, CY, 900, n, -90), ray, op=0.22 if not night else 0.12, eid="rays")
    if tier >= 2:
        rays.fill(sunburst(CX, CY, 900, n * 2, -90 + 360 / (n * 4)), ray, op=0.1 if not night else 0.06, eid="rays-2")
    # halo rings behind the flower
    halo.fill(circle(CX, CY, 300), tint(p1, 0.55) if not night else p1, op=0.35 if not night else 0.18, eid="halo")
    halo.fill(circle(CX, CY, 240), "#FFFFFF" if not night else tint(p1, 0.4), op=0.45 if not night else 0.14)
    if tier >= 2:
        dots = merge(circle(CX + math.cos(a) * 335, CY + math.sin(a) * 335, 7 if i % 3 else 11)
                     for i, a in enumerate(i * math.tau / 36 for i in range(36)))
        halo.fill(dots, mix(p1, center, 0.25) if not night else tint(p1, 0.3), op=0.6 if not night else 0.9,
                  eid="halo-dots")
    if tier == 3:
        halo.path(circle(CX, CY, 368), fill="none", stroke=p1 if not night else tint(p1, 0.45), sw=6, op=0.75,
                  eid="halo-ring")
        halo.path(merge(sparkle(CX + math.cos(a) * 368, CY + math.sin(a) * 368, 18)
                        for a in (math.radians(k * 45 - 90) for k in range(8))), fill="#FFFFFF",
                  stroke=shade(p1, 0.3), sw=2.5, eid="halo-stars")
    # scattered mini blooms (same glyph, flat, soft) + corner leaves
    parts, _ = glyph(f["shape"], f, crystal=(tier == 3))
    mini_n = {1: 6, 2: 10, 3: 14}[tier]
    placed = 0
    tries = 0
    minis = []
    while placed < mini_n and tries < 400:
        tries += 1
        x, y = r.uniform(60, S - 60), r.uniform(60, S - 60)
        if math.dist((x, y), (CX, CY)) < 400:
            continue
        if any(math.dist((x, y), (mx, my)) < 120 for mx, my, _ in minis):
            continue
        minis.append((x, y, r.uniform(24, 40)))
        placed += 1
    for i, (x, y, s) in enumerate(minis):
        g = deco.sub(f"mini-{i + 1}")
        deg = r.uniform(-30, 30)
        for geo, col in parts:  # flat + faded toward the background (no group opacity needed)
            g.fill(geo.scale(s).rot(deg).move(x, y), mix(col, edge, 0.45))
    if tier >= 2:
        for k, (x, y, a) in enumerate(((0, 0, 135), (S, 0, 225), (0, S, 45), (S, S, -45))):
            lv = merge(leaf(150 - j * 30, 34 - j * 5).rot(a + (j - 1) * 28).move(x, y) for j in range(3))
            deco.path(lv, fill=lf, stroke=shade(lf, 0.4), sw=3, op=0.85 if not night else 0.7, eid=f"corner-leaves-{k + 1}")
    # ground / pedestal
    ped = ellipse(CX, 708, 250, 54)
    gcol = mix(lf, "#FFFFFF", 0.55) if not night else mix(lf, "#000000", 0.35)
    ground.path(ped, fill=gcol, stroke=shade(gcol, 0.35), sw=4, eid="pedestal")
    ground.fill(ellipse(CX, 698, 230, 38), tint(gcol, 0.3) if not night else tint(gcol, 0.12))
    ground.fill(ellipse(CX, 700, 110, 18), "#1A1A14", op=0.14, eid="flower-spot")
    # fx sparkles / petal confetti
    k = 0
    for i in range({1: 4, 2: 8, 3: 14}[tier]):
        x, y = r.uniform(70, S - 70), r.uniform(70, 640)
        if math.dist((x, y), (CX, CY)) < 280:
            continue
        k += 1
        fx.path(sparkle(x, y, r.uniform(9, 17)), fill="#FFFFFF", stroke=shade(p1, 0.35), sw=2, eid=f"fx-sparkle-{k}")
    if tier == 3:
        for i in range(10):
            x, y = r.uniform(60, S - 60), r.uniform(60, S - 60)
            if math.dist((x, y), (CX, CY)) < 330:
                continue
            c = [p1, p2, "#FFFFFF"][i % 3]
            fx.path(petal(0, 1, 0.55, **OVAL).scale(r.uniform(10, 15)).rot(r.uniform(0, 360)).move(x, y), fill=c,
                    stroke=shade(c, 0.4), sw=1.8, eid=f"fx-petal-{i + 1}")
    return d


def main():
    for sid in SEASON_IDS:
        fl = season_flowers(sid)
        for f in fl:
            for t in (1, 2, 3):
                d = build(f, t, sid, f"Merge Meadow · flower background · {f['name']} · tier {t} · "
                                     f"flower center (480, 450), stands at y 700 · _tools/gen_flower_bg.py")
                write(os.path.join(OUT, sid, f"{f['id']}_t{t}.svg"), d.svg(), "flower_bg")
        epic = [f for f in fl if f["rarity"] == 3][0]
        for t in (1, 2, 3):
            d = build(epic, t, sid, f"Merge Meadow · season flower background · {sid} · tier {t} · "
                                    f"colors of {epic['name']} · _tools/gen_flower_bg.py")
            write(os.path.join(OUT, sid, f"_season_t{t}.svg"), d.svg(), "flower_bg")


if __name__ == "__main__":
    main()
