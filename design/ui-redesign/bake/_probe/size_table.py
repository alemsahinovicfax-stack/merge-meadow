"""U5: tabela veličine po grupi iz izvještaja `redesign-bake.ps1 -Measure -Report <json>`.

python design/ui-redesign/bake/_probe/size_table.py r1.json [r2.json ...] [--md]

Za svaki dio (`tag`): broj slika, Mpx, pa za svaki format MB u AAB-u (deflate sadržaja .ctex, kako ga AAB
čuva) i MB u VRAM-u kad su sve slike dijela učitane. MB = 10^6 B.
"""
import json
import sys
from collections import OrderedDict

FORMATS = [("lossless", "Lossless"), ("lossy", "Lossy 0,7"), ("astc", "ASTC 4×4"), ("etc2", "ETC2"), ("astc8", "ASTC 8×8")]


def main():
    files = [a for a in sys.argv[1:] if not a.startswith("--")]
    md = "--md" in sys.argv
    tags = OrderedDict()
    for f in files:
        data = json.load(open(f, encoding="utf-8"))
        for it in data["items"]:
            key = f"{it['group']} / {it['tag']}"
            t = tags.setdefault(key, {"n": 0, "px": 0, "cover": 0.0, **{k: [0, 0] for k, _ in FORMATS}})
            t["n"] += 1
            t["px"] += it["px"]
            t["cover"] += it.get("cover", 1.0) * it["px"]
            for k, _ in FORMATS:
                a, v = it.get(k, [0, 0])
                t[k][0] += max(0, a)
                t[k][1] += max(0, v)
    if md:
        head = "| Dio | n | Mpx | " + " | ".join(f"{n} AAB / VRAM" for _, n in FORMATS) + " |"
        print(head)
        print("|" + "---|" * (3 + len(FORMATS)))
        for key, t in tags.items():
            cells = " | ".join(f"{t[k][0] / 1e6:.2f} / {t[k][1] / 1e6:.1f}" for k, _ in FORMATS)
            print(f"| {key} | {t['n']} | {t['px'] / 1e6:.2f} | {cells} |")
    else:
        for key, t in tags.items():
            cells = "  ".join(f"{n} {t[k][0] / 1e6:6.2f}/{t[k][1] / 1e6:6.1f}" for k, n in FORMATS)
            print(f"{key:36s} n={t['n']:4d} {t['px'] / 1e6:6.2f} Mpx pokriveno {100 * t['cover'] / max(1, t['px']):3.0f}%  {cells}")


if __name__ == "__main__":
    main()
