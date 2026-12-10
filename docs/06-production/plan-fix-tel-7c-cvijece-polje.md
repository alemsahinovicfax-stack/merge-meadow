---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, home, polje, ekonomija, interakcija]
povezano:
  - plan-fix-tel-7
  - ekonomija-brojevi
  - design-pillars
ai_sažetak: "FIX-TEL-7c: cvijeće na polju se bere tapom — ★3 cvijet daje 2/3/5 coina po rijetkosti (najviše 60 coina dnevno), postaje sivi ★1 izdanak, raste u ★2 pa ★3 za 1 run ili 2 sata po koraku; tap na izdanak / prazno mjesto daje oblačić s objašnjenjem. Analiza: 13 mjesta, isti šablon u svih 8 sezona."
---

# 7c — interaktivno cvijeće na polju

> Roditelj: [[plan-fix-tel-7|plan-fix-tel-7]] · Ekonomija: [[02-design/ekonomija-brojevi|ekonomija-brojevi]] · Pillar 2: [[01-vision/design-pillars|design-pillars]]

## Analiza — koliko cvijeća ima i po kojem pravilu

Izvor: `data/seasons/seasons_kit.json` (`spots`) + `seasons.json` (`seed_type_ids`), pravilo rasta `season_field._rebuild_flowers`.

| Mjesto u rosteru | Rijetkost | Mjesta na polju | Veličine (px) |
|---|---|---|---|
| 0, 1, 2 (npr. Clover, Daisy, Buttercup) | ★ obična (1) | 2 × 3 = 6 | 88 + 116 |
| 3, 4 (npr. Tulip, Sunflower) | ★★ (2) | 2 × 2 = 4 | 88 + 136 |
| 5 (npr. Pumpkin) | ★★★ rijetka (3) | 3 | 88 + 136 + 168 (najveći, naprijed) |
| **Ukupno** | | **13** | |

- **Isti šablon u svih 8 sezona** (4 besplatne + 4 teme) — provjereno skriptom, nema odstupanja. Rjeđi cvijet = više i veća mjesta (rijetki je „zvijezda" polja).
- Mjesto izraste kad je ta vrsta **bar jednom** uzgojena do ★3 (prag 1 od 2026-10-16). Prodaja ★3 u Campu ga ne vene.
- Zaključak: broj nije haos i ne treba ga mijenjati. Nagrada za berbu prati isti šablon (rijetkost).

## Ekonomija (simulacija `economy_sim.gd`, prosječan igrač, 2026-12-09)

- Put kroz 4 besplatne sezone: ~417 runova, ~26 dana, ~41 000 coina ukupno → **~1 570 coina / dan**, ~98 / run (run ~41, prodaja cvijeća ~31, Level Path ~21, dnevni poklon ~5).
- Dnevni poklon = 75 C + 5 sjemena; Arena combo max 30 C / dan.
- Cilj berbe: **mala, stalna nagrada za igranje na polju**, ≤ ~4 % dnevnog prihoda — ne smije postati „farma" ni zamijeniti runove (Pillar 1: svaki run se isplati).

## Odluka — berba

1. **Tap na izrasli ★3 cvijet = berba:** latice + „+N" coin uleti u brojač gore. Nagrada po rijetkosti: **2 / 3 / 5 coina** (puno polje = 6·2 + 4·3 + 3·5 = **39**).
2. **Dnevni strop 60 coina** od berbe (kao Arena combo strop). Poslije stropa berba i dalje radi (latice, zvuk), ali „+0" se ne prikazuje — oblačić jednom kaže „Field coins full today".
3. **Ubrani cvijet postaje sivi ★1 izdanak**, pa raste: ★1 siv → ★2 u boji → ★3 (spreman). **Jedan korak = 1 završen run (bilo koja sezona, i pad) ILI 2 sata** — zbraja se. Puno polje se obnovi za 2 runa ili 4 sata.
   - Zašto i run i sat: run veže polje za igranje (Pillar 1), sat da igrač koji samo navrati vidi da se nešto desilo (Pillar 3).
4. **Tap na izdanak / pupoljak:** blagi trzaj + oblačić „Blooms after 1 run · or 1h 20m".
5. **Tap na prazno mjesto (zemlja):** oblačić „Grow Tulip to ★3 in the Arena" — odgovara testerima „a šta je ovo".
6. **Pip** dotrči / onjuši ubrani cvijet (postojeće stanje SNIFF), ako šeta.
7. **Jednokratni savjet**: prvi put kad je polje otvoreno, tutorijal gotov i bar jedan cvijet spreman — vodič (Guide) pokaže tap na cvijet: „Tap a bloom to pick it — it grows back after a run."

### Pillar 2 (Fair F2P) — provjera

- Nema reklame ni kupovine za brži rast, nema tajmera koji kažnjava; propušteno se ne gubi (cvijet čeka spreman). ✔
- Strop 60 / dan → nema „obavezne" dnevne rutine; to je sitniš uz dnevni poklon. ✔

## Tehnika

- Novi domen `scripts/economy/field_harvest.gd` (`FieldHarvestDomain`, RefCounted, kao `BloomInboxDomain`): `picked = {season: {spot: [pick_unix, runs_at_pick]}}`, `runs_total`, `coins_day`, `coins_today`; `stage(season, spot, now)` (0 siv ★1, 1 ★2, 2 = spreman), `pick(...)`, `coins_for(type)`, `secs_to_next(...)`, `note_run()`. Sačuvan u saveu (`field_harvest`), reset s novom igrom.
- `GameState.finish_run` → `field_harvest.note_run()` (i tutorijal runovi).
- `SeasonField`: `mouse_filter = PASS` samo dok je polje otvoreno (u = 1); tap = pritisak + puštanje < 24 px, nije hub swipe; pogodak od naprijed prema nazad (rect × 1,15); nikad ne krade dugmad (ona su iznad).
- `SeasonFieldFlower.setup_spot(type, side, tier)` već crta ★1 / ★2 — dodati `grey` (desaturacija) za ubrani izdanak.
- Hub: `meta_hub_controller.show_coin_earn_from(global_pos, amount)` — FloatPop od cvijeta do brojača.
- Zvukovi: postojeći (`pickup`/`coin` za berbu, `ui_denied` mekši za „još raste") — bez novih fajlova.
- Reduce motion: latice i trzaj kroz `UiMotion` (bez čestica i trzaja kad je uključen).

## Test

- `field_harvest_smoke` (headless): domen — stage po runu i po satu, strop 60, save/load okruglo; polje — tap na ★3 daje coine i pravi ★1 sivi, tap na izdanak ne daje ništa i pokaže oblačić, tap na zemlju pokaže tekst s imenom vrste, poslije 2 `note_run` cvijet je opet ★3; swipe preko polja ne bere; dugmad iznad polja (Play, Gift, Looks) i dalje primaju tap.
- Postojeći: `season_meadow_smoke`, `home_field_overlay_smoke`, `fixes_1016_smoke`, `guide_smoke`, `reduce_motion_smoke`, `touch_scroll_smoke`.
- Slike: polje s mješavinom (spreman / siv / ★2 / zemlja + oblačić).
