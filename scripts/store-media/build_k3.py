"""K3: 8 Play screenshotova (1080x1920, PNG bez alfe) u stilu CD v3, iz sirovih kadrova store_video.gd.

Okvir, font (Nunito), pozadine, sprajtovi i kartica s okvirom od 8 px su isti kao u
marketing/store/design/source/Store Assets v3.dc.html. Natpisi i redoslijed su iz
docs/06-production/build-23/featuring-store-paket.md § 6.2.

Za svaki kadar skripta napiše HTML u marketing/store-media/k3/html/ i renderuje ga Edgeom bez prozora
(--headless, poseban profil u TEMP-u, ništa se ne otvara pred korisnikom), pa PIL skine alfu.

    python scripts/store-media/build_k3.py                 # sirovi kadrovi iz marketing/store-media/work/raw
    python scripts/store-media/build_k3.py --raw <folder>  # drugi folder
    python scripts/store-media/build_k3.py --html-only     # samo HTML (pregled u browseru)
    python scripts/store-media/build_k3.py --only 03_bloom # samo neki kadrovi
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

REPO = Path(__file__).resolve().parents[2]
SRC = REPO / "marketing" / "store" / "design" / "source"
OUT = REPO / "marketing" / "store-media" / "k3"
HTML_DIR = OUT / "html"


def rel(p: Path) -> str:
    """Relativna putanja od HTML foldera (commitani HTML nema apsolutnih putanja)."""
    return os.path.relpath(p, HTML_DIR).replace(os.sep, "/").replace(" ", "%20")


EDGE = [
    Path(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)")) / "Microsoft/Edge/Application/msedge.exe",
    Path(os.environ.get("ProgramFiles", r"C:\Program Files")) / "Microsoft/Edge/Application/msedge.exe",
]

# Kartica = kadar 1080x1920 umanjen na 0,7 (756x1344) + okvir 8 px, kao CD v3.
CARD = 'position:absolute;left:{x}px;top:{y}px;width:{w}px;height:{h}px;box-sizing:border-box;border:8px solid #2D3436;border-radius:{r}px;overflow:hidden;{extra}box-shadow:{shadow}'
SHADOW = "0 18px 0 rgba(45,52,54,0.22),0 40px 80px rgba(45,52,54,0.18)"
SHADOW_DARK = "0 30px 60px rgba(0,0,0,0.38)"


def hills(a: str, b: str) -> str:
    return (f'<div style="position:absolute;left:-300px;top:1560px;width:1000px;height:640px;border-radius:50%;background:{a}"></div>'
            f'<div style="position:absolute;left:480px;top:1610px;width:1000px;height:640px;border-radius:50%;background:{b}"></div>')


def fx(name: str, x: int, y: int, size: int, rot: int = 0) -> str:
    t = f";transform:rotate({rot}deg)" if rot else ""
    return f'<img src="{rel(SRC)}/sprites/fx/{name}.svg" style="position:absolute;left:{x}px;top:{y}px;width:{size}px;height:{size}px{t}">'


def sprite(name: str, x: int, y: int, size: int, rot: int = 0) -> str:
    t = f";transform:rotate({rot}deg)" if rot else ""
    return f'<img src="{rel(SRC)}/sprites/{name}.svg" style="position:absolute;left:{x}px;top:{y}px;width:{size}px;height:{size}px{t}">'


def card(raw: Path, x: int, y: int, scale: float = 0.7, r: int = 64, rot: int = 0, shadow: str = SHADOW) -> str:
    w, h = round(1080 * scale), round(1920 * scale)
    extra = f"transform:rotate({rot}deg);" if rot else ""
    style = CARD.format(x=x, y=y, w=w + 16, h=h + 16, r=r, extra=extra, shadow=shadow)
    return f'<div style="{style}"><img src="{rel(raw)}" style="display:block;width:{w}px;height:{h}px"></div>'


def zoom(raw: Path, x: int, y: int, d: int, cx: int, cy: int, k: float = 1.5, bg: str = "#4E7A4A") -> str:
    """Krug s uvećanim detaljem: (cx, cy) = sredina detalja u sirovom kadru (1080x1920 px)."""
    bw, bh = round(1080 * k), round(1920 * k)
    inner = d - 16
    px, py = round(inner / 2 - cx * k), round(inner / 2 - cy * k)
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{d}px;height:{d}px;box-sizing:border-box;'
            f'border:8px solid #2D3436;border-radius:50%;background-color:{bg};background-image:url(\'{rel(raw)}\');'
            f'background-size:{bw}px {bh}px;background-position:{px}px {py}px;box-shadow:0 12px 0 rgba(45,52,54,0.25)"></div>')


def head(title: str, sub: str, color: str = "#2D3436") -> str:
    return (f'<div id="cap" style="position:absolute;left:60px;right:60px;top:100px;height:350px;display:flex;flex-direction:column;'
            f'justify-content:center;align-items:center;gap:22px;text-align:center;color:{color}">'
            f'<div style="font-size:124px;font-weight:900;line-height:0.98;letter-spacing:-3px">{title}</div>'
            f'<div class="fit" style="font-size:46px;font-weight:800;white-space:nowrap">{sub}</div></div>')


PAGE = """<!DOCTYPE html><html><head><meta charset="utf-8"><style>
@font-face{{font-family:'Nunito';src:url('{font}') format('truetype');font-weight:200 1000;font-display:block}}
html,body{{margin:0;padding:0;width:1080px;height:1920px;overflow:hidden;background:#fff}}
#ab{{position:relative;width:1080px;height:1920px;overflow:hidden;font-family:'Nunito',sans-serif;background:{bg}}}
</style></head><body><div id="ab">{body}</div>
<script>
// Podnaslov u jednom redu: smanji font dok ne stane u 960 px (natpis ostaje u gornjih ~20 % slike).
document.fonts.ready.then(function(){{
  document.querySelectorAll('.fit').forEach(function(el){{
    var s = 46; while (el.scrollWidth > 960 && s > 34) {{ s -= 1; el.style.fontSize = s + 'px'; }}
  }});
}});
</script></body></html>"""


def frames(raw: Path) -> list[tuple[str, str, str]]:
    r = lambda n: raw / f"k3_{n}.png"  # noqa: E731
    hero = f'<img src="{rel(SRC)}/hero_pip/hero_pip_crystal_peony.png" style="position:absolute;left:806px;top:1552px;width:272px;height:278px">'
    out = []
    # 1 — Run (kao CD 01: kartica lijevo, hero Pip dolje desno, krug s detaljem).
    out.append(("01_run", "linear-gradient(180deg,#E6F4D8 0%,#BFE2A8 100%)",
                hills("#B1DB95", "#A3D287")
                + fx("petal", 52, 520, 48, -20) + fx("petal2", 84, 760, 38, 30) + fx("sparkle", 960, 560, 48)
                + fx("petal", 974, 820, 42, 50) + fx("petal2", 70, 86, 40, -30) + fx("sparkle", 980, 120, 40)
                + head("Run. Merge.<br>Bloom.", "A cozy bunny runner with a merge garden")
                + card(r("01_run"), 60, 480) + hero
                + zoom(r("01_run"), 24, 1080, 320, ZOOM["01_run"][0], ZOOM["01_run"][1])
                + sprite("clover_t3", -16, 1716, 176, -6)))
    # 2 — Merge (kao CD 02).
    out.append(("02_merge", "linear-gradient(180deg,#DDF6EC 0%,#A8E6CF 100%)",
                hills("#94DCBF", "#86D2B3")
                + fx("sparkle", 60, 560, 48) + fx("star", 84, 900, 36) + fx("petal", 56, 1240, 42, 30)
                + fx("sparkle", 974, 1100, 40) + fx("petal2", 968, 1380, 40, -40) + fx("sparkle", 70, 110, 40) + fx("star", 984, 90, 34)
                + head("Merge two<br>of a kind", "Seeds become flowers, flowers become crystal blooms")
                + card(r("02_merge"), 154, 480)
                + zoom(r("02_merge"), 744, 560, 300, ZOOM["02_merge"][0], ZOOM["02_merge"][1], 1.0, "#C5E3AF")
                + sprite("crystal_peony_t1", -6, 1752, 150) + sprite("crystal_peony_t3", 918, 1708, 180, 6)))
    # 3 — Bloom (kao CD 03).
    out.append(("03_bloom", "linear-gradient(180deg,#FFF8F0 0%,#FDDFC6 100%)",
                hills("#F8D2B2", "#F2C39E")
                + fx("petal", 60, 600, 46, -10) + fx("petal2", 90, 1000, 38, 40) + fx("sparkle", 970, 640, 44)
                + fx("petal", 964, 1180, 42, 70) + fx("petal2", 76, 96, 40, -30) + fx("sparkle", 978, 124, 40)
                + head("Watch your<br>meadow bloom", "Every crystal flower grows in your garden")
                + card(r("03_bloom"), 154, 480)
                + zoom(r("03_bloom"), 20, 1110, 320, ZOOM["03_bloom"][0], ZOOM["03_bloom"][1], 1.5, "#DDEFC8")
                + sprite("pumpkin_t3", -20, 1730, 176) + sprite("daisy_t3", 920, 1716, 170, 8)))
    # 4 — No energy (kao CD 08: topla breskva).
    out.append(("04_no_energy", "linear-gradient(180deg,#FFF1E4 0%,#FFC9A3 100%)",
                hills("#FFBE94", "#F8AE82")
                + fx("sparkle", 70, 100, 40) + fx("petal", 976, 110, 42, 40) + fx("petal2", 64, 640, 42, -30)
                + fx("sparkle", 970, 620, 46) + fx("petal", 80, 1080, 38, 60) + fx("star", 980, 1000, 36)
                + head("No energy.<br>No timers.", "Play as long as you like — nothing to buy")
                + card(r("04_home"), 154, 480)
                + zoom(r("04_home"), 720, 1240, 340, ZOOM["04_home"][0], ZOOM["04_home"][1], 1.2, "#DDEFC8")
                + sprite("coral_hibiscus_t3", -18, 1722, 174, -6) + sprite("buttercup_t3", 920, 1722, 168, 6)))
    # 5 — 8 meadows: Ember Fen u sredini (najveći), Frost Orchard i Lantern Meadow nagnuti iza, Starfall Glade u krugu.
    stars = "".join(
        f'<div style="position:absolute;left:{x}px;top:{y}px;width:{s}px;height:{s}px;border-radius:50%;background:{c};opacity:{o}"></div>'
        for x, y, s, c, o in [(90, 80, 6, "#FFF8F0", 1), (170, 360, 5, "#FFF8F0", .7), (40, 250, 4, "#FFB27A", 1), (960, 300, 6, "#FFEAA7", 1),
                              (1020, 180, 4, "#FFF8F0", .7), (880, 430, 4, "#FFF8F0", 1), (520, 40, 4, "#FFF8F0", .8), (300, 470, 4, "#FFB27A", 1)])
    out.append(("05_meadows", "radial-gradient(ellipse 100% 70% at 50% 100%,#8A3B2E 0%,#3E1E2C 55%,#1A1020 100%)",
                stars + fx("firefly", 60, 430, 44) + fx("sparkle", 990, 420, 44) + fx("star", 880, 40, 40)
                + '<div style="position:absolute;left:-160px;top:1720px;width:1400px;height:500px;border-radius:50%;background:#24121C"></div>'
                + head("8 meadows<br>to explore", "From sunny fields to a firelit fen", "#FFF8F0")
                + card(r("05_frost_orchard"), -110, 660, 0.58, 56, -7, SHADOW_DARK)
                + card(r("05_lantern_meadow"), 548, 660, 0.58, 56, 7, SHADOW_DARK)
                + card(r("05_ember_fen"), 175, 500, 0.661, 62, 0, "0 18px 0 rgba(0,0,0,0.3),0 40px 90px rgba(0,0,0,0.45)")
                + zoom(r("05_starfall_glade"), 760, 1500, 290, ZOOM["05_starfall_glade"][0], ZOOM["05_starfall_glade"][1], 0.55, "#1E1A40")
                + sprite("comet_sprig_t3", 120, 1770, 150, -6)))
    # 6 — Level Path (kao CD 05: nebo s oblacima).
    cloud = lambda x, y, o=1.0: (  # noqa: E731
        f'<div style="position:absolute;left:{x}px;top:{y}px;width:200px;height:96px;opacity:{o}">'
        '<div style="position:absolute;left:0;top:36px;width:76px;height:60px;border-radius:50%;background:#FFFFFF"></div>'
        '<div style="position:absolute;left:44px;top:0;width:100px;height:96px;border-radius:50%;background:#FFFFFF"></div>'
        '<div style="position:absolute;left:118px;top:32px;width:82px;height:64px;border-radius:50%;background:#FFFFFF"></div></div>')
    out.append(("06_levels", "linear-gradient(180deg,#E2F2FA 0%,#B8E0F5 100%)",
                cloud(-40, 60) + cloud(920, 330) + cloud(-60, 1000, 0.9) + hills("#C3E3A6", "#B0D991")
                + fx("sparkle", 970, 900, 44) + fx("petal", 974, 1240, 40, 40)
                + head("25 levels in<br>every meadow", "Chests and rewards along the way")
                + card(r("06_levels"), 154, 480)
                + sprite("frost_snowdrop_t3", -18, 1722, 170, -6) + sprite("ice_crocus_t3", 920, 1722, 168, 6)))
    # 7 — Endless (kao CD 06: jantar).
    out.append(("07_endless", "linear-gradient(180deg,#FBE7D0 0%,#EDBE8E 100%)",
                hills("#E5B07E", "#D9A06C")
                + fx("petal2", 70, 96, 40, -30) + fx("petal", 974, 110, 42, 40) + fx("petal", 970, 760, 44, -20)
                + fx("petal2", 60, 1060, 40, 50) + fx("petal", 968, 1300, 38, 80)
                + head("Beat<br>your best", "An Endless run in every meadow")
                + card(r("07_endless"), 154, 480)
                + sprite("maple_aster_t3", -18, 1722, 174, -6) + sprite("amber_magnolia_t3", 920, 1722, 168, 6)))
    # 8 — Bloom Album (kao CD 07: lavanda).
    out.append(("08_album", "linear-gradient(180deg,#F1E6FF 0%,#D4A5FF 100%)",
                hills("#C79AF5", "#BA8BEE")
                + fx("sparkle", 70, 100, 40) + fx("star", 984, 96, 36) + fx("sparkle", 60, 620, 46)
                + fx("starpetal", 974, 700, 44) + fx("star", 84, 960, 34)
                + head("Fill your<br>Bloom Album", "Find every flower in every meadow")
                + card(r("08_album"), 154, 480)
                + sprite("lunar_orchid_t3", -18, 1722, 174, -6) + sprite("nova_bloom_t3", 920, 1722, 168, 6)))
    # Završni kadar videa (nije Play screenshot): hero Pip, ime igre, fair poruka.
    out.append(("endcard", "linear-gradient(180deg,#E6F4D8 0%,#BFE2A8 100%)",
                hills("#B1DB95", "#A3D287")
                + fx("petal", 80, 300, 52, -20) + fx("sparkle", 940, 260, 56) + fx("petal2", 960, 1180, 44, 30)
                + fx("sparkle", 90, 1240, 44) + fx("star", 860, 520, 40)
                + f'<img src="{rel(SRC)}/hero_pip/hero_pip_crystal_peony_disc.png" style="position:absolute;left:190px;top:560px;width:700px;height:auto">'
                + '<div style="position:absolute;left:60px;right:60px;top:1330px;display:flex;flex-direction:column;align-items:center;gap:26px;text-align:center;color:#2D3436">'
                + '<div style="font-size:132px;font-weight:900;line-height:0.98;letter-spacing:-3px">Merge Meadow</div>'
                + '<div style="font-size:58px;font-weight:800">No energy. No timers.</div></div>'
                + sprite("clover_t3", -10, 1730, 176, -6) + sprite("crystal_peony_t3", 910, 1716, 176, 6)))
    return out


# Sredina uvećanog detalja u sirovom kadru (podešeno po kadrovima iz store_video.gd).
ZOOM = {
    "01_run": (540, 1500),
    "02_merge": (640, 600),
    "03_bloom": (430, 560),
    "04_home": (540, 1674),
    "05_starfall_glade": (540, 1300),
}


def edge() -> Path:
    for p in EDGE:
        if p.exists():
            return p
    sys.exit("Edge (msedge.exe) nije pronađen — otvori HTML iz marketing/store-media/k3/html/ i snimi ručno.")


def render(html: Path, png: Path, profile: str) -> None:
    tmp = png.with_suffix(".tmp.png")
    cmd = [str(edge()), "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
           "--disable-extensions", f"--user-data-dir={profile}", "--force-device-scale-factor=1",
           "--window-size=1080,1920", "--virtual-time-budget=4000", f"--screenshot={tmp}", html.as_uri()]
    subprocess.run(cmd, check=True, capture_output=True, timeout=120)
    img = Image.open(tmp)
    if img.size != (1080, 1920):
        sys.exit(f"{png.name}: Edge dao {img.size}, treba 1080x1920")
    img.convert("RGB").save(png, optimize=True)
    tmp.unlink()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--raw", default=str(REPO / "marketing" / "store-media" / "work" / "raw"))
    ap.add_argument("--html-only", action="store_true")
    ap.add_argument("--only", default="", help="samo ovi kadrovi, npr. 03_bloom,04_no_energy")
    a = ap.parse_args()
    raw = Path(a.raw).resolve()
    HTML_DIR.mkdir(parents=True, exist_ok=True)
    font = rel(SRC / "fonts" / "Nunito-Variable.ttf")
    profile = tempfile.mkdtemp(prefix="mm_k3_edge_")
    try:
        for name, bg, body in frames(raw):
            html = HTML_DIR / f"{name}.html"
            html.write_text(PAGE.format(font=font, bg=bg, body=body), encoding="utf-8")
            if a.html_only or (a.only and name not in a.only.split(",")):
                continue
            png = OUT / f"{name}.png"
            render(html, png, profile)
            print(f"{png.relative_to(REPO)}  {Image.open(png).size}  {png.stat().st_size // 1024} KB")
    finally:
        shutil.rmtree(profile, ignore_errors=True)


if __name__ == "__main__":
    main()
