"""Shop › Seasons mockup — sve slike i video u jednom prolazu (jedan headless Edge iz UI kita).

  python design/ui-redesign/shop-seasons/tools/capture.py --png            # png/ (1080×2400 + 1080×1920)
  python design/ui-redesign/shop-seasons/tools/capture.py --video          # video/ (MP4 + GIF + poster)
  python design/ui-redesign/shop-seasons/tools/capture.py --png --only sheet-coral
  python design/ui-redesign/shop-seasons/tools/capture.py --audio          # samo nova audio traka u postojeći MP4
  python design/ui-redesign/kit/cdp.py --close                             # ugasi Edge na kraju

Video: kadrovi 720×1600 (DSF 1.78) u --frames folder (nastavlja gdje je stao), pa ffmpeg.
Zvuk: Sfx.log (kit audio.js) iz zamrznutog prolaza kroz cijelu vremensku liniju → kit render.add_audio
(isti miks kao igra, limiter −1,5 dBFS). Provjera: ffprobe vidi audio traku, vrh ≤ −1 dBFS. Ništa ne svira.
PNG: 1080 širine, bez gubitka (RGB, optimize) — ~0,7 MB po slici, folder ~27 MB.
"""
from __future__ import annotations

import argparse
import hashlib
import shutil
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent          # shop-seasons/
KIT = HERE.parent / "kit"
sys.path.insert(0, str(KIT))
import cdp  # noqa: E402
import render as kit_render  # noqa: E402  (kit v1.1: add_audio, audio_peak)

PAGE = HERE / "index.html"
H = {"20x9": 900, "16x9": 720}

# ime → (state, ratio, t, query)
PNGS = [
    ("01_list_top", "list-top", "20x9", 1.0, ""),
    ("02_list_mid", "list-mid", "20x9", 1.0, ""),
    ("03_list_end_coming_soon", "list-end", "20x9", 1.0, ""),
    ("04_list_not_enough_coins", "list-short", "20x9", 1.0, ""),
    ("05_list_need_more_bubble", "list-need", "20x9", 0.95, ""),
    ("06_list_confirm", "list-confirm", "20x9", 1.4, ""),
    ("07_list_bought_yours_ring", "list-bought", "20x9", 0.66, ""),
    ("08_list_bought_after", "list-bought", "20x9", 3.6, ""),
    ("09_list_free_ready", "list-free-ready", "20x9", 1.0, ""),
    ("10_list_reduce_motion", "list-mid", "20x9", 1.0, "rm=1"),
    ("11_sheet_opening", "sheet", "20x9", 0.26, "ss=coral_tide"),
    ("12_sheet_growing", "sheet", "20x9", 1.05, "ss=coral_tide"),
    ("13_sheet_country_bloom", "sheet", "20x9", 3.6, "ss=country_bloom"),
    ("14_sheet_frost_orchard", "sheet", "20x9", 3.6, "ss=frost_orchard"),
    ("15_sheet_lantern_meadow", "sheet", "20x9", 3.6, "ss=lantern_meadow"),
    ("16_sheet_amber_canopy", "sheet", "20x9", 3.6, "ss=amber_canopy"),
    ("17_sheet_moonlit_warren", "sheet", "20x9", 3.6, "ss=moonlit_warren"),
    ("18_sheet_coral_tide", "sheet", "20x9", 3.6, "ss=coral_tide"),
    ("19_sheet_starfall_glade", "sheet", "20x9", 3.6, "ss=starfall_glade"),
    ("20_sheet_ember_fen", "sheet", "20x9", 3.6, "ss=ember_fen"),
    ("21_sheet_rainpetal_hollow_soon", "sheet", "20x9", 3.6, "ss=rainpetal_hollow"),
    ("22_sheet_flower_sea_thrift", "sheet", "20x9", 3.6, "ss=coral_tide&fl=sea_thrift"),
    ("23_sheet_pip_walks_to_flower", "sheet", "20x9", 4.2, "ss=starfall_glade&scn=pip&pf=aurora_tulip"),
    ("24_sheet_pip_tap", "sheet", "20x9", 2.75, "ss=ember_fen&scn=tap"),
    ("25_sheet_confirm", "sheet", "20x9", 2.6, "ss=coral_tide&scn=confirm"),
    ("26_sheet_bought", "sheet", "20x9", 2.2, "ss=coral_tide&scn=bought"),
    ("27_sheet_not_enough_coins", "sheet", "20x9", 2.7, "ss=starfall_glade&scn=short"),
    ("28_sheet_free_ready", "sheet", "20x9", 3.6, "ss=lantern_meadow&scn=ready"),
    ("29_sheet_reduce_motion", "sheet", "20x9", 3.6, "ss=coral_tide&rm=1"),
    ("30_list_top_1920", "list-top", "16x9", 1.0, ""),
    ("31_list_mid_1920", "list-mid", "16x9", 1.0, ""),
    ("32_list_end_1920", "list-end", "16x9", 1.0, ""),
    ("33_list_need_more_1920", "list-need", "16x9", 0.95, ""),
    ("34_sheet_coral_tide_1920", "sheet", "16x9", 3.6, "ss=coral_tide"),
    ("35_sheet_lantern_progress_1920", "sheet", "16x9", 3.6, "ss=lantern_meadow"),
    ("36_sheet_pip_flower_1920", "sheet", "16x9", 4.2, "ss=starfall_glade&scn=pip&pf=aurora_tulip"),
    ("37_sheet_tier_tap", "sheet", "20x9", 2.75, "ss=amber_canopy&scn=tier"),
    ("38_sheet_flower_nudge", "sheet", "20x9", 2.5, "ss=amber_canopy&scn=nudge"),
    ("39_sheet_closing", "sheet", "20x9", 2.66, "ss=coral_tide&scn=close"),
]
VIDEOS = [  # ime, state, trajanje, gif (od, do)
    ("shop_seasons_demo", "demo", 18.0, (3.0, 9.5)),
    ("shop_seasons_list_tour", "tour", 14.0, (0.0, 6.0)),
]


def url(state: str, ratio: str, t: float, q: str) -> str:
    u = f"{PAGE.as_uri()}?state={state}&ratio={ratio}&render=1&t={t:.4f}"
    return u + ("&" + q if q else "")


def new_tab(port: int, ratio: str, dsf: float) -> cdp.Tab:
    tab = cdp.Tab(port)
    tab.viewport(405, H[ratio], dsf)
    return tab


def optimize(path: Path) -> None:
    """Bez gubitka (RGB, bez alfe, najjača kompresija). 256 boja pravi prstenove u tamnim gradijentima."""
    from PIL import Image
    im = Image.open(path).convert("RGB")
    im.save(path, optimize=True, compress_level=9)


def do_png(port: int, only: str | None) -> int:
    out = HERE / "png"
    out.mkdir(exist_ok=True)
    n = 0
    for name, state, ratio, t, q in PNGS:
        if only and only not in name:
            continue
        p = out / f"{name}.png"
        for attempt in range(3):
            tab = None
            try:
                tab = new_tab(port, ratio, 1080 / 405)
                tab.open(url(state, ratio, t, q), timeout=90)
                tab.screenshot(p)
                break
            except Exception as e:  # noqa: BLE001
                print(f"  ! {name}: {e} — ponavljam")
                time.sleep(2)
                port = cdp.browser_port(start=True)
            finally:
                if tab:
                    tab.close()
        optimize(p)
        n += 1
        print(f"  {p.name}  {p.stat().st_size // 1024} KB")
    return n


def sfx_log(port: int, state: str, dur: float) -> list:
    """Zamrznut kadar na kraju videa: boot odvrti cijelu vremensku liniju (1/24 s) i svaki Sfx.play upiše
    t_ms u Sfx.log — isti događaji kao u kadrovima. Render je nijem (MM.rendering)."""
    tab = new_tab(port, "20x9", 1.0)
    try:
        tab.open(url(state, "20x9", dur, ""), timeout=240)
        return tab.eval("window.Sfx ? window.Sfx.log : []", await_promise=False) or []
    finally:
        tab.close()


def audio_track(port: int, ff: str, name: str, state: str, dur: float) -> None:
    out = HERE / "video"
    mp4 = out / f"{name}.mp4"
    log = sfx_log(port, state, dur)
    info = kit_render.add_audio(ff, mp4, log, 0.0, dur, out / f"{name}_sfx.json")
    if not info.get("audio_events"):
        # Nema zvukova (npr. tura kroz listu: skrol je u igri tih) — kit ne dodaje traku. Dodaj tihu AAC traku,
        # da video ima audio kao i demo; ništa se ne pušta.
        tmp = mp4.with_name(mp4.stem + "_tmp.mp4")
        subprocess.run([ff, "-y", "-loglevel", "error", "-i", str(mp4), "-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo",
                        "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "96k", "-shortest",
                        "-movflags", "+faststart", str(tmp)], check=True)
        tmp.replace(mp4)
        (out / f"{name}_sfx.json").write_text("[]\n", encoding="utf-8")
        info = {"audio_events": 0, "audio_peak_db": kit_render.audio_peak(ff, mp4)}
        print("    ♪ bez zvukova (kao u igri) — tiha audio traka")
    r = subprocess.run([shutil.which("ffprobe") or "ffprobe", "-v", "error", "-select_streams", "a", "-show_entries",
                        "stream=codec_name,channels,sample_rate", "-of", "csv=p=0", str(mp4)], capture_output=True, text=True)
    stream = r.stdout.strip()
    peak = info.get("audio_peak_db", -120.0)
    ok = bool(stream) and peak <= -1.0
    print(f"    {'OK' if ok else 'FAIL'} audio: [{stream or 'nema trake'}] · {info.get('audio_events', 0)} zvukova · vrh {peak:.1f} dBFS (≤ −1)")
    if not ok:
        raise SystemExit(f"{name}: audio provjera nije prošla")


def do_audio(port: int, only: str | None) -> None:
    ff = shutil.which("ffmpeg")
    for name, state, dur, _ in VIDEOS:
        if not only or only in name:
            audio_track(port, ff, name, state, dur)


def frames_stamp() -> str:
    """Otisak stranice i kita: kadrovi iz starije verzije se ne smiju naći u novom videu."""
    h = hashlib.sha1()
    files = [HERE / f for f in ("index.html", "app.js", "style.css", "data.js", "art_data.js", "flower_bg_data.js")]
    kit = HERE.parent / "kit"
    files += sorted(kit.glob("*.js")) + sorted(kit.glob("*.css")) + sorted((kit / "gen").glob("*.js"))
    for f in files:
        if f.exists():
            h.update(f.name.encode())
            h.update(f.read_bytes())
    return h.hexdigest()[:16]


def do_video(port: int, frames_root: Path, only: str | None) -> None:
    ff = shutil.which("ffmpeg")
    out = HERE / "video"
    out.mkdir(exist_ok=True)
    fps = 24
    for name, state, dur, (g0, g1) in VIDEOS:
        if only and only not in name:
            continue
        fr = frames_root / name
        fr.mkdir(parents=True, exist_ok=True)
        stamp, sf = frames_stamp(), fr / "stamp.txt"
        if not sf.exists() or sf.read_text(encoding="utf-8").strip() != stamp:
            old = list(fr.glob("f_*.png"))
            for f in old:
                f.unlink()
            if old:
                print(f"  {name}: stranica se promijenila — obrisano {len(old)} starih kadrova")
            sf.write_text(stamp, encoding="utf-8")
        n = int(round(dur * fps))
        i = 0
        t_start = time.time()
        while i < n:
            if (fr / f"f_{i:04d}.png").exists():
                i += 1
                continue
            tab = None
            try:
                tab = new_tab(port, "20x9", 720 / 405)
                # svjež start na kadru i: zamrznuti boot odvrti vremensku liniju do t (kao da je išlo kadar po kadar)
                tab.open(url(state, "20x9", i / fps, ""), timeout=120)
                while i < n:
                    tab.eval(f"MM.seek({i / fps:.5f})")
                    tab.screenshot(fr / f"f_{i:04d}.png")
                    i += 1
                    if i % 48 == 0:
                        print(f"    {name}: {i}/{n} ({time.time() - t_start:.0f}s)")
            except Exception as e:  # noqa: BLE001
                print(f"  ! {name} kadar {i}: {e} — nastavljam")
                time.sleep(2)
                port = cdp.browser_port(start=True)
            finally:
                if tab:
                    tab.close()
        print(f"  {name}: {n} kadrova za {time.time() - t_start:.0f}s")
        shutil.copy2(fr / f"f_{int(n * 0.55):04d}.png", out / f"{name}_poster.png")
        optimize(out / f"{name}_poster.png")
        if not ff:
            print("  ! nema ffmpeg")
            continue
        inp = ["-framerate", str(fps), "-i", str(fr / "f_%04d.png")]
        mp4 = out / f"{name}.mp4"
        for crf in (24, 27, 30, 33):
            subprocess.run([ff, "-y", "-loglevel", "error", *inp, "-c:v", "libx264", "-preset", "slow",
                            "-crf", str(crf), "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(mp4)], check=True)
            if mp4.stat().st_size < 4.8 * 1024 * 1024:
                break
        audio_track(port, ff, name, state, dur)
        print(f"    → {mp4.name} {mp4.stat().st_size / 1048576:.2f} MB (s audio trakom)")
        gif = out / f"{name}.gif"
        pal = fr / "palette.png"
        vf = f"trim={g0}:{g1},setpts=PTS-STARTPTS,fps=12,scale=300:-1:flags=lanczos"
        subprocess.run([ff, "-y", "-loglevel", "error", *inp, "-vf", vf + ",palettegen=max_colors=128:stats_mode=diff", str(pal)], check=True)
        subprocess.run([ff, "-y", "-loglevel", "error", *inp, "-i", str(pal), "-lavfi",
                        vf + " [x]; [x][1:v] paletteuse=dither=bayer:bayer_scale=4", str(gif)], check=True)
        print(f"    → {gif.name} {gif.stat().st_size / 1048576:.2f} MB")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--png", action="store_true")
    ap.add_argument("--video", action="store_true")
    ap.add_argument("--audio", action="store_true", help="samo audio traka za postojeće MP4 (npr. kad stigne bloom_step)")
    ap.add_argument("--only")
    ap.add_argument("--frames", default=str(HERE / "out" / "frames"), help="folder za kadrove videa (može temp)")
    a = ap.parse_args()
    cdp.acquire()  # zakup (kit v1): dok ovo radi, tuđi --close ne gasi dijeljeni Edge
    try:
        port = cdp.browser_port(start=True)
        if a.png:
            print(f"PNG: {do_png(port, a.only)}")
        if a.video:
            do_video(port, Path(a.frames), a.only)
        if a.audio:
            do_audio(port, a.only)
    finally:
        cdp.release()
    return 0


if __name__ == "__main__":
    sys.exit(main())
