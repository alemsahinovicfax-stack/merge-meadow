"""Build 24 #14 (B8): pletena korpa na Pipovim leđima — rezervni art dok ne stigne CD paket.

Dva SVG-a u jedinicama riga (1 jedinica = 1 px na Pipu u runu, box 150 / okvir 150):
  game/assets/run/basket/pip_basket_top.svg    pogled odozgo (run): otvor korpe, dva remena ka ramenima
  game/assets/run/basket/pip_basket_front.svg  pogled spreda (traka): korpa sa strane, iza tijela

Boje: pruće #E2A65A, tkanje #B8783A, otvor #7A4A22, odsjaj #F6D9A4, rub #2D3436 (kao dijelovi Pipa).
Pokretanje: python scripts/art/pip_basket_gen.py  (deterministično; isti izlaz svaki put)
"""
from __future__ import annotations

import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game" / "assets" / "run" / "basket"

INK = "#2D3436"
WICKER = "#E2A65A"
WEAVE = "#B8783A"
HOLE = "#7A4A22"
SHINE = "#F6D9A4"
RIM = "#F0C27E"


def _f(v: float) -> str:
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def _svg(w: int, h: int, x0: int, y0: int, body: list[str]) -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x0} {y0} {w} {h}">'
        + "".join(body)
        + "</svg>\n"
    )


def top() -> str:
    """Korpa odozgo: elipsa pruća, tamni otvor, kosi potezi tkanja po obodu, remeni ispod glave."""
    cx, cy, rx, ry = 0.0, 2.0, 22.0, 19.0
    hx, hy = 14.5, 11.5
    parts: list[str] = []
    straps = "M -13 -9 L -17 -33 M 13 -9 L 17 -33"
    parts.append(f'<path d="{straps}" fill="none" stroke="{INK}" stroke-width="8" stroke-linecap="round"/>')
    parts.append(f'<path d="{straps}" fill="none" stroke="{WEAVE}" stroke-width="4" stroke-linecap="round"/>')
    parts.append(f'<ellipse cx="{_f(cx)}" cy="{_f(cy)}" rx="{_f(rx)}" ry="{_f(ry)}" fill="{WICKER}"/>')
    ticks: list[str] = []
    n = 14
    for i in range(n):
        a = 2.0 * math.pi * i / n
        # od otvora ka vanjskom rubu, malo ukoso (pletenje)
        x1 = cx + (hx + 1.5) * math.cos(a)
        y1 = cy - 1.0 + (hy + 1.5) * math.sin(a)
        x2 = cx + (rx - 2.5) * math.cos(a + 0.18)
        y2 = cy + (ry - 2.5) * math.sin(a + 0.18)
        ticks.append(f"M {_f(x1)} {_f(y1)} L {_f(x2)} {_f(y2)}")
    parts.append(
        f'<path d="{" ".join(ticks)}" fill="none" stroke="{WEAVE}" stroke-width="2.2" stroke-linecap="round"/>'
    )
    parts.append(f'<path d="M -17 -7 A 20 16 0 0 1 3 -15" fill="none" stroke="{SHINE}" stroke-width="3" stroke-linecap="round"/>')
    parts.append(f'<ellipse cx="{_f(cx)}" cy="{_f(cy - 1)}" rx="{_f(hx)}" ry="{_f(hy)}" fill="{HOLE}"/>')
    parts.append(f'<ellipse cx="{_f(cx)}" cy="{_f(cy - 1)}" rx="{_f(hx)}" ry="{_f(hy)}" fill="none" stroke="{INK}" stroke-width="2"/>')
    parts.append(f'<ellipse cx="{_f(cx)}" cy="{_f(cy)}" rx="{_f(rx)}" ry="{_f(ry)}" fill="none" stroke="{INK}" stroke-width="3"/>')
    return _svg(52, 60, -26, -36, parts)


def front() -> str:
    """Korpa sa strane: trapez pruća s trakama tkanja, obod gore s tamnim otvorom, remen ka ramenu."""
    parts: list[str] = []
    strap = "M -17 -13 C -24 -24 -30 -27 -36 -26"
    parts.append(f'<path d="{strap}" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>')
    parts.append(f'<path d="{strap}" fill="none" stroke="{WEAVE}" stroke-width="3.4" stroke-linecap="round"/>')
    body = "M -20 -12 L 20 -12 L 16 13 Q 15 18 10 18 L -10 18 Q -15 18 -16 13 Z"
    parts.append(f'<path d="{body}" fill="{WICKER}"/>')
    bands: list[str] = []
    for y in (-4.0, 4.0, 12.0):
        half = 20.0 - (y + 12.0) * (4.0 / 25.0)
        bands.append(f"M {_f(-half + 1)} {_f(y)} L {_f(half - 1)} {_f(y)}")
    for row, (ya, yb) in enumerate(((-12.0, -4.0), (-4.0, 4.0), (4.0, 12.0), (12.0, 18.0))):
        off = 0.0 if row % 2 == 0 else 4.0
        x = -14.0 + off
        while x <= 14.0:
            bands.append(f"M {_f(x)} {_f(ya + 1.5)} L {_f(x)} {_f(yb - 1.5)}")
            x += 8.0
    parts.append(f'<path d="{" ".join(bands)}" fill="none" stroke="{WEAVE}" stroke-width="2" stroke-linecap="round"/>')
    parts.append(f'<path d="M -15 -6 L -13 12" fill="none" stroke="{SHINE}" stroke-width="3" stroke-linecap="round"/>')
    parts.append(f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>')
    parts.append(f'<ellipse cx="0" cy="-12" rx="21" ry="6" fill="{RIM}" stroke="{INK}" stroke-width="3"/>')
    parts.append(f'<ellipse cx="0" cy="-12.5" rx="15.5" ry="3.4" fill="{HOLE}"/>')
    return _svg(62, 48, -40, -24, parts)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, text in (("pip_basket_top.svg", top()), ("pip_basket_front.svg", front())):
        (OUT / name).write_text(text, encoding="utf-8", newline="\n")
        print("wrote", (OUT / name).relative_to(ROOT))


if __name__ == "__main__":
    main()
