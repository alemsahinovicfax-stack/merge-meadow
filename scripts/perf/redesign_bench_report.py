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
--runs-b <run> ...: A/B tabela (krug 3: faza 1 → faza 2) — medijan A → B po case / varijanti / RM
  za GPU, main, p95, >16,7, >33, draw; --labels "faza 1" "faza 2" imenuje kolone.
--max-empty-gpu MS: preskoči cijelo pokretanje (jedan .csv = jedan Godot proces) čiji prazan ekran
  (`empty`, prvi case svake grupe) ima GPU iznad MS — tada je GPU dijelio neki drugi program (krug 3:
  prazan ekran 2,8 ms umjesto ~1,1, a sve u tom procesu +3 ms). Preskočeni se ispišu.
Krug 5: redovi `hint_open` (Merge Hint prvo otvaranje, svaki u svom procesu) dobiju i tabelu po procesu
  iz info teksta: tap na glavnom threadu, frejm tapa, najgori frejm u prozoru poslije tapa, frejm prije tapa
  (medijan i raspon). Telefon: scripts/phone-perf-run.ps1 piše iste CSV-ove (laptop → telefon: --runs-b).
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
    ap.add_argument("--runs-b", nargs="+", default=[])
    ap.add_argument("--labels", nargs=2, default=["A", "B"])
    ap.add_argument("--max-empty-gpu", type=float, default=0.0)
    a = ap.parse_args()
    if a.sheet:
        contact_sheet(a.sheet[0], a.sheet[1], [f for f in a.sheet_filter.split(",") if f])
    rows = read_rows(a.runs, a.max_empty_gpu)
    if a.runs_b:
        write_ab(rows, read_rows(a.runs_b, a.max_empty_gpu), a.labels, a.out)
        return
    write_table(rows, a)


def read_rows(runs, max_empty_gpu=0.0):
    rows = []
    for run in runs:
        pid = read_meta(run + ".log.meta")
        perf = read_perf(os.path.join(os.path.dirname(run), "perf.csv"), pid) or read_perf(run + ".perf.csv", pid)
        load = read_load(run + ".load.csv")
        with open(run + ".csv", encoding="utf-8-sig") as f:
            file_rows = list(csv.DictReader(f))
        empty_gpu = _vals([r for r in file_rows if r["case"] == "empty"], "gpu")
        if max_empty_gpu > 0.0 and empty_gpu and st.median(empty_gpu) > max_empty_gpu:
            print("preskočeno (prazan ekran GPU %.2f > %.2f ms): %s" % (st.median(empty_gpu), max_empty_gpu, run))
            continue
        for r in file_rows:
            t0, t1 = float(r["t0"]), float(r["t1"])
            r["run"] = os.path.basename(run)
            r["cpu_sys"] = window(perf, t0, t1, 1)
            r["gpu_others"] = window(perf, t0, t1, 2)
            r["mem_mb"] = window(perf, t0, t1, 4)
            r["cpu_godot"] = nearest(load, t0, t1, 1)
            r["others"] = nearest(load, t0, t1, 2)
            rows.append(r)
    return rows


def _vals(rs, k):
    out = []
    for x in rs:
        try:
            v = float(x[k])
        except (KeyError, ValueError, TypeError):
            continue
        if v == v:
            out.append(v)
    return out


def _med(rs, k):
    v = _vals(rs, k)
    return st.median(v) if v else float("nan")


def _group(rows):
    g = OrderedDict()
    for r in rows:
        g.setdefault((r["case"], r["variant"], r["rm"]), []).append(r)
    return g


HINT_FIELDS = [
    ("tap ms (glavni thread)", r"tap: ([\d.]+) ms na glavnom threadu"),
    ("frejm tapa ms", r"frejm tapa ([\d.]+) ms"),
    ("najgori frejm poslije tapa ms", r"max u [\d.]+ s poslije ([\d.]+) ms"),
    ("frejmova > 33 ms poslije", r"max u [\d.]+ s poslije [\d.]+ ms \(>33 ms: (\d+)"),
    ("frejm prije tapa max ms", r"frejm prije tapa max ([\d.]+) ms"),
]


def _hint_vals(rs, pattern):
    out = []
    for r in rs:
        m = re.search(pattern, str(r.get("info", "")))
        if m:
            out.append(float(m.group(1)))
    return out


def _fmt_med(v):
    if not v:
        return "–"
    if len(v) == 1:
        return "%.1f" % v[0]
    return "%.1f (%.1f–%.1f)" % (st.median(v), min(v), max(v))


def hint_open_lines(sets):
    """sets = [(oznaka, redovi)] — Merge Hint prvo otvaranje po varijanti (svaki red = jedan proces)."""
    by = []
    for label, rows in sets:
        g = OrderedDict()
        for r in rows:
            if r.get("case") == "hint_open":
                g.setdefault(r["variant"], []).append(r)
        by.append((label, g))
    variants = []
    for _, g in by:
        for v in g:
            if v not in variants:
                variants.append(v)
    if not variants:
        return []
    head = "| varijanta | mjerenje | " + " | ".join("%s (n)" % label for label, _ in by) + " |"
    lines = ["", "Merge Hint prvo otvaranje (`hint_open`, jedan proces = jedan red; medijan (min–max)):", "",
             head, "|" + "---|" * (2 + len(by))]
    for v in variants:
        for name, pat in HINT_FIELDS:
            cells = []
            for _, g in by:
                rs = g.get(v, [])
                cells.append("%s (%d)" % (_fmt_med(_hint_vals(rs, pat)), len(rs)) if rs else "–")
            lines.append("| %s | %s | %s |" % (v, name, " | ".join(cells)))
    return lines


def write_ab(rows_a, rows_b, labels, out):
    ga, gb = _group(rows_a), _group(rows_b)
    keys = list(ga.keys()) + [k for k in gb.keys() if k not in ga]
    la, lb = labels

    def pair(rs_a, rs_b, k, fmt="%.2f"):
        va, vb = _med(rs_a, k), _med(rs_b, k)
        sa = fmt % va if va == va else "–"
        sb = fmt % vb if vb == vb else "–"
        return "%s → %s" % (sa, sb)

    def ratio(rs_a, rs_b, k):
        va, vb = _med(rs_a, k), _med(rs_b, k)
        if not (va == va and vb == vb) or va <= 0:
            return "–"
        return "×%.2f" % (vb / va)

    lines = [
        "| case | varijanta | RM | n (%s / %s) | GPU ms | omjer GPU | main ms | p95 ms | >16,7 | >33 | draw | CPU sist. %% | drugi Godot |" % (la, lb),
        "|---|---|---|---|---|---|---|---|---|---|---|---|---|",
    ]
    for key in keys:
        case, var, rm = key
        a, b = ga.get(key, []), gb.get(key, [])
        lines.append("| %s | %s | %s | %d / %d | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
            case, var, "da" if rm in ("1", "true", "True") else "", len(a), len(b),
            pair(a, b, "gpu"), ratio(a, b, "gpu"), pair(a, b, "main"), pair(a, b, "p95"),
            pair(a, b, "over16", "%.0f"), pair(a, b, "over33", "%.0f"), pair(a, b, "draw", "%.0f"), pair(a, b, "cpu_sys", "%.0f"),
            pair(a, b, "others", "%.1f")))
    lines += ["", "Info (%s → %s, prvo ponavljanje):" % (la, lb), ""]
    for key in keys:
        case, var, rm = key
        ia = ga[key][0]["info"] if ga.get(key) else "–"
        ib = gb[key][0]["info"] if gb.get(key) else "–"
        lines.append("- `%s / %s%s`: %s → %s" % (case, var, " / RM" if rm in ("1", "true", "True") else "", ia, ib))
    lines += hint_open_lines([(la, rows_a), (lb, rows_b)])
    with open(out, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print("ok A/B", len(rows_a), "/", len(rows_b), "redova,", len(keys), "grupa ->", out)


def write_table(rows, a):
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
    lines += hint_open_lines([("mjereno", rows)])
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
