---
type: produkcija
status: aktivan
milestone: M8
tags: [build-24, kozmetika, trail, wip]
povezano:
  - kozmetika-3
  - kozmetika-paket-3
ai_sažetak: "Sačuvan rad (2026-12-25) na kozmetici paket 3 (slot Trail, 6 ukrasa, 14 500 C) na grani claude/b24-cosmetics-3: kod, testovi i docs su gotovi i testirani (GUT 309/309, 16 smokeova, FPS A/B); ostaju slike iz cosmetics_3_capture i ponovljeno hub mjerenje na mirnoj mašini."
---

# WIP · Build 24 kozmetika paket 3 (Trail) — stanje

> Rad je sačuvan na zahtjev vlasnika 2026-12-25 („ništa da se ne izgubi"). Grana `claude/b24-cosmetics-3` (iz `claude/b24-cosmetics` + spec iz `claude/design-next-wave-f58516`), **nije spojena u master**. Podplan s detaljima: [[06-production/build-24/kozmetika-3|kozmetika-3]].

## Gotovo i testirano

- **Slot Trail, 6 ukrasa, 14 500 C:** Flower Arches 1500, Paper Lanterns 2000, Little Windmills 2000, Mushroom Rings 2500, Bunting Flags 2500, Crystal Posts 4000. `catalog_version` 3.
- **Uvezano:** Shop · Looks (sekcija Trail, NEW + tačka), Ormar (4. tab), run (čvor `TrailDecor`, desni rub, najviše jedan na ekranu, bez sudara), pregled `trail`, save bez novog ključa. Pillar 2: samo izgled.
- **Art (prva verzija):** `scripts/art/trail_decor_gen.py` → `game/assets/run/trail/*.svg` (+ `.import`, `svg/scale=1.25`), `slot_trail.svg`, `trail_decor.json`. Tabela za zamjenu Claude Design artom: podplan § 4.
- **GUT:** 309 / 309 (+14: `test_trail_decor_catalog`, `test_trail_decor_spawn`).
- **Smokeovi:** 16 / 16 (`run_trail_decor` novi, `shop_looks_v2` i `wardrobe` s korakom Trail, `text_clip_audit`, `touch_scroll`, `shop*`, `meta_hub_flow` …).
- **FPS A/B u runu:** najveći dodatak +0,22 ms medijana (Little Windmills), budžet +0,3 ms; teksture +≤ 1,1 MB.
- **Memorija huba:** Home +0,1 MB (lijeno učitavanje radi), poslije Shopa +2,6 MB.
- **Docs:** podplan `build-24/kozmetika-3.md`, red u `scope-i-granice`, changelog, bilješke u `kozmetika-paket-3` i `odluke-za-vlasnika` (D4).

## Šta ostaje

1. **Slike** iz `game/scripts/dev/cosmetics_3_capture.gd` (`k3_1` run u 8 sezona, `k3_2` pokret, `k3_3` Shop, `k3_4` Ormar) u `docs/06-production/build-24/kozmetika-slike/` (folder nije u gitu), pa ih pregledati i upisati u podplan § 9. Skica svih ukrasa na 8 tla već postoji tamo: `k3_0_skica_svih_ukrasa_8_sezona.png` (nije u gitu).
2. **`.uid` za `cosmetics_3_capture.gd`** još ne postoji (nastaje na sljedećem `godot-import.ps1`); commitati ga, pa vratiti `.import` EOL šum.
3. **Ponoviti hub mjerenje** (`MM_PART=hub`, s paketom i `MM_PACK3=0`) kad je slobodno ≥ 1 GB RAM-a: prvo mjerenje s paketom je krenulo uz ~750 MB slobodnog, pa trzanje Homea (1014 ms) nije uporedivo. Upisati u podplan § 6.1.
4. Spajanje: grana stoji na `claude/b24-cosmetics` (paket 2), koja ni sama nije u masteru — spajati redom: paket 2, pa paket 3.
5. Kasnije: CD art po [[06-production/build-23/cd-brief-kozmetika-3|cd-brief-kozmetika-3]]; prije uploada `screen-matrix.ps1` i `release-check.ps1`.

## Komande za provjeru (Git Bash, iz korijena worktreeja)

Jedan Godot proces u isto vrijeme, ≥ 1 GB slobodnog RAM-a, APPDATA uvijek na praznom scratch folderu (nikad pravi save).

```bash
G="$USERPROFILE/Downloads/Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe"
SCR='C:\Temp\mm_scratch'   # bilo koji prazan folder

# GUT (očekivano 309 / 309)
APPDATA="$SCR" powershell -NoProfile -ExecutionPolicy Bypass -File scripts/gut-run.ps1

# Povezani smokeovi
APPDATA="$SCR" powershell -NoProfile -ExecutionPolicy Bypass -File scripts/smoke-all.ps1 -Workers 1 -CleanSave \
  -Filter '^(run_trail_decor|shop_looks_v2|wardrobe|shop_open|meta_hub_flow|text_clip_audit|touch_scroll)_smoke$'

# Slike (prozor van ekrana, bez zvuka)
MM_PART=all MM_OUT="$(pwd -W)/docs/06-production/build-24/kozmetika-slike" APPDATA="$SCR" \
  "$G" --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 -s res://scripts/dev/cosmetics_3_capture.gd

# FPS A/B u runu i memorija huba (s paketom 3 / bez)
MM_PART=run APPDATA="$SCR" "$G" --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 -s res://scripts/dev/cosmetics_3_bench.gd
MM_PART=hub MM_PACK3=1 APPDATA="$SCR" "$G" --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 -s res://scripts/dev/cosmetics_3_bench.gd
MM_PART=hub MM_PACK3=0 APPDATA="$SCR" "$G" --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 -s res://scripts/dev/cosmetics_3_bench.gd
```

## Povezano

- [[06-production/build-24/kozmetika-3|kozmetika-3]] · [[06-production/build-23/kozmetika-paket-3|kozmetika-paket-3]]
- [[06-production/_index|← Produkcija]]
