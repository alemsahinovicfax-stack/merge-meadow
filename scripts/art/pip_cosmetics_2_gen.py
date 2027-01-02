#!/usr/bin/env python3
"""Kozmetika paket 2 (build 24 · H3) — prva verzija arta i podataka.

Piše:
  * SVG dodatke skinova  game/assets/pip/overlays/ov_*.svg
  * Gardener dijelove     game/assets/pip/parts_gardener/g_*.svg
  * fx za potpise         game/assets/pip/fx/drop.svg, sprout.svg
  * HUD glave             game/assets/pip/hud/pip_hud_<skin>.svg (classic HUD + recolor + dodaci)
  * ukrase okvira Albuma  game/assets/ui/album/orn_petals.svg, orn_stars.svg
  * zapise u game/data/pip/rig.json, animations.json, skins.json (zamijeni samo svoje)

Stil: tinta #2D3436, rub 2–3 px, ravne boje (kao ov_sprig / ov_ctail). Nijedan dio ne koristi
klasične boje krzna (#A8E6CF …), pa ih UiPip.recolor_svg ne dira. Dijelovi su u koordinatama
čvora: viewBox = offset + size iz rig.json (Claude Design može zamijeniti fajl istog viewBoxa).

Pokretanje (iz korijena repoa):  python scripts/art/pip_cosmetics_2_gen.py
Poslije: scripts/sync-svg-src.ps1, scripts/godot-import.ps1.
Detalji: docs/06-production/build-24/kozmetika-2.md
"""
from __future__ import annotations

import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "game"
PIP = GAME / "assets" / "pip"
RES = "res://assets/pip/"
INK = "#2D3436"
CLASSIC = {
    "fur": "#A8E6CF", "fur_sh": "#7CCBAE", "fur_lt": "#D4F5E4", "ear_in": "#FFCCD5",
    "cheek": "#FFB88C", "nose": "#F2899F", "iris": "#3E7D69",
}
TOKEN_NAMES = ["fur", "fur_sh", "fur_lt", "ear_in", "cheek", "nose", "iris"]
VIEWS = ["front", "three_q", "side", "back", "top"]


# ── SVG pomoćnici ─────────────────────────────────────────────────────────────

def fmt(v: float) -> str:
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def svg(vb: tuple, body: str) -> str:
    x, y, w, h = vb
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{fmt(w)}" height="{fmt(h)}" '
            f'viewBox="{fmt(x)} {fmt(y)} {fmt(w)} {fmt(h)}">{body}</svg>')


def p(d: str, fill: str = "none", sw: float = 2.4, stroke: str = INK, extra: str = "") -> str:
    st = f' stroke="{stroke}" stroke-width="{fmt(sw)}" stroke-linejoin="round" stroke-linecap="round"' if sw > 0 else ""
    return f'<path d="{d}" fill="{fill}"{st}{extra}></path>'


def e(cx: float, cy: float, rx: float, ry: float, fill: str, sw: float = 2.2, stroke: str = INK,
      rot: float = 0.0, extra: str = "") -> str:
    tr = f' transform="rotate({fmt(rot)} {fmt(cx)} {fmt(cy)})"' if rot else ""
    st = f' stroke="{stroke}" stroke-width="{fmt(sw)}"' if sw > 0 else ""
    return f'<ellipse cx="{fmt(cx)}" cy="{fmt(cy)}" rx="{fmt(rx)}" ry="{fmt(ry)}" fill="{fill}"{st}{tr}{extra}></ellipse>'


def flower(cx: float, cy: float, r: float, petal: str, center: str = "#FFD34D", sw: float = 1.6) -> str:
    out = ""
    for k in range(5):
        a = -math.pi / 2 + k * 2 * math.pi / 5
        out += e(cx + math.cos(a) * r, cy + math.sin(a) * r, r * 0.78, r * 0.62, petal, sw, rot=math.degrees(a) + 90)
    out += e(cx, cy, r * 0.62, r * 0.62, center, sw * 0.9)
    return out


# ── Dodaci četiri sezonska skina ──────────────────────────────────────────────

SCARF = "#F6F0E4"
SCARF_RED = "#D9475A"


def ov_scarf() -> tuple:
    vb = (-46, -16, 92, 52)
    tail = p("M 18 4 L 32 2 L 33 28 L 19 30 Z", SCARF, 2.4)
    tail += p("M 18.4 11 L 32.3 9.6 M 18.8 19 L 32.7 17.6", "none", 3.2, SCARF_RED)
    tail += p("M 21 30 L 21 34 M 25.5 29.6 L 25.5 33.6 M 30 29.2 L 30 33.2", "none", 2.0)
    band = p("M -42 -10 Q 0 8 42 -10 Q 44 -3 41 4 Q 0 22 -41 4 Q -44 -3 -42 -10 Z", SCARF, 2.6)
    band += p("M -40.5 -3 Q 0 15 40.5 -3", "none", 3.4, SCARF_RED)
    band += p("M -30 -6 L -29 4 M -16 -2 L -15.5 8.5 M 16 -2 L 15.5 8.5 M 30 -6 L 29 4", "none", 1.4, "#D8CDB8")
    return vb, tail + band


def ov_scarf_s() -> tuple:
    vb = (-22, -14, 46, 44)
    tail = p("M -16 2 L -6 4 L -11 26 L -20 23 Z", SCARF, 2.4)
    tail += p("M -14.3 10 L -7.6 11.4 M -16 17 L -9.3 18.6", "none", 3.0, SCARF_RED)
    band = p("M -18 -8 Q 2 2 20 -6 Q 22 0 19 6 Q 2 14 -17 5 Q -20 -2 -18 -8 Z", SCARF, 2.6)
    band += p("M -17.5 -1.5 Q 2 8.5 20 0", "none", 3.2, SCARF_RED)
    return vb, tail + band


def ov_scarf_b() -> tuple:
    vb = (-44, -14, 88, 52)
    # Krajevi kratki: na leđima rep (pahuljica) počinje odmah ispod.
    tails = p("M -12 8 L -2 10 L -5 22 L -15 20 Z", SCARF, 2.4) + p("M 2 10 L 12 8 L 15 20 L 5 22 Z", SCARF, 2.4)
    tails += p("M -11 15 L -3.6 16.4 M 3.6 16.4 L 11 15", "none", 3.0, SCARF_RED)
    band = p("M -40 -8 Q 0 8 40 -8 Q 42 -2 39 4 Q 0 20 -39 4 Q -42 -2 -40 -8 Z", SCARF, 2.6)
    band += p("M -38.5 -1.5 Q 0 13.5 38.5 -1.5", "none", 3.4, SCARF_RED)
    band += e(0, 9, 5.5, 4.5, SCARF, 2.2)
    return vb, tails + band


def ov_scarf_t() -> tuple:
    vb = (-30, -10, 60, 34)
    tail = p("M 10 8 L 20 6 L 22 21 L 12 22 Z", SCARF, 2.2) + p("M 11 14.5 L 21 13", "none", 2.8, SCARF_RED)
    band = p("M -26 -4 Q 0 10 26 -4 L 24 5 Q 0 19 -24 5 Z", SCARF, 2.4)
    band += p("M -25 0.5 Q 0 14.5 25 0.5", "none", 3.0, SCARF_RED)
    return vb, tail + band


def ov_snowtail() -> tuple:
    vb = (-13, -13, 26, 26)
    arms = ""
    for k in range(3):
        a = math.radians(90 + k * 60)
        dx, dy = math.cos(a) * 10, math.sin(a) * 10
        arms += f"M {fmt(-dx)} {fmt(-dy)} L {fmt(dx)} {fmt(dy)} "
    tips = ""
    for k in range(6):
        a = math.radians(90 + k * 60)
        bx, by = math.cos(a) * 6, math.sin(a) * 6
        for s in (-1, 1):
            b = a + s * math.radians(42)
            tips += f"M {fmt(bx)} {fmt(by)} L {fmt(bx + math.cos(b) * 3.6)} {fmt(by + math.sin(b) * 3.6)} "
    body = p(arms + tips, "none", 4.2) + p(arms + tips, "none", 2.0, "#FFFFFF")
    body += e(0, 0, 3.2, 3.2, "#BFE3FF", 1.8)
    return vb, body


def ov_firefly() -> tuple:
    vb = (-14, -14, 28, 28)
    body = e(0, 1, 12, 12, "#FFE58A", 0, extra=' fill-opacity="0.35"')
    body += e(-5, -5, 5.2, 3.2, "#FFFFFF", 1.5, rot=-35) + e(5, -5, 5.2, 3.2, "#FFFFFF", 1.5, rot=35)
    body += e(0, 3, 5, 6.5, "#FFE07A", 2.0)
    body += p("M -4.2 4 Q 0 5.6 4.2 4", "none", 1.4, "#C99A2E")
    body += e(0, -4.5, 3.4, 3.2, "#5B4636", 1.6)
    body += p("M -1.4 -7.4 Q -3 -11 -5.4 -11.6 M 1.4 -7.4 Q 3 -11 5.4 -11.6", "none", 1.3)
    return vb, body


def ov_lantern_tail() -> tuple:
    vb = (-20, -23, 40, 46)
    body = p("M 0 -21 L 0 -17", "none", 2.0)
    body += p("M -7 -18 L 7 -18 L 6 -13 L -6 -13 Z", "#6B4A3A", 2.0)
    body += e(0, 0, 16, 15, "#F2884A", 2.6)
    body += e(0, 1.5, 8, 8, "#FFD98A", 0, extra=' fill-opacity="0.85"')
    body += p("M -8 -13.5 Q -14 0 -8 13.5 M 0 -15 L 0 15 M 8 -13.5 Q 14 0 8 13.5", "none", 2.0, "#C2602C")
    body += e(0, 0, 16, 15, "none", 2.6)
    body += p("M -6 13 L 6 13 L 5 18 L -5 18 Z", "#6B4A3A", 2.0)
    body += p("M 0 18 L 0 22", "none", 3.0, "#D9475A")
    return vb, body


def maple_points(sx: float = 1.0, sy: float = 1.0, flip: bool = False) -> str:
    pts = [(0, -21), (5, -11), (11, -14), (9, -5), (20, -7), (15, 1), (20, 4), (9, 7), (10, 12), (2, 9),
           (1, 17), (-1, 17), (-2, 9), (-10, 12), (-9, 7), (-20, 4), (-15, 1), (-20, -7), (-9, -5),
           (-11, -14), (-5, -11)]
    out = []
    for i, (x, y) in enumerate(pts):
        yy = -y if flip else y
        out.append(("M" if i == 0 else "L") + f" {fmt(x * sx)} {fmt(yy * sy)}")
    return " ".join(out) + " Z"


def ov_maple() -> tuple:
    """Javorov list leži na glavi kao šešir: spljošten (0,62), peteljka gore."""
    vb = (-25, -24, 50, 46)
    sy = 0.62
    body = p("M 0 -10 Q 1 -16 4 -19", "none", 2.6, "#8A4A2A")
    body += p(maple_points(1.08, sy, flip=True), "#E36A3A", 2.2)
    veins = (f"M 0 {fmt(-9 * sy)} L 0 {fmt(14 * sy)} M 0 {fmt(-2 * sy)} L 12 {fmt(5 * sy)} "
             f"M 0 {fmt(-2 * sy)} L -12 {fmt(5 * sy)} M 0 {fmt(-7 * sy)} L 9 {fmt(-6 * sy)} "
             f"M 0 {fmt(-7 * sy)} L -9 {fmt(-6 * sy)}")
    body += p(veins, "none", 1.5, "#A9452A")
    return vb, body


def ov_acorn_tail() -> tuple:
    vb = (-18, -21, 36, 42)
    body = e(0, 4, 12, 14, "#B9824A", 2.6)
    body += e(-4.5, 3, 3, 6.5, "#D9A46A", 0)
    body += p("M -1.5 17.5 L 0 20 L 1.5 17.5", "none", 2.2)
    body += p("M -15 -3 C -15 -16 15 -16 15 -3 C 8 1 -8 1 -15 -3 Z", "#6E4A28", 2.6)
    body += p("M -9 -9 L -4 -3 M -3 -11 L 3 -2 M 3 -11 L 9 -4 M -11 -4 L -5 -11 M -3 -2 L 4 -12 M 5 -3 L 10 -9",
              "none", 1.3, "#8E6640")
    body += p("M 0 -12.5 L 2 -19", "none", 3.0)
    return vb, body


def ov_bee() -> tuple:
    vb = (-15, -13, 30, 26)
    body = e(-3, -7, 5.6, 3.8, "#EAF6FF", 1.5, rot=-25) + e(4, -7.5, 5.2, 3.6, "#EAF6FF", 1.5, rot=25)
    body += e(1, 1.5, 9, 6.5, "#FFD34D", 2.2)
    body += p("M -2 -4.4 Q -0.4 1.5 -2 7.4 M 4 -4.4 Q 5.6 1.5 4 7.4", "none", 2.4)
    body += p("M 10 1.5 L 13.4 2", "none", 2.0)
    body += e(-9.4, 0.6, 4, 4, "#3A3330", 1.6)
    body += e(-10.4, -0.4, 1.1, 1.1, "#FFFFFF", 0)
    return vb, body


def ov_stripe_tail() -> tuple:
    vb = (-21, -21, 40, 41)
    pom = ("M13 0 Q16.4 7.9 8.11 10.16 Q4.05 17.74 -2.89 12.67 Q-11.35 14.23 -11.71 5.64 Q-18.2 0 -11.71 -5.64 "
           "Q-11.35 -14.23 -2.89 -12.67 Q4.05 -17.74 8.11 -10.16 Q16.4 -7.9 13 0Z")
    body = p(pom, "#FFDF7A", 0)
    body += p("M -13 -8 Q 0 -11 13 -8 L 14.5 -3 Q 0 -6 -14.5 -3 Z", "#8A5A1E", 0)
    body += p("M -14.5 4 Q 0 1 14.5 4 L 12.5 9 Q 0 6 -12.5 9 Z", "#8A5A1E", 0)
    body += p(pom, "none", 3.0)
    return vb, body


# ── Gardener (vlastiti dijelovi) ──────────────────────────────────────────────

STRAW = "#F2CF6B"
STRAW_SH = "#D9AE45"
STRAW_LINE = "#C9A040"
LEAF = "#6FAE5B"
APRON = "#8CC084"
APRON_DK = "#5F9A5A"
APRON_LT = "#A7D39C"
CAN = "#6FA8DC"
CAN_DK = "#4E86C2"
PINK = "#FF8FB1"


def g_hat_f() -> tuple:
    vb = (-44, -32, 88, 44)
    body = e(0, 2, 40, 8, STRAW, 2.6)
    body += p("M -34 3.5 Q -30 6.5 -25 7.5 M 25 7.5 Q 30 6.5 34 3.5", "none", 1.4, STRAW_LINE)
    body += p("M -22 1 C -24 -14 -18 -26 0 -26 C 18 -26 24 -14 22 1 Z", STRAW, 2.6)
    body += p("M 10 -24 C 20 -18 22 -8 21.5 0.5 L 14 0.5 C 16 -8 15 -17 10 -24 Z", STRAW_SH, 0)
    body += p("M -22 1 C -24 -14 -18 -26 0 -26 C 18 -26 24 -14 22 1 Z", "none", 2.6)
    body += p("M -22.6 -6 Q 0 -2 22.6 -6 L 22.6 0.5 Q 0 4.5 -22.6 0.5 Z", LEAF, 2.0)
    body += flower(14, -3, 4.2, PINK)
    return vb, body


def g_hat_s() -> tuple:
    vb = (-44, -30, 88, 40)
    body = e(0, 2, 40, 5.5, STRAW, 2.6)
    body += p("M -20 1 C -21 -14 -15 -24 2 -24 C 18 -24 22 -13 20 1 Z", STRAW, 2.6)
    body += p("M 9 -22 C 18 -17 21 -7 19.5 0.5 L 13 0.5 C 14 -8 13 -16 9 -22 Z", STRAW_SH, 0)
    body += p("M -20 1 C -21 -14 -15 -24 2 -24 C 18 -24 22 -13 20 1 Z", "none", 2.6)
    body += p("M -20.6 -6 Q 0 -3 20.6 -6 L 20.4 0.5 Q 0 3.5 -20.4 0.5 Z", LEAF, 2.0)
    body += flower(-14, -3, 4.0, PINK)
    return vb, body


def g_hat_t() -> tuple:
    vb = (-30, -30, 60, 60)
    body = e(0, 0, 26, 26, STRAW, 2.6)
    rays = " ".join(
        f"M {fmt(math.cos(math.radians(a)) * 17)} {fmt(math.sin(math.radians(a)) * 17)} "
        f"L {fmt(math.cos(math.radians(a)) * 23)} {fmt(math.sin(math.radians(a)) * 23)}"
        for a in range(0, 360, 30))
    body += p(rays, "none", 1.4, STRAW_LINE)
    body += e(0, 0, 14.5, 14.5, LEAF, 2.2)
    body += e(0, 0, 11, 11, STRAW_SH, 0)
    body += e(-1.5, -1.5, 9.5, 9.5, STRAW, 1.6)
    body += flower(9, -9, 3.6, PINK)
    return vb, body


def g_apron_f() -> tuple:
    vb = (-40, -66, 80, 74)
    body = p("M -15 -52 Q -16 -54 -13 -54 L 13 -54 Q 16 -54 15 -52 L 19 -33 L -19 -33 Z", APRON, 2.4)
    body += p("M -26 -34 L 26 -34 Q 34 -16 30 -4 Q 0 2 -30 -4 Q -34 -16 -26 -34 Z", APRON, 2.4)
    body += p("M -27.5 -37 L 27.5 -37 L 27.5 -31 L -27.5 -31 Z", APRON_DK, 2.0)
    body += p("M -10 -24 L 10 -24 L 9 -11 Q 0 -8 -9 -11 Z", APRON_LT, 2.0)
    body += p("M 4 -24 L 6.5 -31", "none", 3.2, "#8A5A1E")
    body += p("M 5.2 -31.5 L 3 -36 L 9 -35 Z", "#C9D3D6", 1.6)
    body += p("M -24 -9 Q 0 -3.5 24 -9", "none", 1.6, APRON_DK)
    return vb, body


def g_apron_s() -> tuple:
    vb = (18, -62, 36, 68)
    body = p("M 30 -46 Q 42 -42 46 -28 Q 49 -14 44 -4 L 31 -6 Q 36 -26 30 -46 Z", APRON, 2.4)
    body += p("M 28 -35 L 47 -37 L 47.5 -31.5 L 29.5 -29.5 Z", APRON_DK, 2.0)
    body += p("M 36 -22 L 45 -23 L 44 -13 L 36 -12 Z", APRON_LT, 1.8)
    return vb, body


def g_apron_b() -> tuple:
    vb = (-34, -66, 68, 40)
    straps = "M -20 -56 L 13 -40 M 20 -56 L -13 -40"
    body = p(straps, "none", 9.0) + p(straps, "none", 5.0, APRON_DK)
    body += p("M -28 -48 Q 0 -43 28 -48 L 28 -42 Q 0 -37 -28 -42 Z", APRON_DK, 2.0)
    body += p("M 0 -45 C -6 -54 -16 -52 -14 -44 C -12 -38 -4 -41 0 -45 Z", APRON, 2.0)
    body += p("M 0 -45 C 6 -54 16 -52 14 -44 C 12 -38 4 -41 0 -45 Z", APRON, 2.0)
    ties = "M -2 -43 L -7 -33 M 2 -43 L 7 -33"
    body += p(ties, "none", 6.0) + p(ties, "none", 3.0, APRON_DK)
    body += e(0, -45, 3.6, 3.6, APRON_DK, 2.0)
    return vb, body


def g_can_f() -> tuple:
    vb = (-18, -16, 52, 38)
    handle = "M -8 -1 C -8 -13 8 -13 8 -1"
    body = p(handle, "none", 6.0) + p(handle, "none", 2.8, CAN_DK)
    body += p("M 12 5 L 27 -7 L 30.5 -3.5 L 14 11.5 Z", CAN, 2.2)
    body += e(29.5, -6, 4.2, 5.4, CAN_DK, 2.0, rot=45)
    body += p("M -12 -2 L 12 -2 L 14 17 Q 0 21 -14 17 Z", CAN, 2.6)
    body += p("M -13 5 L 13 5", "none", 2.2, CAN_DK)
    body += p("M -8 1 L -9 13", "none", 2.8, "#A9D0F0")
    return vb, body


def g_can_t() -> tuple:
    vb = (-14, -12, 34, 26)
    body = p("M 6 -2 L 15 -8", "none", 5.4) + p("M 6 -2 L 15 -8", "none", 2.6, CAN)
    body += e(15.5, -8.5, 3, 3, CAN_DK, 1.6)
    body += e(0, 0, 10, 8, CAN, 2.4)
    body += p("M -6 0 Q 0 -6 6 0", "none", 2.4, CAN_DK)
    body += e(-3, -2, 2.4, 1.6, "#A9D0F0", 0)
    return vb, body


# ── fx za potpise ─────────────────────────────────────────────────────────────

def fx_drop() -> tuple:
    vb = (-7, -9, 14, 18)
    body = p("M 0 -7.5 C 4 -2 5.6 1.5 5.6 3.6 C 5.6 7 3 8.4 0 8.4 C -3 8.4 -5.6 7 -5.6 3.6 C -5.6 1.5 -4 -2 0 -7.5 Z",
             "#8CC8F2", 1.8)
    body += p("M -2.4 2 Q -3 4.6 -1.2 6", "none", 1.4, "#FFFFFF")
    return vb, body


def fx_sprout() -> tuple:
    vb = (-15, -34, 30, 36)
    stem = "M 0 0 Q -1.5 -12 0 -22"
    body = p(stem, "none", 5.4) + p(stem, "none", 2.8, "#5E9D6A")
    body += p("M 0 -8 C -8 -13 -13 -8 -12.5 -3.5 C -6.5 -2.5 -2 -5 0 -8 Z", "#8CC084", 1.8)
    body += p("M 0 -13 C 8 -18 13 -13 12.5 -8.5 C 6.5 -7.5 2 -10 0 -13 Z", "#8CC084", 1.8)
    body += flower(0, -25, 4.4, PINK)
    return vb, body


# ── Ukrasi okvira Albuma (UI, uvezene teksture) ───────────────────────────────

def orn_petals() -> tuple:
    vb = (0, 0, 48, 48)
    body = p("M 24 30 Q 26 38 31 44", "none", 2.2, "#7FA86E")
    body += e(31.5, 38.5, 5.5, 2.8, "#A9C98E", 1.4, rot=-35)
    body += flower(24, 22, 7.6, "#F4A6BD", "#FFE08A", 1.6)
    body += flower(9, 12, 4.4, "#C9B3E8", "#FFF3B0", 1.3)
    body += flower(40, 10, 3.6, "#FFD1A6", "#FFF3B0", 1.2)
    return vb, body


def orn_stars() -> tuple:
    vb = (0, 0, 48, 48)
    dots = [(12, 12, 3.4), (32, 8, 2.2), (38, 26, 3.8), (20, 32, 2.6), (8, 38, 1.8), (30, 42, 2.0)]
    body = ""
    for x, y, r in dots:
        body += e(x, y, r * 2.2, r * 2.2, "#FFF0A8", 0, extra=' fill-opacity="0.22"')
        body += e(x, y, r, r, "#FFF3C4", 1.2, stroke="#1B2650")
    return vb, body


# ── Rig: gdje se dodaci kače ──────────────────────────────────────────────────

def spr(rel: str, vb: tuple) -> dict:
    return {"file": RES + rel, "offset": [vb[0], vb[1]], "size": [vb[2], vb[3]]}


def node(nid: str, parent: str, pos, rot, scale, z, sprite: dict, overlay: bool = False, skin: str = "") -> dict:
    n = {"id": nid, "parent": parent, "pos": list(pos), "rot_deg": rot, "scale": list(scale), "z": z}
    if skin:
        n["skin"] = skin
    if overlay:
        n["overlay"] = nid
    n["sprite"] = sprite
    return n


def build_art() -> dict:
    """Piše SVG-ove; vraća {ime: (rel putanja, viewBox)}."""
    parts = {
        "ov_scarf": ("overlays/ov_scarf.svg", ov_scarf),
        "ov_scarf_s": ("overlays/ov_scarf_s.svg", ov_scarf_s),
        "ov_scarf_b": ("overlays/ov_scarf_b.svg", ov_scarf_b),
        "ov_scarf_t": ("overlays/ov_scarf_t.svg", ov_scarf_t),
        "ov_snowtail": ("overlays/ov_snowtail.svg", ov_snowtail),
        "ov_firefly": ("overlays/ov_firefly.svg", ov_firefly),
        "ov_lantern_tail": ("overlays/ov_lantern_tail.svg", ov_lantern_tail),
        "ov_maple": ("overlays/ov_maple.svg", ov_maple),
        "ov_acorn_tail": ("overlays/ov_acorn_tail.svg", ov_acorn_tail),
        "ov_bee": ("overlays/ov_bee.svg", ov_bee),
        "ov_stripe_tail": ("overlays/ov_stripe_tail.svg", ov_stripe_tail),
        "g_hat_f": ("parts_gardener/g_hat_f.svg", g_hat_f),
        "g_hat_s": ("parts_gardener/g_hat_s.svg", g_hat_s),
        "g_hat_t": ("parts_gardener/g_hat_t.svg", g_hat_t),
        "g_apron_f": ("parts_gardener/g_apron_f.svg", g_apron_f),
        "g_apron_s": ("parts_gardener/g_apron_s.svg", g_apron_s),
        "g_apron_b": ("parts_gardener/g_apron_b.svg", g_apron_b),
        "g_can_f": ("parts_gardener/g_can_f.svg", g_can_f),
        "g_can_t": ("parts_gardener/g_can_t.svg", g_can_t),
        "drop": ("fx/drop.svg", fx_drop),
        "sprout": ("fx/sprout.svg", fx_sprout),
    }
    out = {}
    classic = {v.upper() for v in CLASSIC.values()}
    for name, (rel, fn) in parts.items():
        vb, body = fn()
        text = svg(vb, body)
        used = {h.upper() for h in re.findall(r"#[0-9A-Fa-f]{6}", text)}
        bad = used & classic
        if bad:
            sys.exit(f"{rel}: uses classic fur colors {sorted(bad)} (recolor would change them)")
        path = PIP / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        out[name] = (rel, vb)
    album = GAME / "assets" / "ui" / "album"
    album.mkdir(parents=True, exist_ok=True)
    for name, fn in (("orn_petals", orn_petals), ("orn_stars", orn_stars)):
        vb, body = fn()
        (album / f"{name}.svg").write_text(svg(vb, body), encoding="utf-8")
    return out


def overlay_nodes(art: dict) -> dict:
    """Pogled → lista čvorova dodataka (dio overlay, svi skinovi ih imaju, vidljivi samo u svom)."""
    a = lambda k: spr(art[k][0], art[k][1])  # noqa: E731
    v = {view: [] for view in VIEWS}
    # Frost — šal (body, z 7 kao kragna Sir Pipa) i pahuljica na repu.
    v["front"].append(node("ov_scarf", "body", (0, -58), 0, (1, 1), 7, a("ov_scarf"), True))
    v["three_q"].append(node("ov_scarf", "body", (6, -57), 0, (0.88, 1), 7, a("ov_scarf"), True))
    v["side"].append(node("ov_scarf", "body", (16, -54), 0, (1, 1), 7, a("ov_scarf_s"), True))
    v["back"].append(node("ov_scarf", "body", (0, -58), 0, (1, 1), 7, a("ov_scarf_b"), True))
    v["top"].append(node("ov_scarf", "body", (0, -16), 0, (1, 1), 1, a("ov_scarf_t"), True))
    # three_q / side: rep je iza tijela — pahuljica ide s njim (skrivena), ne viri u zraku.
    for view, pos, sc in (("three_q", (0, 0), 0.9), ("side", (0, 0), 0.9), ("back", (5, -5), 1.0), ("top", (4, -4), 0.9)):
        v[view].append(node("ov_snowtail", "tail", pos, 0, (sc, sc), 2, a("ov_snowtail"), True))
    # Lantern — svitac na vrhu lijevog uha, rep lampion.
    for view in VIEWS:
        v[view].append(node("ov_firefly", "ear_L", (2, -66), 0, (1, 1), 3, a("ov_firefly"), True))
    for view, sc in (("three_q", 0.85), ("side", 0.85), ("back", 1.0), ("top", 1.0)):
        v[view].append(node("ov_lantern_tail", "tail", (0, 0), 0, (sc, sc), 1, a("ov_lantern_tail"), True))
    # Acorn — javorov list na glavi, rep žir.
    v["front"].append(node("ov_maple", "head", (0, -86), 0, (1, 1), 3, a("ov_maple"), True))
    v["three_q"].append(node("ov_maple", "head", (-3, -86), -4, (0.96, 1), 3, a("ov_maple"), True))
    v["side"].append(node("ov_maple", "head", (10, -86), 10, (0.8, 1), 3, a("ov_maple"), True))
    v["back"].append(node("ov_maple", "head", (0, -86), 0, (-1, 1), 3, a("ov_maple"), True))
    v["top"].append(node("ov_maple", "head", (0, -12), 0, (0.75, 1.1), 4, a("ov_maple"), True))
    for view, pos, sc in (("three_q", (0, 0), 0.9), ("side", (-2, 0), 0.9), ("back", (0, 0), 1.0), ("top", (0, 0), 1.0)):
        v[view].append(node("ov_acorn_tail", "tail", pos, 0, (sc, sc), 1, a("ov_acorn_tail"), True))
    # Honey — pčelica na lijevom uhu, prugasti rep.
    for view in VIEWS:
        v[view].append(node("ov_bee", "ear_L", (8, -38), 14, (1, 1), 3, a("ov_bee"), True))
    for view in ("three_q", "side", "back", "top"):
        v[view].append(node("ov_stripe_tail", "tail", (0, 0), 0, (1, 1), 1, a("ov_stripe_tail"), True))
    return v


def gardener_nodes(art: dict) -> dict:
    a = lambda k: spr(art[k][0], art[k][1])  # noqa: E731
    g = "gardener"
    v = {view: [] for view in VIEWS}
    v["front"] += [
        node("g_apron", "body", (0, 0), 0, (1, 1), 7, a("g_apron_f"), skin=g),
        node("g_can", "arm_R", (-8, 14), 0, (-1, 1), -1, a("g_can_f"), skin=g),
        node("g_hat", "head", (0, -86), 0, (1, 1), 3, a("g_hat_f"), skin=g),
    ]
    v["three_q"] += [
        node("g_apron", "body", (5, 0), 0, (0.9, 1), 7, a("g_apron_f"), skin=g),
        node("g_can", "arm_R", (-6, 14), 0, (-1.05, 1), -1, a("g_can_f"), skin=g),
        node("g_hat", "head", (-2, -86), -3, (0.96, 1), 3, a("g_hat_f"), skin=g),
    ]
    v["side"] += [
        node("g_apron", "body", (0, 0), 0, (1, 1), 7, a("g_apron_s"), skin=g),
        node("g_can", "arm_R", (4, 2), 0, (1, 1), -1, a("g_can_f"), skin=g),
        node("g_hat", "head", (6, -86), 6, (1, 1), 3, a("g_hat_s"), skin=g),
    ]
    v["back"] += [
        node("g_apron", "body", (0, 0), 0, (1, 1), 7, a("g_apron_b"), skin=g),
        node("g_hat", "head", (0, -86), 0, (-1, 1), 3, a("g_hat_f"), skin=g),
    ]
    v["top"] += [
        node("g_can", "arm_R", (3, 5), 0, (1, 1), 4, a("g_can_t"), skin=g),
        node("g_hat", "head", (0, -9), 0, (1, 1), 4, a("g_hat_t"), skin=g),
    ]
    return v


NEW_IDS = {"ov_scarf", "ov_snowtail", "ov_firefly", "ov_lantern_tail", "ov_maple", "ov_acorn_tail", "ov_bee",
           "ov_stripe_tail", "g_apron", "g_can", "g_hat"}
NEW_FX = {"drop", "sprout", "bee"}


def update_rig(art: dict) -> dict:
    path = GAME / "data" / "pip" / "rig.json"
    rig = json.loads(path.read_text(encoding="utf-8"))
    ov = overlay_nodes(art)
    gn = gardener_nodes(art)
    for view in VIEWS:
        nodes = [n for n in rig["views"][view]["nodes"] if n["id"] not in NEW_IDS]
        rig["views"][view]["nodes"] = nodes + ov[view] + gn[view]
    fx = {k: v for k, v in rig["fx_frames"].items() if k not in NEW_FX}
    fx["drop"] = dict(spr(art["drop"][0], art["drop"][1]), skin="gardener")
    fx["sprout"] = dict(spr(art["sprout"][0], art["sprout"][1]), skin="gardener")
    fx["bee"] = dict(spr(art["ov_bee"][0], art["ov_bee"][1]), skin="honey")
    rig["fx_frames"] = fx
    path.write_text(json.dumps(rig, indent=1), encoding="utf-8")
    return rig


# ── Skinovi ───────────────────────────────────────────────────────────────────

SKINS = [
    {
        "key": "frost", "cosmetic_id": "pip_frost", "title": "Frost Pip",
        "tokens": {"fur": "#8AB2DE", "fur_sh": "#6890C2", "fur_lt": "#F2F8FF", "ear_in": "#FFD0DA",
                   "cheek": "#FF9FAE", "nose": "#E27A92", "iris": "#2F5687"},
        "overlays": ["ov_scarf", "ov_snowtail"],
        "detail": "Frost-blue coat, knitted cream scarf with berry stripes and a snowflake on the tail. "
                  "Signature: shivers, breathes out a frosty puff.",
    },
    {
        "key": "lantern", "cosmetic_id": "pip_lantern", "title": "Lantern Pip",
        "tokens": {"fur": "#E9A46C", "fur_sh": "#C97F4C", "fur_lt": "#FCE3C6", "ear_in": "#FFC2B0",
                   "cheek": "#FF8F6E", "nose": "#D9667A", "iris": "#5B3F6E"},
        "overlays": ["ov_firefly", "ov_lantern_tail"],
        "detail": "Dusky apricot coat, a firefly on the left ear tip and a paper-lantern tail. "
                  "Signature: the firefly circles Pip's head and lands on the nose.",
    },
    {
        "key": "acorn", "cosmetic_id": "pip_acorn", "title": "Acorn Pip",
        "tokens": {"fur": "#C08A5B", "fur_sh": "#9C6A40", "fur_lt": "#F2DCC0", "ear_in": "#F7C4B0",
                   "cheek": "#F2A07A", "nose": "#C9687A", "iris": "#4A3220"},
        "overlays": ["ov_maple", "ov_acorn_tail"],
        "detail": "Chestnut coat, a maple leaf worn as a hat and an acorn tail. "
                  "Signature: a leaf zigzags down and Pip catches it.",
    },
    {
        "key": "honey", "cosmetic_id": "pip_honey", "title": "Honey Pip",
        "tokens": {"fur": "#E0A83A", "fur_sh": "#BF8424", "fur_lt": "#FFEFC2", "ear_in": "#FFC9B8",
                   "cheek": "#FF9E6B", "nose": "#E07A72", "iris": "#5A3A12"},
        "overlays": ["ov_bee", "ov_stripe_tail"],
        "detail": "Honey-amber coat, a little bee resting on the left ear and a striped tail. "
                  "Signature: the bee circles, Pip buzzes along with two hops.",
    },
    {
        "key": "gardener", "cosmetic_id": "pip_gardener", "title": "Gardener Pip",
        "tokens": {"fur": "#B5ADA3", "fur_sh": "#958C82", "fur_lt": "#EAE5DE", "ear_in": "#FFC9CF",
                   "cheek": "#FFA98F", "nose": "#E57F92", "iris": "#4E5A3A"},
        "overlays": [],
        "detail": "Warm grey coat with its own parts: straw hat with a pink flower, sage apron with a pocket "
                  "and a blue watering can. Signature: waters the ground and a flower sprouts.",
    },
]


def _attach_for(rig: dict, ov_id: str) -> dict:
    out = {}
    for view in VIEWS:
        hit = next((n for n in rig["views"][view]["nodes"] if n["id"] == ov_id), None)
        out[view] = None if hit is None else {
            "parent": hit["parent"], "pos": hit["pos"], "z": hit["z"], "scale": hit["scale"],
            "file": hit["sprite"]["file"],
        }
    return out


def update_skins(rig: dict, art: dict) -> None:
    path = GAME / "data" / "pip" / "skins.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    keys = {s["key"] for s in SKINS}
    skins = [s for s in data["skins"] if s["key"] not in keys]
    for s in skins:
        # Izvor cijene je cosmetics.json (dizajn § 8.2): stara 250 / 200 je zbunjivala.
        s.pop("coin_cost", None)
    for spec in SKINS:
        tokens = spec["tokens"]
        entry = {
            "key": spec["key"],
            "cosmetic_id": spec["cosmetic_id"],
            "title": spec["title"],
            "tokens": {t: tokens[t] for t in TOKEN_NAMES},
            "recolor": {CLASSIC[t]: tokens[t] for t in TOKEN_NAMES},
            "overlays": [],
            "showcase_anim": "pose_" + spec["key"],
            "signature_anim": "sig_" + spec["key"],
            "hud": f"res://assets/pip/hud/pip_hud_{spec['key']}.svg",
            "detail": spec["detail"],
        }
        for ov_id in spec["overlays"]:
            rel, vb = art[ov_id]
            entry["overlays"].append({"id": ov_id, "file": spr(rel, vb), "attach": _attach_for(rig, ov_id)})
        skins.append(entry)
    data["skins"] = skins
    data["rule"] = ("new skin = one entry: tokens (7 hex) + overlays[] (+ optional showcase / signature anim ids). "
                    "Parts are drawn in classic hexes; recolor = UiPip.recolor_svg(part, classic\u2192skin). "
                    "Prices live in data/cosmetics/cosmetics.json only.")
    path.write_text(json.dumps(data, indent=1, ensure_ascii=False), encoding="utf-8")


# ── HUD glave (front pogled u mirovanju, isti kadar kao pip_hud_classic.svg) ──

def _mat(pos, rot, scale):
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    sx, sy = scale
    return (c * sx, s * sx, -s * sy, c * sy, pos[0], pos[1])


def _mul(m1, m2):
    a1, b1, c1, d1, e1, f1 = m1
    a2, b2, c2, d2, e2, f2 = m2
    return (a1 * a2 + c1 * b2, b1 * a2 + d1 * b2, a1 * c2 + c1 * d2, b1 * c2 + d1 * d2,
            a1 * e2 + c1 * f2 + e1, b1 * e2 + d1 * f2 + f1)


def world(rig: dict, view: str, nid: str):
    by = {n["id"]: n for n in rig["views"][view]["nodes"]}
    ox, oy = rig["views"][view]["origin"]
    chain = []
    cur = nid
    while cur:
        chain.insert(0, by[cur])
        cur = by[cur].get("parent")
    m = (1, 0, 0, 1, ox, oy)
    for n in chain:
        m = _mul(m, _mat(n["pos"], n["rot_deg"], n["scale"]))
    return m


def _group(m, inner: str) -> str:
    return f'<g transform="matrix({" ".join(fmt(round(x, 3)) for x in m)})">{inner}</g>'


def _inner(rel: str) -> str:
    text = (PIP / rel).read_text(encoding="utf-8")
    return re.sub(r"^<svg[^>]*>|</svg>$", "", text)


HUD_SPOT = {"ov_firefly": (82, 66, 1.3), "ov_bee": (84, 68, 1.2)}


def build_huds(rig: dict) -> None:
    classic = (PIP / "hud" / "pip_hud_classic.svg").read_text(encoding="utf-8")
    classic = re.sub(r"<metadata>.*?</metadata>", "", classic, flags=re.S)
    classic = classic.replace(' xmlns:c2pa="http://c2pa.org/manifest"', "")
    by_front = {n["id"]: n for n in rig["views"]["front"]["nodes"]}
    arm_l = world(rig, "front", "arm_L")
    paw_mark = '<g transform="matrix(1 0 0 1 %s %s)">' % (fmt(arm_l[4]), fmt(arm_l[5]))
    for spec in SKINS:
        text = classic
        for t in TOKEN_NAMES:
            for hx in (CLASSIC[t], CLASSIC[t].lower()):
                text = text.replace(hx, spec["tokens"][t])
        below_paws = ""
        top = ""
        ids = list(spec["overlays"]) if spec["key"] != "gardener" else ["g_apron", "g_can", "g_hat"]
        for nid in ids:
            n = by_front.get(nid)
            if n is None:
                continue
            m = world(rig, "front", nid)
            if nid in HUD_SPOT:
                # Vrh uha je iznad kadra glave (y < 40): svitac / pčela sjednu uz korijen uha.
                x, y, k = HUD_SPOT[nid]
                m = (k, 0, 0, k, x, y)
            g = _group(m, _inner(n["sprite"]["file"].replace(RES, "")))
            if nid in ("g_apron", "g_can", "ov_scarf"):
                below_paws += g
            else:
                top += g
        if below_paws:
            if paw_mark not in text:
                sys.exit("pip_hud_classic.svg: paw group not found (rig changed?)")
            text = text.replace(paw_mark, below_paws + paw_mark, 1)
        text = text.replace("</svg>", top + "</svg>")
        (PIP / "hud" / f"pip_hud_{spec['key']}.svg").write_text(text, encoding="utf-8")


# ── Animacije: poza u Shopu i potpis (three_q, ≤ 1,5 s) ───────────────────────

def tr(node_id: str, prop: str, keys: list) -> dict:
    return {"node": node_id, "prop": prop, "keys": keys}


def face(times_frames: list) -> list:
    """[(t, eye_L, eye_R, brow_L, brow_R, mouth)] → 5 traka izraza."""
    names = ["eye_L", "eye_R", "brow_L", "brow_R", "mouth"]
    return [tr(n, "frame", [[t, row[i + 1]] for row in times_frames for t in [row[0]]]) for i, n in enumerate(names)]


def fx(node_id: str, frame: str, t_on: float, t_off: float, pos: list, extra: list | None = None) -> list:
    out = [tr(node_id, "visible", [[0, 0], [t_on, 1], [t_off, 0]]), tr(node_id, "frame", [[0, frame]]),
           tr(node_id, "position", pos)]
    return out + (extra or [])


def circle_path(t0: float, t1: float, cx: float, cy: float, rx: float, ry: float, a0: float, turns: float,
                steps: int = 10) -> list:
    out = []
    for i in range(steps + 1):
        k = i / steps
        a = math.radians(a0 + 360 * turns * k)
        out.append([round(t0 + (t1 - t0) * k, 3), round(cx + math.cos(a) * rx, 2), round(cy + math.sin(a) * ry, 2), 1])
    return out


def anim(aid: str, length: float, desc: str, tracks: list, pose: bool = False) -> dict:
    return {
        "id": aid, "length": length, "loop": False, "layer": "base", "view": "three_q", "context": "shop",
        "desc": desc, "speed_bind": None, "hold_last": pose, "tracks": tracks, "events": [],
        "reduce_motion": {"type": "end"} if pose else {"type": "expr", "fx": False},
    }


def poses() -> list:
    return [
        anim("pose_frost", 0.01, "Showcase Frost: hugs itself in the scarf, cosy smile.", [
            tr("arm_L", "position", [[0, 12, -4]]), tr("arm_L", "rotation_degrees", [[0, -40]]),
            tr("arm_R", "position", [[0, -12, -4]]), tr("arm_R", "rotation_degrees", [[0, 40]]),
            tr("head", "rotation_degrees", [[0, -6]]), tr("body", "scale", [[0, 0.98, 1.02]]),
        ] + face([(0, "happy", "happy", "none", "none", "smile")]), True),
        anim("pose_lantern", 0.01, "Showcase Lantern: looks up at the firefly on its ear, paw raised.", [
            tr("head", "rotation_degrees", [[0, -8]]), tr("arm_R", "position", [[0, 2, -14]]),
            tr("arm_R", "rotation_degrees", [[0, -30]]), tr("eye_L", "position", [[0, -2, -3]]),
            tr("eye_R", "position", [[0, -2, -3]]), tr("ear_L", "rotation_degrees", [[0, 4]]),
            # Prekinut potpis (svitac je tada fx_a) ne smije ostaviti uho bez svica.
            tr("ov_firefly", "visible", [[0, 1]]), tr("fx_a", "visible", [[0, 0]]),
        ] + face([(0, "spark", "spark", "up", "up", "smile")]), True),
        anim("pose_acorn", 0.01, "Showcase Acorn: paws on hips, leaf hat at a proud angle.", [
            tr("arm_L", "position", [[0, -4, 6]]), tr("arm_L", "rotation_degrees", [[0, 30]]),
            tr("arm_R", "position", [[0, 4, 6]]), tr("arm_R", "rotation_degrees", [[0, -30]]),
            tr("head", "rotation_degrees", [[0, 6]]), tr("body", "scale", [[0, 1.02, 0.99]]),
        ] + face([(0, "happy", "happy", "up", "up", "grin")]), True),
        anim("pose_honey", 0.01, "Showcase Honey: playful wink, head tilted toward the bee.", [
            tr("head", "rotation_degrees", [[0, 8]]), tr("arm_L", "position", [[0, 6, -6]]),
            tr("arm_L", "rotation_degrees", [[0, -24]]), tr("ear_L", "rotation_degrees", [[0, -6]]),
            tr("ov_bee", "visible", [[0, 1]]), tr("fx_a", "visible", [[0, 0]]),
        ] + face([(0, "happy", "open", "none", "up", "blep")]), True),
        anim("pose_gardener", 0.01, "Showcase Gardener: holds the watering can out, proud.", [
            tr("arm_R", "position", [[0, -2, -8]]), tr("arm_R", "rotation_degrees", [[0, -10]]),
            tr("g_can", "rotation_degrees", [[0, -8]]), tr("head", "rotation_degrees", [[0, -6]]),
            tr("body", "scale", [[0, 1.01, 1.0]]),
        ] + face([(0, "happy", "happy", "up", "up", "smile")]), True),
    ]


def sig_frost() -> dict:
    shiver = []
    t = 0.05
    k = 0
    while t < 0.62:
        shiver.append([round(t, 2), 1.03 if k % 2 == 0 else 0.97, 0.98 if k % 2 == 0 else 1.02, 1])
        t += 0.05
        k += 1
    jitter = [[0, 0, 0]] + [[round(0.05 + i * 0.05, 2), (2 if i % 2 == 0 else -2), 0, 1] for i in range(12)] + [[0.66, 0, 0]]
    tracks = [
        tr("body", "scale", [[0, 1, 1]] + shiver + [[0.66, 1, 1], [0.8, 0.95, 1.07, 0.5], [0.95, 1.04, 0.97], [1.15, 1, 1]]),
        tr("pip", "position", jitter),
        tr("ear_L", "rotation_degrees", [[0, 0], [0.1, -6], [0.2, 4], [0.3, -6], [0.4, 4], [0.5, -4], [0.66, 0], [0.8, 6], [1.0, 0]]),
        tr("ear_R", "rotation_degrees", [[0, 0], [0.12, 6], [0.22, -4], [0.32, 6], [0.42, -4], [0.52, 4], [0.66, 0], [0.8, -6], [1.0, 0]]),
        tr("head", "position", [[0, 0, 0], [0.7, 0, 0], [0.82, 0, -4, 0.5], [1.0, 0, 0]]),
        tr("arm_L", "position", [[0, 0, 0], [0.08, 10, -4], [0.66, 10, -4], [0.9, 0, 0]]),
        tr("arm_R", "position", [[0, 0, 0], [0.08, -10, -4], [0.66, -10, -4], [0.9, 0, 0]]),
    ]
    tracks += fx("fx_a", "cloud", 0.86, 1.45, [[0.86, 30, -104, 0.5], [1.4, 66, -126]],
                 [tr("fx_a", "scale", [[0.86, 0.2, 0.2, 0.5], [1.05, 0.5, 0.5], [1.4, 0.62, 0.62]]),
                  tr("fx_a", "modulate:a", [[0.86, 1], [1.15, 1], [1.42, 0]])])
    tracks += fx("fx_b", "snowflake", 0.1, 1.2, [[0.1, -40, -210, 1], [1.15, -52, -96]],
                 [tr("fx_b", "rotation_degrees", [[0.1, 0], [1.15, 140]]), tr("fx_b", "modulate:a", [[0.1, 1], [0.95, 1], [1.18, 0]])])
    tracks += fx("fx_c", "snowflake", 0.3, 1.45, [[0.3, 46, -230, 1], [1.4, 60, -120]],
                 [tr("fx_c", "rotation_degrees", [[0.3, 0], [1.4, -120]]), tr("fx_c", "scale", [[0.3, 0.8, 0.8]]),
                  tr("fx_c", "modulate:a", [[0.3, 1], [1.2, 1], [1.43, 0]])])
    tracks += face([(0, "squint", "squint_r", "worried", "worried", "wobble"), (0.7, "blink", "blink", "none", "none", "o"),
                    (0.86, "half", "half", "none", "none", "o"), (1.2, "happy", "happy", "up", "up", "smile")])
    return anim("sig_frost", 1.5, "Signature Frost (tap, 1.5 s): shivers in the scarf, breathes out a frosty puff; two snowflakes drift by.", tracks)


def sig_lantern() -> dict:
    orbit = circle_path(0.12, 0.9, 6, -150, 74, 44, -110, 1.0, 12)
    land = [[1.0, 26, -112, 0.5], [1.12, 26, -110], [1.22, 26, -112, 2], [1.44, -40, -214]]
    tracks = [tr("ov_firefly", "visible", [[0, 1], [0.1, 0], [1.44, 1]])]
    tracks += fx("fx_a", "firefly", 0.1, 1.44, [[0.1, -42, -214, 1]] + orbit + land,
                 [tr("fx_a", "scale", [[0.1, 1.1, 1.1], [1.0, 1.1, 1.1]])])
    tracks += [
        tr("eye_L", "position", [[0, 0, 0], [0.2, -3, -3], [0.4, -3, 1], [0.6, 2, 2], [0.8, 3, -3], [1.0, 2, 2], [1.3, 0, 0]]),
        tr("eye_R", "position", [[0, 0, 0], [0.2, -3, -3], [0.4, -3, 1], [0.6, 2, 2], [0.8, 3, -3], [1.0, -2, 2], [1.3, 0, 0]]),
        tr("head", "position", [[0, 0, 0], [1.02, 0, 0], [1.1, 0, -5, 0.5], [1.24, 0, 0]]),
        tr("head", "rotation_degrees", [[0, 0], [0.3, -6], [0.6, 4], [0.9, -2], [1.2, 0]]),
        tr("body", "scale", [[0, 1, 1], [1.0, 1, 1], [1.08, 1.06, 0.94], [1.2, 1, 1]]),
    ]
    tracks += face([(0, "open", "open", "up", "flat", "o"), (1.02, "open", "open", "up", "up", "o"),
                    (1.1, "happy", "happy", "up", "up", "grin"), (1.4, "happy", "happy", "none", "none", "smile")])
    return anim("sig_lantern", 1.5, "Signature Lantern (tap, 1.5 s): the firefly leaves the ear, circles Pip's head and lands on the nose (boop), then flies home.", tracks)


def sig_acorn() -> dict:
    fall = [[0, 34, -262, 1], [0.15, 50, -244, 1], [0.3, 34, -224, 1], [0.45, 4, -204, 1], [0.6, -6, -186, 1],
            [0.72, 8, -168, 1], [0.82, 12, -152, 0.5], [1.0, 10, -126], [1.2, 12, -104], [1.5, 12, -104]]
    tracks = fx("fx_a", "leaf", 0.0, 1.5, fall,
                [tr("fx_a", "rotation_degrees", [[0, 40], [0.3, -30], [0.6, 24], [0.82, 10], [1.2, -12]]),
                 tr("fx_a", "modulate:a", [[0, 1], [1.3, 1], [1.48, 0]])])
    tracks += [
        tr("eye_L", "position", [[0, 0, 0], [0.2, 0, -4], [0.8, 0, -4], [0.95, 0, 0]]),
        tr("eye_R", "position", [[0, 0, 0], [0.2, 0, -4], [0.8, 0, -4], [0.95, 0, 0]]),
        tr("head", "rotation_degrees", [[0, 0], [0.3, -6], [0.8, -4], [1.0, 2], [1.3, 0]]),
        tr("arm_L", "position", [[0, 0, 0], [0.5, 0, 0], [0.72, 8, -46, 0.5], [0.86, 6, -40], [1.2, 10, -10], [1.45, 0, 0]]),
        tr("arm_R", "position", [[0, 0, 0], [0.5, 0, 0], [0.72, -12, -44, 0.5], [0.86, -10, -38], [1.2, -14, -8], [1.45, 0, 0]]),
        tr("pip", "position", [[0, 0, 0], [0.7, 0, 0], [0.8, 0, -16, 0.5], [0.95, 0, 0]]),
        tr("body", "scale", [[0, 1, 1], [0.66, 1.06, 0.94], [0.78, 0.95, 1.06], [0.95, 1.08, 0.92], [1.08, 1, 1]]),
    ]
    tracks += face([(0, "open", "open", "up", "flat", "o"), (0.6, "wide", "wide", "up", "up", "o"),
                    (0.86, "happy", "happy", "up", "up", "grin"), (1.3, "happy", "happy", "none", "none", "smile")])
    return anim("sig_acorn", 1.5, "Signature Acorn (tap, 1.5 s): a leaf zigzags down, Pip hops and catches it, hugs it to the chest.", tracks)


def sig_honey() -> dict:
    orbit = circle_path(0.12, 0.95, 4, -150, 78, 40, -100, 1.25, 14)
    home = [[1.15, -20, -196, 2], [1.3, -31, -196]]
    tracks = [tr("ov_bee", "visible", [[0, 1], [0.1, 0], [1.3, 1]])]
    tracks += fx("fx_a", "bee", 0.1, 1.3, [[0.1, -31, -196, 1]] + orbit + home,
                 [tr("fx_a", "rotation_degrees", [[0.1, 0], [0.4, 18], [0.7, -14], [0.95, 10], [1.3, 14]])])
    tracks += [
        tr("pip", "position", [[0, 0, 0], [0.18, 0, 0, 0.5], [0.34, 0, -26, 2], [0.5, 0, 0], [0.56, 0, 0, 0.5],
                               [0.72, 0, -26, 2], [0.88, 0, 0]]),
        tr("body", "scale", [[0, 1, 1], [0.14, 1.08, 0.92], [0.2, 0.94, 1.08], [0.5, 1.1, 0.9], [0.58, 0.94, 1.08],
                             [0.88, 1.1, 0.9], [1.0, 1, 1]]),
        tr("ear_L", "rotation_degrees", [[0, 0], [0.3, -10], [0.5, 6], [0.7, -10], [0.88, 6], [1.0, 0]]),
        tr("ear_R", "rotation_degrees", [[0, 0], [0.3, 10], [0.5, -6], [0.7, 10], [0.88, -6], [1.0, 0]]),
        tr("eye_L", "position", [[0, 0, 0], [0.3, -3, -2], [0.55, 3, -1], [0.8, -2, -3], [1.0, 0, 0]]),
        tr("eye_R", "position", [[0, 0, 0], [0.3, -3, -2], [0.55, 3, -1], [0.8, -2, -3], [1.0, 0, 0]]),
    ]
    tracks += face([(0, "spark", "spark", "up", "up", "o"), (0.3, "happy", "happy", "up", "up", "wobble"),
                    (0.95, "happy", "happy", "up", "up", "grin"), (1.3, "happy", "happy", "none", "none", "smile")])
    return anim("sig_honey", 1.5, "Signature Honey (tap, 1.5 s): the bee circles Pip's head, Pip buzzes along with two hops; the bee settles back on the ear.", tracks)


def sig_gardener() -> dict:
    tracks = [
        tr("arm_R", "position", [[0, 0, 0], [0.2, 4, -10, 0.5], [1.0, 4, -10], [1.25, 0, 0]]),
        tr("g_can", "rotation_degrees", [[0, 0], [0.25, -38, 0.5], [0.95, -38], [1.15, 0]]),
        tr("head", "rotation_degrees", [[0, 0], [0.2, 8], [1.0, 8], [1.2, -4], [1.4, 0]]),
        tr("eye_L", "position", [[0, 0, 0], [0.2, 3, 3], [1.0, 3, 3], [1.2, 0, 0]]),
        tr("eye_R", "position", [[0, 0, 0], [0.2, 3, 3], [1.0, 3, 3], [1.2, 0, 0]]),
        tr("pip", "position", [[0, 0, 0], [1.05, 0, 0], [1.18, 0, -18, 0.5], [1.32, 0, 0]]),
        tr("body", "scale", [[0, 1, 1], [1.02, 1.06, 0.94], [1.12, 0.95, 1.06], [1.32, 1.08, 0.92], [1.45, 1, 1]]),
    ]
    for node_id, t0 in (("fx_a", 0.32), ("fx_b", 0.46), ("fx_c", 0.6)):
        tracks += fx(node_id, "drop", t0, t0 + 0.34, [[t0, 60, -26, 2], [t0 + 0.3, 66, -2]],
                     [tr(node_id, "modulate:a", [[t0, 1], [t0 + 0.24, 1], [t0 + 0.32, 0]])])
    tracks += fx("fx_d", "sprout", 0.7, 1.5, [[0.7, 74, 2]],
                 [tr("fx_d", "scale", [[0.7, 0.1, 0.1, 0.5], [0.92, 1.15, 1.15], [1.04, 1, 1]]),
                  tr("fx_d", "modulate:a", [[0.7, 1], [1.3, 1], [1.48, 0]])])
    tracks += face([(0, "open", "open", "up", "flat", "w"), (0.3, "happy", "happy", "none", "none", "smile"),
                    (0.92, "spark", "spark", "up", "up", "o"), (1.1, "happy", "happy", "up", "up", "grin"),
                    (1.45, "happy", "happy", "none", "none", "smile")])
    return anim("sig_gardener", 1.5, "Signature Gardener (tap, 1.5 s): tilts the watering can, three drops fall and a flower sprouts; Pip hops with joy.", tracks)


def update_anims() -> None:
    path = GAME / "data" / "pip" / "animations.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    new = poses() + [sig_frost(), sig_lantern(), sig_acorn(), sig_honey(), sig_gardener()]
    ids = {a["id"] for a in new}
    lst = [a for a in data["list"] if a["id"] not in ids]
    data["list"] = lst + new
    path.write_text(json.dumps(data, separators=(",", ":"), ensure_ascii=False), encoding="utf-8")


def main() -> None:
    art = build_art()
    rig = update_rig(art)
    update_skins(rig, art)
    build_huds(rig)
    update_anims()
    print(f"[cosmetics-2] {len(art)} SVG + 2 ukrasa + {len(SKINS)} HUD, rig / skins / animations zapisani")


if __name__ == "__main__":
    main()
