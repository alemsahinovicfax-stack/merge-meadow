# UI redesign art (Shop + Journal)

SVG art for the Shop/Journal redesign, in the game's style: flat background planes (no outline), sticker props and flowers with a dark outline (same recipe as `scripts/art/flowers_gen.py`), colors read live from the game data.

**Status (2026-12-26):** items 1 (season cards + motifs), 2 (skin stages) and 3 (flower backgrounds) are done; item 4 (Meadow tint run scene) is in progress. Items 5–7 (boosters, particles/ribbons/"New", Journal paper and frames) are made by the ui-capture session on its own branch with these `_tools/`.

## Rules every SVG follows
- `viewBox` on the root; layer groups are `<g id="layer-...">`
- No rasters, filters, masks, `<text>`, `<style>` or `<use>`. Gradients only `userSpaceOnUse` linear/radial (Godot ThorVG can draw them). `_tools/svgkit.validate` checks this on every write.
- Same-color shapes are merged into one `<path>` to keep node counts low.

## 1 · season_cards/ (done)
Per season (`country_bloom`, `frost_orchard`, `lantern_meadow`, `amber_canopy`, `moonlit_warren`, `coral_tide`, `starfall_glade`, `ember_fen`):

| File | What |
|---|---|
| `<season>/card.svg` | whole card, 1080 × 720, all layers |
| `<season>/layers/{sky,far,mid,near,rim,fx}.svg` | one file per parallax plane, viewBox `-80 0 1240 720` (80 px overscan each side: place at x = -80, slide up to ±80 px) |
| `<season>/motifs/*.svg` | animation pieces |

Planes, back to front: **sky** (gradient, sun/moon, clouds, stars, meteors), **far** (distant hills/trees), **mid** (main scenery: fence, pond, garlands, mounds, shore, clearing, pools), **near** (ground + texture), **rim** (flower frame in the lower corners from the season roster, front grass strip; also icicles at the top for Frost, wisteria for Lantern, hanging canopy for Amber), **fx** (ambient particles, each with its own id: `fx-petal-N`, `fx-flake-N`, `fx-firefly-N`, `fx-leaf-N`, `fx-star-N`, `fx-bubble-N`, `fx-twinkle-N`, `fx-ember-N` ... for one-by-one animation in prototypes).

Named elements to animate: `cloud-N`, `lantern-G-N` (Lantern), `light-beams`/`dapples` (Amber), `moon`, `twinkles`, `dew` (Moonlit), `foam`, `ripples` (Coral), `meteor-N`, `milky-way` (Starfall), `smoke-band-N` (Ember), `pond-shine`, `bunny-tracks` (Frost).

Calm zone for title/price: roughly x 180–900, y 90–400 (sky). Most detail sits in the bottom quarter and the left/right edges.

Motifs: Country Bloom `petal_a/b/c`, `butterfly` · Frost `snowflake_a/b/c`, `rime_edge` (tiles every 540 px), `rime_corner` · Lantern `lantern_lit`, `lantern_dim`, `firefly`, `garland_segment` (tiles 540) · Amber `leaf_maple/oak/round`, `light_beam` · Moonlit `moon_phase_0_new` … `moon_phase_7_waning_crescent`, `star_twinkle` · Coral `wave_foam`, `wave_ripple` (tile 540), `bubble`, `shell` · Starfall `shooting_star`, `twinkle`, `star_petal` · Ember `ember`, `spark`, `smoke_wisp`.

Previews: `season_cards/_sheet_cards.png`, `season_cards/_sheet_motifs.png`.

Frost Orchard top edge (fixed 2026-12-26): a snow ledge with chunky rounded icicles (`scene.ice_frame`), same piece on the Frost stage and in `motifs/rime_edge.svg`.

## 2 · skin_stages/ (done)
Pop-up preview stage per Pip skin, **960 × 1080**:

| Skin | Stage | Theme |
|---|---|---|
| `classic` | Classic Pip | home meadow, burrow with a round mint door, mailbox, fence, sun rays |
| `blossom` | Pip Blossom | white garden arch covered in blossom, blossom branches from the top corners, pink trees |
| `sky` | Pip Sky | standing on a cloud, rainbow, hot-air balloons, kite with bows, birds |
| `knight` | Sir Pip | little castle (gate, two towers with periwinkle roofs and gold pennants), bunting, banners with a flower crest, flagstone path |
| `frost` | Frost Pip | snowy firs, snowman in a berry-striped scarf, sled, snow ledge with icicles |
| `lantern` | Lantern Pip | dusk, two garlands of paper lanterns, lantern posts, tall grass, fireflies |
| `acorn` | Acorn Pip | big oak with a round door, maple canopy, mushrooms, acorns, light beams |
| `honey` | Honey Pip | honeycomb wall, honey dripping from the top, skep hive on a stand, honey pot, sunflowers, lavender, bees |
| `gardener` | Gardener Pip | fence with seed-packet bunting, rake and shovel, mint garden shed, raised beds (cabbage, carrots), flower pots |

Files: `<skin>/stage.svg` (all layers) and `<skin>/layers/{sky,back,ground,side,front,fx}.svg` (viewBox `-60 0 1080 1080`, 60 px overscan: place at x = -60).
- **Pip spot:** `pip-spot` (shadow ellipse in `layer-ground`). Pip's feet go at **(480, 880)**; the front rig at **×1.8** makes Pip about 410 px tall. Keep-clear box for Pip: x 330–630, y 450–890.
- Draw order: sky · back · ground · side · **Pip** · front · fx. `layer-front` sits over Pip (bottom grass, corners, the icicle/honey edge at the top) and never covers the feet.
- Animatable ids: `rays`, `cloud-N`, `rainbow-N`, `tower-flag-1/2`, `lantern-G-N`, `honeycomb`, `light-beams`, `fx-petal-N`, `fx-sparkle-N`, `fx-flake-N`, `fx-firefly-N`, `fx-leaf-N`, `fx-bee-N`, `fx-butterfly-N`, `fx-drop-N`, `fx-birds`.

The "10 looks of pack 2" (`claude/b24-cosmetics`, build 24 H3) are 5 skins (Frost, Lantern, Acorn, Honey, Gardener: stages here), 3 Meadow tints (Moonbeam, Peach, Mint: item 4 scene) and 2 album frames (Pressed Petals, Night Sky: item 7, done by the ui-capture session).

Previews: `skin_stages/_sheet_stages_with_pip.png` (the real Pip from `game/data/pip/rig.json` + `skins.json`, composed by `_tools/pip_compose.py`, preview only) and `skin_stages/_sheet_stages.png` (bare stages).

## 3 · flower_bg/ (done)
Backgrounds for the season pop-up and the flower buy sheet, 960 × 960, colors from each flower (T1/T2 use the petal colors, T3 the crystal colors of the `_t3` sprite).

| File | What |
|---|---|
| `<season>/<flower>_t1.svg`, `_t2.svg`, `_t3.svg` | one per flower (48) and tier |
| `<season>/_season_t1.svg` … `_t3.svg` | season-wide version (colors of the season's Epic flower) |

- Tier changes **richness**, not color (tier frames stay neutral, color = rarity, as in `UiPalette`): T1 = 10 rays + 6 small blooms; T2 = 28 rays, ring of dots, 10 blooms, corner leaves; T3 = 36 rays, a thin ring with 8 stars, 14 blooms, petal confetti, more sparkles.
- Light seasons use a pale wash of the petal color; night seasons (Lantern, Moonlit, Starfall, Ember) keep the season's night sky at the edges and the flower color only glows in the middle.
- Flower art goes in the middle: center **(480, 450)**, about 520 px, standing on `pedestal` (`layer-ground`) at y 700; `flower-spot` is its shadow.
- Layers: `bg` · `rays` (`rays`, `rays-2`: slow spin) · `deco` (`mini-N` blooms, `corner-leaves-N`) · `halo` (`halo`, `halo-dots`, `halo-ring`, `halo-stars`) · `ground` · `fx` (`fx-sparkle-N`, `fx-petal-N`: twinkle/float).
- 168 files, 3–48 KB, 26–93 nodes each. Generator: `_tools/gen_flower_bg.py` (`build(flower, tier, season)` can make any other combination).

Previews: `flower_bg/_sheet_all_t2.png` (all 48 flowers at T2 + season-wide) and `flower_bg/_sheet_tiers.png` (T1/T2/T3 per season).

## palettes.json
Extracted colors: season kit palettes, per-flower petal/center/crystal/leaf colors (from the T2/T3 sprites), Pip skin tokens, Meadow tints. Mockups and Godot can reuse it.

## Regenerate
```
python design/ui-redesign/art/_tools/gen_season_cards.py
python design/ui-redesign/art/_tools/gen_skin_stages.py
python design/ui-redesign/art/_tools/gen_flower_bg.py
pip install resvg-py   # renderer for the PNG previews (or set RESVG_PATH)
python design/ui-redesign/art/_tools/build_sheets.py
```
