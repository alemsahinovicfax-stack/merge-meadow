---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, save, android, export, testovi, 10f]
povezano: [plan-build-21, plan-fix-tel-10, analiza-poslije-builda-21, greske-katalog]
ai_sažetak: "P2 builda 21 (10f): kategorija Game, save bez rupe (POSIX rename, učitavanje .tmp → .bak), nečitljiv save → corrupt-<unix> + jednokratna poruka, Auto Backup, dev skripte van AAB-a, simboli za rušenja (uputa), 8 smokeova neovisnih o saveu, higijena (TODO, LOCK_UNRELEASED_*)."
---

# P02 — 10f: hitne tehničke popravke

## Cilj

Iz [[analiza-poslije-builda-21]] § 0 i [[plan-fix-tel-10]] § 10f: igra se Androidu prijavljuje kao **igra**; napredak se ne gubi (rupa u snimanju, pokvaren save, novi telefon); Play paket bez dev skripti; simboli za čitanje rušenja; testovi koji ne zavise od vlasnikovog savea. Pitanja 8 (Auto Backup = da) i 11 (tekst poruke) odlučena 2026-12-21.

## Stanje u kodu (2026-12-21)

| # | Gdje | Danas |
|---|---|---|
| 1 | `game/export_presets.cfg` l.52 / 553 / 787 | `package/app_category=0` (Accessibility). Gradle spojeni manifest (`android/build/build/intermediates/…/AndroidManifest.xml`) kaže `appCategory="accessibility"`; šablon `src/main/AndroidManifest.xml` ima `game`, ali ga export prepiše |
| 2 | `game_state.gd` `_write_save_atomic` (~l.627) | tmp → `.bak` (= prethodni živi) → **brisanje živog** → rename tmp. Pad između brisanja i rename-a ostavi samo `.tmp` + `.bak` |
| 2 | `load_player_save` (~l.372) | živi ne postoji ili prazan → **nova igra** (ne gleda `.tmp` / `.bak`); živi nečitljiv → `.bak` ili `_save_unreadable` |
| 3 | `_save_unreadable` (~l.428, 581) | sve nečitljivo → igra radi na praznom stanju i **nikad više ne snima** |
| 4 | presets l.77 / 578 / 812 | `user_data_backup/allow=false` |
| 5 | preset AAB l.515 | `exclude_filter` bez `scripts/dev/*`, `tools/*` (nijedna igra-skripta ne koristi `res://scripts/dev` ni `res://tools`; jedini `class_name` u dev-u je `CampSmokeUtil`, samo testovi) |
| 6 | `release-check.ps1` korak 6 | nema koraka za simbole |
| 7 | 8 smokeova | padaju samo s kopijom vlasnikovog savea (`camp_*` ×7, `home_layout`) |
| 8 | `monetization_config.gd:48` `TODO Alem`; `seasons.gd:28-29` `TEST_LOCK_LAST_SEASONS` / `TEST_LOCK_PAID_ID` | zastarjelo ime za pravi produkcijski lokot Ember Fena |

Godot DirAccess (4.x izvor): `DirAccessUnix::rename` = POSIX `rename()` → atomično mijenja postojeći fajl. `DirAccessWindows::rename` sam obriše cilj pa preimenuje (nije atomično, ali radi).

## Dizajn i odluke

1. **Kategorija:** `app_category=2` (Game) u sva tri Android preseta.
2. **Pisanje:** prvo `rename_absolute(tmp, live)` **bez brisanja**. Ako ne uspije a živi postoji (stariji Windows put), tek onda brisanje + rename. Odluka je u statičkoj `_save_replace_order(rename_ok_first)`-stilu funkciji — **Odluka agenta:** jednostavnije i sigurnije od grananja po `OS.get_name()`: na Androidu (POSIX) prvi pokušaj uvijek uspije atomično; na Windowsu Godot ionako sam briše cilj; ako bilo gdje rename preko postojećeg ne radi, ostaje stari put.
3. **Učitavanje — redoslijed kandidata:** živi (ako je ispravan JSON rječnik) → `.tmp` (ako je ispravan) → `.bak` (ako je ispravan) → nova igra. `.tmp` je uvijek **noviji** od `.bak` (piše se prvi), a živi fajl novi od oba. `.tmp` se čita samo kad živi **nije upotrebljiv** (inače je `.tmp` ostatak prekinutog pisanja). Svaki kandidat prolazi istu provjeru `_save_needs_reset`. Učitan kandidat se odmah prepiše kao živi fajl (sljedeći save ionako).
4. **Pokvaren save:** ako postoji bar jedan od tri fajla, a nijedan nije upotrebljiv → svaki postojeći se preimenuje u `player_save.corrupt-<unix>.json` / `….bak.json` / `….tmp.json` (ništa se ne briše), igra kreće kao nova i **snima normalno**, a u save ide ključ `save_lost_notice: true`. Hub pri prvom prikazu pokaže modal (pitanje 11): naslov **„Sorry!“**, tekst **„Your saved progress couldn't be read, so a new game was started. Sorry about that!“**, dugme **OK**; pa ključ ide na `false` i save. **Odluka agenta:** ključ u saveu (ne samo u memoriji), da poruka ne nestane ako Android ugasi igru prije prvog prikaza. `_save_unreadable` ostaje samo kao zaštita kad preimenovanje ne uspije (tada se i dalje ne prepisuje).
5. **Auto Backup:** `user_data_backup/allow=true` u sva tri preseta. Data safety: backup ide na igračev Google Drive (Android sistem), ne nama → bez izmjene upitnika (Google: „data transferred via Android backup is not considered collected“).
6. **Dev skripte van AAB-a:** `exclude_filter` **samo AAB preseta** += `scripts/dev/*, tools/*`. APK preset ih zadržava (testovi iz paketa u `release-check.ps1` i `phone-like-run.ps1`).
7. **Provjere u kapiji** (`release-check.ps1` korak 5): u AAB-u nema `assets/scripts/dev/` ni `assets/tools/`; spojeni Gradle manifest release varijante napisan u ovom prolazu ima `appCategory="game"` i `allowBackup="true"`. (AAB manifest je protobuf, pa se čita tekstualni spojeni manifest iz `android/build/build/intermediates`.)
8. **Simboli:** službeni zip za 4.7-stable s GitHub izdanja Godota (`Godot_native_debug_symbols.4.7.stable.template_release.android.zip`, tačno ime provjeriti na stranici izdanja) → Play Console → App bundle explorer → verzija → Downloads → Native debug symbols. Vrijedi samo uz službene export šablone (koristimo ih). Korak ide u listu poslije uploada (`release-check.ps1` + [[play-uploads]]). Vlasnik isto za build 20 odmah (uputa u izvještaju).
9. **8 smokeova:** svaki na početku postavi stanje koje mu treba (izolovan prazan save prije učitavanja scene), umjesto da zavisi od toga dokle je igrač stigao. Kriterij: `smoke-all.ps1` (s kopijom vlasnikovog savea) prolazi i za tih 8.
10. **Higijena:** `TODO Alem` → obrisati (ID-evi upisani); `TEST_LOCK_LAST_SEASONS` → `LOCK_UNRELEASED_SEASONS`, `TEST_LOCK_PAID_ID` → `UNRELEASED_SEASON_ID`, svi pozivi.

## Koraci implementacije

1. `export_presets.cfg`: kategorija, backup, exclude AAB.
2. `game_state.gd`: `_write_save_atomic` (rename prvo), `load_player_save` (kandidati), `_quarantine_unreadable_saves`, `save_lost_notice` (save ključ + `consume_save_lost_notice()`).
3. Hub: modal pri prvom prikazu (`meta_hub_controller.gd`).
4. `release-check.ps1`: provjere AAB-a + korak simbola.
5. 8 smokeova; higijena.
6. GUT `test_game_state_save_atomic.gd` (+4 slučaja), novi smoke `save_lost_notice_smoke` (modal se pokaže jednom).

## Save i migracija

- Novi opcioni ključ `save_lost_notice` (bool, default false) — bez `SAVE_VERSION`.
- Stari saveovi: ništa se ne mijenja; samo učitavanje ima više rezervi.
- `corrupt-*` fajlovi ostaju u `user://` (Auto Backup ih nosi; mali su).

## Testovi

- GUT `test_game_state_save_atomic.gd`: (a) živi fali, `.tmp` ispravan → učita `.tmp`; (b) živi i `.tmp` fale, `.bak` ispravan → `.bak`; (c) živi prazan, `.bak` ispravan → `.bak`; (d) sve nečitljivo → `corrupt-*`, `_save_unreadable` false, igra opet snima, `save_lost_notice` true; (e) rename bez brisanja kad cilj postoji (sadržaj tačan, nema `.tmp` poslije).
- Novi `save_lost_notice_smoke`: modal na hubu jednom, poslije OK ključ false i ne pojavi se ponovo.
- `smoke-all.ps1` s kopijom vlasnikovog savea: 8 smokeova prolazi.
- `release-check.ps1` (P13) — nove provjere AAB-a.
- Telefon / emulator (P13): `adb shell bmgr backupnow com.mergemeadow.game` → deinstalacija → instalacija → napredak je tu.

## Rizici

- Učitavanje `.tmp` koji je napola napisan → JSON ne prođe → ide se na `.bak` (sigurno).
- Kapija čita spojeni manifest iz Gradle međufajlova: putanja zavisi od verzije AGP-a → traži se **najnoviji** `AndroidManifest.xml` pod `android/build/build/intermediates` čija putanja sadrži `Release` i koji ima `appCategory=` (Gradle ga ne prepiše kad se ulazi nisu mijenjali — tada je i dalje tačan); ako ga ne nađe, kapija pada s jasnom porukom (ne prolazi tiho).

## Kriterij „gotovo“

GUT + svi smokeovi zeleni (čist save i kopija vlasnikovog savea); preseti 2 / true / exclude; kapija ima nove provjere; uputa za simbole napisana.

## Rezultat

**Urađeno (2026-12-21):**

- `export_presets.cfg`: `app_category=2` i `user_data_backup/allow=true` u sva tri Android preseta; AAB `exclude_filter` += `scripts/dev/*, tools/*` (APK ih zadržava).
- `game_state.gd`:
  - `_write_save_atomic`: prvo `rename(tmp → živi)` bez brisanja; tek ako to ne uspije a živi postoji → brisanje + rename; prethodni se vraća samo ako živog nema.
  - `load_player_save`: kandidati živi → `.tmp` → `.bak` (prazni i nepostojeći se preskaču); spašen `.tmp` / `.bak` se odmah upiše kao živi fajl.
  - `_quarantine_unreadable_saves`: sve nečitljivo → `player_save.corrupt-<unix>[.bak|.tmp].json` (bajtovi sačuvani), `save_lost_notice = true` (i u saveu), igra snima normalno. `_save_unreadable` ostaje samo kad preimenovanje ne uspije.
- Hub (`meta_hub_controller.gd`): modal **„Sorry!“** + tekst iz pitanja 11 + **OK** pri prvom prikazu; OK briše ključ. Vodič (`guide_hub.gd`) čeka dok je modal otvoren.
- `release-check.ps1` korak 5: AAB bez `assets/scripts/dev/` i `assets/tools/`; spojeni release manifest mora imati `appCategory="game"` i `allowBackup="true"`; poslije liste za telefon nova lista **„Poslije uploada (Play Console)“**: simboli + red u [[play-uploads]].
- Novi `scripts/symbols-trim.ps1`: iz Godotovog zipa simbola (~780 MB, sve arhitekture) pravi mali zip samo s `arm64-v8a` i `armeabi-v7a` (Play prima do 800 MB, ali manji je brži za upload). Provjeren na probnom zipu.
- 8 smokeova: Camp smokeovi pozovu `CampSmokeUtil.camp_without_arena_jump()` (uzrok: s vlasnikovim saveom `tutorial.merged = false` → `camp_controller._ready` sam skoči u Arenu); `home_layout` prazni `crystal_stash.grown` (vlasnikov save je imao „Meadow 3 / 13“). `CampSmokeUtil.restore_save` i GUT baza brišu i `.bak` / `.tmp` kad save prije testa nije postojao (inače bi ga novo učitavanje vratilo).
- Higijena: `TODO Alem` obrisan; `LOCK_UNRELEASED_SEASONS` / `UNRELEASED_SEASON_ID`.

**Testovi:**

- GUT 170/170 (čist APPDATA i kopija vlasnikovog savea). `test_game_state_save_atomic.gd` 7 slučajeva (pisanje preko živog, `.tmp`, `.bak`, pokvaren `.tmp` → `.bak`, prazan živi → `.bak`, karantin + ponovno snimanje + ključ).
- Novi `save_lost_notice_smoke` OK: karantin (2 fajla, bajtovi isti), igra snima s ključem, modal na hubu s tačnim tekstom, OK ga gasi i ključ je `false` na disku, drugi hub bez modala, `.tmp` spašava napredak bez poruke.
- `smoke-all -CleanSave` (save / hub / vodič / tutorijal / arena_leftover, 17 testova): 16/17. Pao `season_sync_smoke` („hub pages did not load“ za 40 s) — **isto pada i s HEAD verzijom huba** (provjereno vraćanjem fajlova): stranice Shop / Arena se učitavaju u pozadinskom threadu, a laptop je bio na 100 % CPU (druge sesije). Ponavlja se u P12 s ostalim testovima vremena.
- Kopija vlasnikovog savea, 8 popravljenih smokeova + `save_lost_notice`: prvi krug 7/9 — još dva uzroka u samim testovima: (1) `camp_hold_floor` / `camp_trade_hold` / `camp_boost_reserve`: Trade dugme ponavlja i u svom `_process` s pravim vremenom frejma, pa na preopterećenom laptopu jedan frejm > 0,1 s proda komad viška → novi `CampSmokeUtil.press_hold()` (pritisak + `set_process(false)`, ponavljaju samo ručni tikovi testa); (2) `camp_trade_hold` je čitao skrivenu labelu coina besplatne sezone kad kartica nudi plaćenu (vlasnik ima sve 4 besplatne sezone) → provjera samo kad je labela vidljiva. Poslije toga **9/9** s kopijom vlasnikovog savea i 3/3 popravljena na čistom saveu.
- Nađeno usput (nije P2, ne dira se): GUT na kopiji vlasnikovog savea mijenja tu kopiju — debug prekidač „Test seeds“ (`game_state_debug.gd`, uključen bez `dev_flags.cfg`) doda test-vreću kad je tutorijal otvoren i vreća prazna. Samo debug build; vlasnikov pravi save nije diran (radi se na kopiji).

**Čeka vlasnika — simboli za build 20 (bez novog builda):**

1. Otvori <https://github.com/godotengine/godot/releases/tag/4.7-stable> → *Assets* → skini `Godot_native_debug_symbols.4.7.stable.template_release.android.zip` (~780 MB).
2. U PowerShellu iz foldera projekta: `.\scripts\symbols-trim.ps1 -Zip "$env:USERPROFILE\Downloads\Godot_native_debug_symbols.4.7.stable.template_release.android.zip"` → na kraju piše `SYMBOLS OK` i putanju malog zipa (`game\export\android\native_debug_symbols_4.7_arm.zip`).
3. Play Console → Merge Meadow → *Test and release* → *Latest releases and bundles* (App bundle explorer) → verzija **20** → kartica *Downloads* → *Native debug symbols* → *Upload* → izaberi mali zip.
4. Isto za svaki sljedeći build (21 …) — piše na kraju `release-check.ps1`.

**Commit:** 1cd3aa2 (Build 21 P2: safe saves, Game category, Auto Backup, lean AAB)

## Povezano — [[plan-build-21]] · [[_index|← Produkcija]]
