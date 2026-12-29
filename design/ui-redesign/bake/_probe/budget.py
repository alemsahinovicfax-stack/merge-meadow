"""U5: preporučeni format po dijelu → AAB po paketu i VRAM otvorenog ekrana, iz izvještaja mjerenja.

python design/ui-redesign/bake/_probe/budget.py measure.json [measure_landC.json ...]

Brojevi su iz `redesign-bake.ps1 -Measure` (AAB = deflate sadržaja .ctex, VRAM = w × h × bajtova po pikselu,
bez mipmapa). VRAM ekrana je zbir slika koje ekran drži učitane (pravilo 7: samo dok je ekran otvoren,
najviše trenutna + sljedeća sezona). MB = 10^6 B.
"""
import fnmatch
import json
import sys

# dio (group / tag) → (paket, format). Dijelovi kojih nema ovdje su alternative koje se NE preporučuju.
PLAN = {
    "common / ui": ("common", "lossless"),
    "common / fx": ("common", "lossless"),
    "common / season_scene.back": ("common", "astc"),
    "common / season_scene.front": ("common", "astc"),
    "common / season_scene.parts": ("common", "astc"),
    "p_seasons / card_motifs": ("U1 Seasons", "astc"),
    "p_seasons / flower_bg": ("U1 Seasons", "lossless"),
    "p_looks / stage_B.back": ("U2 Looks", "astc"),
    "p_looks / stage_B.front": ("U2 Looks", "astc"),
    "p_looks / land_C.back_masked": ("U2 Looks", "astc"),
    "p_looks / land_C.front_trim": ("U2 Looks", "astc"),
    "p_boosters / merge_hint_motifs": ("U3a Boosters", "lossless"),
    "p_boosters / loot_icon": ("U3a Boosters", "lossless"),
    "p_journal / page_A.full": ("U4 Journal", "astc"),
    "p_journal / headers": ("U4 Journal", "astc"),
    "p_journal / tabs": ("U4 Journal", "lossless"),
    "p_journal / flower_cards": ("U4 Journal", "astc"),
    "p_journal / flower_small": ("U4 Journal", "lossless"),
    "p_journal / portraits": ("U4 Journal", "astc"),
    "p_journal / book": ("U4 Journal", "lossless"),
    "p_journal / dividers": ("U4 Journal", "lossless"),
}

S1, S2 = "country_bloom", "frost_orchard"  # trenutna + sljedeća sezona (primjer)
SCENE = ["common:season_scene/{s}/*", "common:season_scene/{s}/parts/*"]

# Ekran → obrasci "grupa:out" slika koje drži učitane.
SCREENS = {
    "Seasons lista (5 kartica: 3 vidljive ±1)": [p.format(s=s) for s in
        ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy", "moonlit_warren"] for p in SCENE]
        + [f"p_seasons:motifs/*/{s}/*" for s in ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy", "moonlit_warren"]],
    "Seasons lista, mali RAM (3 vidljive)": [p.format(s=s) for s in
        ["country_bloom", "frost_orchard", "lantern_meadow"] for p in SCENE],
    "Pop-up sezone (scena + 2 pozadine cvijeta)": [p.format(s=S1) for p in SCENE]
        + ["p_seasons:flower_bg/*/country_bloom/sunflower_t2.png", "p_seasons:flower_bg/*/country_bloom/sunflower_t3.png"],
    "Looks: Pip bina (trenutni + sljedeći skin)": ["p_looks:stages/classic/*", "p_looks:stages/blossom/*"],
    "Looks: snimak runa (trenutna + sljedeća sezona)": [f"p_looks:land_C/{s}/*" for s in (S1, S2)],
    "Journal: stranica + scena (trenutna + sljedeća)": ["p_journal:page_A/base.png"]
        + [p.format(s=s) for s in (S1, S2) for p in SCENE]
        + [f"p_journal:headers/*{s}*" for s in (S1, S2)]
        + ["p_journal:headers/strip_base.png", "p_journal:tabs/_row.png", "p_journal:tabs/*_idle.png",
           f"p_journal:tabs/{S1}_active.png", "p_journal:tabs/dot_*", "p_journal:dividers/*base*", "p_journal:book/*base*"],
    "Journal: detalj cvijeta (hero + kartica)": ["p_journal:page_A/base.png"] + [p.format(s=S1) for p in SCENE]
        + ["p_journal:flower/card_common_normal.png", "p_journal:flower/portrait_common.png"],
}


def main():
    files = [a for a in sys.argv[1:] if not a.startswith("--")]
    items = []
    for f in files:
        items += json.load(open(f, encoding="utf-8"))["items"]
    fmt_of = {}
    pk = {}
    for it in items:
        key = f"{it['group']} / {it['tag']}"
        if key not in PLAN:
            continue
        pack, fmt = PLAN[key]
        fmt_of[(it["group"], it["out"])] = fmt
        a, v = it[fmt]
        row = pk.setdefault(pack, {"n": 0, "px": 0, "aab": 0, "vram": 0})
        row["n"] += 1
        row["px"] += it["px"]
        row["aab"] += a
        row["vram"] += v
    print("| Paket | slika | Mpx | AAB MB | VRAM MB (sve učitano) |")
    print("|---|---|---|---|---|")
    tot = {"n": 0, "px": 0, "aab": 0, "vram": 0}
    for pack, r in pk.items():
        print(f"| {pack} | {r['n']} | {r['px'] / 1e6:.1f} | {r['aab'] / 1e6:.2f} | {r['vram'] / 1e6:.1f} |")
        for k in tot:
            tot[k] += r[k]
    print(f"| **Ukupno** | {tot['n']} | {tot['px'] / 1e6:.1f} | **{tot['aab'] / 1e6:.2f}** | {tot['vram'] / 1e6:.1f} |")
    print()
    print("| Ekran | slika | VRAM MB (preporuka) | VRAM MB da je sve RGBA8 |")
    print("|---|---|---|---|")
    for name, pats in SCREENS.items():
        n = 0
        v = 0
        raw = 0
        for it in items:
            gk = f"{it['group']}:{it['out']}"
            if not any(fnmatch.fnmatch(gk, p) for p in pats):
                continue
            fmt = fmt_of.get((it["group"], it["out"]))
            if fmt is None:
                continue
            n += 1
            v += it[fmt][1]
            raw += it["px"] * 4
        print(f"| {name} | {n} | {v / 1e6:.1f} | {raw / 1e6:.1f} |")


if __name__ == "__main__":
    main()
