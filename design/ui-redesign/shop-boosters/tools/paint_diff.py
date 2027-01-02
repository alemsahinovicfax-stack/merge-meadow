"""Pixel check: the canvas painter (js/paint.js) must look like the old SVG stage.

  python design/ui-redesign/shop-boosters/tools/paint_diff.py            # every capture state (tools/capture.py SHOTS)
  python design/ui-redesign/shop-boosters/tools/paint_diff.py --only hint

Each state is shot twice in the shared headless Edge (kit v1 lease), ?paint=svg and ?paint=canvas, at
1080 px wide. Printed per state: mean abs difference (0-255) and the share of pixels that differ by more
than 24 on any channel. The worst ones are saved side by side (svg | canvas | diff ×4) to out/paint_diff/.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE.parent / "kit"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import cdp  # noqa: E402
import render  # noqa: E402
from capture import SHOTS  # noqa: E402

PAGE = HERE / "index.html"


def shoot(port: int, state: str, t: float, rm: bool, paint: str, out: Path) -> Path:
    for attempt in range(2):
        tab = cdp.Tab(port)
        try:
            tab.viewport(render.PHONE_W, render.RATIOS["20x9"], render.DSF)
            tab.open(render.build_url(PAGE, state, "20x9", t, f"paint={paint}", rm))
            tab.screenshot(out)
            return out
        except Exception as e:  # noqa: BLE001 — shared Edge: one retry
            if attempt:
                raise
            print(f"  retry {state} {paint}: {e}")
        finally:
            tab.close()
    return out


def main() -> int:
    from PIL import Image, ImageChops
    import numpy as np

    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--keep", type=int, default=4, help="save this many worst pairs")
    a = ap.parse_args()
    out = HERE / "out" / "paint_diff"
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    cdp.acquire()
    try:
        port = cdp.browser_port()
        for state, t, flags in SHOTS:
            if a.only and a.only not in state:
                continue
            rm = "rm" in flags.split()
            tag = f"{state}_{t:.2f}"
            p_svg = shoot(port, state, t, rm, "svg", out / f"{tag}_svg.png")
            p_cv = shoot(port, state, t, rm, "canvas", out / f"{tag}_canvas.png")
            A = np.asarray(Image.open(p_svg).convert("RGB"), dtype=np.int16)
            B = np.asarray(Image.open(p_cv).convert("RGB"), dtype=np.int16)
            if A.shape != B.shape:
                print(f"{tag}: size differs {A.shape} vs {B.shape}")
                continue
            d = np.abs(A - B)
            mean = float(d.mean())
            big = float((d.max(axis=2) > 24).mean() * 100)
            rows.append((big, mean, tag, p_svg, p_cv))
            print(f"{tag:34s} mean {mean:5.2f}  >24: {big:6.3f} %", flush=True)
    finally:
        cdp.release()
    rows.sort(reverse=True)
    for big, mean, tag, p_svg, p_cv in rows[: a.keep]:
        A, B = Image.open(p_svg).convert("RGB"), Image.open(p_cv).convert("RGB")
        D = ImageChops.difference(A, B).point(lambda v: min(255, v * 4))
        W, H = A.size
        sheet = Image.new("RGB", (W * 3, H), "white")
        for i, im in enumerate((A, B, D)):
            sheet.paste(im, (i * W, 0))
        sheet.resize((W * 3 // 3, H // 3)).save(out / f"worst_{tag}.png")
    for big, mean, tag, p_svg, p_cv in rows[a.keep:]:
        p_svg.unlink(missing_ok=True)
        p_cv.unlink(missing_ok=True)
    if rows:
        print(f"\n{len(rows)} states · worst >24: {rows[0][0]:.3f} % ({rows[0][2]}) · "
              f"mean of means {sum(r[1] for r in rows) / len(rows):.3f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
