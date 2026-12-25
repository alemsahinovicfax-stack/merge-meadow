"""Poredi dva AAB/APK paketa: fajlovi koji su nestali / dodani / promijenili veličinu (komprimovano).

python -I aab_diff.py old.aab new.aab [--min 2000]
"""
import sys
import zipfile

sys.stdout.reconfigure(encoding="utf-8")


def norm(name: str) -> str:
    for pre in ("assetPackInstallTime/assets/", "base/assets/", "assetPackInstallTime/", "base/"):
        if name.startswith(pre):
            return name[len(pre):]
    return name


def load(path: str) -> dict:
    with zipfile.ZipFile(path) as z:
        return {norm(i.filename): (i.compress_size, i.file_size) for i in z.infolist() if not i.is_dir()}


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    min_b = 2000
    if "--min" in sys.argv:
        min_b = int(sys.argv[sys.argv.index("--min") + 1])
        args = [a for a in args if a != str(min_b)]
    a, b = load(args[0]), load(args[1])
    tot_a = sum(c for c, _ in a.values())
    tot_b = sum(c for c, _ in b.values())
    gone = sorted(((a[k][0], k) for k in a.keys() - b.keys()), reverse=True)
    new = sorted(((b[k][0], k) for k in b.keys() - a.keys()), reverse=True)
    changed = sorted(((b[k][0] - a[k][0], k) for k in a.keys() & b.keys() if abs(b[k][0] - a[k][0]) >= min_b),
                     key=lambda x: x[0])
    print(f"stari {tot_a/1e6:.3f} MB ({len(a)} fajlova)  novi {tot_b/1e6:.3f} MB ({len(b)})  razlika {(tot_b-tot_a)/1e6:+.3f} MB")
    print(f"-- nestalo {len(gone)}: {sum(c for c, _ in gone)/1e6:.3f} MB")
    for c, k in gone[:40]:
        print(f"   - {c/1e3:8.1f} KB  {k}")
    print(f"-- dodano {len(new)}: {sum(c for c, _ in new)/1e6:.3f} MB")
    for c, k in new[:40]:
        print(f"   + {c/1e3:8.1f} KB  {k}")
    print(f"-- promijenjeno (>= {min_b} B): {len(changed)}, ukupno {sum(d for d, _ in changed)/1e6:+.3f} MB")
    for d, k in changed[:25] + (changed[-15:] if len(changed) > 40 else []):
        print(f"   ~ {d/1e3:+8.1f} KB  {k}")


if __name__ == "__main__":
    main()
