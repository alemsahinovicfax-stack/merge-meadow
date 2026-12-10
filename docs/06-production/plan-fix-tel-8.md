---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, run, home, polje, raritet, ux]
povezano:
  - plan-fix-tel-8a-run-rasipanje
  - plan-fix-tel-8b-polje-berba
  - plan-fix-tel-8c-sanduk-ikona
  - plan-fix-tel-8d-raritet-boje
  - plan-fix-tel-8e-boostovi-korpa
  - plan-fix-tel-7
  - CHECKPOINT
ai_sažetak: "FIX-TEL-8 glavni plan (2026-12-09): rasipanje nagrade (kao grm) za svaki pickup u runu i berbu na polju, bug sivila ubranog cvijeta, sjeme uz berbu, nova ikona dnevnog sanduka, raritet striktno bojama (plava/ljubičasta/zlatna, bez zvjezdica) svuda, redizajn liste boostova i izbora sjemena za korpu. Pet pod-planova, podagenti paralelno."
---

# FIX-TEL-8 — Rasipanje, raritet bojama, polje, boostovi (glavni plan)

> Roditelj: [[06-production/_index|06-production]] · Prethodni krug: [[plan-fix-tel-7|plan-fix-tel-7]] · 2026-12-09
> Zahtjev vlasnika: „ponovo napravi plan za kreiranje više planova, možeš raditi u više sesija i podagenata u isto vrijeme … ne štedi vrijeme i tokene.“ Slike vlasnika: kartice sezona, Merge Hint, album, boostovi, Basket seed, stash Seeds / Flowers, „Not enough seeds“.

## Prijave i šta je nađeno

| # | Prijava | Nalaz | Pod-plan |
|---|---------|-------|----------|
| 1 | Animacija kao kad Pip prođe kroz grm (raspe se, ode u zbir) i za običan novčić i sjeme; samo ilustracija, bez bijele pozadine; poruka „koliko i šta“ bez pozadina | Obični pickup: krem **pilula** „+1“ (`pickup_pill.gd`); grm: goli novčići (sviđa se) ali sjeme u krem disku (`RewardBush.SeedDisc`); poruka ispod čipa crta disk (`FloatPop.with_seed`) | [[plan-fix-tel-8a-run-rasipanje\|8a]] |
| 2 | Cvijet na polju nekad ne posivi odmah (poslije Arene + skupljanja) | Pipovo njuškanje (`play_sniff` → `_kill_fx`) ubije tween berbe prije nego što postavi sivi ★1; `_tap_flower` prepisuje potpis rostera i sakrije promjenu iz Arene | [[plan-fix-tel-8b-polje-berba\|8b]] |
| 3 | Berba: novčići se raspu do brojača; velika šansa i za sjeme tog cvijeta, leti do brojača sjemena | Danas „+N“ FloatPop i tajmer 0,45 s; sjemena nema | [[plan-fix-tel-8b-polje-berba\|8b]] |
| 4 | Ikona dnevnog sanduka koja se klikće nije dobila novi izgled | Stanje „spreman“ je lavanda poklon-kutija — skoro isto kao stari crtež; novo izgleda samo „uzet“ | [[plan-fix-tel-8c-sanduk-ikona\|8c]] |
| 5 | Testeri miješaju tier i raritet — okviri i pozadinske boje se razlikuju po ekranima; izbaciti zvjezdice, raritet striktno plava / ljubičasta / zlatna; i u merge runu (Areni) | vidi 8d — popis svih mjesta | [[plan-fix-tel-8d-raritet-boje\|8d]] |
| 6 | Tab s listom boostova — puni redizajn; Basket seed — puni redizajn | `main_menu.gd` + `main_menu.tscn` (UpgradesPanel, BasketPickerOverlay) | [[plan-fix-tel-8e-boostovi-korpa\|8e]] |

## Temelji (glavna sesija, prije podagenata)

- `scripts/visual/scatter_burst.gd` (`ScatterBurst`) — zajedničko rasipanje: lepeza oko izvora → luk do čipa, bazen Sprite2D, budžet 24, Reduce motion 1 komad. Test `scatter_burst_smoke.gd`. Koriste ga 8a i 8b.
- `UiPalette` rarity API (8d temelj): `rarity_bg_color / rarity_edge_color / rarity_deep_color / rarity_frame_style / rarity_name`, `TIER_FRAME_BG/EDGE`; zlatna r3 `#FFDB80` (bila krem = PRICE_BG). Run dio boja rariteta (halo, prstenovi) radi 8a.

## Ko radi šta (paralelno)

Izmjene FIX-TEL-5/6/7 nisu commitane → worktree ne bi imao taj kod. Paralelno rade **podagenti u istom checkoutu**, na fajlovima koji se ne preklapaju:

| Radnik | Pod-plan | Fajlovi |
|--------|----------|---------|
| Podagent 8a | run rasipanje | `run/pickup_fx.gd`, `pickup_pill.gd`, `run_bush_fx.gd`, `reward_bush.gd`, `run_controller.gd` (pickup handleri), `run_pickup_feed.gd`, `float_pop.gd` (seed grana) |
| Podagent 8b | polje | `season_field*.gd`, `field_harvest.gd`, `game_state.gd` (`field_*`), `meta_hub_controller.gd` (berba), `economy_sim.gd` |
| Podagent 8c | sanduk | `home_gift_card.gd`, `assets/home/daily_chest_*`, `daily_chest_gen.py` |
| Podagent 8d-1 | raritet: Camp + Arena + Merge Hint + „Not enough seeds“ | `camp/*`, `ui_camp.gd`, `ui_arena*.gd`, `popup_button.gd`, `need_seed_tile.gd`, `coach_bubble.gd` |
| Podagent 8d-2 | raritet: Album + Home kartice + Shop + loot + Level Path + vodič | `ui_journal.gd`, `collection_*`, `home_v3_*`, `season_stage.gd`, shop kartice, `reward_chip.gd`, `level_path_*`, `guide_hub.gd` (★ linije) |
| Podagent 8e | boostovi + korpa | `main_menu.gd`, `main_menu.tscn`, `home_basket_picker_icon.gd`, `field_upgrades_button.gd` |
| Glavna sesija | temelji, integracija, testovi, sim provjera, kapija, docs | `docs/`, `scatter_burst.gd`, `ui_palette.gd` |

Pravila za podagente: bez `docs/` (osim slika u `fix-tel-8-slike/`), bez `release-check`, bez `smoke-all`, vlastiti APPDATA slot (`mmrun.sh`), projekat se mora kompajlirati u svakom trenutku (#82), „prije“ se mjeri prije izmjene (bez `git stash`).

## Gotovo kad

- Svaki pod-plan: test + slike prije / poslije.
- Puni `smoke-all`, GUT, `release-check.ps1` → `RELEASE OK`, version code 18.
- Izvještaj `telefon-playtest-1209b-izvjestaj.md`; `scope-i-granice.md`, `changelog.md`, `ekonomija-brojevi.md`, `greske-katalog.md`, CHECKPOINT.
