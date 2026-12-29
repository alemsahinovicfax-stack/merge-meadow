"""5 · Booster art: Merge Hint preview, Muncher eating, Loot Burst.

Output: design/ui-redesign/art/boosters/
  merge_hint/   scene (3 storyboard frames), layers/*.svg (stack 1:1), motifs/*.svg
  muncher_eat/  scene, frames/eat_N.svg (real m_eat_front poses), layers/*.svg
  loot_burst/   <from_season>/scene.svg + layers, icon.svg (square, no background)

Everything in the Arena is the game's own drawing: the meadow from UiArenaV2.FIELDS,
seeds as ArenaChipDraw, flower sprites and the Muncher parts embedded path-for-path.
New art: the hand, the drag trail, the burst.
"""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from svgkit import (INK, Doc, Geo, Layer, circle, ellipse, merge, mix, poly, rrect, shade, sparkle, star, tint,
                    write, WRITTEN)
from palettes import ART, FLOWERS, KIT, SEASON, season_flowers
import arena_art as A
import embed

OUT = os.path.join(ART, "boosters")
W, H = 1080, 720


def rar(fid):
    return FLOWERS[fid]["rarity"]


def star3_of(sid):
    return next(f["id"] for f in season_flowers(sid) if f["rarity"] == 3)


def save(doc, path, layers=None, note=None, kind=""):
    write(os.path.join(OUT, path), doc.svg(layers=layers, note=note), kind)


def layer_files(doc, folder, names, note):
    for nm in names:
        save(doc, f"{folder}/layers/{nm}.svg", [doc.get(nm)], f"{note} · layer {nm}", "layer")


def sparkles(layer, pts, color="#FFF8F0", ink=INK, eid=None):
    sub = layer.sub(eid) if eid else layer
    g = merge([sparkle(x, y, s) for x, y, s in pts])
    sub.under(g, ink, 2.5)
    sub.fill(g, color)
    return sub


# ================================================================== Merge Hint

FH = 1500.0          # field height (game px) the meadow % map onto
Y0 = 230.0           # crop: scene y 0 = field y 230 (fence line at the top edge)
HINT_SEEDS = [       # (flower, tier, x, y) in scene px; A/B are the hinted pair
    ("clover", 2, 118, 170), ("tulip", 1, 400, 150), ("sunflower", 1, 668, 160),
    ("buttercup", 1, 948, 176), ("buttercup", 2, 116, 600), ("pumpkin", 1, 520, 620),
    ("clover", 1, 970, 620),
]
A_POS = (290, 420)
B_POS = (790, 450)
CTRL = (540, 250)


def qpt(t, p0=A_POS, c=CTRL, p1=B_POS):
    u = 1 - t
    return (u * u * p0[0] + 2 * u * t * c[0] + t * t * p1[0], u * u * p0[1] + 2 * u * t * c[1] + t * t * p1[1])


def hint_doc(stage):
    """stage: 'hint' (rings + hand presses A), 'drag' (A lifted mid-path), 'merged' (T2 at B)."""
    d = Doc(W, H, vb=(0, Y0, W, H), note=f"Merge Meadow · Merge Hint preview ({stage}) · Arena Country Bloom")
    ground, scat = d.layer("field-ground"), d.layer("field-scatter")
    A.draw_field(ground, scat, "country_bloom", W, FH, level=2.0, y_from=Y0, y_to=Y0 + H)
    seeds = d.layer("seeds")
    for fid, t, x, y in HINT_SEEDS:
        A.seed_chip(seeds, fid, t, rar(fid), x, y + Y0, eid=f"seed-{fid}-t{t}-{x}")
    la, lb = d.layer("seed-a"), d.layer("seed-b")
    hint = d.layer("hint")
    trail = d.layer("trail")
    fx = d.layer("merge-fx")
    hand = d.layer("hand")
    ay, by = A_POS[1] + Y0, B_POS[1] + Y0
    if stage != "merged":
        A.seed_chip(lb, "daisy", 1, 1, B_POS[0], by, eid="seed-b-daisy")
        A.hint_ring(hint, B_POS[0], by, 1, "partner", eid="hint-b")
    if stage == "hint":
        A.seed_chip(la, "daisy", 1, 1, A_POS[0], ay, eid="seed-a-daisy")
        A.hint_ring(hint, A_POS[0], ay, 1, "pulse", eid="hint-a")
    # trail: dots along the arc, fading in toward B, chevron at the end
    dots = []
    for i in range(3, 13):
        t = i / 17
        x, y = qpt(t)
        dots.append((x, y + Y0, 5.5 + 2.5 * t))
    g = merge([circle(x, y, r) for x, y, r in dots])
    tl = trail.sub("trail-dots")
    tl.under(g, INK, 2.5)
    tl.fill(g, "#FFF8F0")
    ex, ey = qpt(0.84)
    px, py = qpt(0.8)
    ang = math.degrees(math.atan2(ey - py, ex - px))
    chev = Geo().M(-20, -18).L(0, 0).L(-20, 18).rot(ang).move(ex, ey + Y0)
    tl.line(chev, INK, 15)
    tl.line(chev, "#FFF8F0", 8)
    if stage == "hint":
        A.tap_ripple(fx, A_POS[0], ay, A.CHIP_R + 30, op=0.85, eid="tap-ripple")
        A.hand(hand, A_POS[0] + 18, ay + 22, s=0.95, deg=-18, press=0.6, lift=0.2)
    elif stage == "drag":
        mx, my = qpt(0.55)
        A.seed_chip(la, "daisy", 1, 1, mx, my + Y0, dragging=True, deg=A.DRAG_ROT, eid="seed-a-drag")
        A.hand(hand, mx + 20, my + Y0 + 26, s=0.95, deg=-22, press=0.5, lift=1.0)
    else:
        bx = B_POS[0]
        A.hint_ring(fx, bx, by, 1, "merge", eid="merge-flash")
        fx.path(circle(bx, by, A.CHIP_R + 46), fill="none", stroke="#FFF8F0", sw=6, op=0.5)
        A.seed_chip(lb, "daisy", 2, 1, bx, by, eid="seed-b-merged")
        sparkles(fx, [(bx - 118, by - 70, 22), (bx + 110, by - 92, 28), (bx + 124, by + 64, 18),
                      (bx - 96, by + 96, 16), (bx + 6, by - 132, 14)], eid="merge-sparkles")
    return d


def merge_hint():
    note = "Merge Meadow · Merge Hint preview · generated by _tools/gen_boosters.py"
    for stage in ("hint", "drag", "merged"):
        d = hint_doc(stage)
        name = "scene" if stage == "hint" else f"scene_{stage}"
        save(d, f"merge_hint/{name}.svg", note=f"{note} · stage {stage}", kind="scene")
        if stage == "hint":
            layer_files(d, "merge_hint", ["field-ground", "field-scatter", "seeds", "seed-a", "seed-b",
                                          "hint", "trail", "merge-fx", "hand"], note)
    # motifs (centred, transparent)
    m = lambda w, h: Doc(w, h, vb=(-w / 2, -h / 2, w, h))
    d = m(320, 320); A.hand(d.layer("hand"), -50, -100, s=1.0, deg=-16, press=0.0)
    save(d, "merge_hint/motifs/hand_point.svg", note="hand, fingertip at (-50,-100) · rotate about the tip", kind="motif")
    d = m(320, 320); L = d.layer("hand"); A.tap_ripple(L, -50, -100, 46, eid="tap-ripple")
    A.hand(L, -50, -100, s=1.0, deg=-16, press=0.7, lift=0.2)
    save(d, "merge_hint/motifs/hand_press.svg", note="hand pressing (fingertip at (-50,-100)) + tap ripple", kind="motif")
    for tier in (1, 2):
        d = m(200, 200); A.hint_ring(d.layer("ring"), 0, 0, tier, "pulse")
        save(d, f"merge_hint/motifs/hint_ring_t{tier}.svg", note=f"PULSE ring T{tier} (cream 12 + ink 3)", kind="motif")
        d = m(200, 200); A.seed_chip(d.layer("seed"), "daisy", tier, 1, 0, 0)
        save(d, f"merge_hint/motifs/seed_daisy_t{tier}.svg", note=f"seed chip daisy T{tier}", kind="motif")
    d = m(200, 200); A.hint_ring(d.layer("ring"), 0, 0, 1, "partner")
    save(d, "merge_hint/motifs/hint_ring_partner.svg", note="PARTNER ring (cream 14 + ink 3)", kind="motif")
    d = m(240, 240); L = d.layer("marker"); A.seed_chip(L, "daisy", 1, 1, 0, 0); A.hint_brackets(L, 0, 0)
    save(d, "merge_hint/motifs/hint_brackets.svg", note="Shop marker: 4 corner brackets (ink 18 + mint 10)", kind="motif")
    d = m(240, 240); L = d.layer("flash"); A.hint_ring(L, 0, 0, 1, "merge")
    sparkles(L, [(-80, -50, 20), (78, -66, 24), (84, 52, 16), (-62, 74, 14)])
    save(d, "merge_hint/motifs/merge_flash.svg", note="MERGE ring (flash 10, 55 %) + sparkles", kind="motif")
    d = m(300, 200); L = d.layer("trail")
    g = merge([circle(-110 + i * 22, 30 - 40 * math.sin(i / 10 * math.pi), 5 + i * 0.4) for i in range(11)])
    L.under(g, INK, 2.5); L.fill(g, "#FFF8F0")
    save(d, "merge_hint/motifs/trail_dots.svg", note="drag trail dots", kind="motif")


# ================================================================== Muncher eating

MS = 1.55            # Muncher + seeds scale in this scene
MY0 = 120.0


def muncher_doc(t=0.2, fx=True):
    d = Doc(W, H, vb=(0, MY0, W, H), note=f"Merge Meadow · Muncher eating (m_eat_front t={t}) · Arena Amber Canopy")
    ground, scat = d.layer("field-ground"), d.layer("field-scatter")
    A.draw_field(ground, scat, "amber_canopy", W, 1500.0, level=2.0, y_from=MY0, y_to=MY0 + H)
    nest = d.layer("nest")
    nx, ny = 250, MY0 + 250
    nest.raw(embed.nest(nx, ny, 1.25, "back"))
    nest.raw(embed.nest(nx, ny, 1.25, "front"))
    seeds = d.layer("seeds")
    for fid, tier, x, y in [("copper_leaf", 1, 560, 205), ("cider_dahlia", 2, 920, 240),
                            ("maple_aster", 1, 150, 600), ("golden_oak_bloom", 1, 880, 610)]:
        A.seed_chip(seeds, fid, tier, rar(fid), x, y + MY0, k=1.15, eid=f"seed-{fid}")
    mun = d.layer("muncher")
    mx, my = 560, MY0 + 400
    held = Layer("seed-eaten")
    A.seed_chip(held, "russet_mallow", 1, rar("russet_mallow"), mx, my + 44 * MS, k=MS, eaten=True, eid="seed-eaten")
    mun.raw(embed.muncher(mx, my, MS, "m_eat_front", t, extra_after=("body", held.render()), fx=fx))
    return d, (mx, my)


def muncher_eat():
    note = "Merge Meadow · Muncher eating · generated by _tools/gen_boosters.py"
    d, _ = muncher_doc(0.2)
    save(d, "muncher_eat/scene.svg", note=note, kind="scene")
    layer_files(d, "muncher_eat", ["field-ground", "field-scatter", "nest", "seeds"], note)
    for i, t in enumerate((0.0, 0.06, 0.12, 0.2, 0.3, 0.37)):
        d, _ = muncher_doc(t)
        save(d, f"muncher_eat/frames/eat_{i}.svg", [d.get("muncher")],
             f"Muncher m_eat_front at t={t:.2f} s (stacks on layers/) · real rig.json + animations.json", "frame")


# ================================================================== Loot Burst

def burst_rays(layer, cx, cy, r0, r1, n, fill, op=None, eid="rays", phase=0.0, spread=0.24):
    """n wedge rays from r0 to r1 (one path; rotate the layer about (cx, cy) to spin)."""
    g = Geo()
    for i in range(n):
        a0 = math.radians(phase + i * 360 / n - 360 / n * spread)
        a1 = math.radians(phase + i * 360 / n + 360 / n * spread)
        g += poly([(cx + math.cos(a0) * r0, cy + math.sin(a0) * r0), (cx + math.cos(a0) * r1, cy + math.sin(a0) * r1),
                   (cx + math.cos(a1) * r1, cy + math.sin(a1) * r1), (cx + math.cos(a1) * r0, cy + math.sin(a1) * r0)])
    layer.fill(g, fill, op=op, eid=eid)


def loot_layers(d, sid, cx, cy, size, with_bg=True):
    """size = diameter of the hero portrait."""
    fid = star3_of(sid)
    kit = KIT[sid]
    sky = kit.get("sky", ["#FFF1D6"] * 4)
    if with_bg:
        bg = d.layer("bg")
        top, bot = (sky[0], sky[-1]) if isinstance(sky, list) else (sky, sky)
        bg.fill(rrect(0, 0, d.vb[2], d.vb[3]), d.lin("lb-sky", 0, 0, 0, d.vb[3], [(0, top), (1, bot)]))
        ground = kit.get("near") or kit.get("floor") or kit.get("ground") or "#C3DDA8"
        ground = ground[0] if isinstance(ground, list) else ground
        bg.fill(Geo().M(0, d.vb[3] * 0.74).C(d.vb[2] * 0.3, d.vb[3] * 0.66, d.vb[2] * 0.7, d.vb[3] * 0.7,
                                              d.vb[2], d.vb[3] * 0.64).L(d.vb[2], d.vb[3]).L(0, d.vb[3]).Z(), ground)
    glow = d.layer("glow")
    glow.fill(circle(cx, cy, size * 1.05), d.rad("lb-glow", cx, cy, size * 1.05,
                                                 [(0, ("#FFF4C9", 0.95)), (0.55, ("#FFE08A", 0.45)), (1, ("#FFD56B", 0))]))
    rays = d.layer("rays")
    fa = d.rad("lb-ray-a", cx, cy, size * 1.4, [(0.35, ("#FFE8B8", 0.95)), (0.7, ("#FFE8B8", 0.55)), (1, ("#FFE8B8", 0))])
    fb = d.rad("lb-ray-b", cx, cy, size * 1.1, [(0.45, ("#FFD56B", 0.7)), (1, ("#FFD56B", 0))])
    burst_rays(rays, cx, cy, size * 0.55, size * 1.4, 16, fa, None, "rays-a", spread=0.2)
    burst_rays(rays, cx, cy, size * 0.55, size * 1.1, 16, fb, None, "rays-b", phase=11.25, spread=0.14)
    por = d.layer("portrait")
    r = size / 2
    por.fill(circle(cx, cy + 10, r + 8), "#1A1A14", op=0.22)
    por.path(circle(cx, cy, r + 3), fill="#FFE8B8", stroke=INK, sw=6)
    por.path(circle(cx, cy, r - 6), fill="none", stroke="#E3B23C", sw=10)
    por.fill(circle(cx, cy, r - 12), d.rad("lb-por", cx, cy - r * 0.3, r * 1.1,
                                          [(0, "#FFF8F0"), (1, "#FFE3A3")]))
    hero = d.layer("flower")
    hero.raw(embed.flower(fid, 3, cx, cy - size * 0.02, size * 0.94, eid="flower-star3"))
    fly = d.layer("fly")
    for i, (ang, dist, sc, rot) in enumerate([(-150, 0.98, 0.34, -16), (-104, 1.02, 0.3, 8), (-34, 1.0, 0.33, 14),
                                              (20, 1.02, 0.28, -10), (160, 0.96, 0.3, 12)]):
        a = math.radians(ang)
        x, y = cx + math.cos(a) * size * dist, cy + math.sin(a) * size * dist * 0.82
        s = size * sc
        sub = fly.sub(f"fly-{i + 1}")
        # speed streak toward the centre
        bx, by = cx + math.cos(a) * size * (dist - 0.34), cy + math.sin(a) * size * (dist - 0.34) * 0.82
        nx, ny = -math.sin(a), math.cos(a)
        w = s * 0.16
        sub.fill(poly([(bx, by), (x + nx * w, y + ny * w), (x - nx * w, y - ny * w)]), "#FFF8F0", op=0.7)
        sub.fill(circle(x, y, s * 0.46), "#FFF4C9", op=0.75)
        sub.raw(embed.flower(fid, 3, x, y, s, deg=rot))
    sp = d.layer("sparkles")
    pts = []
    for i, (ang, dist, s) in enumerate([(-170, 0.7, 20), (-128, 1.32, 26), (-70, 0.74, 18), (-58, 1.3, 30),
                                        (-6, 1.24, 22), (52, 0.82, 16), (118, 0.82, 22), (196, 1.3, 18)]):
        a = math.radians(ang)
        pts.append((cx + math.cos(a) * size * dist, cy + math.sin(a) * size * dist * 0.8, s * size / 300))
    sparkles(sp, pts, eid="sparkle-set")
    dots = merge([circle(cx + math.cos(math.radians(a)) * size * dd, cy + math.sin(math.radians(a)) * size * dd * 0.8,
                         4 * size / 300) for a, dd in [(-150, 1.2), (-90, 1.12), (-20, 0.72), (70, 1.12), (140, 1.18), (100, 0.64)]])
    sp.fill(dots, "#FFF8F0", op=0.9)
    badge = d.layer("badge")
    A.badge_text(badge, "+5", cx + size * 0.4, cy + size * 0.4, h=size * 0.3, eid="badge-plus5")
    return fid


def loot_burst():
    note = "Merge Meadow · Loot Burst · generated by _tools/gen_boosters.py"
    for sid in ("country_bloom", "frost_orchard", "lantern_meadow"):
        d = Doc(W, H, note=f"{note} · {sid} (+5 {star3_of(sid)} ★3)")
        loot_layers(d, sid, 540, 350, 300)
        save(d, f"loot_burst/{sid}/scene.svg", note=d.note, kind="scene")
        layer_files(d, f"loot_burst/{sid}", ["bg", "glow", "rays", "portrait", "flower", "fly", "sparkles", "badge"], note)
        d = Doc(512, 512, note=f"{note} · icon {sid}")
        loot_layers(d, sid, 256, 246, 210, with_bg=False)
        save(d, f"loot_burst/{sid}/icon.svg", note=d.note, kind="icon")


if __name__ == "__main__":
    which = sys.argv[1:] or ["merge_hint", "muncher_eat", "loot_burst"]
    for w in which:
        globals()[w]()
    tot = sum(i["bytes"] for i in WRITTEN)
    print(f"{len(WRITTEN)} SVG, {tot / 1024:.0f} KB, max nodes {max(i['nodes'] for i in WRITTEN)}")
