"""UI kit · render.py — PNG / frejmovi / MP4 / GIF iz HTML mockupa (Edge headless, bez prozora).

Primjeri (radi iz bilo kojeg foldera):
  python design/ui-redesign/kit/render.py demo.html -s cards                    # PNG 1080×2400
  python design/ui-redesign/kit/render.py demo.html -s cards -r 16x9            # PNG 1080×1920
  python design/ui-redesign/kit/render.py demo.html -s cards -r all             # oba
  python design/ui-redesign/kit/render.py index.html -s pip-walk --seq 3        # 3 s → frejmovi + MP4 + GIF
  python design/ui-redesign/kit/render.py ../shop/seasons.html -s list --q "season=ember_fen&skin=frost"
  python design/ui-redesign/kit/render.py --jobs jobs.json                      # više poslova
  python design/ui-redesign/kit/render.py demo.html -s cards --close            # ... pa ugasi Edge (ako ga niko drugi ne koristi)
  python design/ui-redesign/kit/cdp.py --close                                  # ugasi pozadinski Edge

Stranica: relativna putanja se traži od trenutnog foldera, pa od foldera kita.
Izlaz (default): <folder stranice>/out/<ime-stranice>/<state>[_<ratio>][_rm][_t<t>].png
  --out putanja.png  → tačan izlaz;  --seq → <state>.mp4, <state>.gif, <state>_poster.png,
  frames/<state>/f_0000.png

Kako: cdp.py drži JEDAN headless Edge (prvi start ~30 s, poslije odmah). Viewport 405×H CSS px,
device scale 2.6667 → 1080 px širine. ?render=1 skida pozadinu stola; ?t=X zamrzne sve na X;
frejmovi: stranica se učita jednom pa MM.seek(t) za svaki kadar (Pip, čestice, CSS animacije).
Poslije svakog rendera osvježi se kit/gallery_data.js (kit/gallery.html).
jobs.json: [{"page": "demo.html", "state": "cards", "ratio": "20x9", "t": 0.5, "q": "", "rm": false,
             "seq": 0, "fps": 24, "out": "...", "tag": ""}]
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import time
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
from urllib.parse import quote

KIT = Path(__file__).resolve().parent
sys.path.insert(0, str(KIT))
import cdp  # noqa: E402

RATIOS = {"20x9": 900, "16x9": 720, "21x9": 945, "19.5x9": 877.5, "18x9": 810}
PHONE_W = 405
DSF = 1080 / PHONE_W  # 2.6667


def find_page(page: str) -> Path:
    p = Path(page)
    for cand in (p, Path.cwd() / p, KIT / p):
        if cand.exists():
            return cand.resolve()
    sys.exit(f"Nema stranice: {page}")


def build_url(page: Path, state: str, ratio: str, t: float | None, q: str, rm: bool) -> str:
    parts = [f"state={quote(state)}", f"ratio={ratio}", "render=1", f"t={(t or 0):.4f}"]
    if rm:
        parts.append("rm=1")
    if q:
        parts.append(q.lstrip("?&"))
    return page.as_uri() + "?" + "&".join(parts)


def fix_size(path: Path, want_h: int) -> None:
    """Svedi na tačno 1080×H, bez alfe (Play / pregled)."""
    try:
        from PIL import Image
    except ImportError:
        return
    im = Image.open(path)
    if im.size != (1080, want_h) or im.mode != "RGB":
        im = im.convert("RGB")
        if im.size != (1080, want_h):
            im = im.resize((1080, want_h), Image.LANCZOS)
        im.save(path, optimize=False)


def default_out(page: Path, state: str, ratio: str, rm: bool, t: float | None, tag: str = "") -> Path:
    name = state
    if ratio != "20x9":
        name += "_" + ratio
    if rm:
        name += "_rm"
    if t:
        name += f"_t{t:g}"
    if tag:
        name += "_" + tag
    return page.parent / "out" / page.stem / f"{name}.png"


# ---------------------------------------------------------------- audio traka iz Sfx.log (audio.js)
GAME = KIT.parents[2] / "game"
MASTER_LIMIT = 0.84   # −1,5 dBFS: igra ima limiter −1 dB na masteru; 0,5 dB rezerve za AAC
SFX_BUS_DB = 0.0      # UiSettings sfx 100 → 0 dB


def _duck_expr(ducks: list) -> str:
    """Duck Music busa kao audio_manager.gd:426 — 0,06 s dolje do A dB, hold/2 drži, hold/2 linearno
    nazad; preklapanje uzima dublji. Vraća izraz za `volume` (linearno, eval=frame)."""
    terms = []
    for t0, a, hold in ducks:
        t1 = t0 + 0.06
        t2 = t1 + hold * 0.5
        t3 = t2 + hold * 0.5
        terms.append(f"if(between(t,{t0:.3f},{t1:.3f}),{a}*(t-{t0:.3f})/0.06,"
                     f"if(between(t,{t1:.3f},{t2:.3f}),{a},"
                     f"if(between(t,{t2:.3f},{t3:.3f}),{a}*(1-(t-{t2:.3f})/{max(t3 - t2, 1e-3):.3f}),0)))")
    db = terms[0]
    for tm in terms[1:]:
        db = f"min({db},{tm})"
    return f"pow(10,({db})/20)"


def add_audio(ff: str, mp4: Path, log: list, t0: float, dur: float, log_out: Path) -> dict:
    """Svaki zvuk iz loga: pitch kao Godot pitch_scale (asetrate), dB iz kataloga, kašnjenje,
    prekid ukradenog glasa; ambijent (loop) kao petlja s pretapanjem i duckom Music busa; zbir bez
    normalizacije (amix normalize=0) → limiter → AAC u MP4. Pending zvuk čiji fajl nije u ovom
    worktreeu svira rezervu (`alt` u logu); planiran zvuk bez rezerve (`silent`) se preskače."""
    end_ms = (t0 + dur) * 1000.0
    ducks = [(float(e["t_ms"]) / 1000.0 - t0, float(e["duck"][0]), float(e["duck"][1]))
             for e in log if e.get("duck") and not e.get("loop")]
    ev = []
    for e in log:
        if e.get("silent") or not e.get("file"):
            continue
        rel = float(e["t_ms"]) - t0 * 1000.0
        f = GAME / str(e["file"]).replace("res://", "")
        gain = float(e["gain"])
        if not f.exists() and e.get("alt"):
            print(f"    ~ {e['id']}: nema {f.name} u ovom worktreeu → rezerva {e['alt']['id']}")
            f = GAME / str(e["alt"]["file"]).replace("res://", "")
            gain = float(e["alt"]["gain"])
        if not f.exists():
            print(f"    ! nema zvuka {f}")
            continue
        if e.get("loop"):
            stop = float(e["stop_ms"]) if e.get("stop_ms") is not None else end_ms + 1000.0
            if stop <= t0 * 1000.0 or rel >= dur * 1000.0:
                continue
            ev.append({"loop": True, "rel": max(0.0, rel), "off": max(0.0, -rel) / 1000.0, "f": f, "gain": gain,
                       "len": (min(stop, end_ms) - max(float(e["t_ms"]), t0 * 1000.0)) / 1000.0,
                       "fade_in": rel >= 0, "fade_out": stop <= end_ms, "fade": float(e.get("fade_ms", 500)) / 1000.0,
                       "music": e.get("bus") == "Music"})
            continue
        if rel < 0 or rel >= dur * 1000.0:
            continue
        ev.append({"loop": False, "rel": rel, "f": f, "rate": float(e["rate"]), "gain": gain,
                   "cut": (float(e["cut_ms"]) - float(e["t_ms"])) / 1000.0 if e.get("cut_ms") is not None else None})
    log_out.write_text(json.dumps(log, indent=1, ensure_ascii=False), encoding="utf-8")
    if not ev:
        return {}
    wav = mp4.with_suffix(".sfx.wav")
    args = [ff, "-y", "-loglevel", "error"]
    chains = []
    for i, x in enumerate(ev):
        if x["loop"]:
            args += ["-stream_loop", "-1", "-i", str(x["f"])]
            c = (f"[{i}:a]aformat=sample_fmts=fltp:channel_layouts=mono,aresample=48000,"
                 f"atrim=start={x['off']:.3f}:end={x['off'] + x['len']:.3f},asetpts=PTS-STARTPTS")
            if x["fade_in"]:
                c += f",afade=t=in:d={x['fade']:.2f}"
            if x["fade_out"]:
                c += f",afade=t=out:st={max(0.0, x['len'] - x['fade']):.3f}:d={x['fade']:.2f}"
            c += f",volume={x['gain']:.2f}dB,adelay={x['rel']:.1f}:all=1"
            if x["music"] and ducks:
                c += f",volume='{_duck_expr(ducks)}':eval=frame"
            chains.append(c + f"[a{i}]")
            continue
        args += ["-i", str(x["f"])]
        c = (f"[{i}:a]aformat=sample_fmts=fltp:channel_layouts=mono,aresample=44100,"
             f"asetrate={44100 * x['rate']:.3f},aresample=48000")
        if x["cut"] is not None:
            c += f",atrim=end={max(0.0, x['cut']):.4f}"
        c += f",volume={x['gain'] + SFX_BUS_DB:.2f}dB,adelay={x['rel']:.1f}:all=1[a{i}]"
        chains.append(c)
    mix = "".join(f"[a{i}]" for i in range(len(ev)))
    chains.append(f"{mix}amix=inputs={len(ev)}:normalize=0:duration=longest:dropout_transition=0,"
                  f"alimiter=limit={MASTER_LIMIT}:level=false:attack=2:release=40,"
                  f"apad=whole_dur={dur:.3f},atrim=end={dur:.3f},aformat=channel_layouts=stereo[out]")
    graph = mp4.with_suffix(".sfx.txt")
    graph.write_text(";\n".join(chains), encoding="utf-8")
    # ffmpeg ≥ 7: graf iz fajla je `-/filter_complex` (`-filter_complex_script` je izbačen u 8.x)
    subprocess.run(args + ["-/filter_complex", str(graph), "-map", "[out]", "-ar", "48000", str(wav)],
                   check=True)
    tmp = mp4.with_suffix(".tmp.mp4")
    subprocess.run([ff, "-y", "-loglevel", "error", "-i", str(mp4), "-i", str(wav), "-map", "0:v", "-map", "1:a",
                    "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart",
                    str(tmp)], check=True)
    tmp.replace(mp4)
    wav.unlink(missing_ok=True)
    graph.unlink(missing_ok=True)
    peak = audio_peak(ff, mp4)
    n_loop = sum(1 for x in ev if x["loop"])
    print(f"    ♪ {len(ev) - n_loop} zvukova{f' + {n_loop} ambijent' if n_loop else ''} u MP4 · vrh {peak:.1f} dBFS · log {log_out.name}")
    return {"audio_events": len(ev), "audio_peak_db": peak}


def audio_peak(ff: str, media: Path) -> float:
    r = subprocess.run([ff, "-hide_banner", "-nostats", "-i", str(media), "-vn", "-af", "volumedetect", "-f", "null", "-"],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    import re
    m = re.search(r"max_volume:\s*(-?[\d.]+|-inf) dB", r.stderr)
    return float(m.group(1)) if m and m.group(1) != "-inf" else -120.0


class Renderer:
    def __init__(self):
        t0 = time.time()
        cdp.acquire()  # zakup: dok ovaj proces radi, tuđi --close ne gasi Edge
        self.port = cdp.browser_port(start=True)
        if time.time() - t0 > 2:
            print(f"  (Edge upaljen za {time.time() - t0:.0f}s, ostaje u pozadini — cdp.py --close ga gasi)")

    def tab(self, ratio: str) -> cdp.Tab:
        h = RATIOS.get(ratio)
        if h is None:
            sys.exit(f"Nepoznat ratio {ratio} (postoje: {', '.join(RATIOS)})")
        tab = cdp.Tab(self.port)
        tab.viewport(PHONE_W, h, DSF)
        return tab

    def png(self, page: Path, state: str, ratio: str, t: float | None, q: str, rm: bool, out: Path) -> Path:
        tab = self.tab(ratio)
        try:
            tab.open(build_url(page, state, ratio, t, q, rm))
            tab.screenshot(out)
        finally:
            tab.close()
        fix_size(out, round(RATIOS[ratio] * DSF))
        print(f"  {out}")
        return out

    def seq(self, page: Path, state: str, ratio: str, dur: float, fps: int, q: str, rm: bool,
            out_dir: Path | None, gif_w: int, t0: float = 0.0, audio: bool = True) -> dict:
        base = out_dir or (page.parent / "out" / page.stem)
        suffix = ("_" + ratio if ratio != "20x9" else "") + ("_rm" if rm else "")
        frames = base / "frames" / f"{state}{suffix}"
        if frames.exists():
            shutil.rmtree(frames)
        frames.mkdir(parents=True)
        n = max(1, int(round(dur * fps)))
        tab = self.tab(ratio)
        t_start = time.time()
        want_h = round(RATIOS[ratio] * DSF)
        sfx_log: list = []
        try:
            tab.open(build_url(page, state, ratio, t0, q, rm))
            for i in range(n):
                t = t0 + i / fps
                tab.eval(f"MM.seek({t:.5f})")
                f = frames / f"f_{i:04d}.png"
                tab.screenshot(f)
                fix_size(f, want_h)
            sfx_log = tab.eval("window.Sfx ? window.Sfx.log : []", await_promise=False) or []
        finally:
            tab.close()
        print(f"  {state}{suffix}: {n} frejmova ({dur}s @ {fps} fps) za {time.time() - t_start:.0f}s")
        res = {"frames": str(frames)}
        ff = shutil.which("ffmpeg")
        shutil.copy2(frames / f"f_{n - 1:04d}.png", base / f"{state}{suffix}_poster.png")  # kraj = gotovo stanje
        if not ff:
            print("    ! ffmpeg nije u PATH-u — samo frejmovi")
            return res
        mp4 = base / f"{state}{suffix}.mp4"
        gif = base / f"{state}{suffix}.gif"
        inp = ["-framerate", str(fps), "-i", str(frames / "f_%04d.png")]
        subprocess.run([ff, "-y", "-loglevel", "error", *inp, "-c:v", "libx264", "-pix_fmt", "yuv420p",
                        "-crf", "18", "-movflags", "+faststart", str(mp4)], check=True)
        pal = frames / "palette.png"
        vf = f"fps={min(fps, 15)},scale={gif_w}:-1:flags=lanczos"
        subprocess.run([ff, "-y", "-loglevel", "error", *inp, "-vf", vf + ",palettegen=stats_mode=diff",
                        str(pal)], check=True)
        subprocess.run([ff, "-y", "-loglevel", "error", *inp, "-i", str(pal), "-lavfi",
                        vf + " [x]; [x][1:v] paletteuse=dither=bayer:bayer_scale=3", str(gif)], check=True)
        pal.unlink(missing_ok=True)
        print(f"    → {mp4}\n    → {gif}")
        res.update(mp4=str(mp4), gif=str(gif))
        if audio and sfx_log:
            res.update(add_audio(ff, mp4, sfx_log, t0, n / fps, base / f"{state}{suffix}_sfx.json"))
        return res

    def job(self, j: dict) -> None:
        page = find_page(j["page"])
        state, ratio = j["state"], j.get("ratio", "20x9")
        rm, q = bool(j.get("rm", False)), j.get("q", "")
        seq = float(j.get("seq", 0) or 0)
        if seq > 0:
            out_dir = Path(j["out_dir"]) if j.get("out_dir") else None
            self.seq(page, state, ratio, seq, int(j.get("fps", 24)), q, rm, out_dir,
                     int(j.get("gif_w", 360)), float(j.get("t0", 0) or 0), bool(j.get("audio", True)))
            return
        t = j.get("t")
        t = float(t) if t is not None else None
        out = Path(j["out"]) if j.get("out") else default_out(page, state, ratio, rm, t, j.get("tag", ""))
        self.png(page, state, ratio, t, q, rm, out)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("page", nargs="?", help="HTML stranica (npr. demo.html)")
    ap.add_argument("--state", "-s", action="append", help="stanje (može više puta); 'ALL' = sva stanja stranice")
    ap.add_argument("--ratio", "-r", default="20x9", help="20x9 (2400) · 16x9 (1920) · 21x9 · 19.5x9 · 18x9 · all")
    ap.add_argument("--t", type=float, default=None, help="vrijeme kadra u s (default 0)")
    ap.add_argument("--q", default="", help="dodatni query, npr. 'season=ember_fen&skin=frost'")
    ap.add_argument("--rm", action="store_true", help="Reduce motion")
    ap.add_argument("--out", help="izlazni PNG (samo jedno stanje i jedan ratio)")
    ap.add_argument("--seq", type=float, default=0, help="trajanje sekvence u s → frejmovi + MP4 + GIF")
    ap.add_argument("--fps", type=int, default=24)
    ap.add_argument("--t0", type=float, default=0.0, help="početak sekvence")
    ap.add_argument("--gif-w", type=int, default=360)
    ap.add_argument("--jobs", help="JSON lista poslova")
    ap.add_argument("--close", action="store_true", help="ugasi pozadinski Edge na kraju (štedi RAM)")
    ap.add_argument("--no-audio", action="store_true", help="MP4 bez audio trake (inače zvukovi iz Sfx.log)")
    a = ap.parse_args()
    try:
        return _run(a, ap)
    finally:
        _after(a)


def _after(a) -> None:
    try:
        import gallery
        gallery.build(quiet=True)
    except Exception as e:  # galerija nikad ne ruši render
        print(f"  (galerija nije osvježena: {e})")
    if a.close:
        cdp.close_browser()  # gasi samo ako ga niko drugi ne koristi
    else:
        cdp.release()


def _run(a, ap) -> int:

    r = Renderer()
    if a.jobs:
        for j in json.loads(Path(a.jobs).read_text(encoding="utf-8")):
            r.job(j)
        return 0
    if not a.page or not a.state:
        ap.print_help()
        return 1
    states = a.state
    if states == ["ALL"]:
        page = find_page(a.page)
        tab = r.tab("20x9")
        try:
            tab.open(build_url(page, "__list__", "20x9", 0, "", False).replace("state=__list__", "list=1"))
            states = tab.eval("MM.states()")
        finally:
            tab.close()
    ratios = ["20x9", "16x9"] if a.ratio == "all" else [a.ratio]
    for st in states:
        for ra in ratios:
            j = {"page": a.page, "state": st, "ratio": ra, "t": a.t, "q": a.q, "rm": a.rm,
                 "seq": a.seq, "fps": a.fps, "t0": a.t0, "gif_w": a.gif_w, "audio": not a.no_audio}
            if a.out and len(states) == 1 and len(ratios) == 1:
                j["out"] = a.out
            r.job(j)
    return 0


if __name__ == "__main__":
    sys.exit(main())
