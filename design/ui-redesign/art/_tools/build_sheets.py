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

if __name__ == "__main__":
    dump(os.path.join(ART, "palettes.json"))
    season_cards()
