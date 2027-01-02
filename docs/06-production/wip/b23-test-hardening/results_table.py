"""Tabela rezultata iz %TEMP%\\mm_b23h_results.txt (batch.ps1 upisuje red po pokretanju).

Prvi redovi su na bazi 11f2f39; marker "=== <datum> base <hash> ..." počinje novu bazu.
Ispis: markdown tabela (smoke | za svaku bazu: normalno, FD80), u ćeliji "prošlo/ukupno (najduže s)".
A/B redovi (inject=...) idu u posebnu listu.

    python results_table.py [putanja_do_results.txt]
"""
import os
import re
import sys
from collections import OrderedDict

LINE = re.compile(r"inject=(\S*)\s+(OK|FAIL)\s+(\S+)_smoke fd=(\d+) \((\d+)s\)\s*(.*)$")


def main() -> None:
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.environ["TEMP"], "mm_b23h_results.txt")
    base = "11f2f39"
    bases = [base]
    table: "OrderedDict[str, dict]" = OrderedDict()
    ab = []
    with open(path, encoding="utf-8-sig") as fh:
        for raw in fh:
            raw = raw.rstrip("\n")
            mb = re.match(r"=== \S+ base (\S+)", raw)
            if mb:
                base = mb.group(1)
                if base not in bases:
                    bases.append(base)
                continue
            m = LINE.search(raw)
            if not m:
                continue
            inject, res, name, fd, sec, why = m.groups()
            if inject:
                ab.append((base, name, inject, res, why))
                continue
            # Prekid pri gašenju Claude Codea (Ctrl+C, 0xC000013B) nije rezultat testa.
            if res == "FAIL" and "-1073741205" in why:
                continue
            key = (base, fd == "80")
            cell = table.setdefault(name, {}).setdefault(key, [0, 0, 0, []])
            cell[1] += 1
            if res == "OK":
                cell[0] += 1
            else:
                cell[3].append(why)
            cell[2] = max(cell[2], int(sec))

    def fmt(c):
        if not c:
            return "—"
        s = "%d/%d (%d s)" % (c[0], c[1], c[2])
        return s if c[0] == c[1] else "**" + s + "**"

    keys = [(b, f) for b in bases for f in (False, True)]
    print("| Smoke | " + " | ".join("%s %s" % (b, "FD80" if f else "normalno") for b, f in keys) + " |")
    print("|---|" + "---|" * len(keys))
    runs = ok = 0
    for name, cells in table.items():
        row = [fmt(cells.get(k)) for k in keys]
        print("| `%s` | %s |" % (name, " | ".join(row)))
        for c in cells.values():
            runs += c[1]
            ok += c[0]
    print("\nUkupno: %d / %d pokretanja prošlo." % (ok, runs))
    fails = [(n, k, w) for n, cs in table.items() for k, c in cs.items() for w in c[3]]
    if fails:
        print("\nPadovi:")
        for n, k, w in fails:
            print("- `%s` (%s %s): %s" % (n, k[0], "FD80" if k[1] else "normalno", w))
    if ab:
        print("\nA/B (ubačen bug, mora pasti):")
        for b, name, inject, res, why in ab:
            print("- `%s` + `%s` (%s): %s %s" % (name, inject, b, res, why))


if __name__ == "__main__":
    main()
