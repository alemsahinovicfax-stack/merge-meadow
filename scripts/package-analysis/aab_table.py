"""Razvrstaj sadržaj AAB/APK-a po kategorijama (komprimovano = ono što puni fajl).
Upotreba: python -I aab_table.py <paket.aab|apk> [--top N] [--json out.json]"""
import json
import io
sys_stdout_fix = True
import re
import sys
import zipfile
from collections import defaultdict

path = sys.argv[1]
top = 40
out_json = None
args = sys.argv[2:]
for i, a in enumerate(args):
    if a == "--top":
        top = int(args[i + 1])
    if a == "--json":
        out_json = args[i + 1]

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
z = zipfile.ZipFile(path)
rows = []
for info in z.infolist():
    if info.is_dir():
        continue
    rows.append((info.filename, info.compress_size, info.file_size))

# Godot: assets/.godot/imported/<ime>-<hash>.<ext> → izvor po imenu; assets/<putanja> izvorni fajlovi.
def category(name: str) -> str:
    n = name
    for pre in ("base/", "assetPackInstallTime/"):
        if n.startswith(pre):
            n = n[len(pre):]
    m = re.match(r"lib/([^/]+)/(.+)$", n)
    if m:
        abi, so = m.groups()
        if "godot_android" in so:
            return f"native: Godot ({abi})"
        return f"native: ostalo ({abi})"
    if n.startswith("dex/") or re.match(r"classes\d*\.dex$", n):
        return "dex (Java/Kotlin: AdMob, Play, Godot, pluginovi)"
    if n.startswith("assets/"):
        a = n[len("assets/"):]
        low = a.lower()
        if a.startswith(".godot/imported/"):
            ext = low.rsplit(".", 1)[-1]
            src = a[len(".godot/imported/"):]
            if ext == "ctex":
                return "teksture (.ctex)"
            if ext in ("sample",):
                return "zvuk (WAV → .sample)"
            if ext in ("oggvorbisstr",):
                return "muzika/zvuk (Ogg)"
            if ext in ("mp3str",):
                return "muzika/zvuk (MP3)"
            if ext in ("fontdata",):
                return "fontovi (.fontdata)"
            if ext in ("scn", "res"):
                return "importovane scene/resursi"
            return f"importovano .{ext}"
        if a.startswith(".godot/"):
            return "Godot meta (.godot/*)"
        if low.endswith(".svgsrc"):
            return "SVG tekst (data/svg_src)"
        if low.endswith((".gdc", ".gd", ".gde")):
            return "skripte"
        if low.endswith((".scn", ".tscn")):
            return "scene"
        if low.endswith((".tres", ".res")):
            return "resursi (.tres/.res)"
        if low.endswith(".import") or low.endswith(".remap"):
            return "import/remap fajlovi"
        if low.endswith((".ttf", ".otf", ".woff", ".woff2")):
            return "fontovi (sirovi)"
        if low.endswith((".json", ".cfg", ".csv", ".txt", ".md")):
            return "podaci (json/cfg/csv/txt)"
        if low.endswith((".png", ".svg", ".jpg", ".jpeg", ".webp")):
            return "sirove slike (bez importa)"
        if low.endswith((".ogg", ".wav", ".mp3")):
            return "sirovi zvuk (bez importa)"
        return "assets: ostalo"
    if n.startswith("res/") or n == "resources.pb":
        return "Android res (ikone, splash, layouti)"
    if n.startswith("manifest/") or n.endswith("AndroidManifest.xml"):
        return "manifest"
    if n.startswith("root/") or n.startswith("META-INF") or n.startswith("BUNDLE-METADATA"):
        return "meta (META-INF, root, bundle)"
    return "ostalo"

cat = defaultdict(lambda: [0, 0, 0])
for name, c, u in rows:
    k = category(name)
    cat[k][0] += c
    cat[k][1] += u
    cat[k][2] += 1

total_c = sum(c for _, c, _ in rows)
total_u = sum(u for _, _, u in rows)
import os
fsize = os.path.getsize(path)
print(f"fajl: {fsize/1e6:.1f} MB ({fsize:,} B); stavke komprimovano {total_c/1e6:.1f} MB, raspakovano {total_u/1e6:.1f} MB, {len(rows)} fajlova")
print(f"{'kategorija':58} {'kompr. MB':>9} {'rasp. MB':>9} {'%':>5} {'fajlova':>7}")
for k, (c, u, n) in sorted(cat.items(), key=lambda kv: -kv[1][0]):
    print(f"{k:58} {c/1e6:9.2f} {u/1e6:9.2f} {100*c/total_c:5.1f} {n:7d}")

print(f"\nNajvećih {top} fajlova (komprimovano):")
for name, c, u in sorted(rows, key=lambda r: -r[1])[:top]:
    print(f"{c/1e6:7.2f} {u/1e6:7.2f}  {name}")

if out_json:
    json.dump({"file": path, "size": fsize, "rows": rows}, open(out_json, "w"))
