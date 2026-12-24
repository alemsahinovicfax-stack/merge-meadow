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
  - hub pokaže poruku **„Update Merge Meadow"**: *„Your progress was saved by a newer version of Merge Meadow. Update the game to keep playing — until then, nothing new is saved."* s dugmetima **Update** (Play stranica igre) i **OK**. Pokaže se pri svakom otvaranju huba (jednom po pokretanju).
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

(popunjava se tokom rada)

## Povezano
- [[plan-build-22]] · [[P15-azuriranje]] · [[aso-google-play]] · [[greske-katalog]] · [[scope-i-granice]]
- [[_index|← Produkcija]]
