---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, build-24, integracija, merge, testovi]
povezano:
  - integracija
  - dizajn-sljedeci-talas
  - odluke-za-vlasnika
  - tezina-levela
  - notifikacije
  - run
  - arena
  - sjemenka-sedmice
  - rijetkost-oblik
  - journal-sezona
  - pip-polje
  - kozmetika-2
  - analitika-v2
  - greske-katalog
  - ekonomija-brojevi
ai_sažetak: "Integraciona grana build 24 (claude/build24-integration, od build23-integration, lokalno, nije pushana): 6 grana spojeno redom, sukobi i kako su riješeni, katalog grešaka build 24 prenumerisan na #118–#126, analitika gb / weekly_bloom / look_buy povezana, Pip na polju s poklonom i Home na 3 omjera provjereni slikama, ekonomija build 23 + 24 = dizajn § 11.9, rezultati GUT-a i smoke-alla, odluke za vlasnika."
---

# Build 24 — integraciona grana

> **Grana:** `claude/build24-integration`, napravljena od `claude/build23-integration` (37c6ab9) 2026-12-25, samo lokalno u worktreeu `quizzical-boyd-46890b`. **Nije pushana, master nije diran.** Version code / name nisu dirani, `release-check.ps1` nije pokrenut, AAB nije pravljen. U master je spaja glavna sesija kad vlasnik kaže. Prethodni korak: [[06-production/build-23/integracija|integracija build 23]].

## Ukratko

- Spojeno svih **6 grana** builda 24 (redom ispod). Nijedna nije dobila nove commitove poslije spajanja. Nova grana `claude/b24-cosmetics-3` ima samo merge dizajn-dokumenata koji su već unutra; to je početak paketa 3, nije za ovaj build.
- Sukobi su bili u `game_state.gd`, `level_path.gd`, `project.godot`, hubu, Settingsu, Home polju, Journalu, kartici sezone, smokeovima Home tačaka i dokumentima. **Sve funkcije su zadržane i rade zajedno.**
- Katalog grešaka: grane builda 24 su uzele #110, #112, #115, #117, #118, #119 i #120, koji su se sudarali međusobno i s build 23. Sada su **#118–#126 jedinstveni**, a reference u changelogu, pod-planovima i kodu su ispravljene.
- Analitika povezana (čekala je spajanje): **`gb`** u dnevnom zbiru, **`weekly_bloom`** {s, d}, **`look_buy`** {it, c, d}. Weekly bloom coini dobili svoj izvor **`e_week`** (bili bi `e_other`).
- **Pip na polju:** dok drži poklon (G4) nema sezonske interakcije ni rekvizita; poslije predaje pravim dodirom sezonski klip opet radi. **Home na 16:9, 19,5:9 i 21:9:** bez preklapanja, tačke na Areni, Homeu i Shopu gore, „This week“ vidljiv.
- **Nađen i popravljen sudar grana:** tagline sezone (§ 8.6) je prelazio preko vijenca pune livade (D3). Vijenac sada ide ispod taglinea; katalog **#127**.
- Ekonomija build 23 + 24 na spojenim podacima je **ista kao dizajn § 11.9**: Amber casual 61,0 → 45,0 dana (−26 %), average 44,6 → 34,6 (−23 %), skilled −10 %.
- GUT **555 / 555** (56 / 56 skripti). Pun smoke-all **još nije pokrenut** (rad sačuvan za kasnije, vidi [[06-production/wip/build24-integration|wip status]]).

## 1. Redoslijed spajanja i sukobi

Svaka grana je spojena s `git merge --no-ff`, redom koji je dala glavna sesija.

| # | Grana | Tip grane | Merge | Sukobi | Kako riješeno |
|---|---|---|---|---|---|
| 1 | `claude/b24-level-difficulty` (BAL-01, uz analitiku v2) | 1a1e3c7 | 3c55f5d | `game_state.gd`, `level_path.gd`, changelog | `begin_fresh_run`: G1 `daily_goals.start_run()` i Second wind `run_second_wind_cut` oboje; `level_path.gd`: Endless ciljevi (B15) i niz padova (`fail_streak`) oboje — varijable, učitavanje, save ključevi `season_endless_goals` + `season_fail_streak`, `reset()`; `finish_run` ima i `_daily_goals_note_run` i `_note_fail_streak` |
| 2 | `claude/notifications` (G5 Pipovi podsjetnici, uz daily-streak) | 2137f1e | 08981e4 | `project.godot`, `meta_hub_controller.gd`, scope, changelog | autoloadi `InAppReview` (K1) pa `Reminders` (G5); plugini abecedno: admob, gut, meadow_notify, play_app_update, play_in_app_review; `is_notice_open()` = save notice ‖ novija verzija savea (K1) ‖ App update ‖ pitanje za podsjetnike |
| 3 | `claude/b24-run` (uz small-polish) | 5ee6c10 | 1eb7a9d | katalog, scope, changelog | redovi zadržani |
| 4 | `claude/b24-arena-c9892b` (Arena, E3 sjemenka sedmice, K10 rijetkost oblikom) | 9956356 | 1a3bbd6 | `settings_screen.gd`, `ui_settings.gd`, `ui_home_field.gd`, katalog, changelog | Settings → Gameplay: red „rarity shapes“ (K10) pa blok podsjetnika (G5), obje grupe funkcija; `UiSettings`: oba stringa i oba defaulta; Home polje `KEEPOUT`: Goals pločica `(8, 204, 212, 212)` i desna kolona Boosts + korpa + „This week“ `(860, 8, 212, 470)`; katalog: obje dopune #108 |
| 5 | `claude/b24-journal-season-a60a0c` (§ 8.5 Pip na polju, § 8.6 detalj cvijeta, § 8.8 sezona spremna) | 2352df8 | 3dd8580 | `game_state.gd`, `season_stage.gd`, `collection_journal_row.gd`, `home_tab_news_smoke.gd`, `season_home_smoke.gd`, scope, changelog | domene `weekly_seed` (E3) i `season_ready` (§ 8.8) jedna uz drugu (init, save, load); tačka na kartici sezone = nagrada puta ‖ vijenac (D3) ‖ spremna sljedeća sezona; red Journala: bedž „This week“, znak rijetkosti i zona detalja; smoke Home tačaka: korak 5b (sezona spremna) prije vraćanja cvijeća za Boosts; `season_home`: K1 `landed` provjera |
| 6 | `claude/b24-cosmetics` (H3 paket 2) | ed94cf3 | ebe6345 | `meta_hub_controller.gd`, `collection_journal.gd`, `home_tab_news_smoke.gd`, changelog | tabovi: tačka Arene (C3) i tačka Shopa (novi izgledi) obje; Journal: detalj cvijeta (§ 8.6) i ukrasi okvira; smoke: K1 čekanje stanja za brojač Journala (pokriva i sporiji prvi frejm s atlasima skinova) |

Commitovi same integracije (poslije spajanja):

| Commit | Šta |
|---|---|
| 9407e0a | katalog build 24 prenumerisan na #118–#126, reference ispravljene |
| ffaa4a7 | analitika `gb`, `weekly_bloom`, `look_buy`, izvor `week`; GUT + `analytics_v2_smoke` |
| WIP commit | vijenac ispod taglinea (#127) + dopuna `meadow_trophy_smoke`; skripte slika `build24_pip_gift_capture.gd`, `build24_home_capture.gd`; ovaj izvještaj (nacrt); changelog |

## 2. Katalog grešaka (prenumerisan)

Unosi builda 24 idu poslije #117 (zadnji iz integracije build 23), redom spajanja. Unutar unosa su ostale napomene „integracija build 24: bivši #…“ tamo gdje je tekst objašnjavao zašto je uzet stari broj.

| Novi | Bivši | Grana | Greška |
|---|---|---|---|
| #118 | #112 | b24-level-difficulty | `b24_economy_sim` ugasi prepreke kad je `orm` ≤ 1 (lažnih 100 % prolaza) |
| #119 | #110 | notifications | Android plugin ne prevodi: `androidx.core` nije na compile classpathu uz WorkManager |
| #120 | #117 | b24-run | vremenski prozor provjeren u frejmu kad je prelaz viđen — spor frejm ga izbaci |
| #121 | #119 | b24-run | natpis u FlyLayeru ispod letećih komada (ScatterBurst z 40) |
| #122 | #110 | b24-arena | Nibbs pojede sjemenku iz prsta igrača (Q11) |
| #123 | #119 | b24-arena | smoke u Areni: stanje se promijeni samo, hub ne mijenja stranicu |
| #124 | #115 | b24-journal | smoke: potez prstom zadan u pikselima prozora, a ne igre |
| #125 | #118 | b24-journal | smoke provjerava položaj N frejmova poslije početka hoda |
| #126 | #120 | b24-cosmetics | Shop u hubu pravi atlas svakog Pip skina iz Looksa već na Homeu |

Ispravljene reference: changelog (7), `build-24/arena.md`, `journal-sezona.md`, `kozmetika-2.md` (2), `notifikacije.md`, `pip-polje.md`, `run.md` (2), `game/scripts/dev/season_home_smoke.gd`. Reference na #108 (dopune) i build 23 brojeve se nisu mijenjale.

## 3. Da li sve radi zajedno

Slike su u `integracija-slike/` (ne commitaju se).

### Pip na polju + dnevni poklon (`build24_pip_gift_capture.gd`, 16:9)

- Pip drži poklon: `_season_life_id()` je prazan, a ni s „vremenom za sezonsku" (`_life_try`) ne krene sezonski klip; rekvizita nema.
- Idle varijante uz poklon: 7 od 8 bez ičega; `thump` pokaže `fx_a` / `fx_b` — oblačiće prašine kod nogu, daleko od kutije iznad glave (slika `pip_16x9_2_gift_thump`). Po [[06-production/build-24/pip-polje|pip-polje]] tačka 3 idle varijante smiju raditi uz poklon.
- Pravi dodir (`InputEventScreenTouch`) na kutiju: +20 C, kutija nestane; poslije toga sezonski klip (`cb_butterfly`) krene i leptir (`prop`) se vidi.

### Home (`build24_home_capture.gd`, 16:9 · 19,5:9 · 21:9)

- Sve odjednom: Gift (niz), Goals, Pip s poklonom, vijenac s „Claim 300", „This week" ispod korpe, tagline, sezona spremna. Razlozi Home tačke: `gift`, `harvest`, `season_ready`, `goals`, `pip_gift`, `trophy`.
- Tačke na tabovima: Arena (C3), Home, Shop (novi izgledi) gore; Journal i Camp ne. Uvećana traka tabova i gornji desni ugao (Boosts, korpa, „This week") bez sječenja.
- Kartica spremne sezone (Frost, polje zatvoreno): tačka gori dok je kartica pred igračem.
- **Sudar (popravljen):** na 16:9 tagline „Warm fields, soft petals, home pastures." (2 reda) je bio preko lišća vijenca (slika `home_16x9_0_prije_popravke_tagline_vijenac`). Vijenac (D3) je stajao na fiksnih 104 px, tagline (§ 8.6) je ubačen između imena i vijenca. Sada `main_menu` spušta vijenac 10 px ispod donje ivice taglinea (`SeasonStage.tagline_bottom_in`). `meadow_trophy_smoke` to provjerava; A/B: sa starim `main_menu.gd` pada („wreath overlaps the season tagline"), s popravkom prolazi. Poslije popravke sva 3 omjera bez preklapanja.

### Analitika

- `analytics_v2_smoke` (lokalni server): stižu `weekly_bloom` {s}, `look_buy` {it, c} i `summary` s `gb` = 3 (2 grma do pada + 1 poslije Revivea).

## 4. Ekonomija — build 23 + build 24 zajedno

**Kod = model.** Brojke u kodu su iste kao preporučeni paket dizajna (§ 11.6, varijanta `rec_one` u `scripts/analytics/b24_economy_sim.py`):

| Stavka | Kod | Model |
|---|---|---|
| Zlatni grm (B1) | `RunBalance.GOLDEN_BUSH_CHANCE` 1,0, prozor 25–50 % levela, Endless 45 s pa svakih 60 s, 1 sjeme + 5 C | `golden 1.0`, `gold_win (0.25, 0.5)`, `gold_endless (45, 60)` |
| Kombo grmova (B2) | `BUSH_COMBO_MULT` 1,5 od 2. grma zaredom | `combo_top 1.5` |
| Sjemenka sedmice (E3) | `WEEKLY_SEED_MULT` 1,5, `WEEKLY_BLOOM_COINS` 150 jednom sedmično ukupno | `weekly 1.5`, `bloom 150`, `bloom_once` |
| Kozmetika paket 2 (H3) | 10 izgleda u `cosmetics.json`: 3 × 1 200 + 2 × 1 500 + 3 × 2 500 + 3 000 + 6 000 = **23 100 C** | `PACK2` = 23 100 C |
| Build 23 pokloni (G1, G2, G4) | 3 × 20 + 40 C i 3 sjemena; niz 75 → 150 C; Pip 20 C + 1 | varijanta `b23` |
| Težina levela 15–25 (BAL-01) | `levels.json` → `assist`: `gentle_curve` i `second_wind` **isključeni** | ne utiču dok su isključeni |

**Sim na spojenim podacima** (`b24_economy_sim.py --reps=40 --seed0=2000 --day-min=25`, do otključanog Ambera, 360 putovanja, 12 min). Brojke su iste kao tabela u [[06-production/build-23/dizajn-sljedeci-talas|dizajnu]] § 11.9:

| 25 min dnevno | casual | average | skilled |
|---|---|---|---|
| coini po danu, dani 1–14: build 22 | 568 | 861 | 1744 |
| + build 23 | 748 (+32 %) | 1045 (+21 %) | 1873 (+7 %) |
| + build 23 + 24 | **835 (+47 %)** | **1194 (+39 %)** | **2016 (+16 %)** |
| Amber otključan (dan, medijan): build 22 | 61,0 | 44,6 | 22,1 |
| + build 23 | 50,0 (−18 %) | 38,0 (−15 %) | 21,1 (−4 %) |
| + build 23 + 24 | **45,0 (−26 %)** | **34,6 (−23 %)** | **19,9 (−10 %)** |
| dizajn § 11.9 za isto | 45,0 (−27 %) | 34,6 (−23 %) | 19,9 (−9 %) |

(Razlika od 1 % je samo način računanja: ovdje odnos medijana, u dizajnu prosjek razlike po seedu.)

- Odakle novac u build 24 (prosjek po putovanju do Ambera, casual): run plijen 12 526 → 13 016 C (zlatni grm i kombo), Weekly bloom 1 050 C (~1,1 po sedmici). Zlatnih grmova: casual vidi 24, uzme 11 na 100 runova; skilled 58 / 42.
- Paket 2 (23 100 C) je potrošnja kasne igre: u ovom simu (do Ambera) niko ne stigne do njega.
- **Ocjena:** zajedno je najbrže do sada, a najviše dobija casual. Ovo je gornja granica (igrač svaki dan uzme sve poklone). Dizajn već preporučuje: build 23 ostaje, paket build 24 potvrditi s ~2 sedmice podataka iz analitike v2 (sada se vidi `e_week`, `gb`, `e_run`). Poluga ako je prebrzo: paket build 24 bez Weekly bloom coina i s rjeđim zlatnim grmom (odluka A4 u [[06-production/build-23/odluke-za-vlasnika|odluke-za-vlasnika]]).
- Ako vlasnik uključi `gentle_curve` / `second_wind` (BAL-01), casual će levele 15–25 prelaziti brže pa se Amber pomjeri još ranije. To treba ponovo izmjeriti simom tada.

## 5. Testovi

- **GUT:** 555 / 555, 56 / 56 skripti (= broj `test_*.gd`), 193 s. Novi testovi: `test_golden_bushes_go_to_the_summary_also_in_endless`, `test_weekly_bloom_and_look_buy_are_categories`, `test_golden_bushes_per_run_end_without_double_count_after_revive`, `test_bloom_reports_source_and_event`.
- **Smokeovi pokrenuti pojedinačno:** `analytics_v2_smoke` OK, `meadow_trophy_smoke` OK (A/B gore). GUT je pušten prije popravke vijenca; popravka dira samo UI (`main_menu.gd`, `season_stage.gd`).
- **Pun smoke-all (`-CleanSave -Workers 1`): nije pokrenut** — rad je sačuvan prije toga. Prvi sljedeći korak, vidi [[06-production/wip/build24-integration|wip status]].

## 6. Šta popraviti prije builda 24

- Ništa poznato u kodu igre osim sudara taglinea i vijenca (popravljen). Konačno tek poslije punog smoke-alla.

## 7. Odluke za vlasnika

1. **Weekly bloom coini kao poseban izvor `e_week`** (preporuka, urađeno). Može i pod `e_arena` (zarađuje se u Areni), ali bi se onda ekonomija sjemenke sedmice izmiješala s kombom u Areni.
2. **`weekly_bloom` se šalje iz `GameState.try_weekly_bloom`**, a ne iz `MergeArenaController._try_weekly_bloom` kako je pisao pod-plan. Isti trenutak (odmah uz dodjelu coina), ali radi i kad Arena nije na ekranu i pokriven je GUT-om bez scene.
3. **`gb` se broji i u Endlessu** (zlatni grm postoji i tamo); kraj poslije Revivea javi samo grmove od pada.
4. **Vijenac ide ispod taglinea** (ne tagline sakriven dok vijenac stoji): vijenac ostaje na polju i poslije claima, pa bi tagline nestao zauvijek na punim livadama.

## Povezano

- [[06-production/build-23/integracija|integracija build 23]] · [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] · [[06-production/build-23/odluke-za-vlasnika|odluke-za-vlasnika]]
- Pod-planovi: [[06-production/build-24/tezina-levela|tezina-levela]] · [[06-production/build-24/notifikacije|notifikacije]] · [[06-production/build-24/run|run]] · [[06-production/build-24/arena|arena]] · [[06-production/build-24/sjemenka-sedmice|sjemenka-sedmice]] · [[06-production/build-24/rijetkost-oblik|rijetkost-oblik]] · [[06-production/build-24/journal-sezona|journal-sezona]] · [[06-production/build-24/pip-polje|pip-polje]] · [[06-production/build-24/kozmetika-2|kozmetika-2]]
- [[06-production/build-23/analitika-v2|analitika-v2]] · [[05-technical/godot/greske-katalog|greske-katalog]] · [[02-design/ekonomija-brojevi|ekonomija-brojevi]] · [[06-production/CHECKPOINT|CHECKPOINT]]
