"""Contact sheets for items 5-7 (boosters/, fx/, ui/, journal/); resvg, one SVG at a time."""
import glob
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sheet
from palettes import ART

DARK = "#2B2F45"
LIGHT = "#E8F0F4"


def rel(p, base):
    return os.path.relpath(p, base).replace(os.sep, "/")[:-4]


def boosters():
    base = os.path.join(ART, "boosters")
    items = []
    for p in ["merge_hint/scene.svg", "merge_hint/scene_drag.svg", "merge_hint/scene_merged.svg",
              "muncher_eat/scene.svg", "loot_burst/country_bloom/scene.svg", "loot_burst/frost_orchard/scene.svg",
              "loot_burst/lantern_meadow/scene.svg"]:
        items.append((os.path.join(base, p), p[:-4]))
    for p in sorted(glob.glob(os.path.join(base, "loot_burst", "*", "icon.svg"))):
        items.append((p, rel(p, base), LIGHT))
    for p in sorted(glob.glob(os.path.join(base, "muncher_eat", "frames", "*.svg"))):
        items.append((p, rel(p, base), LIGHT))
    for p in sorted(glob.glob(os.path.join(base, "merge_hint", "motifs", "*.svg"))):
        items.append((p, rel(p, base), "#BCDCA0"))
    sheet.contact_sheet(items, os.path.join(base, "_sheet.png"),
                        "5 · Boosters: Merge Hint, Muncher, Loot Burst", 340, 4, thumb_h=227)


def folder(name, title, cols=6, w=200, bg_of=None):
    base = os.path.join(ART, name)
    items = []
    for p in sorted(glob.glob(os.path.join(base, "**", "*.svg"), recursive=True)):
        r = rel(p, base)
        if "/layers/" in "/" + r:
            continue
        items.append((p, r, bg_of(r) if bg_of else LIGHT))
    sheet.contact_sheet(items, os.path.join(base, "_sheet.png"), title, w, cols, thumb_h=w)


FX_DARK = ("fireflies", "sparkle/sparkle_soft", "sparkle/glint", "sparkle/dust", "sparks/ember", "sparks/spark_ring",
           "moon/moon_crescent", "stars/shooting", "drops/rain")


def fx():
    folder("fx", "6 · Particles (fx/)", cols=7, w=170, bg_of=lambda r: DARK if r.startswith(FX_DARK) else LIGHT)


def ui():
    folder("ui", "6 · UI ornaments (ui/)", cols=6, w=210, bg_of=lambda r: "#FBEDD7")


def journal():
    pages = {"headers/moonlit": "#DFE1FF", "headers/lantern": "#E9E1F5", "headers/starfall": "#E6E0FA",
             "headers/ember": "#F7E4D8", "headers/amber": "#FBF1DE", "headers/frost": "#EEF4FB",
             "headers/coral": "#EAF7F6", "headers/country": "#F4F9EF"}
    folder("journal", "7 · Journal art (journal/): paper, dividers, headers, flower frames, book", cols=7, w=190,
           bg_of=lambda r: next((v for k, v in pages.items() if r.startswith(k)), "#F4EFE6"))


if __name__ == "__main__":
    for w in sys.argv[1:] or ["boosters"]:
        globals()[w]() if w in globals() else None
