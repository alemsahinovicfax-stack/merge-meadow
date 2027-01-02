---
type: iskustvo
status: koncept
milestone: —
tags: [ui, redizajn, snimci]
povezano: [inventar-shop-journal, vizuelni-snimak-stila, ui-i-art-alati]
ai_sažetak: Hub UI redizajna — snimci svih postojećih ekrana (Shop, Journal, ostalo), inventar Shopa i Journala i snimak vizuelnog stila iz koda.
---

# UI redizajn — polazno stanje

Roditelj: [[04-experience/_index|Iskustvo]].

Potpuna promjena izgleda i UI/UX-a počinje od Shopa i Journala. Prije redizajna snimljeni su svi postojeći ekrani, da novi dizajn ostane u duhu postojeće grafike.

| Dokument | Šta je |
|---|---|
| [[inventar-shop-journal]] | Svaki element Shopa i Journala: stanja, tap, skripta i linija, art, spisak stavki; linkovi na snimke |
| [[vizuelni-snimak-stila]] | Boje (hex), fontovi, zaobljenja, rubovi, sjene, dugmad, ikone, komponente, hub chrome; nedosljednosti |
| `snimci/shop/`, `snimci/journal/` | Shop i Journal na 1080×2400 (20:9) i 1080×1920 (16:9), stanja na 20:9, duge slike cijelih tabova (spisak u inventaru) |
| `snimci/ostalo/` | Ostali ekrani na 1080×2400 (spisak ispod) |

**Kako je snimljeno (2026-12-25, stari ekrani prije redizajna):** `.\scripts\ui-redesign-capture.ps1` (dijelovi `shop`, `shop_iap`, `journal`, `other`) → `game/scripts/dev/ui_redesign_capture.gd`. Obje skripte su obrisane u koraku UZ (2027-01): tih ekrana više nema, a Journal dio je pucao na novom Journalu. Vrati ih iz gita (`f658c73`) ako zatreba stari kod. Nove ekrane snimaju skripte paketa (`*_matrix_capture.gd`, `screen-matrix.ps1`). Hub se crta u SubViewport u logičkim px telefona, prozor je van ekrana, bez zvuka; save je kopija probnog savea (`%TEMP%\mm_preview_b23`: Amber Canopy, 15 000 coina), animacije uključene.

## Ostali ekrani (`snimci/ostalo/`, 1080×2400)

| Snimak | Šta je |
|---|---|
| `01`–`04_home_sezona_*` | Home: kartice besplatnih sezona (izbor sezone, tab Journey) — Amber Canopy, Country Bloom, Frost Orchard, Lantern Meadow |
| `05`–`07_home_premium_*` | Home, tab Themes: Ember Fen (kupljena, „Yours"), Moonlit Warren i Starfall Glade (za coine) |
| `10`, `11_polje_amber_canopy_pip_*` | Polje sezone s Pipom (dva trenutka), dugmad Gift / Goals / Choose / Looks / Seasons / Play / Endless |
| `12`–`14_wardrobe_*` | Wardrobe (Ormar): Pip, Meadow, Album (slike su od prije 2026-12-31, s pilulama „ko trči“ kojih više nema) |
| `15_daily_goals` | Daily goals (modal s polja) |
| `16_level_path` | Level Path (put levela) |
| `18_polje_country_bloom` | Polje druge sezone |
| `20`, `21_settings*` | Settings, vrh i dno (dev dugmad su samo u debug buildu) |
| `30_camp_vrh` | Camp (kartica sljedeće teme, Seeds / Flowers, prodaja) |
| `40_arena` | Arena |
| `50`–`52_run_*` | Run: Amber Canopy, Country Bloom, Frost Orchard (po dva trenutka) |
| `53`, `54_run_*_meadow_*` | Run s Meadow tintom (Moonbeam Meadow, Peach Haze) — tint je blag, mijenja samo modulate trake |
| `55_endless_run_*` | Endless run (HUD s vremenom i tempom) |
| `60`–`63_kraj_*` | Kraj runa: Run Complete (pa poslije animacije), Run Failed, Endless s novim rekordom |

**Nije snimljeno:** pop-up poruke i sitnice (po dogovoru); Level Path nema skrola u ovoj verziji.
