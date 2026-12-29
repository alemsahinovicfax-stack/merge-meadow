"""U5: ThorVG (Godot) vs pretraživač (resvg pregled iz _sheet PNG-a), po jedan uzorak iz svake grupe.

1. .\\scripts\\redesign-bake.ps1 -Manifest design/ui-redesign/bake/_probe/thorvg.json -Out <folder> -NoImport
2. python design/ui-redesign/bake/_probe/thorvg_check.py <folder>/p_thorvg [izlaz.png]

Uzorak je prva sličica _sheet PNG-a grupe (resvg = isti crtač kao Edge za ova pravila SVG-a). Godot ga crta u
istoj veličini; oba se slože na istu pozadinu i porede: PSNR, srednja i najveća razlika, % piksela s razlikom > 24.
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.normpath(os.path.join(HERE, "..", "..", "art"))
SHEET_BG = (0xFB, 0xF6, 0xEE)
OUTLINE = (0xD9, 0xD1, 0xC5)

# tag, sheet, širina sličice, pozadina sličice (None = pozadina sheeta)
SAMPLES = [
    ("season_cards", "season_cards/_sheet_cards.png", 540, None),
    ("skin_stages", "skin_stages/_sheet_stages.png", 240, None),
    ("flower_bg", "flower_bg/_sheet_tiers.png", 200, None),
    ("meadow_tint", "meadow_tint/_sheet_scenes.png", 180, None),
    ("boosters", "boosters/_sheet.png", 340, None),
    ("fx", "fx/_sheet.png", 170, (0xE8, 0xF0, 0xF4)),
    ("ui", "ui/_sheet.png", 210, (0xFB, 0xED, 0xD7)),
    ("journal", "journal/_sheet.png", 190, (0xF4, 0xEF, 0xE6)),
]


def thumb_box(sheet, cell_w, w, h_guess):
    """Prva sličica: x = 20 + (cell_w - w) // 2, y = 90; visina iz okvira #D9D1C5 oko nje."""
    a = np.asarray(sheet.convert("RGB"))
    x0, y0 = 20 + (cell_w - w) // 2, 90
    for h in range(max(1, int(h_guess * 0.9)), int(h_guess * 1.1) + 3):
        y = y0 + h
        if y >= a.shape[0]:
            break
        if tuple(a[y, x0 + w // 2]) == OUTLINE and tuple(a[y, x0 - 1]) == OUTLINE:
            return x0, y0, w, h
    return x0, y0, w, int(round(h_guess))


def main():
    src = sys.argv[1]
    out_png = sys.argv[2] if len(sys.argv) > 2 else os.path.join(src, "_thorvg_check.png")
    rows, lines = [], []
    for tag, sheet_rel, cell_w, bg in SAMPLES:
        mine = Image.open(os.path.join(src, tag + ".png")).convert("RGBA")
        sheet = Image.open(os.path.join(ART, sheet_rel))
        x0, y0, w, h = thumb_box(sheet, cell_w, min(cell_w, mine.width), mine.height)
        ref = sheet.convert("RGB").crop((x0, y0, x0 + w, y0 + h))
        base = Image.new("RGB", mine.size, bg or SHEET_BG)
        base.paste(mine, (0, 0), mine)
        cw, ch = min(ref.width, base.width), min(ref.height, base.height)
        r = np.asarray(ref, dtype=np.float64)[:ch, :cw]
        g = np.asarray(base, dtype=np.float64)[:ch, :cw]
        d = np.abs(r - g)
        mse = float((d ** 2).mean())
        psnr = 99.0 if mse == 0 else 10 * np.log10(255.0 ** 2 / mse)
        line = (f"{tag:13s} {cw}x{ch}  PSNR {psnr:5.1f} dB  srednja {d.mean():4.2f}  najveća {int(d.max()):3d}  "
                f"> 24: {100.0 * float((d.max(axis=2) > 24).mean()):4.1f} %")
        lines.append(line)
        print(line)
        diff = Image.fromarray(np.clip(d * 4, 0, 255).astype(np.uint8))
        rows.append((Image.fromarray(r.astype(np.uint8)), Image.fromarray(g.astype(np.uint8)), diff, tag))
    # pregled: pretraživač | ThorVG | razlika x4, svaka kolona najviše 300 px
    col = 300
    scaled = []
    for a, b, c, tag in rows:
        k = min(1.0, col / a.width)
        size = (max(1, int(a.width * k)), max(1, int(a.height * k)))
        scaled.append([im.resize(size, Image.LANCZOS) for im in (a, b, c)])
    W = 3 * (col + 10) + 10
    H = sum(s[0].height + 10 for s in scaled) + 10
    sheet = Image.new("RGB", (W, H), (255, 255, 255))
    y = 10
    for s in scaled:
        for i, im in enumerate(s):
            sheet.paste(im, (10 + i * (col + 10), y))
        y += s[0].height + 10
    sheet.save(out_png, optimize=True)
    print("slika:", out_png)


if __name__ == "__main__":
    main()
