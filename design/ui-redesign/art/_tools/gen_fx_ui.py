"""6 · Particles (fx/) and small UI ornaments (ui/).

fx/  one particle per file, centred viewBox (origin = pivot), for engines to spawn,
     rotate, scale and fade: sparkle, petals, fireflies, drops, stars, moon phases,
     sparks, confetti (+ a few composed bursts in fx/bursts/).
ui/  card ornaments in the UI kit v0 language (ink #2D3436 sticker outline, hard
     shadows, kit colours): ribbons, card frames (9-slice), "New" badges, corner
     ornaments, item card backgrounds.

Style split, as in the season card motifs: ambient particles use a tonal outline (a
darker shade of their own colour); UI pieces use the ink outline.
"""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from svgkit import (INK, Doc, Geo, circle, ellipse, leaf, merge, mix, poly, rng, rrect, shade, smooth, sparkle,
                    star, tint, write, WRITTEN, heart)
from palettes import ART
import arena_art as A
from gen_season_cards import moon_phase

FX = os.path.join(ART, "fx")
UI = os.path.join(ART, "ui")

# UI kit v0 tokens (design/ui-redesign/kit/tokens.css)
T = {
    "ink": "#2D3436", "ink_deep": "#1A1A14", "cream": "#FFF8F0", "paper": "#FBEDD7", "paper2": "#F6E2C4",
    "mint": "#A8E6CF", "mint_deep": "#5FBF9A", "mint_soft": "#DCF5EC", "peach": "#FFB88C",
    "peach_edge": "#E8A374", "peach_soft": "#FFE3CF", "lavender": "#D4A5FF", "lavender_soft": "#EAD2FF",
    "gold": "#FFD56B", "gold_edge": "#E3B23C", "gold_soft": "#FFE8B8", "pink": "#FFCCD5", "pink_deep": "#F2899F",
    "sky": "#C2E2FA", "chrome": "#2A2233", "chrome_well": "#1F1926", "chrome_hi": "#3A3046",
    "r1": "#B8D4F0", "r1_edge": "#7FA8D4", "r1_deep": "#3F86D1", "r2": "#DCC2FB", "r2_edge": "#A983D8",
    "r2_deep": "#8A56D6", "r3": "#FFDB80", "r3_edge": "#D9A73A", "r3_deep": "#E0A21C", "r0": "#E4E4E0",
    "r0_edge": "#B6B6B2", "ok_ink": "#2E7A5E", "wear_ink": "#7A3E1C",
}
CONFETTI = [T["mint"], T["peach"], T["lavender"], T["gold"], T["pink"], T["sky"]]
BW = 6.0          # sticker outline in game px (kit 2.5 css px x 2.667)
SH = 11.0         # hard card shadow (kit 4 css px)
RAD = 53.0        # card radius (kit --r-lg 20 css px)


def cdoc(w, h, note):
    return Doc(w, h, vb=(-w / 2, -h / 2, w, h), note=note)


def save(base, rel, doc, kind=""):
    doc.note = doc.note.replace("--", "").replace("<->", "/").replace("->", " to ")
    write(os.path.join(base, rel), doc.svg(), kind)


def tonal(layer, g, fill, k=0.32, w=3.0, eid=None, op=None):
    layer.path(g, fill=fill, stroke=shade(fill, k), sw=w, eid=eid, op=op)


# ================================================================== fx

def petal_geo(kind):
    if kind == "round":
        return smooth([(0, -1), (0.45, -0.6), (0.56, 0.0), (0.38, 0.58), (0, 0.84), (-0.38, 0.58), (-0.56, 0.0),
                       (-0.45, -0.6)], True, 0.9)
    if kind == "notch":
        return smooth([(0, -0.6), (0.2, -0.94), (0.5, -0.74), (0.58, -0.14), (0.34, 0.52), (0, 0.9), (-0.34, 0.52),
                       (-0.58, -0.14), (-0.5, -0.74), (-0.2, -0.94)], True, 0.55)
    return smooth([(0, -1), (0.27, -0.42), (0.24, 0.42), (0, 1), (-0.24, 0.42), (-0.27, -0.42)], True, 0.8)


def fx_sparkles():
    sp = lambda: cdoc(64, 64, "sparkle")
    d = sp(); L = d.layer("sparkle"); g = sparkle(0, 0, 26); L.under(g, INK, 2.5); L.fill(g, T["cream"])
    d.note = "sparkle · cream + ink (UI, light bg) · scale 0.4->1->0, 0.6 s"; save(FX, "sparkle/sparkle_cream.svg", d, "fx")
    d = sp(); L = d.layer("sparkle"); tonal(L, sparkle(0, 0, 26), T["gold"], 0.4, 3)
    L.fill(sparkle(-3, -3, 9, 0.3), T["cream"], op=0.9)
    d.note = "sparkle · gold, tonal edge"; save(FX, "sparkle/sparkle_gold.svg", d, "fx")
    d = sp(); L = d.layer("sparkle")
    L.fill(circle(0, 0, 22), d.rad("sp-glow", 0, 0, 22, [(0, ("#FFF8F0", 0.7)), (1, ("#FFF8F0", 0))]))
    L.fill(sparkle(0, 0, 26, 0.12), T["cream"])
    d.note = "sparkle · soft, no outline (dark scenes)"; save(FX, "sparkle/sparkle_soft.svg", d, "fx")
    d = sp(); L = d.layer("twinkle"); g = star(0, 0, 26, 9, 8, -90, 0.0)
    tonal(L, g, "#FFF2BF", 0.45, 2.4); L.fill(circle(0, 0, 5), T["cream"])
    d.note = "twinkle · 8-point"; save(FX, "sparkle/twinkle_8.svg", d, "fx")
    d = sp(); L = d.layer("glint")
    L.fill(sparkle(0, 0, 30, 0.06, 12), T["cream"], op=0.95); L.fill(sparkle(0, 0, 10, 0.08, 26), T["cream"], op=0.8)
    L.fill(circle(0, 0, 4), "#FFFFFF")
    d.note = "glint · thin cross flare (crystal, coin shine)"; save(FX, "sparkle/glint.svg", d, "fx")
    d = sp(); L = d.layer("dust")
    g = merge([circle(x, y, r) for x, y, r in [(-14, -8, 4), (10, -16, 3), (16, 10, 4.5), (-6, 16, 3), (2, 0, 2.5)]])
    L.fill(g, T["cream"], op=0.9)
    d.note = "sparkle dust · 5 motes"; save(FX, "sparkle/dust.svg", d, "fx")


def fx_petals():
    combos = [("round", T["pink"]), ("notch", T["pink"]), ("slim", T["peach"]), ("round", T["cream"]),
              ("notch", T["lavender"]), ("slim", T["mint"]), ("notch", "#FFE3A3"), ("round", "#F7C9D4")]
    for kind, c in combos:
        d = cdoc(64, 64, f"petal {kind} · fall: sway +-20 deg, spin, flip = scale.x 1 -> 0.3")
        L = d.layer("petal")
        g = petal_geo(kind).scale(26)
        tonal(L, g, c, 0.3, 2.6)
        L.line(Geo().M(0, 14).Q(-3, 0, 0, -14), shade(c, 0.12), 2.2, op=0.8)
        L.fill(ellipse(-7, -8, 4, 7, -20), tint(c, 0.6), op=0.85)
        name = {T["pink"]: "pink", T["peach"]: "peach", T["cream"]: "cream", T["lavender"]: "lavender",
                T["mint"]: "mint", "#FFE3A3": "butter", "#F7C9D4": "rose"}[c]
        save(FX, f"petals/petal_{kind}_{name}.svg", d, "fx")
    d = cdoc(64, 64, "petal notch pink, mid-flip (swap with petal_notch_pink for a 3D tumble)")
    L = d.layer("petal"); tonal(L, petal_geo("notch").scale(10, 26).rot(18), shade(T["pink"], 0.06), 0.3, 2.6)
    save(FX, "petals/petal_notch_pink_flip.svg", d, "fx")
    d = cdoc(64, 64, "pressed petal (Journal Pressed Petals grain): flat, veined, no outline")
    L = d.layer("petal"); g = petal_geo("notch").scale(26).rot(-24)
    L.fill(g, "#F7C9D4"); L.line(Geo().M(0, 18).L(-8, -16) + Geo().M(-2, 8).L(8, -10), "#E8A6B8", 1.8, op=0.9)
    save(FX, "petals/petal_pressed.svg", d, "fx")


def fx_fireflies():
    for name, core, glow, op in [("firefly", "#FFF8F0", "#FFE27A", 1.0), ("firefly_dim", "#FFF3C4", "#FFE27A", 0.5),
                                 ("firefly_mint", "#F2FFF8", "#A8E6CF", 1.0)]:
        d = cdoc(96, 96, f"{name} · glow pulse 1.6 s (opacity 0.4 <-> 1), drift on a slow sine")
        L = d.layer("firefly")
        L.fill(circle(0, 0, 44), d.rad(f"ff-{name}", 0, 0, 44, [(0, (glow, 0.85 * op)), (0.35, (glow, 0.35 * op)),
                                                                  (1, (glow, 0))]), eid="glow")
        L.fill(circle(0, 0, 9), glow, op=op, eid="halo")
        L.fill(circle(0, 0, 5.5), core, eid="core")
        save(FX, f"fireflies/{name}.svg", d, "fx")
    d = cdoc(160, 64, "firefly with trail (fast flit)")
    L = d.layer("firefly")
    L.fill(poly([(-70, -2), (10, -6), (10, 6), (-70, 2)]), d.lin("ff-tr", -70, 0, 10, 0, [(0, ("#FFE27A", 0)),
                                                                                       (1, ("#FFE27A", 0.7))]))
    L.fill(circle(14, 0, 26), d.rad("ff-tg", 14, 0, 26, [(0, ("#FFE27A", 0.8)), (1, ("#FFE27A", 0))]))
    L.fill(circle(14, 0, 5.5), T["cream"])
    save(FX, "fireflies/firefly_trail.svg", d, "fx")


def drop_geo(s=1.0):
    return smooth([(0, -1.0), (0.32, -0.38), (0.5, 0.18), (0.36, 0.62), (0, 0.8), (-0.36, 0.62), (-0.5, 0.18),
                   (-0.32, -0.38)], True, 0.75).scale(s)


def fx_drops():
    blue, deep = "#C2E2FA", "#7FB6E0"
    d = cdoc(64, 64, "water drop · fall + squash on land (scale 1.2 x 0.7, 80 ms)"); L = d.layer("drop")
    L.path(drop_geo(26), fill=blue, stroke=deep, sw=3); L.fill(ellipse(-6, 4, 4, 8, 20), "#FFFFFF", op=0.85)
    save(FX, "drops/drop.svg", d, "fx")
    d = cdoc(48, 48, "dew drop · round, sits on leaves / glints"); L = d.layer("dew")
    L.path(circle(0, 0, 14), fill="#E6F4FD", stroke=deep, sw=2.4); L.fill(circle(-4, -4, 4), "#FFFFFF")
    L.fill(ellipse(4, 6, 5, 2.4), deep, op=0.35)
    save(FX, "drops/drop_dew.svg", d, "fx")
    d = cdoc(96, 64, "splash crown · 160 ms, scale 0.6 -> 1, fade"); L = d.layer("splash")
    g = Geo()
    for a, l in [(-150, 22), (-120, 28), (-90, 30), (-60, 28), (-30, 22)]:
        x, y = math.cos(math.radians(a)), math.sin(math.radians(a))
        g += A.capsule(x * 8, 14 + y * 8, x * (8 + l), 14 + y * (8 + l), 7)
    L.path(g, fill=blue, stroke=deep, sw=2.2); L.path(ellipse(0, 18, 30, 7), fill="none", stroke=deep, sw=2.4, op=0.7)
    save(FX, "drops/drop_splash.svg", d, "fx")
    d = cdoc(16, 80, "rain streak · fall fast, 20 deg tilt"); L = d.layer("rain")
    L.line(Geo().M(0, -32).L(0, 32), blue, 4.5, op=0.85); L.line(Geo().M(0, -32).L(0, -6), "#FFFFFF", 2, op=0.7)
    save(FX, "drops/rain_streak.svg", d, "fx")
    d = cdoc(64, 64, "honey / amber drop (Amber Canopy, gold claims)"); L = d.layer("drop")
    L.path(drop_geo(26), fill="#F2C46A", stroke="#C58A2E", sw=3); L.fill(ellipse(-6, 4, 4, 8, 20), "#FFF3C4", op=0.9)
    save(FX, "drops/drop_amber.svg", d, "fx")


def fx_stars():
    d = cdoc(80, 80, "star · gold sticker (ink) · pop in with --ease-back"); L = d.layer("star")
    g = star(0, 2, 32, 15, 5, -90, 0.32); L.under(g, INK, 3); L.fill(g, T["gold"])
    L.fill(star(-1, 0, 22, 10, 5, -90, 0.32).move(-3, -3), "#FFE9A6", op=0.9)
    L.fill(ellipse(-9, -9, 4, 6.5, -35), T["cream"], op=0.9)
    save(FX, "stars/star_gold.svg", d, "fx")
    d = cdoc(48, 48, "star small · tonal"); L = d.layer("star")
    tonal(L, star(0, 1, 18, 8.5, 5, -90, 0.3), "#FFF2BF", 0.45, 2.2); save(FX, "stars/star_small.svg", d, "fx")
    d = cdoc(80, 80, "star empty (not earned)"); L = d.layer("star")
    g = star(0, 2, 32, 15, 5, -90, 0.32); L.under(g, INK, 3); L.fill(g, T["r0"])
    L.fill(star(0, 2, 22, 10, 5, -90, 0.32), "#D2D2CC"); save(FX, "stars/star_empty.svg", d, "fx")
    d = cdoc(200, 80, "three stars (★3 rank) · pop 1-2-3, 90 ms stagger"); L = d.layer("stars")
    for i, x in enumerate((-64, 0, 64)):
        s = 1.0 if i == 1 else 0.82
        g = star(x, 2 + (0 if i == 1 else 6), 32 * s, 15 * s, 5, -90, 0.32)
        sub = L.sub(f"star-{i + 1}"); sub.under(g, INK, 3); sub.fill(g, T["gold"])
        sub.fill(ellipse(x - 8 * s, -6 * s, 4 * s, 6 * s, -35), T["cream"], op=0.9)
    save(FX, "stars/star_rank_3.svg", d, "fx")
    d = cdoc(240, 80, "shooting star · tail fades, head twinkles"); L = d.layer("shooting")
    L.fill(poly([(-110, -2), (70, -9), (70, 9), (-110, 2)]), d.lin("ss-t", -110, 0, 70, 0, [(0, ("#FFF2BF", 0)),
                                                                                         (1, ("#FFF2BF", 0.85))]))
    g = star(80, 0, 22, 10, 5, -90, 0.3); L.under(g, INK, 2.6); L.fill(g, T["gold"])
    save(FX, "stars/shooting_star.svg", d, "fx")


def fx_moons():
    names = ["new", "waxing_crescent", "first_quarter", "waxing_gibbous", "full", "waning_gibbous",
             "last_quarter", "waning_crescent"]
    for ph in range(8):
        d = cdoc(96, 96, f"moon phase {ph} ({names[ph]}) · UI sticker (ink) · same size, swap or cross-fade")
        L = d.layer("moon")
        L.path(circle(0, 0, 38), fill="#3B3F6E", stroke=INK, sw=4)
        L.fill(circle(-10, -6, 7) + circle(12, 14, 5) + circle(8, -18, 4), "#4A4F85", op=0.9)
        lit = moon_phase(0, 0, 36, ph)
        if lit:
            L.fill(lit, "#FFF3C4")
            cr = merge([circle(-10, -6, 7), circle(12, 14, 5), circle(8, -18, 4), circle(-12, 18, 4)])
            L.fill(cr, "#F2DF9E", op=0.75 if ph == 4 else 0.45)
            L.path(circle(0, 0, 38), fill="none", stroke=INK, sw=4)
        save(FX, f"moon/moon_{ph}_{names[ph]}.svg", d, "fx")
    d = cdoc(120, 120, "crescent with glow (Night Sky ornament)"); L = d.layer("moon")
    L.fill(circle(0, 0, 56), d.rad("mg", 0, 0, 56, [(0, ("#FFF3C4", 0.38)), (0.6, ("#FFF3C4", 0.14)), (1, ("#FFF3C4", 0))]))
    g = moon_phase(0, 0, 34, 1).rot(-25)
    L.under(g, INK, 3.5); L.fill(g, "#FFF3C4")
    save(FX, "moon/moon_crescent_glow.svg", d, "fx")


def fx_sparks():
    d = cdoc(48, 64, "spark · elongated diamond, flies along its axis"); L = d.layer("spark")
    tonal(L, poly([(0, -26), (7, 0), (0, 26), (-7, 0)]), "#FFD56B", 0.4, 2.4); L.fill(poly([(0, -16), (3, 0), (0, 12), (-3, 0)]), T["cream"])
    save(FX, "sparks/spark.svg", d, "fx")
    d = cdoc(64, 64, "ember · round, glow, rises and cools (gold -> orange -> fade)"); L = d.layer("ember")
    L.fill(circle(0, 0, 28), d.rad("em", 0, 0, 28, [(0, ("#FFB074", 0.75)), (1, ("#FFB074", 0))]))
    L.fill(circle(0, 0, 8), "#FFB074"); L.fill(circle(0, 0, 4.5), "#FFF3C4")
    save(FX, "sparks/ember.svg", d, "fx")
    d = cdoc(160, 160, "spark burst · 8 strokes, scale 0.5 -> 1.1 and fade, 260 ms (claim, buy, merge)")
    L = d.layer("burst")
    g = Geo()
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        r0, r1 = (34, 66) if i % 2 == 0 else (40, 58)
        g += Geo().M(math.cos(a) * r0, math.sin(a) * r0).L(math.cos(a) * r1, math.sin(a) * r1)
    L.line(g, INK, 13); L.line(g, T["gold"], 7)
    save(FX, "sparks/spark_burst.svg", d, "fx")
    d = cdoc(160, 160, "spark ring · 12 dashes on a circle (tap feedback)"); L = d.layer("ring")
    g = Geo()
    for i in range(12):
        a0, a1 = math.radians(i * 30 - 7), math.radians(i * 30 + 7)
        g += Geo().M(math.cos(a0) * 60, math.sin(a0) * 60).Q(math.cos((a0 + a1) / 2) * 62, math.sin((a0 + a1) / 2) * 62,
                                                               math.cos(a1) * 60, math.sin(a1) * 60)
    L.line(g, T["cream"], 7); save(FX, "sparks/spark_ring.svg", d, "fx")


def confetti_piece(kind, c, x=0.0, y=0.0, s=1.0, deg=0.0):
    """-> (Geo, fill, edge)"""
    if kind == "rect":
        g = rrect(-9, -14, 18, 28, 3)
    elif kind == "curl":
        pts = [(-16 + i * 2, 7 * math.sin(i / 16 * 2 * math.pi)) for i in range(17)]
        top = [(px, py - 3.5) for px, py in pts]
        bot = [(px, py + 3.5) for px, py in reversed(pts)]
        g = poly(top + bot)
    elif kind == "circle":
        g = circle(0, 0, 9)
    elif kind == "tri":
        g = poly([(0, -12), (11, 8), (-11, 8)])
    else:
        g = star(0, 0, 12, 5.5, 5, -90, 0.25)
    return g.scale(s).rot(deg).move(x, y), c, shade(c, 0.35)


def fx_confetti():
    names = {T["mint"]: "mint", T["peach"]: "peach", T["lavender"]: "lavender", T["gold"]: "gold",
             T["pink"]: "pink", T["sky"]: "sky"}
    for kind, c in [("rect", T["mint"]), ("rect", T["peach"]), ("rect", T["lavender"]), ("curl", T["gold"]),
                    ("curl", T["pink"]), ("circle", T["sky"]), ("tri", T["peach"]), ("star", T["gold"])]:
        d = cdoc(48, 48, f"confetti {kind} · fall with spin; flip = scale.y 1 -> 0.2")
        g, f, e = confetti_piece(kind, c)
        d.layer("confetti").path(g, fill=f, stroke=e, sw=2.2)
        save(FX, f"confetti/confetti_{kind}_{names[c]}.svg", d, "fx")
    # purchase burst: 44 pieces in a cone above the button, 2 shades per colour = one path each
    d = cdoc(720, 720, "purchase confetti burst (composed) · pieces have ids confetti-N for one-by-one animation")
    L = d.layer("confetti")
    r = rng(61)
    kinds = ["rect", "rect", "curl", "circle", "tri", "star"]
    for i in range(44):
        a = math.radians(r.uniform(-165, -15))
        dist = r.uniform(90, 330)
        x, y = math.cos(a) * dist, math.sin(a) * dist * 0.95 + 120
        g, f, e = confetti_piece(kinds[i % len(kinds)], CONFETTI[i % len(CONFETTI)], x, y, r.uniform(0.9, 1.5),
                                 r.uniform(0, 360))
        L.path(g, fill=f, stroke=e, sw=2.2, eid=f"confetti-{i + 1}")
    sp = merge([sparkle(x, y, s) for x, y, s in [(-60, -170, 18), (90, -210, 22), (180, -60, 14), (-190, -40, 16)]])
    L.under(sp, INK, 2.4); L.fill(sp, T["cream"])
    save(FX, "bursts/confetti_purchase.svg", d, "burst")
    d = cdoc(320, 320, "sparkle ring (claim / reward reveal) · ids sparkle-N"); L = d.layer("ring")
    for i in range(8):
        a = math.radians(i * 45 - 90)
        s = 22 if i % 2 == 0 else 13
        g = sparkle(math.cos(a) * 112, math.sin(a) * 112, s)
        sub = L.sub(f"sparkle-{i + 1}"); sub.under(g, INK, 2.4); sub.fill(g, T["cream"] if i % 2 == 0 else T["gold"])
    save(FX, "bursts/sparkle_ring.svg", d, "burst")
    d = cdoc(400, 400, "petal shower (season reward) · ids petal-N"); L = d.layer("petals")
    for i in range(18):
        kind = ["round", "notch", "slim"][i % 3]
        c = [T["pink"], "#F7C9D4", T["peach"], T["cream"], T["lavender"]][i % 5]
        g = petal_geo(kind).scale(r.uniform(12, 20)).rot(r.uniform(0, 360)).move(r.uniform(-170, 170), r.uniform(-170, 170))
        L.path(g, fill=c, stroke=shade(c, 0.3), sw=2.2, eid=f"petal-{i + 1}")
    save(FX, "bursts/petal_shower.svg", d, "burst")


# ================================================================== ui

def ribbon_banner(L, w, h, c, eid="banner"):
    """Title banner centred at 0: band + folded tails behind (ink sticker)."""
    bw = w * 0.78
    bh = h * 0.56
    by = -h * 0.28
    tw = w * 0.2
    ty = by + bh * 0.36
    th = bh * 0.84
    sub = L.sub(eid)
    dark, mid = shade(c, 0.32), shade(c, 0.16)
    for s in (-1, 1):
        x_out = s * (w / 2 - 12)
        x_in = s * (bw / 2 - tw * 0.2)
        tail = poly([(x_in, ty), (x_out, ty), (x_out - s * tw * 0.34, ty + th / 2), (x_out, ty + th), (x_in, ty + th)])
        sub.ink(tail, mid, BW * 0.8)
        fold = poly([(s * bw / 2, by + bh), (x_in, ty + th), (x_in, by + bh - 2)])
        sub.ink(fold, dark, BW * 0.8)
    band = Geo().M(-bw / 2, by).Q(0, by - h * 0.08, bw / 2, by).L(bw / 2, by + bh).Q(0, by + bh - h * 0.08, -bw / 2, by + bh).Z()
    sub.fill(band.move(0, 7), INK, op=0.22)
    sub.ink(band, c, BW * 0.8)
    hi = Geo().M(-bw / 2 + 14, by + 10).Q(0, by - h * 0.08 + 10, bw / 2 - 14, by + 10)
    sub.line(hi, tint(c, 0.55), 6, op=0.9)
    st = Geo().M(-bw / 2 + 16, by + bh - 12).Q(0, by + bh - h * 0.08 - 12, bw / 2 - 16, by + bh - 12)
    sub.path(st, fill="none", stroke=shade(c, 0.22), sw=2.4, extra='stroke-dasharray="10 8"', op=0.8)
    return sub


def ui_ribbons():
    cols = [("mint", T["mint"]), ("peach", T["peach"]), ("gold", T["gold"]), ("lavender", T["lavender"]),
            ("pink", T["pink_deep"]), ("plum", T["chrome_hi"]), ("rarity1", T["r1"]), ("rarity2", T["r2"]),
            ("rarity3", T["r3"])]
    for name, c in cols:
        d = cdoc(600, 160, f"ribbon banner {name} · title area = band centre (~360 x 70), text drawn by the UI")
        ribbon_banner(d.layer("banner"), 600, 160, c)
        save(UI, f"ribbons/banner_{name}.svg", d, "ui")
    for name, c in [("pink", T["pink_deep"]), ("gold", T["gold"]), ("mint", T["mint"]), ("lavender", T["lavender"])]:
        d = Doc(220, 220, note=f"corner sash {name} · top-right card corner at (220, 0); label rotated 45 deg on the band")
        L = d.layer("sash")
        band = poly([(66, 0), (134, 0), (220, 86), (220, 154)])
        L.fill(band.move(0, 6), INK, op=0.2)
        for tx, ty, p in [((66, 0), (134, 0), [(70, 0), (130, 0), (124, -12), (76, -12)]),
                          (None, None, [(220, 90), (220, 150), (232, 144), (232, 96)])]:
            L.ink(poly(p), shade(c, 0.32), BW * 0.7)
        L.ink(band, c, BW * 0.8)
        L.line(Geo().M(84, 8).L(212, 136), tint(c, 0.5), 5, op=0.9)
        L.path(Geo().M(118, 6).L(214, 102), fill="none", stroke=shade(c, 0.2), sw=2.2, extra='stroke-dasharray="9 7"')
        save(UI, f"ribbons/corner_sash_{name}.svg", d, "ui")
    for name, c in [("peach", T["peach"]), ("mint", T["mint"]), ("lavender", T["lavender"]), ("gold", T["gold"])]:
        d = Doc(90, 240, note=f"bookmark ribbon {name} · hangs from y 0, V-notch tail")
        L = d.layer("bookmark")
        g = poly([(14, 0), (76, 0), (76, 224), (45, 190), (14, 224)])
        L.fill(g.move(5, 5), INK, op=0.2); L.ink(g, c, BW * 0.8)
        L.line(Geo().M(28, 0).L(28, 196), tint(c, 0.5), 5, op=0.85)
        L.path(Geo().M(62, 8).L(62, 196), fill="none", stroke=shade(c, 0.2), sw=2.2, extra='stroke-dasharray="9 7"')
        L.ink(rrect(8, -6, 74, 18, 6), shade(c, 0.25), BW * 0.7)
        save(UI, f"ribbons/bookmark_{name}.svg", d, "ui")
    d = Doc(200, 130, note="hanging tag (price / gift), string loop at the left")
    L = d.layer("tag")
    tag = Geo().M(40, 20).L(180, 20).Q(192, 20, 192, 32).L(192, 98).Q(192, 110, 180, 110).L(40, 110).L(10, 65).Z()
    L.fill(tag.move(0, 6), INK, op=0.2); L.ink(tag, T["gold_soft"], BW * 0.8)
    L.path(circle(36, 65, 8), fill=T["paper"], stroke=INK, sw=4)
    L.path(Geo().M(36, 65).C(20, 40, 4, 40, 4, 20), fill="none", stroke=T["peach_edge"], sw=4)
    save(UI, "ribbons/tag_gold.svg", d, "ui")


def card_frame(L, w, h, fill, edge=INK, band=None, band_w=10, inner=None, dashed=False, shadow=True,
               glow=None, outer=None):
    """9-slice card: hard shadow, ink border, optional inner rarity band."""
    if glow:
        L.path(rrect(-10, -10, w + 20, h + 20, RAD + 10), fill="none", stroke=glow, sw=14, op=0.5)
    if outer:
        L.path(rrect(-9, -9, w + 18, h + 18, RAD + 9), fill="none", stroke=INK, sw=4)
        L.path(rrect(-5, -5, w + 10, h + 10, RAD + 5), fill="none", stroke=outer, sw=7)
    if shadow:
        L.fill(rrect(0, SH, w, h, RAD), INK, op=0.22)
    L.path(rrect(BW / 2, BW / 2, w - BW, h - BW, RAD - BW / 2), fill=fill, stroke=edge, sw=BW)
    if band:
        o = BW + band_w / 2
        L.path(rrect(o, o, w - 2 * o, h - 2 * o, RAD - o), fill="none", stroke=band, sw=band_w)
        if inner:
            o2 = BW + band_w + 1.5
            L.path(rrect(o2, o2, w - 2 * o2, h - 2 * o2, RAD - o2), fill="none", stroke=inner, sw=3,
                   extra='stroke-dasharray="12 9"' if dashed else "")
    elif inner:
        o2 = BW + 8
        L.path(rrect(o2, o2, w - 2 * o2, h - 2 * o2, RAD - o2), fill="none", stroke=inner, sw=3,
               extra='stroke-dasharray="12 9"' if dashed else "")


def ui_frames():
    w, h = 330, 420
    specs = [
        ("base", dict(fill=T["cream"])),
        ("common", dict(fill=T["cream"], band=T["r1"], inner=T["r1_deep"])),
        ("rare", dict(fill=T["cream"], band=T["r2"], inner=T["r2_deep"])),
        ("epic", dict(fill=T["cream"], band=T["r3"], inner=T["r3_deep"])),
        ("owned", dict(fill=T["mint_soft"], band=T["mint"], inner=T["mint_deep"])),
        ("wearing", dict(fill=T["peach_soft"], band=T["peach"], inner=T["peach_edge"], glow=T["peach"])),
        ("locked", dict(fill=T["r0"], edge="#8E8E8A", inner=T["r0_edge"], dashed=True, shadow=False)),
        ("selected", dict(fill=T["cream"], outer=T["cream"])),
        ("gold", dict(fill="#FFF6D6", band=T["gold"], inner=T["gold_edge"])),
    ]
    for name, kw in specs:
        d = Doc(w + 40, h + 40, vb=(-20, -20, w + 40, h + 40),
                note=f"card frame {name} · {w}x{h} at (0,0) · 9-slice margins {int(RAD + BW + 10)} px")
        L = d.layer("frame")
        card_frame(L, w, h, **kw)
        if name == "gold":
            gem = poly([(0, -14), (10, 0), (0, 14), (-10, 0)])
            for x, y in [(RAD * 0.45, RAD * 0.45), (w - RAD * 0.45, RAD * 0.45), (RAD * 0.45, h - RAD * 0.45),
                         (w - RAD * 0.45, h - RAD * 0.45)]:
                L.ink(gem.move(x, y), T["gold"], 3)
                L.fill(poly([(0, -8), (4, -2), (0, 2), (-4, -2)]).move(x, y - 2), T["cream"], op=0.9)
        save(UI, f"frames/card_frame_{name}.svg", d, "ui")


def ui_badges():
    d = cdoc(200, 110, "New badge · pill (pink-deep #F2899F), cream letters · pop in with --ease-back")
    L = d.layer("badge")
    A.pill(L, 0, 0, 170, 76, T["pink_deep"], INK, ew=5)
    A.draw_text(L, "NEW", 0, -18, 36, fill=T["cream"], ink=None, sw=9.5)
    g = sparkle(78, -36, 16); L.under(g, INK, 2.4); L.fill(g, T["cream"])
    save(UI, "badges/badge_new.svg", d, "ui")
    d = cdoc(160, 160, "New badge · starburst sticker (12 points)")
    L = d.layer("badge")
    g = star(0, 0, 70, 58, 12, -90, 0.45)
    L.fill(g.move(0, 6), INK, op=0.22); L.under(g, INK, 3); L.fill(g, T["pink_deep"])
    L.fill(star(0, 0, 58, 50, 12, -90, 0.45), "#F6A2B4")
    A.draw_text(L, "NEW", 0, -15, 30, fill=T["cream"], ink=INK, ow=2.5, sw=8)
    save(UI, "badges/badge_new_burst.svg", d, "ui")
    d = cdoc(64, 64, "New dot (tab / thumbnail corner) · pulse scale 1 <-> 1.12, 1.2 s")
    L = d.layer("dot"); L.path(circle(0, 0, 20), fill=T["pink_deep"], stroke=INK, sw=4)
    L.fill(sparkle(0, 0, 10, 0.2), T["cream"]); save(UI, "badges/badge_new_dot.svg", d, "ui")
    d = cdoc(200, 110, "New badge · ribbon tag (hangs on a card edge)")
    L = d.layer("badge")
    g = Geo().M(-80, -30).L(80, -30).L(64, 0).L(80, 30).L(-80, 30).L(-64, 0).Z()
    L.fill(g.move(0, 6), INK, op=0.22); L.ink(g, T["pink_deep"], 5)
    A.draw_text(L, "NEW", 0, -15, 30, fill=T["cream"], ink=None, sw=8)
    save(UI, "badges/badge_new_ribbon.svg", d, "ui")
    d = cdoc(96, 96, "check badge (Owned / Yours), mint + ink"); L = d.layer("badge")
    L.path(circle(0, 0, 34), fill=T["mint"], stroke=INK, sw=5)
    ck = Geo().M(-15, 1).L(-4, 12).L(16, -11); L.line(ck, INK, 13); L.line(ck, T["cream"], 7)
    save(UI, "badges/badge_check.svg", d, "ui")


def corner_vine(L):
    stem = Geo().M(10, 150).C(10, 80, 30, 30, 90, 14).C(120, 6, 140, 10, 150, 10)
    curl = Geo().M(10, 120).C(-2, 96, 26, 84, 34, 100).C(38, 110, 26, 116, 22, 108)
    curl2 = Geo().M(96, 14).C(108, -2, 128, 18, 116, 26).C(108, 30, 104, 22, 108, 18)
    L.line(stem + curl + curl2, INK, 7)
    L.line(stem + curl + curl2, T["mint_deep"], 3.5)
    lv = merge([leaf(30, 12).rot(-40).move(22, 70), leaf(26, 11).rot(70).move(56, 26), leaf(22, 9).rot(10).move(16, 40),
                leaf(24, 10).rot(-110).move(126, 18)])
    L.under(lv, INK, 3); L.fill(lv, T["mint"])
    fl = merge([circle(36 + 9 * math.cos(math.radians(a)), 36 + 9 * math.sin(math.radians(a)), 7) for a in range(0, 360, 72)])
    L.under(fl, INK, 3); L.fill(fl, T["pink"]); L.path(circle(36, 36, 5), fill=T["gold"], stroke=INK, sw=2.5)


def corner_petals(L):
    for i, (x, y, s, a, c) in enumerate([(24, 24, 22, -45, T["pink"]), (58, 18, 16, -10, "#F7C9D4"),
                                         (18, 60, 16, -80, "#F7C9D4"), (86, 20, 11, 20, T["peach"]),
                                         (20, 92, 11, -110, T["peach"])]):
        g = petal_geo("notch").scale(s).rot(a + 90).move(x, y)
        L.path(g, fill=c, stroke=shade(c, 0.35), sw=2.4)
    L.fill(merge([circle(48, 48, 4), circle(70, 44, 3), circle(44, 72, 3)]), T["gold"])


def corner_stars(L):
    for x, y, s in [(30, 30, 1.0), (78, 22, 0.6), (22, 80, 0.6), (112, 14, 0.4), (14, 116, 0.4)]:
        g = star(x, y, 22 * s, 10 * s, 5, -90, 0.3)
        L.under(g, INK, 2.6); L.fill(g, T["gold"])
    L.fill(merge([circle(56, 56, 3.2), circle(96, 44, 2.4), circle(44, 98, 2.4), circle(130, 30, 2)]), T["cream"])
    L.line(Geo().M(50, 34).Q(70, 36, 92, 24) + Geo().M(34, 50).Q(36, 70, 24, 92), "#FFF3C4", 2.4, op=0.8)


def corner_gold(L):
    sc = Geo().M(8, 140).L(8, 40).Q(8, 8, 40, 8).L(140, 8)
    L.line(sc, INK, 11); L.line(sc, T["gold"], 6)
    sc2 = Geo().M(22, 110).L(22, 46).Q(22, 22, 46, 22).L(110, 22)
    L.line(sc2, INK, 6); L.line(sc2, T["gold_edge"], 2.5)
    cur = Geo().M(40, 40).C(60, 30, 74, 46, 62, 56).C(54, 62, 46, 54, 52, 48)
    cur2 = Geo().M(40, 40).C(30, 60, 46, 74, 56, 62).C(62, 54, 54, 46, 48, 52)
    L.line(cur + cur2, INK, 7); L.line(cur + cur2, T["gold"], 3.5)
    gem = poly([(40, 30), (50, 40), (40, 50), (30, 40)])
    L.ink(gem, T["pink_deep"], 3); L.fill(poly([(40, 33), (45, 38), (40, 40), (35, 38)]), T["cream"], op=0.8)
    for x, y in [(140, 8), (8, 140)]:
        L.path(circle(x, y, 7), fill=T["gold"], stroke=INK, sw=3)


def corner_lace(L):
    g = Geo()
    for i in range(7):
        a = math.radians(i * 15)
        g += circle(math.cos(a) * 96, math.sin(a) * 96, 14)
    L.fill(merge([g, circle(0, 0, 96)]), T["cream"], op=0.95)
    lace = "#E6CFAA"
    L.path(circle(0, 0, 96), fill="none", stroke=lace, sw=3)
    holes = merge([circle(math.cos(math.radians(i * 15)) * 96, math.sin(math.radians(i * 15)) * 96, 5) for i in range(7)])
    L.fill(holes, lace)
    L.path(circle(0, 0, 70), fill="none", stroke=lace, sw=2.4, extra='stroke-dasharray="6 6"')


def ui_corners():
    for name, fn in [("vine", corner_vine), ("petals", corner_petals), ("stars", corner_stars), ("gold", corner_gold),
                     ("lace", corner_lace)]:
        d = Doc(160, 160, note=f"corner ornament {name} · top-left corner at (0,0); mirror x / y for the other corners")
        fn(d.layer("corner"))
        save(UI, f"corners/corner_{name}.svg", d, "ui")


def pattern(w, h, step, fn, stagger=True, margin=0):
    g = Geo()
    j = 0
    y = margin
    while y < h + step:
        x = margin + (step / 2 if (stagger and j % 2) else 0)
        while x < w + step:
            g += fn(x, y)
            x += step
        y += step * (0.866 if stagger else 1)
        j += 1
    return g


def ui_card_bgs():
    w, h = 330, 420
    rhomb = lambda x, y: poly([(x, y - 9), (x + 7, y), (x, y + 9), (x - 7, y)])
    hexa = lambda x, y: poly([(x + 9 * math.cos(math.radians(a)), y + 9 * math.sin(math.radians(a))) for a in range(30, 390, 60)])
    specs = [
        ("common", tint(T["r1"], 0.35), T["r1_edge"], lambda x, y: circle(x, y, 6), 44, None),
        ("rare", tint(T["r2"], 0.35), T["r2_edge"], rhomb, 44, None),
        ("epic", tint(T["r3"], 0.3), T["r3_edge"], hexa, 46, "rays"),
        ("owned", T["mint_soft"], T["mint"], lambda x, y: leaf(16, 7).rot(-35).move(x, y + 6), 48, None),
        ("wearing", T["peach_soft"], T["peach"], lambda x, y: heart(14, 12).move(x, y), 46, None),
        ("coin", T["gold_soft"], T["gold"], lambda x, y: circle(x, y, 7), 52, "rays"),
        ("locked", T["r0"], T["r0_edge"], None, 0, "hatch"),
        ("paper", T["paper"], T["paper2"], None, 0, "grain"),
        ("night", T["chrome"], T["chrome_hi"], None, 0, "stars"),
    ]
    for name, base, mark, fn, step, extra in specs:
        d = Doc(w, h, note=f"item card background {name} · {w}x{h}; sits inside a card frame (clip to its radius)")
        L = d.layer("bg")
        if name == "night":
            L.fill(rrect(0, 0, w, h), d.lin("nb", 0, 0, 0, h, [(0, T["chrome_hi"]), (1, T["chrome_well"])]))
        else:
            L.fill(rrect(0, 0, w, h), base)
        if extra == "rays":
            g = Geo()
            cx, cy = w / 2, h * 0.36
            for i in range(14):
                a0, a1 = math.radians(i * 360 / 14 - 7), math.radians(i * 360 / 14 + 7)
                g += poly([(cx, cy), (cx + math.cos(a0) * 420, cy + math.sin(a0) * 420),
                           (cx + math.cos(a1) * 420, cy + math.sin(a1) * 420)])
            L.fill(g, "#FFFFFF", op=0.28)
        if fn:
            L.fill(pattern(w, h, step, fn), mark, op=0.32)
        if extra == "hatch":
            g = Geo()
            for k in range(-h, w + h, 26):
                g += Geo().M(k, 0).L(k + h, h)
            L.line(g, T["r0_edge"], 5, op=0.4, cap="butt")
        if extra == "grain":
            r = rng(77)
            dots = merge([circle(r.uniform(0, w), r.uniform(0, h), r.uniform(1.2, 2.6)) for _ in range(140)])
            L.fill(dots, T["paper2"], op=0.9)
            fib = merge([Geo().M(x, y).Q(x + 6, y - 3, x + 12, y + 1) for x, y in
                         [(r.uniform(0, w), r.uniform(0, h)) for _ in range(30)]])
            L.line(fib, shade(T["paper2"], 0.08), 1.4, op=0.7)
        if extra == "stars":
            r = rng(91)
            st = merge([sparkle(r.uniform(10, w - 10), r.uniform(10, h - 10), r.uniform(4, 9)) for _ in range(22)])
            L.fill(st, "#FFF3C4", op=0.85)
            L.fill(merge([circle(r.uniform(0, w), r.uniform(0, h), r.uniform(1, 2)) for _ in range(40)]), T["cream"], op=0.6)
        L.fill(ellipse(w / 2, h * 0.32, w * 0.55, h * 0.3), d.rad(f"hl-{name}", w / 2, h * 0.3, w * 0.6,
                                                                [(0, ("#FFFFFF", 0.45 if name != "night" else 0.12)),
                                                                 (1, ("#FFFFFF", 0))]))
        save(UI, f"card_bg/card_bg_{name}.svg", d, "ui")


def fx_all():
    fx_sparkles(); fx_petals(); fx_fireflies(); fx_drops(); fx_stars(); fx_moons(); fx_sparks(); fx_confetti()


def ui_all():
    ui_ribbons(); ui_frames(); ui_badges(); ui_corners(); ui_card_bgs()


if __name__ == "__main__":
    for w in sys.argv[1:] or ["fx_all", "ui_all"]:
        globals()[w]()
    tot = sum(i["bytes"] for i in WRITTEN)
    print(f"{len(WRITTEN)} SVG, {tot / 1024:.0f} KB, max nodes {max(i['nodes'] for i in WRITTEN)}")
