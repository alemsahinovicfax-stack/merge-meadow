"""Resolve git conflict hunks by keeping both sides: ours, then theirs (or theirs first with --theirs-first).

Usage: python keep_both.py <file> [--theirs-first]
Only for append-only docs (catalog, changelog, scope rows). Prints how many hunks were resolved.
"""
import sys

path = sys.argv[1]
theirs_first = "--theirs-first" in sys.argv
with open(path, encoding="utf-8", newline="") as f:
    lines = f.read().split("\n")
out, ours, theirs, state, n = [], [], [], 0, 0
for ln in lines:
    s = ln.rstrip("\r")
    if state == 0 and s.startswith("<<<<<<< "):
        state, ours, theirs = 1, [], []
    elif state == 1 and s.startswith("||||||| "):
        state = 3
    elif state in (1, 3) and s == "=======":
        state = 2
    elif state == 2 and s.startswith(">>>>>>> "):
        out.extend(theirs + ours if theirs_first else ours + theirs)
        state, n = 0, n + 1
    elif state == 1:
        ours.append(ln)
    elif state == 2:
        theirs.append(ln)
    elif state == 3:
        pass
    else:
        out.append(ln)
assert state == 0, "unterminated conflict"
with open(path, "w", encoding="utf-8", newline="") as f:
    f.write("\n".join(out))
print(f"{path}: {n} hunks kept both")
