"""Daily gift chest (Home -> season field -> Gift card) as SVG, three states.

Run from repo root:  python scripts/art/daily_chest_gen.py
Then import:         .\\scripts\\godot-import.ps1   (commit the *.import files too)
Plans: docs/06-production/plan-fix-tel-7d-daily-chest.md (first version),
       docs/06-production/plan-fix-tel-8c-sanduk-ikona.md (this one: a real treasure chest).

FIX-TEL-8c (2026-12-09): the 7d "ready" art was a lavender gift box with a bow - almost the old
fallback (lavender square, cream bands), so players never noticed the new tile. Now all three
states are ONE treasure chest: warm wood body + domed lid, gold straps, gold rim and a front
latch, ink outline #2D3436 4 px, flat fills, one light glint (the game's cozy sticker style).
Kept apart from the yellow Level Path chests by the wood colour.
  daily_chest_ready.svg  - closed, latch, soft gold glow + sparkles (gift waiting)
  daily_chest_open.svg   - lid tipped back, empty, washed-out colours (taken today)
  daily_chest_locked.svg - closed, no glow, steel padlock on the latch (tutorial still running)
viewBox 160 x 140; the card draws it ~108 px wide; the idle sway pivot is the bottom centre
(80, 128) - HomeGiftCard.CHEST_ASPECT / PIVOT_Y depend on these numbers.
"""
import os
import sys

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join("game", "assets", "home")
os.makedirs(OUT, exist_ok=True)

W, H = 160, 140

INK = "#2D3436"
SHADOW = "#1A1A14"
WHITE = "#FFFFFF"

# Ready / locked palette: warm wood, gold metal.
FULL = {
    "wood": "#D4874A",       # body planks
    "lid": "#E89F5C",        # lid, a shade lighter (top light)
    "grain": "#A9612E",      # plank seams
    "gold": "#FFD56B",       # straps, rim, latch (COIN_GOLD)
    "rivet": "#D9A22E",
    "inside": "#6B3F22",
    "inside_lid": "#B8703A",
}
# Taken today: the same chest, washed out.
MUTED = {
    "wood": "#CDB7A4",
    "lid": "#D8C6B5",
    "grain": "#B29A86",
    "gold": "#E9DFC2",
    "rivet": "#CBBD98",
    "inside": "#8F7A6B",
    "inside_lid": "#BCA694",
}
STEEL = "#C9D2DB"
STEEL_DARK = "#97A3AF"
GLOW = "#FFE08A"

# Geometry shared by all three states.
BODY = (16, 70, 128, 58)          # x, y, w, h - bottom edge 128 = sway pivot
STRAP_X = (30, 118)               # gold straps, 12 wide
STRAP_W = 12
LID = "M12,76L12,56C12,30 38,18 80,18C122,18 148,30 148,56L148,76Z"
RIM = (10, 64, 140, 14)           # gold rim along the lid's lower edge


def rect(x, y, w, h, fill, rx=0, stroke=None, sw=0, extra=""):
    s = f'<rect x="{x}" y="{y}" width="{w}" height="{h}"'
    if rx:
        s += f' rx="{rx}"'
    s += f' fill="{fill}"'
    if stroke:
        s += f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"'
    return s + extra + "/>"


def path(d, fill, stroke=None, sw=0, extra=""):
    s = f'<path d="{d}" fill="{fill}"'
    if stroke:
        s += f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"'
    return s + extra + "/>"


def circle(cx, cy, r, fill, stroke=None, sw=0):
    s = f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}"'
    if stroke:
        s += f' stroke="{stroke}" stroke-width="{sw}"'
    return s + "/>"


def svg(parts, defs=""):
    body = "".join(parts)
    d = f"<defs>{defs}</defs>" if defs else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" '
            f'viewBox="0 0 {W} {H}">{d}{body}</svg>\n')


def shadow():
    return f'<ellipse cx="80" cy="131" rx="64" ry="7" fill="{SHADOW}" fill-opacity="0.2"/>'


def sparkle(cx, cy, r, fill, sw):
    """Four-point star (the game's 'sparkle')."""
    k = r * 0.32
    d = (f"M{cx},{cy - r}Q{cx + k * 0.35},{cy - k * 0.35} {cx + r},{cy}"
         f"Q{cx + k * 0.35},{cy + k * 0.35} {cx},{cy + r}"
         f"Q{cx - k * 0.35},{cy + k * 0.35} {cx - r},{cy}"
         f"Q{cx - k * 0.35},{cy - k * 0.35} {cx},{cy - r}Z")
    return path(d, fill, INK, sw)


def strap(x, y, h, c):
    """Gold strap with inked edges and two rivets."""
    p = [rect(x, y, STRAP_W, h, c["gold"])]
    p.append(path(f"M{x},{y}L{x},{y + h}M{x + STRAP_W},{y}L{x + STRAP_W},{y + h}", "none", INK, 2.5))
    return p


def rivets(x, ys, c):
    return [circle(x + STRAP_W / 2, y, 2.2, c["rivet"]) for y in ys]


def body(c, y_top=None):
    """Front of the chest: planks, straps, outline."""
    bx, by, bw, bh = BODY
    if y_top is not None:
        bh -= y_top - by
        by = y_top
    p = [rect(bx, by, bw, bh, c["wood"], 10)]
    # Plank seams.
    p.append(path(f"M{bx + 2},{by + bh * 0.5}L{bx + bw - 2},{by + bh * 0.5}", "none", c["grain"], 3))
    for x in STRAP_X:
        p += strap(x, by, bh, c)
        p += rivets(x, (by + 12, by + bh - 9), c)
    p.append(rect(bx, by, bw, bh, "none", 10, INK, 4))
    return p


def rim(c):
    rx, ry, rw, rh = RIM
    return [rect(rx, ry, rw, rh, c["gold"], 6, INK, 3)]


def latch(c):
    """Gold hasp hanging from the rim with an ink keyhole."""
    return [
        path("M66,70L94,70L94,92Q94,102 80,104Q66,102 66,92Z", c["gold"], INK, 3),
        circle(80, 83, 4, INK),
        path("M80,85L80,93", "none", INK, 3.5),
    ]


def closed_chest(c):
    p = [shadow()]
    p += body(c)
    # Lid: clipped so the straps follow the dome.
    p.append('<g clip-path="url(#lid)">')
    p.append(path(LID, c["lid"]))
    # Seam between the two lid planks (follows the dome).
    p.append(path("M10,50C14,40 40,34 80,34C120,34 146,40 150,50", "none", c["grain"], 3))
    for x in STRAP_X:
        p += strap(x, 10, 70, c)
        p += rivets(x, (42, 56), c)
    # Glint (top-left of the lid).
    p.append(path("M24,52C24,40 32,32 44,28", "none", WHITE, 6, ' stroke-opacity="0.6"'))
    p.append("</g>")
    p.append(path(LID, "none", INK, 4))
    p += rim(c)
    return p


LID_CLIP = f'<clipPath id="lid"><path d="{LID}"/></clipPath>'


def ready():
    c = FULL
    glow = (f'<radialGradient id="glow" cx="80" cy="66" r="80" gradientUnits="userSpaceOnUse">'
            f'<stop offset="0" stop-color="{GLOW}" stop-opacity="1"/>'
            f'<stop offset="0.55" stop-color="{GLOW}" stop-opacity="0.6"/>'
            f'<stop offset="1" stop-color="{GLOW}" stop-opacity="0"/></radialGradient>')
    p = [f'<ellipse cx="80" cy="66" rx="80" ry="66" fill="url(#glow)"/>']
    p += closed_chest(c)
    p += latch(c)
    p.append(sparkle(146, 42, 13, c["gold"], 2.5))
    p.append(sparkle(15, 20, 12, c["gold"], 2.5))
    p.append(sparkle(128, 9, 7, WHITE, 2))
    return svg(p, LID_CLIP + glow)


def locked():
    c = FULL
    p = closed_chest(c)
    # Steel padlock through the latch (same sign as the Level Path locked chest).
    p.append(path("M70,94L70,82A10,10 0 0 1 90,82L90,94", "none", INK, 8))
    p.append(path("M70,94L70,82A10,10 0 0 1 90,82L90,94", "none", STEEL, 3.5))
    p.append(rect(60, 88, 40, 32, STEEL, 7, INK, 3.5))
    p.append(rect(64, 92, 6, 18, WHITE, 3, extra=' fill-opacity="0.7"'))
    p.append(circle(80, 101, 4.5, INK))
    p.append(path("M80,103L80,112", "none", INK, 4))
    p.append(path("M62,114L98,114", "none", STEEL_DARK, 2.5))
    return svg(p, LID_CLIP)


def opened():
    c = MUTED
    p = [shadow()]
    # Lid tipped back, seen from inside: wood edge, darker inner panel, straps.
    lid = "M18,64L18,46C18,22 42,6 80,6C118,6 142,22 142,46L142,64Z"
    inner = "M30,64L30,48C30,30 50,18 80,18C110,18 130,30 130,48L130,64Z"
    p.append(path(lid, c["lid"], INK, 4))
    p.append('<g clip-path="url(#inner)">')
    p.append(path(inner, c["inside_lid"]))
    for x in (44, 104):
        p.append(rect(x, 10, STRAP_W, 56, c["gold"]))
        p.append(path(f"M{x},10L{x},66M{x + STRAP_W},10L{x + STRAP_W},66", "none", INK, 2.5))
    p.append("</g>")
    p.append(path(inner, "none", INK, 3))
    # Empty inside of the box.
    p.append(rect(14, 54, 132, 26, c["inside"], 8, INK, 3.5))
    p.append(path("M22,62L138,62", "none", "#7A6656", 3))
    # Front.
    p += body(c, 72)
    # Front rim (top edge of the box) + hasp hanging open.
    p.append(rect(12, 66, 136, 12, c["gold"], 6, INK, 3))
    p.append(path("M68,78L92,78L92,90Q92,98 80,100Q68,98 68,90Z", c["gold"], INK, 3))
    p.append(circle(80, 87, 3.5, INK))
    inner_clip = ('<clipPath id="inner"><path d="M30,64L30,48C30,30 50,18 80,18C110,18 130,30 '
                  '130,48L130,64Z"/></clipPath>')
    return svg(p, inner_clip)


FILES = {
    "daily_chest_ready.svg": ready,
    "daily_chest_open.svg": opened,
    "daily_chest_locked.svg": locked,
}

for name, fn in FILES.items():
    target = os.path.join(OUT, name)
    with open(target, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(fn())
    print("wrote", target)
