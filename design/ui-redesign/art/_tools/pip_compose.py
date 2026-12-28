"""Front-view Pip from the real rig (game/data/pip/rig.json + skins.json), as SVG.

PREVIEW ONLY: the result nests the part SVGs (<svg> inside <svg>), fine for the
contact sheets, not meant for Godot (the game draws Pip with its own rig).
"""
from __future__ import annotations

import json
import math
import os
import re

from palettes import REPO

RIG = json.load(open(os.path.join(REPO, "game", "data", "pip", "rig.json"), encoding="utf-8"))
SK = json.load(open(os.path.join(REPO, "game", "data", "pip", "skins.json"), encoding="utf-8"))
SKINS = {s["key"]: s for s in SK["skins"]}
EXPR = RIG["expressions"]

_cache = {}


def _part(res_path, recolor):
    p = os.path.join(REPO, "game", res_path.replace("res://", "").replace("/", os.sep))
    key = (p, tuple(sorted(recolor.items())))
    if key in _cache:
        return _cache[key]
    s = open(p, encoding="utf-8").read()
    s = re.sub(r"<metadata>.*?</metadata>", "", s, flags=re.S)
    s = re.sub(r"<!--.*?-->", "", s, flags=re.S)
    vb = re.search(r'viewBox="([^"]+)"', s).group(1)
    inner = re.sub(r"^.*?<svg[^>]*>", "", s, count=1, flags=re.S)
    inner = re.sub(r"</svg>\s*$", "", inner.strip())
    for a, b in recolor.items():
        inner = re.sub(re.escape(a), b, inner, flags=re.I)
    _cache[key] = (vb, inner)
    return _cache[key]


def _mat(pos, rot, scale):
    r = math.radians(rot)
    c, s = math.cos(r), math.sin(r)
    sx, sy = scale
    return (c * sx, s * sx, -s * sy, c * sy, pos[0], pos[1])


def _mul(P, L):
    return (P[0] * L[0] + P[2] * L[1], P[1] * L[0] + P[3] * L[1],
            P[0] * L[2] + P[2] * L[3], P[1] * L[2] + P[3] * L[3],
            P[0] * L[4] + P[2] * L[5] + P[4], P[1] * L[4] + P[3] * L[5] + P[5])


def pip_svg_group(skin="classic", expr="happy", view="front"):
    """Return SVG markup (a <g>) of Pip with feet at (0, 0), frame units (~230 tall)."""
    sk = SKINS[skin]
    rec = sk.get("recolor", {})
    ovs = {o["id"] for o in sk.get("overlays", [])}
    repl = sk.get("replace", {}).get(view, {})
    gz = sk.get("gz", {}).get(view, {})
    ex = dict(zip(EXPR["nodes"], EXPR["sets"].get(expr, EXPR["sets"]["neutral"])))
    nodes = RIG["views"][view]["nodes"]
    byid = {n["id"]: n for n in nodes}
    world = {}
    zsum = {}
    order = []
    for i, n in enumerate(nodes):
        par = n["parent"]
        M = _mat(n["pos"], n["rot_deg"], n["scale"])
        z = gz.get(n["id"], n["z"])
        if par:
            M = _mul(world[par], M)
            z = zsum[par] + z
        world[n["id"]] = M
        zsum[n["id"]] = z
        if n.get("visible") is False:
            continue
        if "skin" in n and n["skin"] != skin:
            continue
        if "overlay" in n and n["overlay"] not in ovs:
            continue
        sp = repl.get(n["id"]) or n.get("sprite")
        if "frames" in n:
            fr = ex.get(n["id"], n.get("default_frame"))
            sp = n["frames"].get(fr) or n["frames"][n["default_frame"]]
        if not isinstance(sp, dict):
            continue
        if n["id"] == "shadow":
            continue
        order.append((z, i, n["id"], sp))
    order.sort(key=lambda t: (t[0], t[1]))
    out = []
    for z, i, nid, sp in order:
        vb, inner = _part(sp["file"], rec)
        M = world[nid]
        ox, oy = sp["offset"]
        w, h = sp["size"]
        out.append(f'<g transform="matrix({M[0]:.4f} {M[1]:.4f} {M[2]:.4f} {M[3]:.4f} {M[4]:.2f} {M[5]:.2f})">'
                   f'<svg x="{ox}" y="{oy}" width="{w}" height="{h}" viewBox="{vb}" preserveAspectRatio="none" '
                   f'overflow="visible">{inner}</svg></g>')
    return "<g>" + "".join(out) + "</g>"


def stage_with_pip(stage_svg_path, out_path, skin, x, y, scale):
    """Insert Pip (feet at x, y) into a copy of the stage SVG before layer-front."""
    s = open(stage_svg_path, encoding="utf-8").read()
    pip = f'<g transform="translate({x} {y}) scale({scale})">{pip_svg_group(skin)}</g>'
    if '<g id="layer-front">' in s:
        s = s.replace('<g id="layer-front">', pip + '<g id="layer-front">', 1)
    else:
        s = s.replace("</svg>", pip + "</svg>")
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    open(out_path, "w", encoding="utf-8").write(s)
    return out_path
