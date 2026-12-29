"""Offline mix of SFX bursts with AudioManager rules (cooldown, max voices + steal, chain pitch, catalog db).

Reports, per scenario: plays accepted, peak of the SFX sum (dBFS at SFX bus 0 dB = setting 100),
loudest 150 ms (generator metric) vs one hit, and how much the Master limiter (-1 dBFS) would cut.
Used for docs/05-technical/zvuk-audit-b24.md § 3 (2026-12-28). Needs numpy.
Usage: python scripts/audio/audit_burst_sim.py [repo_root]
"""
import json, os, sys, wave
import numpy as np

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "scripts", "audio"))
import sfx_gen  # noqa: E402

SR = 44100
CAT = json.load(open(os.path.join(ROOT, "game", "data", "audio", "sounds.json"), encoding="utf-8"))["sfx"]
_cache = {}


def wav(path):
    if path not in _cache:
        with wave.open(os.path.join(ROOT, "game", path.replace("res://", "")), "rb") as w:
            a = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0
        _cache[path] = a
    return _cache[path]


def pitched(a, ratio):
    if abs(ratio - 1.0) < 1e-6:
        return a
    n = int(len(a) / ratio)
    return np.interp(np.arange(n) * ratio, np.arange(len(a)), a)


def st150(x):
    return sfx_gen.short_term_db(list(x))


def simulate(events, dur_s):
    """events: list of (t_ms, id, step). Returns (mix, accepted, stolen_other)."""
    buf = np.zeros(int(SR * dur_s))
    last = {}
    chain = {}
    voices = []  # dicts: id, start, end, k (sample index start), arr, alive_until
    accepted = 0
    stolen_other = 0
    for t, sid, step in events:
        d = CAT[sid]
        key = d.get("group", sid)
        if t - last.get(key, -1e9) < d.get("cooldown_ms", 0):
            continue
        last[key] = t
        ch = d.get("chain")
        semis = 0
        if ch:
            mx = ch.get("max_steps", 6)
            if step >= 0:
                k = min(step, mx)
            else:
                st = chain.get(sid, (-1e9, -1))
                k = st[1] + 1 if t - st[0] <= ch.get("window_ms", 600) else 0
                k = min(k, mx)
                chain[sid] = (t, k)
            semis = k * ch.get("step", 1)
        pr = d.get("pitch", [1.0, 1.0])
        ratio = (pr[0] + pr[1]) / 2 * 2 ** (semis / 12.0)
        files = d["files"]
        a = pitched(wav(files[accepted % len(files)]), ratio) * 10 ** (d.get("db", 0.0) / 20.0)
        s = int(SR * t / 1000.0)
        playing = [v for v in voices if v["end"] > s and not v["cut"]]
        same = [v for v in playing if v["id"] == sid]
        if len(same) >= max(1, d.get("max", 2)):
            victim = min(same, key=lambda v: v["start"])  # furthest along
            victim["cut"] = True
            buf[s:victim["end"]] -= victim["arr"][s - victim["start"]:victim["end"] - victim["start"]]
        elif len(playing) >= 12:
            victim = min(playing, key=lambda v: v["start"])
            victim["cut"] = True
            stolen_other += 1
            buf[s:victim["end"]] -= victim["arr"][s - victim["start"]:victim["end"] - victim["start"]]
        e = min(len(buf), s + len(a))
        buf[s:e] += a[:e - s]
        voices.append({"id": sid, "start": s, "end": e, "arr": a, "cut": False})
        accepted += 1
    return buf, accepted, stolen_other


def single(sid):
    d = CAT[sid]
    return wav(d["files"][0]) * 10 ** (d.get("db", 0.0) / 20.0)


def report(label, events, ref_id, dur_s):
    mix, acc, stolen = simulate(events, dur_s)
    one = single(ref_id)
    pk = 20 * np.log10(np.abs(mix).max() + 1e-12)
    pk1 = 20 * np.log10(np.abs(one).max() + 1e-12)
    s_mix, s_one = st150(mix), st150(one)
    over = max(0.0, pk - (-1.0))
    print(f"{label:52s} played {acc:3d}/{len(events):3d}  peak {pk:6.1f} dBFS (one {pk1:6.1f}, +{pk - pk1:4.1f})  "
          f"loudest150 {s_mix:6.1f} (one {s_one:6.1f}, +{s_mix - s_one:4.1f})  limiter cut {over:4.1f} dB  stolen {stolen}")
    return {"label": label, "played": acc, "calls": len(events), "peak": pk, "peak_one": pk1, "st": s_mix, "st_one": s_one,
            "limiter_db": over, "stolen": stolen}


def main():
    out = []
    ev = lambda sid, n, sp, combo=False: [(i * sp, sid, (i % 13) if combo else -1) for i in range(n)]
    out.append(report("reward_tick x30 / 45 ms", ev("reward_tick", 30, 45), "reward_tick", 2.0))
    out.append(report("reward_tick x30 / 15 ms", ev("reward_tick", 30, 15), "reward_tick", 1.0))
    out.append(report("reward_tick x24 / 4 bursts of 6 at once (45 ms + 5 ms offsets)",
                      sorted([(i * 45 + b * 5, "reward_tick", -1) for i in range(6) for b in range(4)]), "reward_tick", 1.0))
    out.append(report("coin x30 / 20 ms", ev("coin", 30, 20), "coin", 1.5))
    out.append(report("coin x30 / 40 ms", ev("coin", 30, 40), "coin", 2.0))
    out.append(report("merge x20 / 90 ms combo", ev("merge", 20, 90, True), "merge", 2.5))
    storm = [(i * 8, ["reward_tick", "coin", "merge", "ui_tap"][i % 4], -1) for i in range(60)]
    out.append(report("storm reward_tick+coin+merge+ui_tap x60 / 8 ms", storm, "coin", 1.5))
    big = [(0, "purchase_ok", -1), (0, "field_clear", -1), (0, "unlock", -1)] + \
          [(10 + i * 6, ["reward_tick", "coin", "merge", "seed_land"][i % 4], -1) for i in range(60)]
    out.append(report("purchase_ok+field_clear+unlock, then storm x60 / 6 ms", big, "unlock", 2.0))
    return out


if __name__ == "__main__":
    main()
