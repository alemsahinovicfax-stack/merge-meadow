---
type: produkcija
status: aktivan
milestone: M8
tags: [sljedeci-build, pregled-koda, sigurnost, greske, release]
povezano:
  - CHECKPOINT
  - greske-katalog
  - pregled-koda
  - pregled-koda-oblak
  - fps-optimizacija-b24
  - optimizacija-memorija-start-paket
  - reduce-motion-audit-b24
  - zvuk-audit-b24
ai_sažetak: "Faza 1 bug i security reviewa grana za sljedeći build (2026-12-28, tuđe grane nisu mijenjane): 3 važna nalaza (b23 popravke nisu ni u jednoj integraciji, release-check ne provjerava plugin podsjetnika, perf preset s version/code 22 blokira kapiju), 7 sitnih i 1 vjerovatan; tajni u repou nema, kapija AAB-a ostaje zaključana. Release skripte su popravljene prije faze 2: N-02 0f672e3, N-05 3c2a3a3, N-03 na perf grani 7decfed (§ 2a)."
---

# Sljedeći build — bug i security review, faza 1

> **2026-12-28.** Samo čitanje i probe. Ni u jednoj tuđoj grani ništa nije mijenjano. Popravke dolaze u fazi 2, poslije spajanja na `claude/next-build-integration`.
> **Baza:** `a483b75` (`claude/build24-integration`). Pregledani su vrhovi grana kakvi su bili 2026-12-28 popodne (tabela u § 1).
> **Kako:** na FPS grani je pokrenut skill `code-review` (high), čitanjem kroz `git show <sha>:…`; na ostalim granama pregled je rađen ručno, po istim pitanjima (pozivi, stanje i save, tajming, null, testovi). Security je rađen ručno: tajne, export preseti, skripte, Android pluginovi i manifest, analitika, save, `FileAccess`.
> **Nije ponavljano** ono što već piše u [[06-production/build-23/pregled-koda|pregledu builda 23]] (grana `claude/b23-review-fixes`) i u `build-24/pregled-koda-oblak.md` (grana `origin/cloud/b24-review`).
> Godot u ovoj fazi nije pokretan, jer nijedan nalaz nije trebao igru da se dokaže. Dokazi su `git` i PowerShell probe; svaka je navedena uz nalaz.

## 0. Ukratko

- **Kritičnih nalaza nema.** Nijedna grana ne daje besplatne coine, ne kvari save i ne šalje lične podatke.
- **Važna su 3 nalaza, i sva su u procesu izdavanja, a ne u igri:**
  1. popravke builda 23 nisu ni u jednoj integraciji;
  2. kapija ne provjerava plugin podsjetnika;
  3. novi perf preset će blokirati kapiju čim se podigne version code.
- **Tajni u repou nema.** Keystore, `.env` i `*.local.*` nisu ni u jednoj grani ni u stablu `a483b75`, a `.gitignore` ih pokriva.
- **Kapija AAB-a i dalje je zaključana.** `android-export.ps1 -Preset Aab` bez `release-check.ps1` odbija posao. Novi `PhonePerf` je debug APK s drugim paketom (`com.mergemeadow.game.perf`), a skripta odbija AAB koji sadrži dev scenu. Postojeća rupa: ako se export prekine sa Ctrl+C, okolina terminala ostaje otključana (N-05, popravljeno u `3c2a3a3`).

## 1. Pregledane grane

| Grana | Vrh | Šta je u igri (van `dev/`) | Pregled |
|---|---|---|---|
| `claude/game-fps-opt-b656cb` | `dc47aac` | `ui_pip.gd` (skriven rig, čuvani pogledi, prioritet atlasa), polje i cvijeće, oblačić i kartica poklona, ambijent, Arena bake, postepena gradnja pozadine | skill `code-review` + ručno |
| `claude/fps-f3-wardrobe-save` | `f3ec60e` | `cosmetics.gd`: odgođen save Ormara | ručno |
| `claude/opt-mem-start-pkg-33cc01` | `ca6e465` | `GlyphCacheTrim`, susjedne stranice u threadu, `_reap_abandoned`, `exclude_filter` AAB-a | ručno |
| `claude/opt-mem-decisions` | `b5a2ae8` | + D4 `LowRamMode` (`item_preview`, `run_controller`, `ui_pip`) | ručno |
| `claude/reduce-motion-gaps-4ee6ea` | `0c1d8a0` | `UiMotion` u 15 animacija, `settings_screen._cover_below`, `home_stage_hint` | ručno |
| `claude/audio-z3-z4` (sadrži `audio-opt-b24` `97c88de`) | `cce8efa` | `audio_manager.gd` (zaštita fanfare, `stack_db`), `sounds.json` | ručno |
| `claude/redesign-sfx-dc426e` | `0a903cf` | 4 nova efekta + ambijent u `sounds.json` (još nisu u kodu igre) | ručno |
| `claude/redesign-godot-perf-15636b` | `6180ac9` (novi vrh poslije `16b7fc7`) | samo dev alati; preset „Android Phone Perf", `android-export.ps1`, `phone-perf-run.ps1` | ručno, security |
| build 23 + 24 (`master...a483b75`) | `a483b75` | samo ono što prethodni pregledi nisu pokrili: WIP commit `a483b75` (vijenac ispod taglinea), Android pluginovi i manifest, `release-check.ps1`, analitika | ručno, security |

## 2. Nalazi

| ID | Težina | Grana · commit | Gdje | Šta | Status |
|---|---|---|---|---|---|
| N-01 | **važno** | `claude/b23-review-fixes` `3d428b0` | integracija | popravke #130–#134 builda 23 nisu ni u b24 ni u sljedećoj integraciji | potvrđeno (git) |
| N-02 | **važno** · security/release | build 24 `a483b75` | `scripts/release-check.ps1:177-199` | kapija ne provjerava plugin `MeadowNotify` (podsjetnici) | **popravljeno** `0f672e3` (proba) |
| N-03 | **važno** · release | `redesign-godot-perf` `6180ac9` | `game/export_presets.cfg:1016`, `release-check.ps1:124-125` | 4. Android preset s `version/code=22` ruši kapiju pri podizanju koda | **popravljeno** na perf grani `7decfed` (proba) |
| N-04 | sitno | `opt-mem-start-pkg` `b5a2ae8` | `scripts/package-analysis/run_bench.ps1:27-38` | bench ostavlja `APPDATA` i `MM_*` u terminalu | potvrđeno (proba) |
| N-05 | sitno · security (postojeće) | master / b22 | `release-check.ps1:147-150`, `android-export.ps1:56-59` | `MM_RELEASE_GATE=1` i lozinka keystorea ostaju u okolini terminala | **popravljeno** `3c2a3a3` (proba: 8/16 pada na starom kodu) |
| N-06 | sitno | b23 fixes ↔ opt-mem ↔ FPS ↔ sfx | `docs/05-technical/godot/greske-katalog.md` | brojevi u katalogu grešaka se sudaraju (#128–#134) | potvrđeno (git) |
| N-07 | sitno · test | `redesign-sfx` `0a903cf` | `game/scripts/dev/audio_smoke.gd:132-148`; `sounds.json` „ambience" | `pending` gasi provjeru poziva; ambijent ide u AAB bez ijednog poziva | potvrđeno (čitanje) |
| N-08 | sitno · privatnost/podaci | `redesign-godot-perf` `6180ac9` | `game/scripts/autoload/analytics.gd:50` | perf APK šalje analitiku na produkcijski Aptabase ključ | potvrđeno (čitanje) |
| N-09 | sitno | `game-fps-opt` `dc47aac` | `game/scripts/visual/lane_background.gd:64, 219, 287` | `finish_theme` može prepisati noviji `apply_theme` | potvrđeno (čitanje), danas uspavano |
| N-10 | sitno | `game-fps-opt` `dc47aac` | `game/scripts/camp/arena_chip_bake.gd:94` | bake čipova se može pokrenuti dvaput poslije izlaska i povratka u stablo | potvrđeno (čitanje), danas uspavano |
| N-11 | sitno | build 24 `a483b75` | `game/scripts/dev/field_pip_life_smoke.gd:199` | smoke pada i bez novih grana (prijave dvije sesije) | **vjerovatno** (nije pokretano ovdje) |

### 2a. Popravke prije faze 2 (2026-12-28)

Koordinator je tražio da se release skripte poprave odmah, prije faze 2. Ostale nalaze su dobile sesije koje drže taj kod. Svaka popravka je u svom commitu, s probom. Ništa nije pushano.

| ID | Ko popravlja | Commit | Proba | Stanje |
|---|---|---|---|---|
| N-02 | ova sesija | `0f672e3` na `claude/review-bug-sec-e13111` | `scripts/release/release-gate-test.ps1 -Only plugins`: 7/7; pravi paketi: AAB builda 22 pada (fale PlayInAppReview i MeadowNotify), AAB builda 24 prolazi | gotovo |
| N-05 | ova sesija | `3c2a3a3` na `claude/review-bug-sec-e13111` | `release-gate-test.ps1 -Only env`: 16/16 na novom kodu, 8/16 pada na `a483b75` | gotovo |
| N-03 | perf sesija (dogovor niže) | `7decfed` na `claude/redesign-godot-perf-15636b` | `scripts/release/android-presets-test.ps1` (njihova); ovdje ponovljeno na pravom presets fajlu iz `6180ac9` | gotovo |
| N-04 | opt-mem sesija | — | — | dodijeljeno |
| N-06, N-11 | integracija | — | — | dodijeljeno |
| N-07 | završni korak redizajna (UZ) | — | — | dodijeljeno |
| N-08 | perf sesija | `03dbe28` (vidljiv na perf grani, ovdje nije pregledan) | — | kod njih |
| N-09, N-10 | FPS sesija | — | — | dodijeljeno |

**Dogovor za N-03.** Popravak je trebao imati dvije strane: preset (perf sesija) i kapiju (ova sesija). Perf sesija je u `7decfed` već popravila i stranu kapije:
- `scripts/release/android-presets.ps1` čita `version/code` i `version/name` samo iz preseta „Android Debug", „Android Release AAB" i „Android Release APK", po imenu;
- kapija pada kad se ta tri razlikuju, kad jedan fali ili postoji dvaput, ili kad nema `version/code`;
- verzija za Play i za poređenje s `project.godot` uzima se iz AAB preseta.

Zato je dogovoreno ovako:
- **perf preset ne mora pratiti code** i smije ostati na svom, jer ga kapija ne gleda;
- moja verzija istog popravka je povučena, da se dvije izmjene istih redova u `release-check.ps1` ne sudare;
- perf sesija je obaviještena.

Provjereno: na pravom `export_presets.cfg` iz `6180ac9` tri release preseta su podignuta na 23, a perf je ostao na 22. Stara kapija tada pada s „različit version/code: 22, 23", a nova prolazi s code 23.

**Spajanje.**
- `git merge-tree` ove grane (`3c2a3a3`) sa `claude/redesign-godot-perf-15636b` (`6e569ac`), `claude/next-build-integration-88396f`, `claude/opt-mem-decisions` i `claude/game-fps-opt-b656cb`: 0 konflikata.
- Na spojenom stablu ove i perf grane prolaze oba testa kapije: `release-gate-test.ps1` 23/23 i `android-presets-test.ps1`.
- `android-plugins.ps1` se učitava tek u koraku 5, da ne bude u istom redu kao `android-presets.ps1` s perf grane.

**Kapija ostaje zaključana za ručni AAB.**
- `android-export.ps1 -Preset Aab` bez kapije i dalje odbija posao (test „rucni -Preset Aab bez kapije je odbijen").
- Poslije prekinute kapije odbija i iz istog terminala; na starom kodu je tu prolazio.
- Kapija i dalje postavlja `MM_RELEASE_GATE=1` samo dok traje njen AAB export; test potvrđuje da ga `android-export` tada dobije.
- `-SkipSmokes` i dalje dobija `-NoGate`.

`release-check.ps1` u cjelini nije pokretan (treba Godot i ~20 min). Testirani su njegovi dijelovi: lažni repo, lažni Godot, lažni paketi.

### N-01 · Popravke builda 23 nisu ni u jednoj integraciji — važno

- **Gdje:** `claude/b23-review-fixes` (`3d428b0`): 5 popravki s testovima, #130–#134.
- **Dokaz:**
  - `git merge-base --is-ancestor claude/b23-review-fixes claude/build24-integration` → nije predak;
  - isto za `claude/next-build-integration-88396f` (`e7ae42c`);
  - `stanje-sesija.md:48` kaže „Spojiti u integraciju", ali to još nije urađeno.
- **Scenarij:** sljedeći build ode bez ovih popravki, pa u igru ponovo uđe pet poznatih grešaka:
  - igrač ostavi igru preko noći, a ujutro Gift kaže „Tomorrow" (#131);
  - Back zatvori polje ispod otvorenog prozora (#132);
  - „Welcome back!" prebriše prozor poklona (#133);
  - stari save pokaže svih 7 dana niza uzeto (#130);
  - vijenac ostane nevidljiv (#134).
- **Popravka:** spojiti `claude/b23-review-fixes` u `claude/next-build-integration` prije faze 2. Testovi `test_daily_gift`, `test_meadow_trophy`, `daily_gift_smoke` i `daily_goals_smoke` dolaze s granom. Katalog i komentari u kodu se pri spajanju renumerišu (N-06).

### N-02 · Kapija ne provjerava plugin podsjetnika — važno (security/release)

- **Gdje:** `scripts/release-check.ps1:177-199` (`a483b75`).
  - Manifest se provjerava samo za `PlayAppUpdate` i `PlayInAppReview`.
  - `$dexWant` traži samo njihove klase.
  - Plugin `MeadowNotify` iz builda 24 (G5: `game/addons/meadow_notify`, `POST_NOTIFICATIONS`, WorkManager) se ne provjerava.
- **Scenarij:**
  - `addons/meadow_notify/plugin.cfg` ispadne iz `editor_plugins` u `project.godot` (merge, editor);
  - ili `bin/MeadowNotify-release.aar` nije sagrađen.
  - `Reminders` tada vidi `Engine.has_singleton("MeadowNotify") == false` i sve je tiho no-op. Igra radi, nijedan test ne pada, a kapija kaže `RELEASE OK`.
  - Igrači koji su pristali na podsjetnike nikad ne dobiju poruku. To je isti razred greške kao build bez skinova (#63–#65).
- **Popravka:**
  - u provjeru manifesta dodati `org\.godotengine\.plugin\.v2\.MeadowNotify` i `android\.permission\.POST_NOTIFICATIONS`;
  - u `$dexWant` dodati `Lcom/mergemeadow/meadownotify/MeadowNotifyPlugin;`, `Lcom/mergemeadow/meadownotify/ReminderWorker;` i `Landroidx/work/WorkManager;`.
- **Test:** proba s privremeno isključenim pluginom mora dati `RELEASE BLOCKED`.
- **Popravljeno (`0f672e3`):** lista pluginova je u `scripts/release/android-plugins.ps1`: meta-data i dozvola u manifestu, klase u dexu, za sva tri plugina. Kapija pada s imenom plugina koji fali. Test `scripts/release/release-gate-test.ps1 -Only plugins` ima lažne pakete: bez plugina, bez dozvole, bez `ReminderWorker`, multidex i APK raspored. Na pravim paketima AAB builda 22 (2026-12-24) pada jer fale PlayInAppReview i MeadowNotify, a AAB builda 24 (opt-mem, 2026-12-27) prolazi.

### N-03 · Perf preset s `version/code=22` blokira kapiju — važno (release)

- **Gdje:**
  - `game/export_presets.cfg:1016`: preset „Android Phone Perf" (`6180ac9`) ima `version/code=22`;
  - `scripts/release-check.ps1:124-125` uzima **sve** `version/code=` iz fajla i traži da budu isti;
  - poruka na `:135` kaže „sva tri Android preseta".
- **Dokaz:** `git show 6180ac9:game/export_presets.cfg | grep version/code` daje 4 reda (47, 548, 782, 1016).
- **Scenarij:** za sljedeći build vlasnik po poruci podigne kod u tri preseta (Debug, AAB, APK) na 25. Kapija stane s porukom `Android preseti imaju različit version/code: 22, 25.`. Kapija ostaje zatvorena, ali na dan izdavanja ne pušta build, a poruka šalje na pogrešna tri preseta.
- **Popravka (jedna od dvije):**
  - `release-check.ps1` čita `version/code` samo iz preseta po imenu (Android Debug / Release AAB / Release APK) i provjerava ih;
  - ili perf preset prati isti kod, a poruka kaže „sva četiri".
- **Test:** proba na kopiji `export_presets.cfg` s perf presetom na drugom kodu.
- **Popravljeno na perf grani (`7decfed`):** kapija čita samo tri preseta po imenu (prva opcija), a perf preset ne mora pratiti code. Dogovor je u § 2a.

### N-04 · `run_bench.ps1` ostavlja `APPDATA` i `MM_*` u terminalu — sitno

- **Gdje:** `scripts/package-analysis/run_bench.ps1:27-38` (`b5a2ae8`). Skripta postavlja `$env:APPDATA`, `MM_STOP`, `MM_TEX`, `MM_OUT`, `MM_SHOTS` i sve iz `-Env` (`MM_LOW_RAM=1`, `MM_GLYPH_TRIM=force`, …) i ništa od toga ne vraća.
- **Dokaz (proba):** skripta koja postavi `$env:APPDATA` i `$env:MM_LOW_RAM`, pokrenuta sa `& .\x.ps1` → poslije nje u istom terminalu `APPDATA=C:\scratch_appdata MM_LOW_RAM=1`.
- **Scenarij:**
  - vlasnik pusti bench, pa u istom terminalu `godot-open.ps1`: igra radi s praznim scratch saveom („nestao napredak");
  - ili pusti `release-check.ps1` / `smoke-all.ps1`: igra iz paketa na PC-u čita `MM_LOW_RAM` (`low_ram_mode.gd`) i `MM_GLYPH_TRIM` (`glyph_cache_trim.gd`), pa kapija testira drugi način igre nego telefon.
  - Pravi save vlasnika nije u opasnosti, jer APPDATA pokazuje na scratch.
- **Popravka:** kao `scripts/redesign-bench.ps1:64-69`: zapamtiti staru vrijednost i vratiti je u `finally`, ili postaviti okolinu samo za Godot proces (`ProcessStartInfo.EnvironmentVariables`).

### N-05 · Otključana kapija i lozinka keystorea ostaju u terminalu — sitno, security (postojeće, od builda 22)

- **Gdje:**
  - `scripts/release-check.ps1:147-150`: `$env:MM_RELEASE_GATE = "1"`, pa `Run "android-export.ps1"`, pa `Remove-Item Env:MM_RELEASE_GATE`, bez `try/finally`;
  - `scripts/android-export.ps1:56-59`: path, user i lozinka keystorea idu u `$env:GODOT_ANDROID_KEYSTORE_RELEASE_*` sesije i ostaju tamo.
- **Scenarij:**
  - Ctrl+C dok traje export AAB-a (više minuta) prekine skriptu prije reda 150, pa u terminalu ostane `MM_RELEASE_GATE=1`. Sljedeći ručni `android-export.ps1 -Preset Aab` u tom terminalu napravi `merge_meadow.aab`, AAB s **pravim** imenom, bez testova. Ostaje samo pravilo da se ne uploada ručno.
  - Lozinka keystorea je u okolini svakog procesa koji se kasnije pokrene iz tog terminala (Godot, Python, agent alati).
- **Dokaz (proba, `release-gate-test.ps1 -Only env -From <a483b75>`):** prava skripta se pusti u lažnom repou i prekine kao Ctrl+C (`PowerShell.Stop` u istom procesu). Na starom kodu pada 8 od 16 provjera:
  - poslije prekida AAB exporta u terminalu ostaje `MM_RELEASE_GATE=1`, pa ručni `-Preset Aab` iz tog terminala prođe kapiju;
  - poslije Ctrl+C usred exporta ostaje lozinka keystorea, a path i user ostaju i poslije običnog pada;
  - `GRADLE_OPTS` ostaje promijenjen;
  - keystore env koji je korisnik sam postavio skripta briše;
  - **dodatno nađeno:** Ctrl+C usred GUT-a ostavi `APPDATA` na scratch kopiji, pa igra iz tog terminala čita prazan save.
- **Popravka:** `try { … } finally { Remove-Item Env:MM_RELEASE_GATE … }` u `release-check.ps1`; u `android-export.ps1` vratiti (obrisati) `GODOT_ANDROID_KEYSTORE_RELEASE_*` u `finally` poslije exporta, ili ih dati samo Godot procesu.
- **Popravljeno (`3c2a3a3`):**
  - `release-check.ps1` vraća `MM_RELEASE_GATE` i `APPDATA` u `finally`;
  - `android-export.ps1` drži keystore iz cfg i `GRADLE_OPTS` u okolini samo dok traje export, a u `finally` vraća sve na staro;
  - env koji je korisnik sam postavio skripta više ne dira.
  - Ista proba na novom kodu: 16/16.

### N-06 · Brojevi u katalogu grešaka se sudaraju — sitno

| Broj | `b23-review-fixes` | druga grana |
|---|---|---|
| #130, #131 | Gift / stari save | opt-mem (#128–#131) |
| #132 | Back na polju | FPS (`dc47aac`, i kroz merge u `redesign-godot-perf`) |
| #133 | Welcome back | opt-mem; i komentar u `startup_memory_bench.gd` |
| #134 | vijenac | redesign-sfx |

- **Scenarij:** posljedice su konflikti pri spajanju i dva različita unosa s istim brojem. Komentari u kodu b23 (`daily_gift_smoke.gd`, `game_state` / `main_menu` „greske-katalog #131/#132/#133") pokazuju na pogrešan unos.
- **Popravka:** pri spajanju N-01 renumerisati unose b23 na slobodan blok i u istom commitu ažurirati komentare. Novi blok dogovoriti s koordinatorom.

### N-07 · `pending` u katalogu zvuka gasi provjeru; ambijent ide u AAB nekorišten — sitno (test)

- **Gdje:** `game/scripts/dev/audio_smoke.gd:132-148` (`0a903cf`): efekat s poljem `pending` preskače provjeru „nešto ga pušta". `sounds.json` dobija i sekciju `ambience`, ali `AudioManager` čita samo `sfx` i `music` (`audio_manager.gd:177-178`).
- **Scenarij:**
  - kad redizajn Shopa i Journala uđe, a `pending` ostane, smoke neće uhvatiti zvuk koji nijedan ekran ne pušta;
  - `shop_seasons.ogg` (~105 KB) i 4 WAV-a (~260 KB) idu u AAB i kad ih ništa ne pušta (ambijent je „opcionalan, odluka vlasnika").
- **Popravka:**
  - u fazi 2 (redizajn ugrađen) obrisati `pending` iz sva 4 efekta, da `audio_smoke` ponovo traži pozive;
  - ambijent ili ugraditi po odluci vlasnika, ili ga ne spajati (ili dodati u `exclude_filter` AAB-a) dok odluke nema.

### N-08 · Perf APK šalje analitiku na produkcijski ključ — sitno (privatnost/podaci)

- **Gdje:** `game/scripts/autoload/analytics.gd:50` + `AnalyticsEvents.should_enable` (`analytics_events.gd:108`): uključeno je na svakom Androidu koji nije headless. Preset „Android Phone Perf" (`6180ac9`) je cijela igra (sve autoloade) s dev scenom kao glavnom i `permissions/internet=true`.
- **Scenarij:** mjerenja na telefonu šalju sesije i događaje na `APP_KEY` igre, sa `isDebug: true`. Aptabase ih drži u debug prikazu, ali se pomiješaju s internal-test debug sesijama i troše kvotu. Lični podaci se ne šalju (provjereno: isti događaji kao igra).
- **Popravka:** `should_enable(...) and not OS.has_feature("phone_perf")` (preset već ima `custom_features="phone_perf"`).
- **Test:** GUT za `should_enable` s tom zastavicom.

### N-09 · `finish_theme` može prepisati noviji `apply_theme` — sitno (uspavano)

- **Gdje:** `game/scripts/visual/lane_background.gd:219` (`begin_theme`), `:287` (`finish_theme`), `:64` (`apply_theme`) (`dc47aac`). `apply_theme` ne briše pripremu u toku (`_next`).
- **Scenarij:** u redizajnu (snimak runa u Looksu):
  1. `begin_theme(amber)` je u toku;
  2. igrač promijeni aktivnu sezonu → `apply_theme()`;
  3. zatim `finish_theme()` vrati Amber stazu.
  
  Danas igra ovaj API ne zove.
- **Popravka:** `_next = {}` na početku `apply_theme`, a `finish_theme` neka provjeri da je `_next.id` još tražena sezona.

### N-10 · Bake čipova Arene se može pokrenuti dvaput — sitno (uspavano)

- **Gdje:** `game/scripts/camp/arena_chip_bake.gd:94` (`dc47aac`). `_exit_tree` vraća statični `_baking` na `false`, ali korutina `bake()` nastavlja ako se čvor vrati u stablo.
- **Scenarij:** domaćin (stranica Arene) izađe iz stabla i vrati se usred bakea. `ensure()` pokrene drugi baker, pa oba pišu u `_cache` i prave po jedan SubViewport. Danas se stranice huba ne vade iz stabla.
- **Popravka:** broj generacije bakea; stara korutina izađe kad se broj promijeni.

### N-11 · `field_pip_life_smoke` pada i na bazi — vjerovatno

- **Gdje:** `game/scripts/dev/field_pip_life_smoke.gd:199` („no seasonal interaction").
- **Dokaz:** dvije sesije (FPS i memorija) nezavisno javljaju da pada i na kodu bez njihovih izmjena, u istom satu. Ovdje nije pokretano.
- **Scenarij:** `smoke-all` / `release-check` za sljedeći build stane na smokeu koji nije vezan za izmjenu, ili ga neko preskoči i time sakrije pravu grešku.
- **Popravka:** u fazi 2 pokrenuti ga 3× na `a483b75` i na integraciji (`-Workers 1`, scratch APPDATA). Ako pada i na bazi, naći uzrok (zavisnost od vremena ili opterećenja; `_wait_life` čeka 14 s × `TS`), pa dodati unos u katalog.

## 3. Spajanje: fajlovi koje dira više grana

Ovo nisu greške, nego mjesta gdje treba paziti pri spajanju u fazi 2.

| Fajl | Grane |
|---|---|
| `game/scripts/visual/ui_pip.gd` | FPS (skriven rig, `_kept_views`, prioritet), opt-mem (`_reap_abandoned`), D4 (`release_atlases_except`) |
| `game/scripts/meta/meta_hub_controller.gd` | FPS (`_prefetch_home_field`, `_prewarm_field*`), opt-mem (`_request_neighbor_pages`, `GlyphTrim.remember_hub`) |
| `game/scripts/ui/item_preview.gd` | D4 (`_may_request_atlas`), reduce motion (`hop`) |
| `game/data/audio/sounds.json`, `scripts/audio/sfx_gen.py`, `game/scripts/dev/audio_burst_bench.gd` | `audio-z3-z4` (`stack_db`), `redesign-sfx` (4 efekta, ambijent) |
| `game/export_presets.cfg` | opt-mem (`exclude_filter` AAB-a), godot-perf (preset 4) |
| `docs/05-technical/godot/greske-katalog.md` | sve (N-06) |
| `redesign-godot-perf` | sadrži merge FPS grane (`f4a6a90`); spajanjem ulazi i FPS kod do `6af541f` |

Interakcije provjerene čitanjem, bez nalaza:
- D4 `release_unused_atlases` i FPS `_kept_views`: čuvan pogled je uvijek istog skina kao rig, a `_kept_fits` poredi identitet atlasa.
- `_cover_below` (Settings) i FPS pauza skrivenog Pipa: rig ispod Settingsa stoji preko `PROCESS_MODE_DISABLED` roditelja; vidljivost se mijenja samo u RenderingServeru.
- Prioritet posla Pip atlasa i `_reap_abandoned` ne smetaju jedno drugom.

## 4. Provjereno i u redu

| Oblast | Šta | Rezultat |
|---|---|---|
| **Tajne** | diff svih 8 grana (`password`, `keystore`, `token`, `api key`, `ca-app-pub`, privatni ključevi, e-mail); praćeni fajlovi `*.local.*`, `.env`, `*.jks`, `*.keystore`, `export_credentials` | ništa; `.gitignore` pokriva sve |
| **Kapija AAB-a** | `android-export.ps1` (`6180ac9`): `-Preset Aab` bez `MM_RELEASE_GATE` → odbija; `PhonePerf` je `Release = $false`, `.apk`; AAB s `redesign_phone_bench.tscn` → odbija | zaključana (izuzetak: N-05) |
| **Perf APK** | paket `com.mergemeadow.game.perf`, ime „MM Perf", debug potpis; `phone-perf-run.ps1` deinstalira samo taj paket, nikad igru; reklame u debugu idu na test ID-eve (`monetization_config.gd:77-81`) | u redu (analitika: N-08) |
| **Export AAB-a** | `assets/branding/*` u `exclude_filter`: ikone i splash Android exporter čita iz projekta, a Godot ikonu i boot splash izvozi posebno, mimo filtera; sesija je to provjerila UNCHECKED AAB-om | u redu |
| **Android pluginovi** | `MeadowNotify`: samo `POST_NOTIFICATIONS`, nema izvezenih komponenti, `PendingIntent.FLAG_IMMUTABLE`, launch intent vlastitog paketa, greške se samo logiraju; WorkManager 2.7.0 je isti koji donosi AdMob | u redu (kapija: N-02) |
| **Analitika** | nove grane ne dodaju događaje; build 24 `look_buy` / `weekly_bloom` već pregledani u oblaku (N2) | u redu |
| **Save i ekonomija** | F3: Ormar samo mijenja opremu, coini se ne diraju; save ide u pozadinsku nit i prazni se na pauzi, izlazu i promjeni scene; F2 (`open_home_season_field`) odgađa save samo kad se aktivna sezona ne mijenja; nijedna grana ne dira nagrade ni rewarded | u redu |
| **`FileAccess` i putanje** | nijedna grana ne dodaje `FileAccess` / `DirAccess` u kod igre; `OS.get_environment` samo za `MM_LOW_RAM` i `MM_GLYPH_TRIM` (na telefonu ih nema) | u redu (N-04) |
| **Skripte s putanjama** | Python skripte zovu `ffmpeg` / `ffprobe` listom argumenata (bez `shell=True`), pišu samo u zadane izlaze; `redesign-bench.ps1`, `redesign-first-draw.ps1` i `phone-perf-run.ps1` vraćaju okolinu u `finally` i gase samo svoje procese | u redu (`run_bench.ps1`: N-04) |
| **FPS: skriven Pip** | pauza na kraju frejma, jednokratni klip se odradi (`advance`), zvuk klipa je ionako uslovljen `is_visible_in_tree()`; povratak čuvanog pogleda resetuje sva svojstva koja klipovi animiraju (position, rotation, scale, visible, `modulate:a`, okvir) | u redu |
| **FPS: slojevi crteža** | cvijet (`Art`, interni prvi child, `use_parent_material`), oblačić, kartica poklona: isti redoslijed crtanja; `self_modulate` se nigdje ne koristi | u redu |
| **FPS: druga gradnja cvijeća** | preskače se samo uz istu sezonu, granice, stash i 0 novih mjesta; `clear_flowers` briše oznaku | u redu |
| **Memorija** | `GlyphCacheTrim` radi samo na ekranu ≠ 1080 px; zadrška dok je loot otvoren (max 60 s); nema teksta u SubViewportu (Arena bake, traka runa) koji bi crtao iz obrisanog keša; susjedne stranice: `load_threaded_get` neuspjeh → `SceneRouter.packed` učita sinhrono | u redu |
| **D4** | `LowRamMode`: nepoznat RAM (-1) = isključeno; D2 čuva nošeni skin i skinove živih Pipova | u redu; **na telefonu** provjeriti da `OS.get_memory_info().physical` stvarno dolazi (inače D4 nikad ne radi) |
| **Reduce motion** | `_cover_below`: vraća se u `close()` i u `NOTIFICATION_EXIT_TREE`, preskače nevažeće čvorove, autoloade i fiziku; Level Path RM put zove isti `_hop_land` | u redu |
| **Zvuk Z3 / Z4** | `KEEP_CATS` = `reward` (10), `big` (4) postoje u katalogu; `stack_db` broji samo druge glasove istog zvuka | u redu |
| **WIP `a483b75`** | vijenac ispod taglinea: `-INF` kad sezona nema tagline → stara pozicija; smoke provjerava preklapanje | u redu |

## 5. Za fazu 2

1. Spojiti `claude/b23-review-fixes` (N-01) i renumerisati katalog (N-06). To radi integraciona sesija ili koordinator.
2. Ponoviti review na `master...claude/next-build-integration` (redizajn Shopa i Journala uključen).
3. N-02 i N-05 su gotovi ovdje, a N-03 na perf grani (§ 2a). U integraciji provjeriti da su sve tri grane spojene, pa pustiti `scripts\release\release-gate-test.ps1` i `scripts\release\android-presets-test.ps1`. Ostali nalazi su kod sesija iz § 2a; u fazi 2 provjeriti njihove popravke. Svaki nalaz dobija test i svoj commit.
4. N-11: pokrenuti smoke na bazi i na integraciji, pa odlučiti.

## Povezano

- [[06-production/build-23/pregled-koda|Pregled builda 23]] (na grani `claude/b23-review-fixes`) · `build-24/pregled-koda-oblak.md` (grana `origin/cloud/b24-review`)
- [[05-technical/godot/greske-katalog|Katalog grešaka]] · [[06-production/CHECKPOINT|CHECKPOINT]]
- [[06-production/_index|← Produkcija]]
