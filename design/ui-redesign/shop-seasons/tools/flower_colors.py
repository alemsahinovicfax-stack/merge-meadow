"""Boje cvijeća po POVRŠINI (ne po broju fill-ova): Edge headless nacrta svih 48 cvjetova (t3) u mrežu,
PIL izbroji piksele po ćeliji. Rezultat: tools/flower_colors.json — build_data.py ga koristi ako postoji.

Pokretanje (iz korijena repoa):  python design/ui-redesign/shop-seasons/tools/flower_colors.py
"""
from __future__ import annotations

import colorsys
import json
import os
import subprocess
import tempfile
from collections import Counter
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
HERE = Path(__file__).resolve().parent
FLOWERS = ROOT / "game/assets/sprites/flowers"
SEASONS = ROOT / "game/data/seasons/seasons.json"
EDGE = Path(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)")) / "Microsoft/Edge/Application/msedge.exe"
CELL = 160
COLS = 8
BG = (1, 255, 1)  # čista zelena pozadina, ne postoji u crtežima


def main() -> None:
    ids = [r["id"] for s in json.loads(SEASONS.read_text(encoding="utf-8"))["seasons"] for r in s["roster"]]
    rows = (len(ids) + COLS - 1) // COLS
    W, H = COLS * CELL, rows * CELL
    cells = "".join(
        f'<img src="{(FLOWERS / (fid + "_t3.svg")).as_uri()}" style="position:absolute;left:{(i % COLS) * CELL}px;top:{(i // COLS) * CELL}px;width:{CELL}px;height:{CELL}px">'
        for i, fid in enumerate(ids)
    )
    html = f'<!DOCTYPE html><html><body style="margin:0;background:rgb{BG};width:{W}px;height:{H}px;position:relative">{cells}</body></html>'
    tmp = Path(tempfile.mkdtemp(prefix="mm_flowers_"))
    page = tmp / "grid.html"
    page.write_text(html, encoding="utf-8")
    shot = tmp / "grid.png"
    subprocess.run([str(EDGE), "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
                    f"--user-data-dir={tmp / 'profile'}", f"--window-size={W},{H}", "--virtual-time-budget=3000",
                    f"--screenshot={shot}", page.as_uri()], check=True, capture_output=True, timeout=120)
    img = Image.open(shot).convert("RGB")
    out = {}
    for i, fid in enumerate(ids):
        x0, y0 = (i % COLS) * CELL, (i // COLS) * CELL
        cnt: Counter = Counter()
        greens: Counter = Counter()
        for y in range(y0, y0 + CELL, 2):
            for x in range(x0, x0 + CELL, 2):
                r, g, b = img.getpixel((x, y))
                if abs(r - BG[0]) < 30 and g > 220 and b < 40:
                    continue
                h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
                if l < 0.32 or l > 0.94 or s < 0.22:  # obrub, sjene, bijeli odsjaj, sivo
                    continue
                q = tuple(min(255, v // 12 * 12 + 6) for v in (r, g, b))  # grubo kvantizovano
                hue = h * 360
                leafy = 70 <= hue <= 150 or (150 < hue <= 200 and s < 0.42)  # peteljke, listovi, tirkizni listovi
                (greens if leafy else cnt)[q] += 1
        pool = cnt if sum(cnt.values()) > 60 else greens
        top = pool.most_common(40)
        main = top[0][0] if top else (255, 184, 140)
        mh, ml, _ = colorsys.rgb_to_hls(*[v / 255 for v in main])
        accent = None
        for c, _n in top[1:]:
            h, l, _s = colorsys.rgb_to_hls(*[v / 255 for v in c])
            if min(abs(h - mh), 1 - abs(h - mh)) > 0.07 or abs(l - ml) > 0.2:
                accent = c
                break
        accent = accent or tuple(int(v * 0.8) for v in main)
        hexs = ["#%02X%02X%02X" % c for c in (main, accent)]
        out[fid] = hexs
        print(f"{fid:20} {hexs}")
    (HERE / "flower_colors.json").write_text(json.dumps(out, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
