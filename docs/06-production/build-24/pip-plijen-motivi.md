---
type: produkcija
status: aktivan
milestone: M8
tags: [build-24, pip, home-polje, plijen, sezone, reduce-motion]
povezano: [dizajn-sljedeci-talas, pip-polje, journal-sezona, G2-G4-dnevni-pokloni, scope-i-granice, greske-katalog]
ai_sažetak: "Build 24 § 12.5 (D7): poslije runa Pip na Home polju 20 s drži najrjeđe sjeme iz plijena u skupljenim šapama (rijetkost → broj → ime), tap pokaže „Best find: Barn Tulip ×3“; G4 poklon ima prednost, sat teče samo dok je polje na ekranu."
---

# Build 24 — Pip drži najbolji plijen (§ 12.5 · D7)

> Spec: [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 12.5 (#15). Grana `claude/b24-journal-season-a60a0c`, nastavlja [[06-production/build-24/pip-polje|pip-polje]] (§ 8.5, isti FSM). Roditelj: [[06-production/_index|Produkcija]].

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
