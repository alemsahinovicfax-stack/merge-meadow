"""Capture every mockup state as PNG (and the three videos) with the UI kit renderer.

  python design/ui-redesign/shop-boosters/tools/capture.py            # all PNGs -> png/
  python design/ui-redesign/shop-boosters/tools/capture.py --only hint   # states whose name contains "hint"
  python design/ui-redesign/shop-boosters/tools/capture.py --videos   # video/*.mp4 (with game sounds) + *.gif
  python design/ui-redesign/shop-boosters/tools/capture.py --out DIR  # somewhere else (checks)

One shared headless Edge (kit/cdp.py). Close it with: python design/ui-redesign/kit/cdp.py --close
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent          # shop-boosters/
KIT = HERE.parent / "kit"
PAGE = HERE / "index.html"

# (state, t, flags) — flags: "rm" Reduce motion, "16" also 1080x1920, "only16" only 1080x1920
SHOTS = [
    ("boosters", 0.5, "16"),
    ("boosters-confirm", 0.5, ""),
    ("boosters-short", 0.5, ""),
    ("boosters-short-tap", 0.9, ""),
    ("boosters-owned", 0.5, ""),
    ("boosters-max", 0.5, ""),
    ("boosters-loot-confirm", 0.5, ""),
    ("boosters-bought", 0.52, ""),
    ("boosters-loot-bought", 0.9, ""),
    ("boosters-loot-goal", 0.9, ""),
    ("boosters-loot-home", 0.9, ""),
    ("boosters-all-open-stock", 0.5, ""),
    ("boosters-rm", 0.5, "rm"),
    ("hint-hold", 0.5, "16"),
    ("hint-drag", 0.5, ""),
    ("hint-merge-t2", 0.5, ""),
    ("hint-t3-muncher-frozen", 0.5, ""),
    ("hint-confirm", 0.5, ""),
    ("hint-short", 0.5, ""),
    ("hint-owned", 0.5, ""),
    ("hint-reduce-motion", 0.5, "rm"),
    ("auto-wait", 0.5, ""),
    ("auto-aim", 0.5, ""),
    ("auto-flight", 0.5, "16"),
    ("auto-merge", 0.5, ""),
    ("auto-confirm", 0.5, ""),
    ("auto-short-flower", 0.5, ""),
    ("auto-max", 0.5, ""),
    ("auto-reduce-motion", 0.5, "rm"),
    ("support-unavailable", 0.5, "16"),
    ("support-free-ready", 0.5, ""),
    ("support-free-loading", 0.5, ""),
    ("support-ad-playing", 2.0, ""),
    ("support-free-reward", 3.55, ""),
    ("support-free-none", 0.5, ""),
    ("support-free-done", 0.5, ""),
    ("support-na-tap", 0.6, ""),
    ("support-iap", 0.5, "16"),
    ("support-iap-busy", 0.8, ""),
    ("support-iap-owned", 0.5, ""),
    ("support-restoring", 0.6, ""),
    # round 7: Magnet / Twin Seeds / Loot Boost previews, Home Boosts, missing flower or coins -> Camp
    ("boosters-run", 0.5, "16"),
    ("magnet-pull", 0.5, ""),
    ("magnet-lv1", 0.5, ""),
    ("magnet-lv4", 0.5, "16"),
    ("magnet-confirm", 0.5, ""),
    ("magnet-max", 0.5, ""),
    ("magnet-kept", 0.5, ""),
    ("magnet-rm", 0.5, "rm"),
    ("twin-pair", 0.5, ""),
    ("twin-lv4-end", 0.5, ""),
    ("twin-rm", 0.5, "rm"),
    ("loot-run", 0.5, ""),
    ("loot-tray", 0.5, "16"),
    ("loot-lv4-tray", 0.5, ""),
    ("loot-rm", 0.5, "rm"),
    ("route-shake", 0.3, ""),
    ("route-slide", 0.77, ""),
    ("home", 0.5, "16"),
    ("home-boosts", 0.5, "16"),
    ("home-boosts-done", 0.35, ""),
    ("home-boosts-short", 0.5, ""),
    ("home-boosts-max", 0.5, ""),
    ("home-preview", 0.5, ""),
    ("home-preview-loot", 0.5, ""),
    ("home-rm", 0.5, "rm"),
    # round 8: Home Boosts list in the Shop language (capture with --only k8 --out png/krug8)
    ("k8-home", 0.5, "16"),
    ("k8-home-max", 0.5, ""),
    ("k8-home-short", 0.5, ""),
    ("k8-home-bought", 0.35, ""),
    ("k8-home-preview", 0.5, ""),
    ("k8-home-opening", 0.27, ""),
    ("k8-home-route", 0.3, ""),
    ("camp", 0.5, ""),
    ("camp-need-flower", 1.9, "16"),
    ("camp-ghost-catch", 1.9, ""),
    ("camp-ghost-merge", 1.9, ""),
    ("camp-need-coins", 1.9, ""),
    ("camp-from-shop", 2.0, ""),
    ("camp-rm", 1.2, "rm"),
]
VIDEOS = [("video-merge-hint", 18.0), ("video-auto-merge", 17.5), ("video-loot-support", 15.0),
          ("video-magnet", 24.0), ("video-twin", 19.0), ("video-loot", 23.5), ("video-missing-camp", 16.5)]


def jobs_for(out: Path, only: str | None) -> list[dict]:
    jobs, n = [], 0
    for state, t, flags in SHOTS:
        if only and only not in state:
            continue
        tag = next((f[4:] for f in flags.split() if f.startswith("tag:")), "")
        rm = "rm" in flags.split()
        ratios = ["20x9"] + (["16x9"] if "16" in flags.split() else [])
        for ratio in ratios:
            n += 1 if ratio == "20x9" else 0
            name = state + (f"_{tag}" if tag else "")
            folder = out if ratio == "20x9" else out / "1920"
            jobs.append({"page": str(PAGE), "state": state, "ratio": ratio, "t": t, "rm": rm,
                         "out": str(folder / f"{name}.png")})
    return jobs


def optimize(folder: Path) -> None:
    try:
        from PIL import Image
    except ImportError:
        print("PIL missing: PNGs left as rendered")
        return
    for p in sorted(folder.rglob("*.png")):
        im = Image.open(p)
        im.load()
        q = im.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        q.save(p, optimize=True)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only")
    ap.add_argument("--out", default=str(HERE / "png"))
    ap.add_argument("--videos", action="store_true")
    ap.add_argument("--no-opt", action="store_true")
    a = ap.parse_args()
    if a.videos:
        vdir = HERE / "video"
        vdir.mkdir(exist_ok=True)
        for state, dur in VIDEOS:
            if a.only and a.only not in state:
                continue
            cmd = [sys.executable, str(KIT / "render.py"), str(PAGE), "-s", state, "--seq", str(dur),
                   "--fps", "24", "--gif-w", "360"]
            if subprocess.run(cmd).returncode != 0:     # the Edge is shared: one retry on a CDP timeout
                subprocess.run(cmd, check=True)
            src = PAGE.parent / "out" / PAGE.stem
            name = state.replace("video-", "")
            for ext in (".mp4", ".gif", "_poster.png", "_sfx.json"):   # _sfx.json: sounds in the MP4 (Sfx.log)
                f = src / f"{state}{ext}"
                if f.exists():
                    shutil.move(str(f), vdir / f"{name}{ext}")
            mp4 = vdir / f"{name}.mp4"
            if mp4.exists() and mp4.stat().st_size > 4.5e6:      # budget: < 5 MB per video
                tmp = mp4.with_suffix(".tmp.mp4")
                subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(mp4), "-vf", "scale=720:-2",
                                "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "24", "-preset", "slow",
                                "-movflags", "+faststart", str(tmp)], check=True)
                tmp.replace(mp4)
            print(f"{mp4.name}: {mp4.stat().st_size / 1e6:.2f} MB")
        shutil.rmtree(PAGE.parent / "out", ignore_errors=True)   # frames are not kept
        return 0
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    jobs = jobs_for(out, a.only)
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as f:
        json.dump(jobs, f)
        jf = f.name
    subprocess.run([sys.executable, str(KIT / "render.py"), "--jobs", jf], check=True)
    Path(jf).unlink(missing_ok=True)
    if not a.no_opt:
        optimize(out)
    print(f"{len(jobs)} PNG -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
