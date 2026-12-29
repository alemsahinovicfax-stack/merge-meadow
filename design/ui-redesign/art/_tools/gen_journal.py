"""7 · Journal (Bloom Album) art, re-skinnable by the journal_frame cosmetics.

Every frame-dependent piece is generated once per frame from FRAMES (the parameters
the spec calls --jf-*): paper, paper grain, frame band, title plaque, ribbon bookmark,
corner ornaments, active segment. `journal/frames.json` holds the same values for
Godot / the mockup, so a new frame is one more entry.

Output: design/ui-redesign/art/journal/
  frames.json
  paper/      grain_<frame>_tile (seamless 270), page_<frame> (1080 x 1633) + layers
  dividers/   divider_{flourish,dots,stitch}_<frame>
  headers/    <season>/ornament, <season>/emblem, strip_<frame> (collapsed season bar)
  flower/     card_<rarity>[_state], card_locked, card_unknown, mark_<rarity>,
              tier_dots_<n>, portrait_<rarity>, photo_corner_<frame>
  book/       spine_<frame>, ribbon_<frame>, plaque_<frame>, corner_<frame>,
              tabs/<season>_{idle,active,locked}, tabs/dot_{reward,new}, tabs/_row
"""
from __future__ import annotations

import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from svgkit import (INK, Doc, Geo, circle, ellipse, leaf, merge, mix, poly, rng, rrect, shade, smooth, sparkle, star,
                    tint, write, WRITTEN)
from palettes import ART, FLOWERS, SEASON, SEASON_IDS, season_flowers
from flora import draw_flower, leaf_shape
from gen_season_cards import moon_phase
from gen_fx_ui import petal_geo, T
import arena_art as A
import embed

OUT = os.path.join(ART, "journal")
PAGE_W, PAGE_H = 1080, 1633          # UiJournal.PAGE_H
BAND_W, BAND_R = 10, 14              # cosmetics.json journal_frame look.frame

# ------------------------------------------------------------------ frame parameters (--jf-*)
FRAMES = {
    "base": {
        "title": "No frame (default)", "paper": "#FFF8F0", "paper_shade": "#F3E6D3", "grain": "dots",
        "grain_color": "#EBDCC6", "band": "#E9DCC8", "band_edge": "#CBC2B6", "band_w": 6,
        "plaque": "#FBEDD7", "plaque_ink": "#2D3436", "plaque_edge": "#2D3436", "ribbon": "#FFB88C",
        "ornament": "leaves", "orn": "#A8E6CF", "orn2": "#FFCCD5", "active": "#FFB88C",
    },
    "gold": {   # Golden Album: frame #E8C44A, title_modulate 0.8
        "title": "Golden Album", "paper": "#FFF8F0", "paper_shade": "#F6E7C6", "grain": "flecks",
        "grain_color": "#F0D892", "band": "#E8C44A", "band_edge": "#B8901E", "band_w": BAND_W,
        "plaque": "#FFD56B", "plaque_ink": "#1A1A14", "plaque_edge": "#B8901E", "ribbon": "#E8C44A",
        "ornament": "filigree", "orn": "#E8C44A", "orn2": "#F2899F", "active": "#E8C44A",
    },
    "pressed": {  # Pressed Petals
        "title": "Pressed Petals", "paper": "#FFF7EE", "paper_shade": "#F8E3DC", "grain": "petals",
        "grain_color": "#F7C9D4", "band": "#F2B8C6", "band_edge": "#B8607A", "band_w": BAND_W,
        "plaque": "#F7C9D4", "plaque_ink": "#2D3436", "plaque_edge": "#B8607A", "ribbon": "#F2899F",
        "ornament": "petals", "orn": "#F2B8C6", "orn2": "#FFB88C", "active": "#F2B8C6",
    },
    "night": {  # Night Sky
        "title": "Night Sky", "paper": "#F7F4FF", "paper_shade": "#E4E2F6", "grain": "stars",
        "grain_color": "#C9CFEF", "band": "#3B5292", "band_edge": "#1B2650", "band_w": BAND_W,
        "plaque": "#2F4277", "plaque_ink": "#FFF3C4", "plaque_edge": "#1B2650", "ribbon": "#FFD56B",
        "ornament": "stars", "orn": "#FFF3C4", "orn2": "#FFD56B", "active": "#3B5292",
    },
}

# season tokens from the UI kit (tokens.css [data-season]) + the ★3 flower
STOK = {
    "country_bloom": ("#93C27A", "#3E6B2A", "#F4F9EF", 0), "frost_orchard": ("#A7BDD6", "#3D5878", "#EEF4FB", 0),
    "lantern_meadow": ("#FFB88C", "#FFE3B8", "#E9E1F5", 1), "amber_canopy": ("#E07B39", "#6B3410", "#FBF1DE", 0),
    "moonlit_warren": ("#4A5290", "#CFD3FF", "#DFE1FF", 1), "coral_tide": ("#F59A8B", "#7A2E22", "#EAF7F6", 0),
    "starfall_glade": ("#342C5C", "#FFF2BF", "#E6E0FA", 1), "ember_fen": ("#C8643A", "#FFB074", "#F7E4D8", 1),
}
RAR = {1: ("#B8D4F0", "#7FA8D4", "#3F86D1"), 2: ("#DCC2FB", "#A983D8", "#8A56D6"), 3: ("#FFDB80", "#D9A73A", "#E0A21C")}
RAR_NAME = {1: "common", 2: "rare", 3: "epic"}


def star3(sid):
    return next(f["id"] for f in season_flowers(sid) if f["rarity"] == 3)


def clean(note):
    return note.replace("--", "").replace("->", " to ")


def save(rel, doc, layers=None, kind=""):
    doc.note = clean(doc.note)
    write(os.path.join(OUT, rel), doc.svg(layers=layers), kind)


def cdoc(w, h, note):
    return Doc(w, h, vb=(-w / 2, -h / 2, w, h), note=note)


# ================================================================== paper

def grain_shapes(kind, x, y, s, r):
    """One grain element of `kind` at (x, y), size s."""
    if kind == "dots":
        return circle(x, y, s * 0.22)
    if kind == "flecks":
        return poly([(x, y - s * 0.4), (x + s * 0.14, y), (x, y + s * 0.4), (x - s * 0.14, y)]).rot(r.uniform(0, 180), x, y)
    if kind == "petals":
        return petal_geo(["round", "notch", "slim"][r.randrange(3)]).scale(s * 0.42).rot(r.uniform(0, 360)).move(x, y)
    return sparkle(x, y, s * 0.4, 0.2) if r.random() < 0.6 else circle(x, y, s * 0.12)


def grain(layer, F, w, h, seed=7, density=1.0, tile=False, avoid=None):
    """Paper grain: one merged path (+ a second softer tone). tile=True wraps across edges."""
    r = rng(seed)
    kind = F["grain"]
    n = int(w * h / (4200 if kind != "dots" else 2400) * density)
    g1, g2 = Geo(), Geo()
    for i in range(n):
        x, y = r.uniform(0, w), r.uniform(0, h)
        s = r.uniform(14, 26) if kind != "dots" else r.uniform(10, 18)
        if avoid and avoid(x, y):
            continue
        pieces = [(x, y)]
        if tile:
            for dx in (-w, 0, w):
                for dy in (-h, 0, h):
                    if (dx or dy) and -s < x + dx < w + s and -s < y + dy < h + s:
                        pieces.append((x + dx, y + dy))
        st = r.getstate()
        for px, py in pieces:
            r.setstate(st)
            gg = grain_shapes(kind, px, py, s, r)
            (g1 if i % 3 else g2).__iadd__(gg)
    layer.fill(g1, F["grain_color"], op=0.55)
    layer.fill(g2, shade(F["grain_color"], 0.12), op=0.4)


def paper_page(F, fid):
    d = Doc(PAGE_W, PAGE_H, note=f"Journal page skin · frame {fid} ({F['title']}) · layers paper/grain/vignette/band/"
                                f"corners/plaque/ribbon · generated by _tools/gen_journal.py")
    paper = d.layer("paper")
    paper.fill(rrect(0, 0, PAGE_W, PAGE_H), F["paper"])
    gl = d.layer("grain")
    grain(gl, F, PAGE_W, PAGE_H, seed=11, density=0.8)
    vg = d.layer("vignette")
    vg.fill(rrect(0, 0, PAGE_W, PAGE_H), d.rad("vig", PAGE_W / 2, PAGE_H * 0.45, PAGE_H * 0.72,
                                               [(0.62, (F["paper_shade"], 0)), (1, (F["paper_shade"], 0.9))]))
    # fibres
    r = rng(5)
    fib = merge([Geo().M(x, y).Q(x + 9, y - 4, x + 18, y + 1) for x, y in
                 [(r.uniform(0, PAGE_W), r.uniform(0, PAGE_H)) for _ in range(60)]])
    vg.line(fib, F["paper_shade"], 1.6, op=0.8)
    band = d.layer("band")
    m = 12.0
    bw = F["band_w"]
    band.path(rrect(m, m, PAGE_W - 2 * m, PAGE_H - 2 * m, BAND_R), fill="none", stroke=F["band_edge"], sw=bw + 4)
    band.path(rrect(m, m, PAGE_W - 2 * m, PAGE_H - 2 * m, BAND_R), fill="none", stroke=F["band"], sw=bw)
    band.path(rrect(m + bw / 2 + 8, m + bw / 2 + 8, PAGE_W - 2 * m - bw - 16, PAGE_H - 2 * m - bw - 16, BAND_R - 4),
              fill="none", stroke=F["band_edge"], sw=2, op=0.45)
    co = d.layer("corners")
    for sx, sy, x, y in [(1, 1, 0, 0), (-1, 1, PAGE_W, 0), (1, -1, 0, PAGE_H), (-1, -1, PAGE_W, PAGE_H)]:
        corner_ornament(co, F, x, y, sx, sy, 1.0)
    pl = d.layer("plaque")
    plaque(pl, F, PAGE_W / 2, 92, 640, 104)
    rb = d.layer("ribbon")
    ribbon(rb, F, PAGE_W / 2 + 360, 40, 64, 170)
    return d


def grain_tiles():
    for fid, F in FRAMES.items():
        d = Doc(270, 270, note=f"paper grain tile · frame {fid} · seamless, repeat on {F['paper']}")
        L = d.layer("tile")
        L.fill(rrect(0, 0, 270, 270), F["paper"])
        grain(L, F, 270, 270, seed=3, density=1.3, tile=True)
        save(f"paper/grain_{fid}_tile.svg", d, kind="tile")
        d = paper_page(F, fid)
        save(f"paper/page_{fid}.svg", d, kind="page")
        for nm in ("paper", "grain", "vignette", "band", "corners", "plaque", "ribbon"):
            save(f"paper/layers/page_{fid}_{nm}.svg", d, [d.get(nm)], kind="layer")


# ================================================================== frame ornaments

def corner_ornament(L, F, x, y, sx, sy, s=1.0):
    """Corner ornament of a frame at corner (x, y); sx/sy = +1/-1 point inward."""
    kind = F["ornament"]
    P = lambda px, py: (x + sx * px * s, y + sy * py * s)
    if kind == "filigree":
        sc = Geo().M(*P(26, 120)).L(*P(26, 52)).Q(*P(26, 26), *P(52, 26)).L(*P(120, 26))
        L.line(sc, INK, 9 * s); L.line(sc, F["orn"], 5 * s)
        c1 = Geo().M(*P(44, 44)).C(*P(66, 34), *P(80, 52), *P(66, 62)).C(*P(58, 68), *P(50, 60), *P(56, 54))
        c2 = Geo().M(*P(44, 44)).C(*P(34, 66), *P(52, 80), *P(62, 66)).C(*P(68, 58), *P(60, 50), *P(54, 56))
        L.line(c1 + c2, INK, 6.5 * s); L.line(c1 + c2, F["orn"], 3 * s)
        gem = poly([P(44, 32), P(56, 44), P(44, 56), P(32, 44)])
        L.ink(gem, F["orn2"], 3 * s)
        for q in (P(120, 26), P(26, 120)):
            L.path(circle(*q, 6 * s), fill=F["orn"], stroke=INK, sw=3 * s)
    elif kind == "petals":
        for px, py, sz, a, c in [(34, 34, 22, 45, F["orn"]), (70, 26, 15, 80, "#F7C9D4"), (26, 70, 15, 10, "#F7C9D4"),
                                 (100, 28, 10, 100, F["orn2"]), (28, 100, 10, -10, F["orn2"])]:
            ang = a if sx * sy > 0 else 90 - a
            ang = ang + (0 if sy > 0 else 180)
            g = petal_geo("notch").scale(sz * s).rot(ang).move(*P(px, py))
            L.path(g, fill=c, stroke=F["band_edge"], sw=2.4 * s)
        L.fill(merge([circle(*P(54, 54), 4 * s), circle(*P(80, 48), 3 * s), circle(*P(48, 80), 3 * s)]), "#FFD56B")
    elif kind == "stars":
        for px, py, k in [(34, 34, 1.0), (76, 26, 0.6), (26, 76, 0.6), (108, 22, 0.4), (22, 108, 0.4)]:
            g = star(*P(px, py), 20 * k * s, 9 * k * s, 5, -90, 0.3)
            L.under(g, F["band_edge"], 2.4 * s); L.fill(g, F["orn"])
        cres = moon_phase(0, 0, 13 * s, 1).rot(-30).move(*P(62, 62))
        L.under(cres, F["band_edge"], 2.2 * s); L.fill(cres, F["orn2"])
    else:  # leaves (base)
        stem = Geo().M(*P(20, 110)).Q(*P(22, 26), *P(110, 20))
        L.line(stem, shade(F["orn"], 0.4), 4 * s)
        lv = merge([leaf(26 * s, 11 * s).rot(a + (0 if sy > 0 else 180)).move(*P(px, py)) for px, py, a in
                    [(24, 70, -70 * sx * sy), (40, 34, -40 * sx * sy), (70, 24, -10 * sx * sy)]])
        L.under(lv, shade(F["orn"], 0.45), 2.2 * s); L.fill(lv, F["orn"])
        fl = merge([circle(P(32, 32)[0] + 7 * s * math.cos(math.radians(a)), P(32, 32)[1] + 7 * s * math.sin(math.radians(a)),
                           5.5 * s) for a in range(0, 360, 72)])
        L.under(fl, shade(F["orn2"], 0.4), 2 * s); L.fill(fl, F["orn2"]); L.fill(circle(*P(32, 32), 3.5 * s), "#FFD56B")


def plaque(L, F, cx, cy, w, h):
    """Title plaque (bg / ink / edge from the frame); the title text is the UI's."""
    L.fill(rrect(cx - w / 2, cy - h / 2 + 8, w, h, 24), INK, op=0.2)
    L.path(rrect(cx - w / 2, cy - h / 2, w, h, 24), fill=F["plaque"], stroke=F["plaque_edge"], sw=5)
    L.line(Geo().M(cx - w / 2 + 22, cy - h / 2 + 12).L(cx + w / 2 - 22, cy - h / 2 + 12), "#FFFFFF", 5, op=0.45)
    L.path(rrect(cx - w / 2 + 10, cy - h / 2 + 10, w - 20, h - 20, 16), fill="none", stroke=F["plaque_edge"], sw=2,
           op=0.45, extra='stroke-dasharray="10 8"')
    for sx in (-1, 1):
        g = poly([(cx + sx * (w / 2 - 4), cy - 14), (cx + sx * (w / 2 + 18), cy), (cx + sx * (w / 2 - 4), cy + 14)])
        L.ink(g, F["band"], 3.5)


def ribbon(L, F, x, y, w, h):
    g = poly([(x - w / 2, y), (x + w / 2, y), (x + w / 2, y + h), (x, y + h - w * 0.5), (x - w / 2, y + h)])
    L.fill(g.move(5, 6), INK, op=0.2)
    L.ink(g, F["ribbon"], 5)
    L.line(Geo().M(x - w / 2 + 12, y + 4).L(x - w / 2 + 12, y + h - 22), tint(F["ribbon"], 0.5), 5, op=0.85)
    L.path(Geo().M(x + w / 2 - 12, y + 6).L(x + w / 2 - 12, y + h - 26), fill="none", stroke=shade(F["ribbon"], 0.25),
           sw=2, extra='stroke-dasharray="8 6"')


def book_pieces():
    for fid, F in FRAMES.items():
        d = cdoc(720, 160, f"title plaque · frame {fid} · bg {F['plaque']}, ink {F['plaque_ink']} (UI text), edge {F['plaque_edge']}")
        plaque(d.layer("plaque"), F, 0, 0, 640, 104)
        save(f"book/plaque_{fid}.svg", d, kind="book")
        d = Doc(90, 240, note=f"ribbon bookmark next to the title · frame {fid} · hangs from y 0")
        ribbon(d.layer("ribbon"), F, 45, 0, 64, 210)
        save(f"book/ribbon_{fid}.svg", d, kind="book")
        d = Doc(160, 160, note=f"corner ornament · frame {fid} ({F['ornament']}) · corner at (0,0); mirror for the others")
        corner_ornament(d.layer("corner"), F, 0, 0, 1, 1, 1.0)
        save(f"book/corner_{fid}.svg", d, kind="book")
        d = spine(F, fid)
        save(f"book/spine_{fid}.svg", d, kind="book")


def spine(F, fid):
    w, h = 110, PAGE_H
    d = Doc(w, h, note=f"book spine · frame {fid} · page-turn pivot is the right edge (x {w})")
    L = d.layer("spine")
    base = F["band"] if fid != "base" else "#D9C3A0"
    L.fill(rrect(0, 0, w, h, 18), d.lin(f"sp-{fid}", 0, 0, w, 0, [(0, shade(base, 0.25)), (0.35, base),
                                                                   (0.7, tint(base, 0.15)), (1, shade(base, 0.35))]))
    L.path(rrect(3, 3, w - 6, h - 6, 16), fill="none", stroke=INK, sw=6)
    ribs = merge([rrect(0, y, w, 26, 8) for y in (90, 300, h / 2 - 13, h - 326, h - 116)])
    L.fill(ribs, shade(base, 0.3))
    L.line(merge([Geo().M(6, y + 5).L(w - 6, y + 5) for y in (90, 300, h / 2 - 13, h - 326, h - 116)]), tint(base, 0.45), 3, op=0.8)
    L.path(Geo().M(20, 30).L(20, h - 30) + Geo().M(w - 20, 30).L(w - 20, h - 30), fill="none", stroke=tint(base, 0.4),
           sw=2.4, extra='stroke-dasharray="12 10"', op=0.9)
    L.fill(rrect(w - 14, 8, 8, h - 16, 4), INK, op=0.18)
    return d


# ================================================================== dividers

def dividers():
    W = 960
    for fid, F in FRAMES.items():
        ink = F["band_edge"]
        # flourish: tapered lines + centre motif
        d = cdoc(W, 64, f"divider flourish · frame {fid} · centre motif {F['ornament']}")
        L = d.layer("divider")
        for sx in (-1, 1):
            taper = poly([(sx * 40, -3), (sx * 420, -0.8), (sx * 420, 0.8), (sx * 40, 3)])
            L.fill(taper, ink, op=0.85)
            L.fill(circle(sx * 440, 0, 4), ink, op=0.85)
            curl = Geo().M(sx * 40, 0).C(sx * 60, -18, sx * 84, -6, sx * 76, 4).C(sx * 70, 10, sx * 62, 4, sx * 66, 0)
            L.line(curl, ink, 3)
        centre_motif(L, F, 0, 0, 1.0)
        save(f"dividers/divider_flourish_{fid}.svg", d, kind="divider")
        d = cdoc(W, 40, f"divider dots · frame {fid}")
        L = d.layer("divider")
        g = merge([circle(x, 0, 4.5 if x % 72 == 0 else 2.6) for x in range(-468, 469, 24)])
        L.fill(g, ink, op=0.75)
        save(f"dividers/divider_dots_{fid}.svg", d, kind="divider")
        d = cdoc(W, 40, f"divider stitch · frame {fid} (sewn seam, like the album band)")
        L = d.layer("divider")
        L.line(Geo().M(-470, 6).L(470, 6), F["band"], 6, op=0.7)
        L.path(Geo().M(-470, -2).L(470, -2), fill="none", stroke=ink, sw=2.6, extra='stroke-dasharray="14 10"')
        save(f"dividers/divider_stitch_{fid}.svg", d, kind="divider")


def centre_motif(L, F, x, y, s):
    k = F["ornament"]
    if k == "filigree":
        gem = poly([(x, y - 16 * s), (x + 14 * s, y), (x, y + 16 * s), (x - 14 * s, y)])
        L.ink(gem, F["orn"], 3.5 * s); L.fill(poly([(x, y - 9 * s), (x + 5 * s, y - 2 * s), (x, y), (x - 5 * s, y - 2 * s)]), "#FFF8F0", op=0.9)
        for sx in (-1, 1):
            L.path(circle(x + sx * 26 * s, y, 5 * s), fill=F["orn2"], stroke=INK, sw=2.5 * s)
    elif k == "petals":
        for a, c in [(-30, F["orn"]), (0, "#F7C9D4"), (30, F["orn"])]:
            g = petal_geo("notch").scale(13 * s).move(0, -10 * s).rot(a).move(x, y + 8 * s)
            L.path(g, fill=c, stroke=F["band_edge"], sw=2.2 * s)
        L.fill(circle(x, y + 6 * s, 4 * s), "#FFD56B")
    elif k == "stars":
        g = star(x, y, 18 * s, 8 * s, 5, -90, 0.3); L.under(g, F["band_edge"], 2.4 * s); L.fill(g, F["orn2"])
        for sx in (-1, 1):
            L.fill(sparkle(x + sx * 28 * s, y, 7 * s), F["band"])
    else:
        lv = merge([leaf(22 * s, 9 * s).rot(a).move(x, y + 4 * s) for a in (-60, 60)])
        L.under(lv, shade(F["orn"], 0.45), 2 * s); L.fill(lv, F["orn"])
        L.path(circle(x, y - 4 * s, 7 * s), fill=F["orn2"], stroke=shade(F["orn2"], 0.4), sw=2 * s)


# ================================================================== season headers

def season_motif(L, sid, x, y, s, r):
    acc, acc_ink, page, dark = STOK[sid]
    if sid == "country_bloom":
        lv = merge([circle(x + math.cos(math.radians(a)) * 6 * s, y + math.sin(math.radians(a)) * 6 * s, 6 * s) for a in (-90, 30, 150)])
        L.under(lv, "#3E6B2A", 2); L.fill(lv, "#8CD980")
    elif sid == "frost_orchard":
        g = Geo()
        for a in range(0, 180, 60):
            ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
            g += Geo().M(x - ca * 12 * s, y - sa * 12 * s).L(x + ca * 12 * s, y + sa * 12 * s)
        L.line(g, "#7E9CC2", 6 * s); L.line(g, "#FFFFFF", 3 * s)
    elif sid == "lantern_meadow":
        for g, fill, op in __import__("scene").lantern(x, y - 14 * s, 14 * s):
            if fill == "CORD":
                L.line(g, "#3B2F55", 2)
            elif fill == "RIB":
                L.line(g, "#E8A374", 1.6)
            else:
                L.path(g, fill=fill, stroke="#3B2F55", sw=1.8)
    elif sid == "amber_canopy":
        g = leaf_shape(["maple", "oak", "round"][r.randrange(3)]).scale(14 * s).rot(r.uniform(-40, 40)).move(x, y)
        L.path(g, fill=["#E07B39", "#E8AE58", "#C8643A"][r.randrange(3)], stroke="#6B3410", sw=2)
    elif sid == "moonlit_warren":
        g = sparkle(x, y, 10 * s); L.under(g, "#4A5290", 2); L.fill(g, "#EDEBFF")
    elif sid == "coral_tide":
        fan = smooth([(x - 12 * s, y + 5 * s), (x - 11 * s, y - 4 * s), (x - 4 * s, y - 11 * s), (x + 4 * s, y - 11 * s),
                      (x + 11 * s, y - 4 * s), (x + 12 * s, y + 5 * s), (x, y + 9 * s)], True, 0.6)
        L.path(fan, fill="#FFCCD5", stroke="#7A2E22", sw=2)
        L.line(Geo().M(x, y + 7 * s).L(x - 6 * s, y - 8 * s) + Geo().M(x, y + 7 * s).L(x + 6 * s, y - 8 * s), "#E89AAA", 1.6)
    elif sid == "starfall_glade":
        g = star(x, y, 11 * s, 5 * s, 5, -90, 0.3); L.under(g, "#342C5C", 2); L.fill(g, "#FFF2BF")
    else:
        L.fill(circle(x, y, 9 * s), "#FFB074", op=0.35); L.fill(circle(x, y, 4.5 * s), "#FFB074"); L.fill(circle(x, y, 2.2 * s), "#FFF3C4")


def header_ornament(sid):
    acc, acc_ink, page, dark = STOK[sid]
    W, H = 1032, 200
    d = Doc(W, H, note=f"season header ornament · {SEASON[sid]['display_name']} · calm centre x 260-772 for title / "
                      f"'Chapter N' / count (drawn by the UI) · sprays mirror")
    L = d.layer("ornament")
    r = rng(sum(map(ord, sid)))
    fl = [f for f in season_flowers(sid) if f["rarity"] < 3]
    for sx in (-1, 1):
        X = lambda v: W / 2 + sx * v
        vine = Geo().M(X(250), 150).C(X(320), 170, X(400), 120, X(470), 120).C(X(500), 120, X(505), 96, X(492), 88)
        L.line(vine, shade(acc, 0.35) if not dark else acc_ink, 5)
        lv = merge([leaf(38, 15).rot(sx * a).move(X(px), py) for px, py, a in
                    [(300, 158, -60), (350, 144, 50), (410, 128, -30), (452, 120, 60)]])
        L.under(lv, shade(acc, 0.5), 2.4); L.fill(lv, tint(acc, 0.15) if not dark else acc)
        for i, (px, py, sz) in enumerate([(478, 88, 34), (384, 112, 26), (296, 130, 20)]):
            f = FLOWERS[fl[(i + (0 if sx < 0 else 2)) % len(fl)]["id"]]
            draw_flower(L, f, X(px), py, sz, stem=0)
        for px, py in [(330, 70), (420, 54), (500, 160)]:
            season_motif(L, sid, X(px), py, 1.3, r)
    save(f"headers/{sid}/ornament.svg", d, kind="header")
    # emblem medallion with the real ★3 sprite (tabs, banner, strip)
    d = cdoc(180, 180, f"season emblem · {SEASON[sid]['display_name']} · ★3 {star3(sid)} in a medallion")
    L = d.layer("emblem")
    L.fill(circle(0, 6, 76), INK, op=0.22)
    L.path(circle(0, 0, 74), fill=acc, stroke=INK, sw=6)
    L.path(circle(0, 0, 60), fill=page, stroke=shade(acc, 0.3), sw=3)
    L.raw(embed.flower(star3(sid), 3, 0, 0, 96))
    save(f"headers/{sid}/emblem.svg", d, kind="header")


def strips():
    for fid, F in FRAMES.items():
        W, H = 1032, 132
        d = Doc(W, H + 14, note=f"collapsed season strip · frame {fid} · colour = frame paper (fix #7); a real Control "
                                f"that stops taps (fix #2) · left emblem slot 96, right 'Collect N' slot")
        L = d.layer("strip")
        L.fill(rrect(0, 10, W, H, 28), INK, op=0.18)
        L.path(rrect(2, 2, W - 4, H - 4, 26), fill=F["paper"], stroke=F["band_edge"], sw=4)
        L.line(Geo().M(30, 12).L(W - 30, 12), "#FFFFFF", 4, op=0.6)
        L.path(rrect(14, 16, 104, 104, 52), fill="none", stroke=F["band"], sw=5)
        L.path(Geo().M(140, H - 26).L(W - 260, H - 26), fill="none", stroke=F["band_edge"], sw=2,
               extra='stroke-dasharray="6 8"', op=0.6)
        save(f"headers/strip_{fid}.svg", d, kind="header")


# ================================================================== flower cards / frames

def rarity_mark(L, r, x, y, s=1.0):
    bg, edge, deep = RAR[r]
    if r == 1:
        g = circle(x, y, 14 * s)
    elif r == 2:
        g = poly([(x, y - 17 * s), (x + 14 * s, y), (x, y + 17 * s), (x - 14 * s, y)])
    else:
        g = poly([(x + 16 * s * math.cos(math.radians(a)), y + 16 * s * math.sin(math.radians(a))) for a in range(-90, 270, 60)])
    L.path(g, fill=deep, stroke=INK, sw=3 * s)
    if r == 3:
        L.fill(poly([(x, y - 16 * s), (x + 13.9 * s, y - 8 * s), (x, y)]), "#FFF3C4", op=0.7)
    else:
        L.fill(circle(x - 4 * s, y - 5 * s, 3.5 * s), "#FFFFFF", op=0.7)


def tier_dots(L, x, y, n, s=1.0, claim=False):
    for i in range(3):
        cx = x + (i - 1) * 34 * s
        on = i < n
        fill = ("#FFD56B" if i == 2 else "#5FBF9A") if on else "#FFF8F0"
        L.path(circle(cx, y, 11 * s), fill=fill, stroke=INK, sw=3 * s, op=1 if on else 0.9)
    if claim and n >= 3:
        L.fill(sparkle(x + 34 * s + 16 * s, y - 14 * s, 8 * s), "#FFF8F0")


CW, CH = 328, 460  # spec: ~123 x 172 css


def card(fid, tier=3, state="normal", title=""):
    f = FLOWERS[fid]
    r = f["rarity"]
    bg, edge, deep = RAR[r]
    d = Doc(CW + 24, CH + 30, vb=(-12, -10, CW + 24, CH + 30), note=f"Journal flower card · {title}")
    L = d.layer("card")
    locked = state in ("locked", "unknown")
    if locked:
        bg, edge, deep = "#E4E4E0", "#B6B6B2", "#8E8E8A"
    if state == "claim":
        L.path(rrect(-8, -8, CW + 16, CH + 16, 44), fill="none", stroke="#FFD56B", sw=10, op=0.55)
    L.fill(rrect(0, 11, CW, CH, 37), INK, op=0.22)
    L.path(rrect(3, 3, CW - 6, CH - 6, 34), fill=bg, stroke=INK, sw=6)
    L.path(rrect(13, 13, CW - 26, CH - 26, 26), fill="none", stroke=edge, sw=3)
    well = rrect(26, 62, CW - 52, 252, 26)
    L.path(well, fill="#FFF8F0" if not locked else "#F1F1EE", stroke=edge, sw=3, op=0.95)
    L.fill(ellipse(CW / 2, 300, 92, 12), INK, op=0.08)
    if state == "unknown":
        L.raw(embed.flower(fid, 3, CW / 2, 188, 200, mono="#000000", op=0.28))
    elif state == "locked":
        L.raw(embed.flower(fid, 3, CW / 2, 188, 200, mono="#000000", op=0.18))
        lock(L, CW / 2, 188, 1.3)
    else:
        L.raw(embed.flower(fid, tier, CW / 2, 188, 210 if tier == 3 else 190))
    rarity_mark(L, r if not locked else 1, 42, 38, 0.95) if not locked else None
    # name lines are the UI's; two faint guide lines show where
    L.fill(rrect(40, 336, CW - 80, 16, 8) + rrect(70, 364, CW - 140, 16, 8), INK, op=0.07)
    tier_dots(L, CW / 2, 418, 0 if locked else tier, 1.0, claim=(state == "claim"))
    if state == "new":
        g = Geo().M(CW - 128, 18).L(CW - 8, 18).L(CW - 22, 44).L(CW - 8, 70).L(CW - 128, 70).Z()
        L.fill(g.move(0, 5), INK, op=0.2); L.ink(g, "#F2899F", 4.5)
        A.draw_text(L, "NEW", CW - 72, 30, 26, fill="#FFF8F0", ink=None, sw=7)
    if state == "claim":
        A.pill(L, CW - 92, 300, 150, 64, "#FFD56B", INK, ew=4.5)
        L.path(circle(CW - 140, 300, 18), fill="#FFE8B8", stroke="#D6A82F", sw=4)
        L.fill(rrect(CW - 143, 290, 6, 20, 3), "#D6A82F")
        A.draw_text(L, "+60", CW - 78, 288, 24, fill=INK, ink=None, sw=6.5)
        for x, y, s in [(CW - 18, 250, 14), (22, 76, 10)]:
            g = sparkle(x, y, s); L.under(g, INK, 2.2); L.fill(g, "#FFF8F0")
    if state == "week":
        A.pill(L, CW - 78, 40, 124, 44, "#FFF8F0", INK, ew=3.5, shadow=False)
        A.draw_text(L, "WEEK", CW - 78, 31, 18, fill=INK, ink=None, sw=4.6)
    return d


def lock(L, x, y, s=1.0):
    L.path(Geo().M(x - 14 * s, y - 4 * s).L(x - 14 * s, y - 16 * s).C(x - 14 * s, y - 36 * s, x + 14 * s, y - 36 * s,
                                                                         x + 14 * s, y - 16 * s).L(x + 14 * s, y - 4 * s),
           fill="none", stroke=INK, sw=12 * s)
    L.path(Geo().M(x - 14 * s, y - 4 * s).L(x - 14 * s, y - 16 * s).C(x - 14 * s, y - 36 * s, x + 14 * s, y - 36 * s,
                                                                         x + 14 * s, y - 16 * s).L(x + 14 * s, y - 4 * s),
           fill="none", stroke="#B6B6B2", sw=6 * s)
    L.path(rrect(x - 24 * s, y - 6 * s, 48 * s, 38 * s, 9 * s), fill="#FFD56B", stroke=INK, sw=5 * s)
    L.path(circle(x, y + 10 * s, 5 * s), fill=INK)
    L.fill(rrect(x - 2.5 * s, y + 10 * s, 5 * s, 12 * s, 2.5 * s), INK)


def flower_pieces():
    samples = [("clover", 3, "normal"), ("tulip", 3, "normal"), ("pumpkin", 3, "normal"), ("daisy", 2, "new"),
               ("sunflower", 3, "claim"), ("buttercup", 1, "week"), ("crystal_peony", 3, "unknown"),
               ("midnight_lotus", 3, "locked")]
    for fid, t, st in samples:
        r = FLOWERS[fid]["rarity"]
        name = f"card_{RAR_NAME[r]}_{st}" if st not in ("unknown", "locked") else f"card_{st}"
        d = card(fid, t, st, f"{name} ({fid} T{t}) · 328 x 460 (spec 123 x 172 css) · name text is the UI's")
        save(f"flower/{name}.svg", d, kind="card")
    for r in (1, 2, 3):
        d = cdoc(48, 48, f"rarity mark {RAR_NAME[r]} (K10: circle / rhombus / hexagon with facet)")
        rarity_mark(d.layer("mark"), r, 0, 0, 1.2)
        save(f"flower/mark_{RAR_NAME[r]}.svg", d, kind="mark")
    for n in range(4):
        d = cdoc(130, 40, f"tier dots T1 T2 T3 · {n} reached (T3 gold)")
        tier_dots(d.layer("dots"), 0, 0, n)
        save(f"flower/tier_dots_{n}.svg", d, kind="mark")
    for r in (1, 2, 3):
        bg, edge, deep = RAR[r]
        d = cdoc(680, 680, f"flower detail portrait frame · {RAR_NAME[r]} · flower box ~420 at the centre")
        L = d.layer("portrait")
        L.fill(circle(0, 12, 300), INK, op=0.2)
        L.path(circle(0, 0, 298), fill=bg, stroke=INK, sw=7)
        L.path(circle(0, 0, 266), fill="none", stroke=edge, sw=4)
        L.path(circle(0, 0, 250), fill=d.rad(f"pt-{r}", 0, -60, 300, [(0, "#FFFFFF"), (1, "#FFF3E2")]), stroke=deep, sw=4)
        for i in range(12):
            a = math.radians(i * 30 - 90)
            if i % 3 == 0:
                rarity_mark(L, r, math.cos(a) * 282, math.sin(a) * 282, 0.8)
            else:
                L.fill(circle(math.cos(a) * 282, math.sin(a) * 282, 5), deep, op=0.8)
        L.line(Geo().M(-180, -150).Q(0, -232, 180, -150), "#FFFFFF", 10, op=0.6)
        save(f"flower/portrait_{RAR_NAME[r]}.svg", d, kind="portrait")
    for fid, F in FRAMES.items():
        d = Doc(100, 100, note=f"album photo corner · frame {fid} · holds a card corner at (0,0); mirror for the others")
        L = d.layer("corner")
        g = poly([(0, 0), (92, 0), (0, 92)])
        L.fill(g.move(3, 5), INK, op=0.2)
        L.path(g, fill=F["band"] if fid != "base" else "#E9DCC8", stroke=F["band_edge"] if fid != "base" else INK, sw=4)
        L.line(Geo().M(16, 60).L(60, 16), tint(F["band"], 0.5), 5, op=0.8)
        centre_motif(L, F, 30, 30, 0.6)
        save(f"flower/photo_corner_{fid}.svg", d, kind="card")


# ================================================================== tabs (book dividers)

def tab(sid, state):
    acc, acc_ink, page, dark = STOK[sid]
    w = 300 if state == "active" else 150
    h = 132 if state == "active" else 116
    d = Doc(w + 20, h + 20, vb=(-10, -10, w + 20, h + 20),
            note=f"divider tab · {SEASON[sid]['display_name']} · {state} · bottom edge joins the page; name text (active) is the UI's")
    L = d.layer("tab")
    col = acc if state != "locked" else "#C9C9C4"
    body = Geo().M(0, h).L(0, 34).Q(0, 0, 34, 0).L(w - 34, 0).Q(w, 0, w, 34).L(w, h).Z()
    L.fill(body.move(0, 6), INK, op=0.18)
    L.ink(body, col, 5)
    L.line(Geo().M(22, 12).L(w - 22, 12), "#FFFFFF", 5, op=0.45)
    ex, ey = (62, 60) if state == "active" else (w / 2, 58)
    L.path(circle(ex, ey, 44), fill=page if state != "locked" else "#EDEDEA", stroke=INK, sw=4)
    if state == "locked":
        L.raw(embed.flower(star3(sid), 3, ex, ey, 64, mono="#000000", op=0.22))
        lock(L, ex + 26, ey + 22, 0.55)
    else:
        L.raw(embed.flower(star3(sid), 3, ex, ey, 68))
    if state == "active":
        L.fill(rrect(124, 40, 150, 16, 8) + rrect(124, 68, 104, 14, 7), INK if not dark else "#FFFFFF", op=0.12)
        L.fill(rrect(-4, h - 6, w + 8, 12, 0), page)
    return d


def tabs():
    for sid in SEASON_IDS:
        for st in ("idle", "active", "locked"):
            save(f"book/tabs/{sid}_{st}.svg", tab(sid, st), kind="tab")
    for nm, c in (("reward", "#FFD56B"), ("new", "#F2899F")):
        d = cdoc(40, 40, f"tab dot · {nm} · top-right of a tab")
        d.layer("dot").path(circle(0, 0, 12), fill=c, stroke=INK, sw=4)
        save(f"book/tabs/dot_{nm}.svg", d, kind="tab")
    # row preview: country active, others idle, two paid locked
    d = Doc(1330, 170, note="divider tab row preview (book order) · Country Bloom active")
    L = d.layer("row")
    x = 10
    for i, sid in enumerate(SEASON_IDS):
        st = "active" if i == 0 else ("locked" if sid in ("coral_tide", "ember_fen") else "idle")
        td = tab(sid, st)
        tw = 300 if st == "active" else 150
        th = 132 if st == "active" else 116
        inner = "".join(l.render() for l in td.layers)
        L.raw(f'<g transform="translate({x} {160 - th})">{inner}</g>')
        if sid in ("frost_orchard", "moonlit_warren"):
            L.path(circle(x + tw - 14, 160 - th + 10, 11), fill="#FFD56B" if sid == "frost_orchard" else "#F2899F",
                   stroke=INK, sw=4)
        x += tw - 6
    save("book/tabs/_row.svg", d, kind="tab")


def frames_json():
    out = {"_note": "Journal frame parameters (spec --jf-*). Keys map 1:1 to the art in journal/*_<frame>.svg. "
                    "base = no frame. Values for gold/pressed/night start from game/data/cosmetics/cosmetics.json.",
           "band_radius": BAND_R, "frames": FRAMES,
           "seasons": {sid: {"accent": a, "accent_ink": ai, "page": p, "dark": bool(dk), "star3": star3(sid)}
                       for sid, (a, ai, p, dk) in STOK.items()}}
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "frames.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(out, f, indent=2, ensure_ascii=False)
        f.write("\n")


def main():
    frames_json()
    grain_tiles()
    book_pieces()
    dividers()
    for sid in SEASON_IDS:
        header_ornament(sid)
    strips()
    flower_pieces()
    tabs()


if __name__ == "__main__":
    main()
    tot = sum(i["bytes"] for i in WRITTEN)
    print(f"{len(WRITTEN)} SVG, {tot / 1024:.0f} KB, max nodes {max(i['nodes'] for i in WRITTEN)}")
