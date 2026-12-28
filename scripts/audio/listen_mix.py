"""Merge Meadow — offline miks za slušanje (odluke vlasnika o zvuku redizajna), bez Godota.

Ništa ne pušta na zvučnike: računa miks kao igra i zapiše MP3 koji vlasnik pusti kad hoće.

    python scripts/audio/listen_mix.py                 # svi fajlovi
    python scripts/audio/listen_mix.py --only z2,s2    # samo neki (prefiks imena)
    python scripts/audio/listen_mix.py --json out.json # i mjerenja u JSON
    python scripts/audio/listen_mix.py --sheet docs/04-experience/ui-redesign/slusanje/slusanje-talasi.png

Izlaz: docs/04-experience/ui-redesign/slusanje/<pitanje>_<ime>.mp3 (mono, 112 kb/s, ≤ 1 MB).
Tabela opcija i mjerenja: docs/04-experience/ui-redesign/slusanje/slusanje.md.
Mjeri (ffmpeg ebur128, dual mono): cijeli fajl I / M max / TP; po opciji M max i TP, muzika sama, i
„fokus" = samo zvuk o kojem je pitanje (isti glasovi, bez ostalih efekata i muzike).

Pravila (kao igra, nijedan broj nije izmišljen):
  efekat   AudioManager.play (game/scripts/autoload/audio_manager.gd:221): cooldown po grupi ili id-u,
           slučajan fajl iz "files", pitch = rand(pitch) × 2^(polutoni/12) (lanac: step izvana ili
           prozor), glasnoća = "db" iz kataloga + volume_db, pool od 12 glasova, isti zvuk najviše
           "max" (default 2) — krade se onaj koji najduže svira, bez slobodnog glasa najstariji;
           "duck" utiša muziku (tween 0,06 s dolje, pola `hold` drži, pola vraća).
  busovi   Settings default (ui_settings.gd:153): Music 80 → linear_to_db(0,8²) = −3,9 dB, SFX 100 → 0 dB.
  muzika   tema `country_bloom_home` (prva sezona; hub = Home / Shop / Journal), "db" iz kataloga + duck.
  master   AudioEffectHardLimiter, ceiling −1 dB (default_bus_layout.tres).
  mono     igra svira mono fajl na oba kanala; mjerenje je zato „dual mono" (+3 dB kao snimak iz
           igre u zvuk-izvjestaj.md), da su brojevi uporedivi s tim snimkom.
Redoslijed i vremena događaja su iz logova rendera mockupa (`*_sfx.json`, Sfx.log kita) — izvor
je naveden uz svaki segment. Za ono što mockup još nema (L1 „pop", S2 fanfara, B1 C) vremena su
iz igre / speca, takođe navedena.

Treba: numpy, ffmpeg (libmp3lame) u PATH-u.
"""
import argparse
import json
import math
import os
import random
import re
import subprocess
import sys
import tempfile
import wave
import zlib

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CATALOG = os.path.join(ROOT, "game", "data", "audio", "sounds.json")
OUT_DIR = os.path.join(ROOT, "docs", "04-experience", "ui-redesign", "slusanje")
SR = 44100

POOL = 12                              # audio_manager.gd: POOL_SIZE
MUSIC_BUS_DB = 20.0 * math.log10(0.8 * 0.8)   # ui_settings.gd: volume_db(80) = linear_to_db(k²)
SFX_BUS_DB = 0.0                       # Settings default 100
LIMIT_DB = -1.0                        # MasterLimiter ceiling_db
LIMIT_RELEASE = 0.1                    # AudioEffectHardLimiter release (default 0,1 s)
MUSIC_ID = "country_bloom_home"
MUSIC_OFFSET = 4.0                     # svaki segment kreće s istog mjesta teme (iste podloge za A / B)
LEAD_MUSIC = 0.8                       # muzika prije prvog zvuka (da se čuje nivo podloge)
LEAD_SOLO = 0.25
FADE_IN, FADE_OUT = 0.15, 0.35         # samo pakovanje segmenta (nije igra)
GAP = 1.0                              # tišina između opcija
BITRATE = "112k"


# ── katalog i fajlovi ────────────────────────────────────────────────────────

def load_catalog():
    with open(CATALOG, encoding="utf-8") as f:
        return json.load(f)


_cache = {}


def res_path(res):
    return os.path.join(ROOT, "game", res.replace("res://", ""))


def load_wav(res):
    if res in _cache:
        return _cache[res]
    with wave.open(res_path(res), "rb") as w:
        n, ch, sw, sr = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    assert sw == 2 and sr == SR, f"{res}: {sw * 8}-bit {sr} Hz"
    a = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    if ch == 2:
        a = a.reshape(-1, 2).mean(axis=1)
    _cache[res] = a
    return a


def load_music(res):
    """OGG teme → mono float 44,1 kHz (ffmpeg dekodira; tema je u fajlu 24 kHz)."""
    key = ("music", res)
    if key in _cache:
        return _cache[key]
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", res_path(res), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                       capture_output=True, check=True)
    a = np.frombuffer(r.stdout, dtype="<f4").astype(np.float64)
    _cache[key] = a
    return a


# ── AudioManager (efekti) ────────────────────────────────────────────────────

class Sfx:
    """Ista pravila kao AudioManager.play / _chain_semis / _voice_for. Vrijeme u sekundama."""

    def __init__(self, cat, seed):
        self.sfx = cat["sfx"]
        self.seed = seed
        self.last = {}
        self.chain = {}
        self.voices = []        # {id, start, end, cut, res, rate, gain}
        self.ducks = []         # (t, amount_db, hold)
        self.log = []

    def _playing(self, v, t):
        return v["start"] <= t < min(v["end"], v["cut"])

    def play(self, t, sid, step=-1, vol=0.0, duck=True):
        d = self.sfx[sid]
        key = str(d.get("group", sid))
        if (t - self.last.get(key, -1e9)) * 1000.0 < int(d.get("cooldown_ms", 0)):
            self.log.append({"t": t, "id": sid, "dropped": "cooldown"})
            return
        self.last[key] = t
        files = d["files"]
        # slučajnost (fajl, pitch) vezana za događaj: isti zvuk u isto vrijeme ima isti pitch u svakoj opciji,
        # pa se opcije razlikuju samo u onome o čemu je pitanje
        rng = random.Random(zlib.crc32(f"{self.seed}|{t:.4f}|{sid}".encode()))
        res = files[rng.randrange(len(files))]
        semis = 0.0
        ch = d.get("chain")
        if ch:
            mx = int(ch.get("max_steps", 6))
            if step >= 0:
                k = min(step, mx)
            else:
                st = self.chain.get(sid, (-1e9, -1))
                k = st[1] + 1 if (t - st[0]) * 1000.0 <= int(ch.get("window_ms", 600)) else 0
                k = min(k, mx)
                self.chain[sid] = (t, k)
            semis = float(k * int(ch.get("step", 1)))
        pr = d.get("pitch", [1.0, 1.0])
        rate = rng.uniform(float(pr[0]), float(pr[1])) * 2.0 ** (semis / 12.0)
        # _voice_for: isti zvuk ≥ max → ukradi onaj koji najduže svira; inače slobodan; inače najstariji
        active = [v for v in self.voices if self._playing(v, t)]
        same = [v for v in active if v["id"] == sid]
        if len(same) >= max(1, int(d.get("max", 2))):
            min(same, key=lambda v: v["start"])["cut"] = t
        elif len(active) >= POOL:
            min(active, key=lambda v: v["start"])["cut"] = t
        n = len(load_wav(res))
        gain = float(d.get("db", 0.0)) + vol
        self.voices.append({"id": sid, "start": t, "end": t + n / SR / rate, "cut": 1e9, "res": res,
                            "rate": rate, "gain": gain})
        self.log.append({"t": round(t, 3), "id": sid, "gain": round(gain, 1), "rate": round(rate, 4),
                         "semis": semis})
        if duck and "duck" in d:
            self.ducks.append((t, float(d["duck"][0]), float(d["duck"][1])))

    def render(self, n, only=None):
        out = np.zeros(n)
        for v in self.voices:
            if only is not None and v["id"] not in only:
                continue
            src = load_wav(v["res"])
            m = int(math.ceil(len(src) / v["rate"]))
            y = np.interp(np.arange(m) * v["rate"], np.arange(len(src)), src, right=0.0)
            i0 = int(round(v["start"] * SR))
            stop = min(m, int(round((v["cut"] - v["start"]) * SR)) if v["cut"] < 1e8 else m, n - i0)
            if stop > 0:
                out[i0:i0 + stop] += y[:stop] * 10.0 ** ((v["gain"] + SFX_BUS_DB) / 20.0)
        return out


def duck_env(ducks, n):
    """AudioManager.duck: tween 0,06 s do amount, interval hold/2, pa hold/2 nazad na 0 (dB).
    Novi duck ubije stari tween i kreće od trenutne vrijednosti."""
    t = np.arange(n) / SR
    env = np.zeros(n)
    ducks = sorted(ducks)

    def value(t0, v0, amt, hold, x):
        a = 0.06
        h = hold * 0.5
        r = hold * 0.5
        dt = x - t0
        return np.where(dt < a, v0 + (amt - v0) * np.clip(dt / a, 0, 1),
                        np.where(dt < a + h, amt, np.where(dt < a + h + r, amt * (1 - (dt - a - h) / r), 0.0)))

    v_now = 0.0
    for i, (t0, amt, hold) in enumerate(ducks):
        t1 = ducks[i + 1][0] if i + 1 < len(ducks) else 1e9
        sel = (t >= t0) & (t < t1)
        env[sel] = value(t0, v_now, amt, hold, t[sel])
        if i + 1 < len(ducks):
            v_now = float(value(t0, v_now, amt, hold, np.array([t1]))[0])
    return env


def limiter(x):
    """Hard limiter na −1 dBFS: gain = min(1, ceiling/|x|), 1,5 ms unaprijed, otpuštanje 0,1 s."""
    c = 10.0 ** (LIMIT_DB / 20.0)
    need = np.minimum(1.0, c / np.maximum(np.abs(x), 1e-12))
    hits = int(np.sum(need < 1.0))
    if hits == 0:
        return x, 0
    look = int(0.0015 * SR)
    padded = np.concatenate([need, np.ones(look)])
    g_req = np.lib.stride_tricks.sliding_window_view(padded, look + 1).min(axis=1)[:len(x)]
    g = np.empty_like(g_req)
    rel = math.exp(-1.0 / (LIMIT_RELEASE * SR))
    cur = 1.0
    for i, r in enumerate(g_req):
        cur = r if r < cur else r + (cur - r) * rel
        g[i] = cur
    return x * g, hits


# ── segmenti ─────────────────────────────────────────────────────────────────

def render_segment(cat, seg, seed):
    """Jedna opcija: (signal, muzika sama, log, pomak prvog zvuka)."""
    music = seg.get("music", True)
    lead = LEAD_MUSIC if music else LEAD_SOLO
    n = int(round((lead + seg["dur"]) * SR))
    sx = Sfx(cat, seed)
    for ev in sorted(seg["events"], key=lambda e: e[0]):
        t, sid = ev[0], ev[1]
        o = ev[2] if len(ev) > 2 else {}
        sx.play(lead + t, sid, o.get("step", -1), o.get("vol", 0.0), o.get("duck", True))
    fx = sx.render(n)
    focus = sx.render(n, set(seg["focus"])) if seg.get("focus") else None
    bed = np.zeros(n)
    if music:
        m = cat["music"][MUSIC_ID]
        src = load_music(m["file"])
        i0 = int(MUSIC_OFFSET * SR)
        idx = (np.arange(n) + i0) % len(src)
        env_db = float(m.get("db", 0.0)) + MUSIC_BUS_DB + duck_env(sx.ducks, n)
        bed = src[idx] * 10.0 ** (env_db / 20.0)
        fi, fo = int(FADE_IN * SR), int(FADE_OUT * SR)
        bed[:fi] *= np.linspace(0, 1, fi)
        bed[-fo:] *= np.linspace(1, 0, fo)
    return fx + bed, bed, focus, sx.log, lead


def ebur(sig_or_path):
    """(M max, I, TP) — ffmpeg ebur128, dual mono (kao snimak Master busa iz igre)."""
    tmp = None
    if isinstance(sig_or_path, str):
        path = sig_or_path
    else:
        sig = sig_or_path
        pad = max(0, int(0.5 * SR) - len(sig))
        if pad:
            sig = np.concatenate([sig, np.zeros(pad)])
        fd, tmp = tempfile.mkstemp(suffix=".wav")
        os.close(fd)
        write_wav(tmp, sig, floating=True)
        path = tmp
    try:
        r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-v", "verbose", "-i", path, "-af",
                            "ebur128=peak=true:dualmono=true:framelog=verbose", "-f", "null", "-"],
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
    finally:
        if tmp:
            os.remove(tmp)
    log = r.stderr
    ms = [float(x) for x in re.findall(r"\bM:\s*(-?[\d.]+)", log)]
    integ = re.search(r"Integrated loudness:\s*\n\s*I:\s*(-?[\d.]+)", log)
    tp = re.search(r"True peak:\s*\n\s*Peak:\s*(-?[\d.]+)", log)
    return (max(ms) if ms else float("-inf"), float(integ.group(1)) if integ else float("-inf"),
            float(tp.group(1)) if tp else float("-inf"))


def write_wav(path, sig, floating=False):
    if floating:
        data = np.asarray(sig, dtype="<f4").tobytes()
        with open(path, "wb") as f:
            f.write(b"RIFF" + (36 + len(data)).to_bytes(4, "little") + b"WAVE")
            f.write(b"fmt " + (16).to_bytes(4, "little") + (3).to_bytes(2, "little") + (1).to_bytes(2, "little"))
            f.write(SR.to_bytes(4, "little") + (SR * 4).to_bytes(4, "little") + (4).to_bytes(2, "little")
                    + (32).to_bytes(2, "little"))
            f.write(b"data" + len(data).to_bytes(4, "little") + data)
        return
    pcm = (np.clip(sig, -1.0, 1.0) * 32767.0).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


# ── šta se sluša ─────────────────────────────────────────────────────────────
# (t, id, {step, vol, duck}) — t od prvog zvuka segmenta.

# Journal mockup, uzimanje-nagrade_sfx.json (claude/mock-journal-b1da3d): claim + Collect N
def _ticks(t0):
    return [(t0 + 0.045 * i, "reward_tick") for i in range(6)]   # ScatterBurst: komad po 45 ms, lanac


# Shop Seasons mockup, shop_seasons_demo_sfx.json (claude/mock-shop-seasons-d6f2bf, app.js state "demo"),
# 3,1 s → 10,4 s: tap na karticu → pop-up (field_open), bina T2/T3, tap na Pipa (pip_pop), tap na čip cvijeta
# (ui_tap) → bina T2/T3, ručni tap na tier (ui_tab, bina tiha), tap na cvijet polja (ui_tap) → bina T2/T3.
SEASON_POPUP = [(0.0, "field_open"), (1.01, "bloom_step", {"step": 1}), (1.46, "bloom_step", {"step": 2}),
                (2.4, "pip_pop"), (3.6, "ui_tap"), (4.05, "bloom_step", {"step": 1}),
                (4.5, "bloom_step", {"step": 2}), (5.1, "ui_tab"), (5.9, "ui_tap"),
                (6.35, "bloom_step", {"step": 1}), (6.8, "bloom_step", {"step": 2})]

# Boosters mockup, merge-hint_sfx.json (claude/mock-shop-boosters-cf6204): jedan krug pregleda
# Merge Hinta (L = 10 s, arena.js hintScenario + planLoop), od trenutka kad se sheet otvori.
HINT_LOOP = [(0.0, "pour")] + [(0.42 + 0.04 * i, "seed_land") for i in range(10)] + [
    (1.0, "seed_pick"), (1.933, "muncher_chomp"), (2.183, "muncher_chomp"), (2.2, "merge", {"step": 0}),
    (3.05, "seed_pick"), (4.15, "merge_t3"), (4.15, "muncher_freeze"), (4.37, "crystal_fly"),
    (5.15, "muncher_thaw"), (5.517, "muncher_chomp"), (5.767, "muncher_chomp"), (8.6, "muncher_yawn"),
    (9.1, "vacuum"), (9.2, "vacuum"), (9.3, "vacuum")]
HINT_L = 10.0
HINT_IDS = sorted({e[1] for e in HINT_LOOP})


def _loop(events, at, vol=0.0, duck=True):
    out = []
    for e in events:
        o = dict(e[2]) if len(e) > 2 else {}
        o["vol"] = vol
        o["duck"] = duck
        out.append((at + e[0], e[1], o))
    return out


FILES = [
    {"name": "z1_novi_zvukovi", "q": "Z1", "title": "Četiri nova zvuka: svaki sam, pa u kontekstu mockupa",
     "segments": [
         {"key": "1", "label": "Okret stranice (`journal_page`) — sam", "music": False, "dur": 0.8,
          "events": [(0.0, "journal_page")]},
         {"key": "2", "label": "Okret stranice — Journal, 4 okreta (swipe) uz muziku", "dur": 5.0,
          "src": "prijelaz-sezona_sfx.json 1,0–5,4 s", "focus": ["journal_page"],
          "events": [(0.0, "journal_page"), (1.4, "journal_page"), (2.9, "journal_page"), (4.4, "journal_page")]},
         {"key": "3", "label": "Poglavlje sezone (`journal_season`) — samo", "music": False, "dur": 1.2,
          "events": [(0.0, "journal_season")]},
         {"key": "4", "label": "Poglavlje — segment Seasons (`ui_tab`), red sezone → poglavlje, pa jedan okret",
          "dur": 4.0, "src": "prijelaz-sezona_sfx.json 6,8–9,9 s", "focus": ["journal_season"],
          "events": [(0.0, "ui_tab"), (1.5, "journal_season"), (3.1, "journal_page")]},
         {"key": "5", "label": "„Collect N” (`collect_all`) — sam", "music": False, "dur": 1.3,
          "events": [(0.0, "collect_all")]},
         {"key": "6", "label": "„Collect N” — prvo jedan claim (`seed_pick` + `gift`, 6 × `reward_tick`), pa Collect N "
                              "(`collect_all`, 6 × `reward_tick`)", "dur": 4.3,
          "src": "uzimanje-nagrade_sfx.json 1,0–4,0 s", "focus": ["collect_all"],
          "events": [(0.0, "seed_pick"), (0.0, "gift")] + _ticks(0.56) + [(2.2, "collect_all")] + _ticks(2.76)},
         {"key": "7", "label": "Rast cvijeta (`bloom_step`) — T2 pa T3, sam", "music": False, "dur": 1.0,
          "events": [(0.0, "bloom_step", {"step": 1}), (0.45, "bloom_step", {"step": 2})]},
         {"key": "8", "label": "Rast cvijeta — pop-up sezone: otvaranje (`field_open`), T2/T3, tap na Pipa (`pip_pop`), "
                              "tap na čip cvijeta (`ui_tap`), T2/T3",
          "dur": 5.2, "src": "shop_seasons_demo_sfx.json 3,1–8,3 s", "focus": ["bloom_step"], "events": SEASON_POPUP[:7]},
     ]},
    {"name": "z2_bina_bloom_step", "q": "Z2", "title": "Bina pop-upa sezone uz tap: s `bloom_step` i bez",
     "segments": [
         {"key": "A", "label": "A — zadržati: `bloom_step` na T2 i T3", "dur": 7.6,
          "src": "shop_seasons_demo_sfx.json 3,1–10,4 s", "focus": ["bloom_step"], "events": SEASON_POPUP},
         {"key": "B", "label": "B — bina tiha (isti tapovi, bez `bloom_step`)", "dur": 7.6,
          "events": [e for e in SEASON_POPUP if e[1] != "bloom_step"]},
     ]},
    {"name": "s2_sezona_postane_tvoja", "q": "S2",
     "title": "Kupovina sezone za coine: samo coini (A) ili coini + fanfara 0,3 s kasnije (B); besplatno danas za poređenje",
     "segments": [
         {"key": "A", "label": "A — kupovina kao danas: tap na cijenu (`ui_tap`), potvrda → `coins_spend`, Pip sleti "
                              "(`pip_land`)", "dur": 3.8, "src": "shop_seasons_demo_sfx.json 10,9–12,5 s", "focus": ["coins_spend"],
          "events": [(0.0, "ui_tap"), (0.9, "coins_spend"), (1.58, "pip_land")]},
         {"key": "B", "label": "B — isto + `unlock` 0,3 s poslije `coins_spend` (muzika se utiša −9 dB / 1,4 s)",
          "dur": 3.8, "src": "novi-zvukovi.md pitanje 2", "focus": ["unlock"],
          "events": [(0.0, "ui_tap"), (0.9, "coins_spend"), (1.2, "unlock"), (1.58, "pip_land")]},
         {"key": "R", "label": "Poređenje — besplatno otključavanje kao danas: tap (`ui_tap`), potvrda → `unlock` "
                              "(muzika −9 dB / 1,4 s), Pip sleti (`pip_land`)", "dur": 3.8,
          "src": "app.js onButton / complete; season_stage.gd:1077", "focus": ["unlock"],
          "events": [(0.0, "ui_tap"), (0.9, "unlock"), (1.58, "pip_land")]},
     ]},
    {"name": "l1_tap_na_pipa", "q": "L1", "title": "Tap na Pipa u pop-upu izgleda: „pop” (A) ili tiho (B)",
     "segments": [
         {"key": "A", "label": "A — „pop”: pop-up (`ui_open`), Pip proba izgled (`wear`), 3 tapa na Pipa → `pip_pop`",
          "dur": 6.2, "src": "vid-pip_sfx.json 0,8–1,1 s; tapovi kao potpis sig_* (1,3–1,5 s)", "focus": ["pip_pop"],
          "events": [(0.0, "ui_open"), (0.32, "wear"), (1.6, "pip_pop"), (3.2, "pip_pop"), (4.8, "pip_pop")]},
         {"key": "B", "label": "B — tiho (danas): isto, tapovi na 1,6 / 3,2 / 4,8 s bez zvuka", "dur": 6.2,
          "events": [(0.0, "ui_open"), (0.32, "wear")]},
     ]},
    {"name": "j3_poglavlje_ili_okret", "q": "J3",
     "title": "Skok na poglavlje: harfa poglavlja + okret (A) ili samo okret (B)",
     "segments": [
         {"key": "A", "label": "A — oba zvuka: Seasons (`ui_tab`) → poglavlje `journal_season`, swipe `journal_page`, "
                              "tab preko 2+ stranice `journal_season`", "dur": 5.8,
          "src": "prijelaz-sezona_sfx.json; novi-zvukovi.md J4 / J26", "focus": ["journal_season"],
          "events": [(0.0, "ui_tab"), (1.5, "journal_season"), (3.1, "journal_page"), (4.6, "journal_season")]},
         {"key": "B", "label": "B — samo okret: isti tapovi, svuda `journal_page`", "dur": 5.8, "focus": ["journal_page"],
          "events": [(0.0, "ui_tab"), (1.5, "journal_page"), (3.1, "journal_page"), (4.6, "journal_page")]},
     ]},
    {"name": "b1_pregled_boostera", "q": "B1",
     "title": "Pregled Merge Hinta (petlja mini-Arene, 10 s): tiho (A), dva kruga sa zvukom (B), prvi krug −10 dB (C)",
     "segments": [
         {"key": "A", "label": "A — tiho: samo tap na karticu (`ui_tap`) i sheet (`ui_open`), pa dva kruga bez zvuka",
          "dur": 20.4, "src": "merge-hint_sfx.json",
          "events": [(0.0, "ui_tap"), (0.0, "ui_open")]},
         {"key": "B", "label": "B — prva dva kruga sa zvukovima Arene (sipanje, slijetanje, spajanje, T3, Muncher, "
                              "usisavanje); muzika se utiša na T3", "dur": 20.4, "src": "merge-hint_sfx.json",
          "focus": HINT_IDS, "events": [(0.0, "ui_tap"), (0.0, "ui_open")] + _loop(HINT_LOOP, 0.0) + _loop(HINT_LOOP, HINT_L)},
         # C kako ga definiše novi-zvukovi.md pitanje 3: prvi krug, −10 dB, bez ducka muzike (igri treba zastavica)
         {"key": "C", "label": "C — samo prvi krug, svaki zvuk −10 dB, muzika se ne utiša; drugi krug tih", "dur": 20.4,
          "src": "novi-zvukovi.md pitanje 3", "focus": HINT_IDS,
          "events": [(0.0, "ui_tap"), (0.0, "ui_open")] + _loop(HINT_LOOP, 0.0, vol=-10.0, duck=False)},
     ]},
]


def build(cat, spec, scratch):
    parts = []
    beds = []
    rows = []
    pos = 0.0
    seed = sum(ord(c) for c in spec["name"])
    for k, seg in enumerate(spec["segments"]):
        sig, bed, focus, log, lead = render_segment(cat, seg, seed)
        if parts:
            parts.append(np.zeros(int(GAP * SR)))
            beds.append(np.zeros(int(GAP * SR)))
            pos += GAP
        mmax, integ, tp = ebur(sig)
        bed_m = ebur(bed)[0] if np.any(bed) else None
        focus_m = ebur(focus)[0] if focus is not None else None
        rows.append({"key": seg["key"], "label": seg["label"], "start": round(pos, 2),
                     "first_sound": round(pos + lead, 2), "dur": round(len(sig) / SR, 2),
                     "m_max": round(mmax, 1), "tp": round(tp, 1),
                     "music_m_max": None if bed_m is None else round(bed_m, 1),
                     "focus": seg.get("focus"), "focus_m_max": None if focus_m is None else round(focus_m, 1),
                     "music": seg.get("music", True), "src": seg.get("src", ""),
                     "dropped": [e for e in log if e.get("dropped")]})
        parts.append(sig)
        beds.append(bed)
        pos += len(sig) / SR
    mix = np.concatenate(parts)
    music_only = np.concatenate(beds)
    mix, hits = limiter(mix)
    wav = os.path.join(scratch, spec["name"] + ".wav")
    write_wav(wav, mix)
    mp3 = os.path.join(OUT_DIR, spec["name"] + ".mp3")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav, "-ac", "1", "-codec:a", "libmp3lame", "-b:a", BITRATE,
                    "-metadata", f"title=Merge Meadow · {spec['q']} · {spec['title']}", mp3], check=True)
    fm, fi, ftp = ebur(mp3)
    peak = 20.0 * math.log10(max(np.max(np.abs(mix)), 1e-12))
    return {"name": spec["name"], "q": spec["q"], "title": spec["title"], "file": os.path.relpath(mp3, ROOT),
            "sec": round(len(mix) / SR, 2), "kb": round(os.path.getsize(mp3) / 1024, 1),
            "I": round(fi, 1), "M_max": round(fm, 1), "TP": round(ftp, 1), "sample_peak": round(peak, 1),
            "limiter_hits": hits, "segments": rows, "_mix": mix, "_music": music_only}


def sheet(results, path):
    """Talas svakog fajla (RMS po 20 ms, dBFS): siva = miks, zelena = muzika; crte = početak opcija."""
    from PIL import Image, ImageDraw, ImageFont
    W, ROW, PADL, PADR, TOP = 1500, 150, 70, 20, 8
    longest = max(r["sec"] for r in results)
    img = Image.new("RGB", (W, TOP + ROW * len(results)), (250, 250, 247))
    dr = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype("arial.ttf", 13)
        bold = ImageFont.truetype("arialbd.ttf", 14)
    except OSError:
        font = bold = ImageFont.load_default()
    px_s = (W - PADL - PADR) / longest
    for i, r in enumerate(results):
        y0 = TOP + i * ROW
        top, bot = y0 + 24, y0 + ROW - 18
        dr.text((8, y0 + 4), f"{r['name']}.mp3  ·  I {r['I']} LUFS  ·  M max {r['M_max']}  ·  TP {r['TP']} dBTP",
                fill=(30, 30, 30), font=bold)
        for db in (0, -20, -40, -60):
            yy = top + (bot - top) * (-db) / 60.0
            dr.line([(PADL, yy), (W - PADR, yy)], fill=(225, 225, 220))
            dr.text((PADL - 34, yy - 7), f"{db}", fill=(120, 120, 120), font=font)
        win = int(0.02 * SR)
        for sig, col in ((r["_mix"], (150, 150, 150)), (r["_music"], (90, 160, 90))):
            nwin = len(sig) // win
            rms = np.sqrt(np.mean(sig[:nwin * win].reshape(nwin, win) ** 2, axis=1) + 1e-12)
            db = np.clip(20 * np.log10(rms), -60, 0)
            pts = [(PADL + k * 0.02 * px_s, top + (bot - top) * (-d) / 60.0) for k, d in enumerate(db)]
            if col[1] == 150:
                for (x, yv) in pts:
                    dr.line([(x, bot), (x, yv)], fill=col)
            else:
                dr.line(pts, fill=col, width=2)
        for s in r["segments"]:
            x = PADL + s["start"] * px_s
            dr.line([(x, top - 4), (x, bot + 2)], fill=(200, 60, 40), width=2)
            dr.text((x + 3, top - 2), s["key"], fill=(200, 60, 40), font=bold)
            dr.text((x + 3, bot + 2), f"{s['start']:.1f} s", fill=(200, 60, 40), font=font)
        for t in range(0, int(r["sec"]) + 1, 5):
            x = PADL + t * px_s
            dr.line([(x, bot), (x, bot + 3)], fill=(90, 90, 90))
    img = img.quantize(colors=32)
    img.save(path, optimize=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only")
    ap.add_argument("--json")
    ap.add_argument("--sheet", help="PNG: talasi svih fajlova s oznakama opcija")
    a = ap.parse_args()
    cat = load_catalog()
    os.makedirs(OUT_DIR, exist_ok=True)
    only = [x.strip() for x in a.only.split(",")] if a.only else None
    res = []
    with tempfile.TemporaryDirectory() as scratch:
        for spec in FILES:
            if only and not any(spec["name"].startswith(o) for o in only):
                continue
            r = build(cat, spec, scratch)
            res.append(r)
            print(f"{r['name']:28s} {r['sec']:5.1f} s {r['kb']:6.1f} KB  I {r['I']:6.1f}  M max {r['M_max']:6.1f}  "
                  f"TP {r['TP']:5.1f} dBTP  vrh {r['sample_peak']:5.1f} dBFS  limiter {r['limiter_hits']}")
            for s in r["segments"]:
                mus = "" if s["music_m_max"] is None else f"  muzika {s['music_m_max']:6.1f}"
                if s["focus_m_max"] is not None:
                    mus += f"  fokus {s['focus_m_max']:6.1f} ({','.join(s['focus'][:2])}{'…' if len(s['focus']) > 2 else ''})"
                drop = f"  (cooldown: {len(s['dropped'])})" if s["dropped"] else ""
                print(f"   {s['key']:2s} od {s['start']:5.1f} s (zvuk {s['first_sound']:5.1f})  M max {s['m_max']:6.1f}  "
                      f"TP {s['tp']:5.1f}{mus}{drop}")
    if a.sheet and res:
        sheet(res, a.sheet)
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump([{k: v for k, v in r.items() if not k.startswith("_")} for r in res], f, ensure_ascii=False,
                      indent=1)


if __name__ == "__main__":
    sys.exit(main())
