"""J2 (dva rewarded mjesta) na modelu b24_economy_sim: Free coins N C dnevno (igrač gleda sve) i ×2
coini sanduka Level Patha. Patch se radi pri importu, pa ga vide i radnici Poola (spawn na Windowsu)."""
import json
import statistics
import sys
from multiprocessing import Pool

import b24_economy_sim as S

S.VARIANTS.update({
    "free120": {"free": 120},
    "free80": {"free": 80},
    "chest2": {"chest2": True},
    "both": {"free": 120, "chest2": True},
    "both80": {"free": 80, "chest2": True},
    "chest2s": {"chest2": True, "chest_levels": (5, 10, 15)},
    "chest15": {"chest2": True, "chest_mult": 1.5},
    "free80_c2s": {"free": 80, "chest2": True, "chest_levels": (5, 10, 15)},
    "free40_c2s": {"free": 40, "chest2": True, "chest_levels": (5, 10, 15)},
    "free80_c15": {"free": 80, "chest2": True, "chest_mult": 1.5},
    "free40": {"free": 40},
})

_daily = S.Journey.daily


def daily(self):
    before = self.day
    _daily(self)
    free = int(self.opt.get("free", 0))
    for _ in range(self.day - before):
        if free:
            self.earn("free coins", free)


def claim(self):
    for i in range(self.unlocked):
        s = self.S[i]
        for n, (fl, co, slot) in S.REWARDS.items():
            if self.levels[s["id"]] > n and n not in self.claimed[s["id"]]:
                self.claimed[s["id"]].add(n)
                t = s["slots"][min(slot, len(s["slots"]) - 1)]
                self.stash[t] = self.stash.get(t, 0) + fl
                if fl > 0:
                    self.grown[t] = True
                self.earn("Level Path", co)
                if self.opt.get("chest2") and n in self.opt.get("chest_levels", (5, 10, 15, 20, 25)):
                    self.earn("chest x2", int(co * (float(self.opt.get("chest_mult", 2.0)) - 1.0)))


S.Journey.daily = daily
S.Journey.claim = claim


def one(args):
    return S.one(args)


MS = ["frost_orchard otključan", "lantern_meadow otključan", "amber_canopy otključan"]


def main():
    reps = int(sys.argv[1]) if len(sys.argv) > 1 else 40
    variants = sys.argv[2].split(",") if len(sys.argv) > 2 else ["base", "free120", "free80", "chest2", "both", "both80"]
    profiles = ("casual", "average", "skilled")
    jobs = [(p, v, 25.0, 1000 + r, 9000, "amber_canopy otključan") for p in profiles for v in variants for r in range(reps)]
    with Pool(3) as pool:
        res = pool.map(one, jobs, chunksize=1)
    by = {(r["profile"], r["variant"], r["seed"]): r for r in res}
    out = {}
    for p in profiles:
        for v in variants:
            row = {}
            for m in MS:
                diffs, days = [], []
                for k in range(reps):
                    b = by[(p, "base", 1000 + k)]["ms"].get(m)
                    x = by[(p, v, 1000 + k)]["ms"].get(m)
                    if b and x and b != float("inf") and x != float("inf"):
                        diffs.append(x / b - 1.0)
                        days.append(x)
                if diffs:
                    mean = statistics.mean(diffs)
                    ci = 1.96 * statistics.stdev(diffs) / len(diffs) ** 0.5 if len(diffs) > 1 else 0.0
                    row[m] = {"days_med": statistics.median(days), "delta": mean, "ci": ci, "n": len(diffs)}
            rs = [by[(p, v, 1000 + k)] for k in range(reps)]
            row["daily14"] = statistics.mean(statistics.mean(r["daily"][:14]) for r in rs if r["daily"])
            row["ad_share"] = statistics.mean((r["flow"].get("free coins", 0) + r["flow"].get("chest x2", 0))
                                              / max(1, sum(r["flow"].values())) for r in rs)
            out[f"{p}|{v}"] = row
    with open("j2_out.json", "w", encoding="utf-8") as f:
        json.dump(out, f, indent=1)
    for p in profiles:
        for v in variants:
            o = out[f"{p}|{v}"]
            cells = []
            for m in MS:
                c = o.get(m)
                cells.append(f"{c['days_med']:5.1f} d {c['delta'] * 100:+5.1f}±{c['ci'] * 100:3.1f}%" if c else "   —   ")
            print(f"{p:8} {v:8} | " + " | ".join(cells) + f" | daily14 {o['daily14']:5.0f} C | ad {o['ad_share'] * 100:4.1f} %")


if __name__ == "__main__":
    main()
