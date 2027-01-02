---
type: produkcija
status: aktivan
milestone: M8
tags: [build-24, pip, home-polje, animacije, sezone, reduce-motion]
povezano: [dizajn-sljedeci-talas, journal-sezona, G2-G4-dnevni-pokloni, scope-i-granice, greske-katalog]
ai_sažetak: "Build 24 § 8.5 (D2): Pip živi na Home polju — idle varijante (3–7 s između lutanja), kihanje poslije njuškanja, divljenje cvijetu koji izraste dok je polje otvoreno i 2 sezonske interakcije po sezoni s rekvizitom (razmak 14–28 s, cooldown 35–50 s), sve iz data/pip/behaviors.json; tap i poklon prekidaju odmah; Reduce motion: Pip stoji, samo izraz lica, a na tap klizi do cvijeta bez skakutanja (Q3)."
---

# Build 24 — Pip živi na polju (§ 8.5 · D2)

> Spec: [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 8.5 i Q3. Grana `claude/b24-journal-season-a60a0c` (ista kao [[06-production/build-24/journal-sezona|journal-sezona]]). Roditelj: [[06-production/_index|Produkcija]].

## Šta je urađeno

Sve dolazi iz `data/pip/behaviors.json` → `field`, animacije iz `animations.json`, rekviziti iz `rig.json` (`prop`, `prop2`, `fx_*`). Novog arta nema.

| Blok | Prije | Sada |
|---|---|---|
| `idle.variants` (idle_look, ear_twitch, groom, periscope, yawn, binky, flop, thump) | nije se koristilo | novo stanje IDLE: Pip stoji 3–7 s, pa odigra varijantu po težinama; cooldown (binky 30 s, flop 60 s, thump 45 s) se poštuje, ista nikad dvaput zaredom |
| `flower.sneeze` (30 %) | samo njuškanje | poslije svakog njuškanja (i poslije posjete ubranom cvijetu) 30 % šanse za kihanje |
| `flower.admire` (`walk_to`) | ne | cvijet izraste dok je polje otvoreno (novo mjesto poslije runa ili ubrani cvijet ponovo do T3) → Pip ode do njega i divi mu se |
| `season.by_season` (2 po sezoni) | ne | sezonska interakcija s rekvizitom: razmak 14–28 s, cooldown 35–50 s po klipu, ista nikad dvaput zaredom |

**Kad smije:** samo na tački odluke FSM-a (kraj hoda, njuškanja, sna ili klipa). Nikad usred hoda, tap reakcije, sna, berbe (cvijet se bere) ni vodiča (`Guide.is_running()`). Samo na otvorenom polju koje prima tapove, s kitom sezone i s Pipom kao aktivnim ljubimcem.

**Prekid:** tap na Pipa (i G4 poklon) odmah pušta reakciju. Prije svakog novog klipa host Pipa vrati sve rekvizite i fx u mirovanje, pa leptir ne ostane u zraku. Usput je riješeno i da „zzz" iz sna ne ostane kad se Pip probudi na tap.

**Zvuk:** postojeći Pip zvukovi iz klipa, −6 dB, najviše jedan po interakciji (`UiPip.sfx_db` / `sfx_budget`). Tap reakcije ostaju pune glasnoće.

**Reduce motion:**
- Pip ne šeta sam (kao i do sada). Stoji, a svakih 3–7 s odigra samo izraz lica. Bira samo klipove čiji je `reduce_motion` „expr", pa UiPip izbaci pokret, rekvizite i zvuk. Stanje ostaje NONE.
- **Q3 (preporuka prihvaćena):** na tap cvijeta Pip i dalje ode do njega, ali klizi u mirnoj pozi profila, bez `hop` odskoka.

**Ember Fen:** sezonske (`ef_smoke`, `ef_ember`) su u podacima i rade na rigu, ali se na polju ne puštaju dok je sezona zaključana za test (`is_test_locked_season`). Kad E1 izađe, rade bez izmjene koda.

## Kod

| Fajl | Šta |
|---|---|
| `scripts/ui/pip_field_life.gd` (novi) | planer bez čvorova: sat igre, razmaci, cooldown, „zadnja" po vrsti, težine, Reduce motion filter |
| `scripts/ui/season_field.gd` | stanja IDLE i LIFE (dodata na kraj enuma, brojevi 0–4 ostaju), tačke odluke, divljenje po mjestu (`spot_index` — preživi novu gradnju polja), tajmer lica za Reduce motion, `pip_life_enabled` za A/B |
| `scripts/ui/season_field_pip.gd` | `play_life`, `_begin_clip` (rekviziti u mirovanje, RM biblioteka, zvuk), hod pod Reduce motion bez skakutanja |
| `scripts/visual/ui_pip.gd` | `sfx_db` i `sfx_budget` u `emit_event` (2 polja, ostalo isto) |

## Sudar s G4 (Pipov dnevni poklon, grana `claude/daily-streak-b30d57`)

G4 mijenja `season_field.gd`: tap na Pipa koji drži poklon prvo preda poklon (`_give_pip_gift` u `_tap_pip`, klip kroz novi `_play_pip_reaction`), oblačić s kutijom je dijete hosta Pipa.

**Odluka:**
1. `_tap_pip`, `_pip_hit`, konstante kod `PIP_TAP_SFX` i varijable kod `_pip_tap_ms` ovdje nisu dirnute. Sve izmjene su u drugim funkcijama, pa se grane spajaju bez konflikta. Provjereno je probnim spajanjem (`git merge-file`) za `season_field.gd`, `season_field_pip.gd`, `ui_pip.gd` i `field_pip_tap_smoke.gd`: 0 konflikata.
2. **Redoslijed na tap:** poklon (G4) → inače tap niz. Prekid interakcije radi sam za oba, jer oba idu kroz `_stop_wander()` (gasi i tajmer života) i `play_reaction` (rekviziti u mirovanje).
3. **Dok Pip drži poklon:** nema sezonskih interakcija, jer bi rekvizit iznad glave (list, pahulja, svitac) prekrio oblačić s kutijom. Idle varijante, kihanje i divljenje rade. Provjera je `GameState.has_method("pip_gift_kind")`, pa radi sama čim se G4 spoji, a na ovoj grani ne radi ništa.

## Odluke za vlasnika (uzeta preporuka, može se promijeniti)

1. **Težine FSM-a:** dodato IDLE 0,25 uz hod 0,5 / njuškanje 0,25 / san 0,25 (bez trenutnog stanja). Pip sad hoda oko 40 % odluka, ostalo po 20 %, dakle malo manje nego prije.
2. **Kihanje** i poslije posjete cvijetu koji je igrač ubrao (i to je njuškanje).
3. **Divljenje** važi i za ubrani cvijet koji ponovo izraste do T3, ne samo za novo mjesto poslije runa. Spava li Pip, cvijet ga probudi (`sleep.wake_on: flower_grown`). Hoda li ili reaguje na tap, divljenje čeka kraj.
4. **Reduce motion:** i sezonske se puštaju, ali samo kao izraz lica (bez rekvizita i zvuka). Alternativa je da se pod Reduce motion puštaju samo idle varijante.
5. **Mochi aktivan:** polje i dalje crta Pipa (kao danas), ali bez novih interakcija, jer spec kaže „samo kad je Pip aktivni ljubimac".
6. **Poklon G4 + sezonske:** vidi tačku 3 gore.

## Testovi

- GUT `test_pip_field_life` (12): po 2 sezonske za svih 8 sezona i klipovi postoje; izbor prati otvorenu sezonu; prvi upit samo zakaže razmak 14–28 s; cooldown i „nikad ista zaredom" (200 koraka × 8 sezona); idle težine, binky cooldown, bez ponavljanja; Reduce motion bira samo „expr"; kihanje ≈ 30 %; pravi host Pipa: rekvizit se vidi usred `cb_butterfly`, tap ga odmah skloni, zvuk −6 dB / 1; Reduce motion: bez rekvizita, tijelo miruje, hod bez `hop`.
- Smoke `field_pip_life_smoke` (pravi hub, pravi tap, sat × 3, seed): 7 puštenih sezona → svaka odigra svoju sezonsku s vidljivim rekvizitom, Pip stoji; Ember Fen se na polju ne pušta, a na rigu pokaže rekvizit; sezonska na redu čeka kraj sna, hoda i tap reakcije; tap usred sezonske → `tap_giggle`, leptir nestane; IDLE → varijanta; kihanje poslije njuškanja; berba → run → cvijet ponovo izraste → Pip ode i divi mu se (0 px od cvijeta); Reduce motion → stanje NONE, samo „expr", bez rekvizita i pomaka.
- Postojeći: `field_pip_tap_smoke`, `field_pip_walk_smoke`, `field_harvest_smoke`, `field_harvest_fast_tap_smoke`, `field_grey_smoke`, `field_ready_cue_smoke`, `field_run_gate_smoke`, `home_field_overlay_smoke`, `pip_rig_smoke`, `premium_pip_smoke`, `season_meadow_smoke`, `notify_dots_smoke`, `wardrobe_smoke` i `season_home_smoke` zeleni (`-Workers 1`, bez punog smoke-alla — to radi integracijska grana).
- `season_home_smoke` je pao 2× zaredom („meadow Pip should land on the home feet“, Pip 2–3 px dalje od dozvoljenih 1,5). Isti pad se povremeno javlja i bez ovih izmjena (§ 8.6 pun smoke-all, druge sesije na masteru), a s kodom prije builda 24 je ovdje prošao 1 / 1. Uzrok je u smokeu: gleda Pipa 3 frejma nakon što je krenuo u šetnju, a pomak zavisi od trajanja frejma i nasumičnog cilja. Popravak je u smokeu: provjerava početak puta (`pip_walk_path()[0]`). Katalog #125.

## FPS A/B

`game/scripts/dev/field_pip_life_bench.gd`: pravi hub, Country Bloom otvoren (sva mjesta izrasla), prozor van ekrana 506 × 900, OpenGL, AMD Radeon (laptop), bez vsynca i bez ograničenja FPS-a. Tri stanja naizmjenično, 3 kruga × 20 s (60 s po stanju), isti seed za sva tri stanja u krugu.

| Stanje | Prosjek frejma | Δ prema off | p95 | Klipova života |
|---|---|---|---|---|
| off (`pip_life_enabled = false`, kao prije) | 11,48 ms | — | 13,25 ms | 0 |
| on (kao u igri, prva sezonska poslije 5 s) | 11,36 ms | **−0,12 ms** | 13,15 ms | 3 |
| stress (sezonska za sezonskom) | 10,96 ms | **−0,52 ms** | 12,94 ms | 16 |

**Cilj ≤ +0,3 ms je ispunjen.** Cijena se ne može izmjeriti, a razlika je u šumu. Interakcija je čak malo jeftinija od hoda, jer Pip dok stoji ne pomjera stopala, sjenu ni red crtanja. Najgori frejmovi (100–300 ms) se vide u sva tri stanja, i u off, pa su šum laptopa (radilo je 8–11 drugih Godot procesa). Prvi krug bez „prve sezonske poslije 5 s" je dao 0 klipova u on (prvi upit samo zakaže razmak od 14–28 s, a krug traje 20 s), pa je bench ispravljen.

## Slike

`docs/06-production/build-24/pip-polje-slike/` (nisu u gitu), na 3 omjera (`16x9_`, `20x9_`, `tab4x3_`), uz svaku i uvećan isječak oko Pipa (`_zoom`). Pravi ih `game/scripts/dev/pip_field_life_capture.gd` (prozor van ekrana, bez zvuka, save na kopiji); klip se zaustavi na trenutku kad se rekvizit vidi.

| Slika | Šta pokazuje |
|---|---|
| `1_cb_butterfly` | Country Bloom: leptir |
| `2_fo_snowflake` | Frost Orchard: pahulja |
| `3_lm_firefly` | Lantern Meadow (tamna): svitac |
| `4_ac_leafhat` | Amber Canopy: list kao šešir |
| `5_mw_moon` | Moonlit Warren: iskrice prema mjesecu |
| `6_ct_shell` | Coral Tide: školjka i note |
| `7_sg_petal` | Starfall Glade: zvjezdana latica |
| `8_idle_periscope` | idle varijanta (periskop) |
| `9_sneeze` | kihanje poslije njuškanja |
| `10_admire` | divljenje uz cvijet |
| `11_rm_butterfly` | Reduce motion: isti trenutak kao 1, samo lice, bez leptira |

## Šta ostaje

- Poslije spajanja s G4: ručno pogledati Pipa s poklonom na polju (oblačić + idle varijanta).
- Ember Fen sezonske se same uključe s E1; tada pogledati `ef_smoke` / `ef_ember` na polju.
