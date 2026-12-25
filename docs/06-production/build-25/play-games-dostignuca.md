---
type: produkcija
status: draft
milestone: M8
tags: [produkcija, build-25, build-26, G7, play-games, dostignuca, android, plugin, privatnost]
povezano:
  - dizajn-sljedeci-talas
  - odluke-za-vlasnika
  - scope-i-granice
  - design-pillars
  - notifikacije
  - P15-azuriranje
  - play-console-sutra
  - privacy-policy-draft
ai_sažetak: "G7 (dizajn, bez koda): Play Games Services v2 dostignuća bez ljestvice. Plugin: preporuka naš mali MeadowGames (kao PlayAppUpdate / MeadowNotify), rezerva godot-play-game-services v3.4.0 (MIT, 2026-07-20). Provjerena PGS pravila (najviše 2000 bodova po današnjoj dokumentaciji, 5–200 po dostignuću, koraci 2–10 000, objavljeno se ne briše). 22 dostignuća (665 bodova) s okidačem u kodu (file:line), novim brojačem spajanja i retro otključavanjem iz savea. Data safety + politika, koraci u Play Consoleu za vlasnika, veličina L. Preporuka: brojači u buildu 25, plugin i Play Console u buildu 26."
---

# G7 — Play Games dostignuća (bez ljestvice)

> **2026-12-25, sesija u oblaku, bez koda igre.** Osnova: `origin/master` `6ebfd5f` (build 22); build 23 i 24 sa grana `claude/build23-integration` i `claude/build24-integration` (označeno **(b24)**). Stavka iz [[dizajn-sljedeci-talas]] § 4 G7 („samo dostignuća, ~20, bez ljestvice; treba plugin i Play Console"). U [[odluke-za-vlasnika]] G7 još nema odluke.
> Svaka vanjska tvrdnja ima URL. **(procjena)** znači da nije izmjereno. [[06-production/_index|← Produkcija]]

## 0. Ukratko

- **Šta:** 22 dostignuća na igračevom Play Games profilu. Bez ljestvice (leaderboard je OUT, [[scope-i-granice]] § v1 OUT). Bez cloud savea.
- **Pillar 2:** nijedno ne traži novac, reklamu ni dnevni dolazak. Endless dostignuća broje vrijeme **prije** Revivea (Revive je reklama).
- **Plugin:** preporuka je **naš mali plugin `MeadowGames`** (jedan Java fajl, kao `PlayAppUpdate`). Jedini održavan tuđi je `godot-play-game-services` (MIT, v3.4.0 od 2026-07-20). On je rezerva i uzor.
- **Prijava:** PGS v2 prijavljuje igrača sam, bez dugmeta. Igraču bez Play Games profila Google sam nudi pravljenje profila na startu. Preporuka: to ugasiti (`SUPPRESS_GAME_PROFILE_CREATION`) i nuditi samo na red „Achievements" u Settings.
- **Kod:** dva nova brojača (spajanja u Areni, najduži Endless bez Revivea) i dvije zastavice. Sve ostalo se izračuna iz postojećeg savea, pa postojeći igrači dobiju zasluženo odmah pri prvoj prijavi.
- **Papiri:** Data safety dobija 2 tipa podataka. Politika privatnosti dobija 1 red u tabeli.
- **Veličina:** AAB +1–3 MB **(procjena)**; mjeri `release-check.ps1`.
- **Vlasnik u Play Consoleu:** ~1–2 sata (projekat, OAuth, 3 SHA-1, import 22 dostignuća, testeri, objava).
- **Preporuka:** build 25 = samo brojači i pravila (S). Build 26 = plugin, Play Console, ikone (L).

## 1. Šta igrač vidi

1. Igrač s Play Games profilom otvori igru. Pojavi se Googleov kratki pozdrav (welcome popup, [izvor](https://developer.android.com/games/pgs/platform-authentication)) i sam nestane. Ništa drugo.
2. Kad nešto zasluži, Google pokaže svoj mali popup „Achievement unlocked". Igra to šalje samo u pauzi (kraj runa, hub, kraj runde Arene), **nikad usred runa**.
3. Settings → Gameplay: red **Achievements** · „See them in Google Play Games". Tap otvara Googleov ekran s dostignućima.
4. Igrač bez profila ne vidi ništa dok ne tapne taj red. Tada Google ponudi pravljenje profila.
5. Bez Playa, bez interneta, sideload, desktop, iOS: igra radi isto, reda nema.

## 2. Plugin

### 2.1 Šta postoji (provjereno 2026-12-25)

| | `godot-play-game-services` | `PGSGP` (finepointcgi) | Naš `MeadowGames` |
|---|---|---|---|
| Izvor | [github.com/godot-sdk-integrations/godot-play-game-services](https://github.com/godot-sdk-integrations/godot-play-game-services); stari [Iakobs](https://github.com/Iakobs/godot-play-game-services) URL vodi na isti repo; premješten u Godot Foundation org u oktobru 2024 (README) | [github.com/finepointcgi/PGSGP](https://github.com/finepointcgi/PGSGP), fork od oneseedfruit/PGSGP | `android-plugins/meadow_games/` (novo) |
| Licenca | MIT ([repo](https://github.com/godot-sdk-integrations/godot-play-game-services)) | MIT | naša |
| Godot | README: „Godot 4.3+", badge 4.5; v3.1.0 „supports Godot 4.2 and above" ([releases](https://github.com/godot-sdk-integrations/godot-play-game-services/releases)) | README 4.2.x, badge 3.5.2 (nedosljedno) | 4.7 (isti Gradle / AGP kao naša 3 plugina) |
| Plugin sistem | v2: `EditorExportPlugin` + AAR (`_get_android_libraries`, `_get_android_dependencies`) ([export_plugin.gd](https://raw.githubusercontent.com/godot-sdk-integrations/godot-play-game-services/main/addons/GodotPlayGameServices/export_plugin.gd)) | nejasno | v2, kao `game/addons/play_app_update/export_plugin.gd` |
| PGS biblioteka | `play-services-games-v2:21.0.0` + `gson:2.11.0` (isti fajl) | „Play Games Services-20.0.1" (badge) | samo `play-services-games-v2` |
| Zadnje izdanje | **v3.4.0, 2026-07-20** ([releases.atom](https://github.com/godot-sdk-integrations/godot-play-game-services/releases.atom)) | nema izdanja na stranici | — |
| Zadnji commit | **2026-11-21** „Fix export errors on Godot 4.8 (#130)", nije u izdanju ([commits](https://github.com/godot-sdk-integrations/godot-play-game-services/commits/main)) | datum se ne vidi | — |
| Otvoreni problemi | 11 issues, 8 PR ([issues](https://github.com/godot-sdk-integrations/godot-play-game-services/issues)); među njima #113 prijava uvijek `false`, #125 „Show Achievements not working", #133 | — | — |
| Asset Library | Pretraga pokazuje unos „Google Play Games Services for Godot" (asset 2440, autor Jacob Ibanez Sanchez, MIT). README upućuje na Godot Asset Store i GitHub releases. Stranice nisam otvorio (`godotengine.org` blokiran u ovoj sesiji). | — | — |
| Može | sign-in, achievements (`unlock_achievement`, `increment_achievement`, `set_achievement_steps`, `reveal_achievement`, `show_achievements`, `load_achievements`), leaderboards, players, snapshots, events ([achievements_client.gd](https://raw.githubusercontent.com/godot-sdk-integrations/godot-play-game-services/main/addons/GodotPlayGameServices/scripts/achievements/achievements_client.gd), [scripts/](https://github.com/godot-sdk-integrations/godot-play-game-services/tree/main/addons/GodotPlayGameServices/scripts)) | achievements, leaderboards (v1 stil) | samo ono što G7 treba |

**Zvanični `godot-sdk-integrations` org** ima upravo ovaj plugin (premješten tamo). Drugog PGS plugina u tom orgu nisam našao.
**PGSGP** nije kandidat: fork, nema izdanja, verzija 20.0.1 je iz v1 ere. PGS v1 se gasi u junu 2027 ([deprecation](https://developer.android.com/games/pgs/deprecation)).

### 2.2 Preporuka: naš plugin `MeadowGames`

Zašto naš, a ne tuđi:
- Projekat već ima tri svoja plugina istog oblika: `play_app_update` (master), `play_in_app_review` i `meadow_notify` (b24). Isti `build.ps1`, isti Gradle 8.11.1 / AGP 8.6.1, isti ulaz u kapiju (`scripts/release-check.ps1:181-197`).
- Treba nam 6 metoda. Tuđi plugin nosi i snapshots, leaderboards, events i `gson`.
- Tuđi plugin u manifest stavlja samo `APP_ID`. Mi želimo i `SUPPRESS_GAME_PROFILE_CREATION` (§ 1, Q3). To bi tražilo još jedan naš export plugin pored tuđeg.
- Prelaz na Godot 4.8 je već jednom slomio tuđi export (#130, popravak nije u izdanju). Naš plugin ide kroz istu kapiju kao ostala tri.

Rizici našeg plugina: održavamo ga sami; Googleova API promjena (npr. v1 → v2) je naš posao. Ublažava: API je mali, a v2 je aktuelan.
**Rezerva:** `godot-play-game-services` v3.4.0, ako naš plugin zapne. Tada prvo provjeriti export na 4.7 i #113 / #125. Njegov Kotlin je i uzor za naš (MIT): `PlayGamesSdk.initialize(activity)` se zove iz GDScripta, ne iz `Application.onCreate` ([GodotAndroidPlugin.kt](https://raw.githubusercontent.com/godot-sdk-integrations/godot-play-game-services/main/plugin/src/main/java/com/jacobibanez/plugin/android/godotplaygameservices/GodotAndroidPlugin.kt)).

### 2.3 Skica `MeadowGames` (Java, ~150 linija)

Singleton `Engine.get_singleton("MeadowGames")`. Svaka greška ide kao signal, nikad izuzetak (kao `PlayAppUpdatePlugin.java`).

| GDScript metoda | Java | Signal |
|---|---|---|
| `initialize()` | `PlayGamesSdk.initialize(activity)` | — |
| `is_authenticated()` | `PlayGames.getGamesSignInClient(activity).isAuthenticated()` | `auth_result(ok: bool)` |
| `sign_in()` | `...getGamesSignInClient(activity).signIn()` | `auth_result(ok: bool)` |
| `unlock(id)` | `PlayGames.getAchievementsClient(activity).unlock(id)` | — |
| `set_steps(id, n)` | `...getAchievementsClient(activity).setSteps(id, n)` | — |
| `show_achievements()` | `getAchievementsIntent()` → `activity.startActivityForResult(intent, 9003)` | `ui_result(ok: bool, status: int)` |

API pozivi su iz [Android achievements](https://developer.android.com/games/pgs/android/achievements) i [sign-in](https://developer.android.com/games/pgs/android/android-signin). Manifest AAR-a:

```xml
<meta-data android:name="org.godotengine.plugin.v2.MeadowGames"
           android:value="com.mergemeadow.meadowgames.MeadowGamesPlugin" />
<meta-data android:name="com.google.android.gms.games.APP_ID"
           android:value="@string/game_services_project_id" />
<!-- Q3: bez Googleovog prozora za novi profil na startu -->
<meta-data android:name="com.google.android.gms.games.SUPPRESS_GAME_PROFILE_CREATION"
           android:value="true" />
```

`game_services_project_id` (cifre s Play Console stranice Configuration) ide u `res/values/strings.xml` AAR-a. Nije tajna: isti broj je u manifestu svake PGS igre.

## 3. PGS v2 — provjerena pravila

| Tema | Činjenica | Izvor |
|---|---|---|
| Prijava | Automatska pri pokretanju; nema dugmeta „Sign in"; ako ne uspije, PGS sam pokuša ponovo. | [android-signin](https://developer.android.com/games/pgs/android/android-signin) |
| Bez profila | Po defaultu Google na startu nudi pravljenje profila. `SUPPRESS_GAME_PROFILE_CREATION=true` (traži `play-services-games-v2:21.0.0`+) to gasi; pozivi tada vraćaju `SIGN_IN_REQUIRED`, a profil se pravi na `signIn()`. Google savjetuje ponuditi ga u prirodnom trenutku. | [android-signin](https://developer.android.com/games/pgs/android/android-signin), [platform-authentication](https://developer.android.com/games/pgs/platform-authentication) |
| Manifest | `com.google.android.gms.games.APP_ID` = `@string/game_services_project_id`; Project ID je na stranici Configuration ispod imena igre. | [android-signin](https://developer.android.com/games/pgs/android/android-signin), [setup](https://developer.android.com/games/pgs/console/setup) |
| OAuth / SHA-1 | Android OAuth klijent: paket + SHA-1. Za Play buildove SHA-1 **App signing key certificate** (Test and release > Setup > App signing); samo upload / debug SHA-1 daje `SIGN_IN_REQUIRED` (4) ili `DEVELOPER_ERROR` (10) na buildu s Playa. Poseban klijent za svaki certifikat, isti paket. | [setup](https://developer.android.com/games/pgs/console/setup) |
| Consent screen | Scope-ovi `games` i `games_lite` (bez verifikacije); consent screen se objavljuje prije objave igre. | [setup](https://developer.android.com/games/pgs/console/setup) |
| Testeri | Dok PGS nije objavljen radi samo testerima: Setup and management > Testers (emailovi ili cijela traka, npr. internal). Vlasnik mora dodati sebe. | [setup](https://developer.android.com/games/pgs/console/setup) |
| Objava | Prvo objaviti PGS postavke (Publishing), pa igru; inače igrači van testera dobiju greške. | [setup](https://developer.android.com/games/pgs/console/setup), [integrate-achievements](https://developer.android.com/games/pgs/integrate-achievements) |
| Broj | Najviše **400** dostignuća za cijeli život igre; Google traži bar 10 (Level Up). | [achievements](https://developer.android.com/games/pgs/achievements) |
| Bodovi | Ukupno najviše **2000** (današnja dokumentacija), po dostignuću **5–200**, djeljivo s 5. Stariji tekstovi su pominjali 1000, pa mi držimo ukupno ≤ 1000. | [achievements](https://developer.android.com/games/pgs/achievements), [integrate-achievements](https://developer.android.com/games/pgs/integrate-achievements) |
| Tekst | Ime do 100 znakova, opis do 500; imena jedinstvena. U CSV importu ime i opis **bez zareza**. | [achievements](https://developer.android.com/games/pgs/achievements), [integrate-achievements](https://developer.android.com/games/pgs/integrate-achievements) |
| Incremental | Koraci 2–10 000. PGS sam otključa na zadnjem koraku. | [integrate-achievements](https://developer.android.com/games/pgs/integrate-achievements) |
| Hidden | Google pokaže opšti tekst i ikonu dok nije otključano. Koristiti rijetko. | [achievements](https://developer.android.com/games/pgs/achievements) |
| Ikone | 512 × 512 PNG / JPEG; dajemo samo otključanu, sivu Google pravi sam; u toastu je izrezana u krug; bez teksta u ikoni. | [integrate-achievements](https://developer.android.com/games/pgs/integrate-achievements) |
| Import | Zip: `AchievementsMetadata.csv` (bez zaglavlja: Name, Description, Incremental, Steps, Initial State, Points, List Order), opcioni `AchievementsIconsMappings.csv` + ikone; fajl < 1 MB. | [integrate-achievements](https://developer.android.com/games/pgs/integrate-achievements) |
| Poslije objave | Ne može se obrisati. Tip (standard / incremental) i početno stanje (hidden / revealed) su zaključani. Ostalo se mijenja. | [integrate-achievements](https://developer.android.com/games/pgs/integrate-achievements) |
| Offline | „An achievement can be unlocked offline", sinhronizuje se kad igra dođe na mrežu. | [achievements](https://developer.android.com/games/pgs/achievements) |
| Proba | U testu popup pokazuje 0 XP (normalno). Provjera i u Play Storeu, tab You. | [integrate-achievements](https://developer.android.com/games/pgs/integrate-achievements) |
| Quests | Za Play Quests: bar 4 dostignuća ostvariva u prvom satu igre. | [achievements](https://developer.android.com/games/pgs/achievements) |
| Biblioteka | 21.0.0 (2025-06-23) je izbacila stari Google Sign-In i Drive. | [release-notes](https://developer.android.com/games/docs/release-notes) |

Level Up program ([guidelines](https://developer.android.com/games/guidelines)) traži mnogo više (Game Stats, Sidekick, Rewards, cloud save, PC). G7 sam po sebi nas ne uvodi u Level Up i to nije razlog za G7.

## 4. Dostignuća

### 4.1 Pravila dizajna

1. Svako je dostižno besplatno: bez kupovine, bez reklame, bez plaćenih tema (one su danas za coine, ali se vraćaju kao IAP kad se riješi merchant).
2. Ništa dnevno, sedmično, u nizu ni s rokom. Pauza od mjesec dana ništa ne oduzima.
3. Okidač je uvijek stanje savea, ne trenutak. Zato radi retro i offline.
4. Endless vrijeme se broji **do prvog pada**. `finish_run` se pri padu zove s `revive_used_this_run == false` (`game_state.gd:1955`); Revive je rewarded reklama (`loot_screen.gd:321`, `:335-337`). Level Path se broji kao u igri (Revive je dozvoljena pomoć, Pillar 2 ✅).
5. Auto Merge spajanja se ne broje (kao RET-01, `count_activity = false`, `game_state.gd:3028-3029`).
6. Izgledi se broje samo kupljeni coinima: bez IAP stvari (`cosmetic_catalog.gd:122` `is_iap_item`) i bez Starter Pack skina (`monetization_config.gd:105`).
7. Jedno skriveno (Pip). Prva 4 su za prvi sat (Quests).

### 4.2 Lista (22, ukupno 665 bodova)

Okidač = funkcija gdje ide poziv `PlayGames.poke()` (sync, § 5.2). Linije su master (build 22) osim **(b24)**. „Retro" = kako se iz savea zna pri prvoj prijavi.

| # | id | Ime (EN) | Opis (EN, bez zareza) | Tip | Bod. | Okidač | Novi brojač | Retro |
|---|---|---|---|---|---|---|---|---|
| 1 | `first_run` | First Steps | Finish your first run. | std | 5 | `finish_run` `game_state.gd:1952` | ne | `activity.total_runs ≥ 1` (`activity_log.gd:36`) ili `tutorial_complete` |
| 2 | `first_merge` | Two Make One | Merge two seeds in the Arena. | std | 5 | `try_merge_arena_chips` `game_state.gd:3029` | ne | `tutorial.merged` (`tutorial.gd:32`, `game_state.gd:2071`) |
| 3 | `first_bloom` | First Bloom | Grow your first flower to the top tier. | std | 10 | `record_star3_in_album` `game_state.gd:2863` (`:2871` prvi put) | ne | bilo koji `collection_kept_tiers ≥ 3` |
| 4 | `golden_find` | Golden Find | Pick up a golden bush in a run. | std | 10 | **(b24)** `run_controller.gd:825` puni `last_run_golden`; provjera u `finish_run` (b24 `game_state.gd:2115`) | zastavica | nema (prvi zlatni grm poslije ažuriranja) |
| 5 | `merges_100` | Busy Paws | Make 100 merges in the Arena. | inc 100 | 10 | `game_state.gd:3029-3033` | **da** (`merges`) | od 0 |
| 6 | `season_frost` | Frost Orchard | Unlock the Frost Orchard season. | std | 20 | `unlock_free` `game_state.gd:783` → `seasons.gd:189` | ne | `seasons_domain.unlocked` |
| 7 | `season_lantern` | Lantern Meadow | Unlock the Lantern Meadow season. | std | 30 | isto | ne | isto |
| 8 | `season_amber` | Amber Canopy | Unlock the Amber Canopy season. | std | 40 | isto | ne | isto |
| 9 | `path_end` | End of the Path | Clear all 25 levels of one season. | std | 30 | `level_path_domain.advance` u `finish_run` `game_state.gd:2007` (`COMPLETE` `level_path.gd:21`) | ne | `level_of(s) ≥ 26` (`level_path.gd:104`) |
| 10 | `path_all` | Every Path Walked | Clear all 25 levels in all four free seasons. | inc 4 | 75 | isto | ne | broj besplatnih sezona s `level_of ≥ 26` |
| 11 | `full_page` | Full Page | Grow all six flowers of one season to the top tier. | std | 30 | `game_state.gd:2863` | ne | 6 / 6 vrsta sezone s kept ≥ 3 |
| 12 | `botanist` | Meadow Botanist | Grow 24 different flowers to the top tier. | inc 24 | 100 | `game_state.gd:2863` | ne | broj vrsta s kept ≥ 3 |
| 13 | `wreath` | Meadow Wreath | Grow every spot of one season field. | std | 40 | **(b23)** `is_meadow_complete` (b24 `game_state.gd:2638`), provjera u syncu; claim je `:2649` | ne | `is_meadow_complete(s)` za bilo koju sezonu |
| 14 | `endless_2` | Steady Paws | Last 2 minutes in one Endless run. | std | 15 | `finish_run`, Endless grana `game_state.gd:2000-2004`, samo kad `not revive_used_this_run` | **da** (`endless_clean`, § 4.3) | max `endless_best` (`level_path.gd:149`) ≥ 120 s |
| 15 | `endless_3` | Wind Runner | Last 3 minutes in one Endless run. | std | 30 | isto | **da** (isto) | ≥ 180 s |
| 16 | `endless_5` | Endless Bloom | Last 5 minutes in one Endless run. | std | 75 | isto | **da** (isto) | ≥ 300 s |
| 17 | `merges_1000` | Merge Master | Make 1000 merges in the Arena. | inc 1000 | 40 | `game_state.gd:3029-3033` | **da** | od 0 |
| 18 | `boost_max` | Fully Boosted | Raise any boost to its top level. | std | 30 | `_try_upgrade_track` `game_state.gd:2656` (`:2672`) | ne | bilo koja staza u `season_upgrades` ≥ `UiCamp.UP_LEVELS` (4, `ui_camp.gd:101`) |
| 19 | `mochi` | A New Friend | Welcome Mochi to the meadow. | std | 15 | `poll_mochi_unlock_toast` `game_state.gd:2770` → `companions.gd:84` | ne | `mochi_unlock_seen` |
| 20 | `looks_3` | Dressed Up | Own three looks bought with coins. | inc 3 | 20 | `buy_cosmetic_with_coins` `game_state.gd:3060` → `cosmetics.gd:56` (`:65`) | ne | `cosmetics.owned` bez IAP i Starter Pack stvari |
| 21 | `runs_100` | Hundred Runs | Play 100 runs. | inc 100 | 25 | `_note_activity_run` `game_state.gd:616` → `activity_log.gd:153` | ne | `activity.total_runs` |
| 22 | `pip_flop` | Too Many Pats | Tap Pip on the field until he flops over. | std, **hidden** | 10 | `_tap_pip` `season_field.gd:289` (b24 `:327`) kad je `anim == "tap_flop"` (`data/pip/behaviors.json:104`, 4. tap u 3 s) | zastavica | nema |

Bodovi: 5+5+10+10+10+20+30+40+30+75+30+100+40+15+30+75+40+30+15+20+25+10 = **665**. Ostaje 335 do 1000 (ili 1335 do 2000) za 9. sezonu, festival i sl.

Napomene:
- **Prvi sat (Quests):** #1–#4. #4 traži build 24 (zlatni grm sigurno jednom po levelu). Da li #3 stiže u prvom satu treba potvrditi RET-01 podacima **(procjena: da)**.
- **Tempo** **(procjena)**: prosječan igrač otključa Amber Canopy oko 45. dana ([[odluke-za-vlasnika]] A4, simulacija). Endless 2:00 je oko medijana prosječnog igrača (116 s, `changelog.md:499`); 5:00 je za vješte. Build 23 već daje coine za Endless 1:00–5:00 (b24 `endless_goals.gd:11`), pa je 5:00 poznat cilj.
- **Plaćene teme** nemaju dostignuće (pravilo 1). 24 cvijeta za #12 ima u 4 besplatne sezone.
- **9. sezona** (prijedlog: Rainpetal Hollow kao 5. besplatna, [[sezona-9]]): kad izađe, jedno novo std dostignuće „unlock“. `path_all` ostaje 4 (koraci incremental dostignuća se ne mijenjaju poslije objave, pa novo dostignuće umjesto izmjene).

### 4.3 Novi brojači i zastavice

Jedan novi opcioni ključ savea, bez `SAVE_VERSION` (kao `activity`): `"milestones": {"merges": int, "endless_clean": float, "flags": {"golden_find": true, "pip_flop": true}}`.

| Šta | Gdje | Pažnja |
|---|---|---|
| `merges` +1 | `game_state.gd:3029-3033` (b24 `:3518-3521`), uz `activity.note_merge`, samo kad je `ok` i `count_activity` | **Ne** stavljati pod `_activity_timer != null` (u headlessu je `null`, testovi ga ne bi vidjeli). |
| `endless_clean` = max(staro, `elapsed`) | `finish_run`, Endless grana (`game_state.gd:2000-2004`; b24 `:2146`), samo kad `not revive_used_this_run` | Postojeći `record_endless` (`game_state.gd:2004`) upisuje i vrijeme poslije Revivea, jer `elapsed` teče dalje. Zato pravila iz savea ne mogu znati vrijeme do prvog pada bez ovog polja. Retro za stare igrače i dalje čita `endless_best` (§ 5.3). |
| `flags.golden_find` | b24 `finish_run` kad `last_run_golden > 0` | zastavica, ne brojač |
| `flags.pip_flop` | `season_field.gd:289` (b24 `:327`) | UI zove `GameState.note_milestone("pip_flop")` |

Ostalo već postoji u saveu (§ 4.2 kolona Retro). Ukupni broj coina i berbi ne treba za ovu listu.

### 4.4 `AchievementsMetadata.csv` za import

Bez zaglavlja, bez zareza u imenu i opisu (§ 3). Kolone: Name, Description, Incremental, Steps, Initial State, Points, List Order.

```
First Steps,Finish your first run.,False,,Revealed,5,1
Two Make One,Merge two seeds in the Arena.,False,,Revealed,5,2
First Bloom,Grow your first flower to the top tier.,False,,Revealed,10,3
Golden Find,Pick up a golden bush in a run.,False,,Revealed,10,4
Busy Paws,Make 100 merges in the Arena.,True,100,Revealed,10,5
Frost Orchard,Unlock the Frost Orchard season.,False,,Revealed,20,6
Lantern Meadow,Unlock the Lantern Meadow season.,False,,Revealed,30,7
Amber Canopy,Unlock the Amber Canopy season.,False,,Revealed,40,8
End of the Path,Clear all 25 levels of one season.,False,,Revealed,30,9
Every Path Walked,Clear all 25 levels in all four free seasons.,True,4,Revealed,75,10
Full Page,Grow all six flowers of one season to the top tier.,False,,Revealed,30,11
Meadow Botanist,Grow 24 different flowers to the top tier.,True,24,Revealed,100,12
Meadow Wreath,Grow every spot of one season field.,False,,Revealed,40,13
Steady Paws,Last 2 minutes in one Endless run.,False,,Revealed,15,14
Wind Runner,Last 3 minutes in one Endless run.,False,,Revealed,30,15
Endless Bloom,Last 5 minutes in one Endless run.,False,,Revealed,75,16
Merge Master,Make 1000 merges in the Arena.,True,1000,Revealed,40,17
Fully Boosted,Raise any boost to its top level.,False,,Revealed,30,18
A New Friend,Welcome Mochi to the meadow.,False,,Revealed,15,19
Dressed Up,Own three looks bought with coins.,True,3,Revealed,20,20
Hundred Runs,Play 100 runs.,True,100,Revealed,25,21
Too Many Pats,Tap Pip on the field until he flops over.,False,,Hidden,10,22
```

Ikone: 22 × 512 PNG, šareno (siva verzija mora biti drugačija), bez teksta, sigurno u krugu. Stil kao pečati u Journalu. Brief za Claude Design kad vlasnik odobri listu.

## 5. Kako se spaja s igrom

### 5.1 Fajlovi

| Dio | Fajl | Šta |
|---|---|---|
| Android plugin | `android-plugins/meadow_games/` (novo, kopija oblika `play_app_update`) | `MeadowGamesPlugin.java`, `build.gradle` (`compileOnly play-services-games-v2`), `AndroidManifest.xml` (§ 2.3), `res/values/strings.xml` (Project ID), `build.ps1` |
| Export | `game/addons/meadow_games/` (novo) | `plugin.cfg`, `export_plugin.gd` (AAR + `com.google.android.gms:play-services-games-v2:<verzija>`), `bin/MeadowGames-{release,debug}.aar`; upis u `project.godot` → `editor_plugins` |
| ID-evi | `game/data/play_games/achievements.json` (novo) | `[{id, play_id, type, steps, hidden}]`. Play ID-eve (string koji generiše Play Console) daje vlasnik. Nisu tajni. Kapija već traži svaki `data/**/*.json` u AAB-u (`release-check.ps1:155-157`). |
| Pravila | `game/scripts/economy/achievement_rules.gd` (novo, preload bez `class_name`, kao b24 `endless_goals.gd`) | čista funkcija `progress(gs) -> {id: koraci}` iz savea; ista za retro i za živo |
| Brojači | `game/scripts/autoload/game_state.gd` | ključ `milestones` (§ 4.3), `note_milestone(name)`, signal `milestones_changed` |
| Most | `game/scripts/autoload/play_games.gd` (autoload `PlayGames`, novo, poslije `AppUpdate`, `project.godot:37`) | bez singletona ne radi ništa; prijava; sync; `show_ui()`; zadnje poslato u `user://play_games.cfg` (kao `in_app_review.cfg`, ne u saveu napretka) |
| Settings | `game/scripts/ui/settings_screen.gd` | red u `_build_gameplay` (`:579`) preko `_link_row` (`:746`), samo s pluginom; tekstovi u `ui_settings.gd` |
| Pip | `game/scripts/ui/season_field.gd:289` (b24 `:327`) | `pip_flop` zastavica |

`game_state.gd` dobija samo brojač, zastavice i signal. Pravila su van njega (plan refaktora).

### 5.2 Tok

1. `_ready`: ima singleton → `initialize()` → `is_authenticated()`.
2. `auth_result(true)` → **sync**: `AchievementRules.progress()`; standard koji je ispunjen a nije poslan → `unlock`; incremental → `set_steps(min(koraci, max))` ako je veće od poslanog. Zapiše poslano.
3. Poslije toga sync ide na `poke()`, sa zadrškom 2 s, samo u pauzi: kraj runa (`finish_run`), kraj runde Arene, otključavanje sezone, kupovina izgleda, berba / Pip na polju. Nikad usred runa.
4. `auth_result(false)` → ništa. Napredak se i dalje čuva u saveu. Prvi sljedeći uspjeh pošalje sve odjednom.
5. Red **Achievements**: prijavljen → `show_achievements()`; nije → `sign_in()` → uspjeh → sync → `show_achievements()`.
6. Greška ili nema mreže: tiho. Nema našeg prozora ni toasta (Google pokaže svoj popup za otključano).

Nema posebnog reda čekanja: istina je save, a `unlock` / `set_steps` su idempotentni („at least", [achievements_client.gd](https://raw.githubusercontent.com/godot-sdk-integrations/godot-play-game-services/main/addons/GodotPlayGameServices/scripts/achievements/achievements_client.gd)). Šalje se samo razlika (kvota, [quality](https://developer.android.com/games/pgs/android/achievements)).

### 5.3 Retro otključavanje

Pri prvoj prijavi poslije ažuriranja sync pošalje sve iz § 4.2 kolone Retro. Igrač koji je otključao Amber prije G7 dobije #6–#8 odjednom (tri popupa). **Ne** dobija: #4, #22 (zastavice od ažuriranja) i spajanja prije ažuriranja (#5, #17 kreću od 0; Q10). Endless retro čita sačuvani rekord, koji može uključiti vrijeme poslije Revivea (stari save to ne razlikuje); prihvatljivo.

### 5.4 Settings red

- Naslov **Achievements**, podnaslov **See them in Google Play Games**, ikona `icon_external` (vodi van igre).
- Mjesto: sekcija Gameplay, ispod „Tap to move". Bez plugina reda nema (kao Reminders, [[notifikacije]]).
- Journal dugme (pehar u zaglavlju) je Q4; preporuka: ne u prvom koraku.

### 5.5 Analitika

Jedan Aptabase događaj `pgs` `{a: 0|1}` (prijavljen ili ne) jednom po instalaciji i kad se promijeni. Bez ID-a. Govori koliki dio igrača uopšte vidi dostignuća. Data safety se zbog toga ne mijenja (App interactions je već prijavljen, [[play-console-sutra]] § 4).

### 5.6 Testovi i kapija

- GUT `test_achievement_rules`: svako pravilo iz fixture savea (nov igrač, Amber, 25 levela, Endless s / bez Revivea, IAP izgled se ne broji, Auto Merge se ne broji).
- GUT `test_play_games` (lažni backend, kao `test_app_update`): bez plugina ništa; `auth false` → nijedan poziv; `auth true` → retro šalje razliku jednom; drugi sync ništa; `set_steps` nikad ne ide nazad; zastavice prežive restart.
- Smoke `play_games_smoke`: red se vidi samo s pluginom; pravi dodir (`InputEventScreenTouch`) → `sign_in` / `show_achievements`; tekst stane na 1080×1920, 1080×2400, 1440×1920; `text_clip_audit_smoke`.
- `release-check.ps1` korak 5 (`:181-197`): u dexu `Lcom/mergemeadow/meadowgames/MeadowGamesPlugin;` i `Lcom/google/android/gms/games/PlayGames;`; u manifestu `org.godotengine.plugin.v2.MeadowGames`, `com.google.android.gms.games.APP_ID` i (Q3) `SUPPRESS_GAME_PROFILE_CREATION`.
- Telefon: samo preko internog testa (build potpisan Play ključem). Sideload APK traži upload ili debug SHA-1 credential (§ 8 korak 5).

## 6. Data safety, politika, IARC

Google kaže: odluka je developerova ([data-collection](https://developer.android.com/games/pgs/data-collection)). PGS SDK sam skuplja gamer identity, analytics i diagnostics; zavisno od upotrebe i otključana dostignuća. Prenos je HTTPS. Igrač briše podatke na svom [Play Games profilu](https://play.google.com/games/profile).

**Prijedlog za Play Console → App content → Data safety** (provjeriti u formi; dopuna [[play-console-sutra]] § 4):

| Tip | Collected | Shared | Svrha | Optional |
|---|---|---|---|---|
| App activity → **Other actions** (otključana dostignuća, koraci) | Yes | No | App functionality | Yes (samo s Play Games profilom) |
| Personal info → **User IDs** (Play Games player ID) | Yes | No | App functionality | Yes |
| App info and performance → Diagnostics | već prijavljeno | — | dodati svrhu App functionality ako forma traži | — |

„Encrypted in transit" ostaje Yes. „Deletion" ostaje Yes (+ Play Games profil).

**Politika privatnosti** (`privacy/index.html`, izvor [[privacy-policy-draft]]): novi red u tabeli § 2 (poslije Aptabase reda, linije 145–149):

```html
<tr>
  <td>Play Games achievements, only if you use Google Play Games: which achievements you unlocked, your progress toward them and your Play Games player ID</td>
  <td>Google Play Games Services</td>
  <td>To show your achievements on your Play Games profile. You can see or delete this data in your Play Games profile.</td>
</tr>
```

§ 5 „No account … is needed to play" ostaje tačno (Play Games je opcija). Datum „Last updated" se mijenja pri objavi. Objaviti **prije** produkcije builda s pluginom.

**IARC:** „Users interact / share content" ostaje No. Vidljivost profila bira igrač kod Googlea (Q8).
**Ciljna publika 13+:** bez promjene. Nova dozvola u manifestu: nijedna očekivana **(provjeriti `aapt2 dump permissions` kao u [[notifikacije]])**.

## 7. Veličina AAB-a

- Danas: AAB **69,5 MB** (build 22, [[P15-azuriranje]]); Play download za novu instalaciju **46,4 MB** (build 20, `play-uploads.md`). `app-update` + naš plugin su dodali ~0,1 MB (69,4 → 69,5).
- Google ne daje broj za `play-services-games-v2`. Stari tekst za Java igre kaže „minimal" uz ProGuard ([support-play-games-services](https://developer.android.com/topic/google-play-instant/getting-started/support-play-games-services)). Mi nemamo R8 (K7 u [[dizajn-sljedeci-talas]]: dex 19 MB).
- **(procjena)** AAB +1–3 MB, download +0,5–1,5 MB: biblioteka nosi klase i resurse (prevodi, popupi), a `play-services-base` / `basement` / `tasks` vjerovatno već dolaze s AdMobom. Tuđi plugin dodaje i `gson` (~0,3 MB).
- Mjeri `release-check.ps1` (linije 196–197 ispisuju MB). Cilj instalacije 80 MB ostaje daleko.

## 8. Koraci u Play Consoleu (vlasnik, sam)

Meniji su iz Googleove dokumentacije ([setup](https://developer.android.com/games/pgs/console/setup), [integrate-achievements](https://developer.android.com/games/pgs/integrate-achievements)). Ako se naziv razlikuje, traži isti tekst na stranici.

1. Play Console → **Merge Meadow** → **Grow users → Play Games Services → Setup and management → Configuration**.
2. Izaberi **No, my game doesn't use Google APIs** (igra nema Firebase; AdMob se ne računa) → ime **Merge Meadow** → **Create**.
3. **Properties → Edit Properties:** opis i kategorija kao na Play listingu; ikona i feature graphic iz `marketing/store/`. Za probu treba samo ime.
4. **Credentials → Configure** (OAuth consent screen) → otvori se Google Cloud: tip External, ime Merge Meadow, email podrške `mergemeadow.support@gmail.com`, scope-ovi `games` i `games_lite` → **objavi** consent screen (In production).
5. **Credentials → Add credential → Android** → ime Merge Meadow → **Create OAuth client** → u Google Cloud: Android, paket `com.mergemeadow.game`, SHA-1:
   - **a (obavezno):** Play Console → **Test and release → Setup → App signing** → „App signing key certificate" → SHA-1;
   - **b:** upload ključ (ista stranica, „Upload key certificate"; ili `keytool -list -v -keystore game/export_credentials/merge_meadow_upload.keystore`) — za lokalni release APK;
   - **c:** debug ključ (`keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore`) — za debug APK na telefonu.

   Za svaki: **Create** → nazad u Play Console → izaberi klijent → **Save changes**. Isti paket svuda.
6. Prepiši **Project ID** (cifre ispod imena igre na Configuration) i pošalji ga agentu.
7. **Setup and management → Achievements → Import achievements → Upload** → zip od agenta (§ 4.4 + ikone) → **Save as draft**. (Ili jedno po jedno: **Create achievement**.)
8. Na istoj stranici prepiši ID svakog dostignuća (string koji generiše Play Console) i pošalji ih agentu → `achievements.json`.
9. **Setup and management → Testers → Add testers** → tvoj Gmail. Tab **Release tracks → Add tracks → Internal testing**. Dostupno za par sati.
10. Build s pluginom na interni test → telefon: „Welcome" pri pokretanju, pa #1–#3. Provjera: Play Store → tab **You** → dostignuća. 0 XP u testu je normalno.
11. Kad je sve dobro: **Achievements → Review and publish** → **Publishing** → popravi šta traži → **Publish**. **Prije** nego što build pustiš u produkciju. Poslije toga dostignuća se ne brišu.
12. **App content → Data safety** (§ 6) i objava nove politike, prije produkcije.
13. Poslije izlaska: **Grow users → Play Games Services → Statistics** pokazuje koliko igrača otključava šta.

## 9. Posao, rizici, preporuka

| Dio | Vel. | Ko |
|---|---|---|
| Brojač `merges`, zastavice, `AchievementRules` + GUT | S | agent |
| Plugin `MeadowGames` + export + kapija | M (~1 dan; isti oblik kao 3 postojeća) | agent |
| Autoload `PlayGames`, Settings red, smoke, Aptabase | M | agent |
| 22 ikone 512 × 512 | M (+ art) | Claude Design |
| Play Console § 8 | S (1–2 h + čekanje testera) | vlasnik |
| Data safety + politika | S | vlasnik (tekst daje agent) |
| Proba na telefonu (interni test) | S–M | vlasnik |
| **Ukupno** | **L** (~5–7 dana agenta + art + vlasnik) | |

| Rizik | Šta radimo |
|---|---|
| Prozor za Play Games profil na startu smeta cozy igraču | `SUPPRESS_GAME_PROFILE_CREATION` (Q3); welcome toast vide samo oni koji već imaju profil |
| Pogrešan SHA-1 → `DEVELOPER_ERROR` (10) / `SIGN_IN_REQUIRED` (4) samo na buildu s Playa | § 8 korak 5a prvo; proba samo preko internog testa |
| PGS nije objavljen kad build izađe → greške za igrače | § 8 korak 11 prije produkcije; red u uputi za upload |
| Dostignuće se ne može obrisati ni promijeniti tip | lista se odobrava prije importa (Q5); rezerva bodova |
| Nadogradnja Godota slomi AAR (tuđem pluginu se desilo na 4.8, #130) | naš plugin u kapiji; `compileOnly godot-lib` kao ostali |
| Plugin / biblioteka zastari | samo 6 poziva; v2 je aktuelan, v1 se gasi 2027 |
| Data safety ne odgovara igri | § 6 prije produkcije |
| Igrač misli da mora Play Games da bi igrao | ništa u igri ne zavisi od PGS-a; red je u Settings, ne na hubu |
| Popup otključavanja preko igre | sync samo u pauzi (§ 5.2) |

**Preporuka:**
- **Build 25:** samo brojač `merges`, zastavice i `AchievementRules` s GUT-om (S). Bez plugina, bez Play Consolea, bez promjene politike. Tako spajanja i Pip već od 25 broje, a kasnije retro bude pošten.
- **Build 26:** plugin, Play Console, ikone, Data safety. Razlog: build 25 već nosi festival (E5, 18. 3. 2027, [[dizajn-build-25]]); G7 traži i vlasnikov posao u Play Consoleu i 22 ikone. 9. sezona je predložena isto za build 26 ([[sezona-9]]), ali je ona uglavnom art i podaci, pa se ne sudara s pluginom.
- Prije koda: red u [[scope-i-granice]] („Play Games dostignuća, bez ljestvice; leaderboard ostaje OUT").

## 10. Pitanja za vlasnika

| # | Pitanje | Preporuka | Ako kažeš drugačije |
|---|---|---|---|
| Q1 | Raditi G7? | Da, u dva koraka: brojači u buildu 25, ostalo u buildu 26. | Sve u 25: +L u buildu s festivalom. Ne raditi: ništa. |
| Q2 | Naš plugin ili `godot-play-game-services`? | Naš `MeadowGames`. | Tuđi: manje Jave, ali gson, više koda u igri, i naš export plugin za SUPPRESS. |
| Q3 | Googleov prozor „napravi Play Games profil" na startu? | Ugasiti; nuditi samo na red Achievements. | Uključen: više igrača dobije dostignuća, ali prvi start ima tuđi prozor. |
| Q4 | Gdje se otvaraju dostignuća? | Settings → Gameplay red. Journal pehar možda kasnije. | Journal: treba mjesto u zaglavlju i CD. |
| Q5 | Lista od 22 i bodovi (665)? | Odobri; posebno Endless 5:00 (teško) i skriveni Pip. | Svaka izmjena je red u CSV-u prije importa; poslije objave tip i hidden ostaju. |
| Q6 | Endless broji samo vrijeme prije Revivea? | Da (Revive je reklama, Pillar 2). | Sa Reviveom: reklama pomaže dostignuću. |
| Q7 | Ko pravi 22 ikone? | Claude Design, jedan paket, stil pečata iz Journala. | Generičke ikone: ružnije, Google traži jedinstvene. |
| Q8 | Data safety i politika po § 6? | Da, prije produkcije builda 26. | Bez toga build s pluginom ne smije u produkciju. |
| Q9 | Prevod dostignuća? | Samo EN (igra je EN). Lokalizacija CSV-om kasnije s K6. | — |
| Q10 | Spajanja za stare igrače kreću od 0? | Da (spajanja brzo rastu, ~100+ dnevno **(procjena)**). | Donja granica iz Albuma: tačnija, ali komplikovana. |
| Q11 | Aptabase događaj `pgs` (prijavljen da / ne)? | Da, bez ID-a. | Bez njega ne znamo koliko igrača vidi dostignuća. |

## 11. Šta nisam mogao provjeriti

- Godot Asset Library i Asset Store stranice (`godotengine.org` ne radi u ovoj sesiji); verziju i datum iz Asset Libraryja znam samo iz rezultata pretrage.
- Da v3.4.0 tuđeg plugina radi s Godot 4.7 (niko to ne navodi; zadnji commit popravlja 4.8 beta).
- Tačnu najnoviju verziju `play-services-games-v2`: 21.0.0 je provjeren; pretraga pominje 22.0.0 (jul 2026) i 22.1.0 (septembar 2026), ali `developers.google.com` i Google Maven su blokirani u ovoj sesiji. Verziju fiksirati pri izradi plugina.
- Veličinu AAR-a (Maven blokiran) → § 7 je procjena.
- Tačan naziv menija za App signing u današnjem Play Consoleu: Googleov PGS doc kaže **Test and release → Setup → App signing**; `support.google.com` nije otvoren.
- Postoji li dugme „Get resources" na stranici Achievements (zato § 8 korak 8 kaže „prepiši ID").
- Kategorije Data safety su moj prijedlog po Googleovoj listi; konačno je u formi.

## Povezano

- [[dizajn-sljedeci-talas]] § 4 G7 · [[odluke-za-vlasnika]]
- [[scope-i-granice]] (leaderboard OUT) · [[design-pillars]] (Pillar 2)
- [[notifikacije]] (MeadowNotify, isti obrazac plugina i privatnosti) · [[P15-azuriranje]] (PlayAppUpdate)
- [[play-console-sutra]] § 4 Data safety · [[privacy-policy-draft]]
- [[dizajn-build-25]] § 4.3 (brojači u buildu 25) · [[sezona-9]]
- [[06-production/_index|← Produkcija]]
