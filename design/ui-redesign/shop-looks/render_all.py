"""Shop · Looks v3 — svi PNG-ovi i videi iz index.html (Edge headless preko kita).

  python design/ui-redesign/shop-looks/render_all.py            # svi PNG-ovi → png/
  python design/ui-redesign/shop-looks/render_all.py --only 2   # samo imena koja počinju s "2"
  python design/ui-redesign/shop-looks/render_all.py --video    # oba videa → video/ (+ GIF-ovi, MP4 sa zvukom)
  python design/ui-redesign/shop-looks/render_all.py --sheet    # pregled: png/_pregled_20x9.png i _16x9.png (bez Edgea)
  python design/ui-redesign/kit/cdp.py --close                  # ugasi pozadinski Edge

Razlika od kit/render.py: zakup dijeljenog Edgea (cdp.acquire) dok traje, svaki PNG/kadar do 3
pokušaja (Edge dijele sve sesije; tuđi --close ili zastoj ne ruši cijeli posao), --resume preskače
gotove PNG-ove i kadrove. Video kadrovi se snimaju odmah na 720 širine (DSF 1,7778, ~3× brže).
PNG-ovi se poslije snimanja smanje (paleta 256 boja, bez vidljivog gubitka na UI-u).
Zvuk (faza 2): poseban prolaz bez slika kroz sve kadrove → Sfx.log (kit audio.js, pravila AudioManagera) →
kit render.add_audio (WAV-ovi iz game/, limiter −1,5 dBFS, AAC). Nikad na zvučnike: Edge je --mute-audio, a
kit u renderu ne pušta zvuk (samo vodi log).
"""
from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
import time
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

HERE = Path(__file__).resolve().parent
KIT = HERE.parent / "kit"
sys.path.insert(0, str(KIT))
import cdp  # noqa: E402
import render  # noqa: E402

PAGE = HERE / "index.html"
SKINS = ["pip_blossom", "pip_sky", "pip_knight", "pip_frost", "pip_lantern", "pip_acorn", "pip_honey", "pip_gardener"]
TINTS = ["meadow_sunset", "meadow_lavender", "meadow_moon", "meadow_peach", "meadow_mint"]
TRAILS = ["trail_flower_arch", "trail_paper_lanterns", "trail_windmill", "trail_mushroom_ring", "trail_bunting", "trail_crystal_post"]


def jobs() -> list[dict]:
    J: list[dict] = []

    def add(name, state, q="", ratio="20x9", rm=False, t=0.0):
        J.append(dict(name=name, state=state, q=q, ratio=ratio, rm=rm, t=t))

    # 1 · lista (obje visine)
    for r, tag in (("20x9", ""), ("16x9", "_16x9")):
        add(f"1-01_list_top{tag}", "list", "", r)
        add(f"1-02_list_pip_more{tag}", "list", "scroll=pip_knight", r)
        add(f"1-03_list_meadow{tag}", "list", "scroll=meadow_bg", r)
        add(f"1-04_list_trail{tag}", "list", "scroll=trail", r)
        add(f"1-05_list_album_end{tag}", "list", "scroll=end", r)
        add(f"1-06_list_filter_menu{tag}", "list", "menu=1", r)
        add(f"1-07_list_not_yours{tag}", "list", "filter=notyours", r)
        add(f"1-08_list_reduce_motion{tag}", "list", "", r, rm=True)
    # 1 · kupovina direktno s kartice
    add("1-09_list_card_confirm", "list", "scroll=pip_knight&act=confirm:pip_frost")
    add("1-10_list_card_short", "list", "scroll=pip_honey&act=short:pip_gardener")
    add("1-11_list_card_bought", "list", "scroll=trail_windmill&act=bought:trail_windmill")
    add("1-12_list_card_wear_toast", "list", "act=wear:pip_sky")
    # 2 · ploče stanja kartice
    for slot, short in (("pip_skin", "pip"), ("meadow_bg", "meadow"), ("trail", "trail")):
        add(f"2-{short}_states_1", "cards", f"slot={slot}&set=1")
        add(f"2-{short}_states_2", "cards", f"slot={slot}&set=2")
    # 3 · pop-up svake stavke
    for i, it in enumerate(SKINS):
        add(f"3-skin_{i + 1}_{it[4:]}", "sheet", f"item={it}")
    for i, it in enumerate(TINTS):
        add(f"4-tint_{i + 1}_{it[7:]}", "sheet", f"item={it}")
    for i, it in enumerate(TRAILS):
        add(f"5-trail_{i + 1}_{it[6:]}", "sheet", f"item={it}")
    add("3-skin_frost_16x9", "sheet", "item=pip_frost", "16x9")
    add("4-tint_moon_16x9", "sheet", "item=meadow_moon", "16x9")
    add("5-trail_windmill_16x9", "sheet", "item=trail_windmill", "16x9")
    # 6 · pop-up: interakcija i stanja
    add("6-01_skin_tap_signature", "sheet", "item=pip_frost&act=tap")
    add("6-02_skin_walk_wave", "sheet", "item=pip_honey&act=wave")
    add("6-03_skin_walk_reduce_motion", "sheet", "item=pip_acorn&act=walk", rm=True)
    add("6-04_skin_walk", "sheet", "item=pip_gardener&act=walk")
    add("6-05_skin_in_a_run", "sheet", "item=pip_knight&mode=run")
    add("6-06_buy_confirm", "sheet", "item=pip_frost&act=confirm")
    add("6-07_buy_short", "sheet", "item=pip_gardener&act=short")
    add("6-08_buy_bought", "sheet", "item=pip_lantern&act=bought")
    add("6-09_wear_toast", "sheet", "item=pip_sky&act=wear")
    add("6-10_wearing_take_off", "sheet", "item=pip_blossom")
    add("6-11_tint_compare_hold", "sheet", "item=meadow_sunset&act=compare&season=frost_orchard&since=1.2")
    add("6-12_tint_proposed_x2", "sheet", "item=meadow_moon&season=frost_orchard&since=1.2")
    add("6-13_tint_today_game", "sheet", "item=meadow_moon&season=frost_orchard&since=1.2&tintv=today")
    add("6-14_tint_season_dot", "sheet", "item=meadow_lavender&act=season&to=starfall_glade&since=3.0")
    add("6-15_trail_tap_decor", "sheet", "item=trail_bunting&act=decor")
    add("6-16_reduce_motion_skin", "sheet", "item=pip_frost", rm=True)
    add("6-17_reduce_motion_tint", "sheet", "item=meadow_peach", rm=True)
    return J


def shrink(p: Path) -> None:
    """Paleta 256 boja (UI je ravan crtež; gradijenti neba ostaju glatki uz dithering)."""
    from PIL import Image
    im = Image.open(p).convert("RGB")
    q = im.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)
    q.save(p, optimize=True)


def open_ready(tab: cdp.Tab, url: str, timeout: float = 45) -> None:
    tab.call("Page.enable")
    tab.call("Page.navigate", {"url": url})
    t0 = time.time()
    while time.time() - t0 < timeout:
        time.sleep(0.2)
        try:
            tab.call("Page.bringToFront")
            if tab.eval("window.__mmReady === true", await_promise=False):
                return
            err = tab.eval("window.__mmError || null", await_promise=False)
            if err:
                raise RuntimeError("Stranica: " + str(err))
        except RuntimeError as e:
            if "Stranica" in str(e):
                raise
    raise TimeoutError(url)


RETRY = (TimeoutError, RuntimeError, OSError, ConnectionError)


def png(port: int, j: dict, out: Path) -> None:
    for attempt in (1, 2, 3):
        tab = None
        try:
            tab = cdp.Tab(cdp.browser_port(start=True))
            tab.viewport(render.PHONE_W, render.RATIOS[j["ratio"]], render.DSF)
            open_ready(tab, render.build_url(PAGE, j["state"], j["ratio"], j["t"], j["q"], j["rm"]))
            tab.screenshot(out)
            break
        except RETRY as e:
            if attempt == 3:
                raise
            print(f"    (ponovo {attempt}) {j['name']}: {str(e)[:80]}")
            time.sleep(2)
        finally:
            if tab:
                tab.close()
    render.fix_size(out, round(render.RATIOS[j["ratio"]] * render.DSF))
    shrink(out)


VID_DSF = 720 / 405  # kadar odmah 720 × 1600 (MP4 je ionako 720 širok)


def video(port: int, state: str, dur: float, fps: int, work: Path, out_dir: Path, gif_cut: tuple[float, float],
          q: str = "", resume: bool = False) -> None:
    frames = work / state
    if frames.exists() and not resume:
        shutil.rmtree(frames)
    frames.mkdir(parents=True, exist_ok=True)
    n = int(round(dur * fps))
    t_start = time.time()
    tab = None
    fails = 0

    def fresh_tab():
        t = cdp.Tab(cdp.browser_port(start=True))
        t.viewport(render.PHONE_W, render.RATIOS["20x9"], VID_DSF)
        open_ready(t, render.build_url(PAGE, state, "20x9", 0.0, q, False))
        return t

    i = 0
    try:
        while i < n:
            f = frames / f"f_{i:04d}.png"
            if resume and f.exists() and f.stat().st_size > 0:
                i += 1
                continue
            try:
                if tab is None:
                    tab = fresh_tab()
                tab.eval(f"MM.seek({i / fps:.5f})")
                tab.screenshot(f)
            except RETRY as e:
                fails += 1
                if fails > 12:
                    raise
                print(f"    (ponovo) {state} kadar {i}: {str(e)[:80]}")
                try:
                    tab and tab.close()
                except Exception:
                    pass
                tab = None
                time.sleep(2)
                continue
            if i % 48 == 0:
                print(f"    {state}: {i}/{n}")
            i += 1
    finally:
        if tab:
            tab.close()
    print(f"  {state}: {n} frejmova za {time.time() - t_start:.0f}s")
    ff = shutil.which("ffmpeg")
    out_dir.mkdir(parents=True, exist_ok=True)
    inp = ["-framerate", str(fps), "-i", str(frames / "f_%04d.png")]
    mp4 = out_dir / f"{state}.mp4"
    # 720 px širine: ispod 5 MB za ~20 s, oštro na telefonu
    subprocess.run([ff, "-y", "-loglevel", "error", *inp, "-vf", "scale=720:-2:flags=lanczos", "-c:v", "libx264",
                    "-pix_fmt", "yuv420p", "-crf", "24", "-preset", "slow", "-movflags", "+faststart", str(mp4)], check=True)
    shutil.copy2(frames / f"f_{int(gif_cut[0] * fps):04d}.png", out_dir / f"{state}_poster.png")
    shrink(out_dir / f"{state}_poster.png")
    gif = out_dir / f"{state}.gif"
    a, b = gif_cut
    vf = f"fps=12,scale=300:-1:flags=lanczos"
    pal = work / f"{state}_pal.png"
    trim = f"trim=start={a:.2f}:end={b:.2f},setpts=PTS-STARTPTS,"
    # ffmpeg 9: jedna slika na izlazu traži -update 1 (inače ne napiše paletu)
    subprocess.run([ff, "-y", "-loglevel", "error", *inp, "-vf", trim + vf + ",palettegen=max_colors=128:stats_mode=diff",
                    "-frames:v", "1", "-update", "1", str(pal)], check=True)
    subprocess.run([ff, "-y", "-loglevel", "error", *inp, "-i", str(pal), "-lavfi",
                    f"[0:v]trim=start={a:.2f}:end={b:.2f},setpts=PTS-STARTPTS,{vf} [x]; [x][1:v] paletteuse=dither=bayer:bayer_scale=4",
                    str(gif)], check=True)
    res = audio_track(state, n, fps, mp4, out_dir, q)
    for p in (mp4, gif):
        print(f"    → {p.name}  {p.stat().st_size / 1e6:.2f} MB")
    return res


def audio_track(state: str, n: int, fps: int, mp4: Path, out_dir: Path, q: str = "") -> dict:
    """Svi kadrovi redom u jednoj stranici, bez crtanja i slika (MM.tickOnce na svako t) → Sfx.log, pa kit
    render.add_audio. Poseban prolaz jer se tab kod ponovnog pokušaja / --resume otvara usred videa, a zvukovi
    iz klipova (sfx:land …) se emituju samo dok vrijeme teče kadar po kadar."""
    log: list = []
    for attempt in (1, 2, 3):
        tab = None
        try:
            tab = cdp.Tab(cdp.browser_port(start=True))
            tab.viewport(render.PHONE_W, render.RATIOS["20x9"], VID_DSF)
            open_ready(tab, render.build_url(PAGE, state, "20x9", 0.0, q, False))
            for i0 in range(0, n, 48):
                i1 = min(n, i0 + 48)
                tab.eval(f"(() => {{ for (let i = {i0}; i < {i1}; i++) {{ MM.frozen = true; MM.frozenT = i / {fps}; MM.tickOnce(); }} }})()",
                         await_promise=False)
            log = tab.eval("window.Sfx ? window.Sfx.log : []", await_promise=False) or []
            break
        except RETRY as e:
            if attempt == 3:
                raise
            print(f"    (ponovo {attempt}) zvuk {state}: {str(e)[:80]}")
            time.sleep(2)
        finally:
            if tab:
                tab.close()
    ff = shutil.which("ffmpeg")
    res = render.add_audio(ff, mp4, log, 0.0, n / fps, out_dir / f"{state}_sfx.json")
    ids = {}
    for e in log:
        ids[e["id"]] = ids.get(e["id"], 0) + 1
    print(f"    ♪ {state}: " + ", ".join(f"{k} ×{v}" for k, v in sorted(ids.items())))
    return res


def sheet(src: Path) -> None:
    """Pregled (kontakt sheet): sva stanja kao sličice po 9 u redu, jedna slika po omjeru (kao Journal)."""
    from PIL import Image, ImageDraw, ImageFont
    groups = {"20x9": [f for f in sorted(src.glob("[0-9]*.png")) if not f.stem.endswith("_16x9")],
              "16x9": sorted(src.glob("[0-9]*_16x9.png"))}
    try:
        font = ImageFont.truetype(str(KIT / "fonts" / "Nunito-Variable.ttf"), 15)
    except Exception:
        font = ImageFont.load_default()
    for ratio, files in groups.items():
        h = 2400 if ratio == "20x9" else 1920
        w, th, lab, cols = 216, round(h * 216 / 1080), 26, 9
        rows = (len(files) + cols - 1) // cols
        im_s = Image.new("RGB", (cols * (w + 10) + 10, rows * (th + lab + 10) + 10), (37, 31, 44))
        d = ImageDraw.Draw(im_s)
        for i, f in enumerate(files):
            im = Image.open(f).convert("RGB").resize((w, th), Image.LANCZOS)
            x, y = 10 + (i % cols) * (w + 10), 10 + (i // cols) * (th + lab + 10)
            im_s.paste(im, (x, y + lab))
            d.text((x + 2, y + 4), f.stem.replace("_16x9", "")[:28], fill=(243, 236, 248), font=font)
        out = src / f"_pregled_{ratio}.png"
        im_s.save(out)
        shrink(out)
        print(f"  {out.name}: {len(files)} stanja, {out.stat().st_size / 1e6:.1f} MB")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--video", action="store_true")
    ap.add_argument("--work", default="", help="folder za frejmove (default: out/frames u ovom folderu)")
    ap.add_argument("--resume", action="store_true", help="preskoči gotove PNG-ove / kadrove")
    ap.add_argument("--vid", default="", help="samo ovaj video (vid-pip ili vid-tint)")
    ap.add_argument("--out", default="", help="folder za PNG-ove (default: png/ u ovom folderu)")
    ap.add_argument("--sheet", action="store_true", help="samo pregled svih PNG-ova (bez Edgea)")
    a = ap.parse_args()
    if a.sheet:
        sheet(Path(a.out) if a.out else HERE / "png")
        return 0
    cdp.acquire()  # zakup: tuđi cdp.py --close ne gasi Edge dok ovo radi
    try:
        port = cdp.browser_port(start=True)
        if a.video:
            work = Path(a.work) if a.work else HERE / "out" / "frames"
            if a.vid in ("", "vid-pip"):
                video(port, "vid-pip", 19.6, 24, work, HERE / "video", (3.0, 9.0), resume=a.resume)
            if a.vid in ("", "vid-tint"):
                video(port, "vid-tint", 17.0, 24, work, HERE / "video", (1.6, 7.6), resume=a.resume)
            return 0
        out = Path(a.out) if a.out else HERE / "png"
        out.mkdir(parents=True, exist_ok=True)
        todo = [j for j in jobs() if j["name"].startswith(a.only)]
        t0 = time.time()
        for k, j in enumerate(todo, 1):
            p = out / f"{j['name']}.png"
            if a.resume and p.exists():
                continue
            png(port, j, p)
            print(f"  [{k}/{len(todo)}] {p.name}  {p.stat().st_size / 1e3:.0f} KB")
        print(f"gotovo: {len(todo)} PNG za {time.time() - t0:.0f}s")
        return 0
    finally:
        cdp.release()


if __name__ == "__main__":
    sys.exit(main())
