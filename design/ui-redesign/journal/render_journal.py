"""Journal mockup · render_journal.py — svi PNG-ovi (shots.js) i tri videa (kit render.py, jedan Edge).

  python design/ui-redesign/journal/render_journal.py png            # png/20x9 + png/16x9 (+ optimizacija)
  python design/ui-redesign/journal/render_journal.py png --only 39   # samo stanja čiji id počinje sa 39
  python design/ui-redesign/journal/render_journal.py video          # video/*.mp4 + *.gif + poster
  python design/ui-redesign/journal/render_journal.py sheet          # png/_pregled_*.png (sva stanja na jednoj slici)
  python design/ui-redesign/kit/cdp.py --close                       # ugasi pozadinski Edge (ako je tvoj)

PNG-ovi se kvantizuju na 256 boja (PIL) da oblast ostane ispod 40 MB.
Frejmovi videa idu u privremeni folder (ne u repo). Video ima audio traku iz Sfx.log (kit audio.js,
pravi zvukovi igre); log zvukova ide pored videa kao <ime>_sfx.json.
"""
from __future__ import annotations

import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "kit"))
import render  # noqa: E402

PAGE = HERE / "index.html"
RATIOS = {"20x9": 2400, "16x9": 1920}
VIDEOS = [
    # (state, trajanje s, ime)
    ("v-detail", 14.6, "detalj-cvijeta"),
    ("v-claim", 11.8, "uzimanje-nagrade"),
    ("v-turn", 11.4, "prijelaz-sezona"),
]


def shots() -> list[dict]:
    txt = (HERE / "shots.js").read_text(encoding="utf-8")
    body = txt[txt.index("window.JR_SHOTS"):]
    return json.loads(body[body.index("=") + 1:].strip().rstrip(";"))


def optimize(path: Path) -> None:
    from PIL import Image
    im = Image.open(path).convert("RGB")
    q = im.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)
    q.save(path, optimize=True)


def retry(fn, tries: int = 4):
    """Dijeljeni Edge može ugasiti druga sesija (cdp.py --close): tada novi Renderer i ponovo."""
    import time
    for k in range(tries):
        try:
            return fn(render.Renderer())
        except (ConnectionError, OSError, RuntimeError) as e:
            print(f"  ! {type(e).__name__}: {e} — ponovo ({k + 1}/{tries})")
            time.sleep(3)
    raise RuntimeError("Edge stalno pada")


def do_png(only: str = "") -> None:
    # bez --only: preskoči PNG-ove koji već postoje (nastavak poslije prekida)
    for s in shots():
        if only and not any(s["id"].startswith(o) for o in only.split(",")):
            continue
        for ratio in RATIOS:
            out = HERE / "png" / ratio / f"{s['id']}.png"
            if out.exists() and not only:
                continue
            out.parent.mkdir(parents=True, exist_ok=True)
            retry(lambda r: r.png(PAGE, s["state"], ratio, s.get("t"), s.get("q", ""), bool(s.get("rm")), out))
            optimize(out)
    total = sum(p.stat().st_size for p in (HERE / "png").rglob("*.png"))
    print(f"PNG ukupno: {total / 1e6:.1f} MB")


def do_video(only: str = "") -> None:
    tmp = Path(tempfile.gettempdir()) / "mm_journal_video"
    vid = HERE / "video"
    vid.mkdir(exist_ok=True)
    ff = shutil.which("ffmpeg")
    for state, dur, name in VIDEOS:
        if only and only not in (state, name):
            continue
        res = retry(lambda r: r.seq(PAGE, state, "20x9", dur, 24, "", False, tmp, 320))
        frames = Path(res["frames"])
        # MP4 za pregled na telefonu: 720 px širine, CRF 24 (mali fajl, oštro dovoljno). Zvuk: audio traka
        # koju kit render.py napravi iz Sfx.log (nivoi igre, limiter) se samo prepiše (bez ponovnog kodiranja).
        out = vid / f"{name}.mp4"
        audio = bool(res.get("audio_events"))
        cmd = [ff, "-y", "-loglevel", "error", "-framerate", "24", "-i", str(frames / "f_%04d.png")]
        if audio:
            cmd += ["-i", res["mp4"]]
        cmd += ["-vf", "scale=720:-2:flags=lanczos", "-c:v", "libx264", "-preset", "slow", "-crf", "24", "-pix_fmt", "yuv420p"]
        if audio:
            cmd += ["-map", "0:v", "-map", "1:a", "-c:a", "copy", "-shortest"]
        subprocess.run(cmd + ["-movflags", "+faststart", str(out)], check=True)
        log = tmp / f"{state}_sfx.json"
        if log.exists():
            shutil.copy2(log, vid / f"{name}_sfx.json")
        if audio:
            print(f"  ♪ {res['audio_events']} zvukova · vrh {render.audio_peak(ff, out):.1f} dBFS")
        else:
            print("  ! bez audio trake")
        shutil.copy2(res["gif"], vid / f"{name}.gif")
        poster = vid / f"{name}_poster.png"
        shutil.copy2(tmp / f"{state}_poster.png", poster)
        optimize(poster)
        for f in (vid / f"{name}.mp4", vid / f"{name}.gif"):
            print(f"  {f.name}: {f.stat().st_size / 1e6:.1f} MB")


def do_sheet() -> None:
    """Pregled: sva stanja kao sličice (po 9 u redu), jedna slika po omjeru."""
    from PIL import Image, ImageDraw, ImageFont
    for ratio, h in RATIOS.items():
        files = sorted((HERE / "png" / ratio).glob("[0-9]*.png"))
        w, th = 216, round(h * 216 / 1080)
        cols = 9
        rows = (len(files) + cols - 1) // cols
        lab = 26
        sheet = Image.new("RGB", (cols * (w + 10) + 10, rows * (th + lab + 10) + 10), (37, 31, 44))
        d = ImageDraw.Draw(sheet)
        try:
            font = ImageFont.truetype(str(HERE.parent / "kit" / "fonts" / "Nunito-Variable.ttf"), 15)
        except Exception:
            font = ImageFont.load_default()
        for i, f in enumerate(files):
            im = Image.open(f).convert("RGB").resize((w, th), Image.LANCZOS)
            x, y = 10 + (i % cols) * (w + 10), 10 + (i // cols) * (th + lab + 10)
            sheet.paste(im, (x, y + lab))
            d.text((x + 2, y + 4), f.stem[:28], fill=(243, 236, 248), font=font)
        out = HERE / "png" / f"_pregled_{ratio}.png"
        sheet.save(out)
        optimize(out)
        print(f"  {out.name}: {out.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "png"
    only = sys.argv[3] if len(sys.argv) > 3 and sys.argv[2] == "--only" else ""
    try:
        {"png": do_png, "video": do_video}.get(cmd, lambda *_: do_sheet())(*([only] if cmd != "sheet" else []))
    finally:
        render.cdp.release()  # kit v1: zakup Edgea (tuđi --close ga ne gasi dok radimo)
