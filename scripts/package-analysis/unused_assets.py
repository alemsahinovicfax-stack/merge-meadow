"""Kandidati za nekorištene assete: fajl iz game/assets (i ostalih res foldera) čije se ime
(bez ekstenzije) ne pojavljuje ni u jednom tekstualnom izvoru igre. Dinamičke putanje (npr.
"%s_t%d.svg") se hvataju grubo: provjerava se i ime bez sufiksa _tN / _home / _run / _arena itd.
python -I unused_assets.py <game_dir> <b22.json>"""
import io
import json
import os
import re
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
game = sys.argv[1]
pkg = json.load(open(sys.argv[2])) if len(sys.argv) > 2 else None

TEXT_EXT = (".gd", ".tscn", ".tres", ".json", ".cfg", ".godot", ".gdshader", ".csv", ".txt")
SKIP_DIRS = {".godot", "android", "export", "addons", "test"}
ASSET_EXT = (".png", ".svg", ".jpg", ".jpeg", ".webp", ".ogg", ".wav", ".mp3", ".ttf", ".otf", ".woff2")

corpus = []
for root, dirs, files in os.walk(game):
    rel = os.path.relpath(root, game).replace("\\", "/")
    top = rel.split("/")[0]
    if top in SKIP_DIRS and top != "addons":
        dirs[:] = []
        continue
    if top == "addons":
        dirs[:] = []
        continue
    for f in files:
        if f.endswith(TEXT_EXT) and not f.endswith(".import"):
            try:
                corpus.append(open(os.path.join(root, f), encoding="utf-8", errors="replace").read())
            except OSError:
                pass
text = "\n".join(corpus)

# veličina u paketu po izvornom imenu (iz AAB-a builda 22)
pkg_size = {}
if pkg:
    for name, c, u in pkg["rows"]:
        if "/.godot/imported/" in name:
            src = name.split("/.godot/imported/")[1]
            src = re.sub(r"-[0-9a-f]{32}\.[a-z0-9]+$", "", src)
            pkg_size[src] = pkg_size.get(src, 0) + c

# Šabloni iz koda: string literal s %s / %d → regex na kraj putanje.
lits = set(re.findall(r'"([^"\n]{3,200})"', text))
fmt_res = []
for l in lits:
    if "%" in l and ("/" in l or "." in l):
        pieces = re.split(r"%[-+ 0#]*\d*(?:\.\d+)?[sdif]", l.replace("res://", ""))
        fixed = "".join(pieces)
        if len(fixed) < 6 or not (re.search(r"\.(svg|png|ogg|wav|jpg|webp|ttf|otf)$", l) or "/" in fixed):
            continue
        rx = ".*".join(re.escape(x) for x in pieces)
        try:
            fmt_res.append(re.compile(rx + "$"))
        except re.error:
            pass

cands = []
for root, dirs, files in os.walk(game):
    rel = os.path.relpath(root, game).replace("\\", "/")
    top = rel.split("/")[0]
    if top in SKIP_DIRS:
        dirs[:] = []
        continue
    for f in files:
        if not f.lower().endswith(ASSET_EXT):
            continue
        relpath = (rel + "/" + f).lstrip("./")
        if f in text or relpath in text:
            continue
        if any(r.search(relpath) for r in fmt_res):
            continue
        parts = relpath.split("/")
        dir_hits = [("/".join(parts[i:-1]) + "/") for i in range(len(parts) - 1) if ("/".join(parts[i:-1]) + "/") in text]
        kind = "dir-ref" if dir_hits else "no-ref"
        cands.append((pkg_size.get(f, 0), relpath, kind))

cands.sort(key=lambda r: -r[0])
tot = sum(c[0] for c in cands if c[2] == "no-ref")
print(f"kandidata {len(cands)}; bez ikakve reference {sum(1 for c in cands if c[2]=='no-ref')}, u paketu {tot/1e3:.0f} KB")
for size, p, kind in cands:
    print(f"{size/1e3:7.1f} KB  {kind:13} {p}")
