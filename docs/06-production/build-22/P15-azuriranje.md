---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, play, azuriranje, in-app-updates, android, plugin]
povezano: [plan-build-22a, upload-build-22, scope-i-granice, greske-katalog, play-uploads]
ai_sažetak: "Build 22 P15 (vlasnik 2026-12-24): Googleov In-App Updates. Kad Play ima noviju verziju, igra na hubu otvori Playev ekran za ažuriranje (immediate). Prva 3 dana igrač ga smije zatvoriti, od 3. dana ga drži naš ekran „Update needed\". Bez interneta, bez Playa, kod sideloada ili greške igra radi normalno. Plugin je naš (android-plugins/play_app_update), a pravila su u app_update.gd (BLOCK_AFTER_DAYS = 3). Radi od 1.0.3 naviše; igrači na 1.0.1 i 1.0.2 ga nemaju."
---

# P15 — ažuriranje s Playa (In-App Updates)

> Vlasnik 2026-12-24, ide u build 22 (code 22 / 1.0.3), poslije [[P13-pip-automerge-reflektor]] i P14. Dio [[plan-build-22a]].

## Cilj (riječi vlasnika, skraćeno)

> „Želim da osiguram da svi igrači igraju na najnovijoj verziji nakon što se nova objavi… ako igrač uđe u igricu, a ima pristup internetu, da se odmah desi neki pop-up, imaš update, idi ažuriraj… dok nema interneta da igra prošlu verziju najnormalnije, bez ikakvih problema… želim da pređeš na realizaciju toga i da ide sa ovim buildom."

## Kako radi (za vlasnika)

1. Igra pita Google Play ima li novija verzija:
   - kad se otvori hub (početni ekran igre);
   - kad se igra vrati iz pozadine.

   Ne pita češće od jednom u 30 minuta.
2. Ako ima, a igrač je na hubu, igra se prvo sačuva, pa se otvori **Googleov ekran za ažuriranje** (preko cijelog ekrana). Ako je igrač u runu ili usred runde u Areni, igra čeka da se vrati na hub.
3. Igrač pritisne **Update**: Play skine novu verziju, instalira je i sam ponovo pokrene igru. Napredak ostaje, jer je igra sačuvana prije toga.
4. Igrač zatvori Googleov ekran:
   - **prva 3 dana** otkako je nova verzija na Playu igra normalno, a pita se opet sljedeći put (za 30 minuta ili pri sljedećem otvaranju igre);
   - **od 3. dana** preko igre ostaje naš ekran **„Update needed"** s tekstom *„A new version of Merge Meadow is ready. Update to keep playing."* i dugmetom **Update**, koje ponovo otvara Googleov ekran. Igra je zaključana dok igrač ne ažurira.
5. **Niko ne ostaje zaključan.** Igra radi normalno, bez ikakve poruke, kad:
   - nema interneta;
   - na telefonu nema Google Playa;
   - igra nije instalirana s Playa (sideload, APK sa strane);
   - Googleov ekran javi grešku;
   - Play kaže da ažuriranje preko cijelog ekrana nije dozvoljeno.

   I već zaključan igrač se tada pusti: naš ekran nestane čim se igra vrati iz pozadine i provjera ne uspije.
6. Ako je igrač prihvatio ažuriranje pa izašao iz igre dok se skida, Googleov ekran se vraća čim se vrati u igru (tako Google traži).

**Važno:**
- Igrači na **1.0.1 i 1.0.2** ovo **neće vidjeti**, jer te verzije nemaju ovaj kod. Njima radi Playevo automatsko ažuriranje (kad ga imaju uključeno).
- Poruka radi od **1.0.3 (build 22) za sve sljedeće verzije**. Prvi put će je igrači vidjeti kad izađe build 23.

### Kako promijeniti broj dana

U `game/scripts/autoload/app_update.gd`:

| Konstanta | Sada | Šta znači |
|---|---|---|
| `BLOCK_AFTER_DAYS` | `3` | Od ovog dana (koliko dugo je nova verzija na Playu, Playev `clientVersionStalenessDays`) zatvaranje Googleovog ekrana zaključa igru. `0` = zaključa odmah, veliki broj = nikad. |
| `CHECK_INTERVAL_SEC` | `1800` | Najkraći razmak između dvije provjere (30 min). |

Promjena važi od sljedećeg builda. Već instalirane verzije zadrže svoj broj.

## Tehnički

**Plugin** (naš, ne tuđi): `android-plugins/play_app_update/`
- Godot 4 Android plugin v2 u Javi (`PlayAppUpdatePlugin.java`).
- Koristi Googleovu biblioteku `com.google.android.play:app-update:2.1.0` (zadnja stabilna na Google Mavenu, min SDK 14; mi imamo 24 / 36). Gradle je skida pri exportu, a AAR je ne nosi.
- `build.ps1` gradi AAR (Gradle 8.11.1 i AGP 8.6.1, isti kao Godotov Android template) i kopira ga u `game/addons/play_app_update/bin/` (release i debug, commitani).
- Export plugin `game/addons/play_app_update/export_plugin.gd` (uključen u `project.godot` → `editor_plugins`) daje Godotu AAR (`_get_android_libraries`) i Googleovu biblioteku (`_get_android_dependencies`), kao AdMob.
- Singleton `PlayAppUpdate`:

  | Metoda | Signal koji vraća |
  |---|---|
  | `check_update()` | `update_checked(availability, immediate_allowed, staleness_days, version_code, install_status)` ili `update_check_failed(error_code, message)` |
  | `start_immediate_update()` (svaki put uzme svjež `AppUpdateInfo`, jer jedan smije pokrenuti tok samo jednom; nastavlja i tok u toku) | `update_flow_result(result, activity_result)` s `result` 0 OK · 1 cancel · 2 greška · 3 nije pokrenut |
- Tok se pokreće `startUpdateFlowForResult(info, activity, options, requestCode)`, a rezultat stiže kroz Godotov `onMainActivityResult`. Varijanta s `ActivityResultLauncher` ne ide: launcher se mora registrovati prije nego što Godotova aktivnost krene.
- Svaki izuzetak se javlja kao signal, nikad ne obori igru.

**Igra:** autoload `AppUpdate` (`game/scripts/autoload/app_update.gd`)
- Bez singletona (desktop, editor, testovi, iOS) ne radi ništa.
- Stanja: IDLE → CHECKING → WAITING (čeka hub) → FLOW (Googleov ekran), plus `_blocked` (naš ekran).
- „Hub" znači da je `GameState.meta_hub_active` uključen, a navigacija huba nije zaključana (runda u Areni je zaključa).
- Hub ga zove u `_finish_boot` (`hub_opened`). Vodič čeka dok je naš ekran gore: `is_notice_open` gleda i `AppUpdate.is_blocking()`.
- Naš ekran je `PopupModal` (ton „decision") na CanvasLayeru 120: iznad huba, Settingsa i vodiča. Scrim ne propušta dodir, a tap van panela ga ne zatvara. Kao svaki modal, pauzira Auto Merge.
- Povratak u igru prije Playevog odgovora (Android zna tim redom) ne otvara Googleov ekran odmah ponovo: pamti se kad ga je igrač zatvorio.

**Analitika (Aptabase):**
- Događaji: `update_prompt_shown`, `update_accepted`, `update_declined`, `update_blocked`.
- Jedini podatak je `d` (dani od nove verzije). Ništa lično.
- `AnalyticsEvents.note_update` prima samo ova 4 imena.

**Kapija:** `release-check.ps1` korak 5 sada traži plugin u AAB-u:
- naša klasa i Googleov `AppUpdateManagerFactory` u dexu;
- `org.godotengine.plugin.v2.PlayAppUpdate` u spojenom manifestu.

## Testovi

| Test | Šta provjerava |
|---|---|
| GUT `test_app_update` (24) | Lažni Play: bez plugina ništa · ima / nema ažuriranja · IMMEDIATE nije dozvoljen · greška provjere · 30 min između provjera · Play ne odgovori · čeka hub u runu / Areni · cancel u prva 3 dana · nepoznati dani = 0 · cancel od 3. dana zaključa · dugme Update (i pravo dugme) · prihvaćeno · greška toka nikad ne zaključa · zaključan pušten bez interneta / kad IMMEDIATE nije dozvoljen / kad nema šta pokrenuti · ostaje zaključan dok treba · nastavak toka u toku (i van huba) · povratak prije Playevog odgovora · analitika bez ličnih podataka |
| `app_update_smoke` | Pravi hub, autoload i lažni plugin: bez plugina ništa · runda u Areni čeka, kraj runde otvori · van huba nije trenutak · „Update needed" na 1080×1920, 1080×2400, 1440×1920, 1080×2160 (panel, ploča i dugme na ekranu, scrim preko svega, tekst u ≤ 3 reda) · vodič čeka · pravi dodir: tap van panela ne zatvara i ne stiže do huba, tap na Update otvara Googleov ekran · bez interneta ekran nestane |
| `text_clip_audit_smoke` | I ekran „Update needed" na 4 omjera: bez odsječenih slova |
| `save_lost_notice_smoke`, `guide_smoke`, `guide_tap_through_smoke` | `is_notice_open` i vodič rade kao prije |
| APK export | Gradle prima AAR i `app-update:2.1.0` bez ijedne promjene postavki builda (min 24, target 36); u APK-u su `PlayAppUpdatePlugin` i `AppUpdateManagerFactory` (dex) i v2 meta-data (manifest) |
| Emulator (sideload) | vidi § Rezultati |

## Rezultati (2026-12-24)

- **Gradle / export:** APK s pluginom je prošao export bez ijedne promjene postavki builda (min SDK 24, target 36, AGP 8.6.1, Gradle 8.11.1). U `-Pplugins_remote_binaries` je `com.google.android.play:app-update:2.1.0`. U APK-u su:
  - `PlayAppUpdatePlugin` i `AppUpdateManagerFactory` (dex);
  - `org.godotengine.plugin.v2.PlayAppUpdate` (manifest).
- **GUT:** 278 / 278 (24 nova u `test_app_update`).
- **Smoke testovi:** `app_update_smoke` OK (4 omjera, pravi dodir), `text_clip_audit_smoke` OK (92 ekrana s „Update needed", 1114 tekstova), `save_lost_notice_smoke`, `guide_smoke`, `guide_tap_through_smoke` OK.
- **Emulator (Pixel 4, API 33, Google APIs, APK instaliran sa strane, bez prozora i zvuka), 4 pokretanja:**
  - Godot učita plugin: `Initializing Godot plugin PlayAppUpdate`.
  - Provjera na hubu svaki put vrati grešku: `PlayAppUpdate: check failed (-1): Failed to bind to the service`. Tako izgleda kad igra nije s Playa / nema pravog Play Storea; na telefonu bez Playa ili kod sideloada može doći i `ERROR_APP_NOT_OWNED` (-10).
  - Igra ide dalje normalno: hub i tutorijal, bez ikakve poruke (`P15-slike/emulator_sideload_hub_bez_poruke.png`).
  - Nijedan pad: crash bafer prazan, nema `FATAL`.
  - Emulator je ponekad ugasio igru jer su mu, pod 100 % CPU-a laptopa, zastali Googleovi servisi (`ANR in com.google.android.gms.persistent`; ANR-ovi su bili i u System UI, Dialeru i Messages prije nego što je igra krenula). Android tada gasi i aplikacije koje koriste njegov FontsProvider (`depends on provider … in dying proc`). To nije pad igre i nije vezano za plugin.
  - SwiftShader GPU ne može linkovati shadere igre (siv ekran); pravi GPU (`-gpu host`) radi.
- **Slike** (`P15-slike/`, lokalno, ne commitaju se): `update_needed_1080x1920.png`, `…1080x2160`, `…1080x2400`, `…1440x1920` (ekran „Update needed" preko huba) i `emulator_sideload_hub_bez_poruke.png`.
- **Kapija:** `RELEASE OK` 2026-12-24 21:34 iz `985565b`, 30,9 min: GUT 278 / 278; 140 smoke testova (20 palo na kopiji vlasnikovog savea, svih 20 prošlo na čistom; `app_update_smoke` je prošao i na kopiji); 3 / 3 iz paketa. U AAB-u: `PlayAppUpdate` (dex + manifest) i `app-update:2.1.0`. AAB 69,5 MB, SHA-256 `BF6078A1…`; detalji u [[upload-build-22]] § 0.

## Kako vlasnik testira pravi prompt

Google prikaže ekran za ažuriranje **samo** kad:
- je igra na telefonu **instalirana s Playa**;
- na Playu postoji **veći version code** od instaliranog.

Sa jednim buildom se zato ne može vidjeti. Najjednostavniji put je preko internog testa, koji već koristiš:

1. Uploadaj **build 22** na interni test (uputa u [[upload-build-22]]) i ažuriraj igru na telefonu s Playa. Tvoj napredak ostaje.
2. Na telefonu, za Merge Meadow isključi automatsko ažuriranje, da Play sam ne instalira sljedeću verziju prije probe: Play Store → Merge Meadow → **⋮** (gore desno) → skini kvačicu **Enable auto update**.
3. Kad bude spreman **build 23** (sljedeći pravi build, code 23), uploadaj ga na interni test kao i obično.
4. Na telefonu otvori stranicu Merge Meadow u Play Storeu i sačekaj da piše **Update**. Ne pritišći ga, samo zatvori Play Store. Playu ponekad treba od nekoliko minuta do nekoliko sati da vidi novu verziju.
5. Otvori igru, s internetom. Na hubu se otvori Googleov ekran za ažuriranje. Probaj:
   - **X / nazad**: igra radi normalno, jer su prvi dani;
   - **Update**: igra se ažurira i ponovo pokrene, a napredak ostaje.
6. Poslije probe vrati **Enable auto update**.

Blokadu od 3. dana nije praktično čekati na telefonu, jer Play broji dane od kad je vidio novu verziju. Nju pokrivaju GUT i smoke testovi.

Postoji i *Internal app sharing* (Play Console → Internal app sharing, linkovi za 22 pa 23), ali Play takve buildove potpisuje drugim ključem. Prvo bi morao obrisati igru instaliranu s Playa, **a time i napredak na telefonu**. Zato je interni test bolji put.

## Na telefonu (build 22)

Pravi prompt se ne može vidjeti dok build 23 ne bude na Playu. Na buildu 22 provjeri samo da se ništa ne mijenja:
- igra se otvara normalno;
- nema nikakve poruke o ažuriranju;
- s internetom i bez njega.

Provjera #37 u [[upload-build-22]] § 4.
