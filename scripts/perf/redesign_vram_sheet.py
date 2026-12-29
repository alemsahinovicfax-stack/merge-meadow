"""VRAM kompresija pečenih bina i pejzaža (fps-budzet-godot.md § 10.10 / § 14): isječci neba 1:1 i razlike.

Poslije game/scripts/dev/redesign_vram_crops.gd (MM_SHOTS=<dir>: <slika>__rgba8.png, <slika>__<format>.png,
vram.json):
  python scripts/perf/redesign_vram_sheet.py <dir> [--out <dir>/sheets] [--md <dir>/vram.md]

Za svaku sliku: list PNG (bez gubitaka) — gore isječak neba 1:1 u svakom formatu (original, S3TC, BPTC, ETC2,
ASTC 4×4, ASTC 8×8), dolje razlika prema originalu ×8 (crno = isto). Uz to tabela: MB u VRAM-u, omjer,
PSNR i najveća / prosječna greška (cijela slika i isječak), broj različitih boja u isječku (pad = trake).
"""
import argparse
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw

# Isječak (x, y, w, h) na najglađem gradijentu neba svake slike.
CROPS = {
    "blossom_behind_1306": (514, 360, 384, 320),          # bina Pip Blossom: sjaj u luku
    "blossom_front_1306": (1024, 1291, 384, 120),         # sloj ispred (prozirni rub tla), preko bine iza
    "country_bloom_back_full_941": (690, 0, 384, 256),    # kartica sezone (dan): sunce i nebo
    "moonlit_warren_back_full_941": (640, 10, 384, 256),  # kartica sezone (noć): oreol mjeseca
    "land_moonlit_warren_back_L_1959": (75, 0, 384, 320),  # krilo pejzaža snimka runa (noć)
}
LABELS = {
    "rgba8": "original RGBA8",
    "s3tc": "S3TC (desktop)",
    "bptc": "BPTC (desktop HQ)",
    "etc2": "ETC2 (telefon)",
    "astc4x4": "ASTC 4x4 (telefon HQ)",
    "astc8x8": "ASTC 8x8",
}
ORDER = ["rgba8", "s3tc", "bptc", "etc2", "astc4x4", "astc8x8"]
# Sloj s prozirnošću se poredi onako kako se vidi: preko sloja ispod (original, RGBA8).
OVER = {"blossom_front_1306": "blossom_behind_1306__rgba8.png",
        "blossom_front_1306_a8": "blossom_behind_1306_a8__rgba8.png"}


def load(path, over=None, size=None):
    """RGB int16. size = veličina originala: kompresija mijenja veličinu na višekratnik bloka (4, ASTC 8×8: 8)
    — Godot jedne formate dopuni (S3TC, BPTC), druge skalira (ASTC). Vrati (slika, način) u boljem poravnanju."""
    im = Image.open(path).convert("RGBA")
    mode = "isto"
    if size is not None and im.size != size:
        crop = im.crop((0, 0) + size)
        back = im.resize(size, Image.BILINEAR)
        ref = np.asarray(Image.open(path.rsplit("__", 1)[0] + "__rgba8.png").convert("RGBA"), dtype=np.float64)
        e_c = float(np.mean((np.asarray(crop, dtype=np.float64) - ref) ** 2))
        e_b = float(np.mean((np.asarray(back, dtype=np.float64) - ref) ** 2))
        im, mode = (crop, "dopuna %dx%d" % im.size) if e_c <= e_b else (back, "skalirano %dx%d" % im.size)
    if over is not None:
        bg = Image.open(over).convert("RGBA")
        im = Image.alpha_composite(bg, im)
    return np.asarray(im.convert("RGB"), dtype=np.int16), mode


def metrics(a, b):
    d = np.abs(a - b)
    mse = float(np.mean((a - b).astype(np.float64) ** 2))
    psnr = 99.0 if mse == 0 else 10.0 * math.log10(255.0 ** 2 / mse)
    return psnr, int(d.max()), float(d.mean())


def colors(a):
    flat = a.reshape(-1, 3).astype(np.int32)
    return len(np.unique(flat[:, 0] * 65536 + flat[:, 1] * 256 + flat[:, 2]))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("--out", default="")
    ap.add_argument("--md", default="")
    a = ap.parse_args()
    out = a.out or os.path.join(a.dir, "sheets")
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(a.dir, "vram.json"), encoding="utf-8") as f:
        meta = json.load(f)
    lines = [
        ("Napravljeno headless (bez renderera): koji format GPU podržava pokazuje tek bench s MM_VRAM."
         if meta.get("display") == "headless" else
         "GPU: %s; renderer podržava: %s" % (meta.get("gpu", "?"), ", ".join(
             "%s %s" % (k, "da" if v else "ne") for k, v in meta.get("renderer_features", {}).items()))),
        "",
        "| slika | format | MB u VRAM-u | omjer | veličina u GPU-u | PSNR cijela dB | PSNR isječak dB | najveća greška isječak | prosj. greška isječak | boja u isječku |",
        "|---|---|---|---|---|---|---|---|---|---|",
    ]
    for img in meta["images"]:
        base = os.path.splitext(img["source"])[0]
        x, y, w, h = CROPS.get(base, (0, 0, min(384, img["w"]), min(256, img["h"])))
        if img.get("aligned"):
            base += "_a8"  # MM_VRAM_ALIGN=1: odsječeno na višekratnik 8
            x, y = min(x, img["w"] - w), min(y, img["h"] - h)
        over = os.path.join(a.dir, OVER[base]) if base in OVER else None
        orig, _ = load(os.path.join(a.dir, base + "__rgba8.png"), over)
        size = (orig.shape[1], orig.shape[0])
        oc = orig[y:y + h, x:x + w]
        tiles, diffs = [], []
        for tag in ORDER:
            p = os.path.join(a.dir, "%s__%s.png" % (base, tag))
            if not os.path.exists(p):
                continue
            arr, mode = load(p, over, size)
            c = arr[y:y + h, x:x + w]
            tiles.append((tag, c))
            diffs.append((tag, np.clip(np.abs(c - oc) * 8, 0, 255)))
            if tag == "rgba8":
                mb = img["rgba8_bytes"] / 1048576.0
                lines.append("| %s | %s | %.2f | ×1 | %dx%d | – | – | – | – | %d |" % (base, LABELS[tag], mb, size[0], size[1], colors(c)))
                continue
            fm = img["formats"].get(tag, {})
            pf, _, _ = metrics(orig, arr)
            pc, mx, mean = metrics(oc, c)
            lines.append("| %s | %s | %.2f | ×%.1f | %s | %.1f | %.1f | %d | %.2f | %d |" % (
                base, LABELS[tag], fm.get("bytes", 0) / 1048576.0, fm.get("ratio", 0.0), mode, pf, pc, mx, mean, colors(c)))
        lab = 22
        sheet = Image.new("RGB", (w * len(tiles), (h + lab) * 2), (32, 32, 32))
        dr = ImageDraw.Draw(sheet)
        for i, (tag, c) in enumerate(tiles):
            sheet.paste(Image.fromarray(c.astype(np.uint8)), (i * w, lab))
            dr.text((i * w + 4, 4), LABELS[tag], fill=(255, 255, 255))
        for i, (tag, d) in enumerate(diffs):
            sheet.paste(Image.fromarray(d.astype(np.uint8)), (i * w, h + 2 * lab))
            dr.text((i * w + 4, h + lab + 4), "razlika x8: " + LABELS[tag], fill=(255, 255, 255))
        sp = os.path.join(out, "vram_%s.png" % base)
        sheet.save(sp, optimize=True)
        print("list", sp, sheet.size)
    md = a.md or os.path.join(a.dir, "vram.md")
    with open(md, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print("tabela", md)


if __name__ == "__main__":
    main()
