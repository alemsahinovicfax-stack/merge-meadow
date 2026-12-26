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

## Regenerate
```
python design/ui-redesign/art/_tools/gen_boosters.py
set RESVG_PATH=<folder with resvg_py>   (or pip install resvg-py)
python design/ui-redesign/art/_tools/build_sheets_57.py boosters
```
