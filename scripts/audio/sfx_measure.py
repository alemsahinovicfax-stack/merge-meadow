"""Merge Meadow — mjerenje efekata bez slušanja (glasnoća, vrh, spektar, slika).

Mjeri efekte iz kataloga onako kako sviraju u igri: fajl × `db` iz kataloga (bus SFX na 0 dB,
Settings default 100), prije Master limitera. Ništa ne pušta na zvučnike.

    python scripts/audio/sfx_measure.py --ids ui_tap,coin               # tabela u konzoli
    python scripts/audio/sfx_measure.py --groups "journal_page:ui_swipe,wear;collect_all:gift,loot_double" \
        --sheet out.png --json out.json                                 # novi zvuk uz srodne, slika

Mjere (po zvuku; varijante se mjere svaka pa prosjek / max):
  st150   najglasnijih 150 ms, K-ponderisano (isto kao sfx_gen.py) + db — cilj kategorije
          (ui −23, soft −21, game −18, reward −16, big −15; minus TRIM gdje postoji)
  M max   ffmpeg ebur128: najveća momentary glasnoća (400 ms), LUFS, mono fajl
  TP      ffmpeg ebur128 true peak (dBTP) poslije `db`
  centr   spektralni centroid (Hz), energija po pojasevima (dB prema ukupnoj)
  napad   ms do vrha ovojnice; rep = ms od vrha do −40 dB
Treba: numpy, Pillow, ffmpeg u PATH-u.
"""
import argparse
import json
import math
import os
import re
import subprocess
import sys
import tempfile
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sfx_gen import CATALOG, ROOT, TARGET, TRIM, short_term_db  # noqa: E402

SR = 44100
BANDS = [(45, 200), (200, 500), (500, 1000), (1000, 2000), (2000, 4000), (4000, 8000), (8000, 11025)]


def read_wav(path):
    with wave.open(path, "rb") as w:
        n, ch, sw, sr = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    if sw != 2:
        raise ValueError(f"{path}: {sw * 8}-bit (mjeri se samo 16-bit)")
    a = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    if ch == 2:
        a = a.reshape(-1, 2).mean(axis=1)
    if sr != SR:
        raise ValueError(f"{path}: {sr} Hz (očekivano {SR})")
    return a


def write_float_wav(path, sig):
    """32-bit float WAV (bez klipovanja) za ffmpeg."""
    data = np.asarray(sig, dtype="<f4").tobytes()
    with open(path, "wb") as f:
        f.write(b"RIFF" + (36 + len(data)).to_bytes(4, "little") + b"WAVE")
        f.write(b"fmt " + (16).to_bytes(4, "little") + (3).to_bytes(2, "little") + (1).to_bytes(2, "little"))
        f.write(SR.to_bytes(4, "little") + (SR * 4).to_bytes(4, "little") + (4).to_bytes(2, "little") + (32).to_bytes(2, "little"))
        f.write(b"data" + len(data).to_bytes(4, "little") + data)


def ebur128(sig):
    """(momentary max LUFS, integrated LUFS, true peak dBTP) preko ffmpeg ebur128. Kratke zvukove
    dopuni tišinom do 0,5 s (ebur128 treba bar jedan 400 ms prozor)."""
    pad = max(0, int(0.5 * SR) - len(sig))
    s = np.concatenate([sig, np.zeros(pad)]) if pad else sig
    fd, tmp = tempfile.mkstemp(suffix=".wav")
    os.close(fd)
    try:
        write_float_wav(tmp, s)
        # framelog=verbose ispisuje M/S po okviru tek na nivou loga „verbose"
        r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-v", "verbose", "-i", tmp, "-af",
                            "ebur128=peak=true:framelog=verbose", "-f", "null", "-"],
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
    finally:
        os.remove(tmp)
    log = r.stderr
    ms = [float(x) for x in re.findall(r"\bM:\s*(-?[\d.]+|-inf)", log) if x != "-inf"]
    mmax = max(ms) if ms else float("-inf")
    integ = re.search(r"Integrated loudness:\s*\n\s*I:\s*(-?[\d.]+|-inf)", log)
    tp = re.search(r"True peak:\s*\n\s*Peak:\s*(-?[\d.]+|-inf)", log)
    return mmax, (float(integ.group(1)) if integ and integ.group(1) != "-inf" else float("-inf")), \
        (float(tp.group(1)) if tp and tp.group(1) != "-inf" else float("-inf"))


def spectrum(sig):
    n = 4096
    if len(sig) < n:
        sig = np.concatenate([sig, np.zeros(n - len(sig))])
    win = np.hanning(n)
    hop = n // 4
    acc = np.zeros(n // 2 + 1)
    for i in range(0, len(sig) - n + 1, hop):
        acc += np.abs(np.fft.rfft(sig[i:i + n] * win)) ** 2
    f = np.fft.rfftfreq(n, 1.0 / SR)
    tot = acc.sum() + 1e-20
    bands = []
    for lo, hi in BANDS:
        m = (f >= lo) & (f < hi)
        bands.append(10 * math.log10(acc[m].sum() / tot + 1e-12))
    centroid = float((f * acc).sum() / tot)
    return centroid, bands


def envelope_times(sig):
    a = np.abs(sig)
    w = int(0.005 * SR)
    env = np.convolve(a, np.ones(w) / w, mode="same")
    pk = int(np.argmax(env))
    top = env[pk] + 1e-12
    after = np.where(env[pk:] < top * 10 ** (-40 / 20))[0]
    tail = (after[0] if len(after) else len(env) - pk) / SR
    return pk / SR * 1000.0, tail * 1000.0


def measure(sid, entry):
    files = entry.get("files", [])
    g = 10 ** (float(entry.get("db", 0.0)) / 20.0)
    rows = []
    for f in files:
        p = os.path.join(ROOT, "game", f.replace("res://", ""))
        raw = read_wav(p)
        sig = raw * g
        mmax, integ, tp = ebur128(sig)
        cen, bands = spectrum(sig)
        att, tail = envelope_times(sig)
        rows.append({
            "file": f, "sec": len(raw) / SR,
            "st150": short_term_db(list(raw)) + float(entry.get("db", 0.0)),
            "m_max": mmax, "i": integ, "tp": tp,
            "peak": 20 * math.log10(np.max(np.abs(sig)) + 1e-12),
            "centroid": cen, "bands": bands, "attack_ms": att, "tail_ms": tail,
            "bytes": os.path.getsize(p),
        })
    cat = entry.get("cat", "")
    tgt = TARGET.get(cat, float("nan")) + TRIM.get(sid, 0.0)
    avg = lambda k: sum(r[k] for r in rows) / len(rows)  # noqa: E731
    return {
        "id": sid, "cat": cat, "db": entry.get("db"), "target": tgt, "files": len(rows),
        "sec": max(r["sec"] for r in rows), "st150": avg("st150"), "m_max": max(r["m_max"] for r in rows),
        "tp": max(r["tp"] for r in rows), "peak": max(r["peak"] for r in rows), "centroid": avg("centroid"),
        "bands": [sum(r["bands"][k] for r in rows) / len(rows) for k in range(len(BANDS))],
        "attack_ms": avg("attack_ms"), "tail_ms": avg("tail_ms"), "bytes": sum(r["bytes"] for r in rows),
        "pending": entry.get("pending", ""), "variants": rows,
    }


# ── slika: talas + spektrogram, svi zvukovi na istoj vremenskoj osi i istoj dB skali ───────────

def _cmap(v):
    """0..1 → RGB (tamno plava → ljubičasta → narandžasta → žuta), bez matplotliba."""
    stops = np.array([[0.0, 12, 10, 30], [0.35, 70, 30, 110], [0.6, 190, 70, 90], [0.8, 245, 150, 50], [1.0, 255, 240, 160]])
    out = np.zeros(v.shape + (3,))
    for c in range(3):
        out[..., c] = np.interp(v, stops[:, 0], stops[:, c + 1])
    return out.astype(np.uint8)


def sheet(groups, cat, path, span=1.8):
    from PIL import Image, ImageDraw, ImageFont
    W, WH, SH, LBL = 520, 46, 120, 210
    rows = [(sid, gi) for gi, grp in enumerate(groups) for sid in grp]
    H = len(rows) * (WH + SH + 14) + 40 + 18 * len(groups)
    img = Image.new("RGB", (LBL + W + 20, H), (250, 247, 240))
    d = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype("arial.ttf", 13)
        small = ImageFont.truetype("arial.ttf", 11)
    except OSError:
        font = small = ImageFont.load_default()
    d.text((10, 8), f"talas (× db iz kataloga) i spektrogram 45 Hz – 11 kHz (log), {span:.1f} s, boja: −90 … −10 dBFS",
           fill=(40, 40, 40), font=font)
    y = 34
    fmin, fmax = 45.0, 11025.0
    nfft, hop = 2048, 256
    freqs = np.fft.rfftfreq(nfft, 1.0 / SR)
    last_g = -1
    for sid, gi in rows:
        if gi != last_g:
            if last_g >= 0:
                d.line([(10, y - 4), (LBL + W + 10, y - 4)], fill=(170, 160, 140), width=2)
            y += 8
            last_g = gi
        e = cat["sfx"][sid]
        raw = read_wav(os.path.join(ROOT, "game", e["files"][0].replace("res://", "")))
        sig = raw * 10 ** (float(e.get("db", 0.0)) / 20.0)
        n = int(span * SR)
        s = np.zeros(n)
        s[:min(n, len(sig))] = sig[:n]
        # talas
        x0 = LBL
        d.rectangle([x0, y, x0 + W, y + WH], fill=(255, 255, 255), outline=(200, 195, 185))
        cols = np.array_split(s, W)
        mid = y + WH / 2
        for i, c in enumerate(cols):
            a = float(np.max(np.abs(c))) if len(c) else 0.0
            h = min(1.0, a / 0.5) * (WH / 2 - 2)   # 0,5 = −6 dBFS je puna visina
            d.line([(x0 + i, mid - h), (x0 + i, mid + h)], fill=(70, 110, 160))
        # spektrogram
        frames = max(1, (n - nfft) // hop)
        win = np.hanning(nfft)
        spec = np.zeros((frames, len(freqs)))
        for k in range(frames):
            spec[k] = np.abs(np.fft.rfft(s[k * hop:k * hop + nfft] * win)) / (nfft / 4)
        sdb = 20 * np.log10(spec + 1e-9)
        v = np.clip((sdb + 90.0) / 80.0, 0, 1)
        ys = np.exp(np.linspace(math.log(fmax), math.log(fmin), SH))
        fi = np.clip(np.searchsorted(freqs, ys), 0, len(freqs) - 1)
        xi = np.clip((np.arange(W) / W * frames).astype(int), 0, frames - 1)
        pic = _cmap(v[np.ix_(xi, fi)].T)
        img.paste(Image.fromarray(pic, "RGB"), (x0, y + WH + 2))
        for fl in (200, 1000, 5000):
            yy = y + WH + 2 + int((math.log(fmax) - math.log(fl)) / (math.log(fmax) - math.log(fmin)) * SH)
            d.line([(x0 - 6, yy), (x0, yy)], fill=(120, 120, 120))
            d.text((x0 - 44, yy - 6), f"{fl // 1000}k" if fl >= 1000 else str(fl), fill=(120, 120, 120), font=small)
        m = measure(sid, e)
        tag = " (NOV)" if e.get("pending") else ""
        d.text((10, y + 4), sid + tag, fill=(20, 20, 20) if not tag else (150, 60, 20), font=font)
        d.text((10, y + 24), f"{e.get('cat')} · {m['sec']:.2f} s · db {e.get('db'):+.1f}", fill=(90, 90, 90), font=small)
        d.text((10, y + 40), f"st150 {m['st150']:.1f} (cilj {m['target']:.1f})", fill=(90, 90, 90), font=small)
        d.text((10, y + 56), f"M max {m['m_max']:.1f} LUFS · TP {m['tp']:.1f}", fill=(90, 90, 90), font=small)
        d.text((10, y + 72), f"centroid {m['centroid']:.0f} Hz", fill=(90, 90, 90), font=small)
        d.text((10, y + 88), "<200 Hz {:.0f} dB · >4k {:.0f} dB".format(
            m["bands"][0], 10 * math.log10(10 ** (m["bands"][5] / 10) + 10 ** (m["bands"][6] / 10))), fill=(90, 90, 90), font=small)
        y += WH + SH + 14
    img.save(path, optimize=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ids", default="")
    ap.add_argument("--groups", default="", help='"novi:srodni1,srodni2;novi2:..."')
    ap.add_argument("--sheet", default="")
    ap.add_argument("--json", default="")
    ap.add_argument("--span", type=float, default=1.8)
    a = ap.parse_args()
    with open(CATALOG, encoding="utf-8") as f:
        cat = json.load(f)
    groups = []
    if a.groups:
        for part in a.groups.split(";"):
            head, _, rest = part.partition(":")
            groups.append([head.strip()] + [x.strip() for x in rest.split(",") if x.strip()])
    ids = [x for x in a.ids.split(",") if x] + [x for g in groups for x in g]
    seen, order = set(), []
    for x in ids:
        if x not in seen:
            seen.add(x)
            order.append(x)
    res = []
    print(f"{'id':18s} {'cat':6s} {'sec':>5s} {'db':>6s} {'st150':>6s} {'cilj':>6s} {'Mmax':>6s} {'TP':>6s} "
          f"{'centr':>6s} {'<200':>5s} {'.2-.5':>5s} {'.5-1k':>5s} {'1-2k':>5s} {'2-4k':>5s} {'4-8k':>5s} {'>8k':>5s} {'nap':>4s} {'rep':>5s} {'KB':>5s}")
    for sid in order:
        if sid not in cat["sfx"]:
            print(f"{sid}: nije u katalogu")
            continue
        m = measure(sid, cat["sfx"][sid])
        res.append(m)
        b = m["bands"]
        print(f"{sid:18s} {m['cat']:6s} {m['sec']:5.2f} {m['db']:+6.1f} {m['st150']:6.1f} {m['target']:6.1f} {m['m_max']:6.1f} "
              f"{m['tp']:6.1f} {m['centroid']:6.0f} " + " ".join(f"{x:5.0f}" for x in b) +
              f" {m['attack_ms']:4.0f} {m['tail_ms']:5.0f} {m['bytes'] / 1024:5.1f}")
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(res, f, ensure_ascii=False, indent=1)
    if a.sheet and groups:
        sheet(groups, cat, a.sheet, a.span)
        print("sheet:", a.sheet)


if __name__ == "__main__":
    main()
