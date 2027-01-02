# UI redesign art · items 5–7 (boosters, particles & UI ornaments, Journal)

Companion to `README.md` (items 1–4, session ui-art). Same rules: SVG only, `viewBox` on the root, layer groups `<g id="layer-...">`, no rasters / filters / masks / `<text>` / `<style>` / `<use>`, gradients only `userSpaceOnUse`. `_tools/svgkit.validate` checks every file on write.

**One addition:** art that reuses the game's own drawings (flower sprites from `game/assets/sprites/flowers/`, Muncher parts from `game/assets/muncher/`) embeds them path-for-path inside `<g transform="matrix(...)">` (`_tools/embed.py`). Godot's ThorVG and resvg both draw this.

Colours come from the game data and the UI kit v0 (`claude/ui-kit-f5144a`, `design/ui-redesign/kit/tokens.css`): ink `#2D3436`, cream `#FFF8F0`, paper `#FBEDD7`, gold `#FFD56B` / edge `#E3B23C` / soft `#FFE8B8`, mint `#A8E6CF` / soft `#DCF5EC`, peach `#FFB88C`, pink-deep `#F2899F` (New), rarity blue / violet / gold.

## 5 · boosters/

| Path | What |
|---|---|
| `merge_hint/scene.svg` | Merge Hint preview, 1080 × 720: Country Bloom Arena meadow (the real `UiArenaV2.FIELDS` recipe + kit override), 9 seed chips drawn like `ArenaChipDraw` (SeedBase, hard shadow, rim in rarity colour, dark well, cropped flower sprite), the hinted daisy pair with **PULSE** and **PARTNER** rings, tap ripple, hand pressing seed A, dotted drag trail with chevron |
| `merge_hint/scene_drag.svg`, `scene_merged.svg` | storyboard: A lifted (×1.12, −3°, shadow 18) halfway along the trail · T2 daisy at B with the MERGE flash ring and sparkles |
| `merge_hint/layers/*.svg` | `field-ground`, `field-scatter`, `seeds`, `seed-a`, `seed-b`, `hint`, `trail`, `merge-fx`, `hand` — same viewBox, stack 1:1 |
| `merge_hint/motifs/` | `hand_point`, `hand_press` (fingertip at (−50, −100); rotate about it), `hint_ring_t1/t2/partner`, `hint_brackets` (the Shop marker: 4 corner brackets, ink 18 + mint 10), `merge_flash`, `seed_daisy_t1/t2`, `trail_dots` |
| `muncher_eat/scene.svg` | Nibbs eating in the Amber Canopy Arena, next to the empty nest. The Muncher is the real rig (`data/muncher/rig.json`) posed by the real clip `m_eat_front` (eyes squeeze/happy, chomp open/shut, paws at the mouth, crumbs from `fx_frames`); he holds a seed at `EATEN_SCALE` 0.62 with the pink chomp bite |
| `muncher_eat/frames/eat_0…5.svg` | the Muncher alone at t = 0, 0.06, 0.12, 0.2, 0.3, 0.37 s of `m_eat_front` (0.5 s loop), same viewBox as the scene |
| `muncher_eat/layers/*.svg` | `field-ground`, `field-scatter`, `nest`, `seeds` |
| `loot_burst/<season>/scene.svg` | Loot Burst, 1080 × 720, for each season whose ★3 the booster gives (`country_bloom` pumpkin, `frost_orchard` crystal peony, `lantern_meadow` midnight lotus): season sky, glow, two ray rings that fade out (rotate `rays` about the centre), gold portrait, the ★3 crystal sprite, 5 small ★3 flying out with streaks (`fly-1…5`), sparkles, **+5** badge (ink pill, cream rim, drawn numerals) |
| `loot_burst/<season>/icon.svg` | 512 × 512, same without the sky (Shop card / toast) |
| `loot_burst/<season>/layers/*.svg` | `bg`, `glow`, `rays`, `portrait`, `flower`, `fly`, `sparkles`, `badge` |

Animation notes (game constants, `ui_arena.gd`, `arena_seed_chip.gd`):
- Hint ring pulse period 0.7 s (alpha only). Drag lift 0.12 s to ×1.12 / −3°. Merge pop ×1.3 in 0.26 s.
- Hand loop (suggested, 2.2 s): fade in at A 150 ms → press 120 ms (`hand_press`) → follow the trail 700 ms ease-in-out (quadratic, A (290, 420) → control (540, 250) → B (790, 450) in scene px; field y = scene y + 230) → release → merge pop at B → fade out 200 ms.
- Loot Burst: `rays` spin ~12°/s, `fly-N` start at the centre and ease out to their place (stagger 60 ms), then the badge pops (`--ease-back`).

Numerals: there is no `<text>`, so `arena_art.draw_text` / `badge_text` draw rounded single-stroke digits (0–9, +, −, ×) as stroked paths. Use them for `+5`, `+60` and the like; live labels stay Nunito in the game.

Preview: `boosters/_sheet.png`.

## 6 · fx/ (particles) and ui/ (small UI ornaments)

One particle per file, **centred viewBox: (0, 0) is the pivot**. Engines spawn, rotate, scale and fade them; the note in each file gives a suggested motion. Ambient particles have a tonal outline (a darker shade of their own colour), like the season card motifs; UI pieces have the ink sticker outline.

| Folder | Files |
|---|---|
| `fx/sparkle/` | `sparkle_cream` (ink, light screens), `sparkle_gold`, `sparkle_soft` (no outline, dark scenes), `twinkle_8`, `glint` (crystal / coin shine), `dust` |
| `fx/petals/` | `petal_{round,notch,slim}_{pink,rose,peach,cream,lavender,mint,butter}`, `petal_notch_pink_flip` (swap for a 3D tumble), `petal_pressed` (flat, veined: Pressed Petals grain) |
| `fx/fireflies/` | `firefly`, `firefly_dim`, `firefly_mint` (ids `glow` / `halo` / `core` for a pulse), `firefly_trail` |
| `fx/drops/` | `drop`, `drop_dew`, `drop_splash`, `rain_streak`, `drop_amber` |
| `fx/stars/` | `star_gold`, `star_small`, `star_empty`, `star_rank_3` (★★★, ids `star-1…3` for a 1-2-3 pop), `shooting_star` |
| `fx/moon/` | `moon_0_new` … `moon_7_waning_crescent` (UI sticker moons, 96 × 96, same size: swap or cross-fade), `moon_crescent_glow` |
| `fx/sparks/` | `spark`, `ember`, `spark_burst` (claim / buy / merge pop), `spark_ring` (tap feedback) |
| `fx/confetti/` | single pieces: `rect`, `curl`, `circle`, `tri`, `star` in mint / peach / lavender / gold / pink / sky |
| `fx/bursts/` | `confetti_purchase` (44 pieces in a cone above a button, ids `confetti-N`), `sparkle_ring` (`sparkle-N`), `petal_shower` (`petal-N`) |
| `ui/ribbons/` | `banner_{mint,peach,gold,lavender,pink,plum,rarity1,rarity2,rarity3}` (600 × 160: band, folded tails, stitch line; the title is drawn by the UI on the band), `corner_sash_{pink,gold,mint,lavender}` (card's top-right corner at (220, 0)), `bookmark_{peach,mint,lavender,gold}`, `tag_gold` |
| `ui/frames/` | `card_frame_{base,common,rare,epic,owned,wearing,locked,selected,gold}`: 330 × 420 card at (0, 0) in a 20 px margin; ink 6, radius 53, hard shadow 11 (kit `--bw`, `--r-lg`, `--sh-card` × 2.667); rarity band 10 + dashed or plain inner line. 9-slice margins 69 px |
| `ui/badges/` | `badge_new` (pink-deep pill, cream NEW), `badge_new_burst` (12-point sticker), `badge_new_ribbon`, `badge_new_dot` (tabs / thumbnails), `badge_check` (Owned) |
| `ui/corners/` | `corner_{vine,petals,stars,gold,lace}`, 160 × 160, the corner at (0, 0); mirror for the other three |
| `ui/card_bg/` | `card_bg_{common,rare,epic,owned,wearing,coin,locked,paper,night}`, 330 × 420, to sit inside a frame (clip to its radius). Rarity backgrounds repeat the rarity shape (circle / rhombus / hexagon, kit K10) at 32 % |

Previews: `fx/_sheet.png`, `ui/_sheet.png`.

## 7 · journal/ (Bloom Album)

Made to fit the Journal spec decisions (`claude/mock-journal-b1da3d`, `design/ui-redesign/journal/spec.md`): Album as a book with divider tabs (★3 emblem, name on the active tab, reward / NEW dots, lock), a season banner that collapses into a real strip in the frame's paper colour (fixes #2 and #7), cards three per row with the rarity plate, rarity mark, two name lines and T1·T2·T3 dots, the "+60" claim pill, a full-page flower detail, a page turn around the spine.

**Re-skinnable by the journal frames.** Everything a frame changes is generated once per frame from one parameter set, the spec's `--jf-*` points. `journal/frames.json` has the values (and the season tokens), so Godot / the mockup can read them, and a new frame is one more entry:

| Parameter | base (no frame) | gold (Golden Album) | pressed (Pressed Petals) | night (Night Sky) |
|---|---|---|---|---|
| paper / shade | `#FFF8F0` / `#F3E6D3` | `#FFF8F0` / `#F6E7C6` | `#FFF7EE` / `#F8E3DC` | `#F7F4FF` / `#E4E2F6` |
| grain | dots | gold flecks | petals | stars |
| band / edge / width | `#E9DCC8` / `#CBC2B6` / 6 | `#E8C44A` / `#B8901E` / 10 | `#F2B8C6` / `#B8607A` / 10 | `#3B5292` / `#1B2650` / 10 |
| plaque / ink / edge | `#FBEDD7` / ink / ink | `#FFD56B` / `#1A1A14` / `#B8901E` | `#F7C9D4` / ink / `#B8607A` | `#2F4277` / `#FFF3C4` / `#1B2650` |
| ribbon | `#FFB88C` | `#E8C44A` | `#F2899F` | `#FFD56B` |
| ornament | leaves | filigree + gem | petals | stars + crescent |
| active segment | `#FFB88C` | `#E8C44A` | `#F2B8C6` | `#3B5292` |

Gold / pressed / night start from `cosmetics.json` (`look.frame` colour, edge, plaque, plaque_ink, paper, ornament; radius 14).

| Path | What |
|---|---|
| `paper/grain_<frame>_tile.svg` | 270 × 270 **seamless** paper tile (grain wraps across the edges) |
| `paper/page_<frame>.svg` + `paper/layers/page_<frame>_{paper,grain,vignette,band,corners,plaque,ribbon}.svg` | a whole page skin 1080 × 1633 (UiJournal.PAGE_H): paper, grain, edge vignette + fibres, frame band (10 / r 14 + inner hairline), 4 corner ornaments, title plaque, bookmark ribbon |
| `dividers/divider_{flourish,dots,stitch}_<frame>.svg` | 960 wide: tapered lines with the frame's centre motif · dot row · sewn seam |
| `headers/<season>/ornament.svg` | 1032 × 200 season header sprays (season flowers from `flora.py`, leaves, season motifs: clover, snowflake, lantern, leaves, sparkles, shells, stars, embers); calm centre x 260–772 for "Chapter N", the name and the count |
| `headers/<season>/emblem.svg` | medallion with the season's real ★3 sprite (tabs, banner, strip) |
| `headers/strip_<frame>.svg` | collapsed season strip 1032 × 132 in the frame's paper, emblem slot left, room for "4 / 6 kept", crystals, "Collect N" |
| `flower/card_{common,rare,epic}_<state>.svg`, `card_unknown`, `card_locked` | 328 × 460 cards (spec 123 × 172 css): states `normal`, `new` (NEW tag), `claim` (gold glow, "+60" coin pill, sparkles), `week` (WEEK label on the plate, not in the name line: fix #6); unknown = black silhouette 28 %; locked = silhouette + padlock |
| `flower/mark_{common,rare,epic}.svg` | rarity marks (circle / rhombus / hexagon with facet) |
| `flower/tier_dots_{0..3}.svg` | T1·T2·T3 dots (mint, T3 gold) |
| `flower/portrait_<rarity>.svg` | 680 × 680 round frame for the full-page flower detail (flower box ~420) |
| `flower/photo_corner_<frame>.svg` | album photo corners in the frame colours, mirror for 4 |
| `book/spine_<frame>.svg` | 110 × 1633 spine with ribs and stitching; the page turn pivots on its right edge |
| `book/plaque_<frame>.svg`, `book/ribbon_<frame>.svg`, `book/corner_<frame>.svg` | title plaque, bookmark next to the title, corner ornament |
| `book/tabs/<season>_{idle,active,locked}.svg` | divider tabs in the season accent (kit `--s-accent`): idle 150 × 116 with the ★3 emblem, active 300 × 132 with the name area, locked grey with a silhouette and padlock |
| `book/tabs/dot_{reward,new}.svg`, `book/tabs/_row.svg` | tab dots; the whole row in book order (preview) |

Text (title, season names, flower names, "Chapter N", counts) stays live Nunito in the UI; the art only leaves room for it. The few built-in words (NEW, WEEK, +60) are drawn strokes so the files stay text-free; they can be swapped for live labels.

Preview: `journal/_sheet.png`.

## Regenerate
```
python design/ui-redesign/art/_tools/gen_boosters.py
python design/ui-redesign/art/_tools/gen_fx_ui.py
python design/ui-redesign/art/_tools/gen_journal.py
set RESVG_PATH=<folder with resvg_py>   (or pip install resvg-py)
python design/ui-redesign/art/_tools/build_sheets_57.py boosters fx ui journal
```
