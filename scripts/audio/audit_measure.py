"""Audit of every SFX/music file in the catalog: format, loudness, stereo, tail silence, HF content.
Used for docs/05-technical/zvuk-audit-b24.md (2026-12-28). Needs numpy and ffmpeg on PATH.

Usage: python scripts/audio/audit_measure.py <out.json> [repo_root]
Loudness metrics:
  st150  = generator metric (sfx_gen.short_term_db: loudest 150 ms, approx K-weighted RMS, dBFS)
  mmax   = ffmpeg ebur128 momentary max (400 ms, BS.1770 K-weighting), LUFS
  tp     = ffmpeg true peak, dBTP
  peak   = sample peak, dBFS ; rms = whole-file RMS, dBFS
"""
import json, os, re, subprocess, sys, wave, struct
import numpy as np

OUT = sys.argv[1]
ROOT = sys.argv[2] if len(sys.argv) > 2 else os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "scripts", "audio"))
import sfx_gen  # noqa: E402  (main() is guarded)


def read_wav_np(path):
    with wave.open(path, "rb") as w:
        n, ch, sw, sr = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    assert sw == 2, (path, sw)
    a = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    return a.reshape(-1, ch), sr, sw * 8


def db(x):
    return 20.0 * np.log10(max(float(x), 1e-12))


def ebur(path):
    p = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-v", "verbose", "-i", path, "-af",
                        "apad=pad_dur=0.5,ebur128=peak=true:framelog=verbose", "-f", "null", "-"],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    ms = [float(m) for m in re.findall(r"\bM:\s*(-?[\d.]+)", p.stderr)]
    tp = re.findall(r"Peak:\s*(-?[\d.]+|-inf)\s*dBFS", p.stderr)
    it = re.findall(r"I:\s*(-?[\d.]+) LUFS", p.stderr)
    return (max(ms) if ms else None, float(tp[-1]) if tp and tp[-1] != "-inf" else None,
            float(it[-1]) if it else None)


def tail_ms(mono, sr, thr_db):
    thr = 10 ** (thr_db / 20.0)
    idx = np.nonzero(np.abs(mono) > thr)[0]
    if idx.size == 0:
        return len(mono) / sr * 1000.0, 0.0
    return (len(mono) - 1 - idx[-1]) / sr * 1000.0, idx[0] / sr * 1000.0


def hf_ratio_db(mono, sr, cut=11025.0):
    spec = np.abs(np.fft.rfft(mono)) ** 2
    f = np.fft.rfftfreq(len(mono), 1.0 / sr)
    tot = spec.sum()
    hi = spec[f > cut].sum()
    return 10 * np.log10(max(hi, 1e-20) / max(tot, 1e-20))


def analyze_wav(path):
    a, sr, bits = read_wav_np(path)
    ch = a.shape[1]
    mono = a.mean(axis=1)
    out = {"ch": ch, "sr": sr, "bits": bits, "frames": a.shape[0], "sec": a.shape[0] / sr,
           "bytes": os.path.getsize(path), "peak": db(np.abs(a).max()), "rms": db(np.sqrt((a ** 2).mean()))}
    out["lr_diff_db"] = db(np.abs(a[:, 0] - a[:, 1]).max()) if ch == 2 else None
    out["tail70_ms"], out["lead70_ms"] = tail_ms(mono, sr, -70.0)
    out["hf_db"] = hf_ratio_db(mono, sr)
    out["st150"] = sfx_gen.short_term_db(list(mono))
    out["mmax"], out["tp"], out["lufs_i"] = ebur(path)
    return out


def main():
    cat = json.load(open(os.path.join(ROOT, "game", "data", "audio", "sounds.json"), encoding="utf-8"))
    res = {"sfx": {}, "music": {}}
    for sid, e in cat["sfx"].items():
        files = []
        for f in e.get("files", []):
            p = os.path.join(ROOT, "game", f.replace("res://", ""))
            r = analyze_wav(p)
            r["file"] = f
            files.append(r)
        res["sfx"][sid] = {"cat": e.get("cat"), "db": e.get("db", 0.0), "source": e.get("source"),
                           "sec_cat": e.get("sec"), "max": e.get("max", 2), "cooldown_ms": e.get("cooldown_ms", 0),
                           "chain": e.get("chain"), "pitch": e.get("pitch"), "duck": e.get("duck"), "files": files}
        print(sid, file=sys.stderr)
    for tid, e in cat["music"].items():
        p = os.path.join(ROOT, "game", e["file"].replace("res://", ""))
        pr = subprocess.run(["ffprobe", "-v", "error", "-show_entries",
                             "stream=codec_name,sample_rate,channels,bit_rate:format=duration,bit_rate,size",
                             "-of", "json", p], capture_output=True, text=True)
        info = json.loads(pr.stdout)
        mmax, tp, li = ebur(p)
        res["music"][tid] = {"db": e.get("db"), "lufs_cat": e.get("lufs"), "loop": e.get("loop"),
                             "probe": info, "mmax": mmax, "tp": tp, "lufs_i": li, "bytes": os.path.getsize(p)}
        print(tid, file=sys.stderr)
    json.dump(res, open(OUT, "w", encoding="utf-8"), indent=1)


if __name__ == "__main__":
    main()
