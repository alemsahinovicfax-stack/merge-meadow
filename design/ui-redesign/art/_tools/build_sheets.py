"""Contact sheets for design/ui-redesign/art (resvg; see sheet.py)."""
import glob, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sheet
from palettes import ART, SEASON_IDS, dump

def season_cards():
    base = os.path.join(ART, "season_cards")
    items = [(os.path.join(base, s, "card.svg"), s) for s in SEASON_IDS]
    sheet.contact_sheet(items, os.path.join(base, "_sheet_cards.png"), "Season cards 1080x720 (card.svg)", 540, 2)
    mot = []
    for s in SEASON_IDS:
        for p in sorted(glob.glob(os.path.join(base, s, "motifs", "*.svg"))):
            mot.append((p, f"{s[:10]}/{os.path.basename(p)[:-4]}", "#2B2F45" if s in ("lantern_meadow", "moonlit_warren", "starfall_glade", "ember_fen") else "#E8F0F4"))
    sheet.contact_sheet(mot, os.path.join(base, "_sheet_motifs.png"), "Season card motifs (animation pieces)", 200, 7, thumb_h=200)

def skin_stages():
    """Stages with the real Pip composited in (preview only, temp files)."""
    import tempfile
    import pip_compose
    from gen_skin_stages import ALL, PIP_X, PIP_Y, PIP_S, TITLES
    base = os.path.join(ART, "skin_stages")
    tmp = tempfile.mkdtemp(prefix="mm_stage_prev_")
    items, bare = [], []
    for k in ALL:
        src = os.path.join(base, k, "stage.svg")
        items.append((pip_compose.stage_with_pip(src, os.path.join(tmp, k + ".svg"), k, PIP_X, PIP_Y, PIP_S),
                      f"{k} · {TITLES.get(k, k)}"))
        bare.append((src, k))
    sheet.contact_sheet(items, os.path.join(base, "_sheet_stages_with_pip.png"),
                        "Skin preview stages 960x1080 (Pip from the game rig, preview only)", 360, 3)
    sheet.contact_sheet(bare, os.path.join(base, "_sheet_stages.png"), "Skin preview stages (bare stage.svg)", 240, 5)


def flower_bg():
    from palettes import season_flowers
    base = os.path.join(ART, "flower_bg")
    items = []
    for s in SEASON_IDS:
        for f in season_flowers(s):
            items.append((os.path.join(base, s, f"{f['id']}_t2.svg"), f"{f['id'][:16]} t2"))
        items.append((os.path.join(base, s, "_season_t2.svg"), f"{s[:12]} · season"))
    sheet.contact_sheet(items, os.path.join(base, "_sheet_all_t2.png"),
                        "Flower backgrounds · all flowers, tier 2 (last = season-wide)", 180, 7)
    tiers = []
    for s in SEASON_IDS:
        for t in (1, 2, 3):
            tiers.append((os.path.join(base, s, f"_season_t{t}.svg"), f"{s[:13]} t{t}"))
    sheet.contact_sheet(tiers, os.path.join(base, "_sheet_tiers.png"),
                        "Flower backgrounds · tier 1 / 2 / 3 richness (season-wide versions)", 200, 6)


def meadow_tint():
    """Cards with the real Pip (back view, as in the run) composited in; temp files only."""
    import tempfile
    import pip_compose
    from gen_meadow_tint import PIP_Y, CARD_Y0, variants
    base = os.path.join(ART, "meadow_tint")
    tmp = tempfile.mkdtemp(prefix="mm_tint_prev_")
    pip = f'<g transform="translate(540 {PIP_Y - CARD_Y0}) scale(1.0)">{pip_compose.pip_svg_group("classic", view="back")}</g>'
    swish = open(os.path.join(base, "motifs", "lane_swish.svg"), encoding="utf-8").read()
    swish = swish[swish.index(">", swish.index("<svg")) + 1:swish.rindex("</svg>")]
    cards, scenes = [], []
    for i, (vid, tint, label) in enumerate(variants()):
        src = os.path.join(base, vid, "card.svg")
        s = open(src, encoding="utf-8").read()
        if i == 1:  # one card shows a lane change (Pip between lanes 2 and 3 + swish)
            p2 = pip.replace("translate(540 ", "translate(700 ")
            sw = f'<g transform="translate(430 {PIP_Y - CARD_Y0 - 140})">{swish}</g>'
            s = s.replace('<g id="layer-fx">', sw + p2 + '<g id="layer-fx">', 1)
        else:
            s = s.replace('<g id="layer-fx">', pip + '<g id="layer-fx">', 1)
        out = os.path.join(tmp, vid + ".svg")
        open(out, "w", encoding="utf-8").write(s)
        cards.append((out, f"{vid} · {'x'.join(str(v) for v in tint) if tint else 'no tint'}"))
        scenes.append((os.path.join(base, vid, "scene.svg"), vid))
    sheet.contact_sheet(cards, os.path.join(base, "_sheet_cards.png"),
                        "Meadow tint · run track card 1080x720 (Pip back view, preview only)", 400, 3)
    seas = []
    for sid in SEASON_IDS:
        src = os.path.join(base, "season_colors" if sid == "country_bloom" else os.path.join("seasons", sid), "card.svg")
        s = open(src, encoding="utf-8").read().replace('<g id="layer-fx">', pip + '<g id="layer-fx">', 1)
        out = os.path.join(tmp, "season_" + sid + ".svg")
        open(out, "w", encoding="utf-8").write(s)
        seas.append((out, sid))
    sheet.contact_sheet(seas, os.path.join(base, "_sheet_seasons.png"),
                        "Run track card per season (no tint; tints multiply any of these)", 300, 4)
    sheet.contact_sheet(scenes, os.path.join(base, "_sheet_scenes.png"),
                        "Meadow tint · full run screen 1080x1920", 180, 6)


SECTIONS = {"season_cards": season_cards, "skin_stages": skin_stages, "flower_bg": flower_bg, "meadow_tint": meadow_tint}

if __name__ == "__main__":
    dump(os.path.join(ART, "palettes.json"))
    for name in (sys.argv[1:] or list(SECTIONS)):
        SECTIONS[name]()
