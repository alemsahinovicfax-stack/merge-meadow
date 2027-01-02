---
type: produkcija
status: aktivan
milestone: M8
tags: [build-23, in-app-review, ocjena, save, testovi, tehnika, android, plugin]
povezano: [plan-build-22, analiza-poslije-builda-21, P15-azuriranje, aso-google-play, greske-katalog, scope-i-granice]
ai_sažetak: "Build 23 (vlasnik 2026-12-24, sesija in-app-review-tech): (a) K1 Googleov prozor za ocjenu poslije nagrade na Level Pathu, najviše jednom u 60 dana, nikad prvi dan ni poslije poraza, naš plugin play_in_app_review; (b) save iz novije verzije igre stariji build ne prepisuje; (c) dev test-vreća po defaultu isključena; (d) testovi s mjerenjem vremena čekaju stanje, ne vrijeme."
---

# Build 23 — K1 prozor za ocjenu + tehnika (save, test-vreća, testovi)

> Vlasnik 2026-12-24: paralelne sesije za backlog iz [[plan-build-22]]. Ova sesija radi **K1** (In-App Review) i tri stavke iz § Tehnika. Sve je za **build 23+**; version code / name se ne mijenjaju (22 / 1.0.3). Šifre: [[analiza-poslije-builda-21]] § 7.

Redoslijed rada: (c) → (b) → (d) → (a), svaka stavka u svom commitu na grani `claude/in-app-review-tech-1e71f2`.

---

## (a) K1 — prozor za ocjenu unutar igre (Google Play In-App Review)

### Kako radi (za vlasnika)

1. Poslije **lijepog trenutka** igra zamoli Google da pokaže svoj mali prozor za ocjenu (zvjezdice + komentar, preko igre, bez izlaska iz igre). Lijepi trenutak je **preuzeta nagrada na Level Pathu** (kamen 5, 10, 15, 20 ili 25; nagrada 25 je ujedno pređena sezona). Prozor dolazi ~1,6 s poslije tapa na Claim, kad coini i cvijeće slete u header.
2. Igra pita **samo kad je sve ovo tačno**:
   - igrač je na hubu (ne u runu, ne usred runde u Areni), nijedna poruka ni lekcija vodiča nije otvorena, ekran „Update needed" nije gore;
   - tutorijal je gotov;
   - **nije prvi dan igranja** (lokalni datum prvog pokretanja ≠ danas);
   - **zadnji run nije bio poraz** (ako je igrač pao pa onda uzeo staru nagradu — ne pita);
   - od zadnjeg pitanja je prošlo **≥ 60 dana** (`COOLDOWN_DAYS`).
3. Ako trenutak prođe (igrač za 20 s ode u run ili otvori nešto), pitanje propada do sljedeće nagrade.
4. **Google sam odlučuje** hoće li prozor stvarno pokazati (ima svoju kvotu). Igra ne saznaje je li igrač ocijenio. Zato se „pitano" upiše čim zamolimo Google.
5. Dugme **„Rate Merge Meadow"** u Settingsu (build 21, g3) ostaje kakvo jeste: otvara Play stranicu. Google zabranjuje da dugme zove ovaj API.
6. **Bez nagrade za ocjenu, bez pitanja „Sviđa li ti se igra?" prije prozora** (Googleova pravila). Pillar 2 OK: nema kupovine, nema reklame.

Bez plugina (desktop, editor, testovi, iOS) ne radi ništa.

### Tehnički

- **Plugin** (naš): `android-plugins/play_in_app_review/`, po uzoru na P15 ([[P15-azuriranje]]):
  - Godot 4 Android plugin v2 u Javi (`PlayInAppReviewPlugin.java`), singleton `PlayInAppReview`;
  - Googleova biblioteka `com.google.android.play:review:2.0.2` (zadnja stabilna na Google Mavenu 2026-12-24), Gradle je skida pri exportu (`_get_android_dependencies`), AAR je ne nosi;
  - `request_review()` → `requestReviewFlow()` pa `launchReviewFlow()` → signal `review_flow_finished(result, error_code, message)`; `result` 0 tok završen (ne znači da je prozor viđen) · 1 zahtjev pao · 2 pokretanje palo · 3 nema aktivnosti;
  - svaki izuzetak ide kao signal, nikad ne obori igru;
  - `build.ps1` gradi AAR i kopira ga u `game/addons/play_in_app_review/bin/` (release + debug, commitani).
- **Igra:** autoload `InAppReview` (`game/scripts/autoload/in_app_review.gd`):
  - `note_moment(kind)` — zove ga `level_path_reward_popup.gd` poslije Claima (`reward` / `season` za kamen 25);
  - trenutak čeka `MOMENT_DELAY_SEC` (1,6 s), pa provjeri pravila i siguran trenutak; ističe poslije `MOMENT_TTL_SEC` (20 s);
  - stanje u `user://in_app_review.cfg` (`last_ask_unix`, `asks`), ne u saveu (manje sudara s drugim sesijama koje mijenjaju save);
  - analitika: `review_prompt_shown` {m: `reward` | `season`} — bez ličnih podataka.
- **Provjera u APK-u** (kao P15): dex ima `PlayInAppReviewPlugin` i Googleov `ReviewManagerFactory`, spojeni manifest ima `org.godotengine.plugin.v2.PlayInAppReview`. Export samo kad nijedan drugi Gradle ne radi.
- **Kapija:** `release-check.ps1` korak 5 traži i ovaj plugin u AAB-u (dex + manifest).

### Testovi

| Test | Šta provjerava |
|---|---|
| GUT `test_in_app_review` | lažni Play: bez plugina ništa · tutorijal · prvi dan · poraz · 60 dana · siguran trenutak (run / Arena / poruka / AppUpdate) · kašnjenje i istek trenutka · upis „pitano" i kad tok padne · analitika bez ličnih podataka |
| `in_app_review_smoke` | pravi hub + pravi Level Path popup + lažni plugin: Claim nagrade → prozor zatražen tačno jednom; drugi Claim isti dan → ne; poraz pa Claim → ne; Arena runda → čeka |

---

## (b) Save iz novije verzije igre

**Problem:** Auto Backup (build 21, 10f4) vraća save s drugog telefona. Ako je taj telefon imao noviju verziju igre (npr. interni test), stariji build bi učitao save, ne bi poznavao nova polja (npr. Daily Goals) i pri prvom snimanju bi ih **obrisao**.

**Rješenje:**
- Save dobije polje `"build"` = version code igre koja ga je napisala (`application/config/version_code`).
- Pri učitavanju: `build` u saveu > naš version code **ili** `version` > naš `SAVE_VERSION` → save je **iz novije verzije**:
  - igra ga učita (igrač vidi svoj napredak);
  - igra **ništa ne snima** (ni save, ni `.bak`, ni `.tmp`) — fajl ostaje tačno kakav je, isto kao kod nečitljivog savea;
  - hub pokaže poruku **„Update the game"**: *„Your progress is from a newer version of Merge Meadow. Update to keep playing. Until then, nothing new is saved."* s dugmetima **Update** (Play stranica igre; na desktopu web stranica) i **OK**. Jednom po pokretanju igre (prvi hub poslije učitavanja).
- Radi od builda 23 naviše. Build 22 i stariji nemaju ovaj kod (ne mogu se popraviti unazad).
- Napomena: Android Auto Backup po defaultu (`restoreAnyVersion = false`) i sam odbija vratiti backup iz novije verzije; ovo je druga linija zaštite (prenos s telefona na telefon, vraćanje starije verzije, sideload).

**Testovi:** GUT u `test_game_state_save_atomic` (noviji build → učita, ne piše, fajl isti bajt za bajt; noviji `SAVE_VERSION` isto; isti / stariji build → snima normalno; polje `build` u saveu) · smoke `save_newer_notice_smoke` (hub pokaže poruku, Update otvara Play link, OK zatvara, fajl na disku nepromijenjen poslije igranja).

---

## (c) Dev „test vreća" po defaultu isključena

**Problem:** debug build bez `user://dev_flags.cfg` sam ubaci 100 sjemenki i označi tutorijal gotovim (`GameStateDebug`), pa testovi na čistom saveu padaju ([[greske-katalog]] #84, #91).

**Rješenje:** bez fajla (i bez ključa) test-vreća je **isključena**. Uključuje se kao do sada: Settings → Developer → „Test seeds" (pamti se u `dev_flags.cfg`). Release build je nikad nema.

**Testovi koji je očekuju:** `arena_leftover_d_smoke` (sam uključi prekidač i vrati ga), GUT `test_dev_flags` (default je sada isključen), `tools/grant_test_seeds.gd` (ručni alat, zove `try_apply` s `true`). Testovi koji postavljaju `_debug_leftover_bag_applied = true` ostaju (štite i kad vlasnik uključi prekidač).

---

## (d) Testovi s mjerenjem vremena otporni na opterećenje

**Problem:** pod 100 % CPU-a padaju testovi koji čekaju fiksno vrijeme pa provjere stanje u jednom trenutku. U buildu 22: `run_hud_v2`, `level_path`, `season_sync`, `home_tab_news`, `field_ready_cue`; iz #95 još `camp_sell_sections`, `run_lane_swipe`, `field_harvest_fast_tap`.

**Pristup:**
- Opterećenje se može ponoviti bez pravog CPU tereta: Godot `--frame-delay <ms>` (svaki frejm spava N ms). `smoke-all.ps1 -FrameDelayMs 80` ga dodaje svakom testu.
- Za svaki test: pusti ga pod `--frame-delay`, nađi provjeru koja pada, prepravi je da **čeka stanje** (`until(cond, rok)`, rok velikodušan) ili broji događaj (brojač pokrenutih animacija), ne trenutak.
- Prave granice brzine (npr. `field_harvest_fast_tap` siv izdanak ≤ 650 ms) se ne brišu: mjere se u frejmovima / vremenu igre, ili ostaju uz napomenu.
- **A/B za svaku izmjenu:** (1) stari test pod `--frame-delay` pada, novi prolazi; (2) novi test s ubačenom greškom (npr. efekt se ne počisti) i dalje pada. Rezultati u § Rezultati.

---

## Odluke za vlasnika (izabrana preporuka, može se promijeniti)

1. **Kada pitati za ocjenu:** samo poslije nagrade na Level Pathu (5 / 10 / 15 / 20 / 25). Ne poslije „New best!" u Endlessu ni berbe — rjeđe je bolje. *Promjena: jedna linija u `level_path_reward_popup.gd` ili novi `note_moment` poziv.*
2. **N = 60 dana** između dva pitanja (kao u [[aso-google-play]] § 4.1). Google ionako ima svoju kvotu. *Konstanta `COOLDOWN_DAYS` u `in_app_review.gd`.*
3. **„Nije prvi dan" = drugi kalendarski dan** od prvog pokretanja (lokalno vrijeme), ne 24 h.
4. **Save iz novije verzije:** igra se ne zaključava (kao P15: niko ne ostaje zaključan), ali ništa ne snima i to jasno kaže uz dugme Update. Alternativa: zaključati igru dok ne ažurira.
5. **Test-vreća:** isključena za sve debug pokretanja, i za vlasnikov editor. Ko je hoće: Settings → Developer → „Test seeds".

## Rezultati

Grana `claude/in-app-review-tech-1e71f2`, od `6ebfd5f` (master). Version code / name nisu mijenjani; `release-check.ps1` nije pokretan, AAB nije pravljen.

### (c) Test-vreća — commit `b0d7244`
- `GameStateDebug.test_bag_enabled()`: bez `dev_flags.cfg` i bez ključa → **false**.
- GUT `test_dev_flags`: `test_off_by_default_without_file`, `test_off_when_key_missing`, `test_on_applies_once`. `arena_leftover_d_smoke` sam provjeri da bez fajla vreća ne dolazi, pa uključi prekidač i vrati ga.
- Smoke na čistom saveu (`arena_*`, `fixes_1016`, `levels_endless`, `tutorial_flow`, `guide_smoke`, `settings_screen` …) prolaze.

### (b) Save iz novije verzije — commit `b85be95`
- Save nosi `"build"` (version code). `GameState.save_dict_is_newer()`: `build` > naš **ili** `version` > `SAVE_VERSION`.
- Noviji save: učita se, `_build_save_text()` vraća prazno (ništa se ne piše, ni `.bak` ni `.tmp`), `.bak` se ne vraća preko njega; jedna `push_warning`.
- Hub: `SaveNewerNotice` („Update the game", Update → Play / web, OK), jednom po pokretanju; `text_clip_audit` provjerava i ovaj prozor (96 ekrana, 1130 tekstova OK).
- **A/B:** bez zabrane pisanja padaju 2 GUT testa; bez straže na `.bak` pada 1; bez poziva poruke na hubu pada `save_newer_notice_smoke`.

### (d) Testovi otporni na opterećenje — commit `616e6fb`, vidi [[greske-katalog]] #115
- `scripts/smoke-all.ps1 -FrameDelayMs 80` (Godot `--frame-delay`) ponavlja opterećen laptop bez pravog tereta.
- **Stari testovi pod `-FrameDelayMs 80` (uz 4–6 tuđih Godota i Gradle):** 7 / 8 pada — `run_hud_v2`, `level_path`, `season_sync` (hub), `home_tab_news` (Journal), `field_ready_cue` („wiggle in 6 s" + trošak petlje), `run_lane_swipe` (5 provjera „dok Pip skače"), `field_harvest_fast_tap` (medijan 336 > 320). `camp_sell_sections` prolazi (brojač skokova iz builda 22).
- **Novi testovi pod `-FrameDelayMs 80`:** 8 / 8 prolaze. Hub je pod opterećenjem trajao 38–66 s (stari rok 40 s, novi 120 s).
- **A/B s ubačenom greškom u igri (novi testovi, bez frame delaya):** svaki pada na svojoj grešci —
  - `run_hud_v2`: prsten grma ostane vidljiv → „bush fx should clean up … (still 1 after 5049 ms)";
  - `level_path`: 2 cvijeta umjesto 3 u letu → „got 6";
  - `home_tab_news`: brojač Journala ne svjetluca → „should shimmer";
  - `field_ready_cue`: `WIGGLE_DEG` 0 → „never wiggled" + „must wiggle";
  - `field_harvest_fast_tap`: naklon 0,8 s → medijan 741 ms, pojedinačno 5 × > 650;
  - `run_lane_swipe`: druga staza bez pomaka poslije slijetanja (stari bug b22) → „nudge … lanes [1, 2]";
  - `season_sync`: Settings → reset sezona ne vrati S1 → „[12 dev reset] reset should leave only country_bloom";
  - `field_ready_cue`, trošak: 300 praznih koraka iz GDScripta po spremnom cvijetu → „the cue costs too much CPU: 435 µs vs 121 µs" (sva 3 kruga).
- Mjerenje troška u `field_ready_cue` sad uzima najbrži od 25 kratkih uzoraka (40 frejmova petlje) umjesto 5 dugih (200): dug uzorak pod punim CPU-om skoro uvijek uhvati tuđi zastoj.
- `field_harvest_fast_tap` pod `-FrameDelayMs 80` jednom je dobio zastoj od ~600 ms usred čekanja (tap 8: 1171 ms) — pojedinačna granica sad ne broji najduži frejm između tapa i sivog; medijan ga i dalje broji. Pravi spor naklon (0,8 s) i dalje pada na obje granice.
- `field_ready_cue` je pod `-FrameDelayMs 80` jednom pao na „the tap must pick MeadowSpot_0": test je držao pritisak 2 frejma, a polje broji tap samo do 650 ms po satu. Pritisak i puštanje sad idu u istom frejmu; poslije toga OK.

### (d2) Još 5 nestabilnih testova — druga runda, vidi [[greske-katalog]] #115 § Druga runda
Roditeljska sesija je 2026-12-25 tražila i testove koje su druge sesije vidjele kako padaju i na čistom masteru kad je laptop opterećen: `season_home`, `fix_tel6`, `boost_missing_to_camp`, `field_harvest`, `level_path` (preostala fiksna čekanja), plus ponovna provjera `home_tab_news`, `field_ready_cue`, `season_sync`. Pravilo te runde: najviše jedan moj Godot, start kad je slobodno ≥ 1 GB RAM-a, bez punog smoke-alla.
- **Pod stvarnim opterećenjem (0–6 tuđih Godota, laptop 1,8–2,6× sporiji od mirnog), svaki sam, `-Workers 1`:** svih 8 prolazi — `season_home` 104 s, `fix_tel6` 103 s (hub + zagrijavanje run / loot 73 s; stari rok 60 s), `boost_missing_to_camp` 87 s, `field_harvest` 108 s, `level_path` 100 s, `home_tab_news` 98 s, `season_sync` 97 s, `field_ready_cue` 58 s (petlja polja 152 vs 80 µs).
- **Usput nađeno pod opterećenjem:** `fix_tel6` je čitao ton prethodnog poteza (zvuk još svira) → „swipe left … got 1.062"; `field_harvest` je javljao „run" dok se cvijet još klanja, pa ga polje preskoči → „one run → coloured T2 bud". Oba popravljena u testu (igra radi ispravno: zvuk koji je tek krenuo ima pravi ton; u igri run traje duže od berbe).
- **Uz `-FrameDelayMs 80`:** 5 / 5 novih prolazi — `season_home` 87 s, `fix_tel6` 101 s (laptop izmjeren 10× sporiji od mirnog → granice brzine 30 s), `boost_missing_to_camp` 106 s, `field_harvest` 92 s, `level_path` 87 s. `boost_missing_to_camp` je prvi put pao na „double tap" i „closing the sheet during the shake": 4 frejma između dodira trajala su duže od shakea + pauze (0,46 s), pa je drugi dodir pao na Camp i ugasio oznaku. Sad oba dodira idu u istom frejmu (dugme okida na pritisak i nema svoj „debounce", pa jedan prelaz i dalje osigurava igra), a sheet se zatvara odmah poslije pritiska; test i provjeri da je pritisak pokrenuo prelaz.
- **Stare verzije uz `-FrameDelayMs 80` (prije):** 3 / 5 padaju — `season_home` visi do roka 420 s (`SCRIPT ERROR: Cannot call method 'pause' on a null value`: prelaz se završio prije pauze, korutina stala), `fix_tel6` („Settings title should be below the camera cutout" — Settings nije stigao za 1 s), `boost_missing_to_camp` („the hub must wait for the button shake", „must land on Camp, page=4"). Stari `field_harvest` i `level_path` su ovaj put prošli; njihova slaba mjesta (hub za 20 frejmova, rokovi 4–8 s, tap držan 2–3 frejma, „run" usred berbe) pucaju pod jačim stvarnim teretom — druge sesije su ih vidjele kako padaju na čistom masteru.
- **A/B s ubačenom greškom u igri (bez frame delaya):** svaki pada na svojoj grešci —
  - `season_home`: Pip livade 60 px lijevo od kućnih stopala → „meadow Pip should land on the home feet (756, 1404), got [P: (601, 1357) …]"; svih 6 diskova vela odjednom (`REVEAL_STAGGER` 0) → „reveal should start at the first disc, got [0, 0, 0, 0, 0, 0]";
  - `fix_tel6`: tonovi lijevo / desno zamijenjeni → „swipe right … got 0.968" i „swipe left … got 1.051";
  - `boost_missing_to_camp`: hub prelazi u Camp odmah, bez čekanja shakea → „the hub must wait for the button shake before leaving Home", „double tap: highlight never started", „closing the sheet during the shake cancels the move" (i nova provjera „the tap … should start the move", jer je prelaz već gotov);
  - `field_harvest`: brojač novčića skoči odmah, ne čeka zadnji novčić → „coin counter must wait for the last coin (shows 5)";
  - `level_path`: baner „Complete" se nikad ne pokaže (oba mjesta u `level_path_view.gd`) → „complete: banner and 25 / 25 expected". Prvi pokušaj (samo jedno mjesto) je prošao: baner se pokaže i kad se put ponovo izgradi, pa to nije bila greška koju igrač vidi.

### (a) K1 prozor za ocjenu — commit `e1e2e3e`
- **AAR:** `android-plugins/play_in_app_review/build.ps1 -GodotLib <godot-lib.template_release.aar iz glavnog checkouta>` → `PlayInAppReview-release.aar` (4,2 kB) i `-debug.aar` (4,4 kB) u `game/addons/play_in_app_review/bin/`. Gradle 8.11.1 / AGP 8.6.1 / compileSdk 36 / minSdk 24 / JDK 17, `BUILD SUCCESSFUL` (3 min 46 s).
- **APK (debug, `android-export.ps1 -Preset Debug`, 2026-12-25):** Gradle je primio AAR i `review:2.0.2` bez ijedne promjene postavki builda (min SDK 24, target 36); `-Pplugins_remote_binaries` ima `app-update:2.1.0` i `review:2.0.2`; `BUILD SUCCESSFUL`, APK 257 MB. U APK-u: `PlayInAppReviewPlugin` i Googleov `ReviewManagerFactory` (dex), `org.godotengine.plugin.v2.PlayInAppReview` → `com.mergemeadow.playinappreview.PlayInAppReviewPlugin` (manifest); P15 plugin i dalje tu. Worktree nije imao Android template — kopiran iz glavnog checkouta ([[greske-katalog]] #111, bivši #116).
- **GUT** `test_in_app_review`: 15 / 15 (cijeli GUT: 300 / 300).
- **`in_app_review_smoke`:** OK (pravi hub, pravi popup nagrade, lažni plugin); i `app_update_smoke` i `level_path_smoke` i dalje OK.
- **A/B:**
  - Claim više ne javlja trenutak (`_note_review_moment()` izbačen) → smoke pada: „2: Claim must queue a 'reward' moment", „Play was never asked after Claim";
  - razmak 60 dana ugašen (`< 0 * 86400`) → GUT pada 3 testa (`test_cooldown_days`, `test_cooldown_survives_restart`, `test_asked_is_saved_even_if_play_fails`).
- **Nije provjereno:** pravi prozor na telefonu. Googleov prozor se pokaže samo za aplikaciju instaliranu s Playa (interni test ili produkcija), i ni tada ne uvijek (kvota). Na emulatoru / APK-u sa strane prozor se ne očekuje (emulator ova sesija nije palila). Provjera na telefonu: vidi § Za vlasnika niže.

### Završna provjera
- GUT: 300 / 300 (33 skripte).
- Puni `smoke-all.ps1 -CleanSave -Workers 2` (uz 3–6 tuđih Godota): **141 / 142** za 26,9 min. Pao samo `season_home_smoke` („meadow Pip should land on the home feet"), koji druga sesija (daily-goals) vidi nestabilnim i na čistom masteru `6ebfd5f` (Pip hoda 95 px/s, test dozvoljava 1,5 px poslije 3 frejma); sam ponovljen → OK. Popravljen u (d2) (Pip se gleda u trenutku predaje).

### Nalaz usput (nije ispravljeno)
GUT preskoči test-skriptu koja se ne može prevesti (npr. greška sintakse u skripti koju test učitava) i ipak ispiše „All tests passed" (`Errors 1`, 32 skripte umjesto 33). `gut-run.ps1` gleda samo „Failing Tests", pa bi kapija to propustila. U čistom runu reda `Errors` nema, pa je provjera `Errors\s+[1-9]` sigurna — prijedlog za zasebnu izmjenu.

### Za vlasnika — provjera na telefonu (poslije uploada builda 23)
1. Build 23 na **internal test**, instaliran s Playa (ne APK sa strane).
2. Google račun na telefonu još **nije ocijenio** Merge Meadow (inače Google prozor ne pokaže).
3. U igri: drugi dan igranja ili kasnije, zadnji run nije poraz, uzmi nagradu na Level Pathu (Claim) i ostani na hubu ~2 s.
4. Očekivano: Googleov prozor sa zvjezdicama preko igre. Ako ga nema — to je dozvoljeno (Googleova kvota); igra ne pita ponovo 60 dana. Za ponovni pokušaj: drugi Google račun-tester (Clear data u Android postavkama bi obrisao i napredak).
5. Na internal testu ocjena ne postaje javna.

## Povezano
- [[plan-build-22]] · [[P15-azuriranje]] · [[aso-google-play]] · [[greske-katalog]] · [[scope-i-granice]]
- [[_index|← Produkcija]]
