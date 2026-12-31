---
type: produkcija
status: aktivan
milestone: M8
tags: [sljedeci-build, qa, popravke, testiranje, telefon]
povezano:
  - qa-kriticar
  - integracija
  - review-bug-security
  - greske-katalog
  - optimizacija-memorija-start-paket
ai_sažetak: "Popravke nalaza QA kritičara za sljedeći build (grana claude/qa-fixes, od integracije 2a73a90): Q-01 crni tekst (GlyphCacheTrim ne briše unos iz kog se crta), Q-02 Android Back (ekran → Home → dvostruki Back za izlaz, run pauza), Q-04/Q-13 Ormar, Q-05 pauza na gubitak fokusa, Q-06/07 pauza, Q-09 tabovi Ormara, Q-12 pločica Gift preko ponoći, Q-14 nagib s dva prsta. Q-03 nije diran (review sesija), Q-08/10/11/15 dio ostaje."
---

# Sljedeći build — popravke QA nalaza

> **Grana:** `claude/qa-fixes`, od integracije `2a73a90` (`claude/next-build-integration-88396f`). Nije pushano. Izvor nalaza: [[06-production/sljedeci-build/qa-kriticar|qa-kriticar]] (Q-01 … Q-15). **Q-03 (= N-24) nije diran**: popravlja ga sesija za popravke reviewa.
>
> **Pravila sesije:** Godot samo uz `ok_godot: true` u watchdogu, jedan proces, headless ili van ekrana, `--audio-driver Dummy`. Pravi save nije diran (APPDATA = scratch kopija). Version code / name nisu mijenjani, AAB nije pravljen. Fajlovi Shop / sheet / motion / audio / `meta_hub_controller.gd` sa zabranjene liste nisu dirani. Back u hubu ide preko autoloada (`SceneRouter` → `BackNav`), bez izmjene huba.

## Pregled

| Q-ID | Ozbiljnost | Commit | Test | A/B (stari kod) | Za telefon |
|------|-----------|--------|------|-----------------|------------|
| Q-01 | blokira | `0f9392d` | `glyph_trim_pixel_check` (slika B0 bez precrtavanja, 540 / 720 / 1440 px, 7 ekrana); GUT `test_glyph_cache_trim` (+4) | 540 × 1200: Home **1498 px**, polje **2416 px** razlike (naslov sezone u crnim blokovima); novi kod **0** | Polje sezone ≥ 20 s bez dodira na 720p / 1440p / tabletu: „Play" i naslov ostaju tekst |
| Q-02 | blokira | `a0ffd14` | `back_button_smoke` (pravi `WM_GO_BACK_REQUEST` + `go_back_requested`, 14 mjesta) | stari `project.godot`: proces izađe na prvom Backu (nema „OK") | Back dugme i gest s ivice: svaka stranica, polje, Ormar, Settings, run; dvostruki Back izlazi |
| Q-04 | važno | `67733a6` | `qa_fixes_smoke` Q-04 a–c | stari kod: 7 provjera pada (Ormar ostaje otvoren iza Shopa, Frost se skine, izbor nije obučen) | Looks → Shop tab → kupi / Wear → Home: Frost ostaje |
| Q-13 | sitno | `67733a6` | `qa_fixes_smoke` Q-13 (i izbor poslije povratka u igru) | stari kod: izbor nije ni obučen ni na disku | Ormar → izbor → Home dugme telefona → kill iz recents → izbor ostao |
| Q-05 | važno (vjer.) | `1c5ad4c` | `qa_fixes_smoke` Q-05 (`FOCUS_OUT` u odbrojavanju i u trci; desktop bez pauze) | stari kod: run ide dalje | Zavjesa obavještenja / poziv usred runa → pauza |
| Q-06 | sitno | `2120901` | `qa_fixes_smoke` Q-06 (najveći z u HUD-u ispod popupa) | stari kod: naljepnica bonusa (z 56) iznad scrima (z 0) | Pauza: Pip na traci zatamnjen |
| Q-07 | sitno | `2120901` | `qa_fixes_smoke` Q-07 (bez plijena nema kutije, s plijenom ima) | stari kod: prazna kutija | Pauza odmah na startu |
| Q-09 | sitno | `04ed533` | GUT `test_wardrobe_tabs` (3); `qa_fixes_smoke` Q-09 (pravi tabovi ≥ prirodne širine) | stari kod: najširi tab uži od teksta | Ormar na 16:9 i 20:9: „Meadow" ne dodiruje ivicu |
| Q-12 | sitno | `478bb75` | `qa_fixes_smoke` Q-12 (dan se promijeni, pločica se upali za ≤ 1 s) | stari kod: pločica ostaje ugašena | Gift uzet, igra otvorena na Homeu preko ponoći |
| Q-14 | sitno (vjer.) | `642094a` | GUT `test_arena_seed_lean` (+1) | — (samo vizuelno, dva prsta) | Arena: drži A i B, pusti A — susjedi B ostaju nagnuti |

**Cijeli paket na vrhu grane (`642094a`):**
- **GUT 703 / 703** (75 skripti, 11 244 asserta);
- **`smoke-all.ps1 -CleanSave -Workers 1`: 176 / 176 OK** za 55,9 min (uključujući nove `back_button_smoke` i `qa_fixes_smoke`).

A/B je rađen tako da se stari kod privremeno vrati u radni folder, pa se pokrene isti test (fajlovi su vraćeni i provjereni s `cmp`). Rezultat:
- `back_button_smoke` sa starim `project.godot`: proces izađe na prvom Backu;
- `qa_fixes_smoke` sa starim `main_menu` / `wardrobe_sheet` / `run_controller` / `ui_wardrobe`: **16 provjera pada**;
- `glyph_trim_pixel_check` sa starim `glyph_cache_trim`: RAZLIKA na 2 ekrana.

## Q-01 — crni pravougaonik umjesto teksta (GlyphCacheTrim)

**Uzrok (izmjeren).** Ključ unosa u kešu fonta je `veličina × 64 × oversampling`. Raspored traži veličinu `k` na 1,0 (ključ `k·64`), a crtanje veličinu `n` na oversamplingu ekrana (ključ `n·m`, `m` = oversampling × 64, zaokruženo). Kad je `k·64 = n·m`, crtanje koristi **isti** unos kao raspored. Godot ga u `get_size_cache_list` pokazuje kao unos na 1,0, pa ga je trim brisao, a već snimljene komande crtanja su crtale oslobođene teksture kao pune pravougaonike u boji teksta. Primjer: 540 px → `m` = 32, tekst „Play" od 64 px crta iz unosa rasporeda od 32 px. Proba u izolaciji (64 px + oznaka od 21 px na `m` = 21): tamnih piksela 221 → 759 poslije brisanja, ispravno poslije precrtavanja.

**Popravka (prava, ne isključivanje).** `GlyphCacheTrim.trim_font` ne briše unos `k` kad je `k·64` djeljivo s oversamplingom ekrana `m` (zapamćen, i dolje i gore zaokružen) i kad je `k·64 / m` veličina koju je taj font (ista varijacija) već imao. Sve ostalo se briše kao i prije. Isto pravilo važi za prvo brisanje pri predgrijavanju (loot) i za stres `force`. Na 1,0 je svaki unos i keš za crtanje, pa ni `force` tada ne briše ništa (test ažuriran).

**Test bez precrtavanja (Q-15).** `glyph_trim_pixel_check` sada:
- slika **B0** 3 frejma poslije brisanja, bez `THEME_CHANGED` i `queue_redraw` (ono što igrač vidi);
- ima novi ekran „field" (polje sezone, gdje je QA vidio Play);
- pada na bilo kakvu razliku A2 → B0.

Razlika A2 → B na polju (315–2239 px) dolazi od latica ambijenta koje se pomjere pri prisilnom precrtavanju, pa se za polje ne broji (B0 se broji).

| Širina | Stari kod (B0) | Novi kod (B0) |
|--------|----------------|----------------|
| 540 × 1200 (`m` 32) | Home 1498, polje 2416 → **RAZLIKA** | 0 na 7 ekrana |
| 720 × 1600 (`m` 42/43) | 0 (nema sudara za tekst igre) | 0 na 7 ekrana |
| 1440 × 3200 (`m` 85) | — | 0 na 7 ekrana |

**Memorija (cijena popravke).** `startup_memory_bench`, MM_IDLE=11, po jedan prolaz:

| 540 × 1200 | Static stari | Static novi | Keš 1,0 novi |
|---|---|---|---|
| Home | 117,3 MB | 120,0 MB | 99 unosa, 6 slika = 1,9 MB |
| Run | 101,7 MB | 103,5 MB | isto |
| Arena | 119,2 MB | 120,6 MB | isto |

Na 540 px popravka drži +1,4 do +2,7 MB (ušteda iz #142 je ~30 MB, pa ostaje skoro cijela). Na 720 i 1440 px sudara skoro nema, pa se ne drži ništa vidljivo, a na 1080 px brisanja nema kao ni prije. Isključivanje (`enabled = false`) nije bilo potrebno.

**Katalog:** #420. **Ostaje za telefon:** polje sezone ≥ 20 s bez dodira na telefonu 720p (HD+), 1440p i na tabletu, uključujući igru iz paketa (QA je grešku vidio i u exportu). Pogledati „Play", naslov sezone, Level Path i izbor Endlessa.

## Q-02 — Android Back gasi igru

**Izbor: dvostruki Back s toastom „Press back again to exit" (2 s).** To je uobičajeno u Android igrama i radi bez Java koda. `move_task_to_back` u Godotu 4.7 nema GDScript API (trebao bi JNI / plugin), a ponaša se kao Home dugme, pa igrač ne zna je li izašao. Toast je jasan i ne gasi igru slučajnim gestom s ivice. Na telefonu provjeriti da „vraćanje u igru" poslije izlaza ne gubi save (izlaz ide kroz `get_tree().quit()`, isti put kao do sada).

**Kako radi.**
- `project.godot`: `application/config/quit_on_go_back = false`.
- `BackNav` (dijete `SceneRoutera`, `scripts/autoload/back_nav.gd`) prima Back prvi i zapamti stanje, a odluku donese na kraju frejma, kad su ekrani rekli svoje.
- Ekran koji iskoristi Back javi `SceneRouter.note_back_handled()`: polje sezone, sheet korpe i Boosts (novo: zatvaraju se prije polja), Ormar, detalj cvijeta, Settings, prozor Arene i run.
- Redoslijed:
  1. otvoren ekran ili sheet ga zatvori;
  2. najgornji `PopupModal` se zatvori ako se zatvara tapom van, a prozor koji traži odluku ostaje;
  3. stranica huba ≠ Home → Home;
  4. Home bez ičega otvorenog → toast, drugi Back u 2 s = izlaz; poslije 2 s opet samo toast.
- Run: Back usred trke ili odbrojavanja → pauza; na pauzi → Keep running; dok je otvoren zvuk, Back zatvara samo zvuk.
- Izbor Calm / Brisk (moj #18) je `PopupModal` na polju: Back ga zatvara, a polje ostaje.

**Smoke `back_button_smoke`.** Šalje `NOTIFICATION_WM_GO_BACK_REQUEST` cijelom stablu i `go_back_requested`, na koji reaguje `quit_on_go_back`. Provjerava:
- podešavanje;
- Home: toast, pa izlaz (preko `quit_override`), pa opet toast poslije 2 s;
- Shop, Journal, Camp i Arena → Home;
- polje (zatvori, bez toasta), Daily goals, izbor Endlessa, Boosts i Ormar (zatvori, polje ostaje);
- Settings;
- run: pauza → Keep running → pauza u odbrojavanju.

**A/B:** sa starim `project.godot` (bez `quit_on_go_back=false`) proces izađe već na prvom Backu, smoke ne stigne do reda „OK". U logu padaju obje provjere podešavanja, a onda proces završi bez reda „OK" ili „FAIL".

**Katalog:** #421. **Ostaje za telefon:**
- pravo Back dugme i gest s ivice (Android 13+ predictive back) na Homeu, svakoj stranici, polju, Ormaru, Settingsu, Daily goals i u runu;
- toast je iznad tab bara na visokom telefonu;
- izlaz drugim Backom i ponovni ulaz: save je tu.

## Q-04 i Q-13 — Ormar

- `on_meta_page_left` (Home → druga stranica) zatvara Ormar tiho (bez zvuka i toasta), uz snimanje izbora kao na Close. Isto zatvara sheet korpe i Boosts.
- Zatvaranje primjenjuje samo slotove koje je igrač mijenjao u Ormaru. Ono što je kupljeno ili obučeno negdje drugo ostaje.
- Dok je Ormar otvoren, `GameState.cosmetics_changed` osvježi polazno stanje, `pending` i pregled.
- Q-13: na `APPLICATION_PAUSED` / `WM_CLOSE_REQUEST` izbor se primijeni i odmah snimi na disk, a sheet ostaje otvoren. Snimljeno postaje novo polazno stanje. Bez toga izbor napravljen poslije povratka u igru, ako je isti kao stanje pri otvaranju, ne bi bio primijenjen na Close; smoke je to uhvatio u prvom prolazu.

Smoke `qa_fixes_smoke` provjerava:
- (a) Ormar otvoren → Shop tab → zatvoren; Wear Frost u Shopu → Home → Frost ostaje, i poslije ponovnog otvaranja i zatvaranja;
- (b) izgled obučen izvana dok je Ormar otvoren prati `pending` i zatvaranje ga ne skida;
- (c) izbor u Ormaru, pa odlazak na Camp → izbor obučen;
- Q-13: pauza → obučeno i na disku, Ormar otvoren; poslije resume zatvaranje primjenjuje novi izbor.

**Katalog:** #422.

## Q-05 — run i gubitak fokusa

`run_controller` pauzira na `NOTIFICATION_APPLICATION_FOCUS_OUT` u trci i u odbrojavanju, pod istim uslovima kao `APPLICATION_PAUSED`. Kao i Arena (`arena_auto_merge`), to važi samo na telefonu (`pause_on_focus_out = OS.has_feature("mobile")`), jer prozor van ekrana (smokeovi, dev) nikad nema fokus. Smoke uključi prekidač i šalje notifikaciju; s isključenim (desktop) pauze nema. **Telefon:** zavjesa obavještenja usred runa i u odbrojavanju 3-2-1, poziv kao baner, split screen.

## Q-06 i Q-07 — pauza

- Q-06: `_popup_root.z_index = 64`. Prijedlog iz QA-a (20) nije bio dovoljan: smoke je našao naljepnicu bonusa koja je na ekranu u trenutku pauze (`FlyLayer` 10 + `BonusFx` 45 + 1 = **56**), a iznad scrima su bili i let plijena (50) i `FailFlash` (25), ne samo Pip na traci (≤ 11). Sada su pop-upovi iznad svega u HUD-u. Crveni bljesak pri padu je zato ispod prozora kraja runa, a ne preko njega. Smoke računa stvarni z (zbir uz roditelje) svih vidljivih čvorova HUD-a van popupa: najveći je 56, ispod 64.
- Q-07: bez ičeg skupljenog pauza nema kutiju (nema šta zadržati ni izgubiti); s plijenom je kutija tu.

## Q-09 — tabovi Ormara

`UiWardrobe.tab_fill_widths`: red koji stane se i dalje raširi do 1032, ali svaki tab dobije svoju prirodnu širinu plus jednak dio viška. Ranije su svi bili jednake širine, pa je „Meadow" bio uži od svog teksta.

## Q-12 — pločica Gift preko ponoći

Home ima tajmer od 1 s (`GiftDayTimer`), kao tačka na Home tabu u hubu. Kad je poklon uzet, a dan se promijeni, pločica se osvježi. Hub (`meta_hub_controller.gd`) nije diran.

## Q-14 — nagib sjemena s dva prsta

`ArenaSeedLean.holds(chip)`. Arena gasi nagib samo kad se pusti sjemenka koju nagib prati (zadnja uhvaćena); puštanje druge ga ne gasi.

## Nije urađeno (i zašto)

- **Q-03 (= N-24):** po dogovoru ga radi sesija za popravke reviewa.
- **Q-08 (This week naljepnica, meta dodira i font):** promjena izgleda (veći font ili veća naljepnica) i proširena meta dodira bi preklopila dugme „Choose" iznad i polje ispod. Art naljepnice još stiže (CD). Vidi „Odluke za vlasnika".
- **Q-10 (Daily goals preko ponoći) i Q-11 (Quit se broji kao run):** oba diraju `game_state.gd` (`ensure_daily_goals`, `_daily_goals_note_run`), a njega mijenja sesija za review. Tačan prijedlog:
  - Q-11: `daily_goals.note_run(..., quit: bool)`, pa `if not quit and not bool(_run["run"])` broji RUNS. U `game_state.gd:2235` proslijediti `quit`. Coini i sjeme iz runa se i dalje broje.
  - Q-10: poslije isplate carryja `get_tree().call_group("meta_hub", "refresh_top_bar")`; `daily_goals_panel` na promjenu dana `rebuild()`; carry sabirati (`+=`) i pokazati sjeme.
- **Q-15 (ostatak):** pixel-check je ispravljen (B0, polje, 3 širine). `screen-matrix` i dalje slika polje prije prvog brisanja (10 s), a tablet omjeri izlaze kao 9:16. To je posebna izmjena alata.

## Odluke za vlasnika

1. **Back na Homeu:** dvostruki Back s toastom (urađeno) ili prozor „Exit game?" s dugmadi. Preporuka: ostaviti toast — brži je i uobičajen.
2. **Pauza bez plijena (Q-07):** bez kutije (urađeno) ili siva stavka „Nothing yet". Preporuka: bez kutije.
3. **This week naljepnica (Q-08):** veći font (≥ 30) i veća naljepnica kad stigne art, ili samo nevidljivo proširenje mete na dolje. Preporuka: riješiti s artom (CD paket), ne sada.

## Povezano

- [[06-production/_index|06-production]] · [[06-production/sljedeci-build/qa-kriticar|qa-kriticar]] · [[06-production/sljedeci-build/integracija|integracija sljedećeg builda]] · [[06-production/sljedeci-build/review-bug-security|review-bug-security]]
- [[05-technical/godot/greske-katalog|greske-katalog]] #420 (GlyphCacheTrim i ključ keša) · #421 (Android Back) · #422 (snimak Ormara)
