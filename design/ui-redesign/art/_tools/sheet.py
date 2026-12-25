"""Render SVGs to PNG and build contact sheets.

Renderer: resvg (`pip install resvg-py`), ~0.1 s per SVG, spec-strict like
Godot's ThorVG. Fallback: Microsoft Edge headless (slow, ~50 s per sheet).
Set RESVG_PATH to a folder holding resvg_py if it is not installed globally.
"""
from __future__ import annotations

import io
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

if os.environ.get("RESVG_PATH"):
    sys.path.insert(0, os.environ["RESVG_PATH"])
try:
    import resvg_py  # type: ignore
except Exception:  # pragma: no cover
    resvg_py = None

from palettes import REPO

FONT = os.path.join(REPO, "game", "assets", "fonts", "nunito", "Nunito-Variable.ttf")
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"


def font(size, bold=True):
    try:
        f = ImageFont.truetype(FONT, size)
        try:
            f.set_variation_by_axes([800 if bold else 500])
        except Exception:
            pass
        return f
    except Exception:
        return ImageFont.load_default()


def render(svg_path, width=None, height=None, background=None) -> Image.Image:
    if resvg_py is not None:
        kw = {"svg_path": svg_path}
        if width:
            kw["width"] = int(width)
        if height and not width:
            kw["height"] = int(height)
        if background:
            kw["background"] = background
        data = resvg_py.svg_to_bytes(**kw)
        return Image.open(io.BytesIO(bytes(data))).convert("RGBA")
    return _edge_render(svg_path, width or 512, height)


def _edge_render(svg_path, width, height=None):  # pragma: no cover - fallback
    import re
    txt = open(svg_path, encoding="utf-8").read()
    vb = re.search(r'viewBox="([^"]+)"', txt).group(1).split()
    w, h = float(vb[2]), float(vb[3])
    height = height or int(width * h / w)
    tmp = tempfile.mkdtemp()
    html = os.path.join(tmp, "r.html")
    png = os.path.join(tmp, "r.png")
    url = "file:///" + os.path.abspath(svg_path).replace("\\", "/").replace(" ", "%20")
    open(html, "w").write(f'<html><body style="margin:0;background:transparent">'
                          f'<img src="{url}" width="{width}" height="{height}"></body></html>')
    subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                    "--default-background-color=00000000", f"--screenshot={png}",
                    f"--window-size={width},{height}", "file:///" + html.replace("\\", "/")],
                   capture_output=True, timeout=180)
    return Image.open(png).convert("RGBA")


def checker(w, h, a="#F4F1EC", b="#E9E4DC", s=16):
    im = Image.new("RGB", (w, h), a)
    d = ImageDraw.Draw(im)
    for y in range(0, h, s):
        for x in range(0, w, s):
            if (x // s + y // s) % 2:
                d.rectangle([x, y, x + s - 1, y + s - 1], fill=b)
    return im


def contact_sheet(items, out_png, title, thumb_w=320, cols=4, bg="#FBF6EE", dark=False,
                  label_h=44, pad=20, checker_bg=False, thumb_h=None):
    """items: list of (svg_path, label[, bg_color]). Thumbs keep aspect ratio."""
    thumbs = []
    for it in items:
        path, label = it[0], it[1]
        tbg = it[2] if len(it) > 2 else None
        im = render(path, width=thumb_w)
        if thumb_h and im.height > thumb_h:
            im = render(path, height=thumb_h)
        thumbs.append((im, label, tbg))
    cell_w = thumb_w
    rows = [thumbs[i:i + cols] for i in range(0, len(thumbs), cols)]
    row_h = [max(t[0].height for t in r) for r in rows]
    W = pad + cols * (cell_w + pad)
    H = 90 + sum(h + label_h + pad for h in row_h) + pad
    sheet = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(sheet)
    ink = "#FFF8F0" if dark else "#2D3436"
    d.text((pad, 24), title, font=font(34), fill=ink)
    y = 90
    f = font(17, bold=False)
    for r, rh in zip(rows, row_h):
        x = pad
        for im, label, tbg in r:
            ox = x + (cell_w - im.width) // 2
            if checker_bg or tbg:
                base = checker(im.width, im.height) if checker_bg else Image.new("RGB", im.size, tbg)
                sheet.paste(base, (ox, y))
            sheet.paste(im, (ox, y), im)
            d.rectangle([ox - 1, y - 1, ox + im.width, y + im.height], outline="#D9D1C5")
            d.text((x, y + rh + 8), label, font=f, fill=ink)
            x += cell_w + pad
        y += rh + label_h + pad
    os.makedirs(os.path.dirname(out_png), exist_ok=True)
    sheet.save(out_png, optimize=True)
    return out_png
