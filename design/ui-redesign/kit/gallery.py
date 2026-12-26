"""Galerija rendera: skenira design/ui-redesign/**/out/ i piše kit/gallery_data.js.

    python design/ui-redesign/kit/gallery.py          # pa otvori kit/gallery.html

render.py ga poziva sam poslije svakog rendera. gallery_data.js je generisan i
gitignorisan (svaka grana ima svoje rendere; spoji grane pa pokreni ponovo).

Grupisanje: oblast = prvi folder ispod design/ui-redesign (kit, shop-seasons, ...),
stranica = folder ispod out/ (ime HTML-a), stavka = stanje. Video (mp4 + gif + poster)
je jedna stavka. Frejmovi sekvenci (out/**/frames/) se preskaču.
"""
from __future__ import annotations

import json
import re
import struct
import sys
import time
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

KIT = Path(__file__).resolve().parent
ROOT = KIT.parent  # design/ui-redesign
OUT_JS = KIT / "gallery_data.js"

# Poznate oblasti: redoslijed i ljudski naziv. Nepoznate idu na kraj pod imenom foldera.
AREAS = [
    ("kit", "Kit · komponente"),
    ("shop-seasons", "Shop · sezone"),
    ("shop-looks", "Shop · izgledi"),
    ("shop-boosters", "Shop · boosteri"),
    ("shop", "Shop"),
    ("journal", "Journal"),
    ("art", "Art · sezonske kartice"),
]
RATIO_RE = re.compile(r"_(20x9|16x9|21x9|19\.5x9|18x9)(?=_|$)")


def png_size(p: Path) -> tuple[int, int] | None:
    try:
        with p.open("rb") as f:
            head = f.read(24)
        if head[:8] != b"\x89PNG\r\n\x1a\n":
            return None
        return struct.unpack(">II", head[16:24])
    except OSError:
        return None


def rel(p: Path) -> str:
    """Putanja relativno od kit/ (gallery.html je u kit/)."""
    return Path("..", p.relative_to(ROOT)).as_posix()


def describe(stem: str) -> dict:
    """overview_16x9_rm_t1.2 → state overview, ratio 16x9, rm, t 1.2"""
    info: dict = {"state": stem, "ratio": "20x9", "rm": False, "t": None}
    m = re.search(r"_t(\d+(?:\.\d+)?)$", stem)
    if m:
        info["t"] = float(m.group(1))
        stem = stem[: m.start()]
    if stem.endswith("_rm"):
        info["rm"] = True
        stem = stem[:-3]
    m = RATIO_RE.search(stem)
    if m:
        info["ratio"] = m.group(1)
        stem = stem[: m.start()] + stem[m.end():]
    info["state"] = stem
    return info


def scan() -> list[dict]:
    items: list[dict] = []
    for out in sorted(ROOT.rglob("out")):
        if not out.is_dir() or "frames" in out.parts or "node_modules" in out.parts:
            continue
        area = out.relative_to(ROOT).parts[0]
        files = [p for p in out.rglob("*") if p.is_file() and "frames" not in p.relative_to(out).parts]
        by_dir: dict[Path, list[Path]] = {}
        for p in files:
            by_dir.setdefault(p.parent, []).append(p)
        for d, ps in sorted(by_dir.items()):
            page = d.relative_to(out).as_posix() if d != out else out.parent.name
            names = {p.name for p in ps}
            for p in sorted(ps):
                ext = p.suffix.lower()
                if ext == ".mp4":
                    stem = p.stem
                    gif = d / f"{stem}.gif"
                    poster = d / f"{stem}_poster.png"
                    it = {"kind": "video", "src": rel(p),
                          "gif": rel(gif) if gif.name in names else None,
                          "poster": rel(poster) if poster.name in names else None}
                elif ext == ".png":
                    if p.stem.endswith("_poster") and f"{p.stem[:-7]}.mp4" in names:
                        continue
                    stem = p.stem
                    wh = png_size(p)
                    it = {"kind": "image", "src": rel(p), "w": wh[0] if wh else None, "h": wh[1] if wh else None}
                elif ext == ".gif" and f"{p.stem}.mp4" not in names:
                    stem = p.stem
                    it = {"kind": "image", "src": rel(p)}
                else:
                    continue
                it.update(describe(stem))
                it.update({"area": area, "page": page, "name": p.name,
                           "kb": round(p.stat().st_size / 1024), "mtime": int(p.stat().st_mtime)})
                items.append(it)
    return items


def build(quiet: bool = False) -> Path:
    items = scan()
    known = [a for a, _ in AREAS]
    areas = [{"id": a, "label": l} for a, l in AREAS if any(i["area"] == a for i in items)]
    for a in sorted({i["area"] for i in items} - set(known)):
        areas.append({"id": a, "label": a})
    data = {"generated": time.strftime("%Y-%m-%d %H:%M"), "areas": areas, "items": items}
    OUT_JS.write_text("window.MM_GALLERY = " + json.dumps(data, ensure_ascii=False, indent=0) + ";\n",
                      encoding="utf-8")
    if not quiet:
        print(f"galerija: {len(items)} stavki u {len(areas)} oblasti → {OUT_JS}")
    return OUT_JS


if __name__ == "__main__":
    build()
