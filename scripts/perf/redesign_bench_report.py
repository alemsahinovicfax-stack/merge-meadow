"""Redesign bench: spoji CSV mjerenja s opterećenjem laptopa i napravi markdown tabelu (medijan + raspon
po case / varijanti / Reduce motion). Dokument: docs/04-experience/ui-redesign/fps-budzet-godot.md.

Poslije scripts/redesign-bench.ps1 (piše sve u -Out):
  python scripts/perf/redesign_bench_report.py --runs <Out>/01_x <Out>/02_y ... --out report.md
      [--rows-out rows.csv] [--sheet <Out>/shots sheet.jpg [--sheet-filter list,popup]]
  <run>.csv        bench (redesign_bench.gd, MM_OUT)
  <run>.log.meta   TARGET_PID bench procesa (njegov GPU se ne računa kao „drugi")
  <Out>/perf.csv   typeperf cijele serije: CPU ukupno, GPU 3D po procesu, slobodan RAM
  <run>.load.csv   CPU bench procesa, broj drugih Godot procesa
--sheet: kontakt-list PNG snimaka (MM_SHOTS), treba Pillow.
"""
import argparse
import csv
import datetime as dt
import os
import re
import statistics as st
from collections import OrderedDict


def read_meta(path):
    pid = None
    try:
        with open(path, encoding="utf-8-sig") as f:
            for line in f:
                m = re.match(r"TARGET_PID (\d+)", line.strip())
                if m:
                    pid = int(m.group(1))
    except FileNotFoundError:
        pass
    return pid


def read_perf(path, pid):
    out = []  # (unix, cpu_total, gpu_others, gpu_mine, avail_mb)
    try:
        f = open(path, encoding="utf-8-sig", errors="replace")
    except FileNotFoundError:
        return out
    with f:
        r = csv.reader(f)
        header = next(r, None)
        if not header:
            return out
        cols = header[1:]
        for row in r:
            if len(row) < 2:
                continue
            try:
                t = dt.datetime.strptime(row[0], "%m/%d/%Y %H:%M:%S.%f").timestamp()
            except ValueError:
                continue
            cpu = go = gm = mem = None
            for name, val in zip(cols, row[1:]):
                try:
                    v = float(val)
                except ValueError:
                    continue
                if "Processor" in name:
                    cpu = v
                elif "GPU Engine" in name:
                    if pid is not None and ("pid_%d_" % pid) in name:
                        gm = (gm or 0.0) + v
                    else:
                        go = (go or 0.0) + v
                elif "Available MBytes" in name:
                    mem = v
            if cpu is None:
                continue
            nan = float("nan")
            out.append((t, cpu, go if go is not None else nan, gm if gm is not None else nan, mem if mem is not None else nan))
    return out


def read_load(path):
    out = []
    try:
        with open(path, encoding="utf-8-sig") as f:
            for row in csv.DictReader(f):
                try:
                    out.append((float(row["unix"]), float(row.get("cpu_godot", 0) or 0), int(float(row.get("other_godot", 0) or 0))))
                except (KeyError, ValueError):
                    pass
    except FileNotFoundError:
        pass
    return out


def window(samples, t0, t1, idx, pad=0.6):
    vals = [s[idx] for s in samples if t0 - pad <= s[0] <= t1 + pad and s[idx] == s[idx]]
    return st.mean(vals) if vals else float("nan")


def nearest(samples, t0, t1, idx):
    """Load petlja je spora (5–10 s po uzorku pod opterećenjem): uzmi najbliži uzorak ako nema u prozoru."""
    v = window(samples, t0, t1, idx)
    if v == v or not samples:
        return v
    mid = 0.5 * (t0 + t1)
    best = min(samples, key=lambda s: abs(s[0] - mid))
    return best[idx] if abs(best[0] - mid) < 15 else float("nan")


def contact_sheet(folder, out, flt, cols=6, w=240):
    from PIL import Image, ImageDraw

    names = sorted(n for n in os.listdir(folder) if n.endswith(".png") and (not flt or any(f in n for f in flt)))
    if not names:
        print("nema slika u", folder)
        return
    first = Image.open(os.path.join(folder, names[0]))
    h = int(first.height * w / first.width)
    lab = 28
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * w, rows * (h + lab)), (40, 40, 40))
    d = ImageDraw.Draw(sheet)
    for i, n in enumerate(names):
        im = Image.open(os.path.join(folder, n)).convert("RGB").resize((w, h), Image.LANCZOS)
        x, y = (i % cols) * w, (i // cols) * (h + lab)
        sheet.paste(im, (x, y + lab))
        d.text((x + 3, y + 2), n.replace(".png", "")[:38], fill=(255, 255, 255))
    sheet.save(out, quality=85)
    print("kontakt-list", out, len(names), sheet.size)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", nargs="+", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--rows-out", default="")
    ap.add_argument("--sheet", nargs=2, metavar=("SHOTS_DIR", "OUT_JPG"))
    ap.add_argument("--sheet-filter", default="")
    a = ap.parse_args()
    if a.sheet:
        contact_sheet(a.sheet[0], a.sheet[1], [f for f in a.sheet_filter.split(",") if f])
    rows = []
    for run in a.runs:
        pid = read_meta(run + ".log.meta")
        perf = read_perf(os.path.join(os.path.dirname(run), "perf.csv"), pid) or read_perf(run + ".perf.csv", pid)
        load = read_load(run + ".load.csv")
        with open(run + ".csv", encoding="utf-8-sig") as f:
            for r in csv.DictReader(f):
                t0, t1 = float(r["t0"]), float(r["t1"])
                r["run"] = os.path.basename(run)
                r["cpu_sys"] = window(perf, t0, t1, 1)
                r["gpu_others"] = window(perf, t0, t1, 2)
                r["mem_mb"] = window(perf, t0, t1, 4)
                r["cpu_godot"] = nearest(load, t0, t1, 1)
                r["others"] = nearest(load, t0, t1, 2)
                rows.append(r)
    groups = OrderedDict()
    for r in rows:
        groups.setdefault((r["case"], r["variant"], r["rm"]), []).append(r)

    def vals(rs, k):
        out = []
        for x in rs:
            try:
                v = float(x[k])
            except (KeyError, ValueError, TypeError):
                continue
            if v == v:
                out.append(v)
        return out

    def med(rs, k):
        v = vals(rs, k)
        return st.median(v) if v else float("nan")

    def rng(rs, k):
        v = vals(rs, k)
        return (min(v), max(v)) if v else (float("nan"), float("nan"))

    lines = [
        "| case | varijanta | RM | n | frejm avg ms (min–max) | p50 | p95 | p99 | >16,7 | draw | primitivi | GPU ms (min–max) | CPU rend. ms | main ms | tex MB | CPU sist. % | GPU drugi % | drugi Godot |",
        "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|",
    ]
    for (case, var, rm), rs in groups.items():
        lo, hi = rng(rs, "avg")
        glo, ghi = rng(rs, "gpu")
        o16 = med(rs, "over16")
        lines.append("| %s | %s | %s | %d | %.2f (%.2f–%.2f) | %.2f | %.2f | %.1f | %s | %.0f | %.0f | %.2f (%.2f–%.2f) | %.2f | %.2f | %.0f | %.0f | %.0f | %.1f |" % (
            case, var, "da" if rm in ("1", "true", "True") else "", len(rs), med(rs, "avg"), lo, hi, med(rs, "p50"), med(rs, "p95"), med(rs, "p99"),
            "%d" % o16 if o16 == o16 else "–", med(rs, "draw"), med(rs, "prims"), med(rs, "gpu"), glo, ghi, med(rs, "cpu"), med(rs, "main"),
            med(rs, "tex_mb"), med(rs, "cpu_sys"), med(rs, "gpu_others"), med(rs, "others")))
    lines += ["", "Info po case/varijanti (prvo ponavljanje):", ""]
    for (case, var, rm), rs in groups.items():
        lines.append("- `%s / %s%s`: %s" % (case, var, " / RM" if rm in ("1", "true", "True") else "", rs[0]["info"]))
    with open(a.out, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    if a.rows_out and rows:
        keys = list(rows[0].keys())
        with open(a.rows_out, "w", encoding="utf-8", newline="") as f:
            w = csv.DictWriter(f, fieldnames=keys, extrasaction="ignore")
            w.writeheader()
            w.writerows(rows)
    print("ok", len(rows), "redova,", len(groups), "grupa ->", a.out)


if __name__ == "__main__":
    main()
