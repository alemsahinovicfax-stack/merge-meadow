"""Garderoba mockup · render_wardrobe.py — PNG-ovi za vlasnika (1080 široko) kroz dijeljeni headless Edge kita.

  python design/ui-redesign/wardrobe/render_wardrobe.py png            # png/*.png (preskače gotove — nastavak)
  python design/ui-redesign/wardrobe/render_wardrobe.py png --only a0  # samo id-ovi koji počinju s a0 (ponovo)
  python design/ui-redesign/wardrobe/render_wardrobe.py sheet          # png/_pregled.png (sve na jednoj slici)
  python design/ui-redesign/wardrobe/render_wardrobe.py danas          # png/00_danas.png (analiza sadašnje Garderobe)

Edge: kit render.Renderer uzima zakup (cdp.acquire) i pušta ga na kraju; tuđi `cdp.py --close` ga tada ne gasi.
Ako ga ipak neko ugasi, posao se ponovi (retry). Nikad ne gasi Edge ovdje — to radi `kit/cdp.py --close`.
"""
from __future__ import annotations

import sys
import time
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(HERE.parent / "kit"))
import render  # noqa: E402

PAGE = HERE / "index.html"
H = {"20x9": 2400, "16x9": 1920}
T = 2.4   # zamrznuto vrijeme (s): Pip u pozi, staza u pokretu, toast usred prikaza

# (id, stanje, upit, omjer, opis za pregled)
SHOTS = [
    ("a01_glavni_pip", "a", "", "20x9", "A · glavni pogled (Pip)"),
    ("a02_meadow", "a", "cat=meadow_bg", "20x9", "A · Meadow"),
    ("a03_album", "a", "cat=journal_frame", "20x9", "A · Album"),
    ("a04_trail_3_ukljucena", "a", "cat=trail", "20x9", "A · Trail, 3 uključena"),
    ("a04b_trail_kraj_liste", "a", "cat=trail&scroll=end", "20x9", "A · Trail, kraj liste"),
    ("a05_trail_ukljuci_jos_jedan", "a", "cat=trail&act=toggle:trail_bunting", "20x9", "A · Trail, uključen 4."),
    ("a06_obuci_pip_sky", "a", "act=wear:pip_sky", "20x9", "A · tap = obučeno"),
    ("a07_prazno_pip", "a", "player=empty", "20x9", "A · prazno (Pip)"),
    ("a08_prazno_trail", "a", "player=empty&cat=trail", "20x9", "A · prazno (Trail)"),
    ("a09_glavni_16x9", "a", "", "16x9", "A · nizak telefon 16:9"),
    ("a10_trail_16x9", "a", "cat=trail", "16x9", "A · Trail na 16:9"),
    ("b01_glavni_pip", "b", "", "20x9", "B · glavni pogled (Pip)"),
    ("b02_proba_honey", "b", "act=pick:pip_honey", "20x9", "B · proba prije Wear"),
    ("b03_meadow", "b", "cat=meadow_bg", "20x9", "B · Meadow"),
    ("b04_album", "b", "cat=journal_frame", "20x9", "B · Album"),
    ("b05_trail", "b", "cat=trail", "20x9", "B · Trail, 3 uključena"),
    ("b06_prazno_pip", "b", "player=empty", "20x9", "B · prazno (Pip)"),
]


def optimize(path: Path) -> None:
    from PIL import Image
    im = Image.open(path).convert("RGB")
    q = im.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)
    q.save(path, optimize=True)


def retry(fn, tries: int = 4):
    """Dijeljeni Edge može ugasiti druga sesija: novi Renderer (novi zakup) i ponovo."""
    last = None
    for k in range(tries):
        try:
            return fn(render.Renderer())
        except (ConnectionError, OSError, RuntimeError) as e:
            last = e
            print(f"  ! {type(e).__name__}: {e} — ponovo ({k + 1}/{tries})")
            time.sleep(3)
        finally:
            render.cdp.release()   # zakup pušten u svakom slučaju; Edge ostaje za druge sesije
    raise RuntimeError(f"Edge stalno pada: {last}")


def do_png(only: str = "") -> None:
    out_dir = HERE / "png"
    out_dir.mkdir(exist_ok=True)
    todo = [s for s in SHOTS if (not only or any(s[0].startswith(o) for o in only.split(",")))]
    todo = [s for s in todo if only or not (out_dir / f"{s[0]}.png").exists()]
    if not todo:
        print("Sve već postoji.")
        return

    def run(r):
        for sid, state, q, ratio, _ in todo:
            out = out_dir / f"{sid}.png"
            t0 = time.time()
            r.png(PAGE, state, ratio, T, q, False, out)
            optimize(out)
            print(f"  {out.name}  {time.time() - t0:.1f} s")
    retry(run)
    total = sum(p.stat().st_size for p in out_dir.glob("*.png"))
    print(f"PNG ukupno: {total / 1e6:.1f} MB")


def _font(size: int, weight: int = 800):
    """Nunito iz kita (variable): bez ose težine PIL crta najtanji (200)."""
    from PIL import ImageFont
    try:
        f = ImageFont.truetype(str(HERE.parent / "kit" / "fonts" / "Nunito-Variable.ttf"), size)
        try:
            f.set_variation_by_axes([weight])
        except Exception:
            pass
        return f
    except Exception:
        return ImageFont.load_default()


def _wrap(d, text: str, font, width: int) -> list[str]:
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if d.textlength(t, font=font) <= width:
            cur = t
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def do_sheet() -> None:
    """Pregled: sva stanja kao sličice s opisom (po 4 u redu), 1080 široko."""
    from PIL import Image, ImageDraw
    items = [(s, HERE / "png" / f"{s[0]}.png") for s in SHOTS]
    items = [(s, p) for s, p in items if p.exists()]
    cols, pad, lab = 4, 14, 44
    w = (1080 - pad * (cols + 1)) // cols
    th = round(2400 * w / 1080)
    rows = (len(items) + cols - 1) // cols
    sheet = Image.new("RGB", (1080, rows * (th + lab + pad) + pad), (37, 31, 44))
    d = ImageDraw.Draw(sheet)
    f = _font(19)
    for i, (s, p) in enumerate(items):
        im = Image.open(p).convert("RGB")
        hh = round(im.height * w / im.width)
        im = im.resize((w, hh), Image.LANCZOS)
        x, y = pad + (i % cols) * (w + pad), pad + (i // cols) * (th + lab + pad)
        d.text((x + 2, y + 6), s[4], fill=(243, 236, 248), font=f)
        sheet.paste(im, (x, y + lab + (th - hh) // 2))
    out = HERE / "png" / "_pregled.png"
    sheet.save(out)
    optimize(out)
    print(f"  {out.name}: {out.stat().st_size / 1e6:.1f} MB")


def do_danas() -> None:
    """Analiza sadašnje Garderobe: tri postojeća snimka igre (1080×2400, 2026-12) s brojevima problema."""
    from PIL import Image, ImageDraw
    src = ROOT / "docs" / "04-experience" / "ui-redesign" / "snimci" / "ostalo"
    shots = ["12_wardrobe_pip_skin_1080x2400.png", "13_wardrobe_meadow_bg_1080x2400.png", "14_wardrobe_journal_frame_1080x2400.png"]
    caps = ["Pip", "Meadow", "Album"]
    # (snimak, x, y, broj) u px originala 1080×2400
    marks = [
        (0, 540, 935, 1), (0, 930, 1012, 2), (0, 300, 1270, 3), (0, 680, 1720, 4), (0, 680, 2010, 5), (0, 1040, 1506, 6),
        (0, 540, 2162, 7),
        (1, 800, 1270, 8), (1, 680, 1730, 9),
        (2, 540, 1270, 10), (2, 40, 1506, 6),
    ]
    W, pad, top = 1080, 12, 96
    sw = (W - pad * 4) // 3
    sh = round(2400 * sw / 1080)
    legend = [
        (1, "Garderoba je samo donja polovina ekrana; gore je zatamnjeno polje koje ništa ne pokazuje."),
        (2, "Mochi u zaglavlju — izlazi iz igre."),
        (3, "Pregled je nizak (300 od 2400 px visine ekrana): Pip je visok oko 220 px, a natpisi idu preko slike."),
        (4, "Mreža od 4 kolone: Pip u kartici je sitan, imena se lome u dva reda."),
        (5, "Vidi se samo 1,5 red: drugi red nema imena, ostalo treba skrolati."),
        (6, "Tabovi ne staju: Trail je van ekrana (ili Pip, kad skrolaš); „Meadow” dodiruje rub (Q-09)."),
        (7, "Najveće dugme na ekranu je Close; da se izbor snima tek pri zatvaranju, ne vidi se."),
        (8, "Meadow: tamna smeđa staza Amber Canopy — nijansa se jedva vidi; kartica je minijatura."),
        (9, "Kategorija bez kupljenog: jedna kartica + isprekidana kutija, 2/3 prostora prazno."),
        (10, "Album: apstraktne trake, sitan natpis — ne liči na novi Journal."),
        (0, "Uz to: 7 od 8 Pip kartica je zaključano (siva + katanac) — Garderoba izgleda kao Shop pod ključem."),
    ]
    f_cap, f_leg, f_num, f_title = _font(30, 900), _font(26, 700), _font(26, 900), _font(40, 900)
    line_h = 34
    probe = ImageDraw.Draw(Image.new("RGB", (10, 10)))
    wrapped = [(n, _wrap(probe, t, f_leg, W - pad * 2 - 56)) for n, t in legend]
    leg_h = 24 + sum(len(ls) * line_h + 12 for _, ls in wrapped) + 20
    img = Image.new("RGB", (W, top + sh + 50 + leg_h), (37, 31, 44))
    d = ImageDraw.Draw(img)
    d.text((pad + 4, 22), "Garderoba danas (build 22–24)", fill=(255, 248, 240), font=f_title)
    for i, name in enumerate(shots):
        im = Image.open(src / name).convert("RGB").resize((sw, sh), Image.LANCZOS)
        x = pad + i * (sw + pad)
        img.paste(im, (x, top))
        d.text((x + 6, top + sh + 8), caps[i], fill=(255, 248, 240), font=f_cap)
    k = sw / 1080
    for si, mx, my, n in marks:
        x = pad + si * (sw + pad) + mx * k
        y = top + my * k
        r = 21
        d.ellipse((x - r, y - r, x + r, y + r), fill=(242, 137, 159), outline=(45, 52, 54), width=4)
        d.text((x, y + 1), str(n), fill=(45, 52, 54), font=f_num, anchor="mm")
    y = top + sh + 56
    for n, lines in wrapped:
        if n:
            d.ellipse((pad + 4, y, pad + 4 + 34, y + 34), fill=(242, 137, 159), outline=(45, 52, 54), width=3)
            d.text((pad + 21, y + 18), str(n), fill=(45, 52, 54), font=_font(22, 900), anchor="mm")
        else:
            d.text((pad + 14, y), "•", fill=(255, 248, 240), font=f_leg)
        for i, ln in enumerate(lines):
            d.text((pad + 54, y + 2 + i * line_h), ln, fill=(255, 248, 240), font=f_leg)
        y += len(lines) * line_h + 12
    out = HERE / "png" / "00_danas.png"
    out.parent.mkdir(exist_ok=True)
    img.save(out)
    optimize(out)
    print(f"  {out.name}: {img.size[0]}×{img.size[1]}, {out.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "png"
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    {"png": lambda: do_png(only), "sheet": do_sheet, "danas": do_danas}[cmd]()
