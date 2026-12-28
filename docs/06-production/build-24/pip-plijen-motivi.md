---
type: produkcija
status: aktivan
milestone: M8
tags: [build-24, pip, home-polje, plijen, sezone, reduce-motion, teme, motivi]
povezano: [dizajn-sljedeci-talas, pip-polje, journal-sezona, G2-G4-dnevni-pokloni, scope-i-granice, greske-katalog]
ai_sažetak: "Build 24 § 12.5 (D7): poslije runa Pip na Home polju 20 s drži najrjeđe sjeme iz plijena u skupljenim šapama (rijetkost → broj → ime), tap pokaže „Best find: Barn Tulip ×3“; G4 poklon ima prednost, sat teče samo dok je polje na ekranu. § 12.6 (I5): svaka plaćena tema s motivom (polumjesec, školjka, zvijezda padalica; žar kad Ember Fen izađe) nosi mali medaljon na Home kartici (gornji desni ugao), na Camp kartici (iza imena), u Journal zaglavlju i na naslovu ekrana plijena; besplatne sezone bez motiva."
---

# Build 24 — Pip drži najbolji plijen (§ 12.5 · D7) i motivi plaćenih tema (§ 12.6 · I5)

> Spec: [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 12.5 (#15) i § 12.6 (#16). Grana `claude/b24-journal-season-a60a0c`, nastavlja [[06-production/build-24/pip-polje|pip-polje]] (§ 8.5, isti FSM). Roditelj: [[06-production/_index|Produkcija]].

## Pip drži najbolji plijen (§ 12.5 · D7)

### Šta je urađeno

- Kad plijen uđe u vreću (`deposit_loot_to_camp`, prošao ili pao run), `GameState.pip_best_find` zapamti najbolje sjeme: najveća rijetkost, pa najviše komada, pa ime (abecedno), pa id. Plijen bez sjemena ne daje ništa.
- Na Home polju Pip uzme to sjeme čim stoji ili luta (ne usred njuškanja, sna, tap reakcije, klipa iz § 8.5 ni divljenja). Stoji okrenut igraču, šape skupljene (poza iz `sg_petal`), u šapama crtež sjemena (60 px, `CampPlantDraw` tier 1), između glave i ruku po dubini.
- Drži ga **20 s** ili do tapa. Tap na Pipa: oblačić „Best find: Barn Tulip ×3“ (isti oblačić kao „need coins“), sjeme nestane (0,15 s), pa uobičajena tap reakcija.
- Dok drži, nema lutanja ni klipova iz § 8.5. Berba cvijeta usred držanja radi kao i prije: Pip spremi sjeme, ode do cvijeta, pa ga opet uzme za preostalo vrijeme.
- **G4 (Pipov poklon, druga grana):** poklon ima prednost. Dok poklon čeka, nalaz čeka; poklon koji se pojavi usred držanja ga završi. Provjera ide preko `GameState.pip_gift_kind()` ako postoji, pa radi sama čim se G4 spoji.
- Reduce motion: Pip drži sjeme mirno, sjeme na tap nestane odmah (bez animacije).

### Kod

| Fajl | Šta |
|---|---|
| `scripts/ui/pip_best_find.gd` (novi) | izbor najboljeg sjemena i tekst oblačića |
| `scripts/ui/pip_held_seed.gd` (novi) | rekvizit: crtež sjemena u šapama, sklanjanje |
| `scripts/ui/season_field_pip.gd` | `hold_seed` / `drop_seed`: sjeme kao dijete tijela, skupljene šape; klip iz § 8.5 ga prvo skloni |
| `scripts/ui/season_field.gd` | stanje HOLD u FSM-u (dodato na kraj enuma), sat 20 s, `_find_try` / `_tick_find` / `_end_find`, oblačić na tap |
| `scripts/autoload/game_state.gd` | `pip_best_find` (ne snima se), postavlja ga `deposit_loot_to_camp` |

**Sudar s G4:** izmjene u `season_field.gd` su u `tap_at` (jedan red prije `_tap_pip`), `_physics_process` (jedan red poslije sata života), `_stop_wander`, `_restart_wander`, `_pick_next_pip_state`, `_season_life_id` i u novom dijelu na kraju fajla. `_tap_pip`, `_pip_hit` i `sync_pip_gift` (G4) nisu dirnuti. **Probno spajanje s `claude/daily-streak-b30d57` još nije urađeno** (rad je sačuvan prije toga, vidi [[06-production/wip/b24-journal|wip/b24-journal]]).

### Odluke za vlasnika (uzeta preporuka, može se promijeniti)

1. **Sat od 20 s teče samo dok je polje na ekranu.** Igrač koji poslije runa ode u Camp ili Journal ne propusti nalaz; vrati se na Home i Pip ga još drži. Alternativa: 20 s od povratka na Home bez obzira na stranicu.
2. **Pip uzme sjeme odmah** kad stoji ili luta, ne čeka kraj hoda (kraći put do „vidi šta sam našao“).
3. **Tap = oblačić + uobičajena reakcija** (kikot / skok). Alternativa: na tap samo oblačić.
4. **Berba usred držanja** prekida držanje (Pip ode do cvijeta), pa se držanje nastavi s ostatkom vremena.
5. **Mochi aktivan:** nema držanja (spec je o Pipu); nalaz čeka dok Pip opet ne bude ljubimac ili ga zamijeni sljedeći run.
6. **Nalaz se ne snima:** gašenje aplikacije ga briše (mala, prolazna radost, bez novog polja u saveu).
7. **Nalaz se računa iz onoga što je ušlo u vreću**, dakle poslije duplanja reklamom i poslije „pola zadržano“ kod pada.
8. **Vodič (tutorial) u toku:** nema držanja.

### Testovi

- GUT `test_pip_best_find` (8): prazan / nula / negativan plijen → ništa; rjeđe pobjeđuje veći broj; ista rijetkost → više komada; izjednačeno → ime pa id; tekst „Best find: Barn Tulip ×3“ i pravo ime bez „_“; `deposit_loot_to_camp` zapamti nalaz, prazan plijen → ništa; pravi host Pipa: sjeme je dijete tijela, iznad glave a ispod ruku, šape skupljene, sjeme u okviru Pipa; tap reakcija ga skloni i vrati ruke; Reduce motion: sklanjanje odmah. Uz stare iz § 8.5: `-gselect=test_pip_` 20 / 20.
- Smoke `field_pip_holds_loot_smoke` (pravi hub, pravi tap, sat polja × 4): poslije runa Pip drži najrjeđe sjeme, sjeme je u Pipovom okviru, Pip ne hoda i nema klipova; držanje traje 20 s sata polja pa se sjeme skloni; van ekrana (Camp) sat stoji, nazad na Home opet drži; berba usred držanja ubere cvijet, Pip ode do njega pa opet drži; tap → oblačić s tačnim tekstom, sjeme nestane, tap reakcija; G4 poklon: nalaz čeka dok poklon čeka, poklon usred držanja ga završi; Reduce motion: drži bez pomaka, tap skloni odmah; prazan plijen → ništa; najširi oblačić (najduže ime ×99) 642 px od dozvoljenih 1032.
- Povezani smokeovi zeleni (`-Workers 1`): `field_pip_life`, `field_pip_tap`, `field_pip_walk`, `field_harvest`, `season_home`, `loot_logic`, `loot_boost_twin`, `tutorial_flow`, `economy_balance`, `fixes_1016`, i `text_clip_audit_smoke`. `field_harvest` je jednom pao jer cvijeće nije stiglo izrasti pod opterećenjem (ispisalo je „machine busy“); ponovljen sam je zelen.

### FPS A/B

`game/scripts/dev/field_pip_life_bench.gd` s `MM_MODE=find`: pravi hub, Country Bloom otvoren, prozor van ekrana 506 × 900, OpenGL, AMD Radeon (laptop), bez vsynca i ograničenja FPS-a. Pip stoji okrenut igraču (FSM bez tajmera), jednom bez sjemena, jednom sa sjemenom u skupljenim šapama; isti kadar, razlika je samo sjeme i šape. 3 kruga × 20 s naizmjenično.

| Stanje | Prosjek frejma | Δ | p95 |
|---|---|---|---|
| stoji, bez sjemena | 17,46 ms | — | 14,48 ms |
| drži sjeme | 16,82 ms | **−0,65 ms** | 14,48 ms |

**Cijena se ne može izmjeriti:** p95 je isti, a prosjek je u šumu (pojedinačni krugovi 13,9–20,4 ms, najgori frejmovi 0,4–2,2 s u oba stanja), jer je za vrijeme mjerenja radilo 9 Godot procesa drugih sesija. Sjeme je jedan `Node2D` koji se nacrta jednom (bez animacije); šape su samo drugi položaj postojećih dijelova riga.

### Slike

`docs/06-production/build-24/pip-polje-slike/` (nisu u gitu), prefiks `find_`, na 3 omjera (`16x9_`, `20x9_`, `tab4x3_`), uz svaku i uvećan isječak oko Pipa (`_zoom`). Pravi ih `game/scripts/dev/pip_best_find_capture.gd` (prozor van ekrana, bez zvuka, save na kopiji); pokretanje: `docs/06-production/wip/b24-journal/capture_pip.ps1 -Script pip_best_find_capture.gd`.

| Slika | Šta pokazuje |
|---|---|
| `find_1_hold` | Country Bloom: Pip drži Harvest Pumpkin (najrjeđe) u skupljenim šapama |
| `find_2_tap_bubble` | poslije tapa: „Best find: Harvest Pumpkin ×3“, sjeme spremljeno |
| `find_3_hold_lantern` | Lantern Meadow (tamna): drži najrjeđe sjeme te sezone |
| `find_4_rm_hold` | Reduce motion: isto držanje, Pip miruje |

**Primijećeno, nije ispravljeno:** šape pokrivaju veći dio sjemena (kod bundeve se vide listovi i cvijet, a plod jedva). Prijedlog: sjeme podići i povećati (`HOLD_SEED_POS` y −42 → −52 u `season_field_pip.gd`, `BOX` 60 → 64 u `pip_held_seed.gd`), pa ponoviti slike i GUT test „u okviru Pipa“.

## Probno spajanje s G4 (`claude/daily-streak-b30d57`, 2026-12-28)

`git merge-tree --write-tree --name-only HEAD claude/daily-streak-b30d57` na `3b0d348` + `f21b450` (zajednička baza `6ebfd5f`, build 22). Ništa nije spojeno u ovu granu.

- **Kod: bez konflikta.** Automatski spojeni: `game_state.gd`, `season_field.gd`, `season_home_smoke.gd`, `home_news.gd`, `home_tab_news_smoke.gd`. U spojenom `season_field.gd`: `_tick_find` (ovdje) ide prije `sync_pip_gift` (G4) u `_physics_process`; `tap_at` zove `_show_find_on_tap()` pa `_tap_pip()`, a G4 `_tap_pip` prvo preda poklon; `_pip_gift_pending()` zove pravi `GameState.pip_gift_kind()` (G4), pa prednost poklona radi sama.
- **Docs: 3 konflikta, sva tri „obje grane dodale na isto mjesto“** — rješenje: zadržati oba dijela.
  - `greske-katalog.md`: ovdje #115, #118, #160, #161, a G4 #109 — iza #108. Brojevi se ne sudaraju.
  - `scope-i-granice.md`: redovi builda 24 (Pip na polju, Pip drži plijen, motivi) i G4 red na istom mjestu.
  - `changelog.md`: stavke 2026-12-25 na vrhu sa obje strane.
- Smoke na spojenom kodu (`field_pip_holds_loot_smoke` s pravim poklonom) nije pokrenut ovdje — to ide na integracijskoj grani.

## Motivi plaćenih tema (§ 12.6 · I5)

### Šta je urađeno

- Svaka plaćena tema dobije **mali statičan medaljon** (ink obrub 3, plava traka „Special" #C2E2FA, noćno plava sredina #323B57) s jednim crtežom: **Moonlit Warren** polumjesec (novi `assets/pip/fx/moon.svg`), **Coral Tide** školjka (`fx/shell.svg`), **Starfall Glade** zvijezda padalica (`fx/meteor.svg`), **Ember Fen** žar (`fx/ember.svg`) — sam se uključi kad tema prestane biti test-zaključana (E1). Besplatne sezone nemaju motiv.
- Mjesta:

| Mjesto | Gdje tačno | Veličina |
|---|---|---|
| Home kartica sezone | gornji desni ugao, unutar plavog ruba (16 px od njega); nikad ne dira ime (najduže, „Coral Tide Garden", završava 48 px prije) ni tačku nagrade na samom uglu | 84 |
| Camp kartica (ponuda teme) | **odmah iza imena** (razmak 16), na sredini visine imena | 56 |
| Journal zaglavlje sezone | odmah iza imena (i u zalijepljenoj kopiji zaglavlja) | 48 |
| Ekran plijena | na ploči naslova, desno od „Run Complete" / „Run Failed" / Endless naslova, kad je run bio u toj temi | 72 |

- Crtež se rasterizuje iz SVG teksta (`SvgSource` — u exportu nema sirovog .svg) jednom po veličini i ostaje u kešu; medaljon je 3 kruga + 1 tekstura, bez animacije, bez dodira.

### Kod

| Fajl | Šta |
|---|---|
| `scripts/visual/ui_theme_motif.gd` (novi) | koje teme imaju motiv, crtež (keš), `draw_badge`, veličine po mjestu; `enabled` samo za A/B bench |
| `scripts/ui/theme_motif_badge.gd` (novi) | medaljon kao čvor (Journal, ploča naslova) |
| `scripts/ui/home_v3_card_content.gd` | `motif_rect()`, crtanje na kraju `_draw` |
| `scripts/camp/season_link_card.gd` | `motif_rect()` iza teksta imena, crtanje u `_draw` (ispod djece, ništa ne prekriva) |
| `scripts/ui/collection_journal.gd` | medaljon u `_season_header` iza imena |
| `scripts/ui/popup/popup_modal.gd` | `set_plate_tail()`: čvor na kraju ploče naslova, ploča širu za njega, naslov centriran u ostatku |
| `scripts/ui/loot_screen.gd` | `_sync_title_motif()` po sezoni runa (`active_season_id`) |
| `assets/pip/fx/moon.svg` (+ `.import`, `data/svg_src/…/moon.svgsrc`) | polumjesec u stilu ostalih `fx` crteža |

### Odluke za vlasnika (uzeta preporuka, može se promijeniti)

1. **Camp kartica: motiv iza imena, ne u uglu.** Kartica reže sve van svog okvira (`clip_contents`, zbog maske uglova), a gornji desni ugao zauzima dugme s cijenom (300 × 120, 22 px od ruba). Medaljon u uglu je ili odsječen (probano: vidjela se četvrtina) ili dira cijenu. Iza imena je isto mjesto kao u Journalu.
2. **Motiv se vidi na svakoj plaćenoj temi, kupljenoj ili ne.** Camp kartica nudi samo nekupljenu temu, pa bi „samo kupljene" značilo da je na Campu nema nikad. Motiv je znak teme, ne nagrada (Pillar 2 OK).
3. **Izgled:** isti medaljon svuda (obrub i plava kao rub „Special" kartice), sredina tamna da se svijetli crteži (mjesec, rep meteora) vide i na svijetloj Coral Tide kartici.
4. **Ember Fen:** žar se uključi sam kad tema izađe; do tada nigdje.

### Testovi

- GUT `test_theme_motif` (6 / 6): besplatne sezone bez motiva; svaka plaćena tema ima svoj crtež i prati test-zaključavanje; SVG se čita i iz kopije za export (`force_mirror`); tekstura tačne veličine i iz keša; čvor se vidi samo za temu s motivom i ne prima dodir; crtež ostaje u sredini medaljona na sve 4 veličine.
- Smoke `premium_motif_smoke`: za svaku temu s motivom (3; Ember Fen je test-zaključan) — Home kartica (gornji desni ugao, u kartici, na ekranu, ne dira ime), Journal zaglavlje (iza imena, ne viši od reda), Camp kartica (u kartici, iza imena, na sredini njegove visine, ne dira cijenu), ekran plijena (u ploči, ne dira tekst naslova, na ekranu); besplatna Home kartica, besplatna Camp ponuda, Journal zaglavlja besplatnih sezona i plijen poslije Country Bloom / Lantern Meadow runa — bez motiva.
- Povezani smokeovi (`-Workers 1`), 15 zelenih: `camp_paid_card`, `camp_season_link`, `collection_journal`, `journal_detail`, `journal_claim`, `season_home`, `notify_dots`, `loot_camp_nav`, `loot_next_level`, `loot_ad_retry`, `levels_endless`, `app_update`, `basket_picker_v2` (PopupModal ploča), `svg_source` (kopija polumjeseca za export) i `text_clip_audit_smoke`. `journal_claim` („crystal should wobble“) i `levels_endless` („shake should settle in 0.3 s“) su u prvom krugu pali dok je procesor bio na 98 % (više sesija); ponovljeni sami su zeleni — obje provjere su o animaciji, a ove izmjene ne diraju ni redove Journala ni Endless dugme.

### FPS A/B

`game/scripts/dev/premium_motif_bench.gd` (skripta: `docs/06-production/wip/b24-journal/bench_motif.ps1`), pravi hub, 506 × 900, OpenGL na AMD Radeon, bez vsynca i bez ograničenja FPS-a. Kartica se crta iznova na svakom frejmu (`queue_redraw`), da se cijena medaljona vidi i kad kartica inače miruje (u igri se crta samo kad se nešto promijeni). Motiv off = `ThemeMotif.enabled = false`, naizmjenično off / on.

| Ekran | Krugovi | off avg / p95 | on avg / p95 | Razlika |
|---|---|---|---|---|
| Home, kartica Moonlit Warren | 3 × 20 s | 9,68 / 13,07 ms | 9,43 / **13,38 ms** | −0,25 ms (šum) |
| Camp, ponuda Moonlit Warren | 3 × 20 s | 5,46 / 7,95 ms | 6,57 / 9,34 ms | +1,1 ms — procesor 98–99 % (druge sesije), ponovljeno ↓ |
| Camp, ponuda Moonlit Warren | 5 × 15 s | 4,77 / 7,15 ms | 4,94 / **7,17 ms** | +0,18 ms (šum) |

**Granica p95 ≤ 14,48 ms: ispunjena** (Home 13,38 ms, Camp 7,17 ms). Crtež se rasterizuje jednom po veličini (keš), pa po frejmu ostaju 3 kruga i 1 tekstura. Journal i ekran plijena koriste isti medaljon kao čvor koji se crta samo kad se promijeni.

### Slike

`docs/06-production/build-24/pip-polje-slike/` (`<omjer>_motif_*.png`, omjeri 16x9, 20x9, tab4x3 — 27 slika; folder se ne commita), skripta `game/scripts/dev/premium_motif_capture.gd` (`capture_pip.ps1 -Script premium_motif_capture.gd`).

| Slika | Šta pokazuje |
|---|---|
| `motif_1_home_moonlit_warren` (+ `_zoom`) | Home, Themes: polumjesec u gornjem desnom uglu kartice |
| `motif_2_home_coral_tide` | školjka na svijetloj kartici; najduže ime („Coral Tide Garden") ne dira medaljon ni na tabletu |
| `motif_3_home_starfall_glade` | zvijezda padalica |
| `motif_5_journal` | Journal: zaglavlje Starfall Glade s medaljonom iza imena; besplatne sezone bez njega |
| `motif_6_camp` (+ `_zoom`) | Camp: „Moonlit Warren ◐" iza imena, cijena i nebo kartice netaknuti (i na uskom 20x9) |
| `motif_7_loot_coral` (+ `_zoom`) | ekran plijena poslije Coral Tide runa: „Run Failed" + školjka na ploči naslova |
