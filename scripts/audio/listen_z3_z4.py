"""Listening files for the owner's questions Z3 and Z4 (docs/04-experience/ui-redesign/slusanje/).

Offline mix of the game's own sound files with the same rules as AudioManager:
cooldown + group, max voices (a sound steals its own oldest voice), pool of 12 voices, chain pitch,
random pitch range, catalog db, stack_db (Z4), music duck, SFX bus 0 dB (setting 100), Music bus
-3.9 dB (setting 80) and the Master hard limiter (-1 dBFS ceiling, 100 ms release).
A stopped voice fades out over 5 ms (Godot fades a stopped playback; not measured here).
SFX come from the source WAV files (the game plays them as QOA); music from the game's OGG.

Usage: python scripts/audio/listen_z3_z4.py <out_dir> <work_dir> [repo_root]
  out_dir  = where the .m4a files go (docs/04-experience/ui-redesign/slusanje)
  work_dir = scratch folder for the WAV masters and the measurements (measure.json)
Needs numpy and ffmpeg on PATH. Nothing is played on the speakers.
"""
import json, os, re, subprocess, sys, wave
import numpy as np

OUT = sys.argv[1]
WORK = sys.argv[2]
ROOT = sys.argv[3] if len(sys.argv) > 3 else os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "scripts", "audio"))
import sfx_gen  # noqa: E402  (main() is guarded)

SR = 44100
POOL = 12
KEEP_CATS = ("reward", "big")
CUT_FADE = int(0.005 * SR)
MUSIC_BUS_DB = -3.9  # UiSettings.volume_db(80)
LIMIT_DB = -1.0
CATALOG = json.load(open(os.path.join(ROOT, "game", "data", "audio", "sounds.json"), encoding="utf-8"))
CAT = CATALOG["sfx"]
MUSIC = CATALOG["music"]
_cache = {}


def g(db):
    return 10.0 ** (db / 20.0)


def wav(path):
    if path not in _cache:
        with wave.open(os.path.join(ROOT, "game", path.replace("res://", "")), "rb") as w:
            assert w.getframerate() == SR and w.getnchannels() == 1
            _cache[path] = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0
    return _cache[path]


def ogg(path, start_s, dur_s):
    p = subprocess.run(["ffmpeg", "-hide_banner", "-v", "error", "-ss", str(start_s), "-t", str(dur_s), "-i",
                        os.path.join(ROOT, "game", path.replace("res://", "")), "-ac", "1", "-ar", str(SR),
                        "-f", "f64le", "-"], capture_output=True, check=True)
    return np.frombuffer(p.stdout, dtype="<f8").copy()


def pitched(a, ratio):
    if abs(ratio - 1.0) < 1e-6:
        return a
    n = int(len(a) / ratio)
    return np.interp(np.arange(n) * ratio, np.arange(len(a)), a)


class Mixer:
    """AudioManager.play() + _voice_for() + _stack_db() + _chain_semis(), in sample time."""

    def __init__(self, z3, stack, max_override=None, seed=7):
        self.z3, self.stack, self.max_override = z3, stack, max_override or {}
        self.rng = np.random.default_rng(seed)
        self.last, self.chain, self.voices, self.ducks, self.log = {}, {}, [], [], []

    def playing(self, s):
        return [v for v in self.voices if v["start"] <= s < v["stop"]]

    def play(self, t_ms, sid, step=-1):
        d = CAT[sid]
        key = d.get("group", sid)
        # Same random draw per call in every variant, so variants differ only by the rule.
        r_pitch = self.rng.uniform(0.0, 1.0)
        if t_ms - self.last.get(key, -1e9) < d.get("cooldown_ms", 0):
            return
        self.last[key] = t_ms
        s = int(SR * t_ms / 1000.0)
        live = self.playing(s)
        same = [v for v in live if v["id"] == sid]
        mx = self.max_override.get(sid, d.get("max", 2))
        victim = None
        if len(same) >= max(1, mx):
            victim = min(same, key=lambda v: v["start"])
        elif len(live) >= POOL:
            short = [v for v in live if not v["keep"]]
            victim = min(short if (self.z3 and short) else live, key=lambda v: v["start"])
        if victim is not None:
            victim["stop"] = s
            if victim["id"] != sid:
                self.log.append((t_ms, "cut", victim["id"], (s - victim["start"]) / SR))
        semis = 0
        ch = d.get("chain")
        if ch:
            mxs = ch.get("max_steps", 6)
            if step >= 0:
                k = min(step, mxs)
            else:
                st = self.chain.get(sid, (-1e9, -1))
                k = min(st[1] + 1 if t_ms - st[0] <= ch.get("window_ms", 600) else 0, mxs)
                self.chain[sid] = (t_ms, k)
            semis = k * ch.get("step", 1)
        pr = d.get("pitch", [1.0, 1.0])
        ratio = (pr[0] + (pr[1] - pr[0]) * r_pitch) * 2 ** (semis / 12.0)
        files = d["files"]
        a = pitched(wav(files[int(r_pitch * 997) % len(files)]), ratio)
        others = len([v for v in same if v is not victim])
        vol = d.get("db", 0.0) + (d.get("stack_db", 0.0) * others if self.stack else 0.0)
        self.voices.append({"id": sid, "start": s, "stop": s + len(a), "arr": a * g(vol), "vol": vol,
                            "keep": d.get("cat") in KEEP_CATS})
        if "duck" in d:
            self.ducks.append((s, d["duck"][0], d["duck"][1]))

    def render(self, n):
        buf = np.zeros(n)
        for v in self.voices:
            m = min(v["stop"], n, v["start"] + len(v["arr"])) - v["start"]
            seg = v["arr"][:m].copy()
            if v["stop"] < v["start"] + len(v["arr"]):
                f = min(CUT_FADE, m)
                seg[m - f:] *= np.linspace(1.0, 0.0, f)
            buf[v["start"]:v["start"] + m] += seg
        return buf

    def duck_db(self, n):
        """AudioManager.duck(): 60 ms down, hold/2, hold/2 back up; a new duck restarts from the current value."""
        env = np.zeros(n)
        for s, amount, hold in sorted(self.ducks):
            v0 = env[s] if s < n else 0.0
            a, h, r = int(0.06 * SR), int(hold * 0.5 * SR), int(hold * 0.5 * SR)
            seg = np.concatenate([np.linspace(v0, amount, a), np.full(h, amount), np.linspace(amount, 0.0, r)])
            e = min(n, s + len(seg))
            env[s:e] = seg[:e - s]
            env[e:] = 0.0
        return env


def limiter(x, ceiling_db=LIMIT_DB, release_s=0.1, look_s=0.0015):
    ceil = g(ceiling_db)
    look = int(look_s * SR)
    pk = np.abs(x)
    # Peak over the lookahead window (so gain is down before the peak arrives).
    win = np.lib.stride_tricks.sliding_window_view(np.concatenate([pk, np.zeros(look)]), look + 1).max(axis=1)
    want = np.minimum(1.0, ceil / np.maximum(win, 1e-12))
    rel = np.exp(-1.0 / (release_s * SR))
    gain = np.empty_like(want)
    cur = 1.0
    for i, w in enumerate(want):
        cur = w if w < cur else w + (cur - w) * rel
        gain[i] = cur
    return x * gain, float(20 * np.log10(max(1e-12, gain.min())))


def write_wav(path, x):
    y = np.clip(x, -1.0, 1.0)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((y * 32767.0).astype("<i2").tobytes())


def ebur(path):
    p = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-v", "verbose", "-i", path, "-af",
                        "apad=pad_dur=0.5,ebur128=peak=true:framelog=verbose", "-f", "null", "-"],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    ms = [float(m) for m in re.findall(r"\bM:\s*(-?[\d.]+)", p.stderr)]
    tp = re.findall(r"Peak:\s*(-?[\d.]+|-inf)\s*dBFS", p.stderr)
    it = re.findall(r"I:\s*(-?[\d.]+) LUFS", p.stderr)
    return {"m_max": max(ms) if ms else None, "tp": float(tp[-1]) if tp and tp[-1] != "-inf" else None,
            "lufs_i": float(it[-1]) if it else None}


def section(x, a_s, b_s, name):
    seg = x[int(a_s * SR):int(b_s * SR)]
    path = os.path.join(WORK, name + ".wav")
    write_wav(path, seg)
    e = ebur(path)
    return {"peak": round(float(20 * np.log10(max(1e-12, np.abs(seg).max()))), 1),
            "st150": round(sfx_gen.short_term_db(list(seg)), 1), "m_max": e["m_max"]}


def build(name, mixer, events, dur_s, music_from_s, sections):
    for ev in sorted(events, key=lambda e: e[0]):
        mixer.play(*ev)
    n = int(dur_s * SR)
    sfx = mixer.render(n)
    m = MUSIC["country_bloom_home"]
    mus = ogg(m["file"], music_from_s, dur_s)
    mus = np.pad(mus, (0, max(0, n - len(mus))))[:n]
    fade = int(0.6 * SR)
    mus[-fade:] *= np.linspace(1.0, 0.0, fade)
    mus *= g(m.get("db", 0.0) + MUSIC_BUS_DB) * 10.0 ** (mixer.duck_db(n) / 20.0)
    mix, lim_db = limiter(sfx + mus)
    master = os.path.join(WORK, name + ".wav")
    write_wav(master, mix)
    m4a = os.path.join(OUT, name + ".m4a")
    subprocess.run(["ffmpeg", "-hide_banner", "-v", "error", "-y", "-i", master, "-c:a", "aac", "-b:a", "128k",
                    "-ac", "1", "-ar", str(SR), "-movflags", "+faststart", m4a], check=True)
    sfx_path = os.path.join(WORK, name + "_sfx.wav")
    write_wav(sfx_path, sfx)
    out = {"file": os.path.basename(m4a), "kb": round(os.path.getsize(m4a) / 1024),
           "mix": dict(ebur(master), peak=round(float(20 * np.log10(np.abs(mix).max())), 1)),
           "sfx": dict(ebur(sfx_path), peak=round(float(20 * np.log10(np.abs(sfx).max())), 1)),
           "limiter_db": round(lim_db, 1), "cuts": mixer.log,
           "max_busy": max(len(mixer.playing(int(SR * t / 1000.0))) for t, *_ in events),
           "sections": {k: section(sfx, a, b, f"{name}_{k}") for k, (a, b) in sections.items()}}
    print(json.dumps(out, ensure_ascii=False))
    return out


def z3_events():
    """A fanfare, then a reward burst that fills the 12 voices: harvest ticks, coins, merges, seeds."""
    ev = []
    for t0, fan in ((600, "unlock"), (4300, "purchase_ok")):
        ev.append((t0, fan))
        b = t0 + 250
        ev += [(b + i * 45, "reward_tick") for i in range(22)]
        ev += [(b + 5 + i * 40, "coin") for i in range(25)]
        ev += [(b + 10 + i * 90, "merge") for i in range(11)]
        ev += [(b + 15 + i * 30, "seed_land") for i in range(33)]
        ev += [(b + 20 + i * 100, "ui_tap") for i in range(10)]
    return ev


def z4_events():
    """Fanfare alone, coin burst alone, then both together (reward + coins fly in)."""
    ev = [(600, "unlock")]
    ev += [(2800 + i * 40, "coin") for i in range(16)]
    ev += [(4600, "unlock")]
    ev += [(4850 + i * 40, "coin") for i in range(16)]
    return ev


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(WORK, exist_ok=True)
    res = []
    z3s = {"take1": (0.6, 3.6), "take2": (4.3, 7.3)}
    res.append(build("z3_b_danas", Mixer(z3=False, stack=False), z3_events(), 8.0, 20.0, z3s))
    res.append(build("z3_a_zastita_fanfare", Mixer(z3=True, stack=False), z3_events(), 8.0, 20.0, z3s))
    z4s = {"fanfara": (0.6, 2.4), "coini": (2.8, 4.4), "zajedno": (4.6, 6.6)}
    res.append(build("z4_a_danas", Mixer(z3=False, stack=False), z4_events(), 7.2, 20.0, z4s))
    res.append(build("z4_b_najvise_2_coina", Mixer(z3=False, stack=False, max_override={"coin": 2}), z4_events(), 7.2, 20.0, z4s))
    res.append(build("z4_c_minus_2db_po_coinu", Mixer(z3=False, stack=True), z4_events(), 7.2, 20.0, z4s))
    with open(os.path.join(WORK, "measure.json"), "w", encoding="utf-8") as f:
        json.dump(res, f, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
