"""Merge Meadow — ambijent petlje (sinteza) + sekcija "ambience" u katalogu.

Pokretanje iz roota repoa:
    python scripts/audio/ambience_gen.py              # sve petlje koje igra pušta + katalog
    python scripts/audio/ambience_gen.py --measure    # samo izmjeri fajlove (i prave) i upiši db
    python scripts/audio/ambience_gen.py --with-off   # i isključene (proba / slušanje), s "pending"
Pa import (headless, --import).

Za razliku od efekata (sfx_gen.py, WAV) ambijent je dugačka petlja: OGG mono 24 kHz q3, isto
kodiranje kao muzika (music_gen.ENCODE), šav bez skoka (music_gen.loop_layer). Glasnoća:
`lufs` = izmjereno u fajlu (ffmpeg ebur128), `db` = pomak do ciljne glasnoće petlje (TARGET).
Svira na busu Music (Music slider i mute ga vode), ispod muzike.

Prvi ambijent je za UI redizajn (Shop → lista sezona). Vlasnik ga je isključio (P3,
plan-ugradnje.md § 6.8), pa od koraka UZ (2027-01) nije u igri ni u katalogu: unos ima "off" i
generator ga preskače. `--with-off` ga napravi s "pending" (za slušanje ili mockup `?amb=1`); kapija
(release-check, N-07) tada ne pušta build za produkciju dok ga igra ne pušta. Ambijent vrta po
sezoni (I2, plan-zvuka.md § 4) kasnije može ići ovdje, u isti folder i sekciju.
"""
import json
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import instruments as I  # noqa: E402
from dsp import SR, lowpass, highpass, mix, normalize, write_wav  # noqa: E402
from music_gen import ENCODE, lufs, loop_layer  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "game", "assets", "audio", "ambience")
CATALOG = os.path.join(ROOT, "game", "data", "audio", "sounds.json")
RES_DIR = "res://assets/audio/ambience/"

# Ciljna glasnoća petlje (LUFS u mono fajlu poslije db). Home tema je −24 → ovaj ambijent je
# ~14 dB ispod muzike: čuje se tek u tišini između fraza. I2 (plan-zvuka § 4.2) koristi −18 … −8
# dB ispod teme; −14 je sredina.
TARGET = {"ui": -38.0}


def a_shop_seasons(sec):
    """Lista sezona u Shopu: tih povjetarac, rijetko šuštanje trave i dvije-tri iskre.
    Bez tonova (nema sudara s home temom bilo koje sezone) i bez životinja (lista je svih sezona)."""
    xf = 1.5
    air = loop_layer(I.wind(sec + xf, seed=171, cutoff=700, cycles=2), sec, xf)
    grass = I.leaves(sec, seed=173, gusts=3, level=0.05)
    twinkle = I.sparkles(sec, seed=175, rate=0.18, lo=3200, hi=6000, level=0.022)
    out = mix((air, 0, 1.0), (grass, 0, 1.0), (twinkle, 0, 1.0))
    return loop_filter(out, lambda s: lowpass(highpass(s, 120.0), 9000.0))


def loop_filter(sig, fn):
    """Filter preko šava: filtrira dvije kopije petlje i vrati drugu (stanje filtera je tada
    „ugrijano" krajem petlje) — inače filter na početku kreće od nule i šav klikne."""
    n = len(sig)
    return fn(list(sig) + list(sig))[n:]


# id: (funkcija, fajl, dužina s, kategorija, dodatna polja). "off" = isključen (razlog); ide samo uz
# --with-off, i tada s "pending".
AMBIENCE = {
    "amb_shop_seasons": (a_shop_seasons, "shop_seasons.ogg", 20.0, "ui",
                         {"off": "P3: vlasnik isključio ambijent Shopa", "optional": True,
                          "where": "Shop → Seasons, lista sezona (UI redizajn)"}),
}


def load_catalog():
    with open(CATALOG, encoding="utf-8") as f:
        return json.load(f)


def save_catalog(cat):
    with open(CATALOG, "w", encoding="utf-8", newline="\n") as f:
        json.dump(cat, f, ensure_ascii=False, indent=1)


def main():
    args = sys.argv[1:]
    measure = "--measure" in args
    with_off = "--with-off" in args
    os.makedirs(OUT_DIR, exist_ok=True)
    cat = load_catalog()
    amb = cat.setdefault("ambience", {})
    for aid, (fn, fname, sec, kind, extra) in AMBIENCE.items():
        off = extra.get("off")
        if off and not with_off:
            # Isključen: nije u igri ni u katalogu (fajl iz game/ obriši ručno, git rm).
            amb.pop(aid, None)
            print(f"{aid:20s} off ({off}) — nije u katalogu; --with-off ga napravi")
            continue
        extra = {k: v for k, v in extra.items() if k != "off"}
        if off:
            extra["pending"] = "off"
        entry = amb.get(aid, {})
        out = os.path.join(OUT_DIR, fname)
        if entry.get("source") != "real" and not measure:
            sig = normalize(fn(sec), -1.0)
            fd, tmp = tempfile.mkstemp(suffix=".wav")
            os.close(fd)
            write_wav(tmp, sig)
            subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", tmp] + ENCODE + [out], check=True)
            os.remove(tmp)
            entry = {"file": RES_DIR + fname, "source": "synth", "loop": True, "bus": "Music", "cat": kind,
                     "sec": round(len(sig) / SR, 2)}
            entry.update(extra)
        loud = lufs(out)
        entry["lufs"] = loud
        entry["db"] = round(TARGET[kind] - loud, 1)
        amb[aid] = entry
        print(f"{aid:20s} {entry['sec']:5.1f}s  {loud} LUFS  db {entry['db']:+.1f}  {os.path.getsize(out) // 1024} KB")
    if not amb:
        cat.pop("ambience", None)
    save_catalog(cat)
    print("catalog:", CATALOG, len(amb), "ambience")


if __name__ == "__main__":
    main()
