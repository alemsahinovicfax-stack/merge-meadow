---
type: produkcija
status: aktivan
milestone: M8
tags: [sljedeci-build, qa, testiranje, greske, telefon]
povezano:
  - CHECKPOINT
  - integracija
  - review-bug-security
  - greske-katalog
  - optimizacija-memorija-start-paket
  - fps-optimizacija-b24
ai_sažetak: "Strogi QA sljedećeg builda (integracija 6b9a851, bez redizajna) prije testa na telefonu: matrica ekrana (6 omjera × osnovno / Reduce motion / ljevoruko / low RAM / čist i stari save), probe stvarnim dodirom, čitanje koda i puna smoke petlja. 15 nalaza (2 blokira, 3 važno, 10 sitno); najveći: tekst „Play“ postane crni blok na ekranima koji nisu široki 1080 px (GlyphCacheTrim). Smokeovi 174 / 174 OK, nestabilni 21 / 21 — ne hvataju Q-01 ni Q-02."
---

# Sljedeći build — QA kritičar

> **Šta je testirano:** grana `claude/qa-critic-0aba3f` = integracija `6b9a851` (build 22 + 23 + 24 + optimizacije, bez redizajna Shopa i Journala). Datum: 2026-12-29. Kod nije mijenjan; probe skripte su bile samo u scratch folderu, ne u repou. Pravi save vlasnika nije diran (stari save = kopija u privremenom APPDATA). AAB nije pravljen.
>
> **Nije duplikat:** N-01 … N-22 iz [[06-production/sljedeci-build/review-bug-security|review-bug-security]] i popravke #230–#234 / oblak #2–#13 iz [[06-production/sljedeci-build/integracija|integracije]] su preskočeni. Gdje nalaz dira nešto poznato, to piše u redu.

## Ukratko

- **15 nalaza: 2 blokira, 3 važno, 10 sitno.** Q-05 i Q-14 su „vjerovatno“ (kod je jasan, ali treba telefon / dva prsta); Q-15 je rupa u testovima koja je pustila Q-01.
- **Top 5:**
  1. **Q-01** — na telefonima koji nisu široki 1080 px tekst „Play“ na polju sezone postane crni blok (nova optimizacija memorije, GlyphCacheTrim). Najbrža popravka: isključiti brisanje keša za ovaj build.
  2. **Q-02** — Android Back (i gest „nazad“) **gasi igru** svuda, i usred runa; `quit_on_go_back` nije postavljen. Od ranije, ali nikad provjereno na telefonu.
  3. **Q-03** — kill na loot ekranu gubi **sjeme** iz runa (coini ostaju); s Reviveom i coine.
  4. **Q-04** — Ormar ostaje otvoren preko Shop taba; njegovo zatvaranje **skine izgled koji je igrač upravo kupio** (coini potrošeni).
  5. **Q-05** — run se ne pauzira kad igrač povuče zavjesu obavještenja.
- **Novo u ovom buildu:** Q-01, Q-04 (tok F3 / Shop v2), Q-06, Q-08, Q-09, Q-10, Q-11, Q-12, Q-14. **Od ranije:** Q-02, Q-03, Q-05, Q-07, Q-13.
- **Smoke petlja: 174 / 174 OK** (čist save, jedan worker, 159 min). 7 ranije nestabilnih smokeova je ponovljeno 3 puta: 21 / 21 OK, nijedan pad. Smokeovi ne hvataju Q-01 ni Q-02 (vidi Q-15).

## Kako je testirano

- **Matrica ekrana** (19 ekrana po prolazu: Home, Camp, Arena, Journal, Shop i tabovi, polje sezone, Daily goals, Daily gift, Boosts, korpa, izbor Endlessa, Ormar, Level Path, Settings, run, pauza): 6 omjera (16:9, 19,5:9, 20:9, 21:9, tablet 16:10 i 4:3) × osnovno i Reduce motion; ljevoruko (16:9, 19,5:9, 20:9, 21:9); low RAM D4 (20:9, 21:9); čist save i stari save (kopija vlasnikovog savea iz doba builda 20, `version` 12, bez dodira stanja). Prozor van ekrana, `--audio-driver Dummy`, jedan Godot, watchdog provjeren prije svakog pokretanja.
  - Tablet omjeri na kompjuteru izlaze kao 9:16 sa trakama: `GameState._apply_tall_screen` drži KEEP za sve šire od 16:9. To je dizajn, ne bug, ali znači da ni `screen-matrix.ps1` ni ova matrica ne vide raspored šireg ekrana.
  - Automatska provjera svih slika na pune tamne pravougaonike (crni blok umjesto teksta) i poređenje osnovno ↔ Reduce motion (razlike samo u runu, gdje su prepreke nasumične).
- **Probe stvarnim dodirom** (`InputEventScreenTouch`): GlyphCacheTrim uključen / isključen (A/B), Ormar → Shop tab → kupovina → Home → Close, Android Back (isti događaj kao na telefonu: `NOTIFICATION_WM_GO_BACK_REQUEST` + `go_back_requested`) na Homeu i u runu, kill na loot ekranu (sa i bez Revivea), ponoć s otvorenim Daily goals i Daily gift.
- **Čitanje koda** (tri odvojena pregleda): run i loot, Home i dnevni sistemi, Arena / Shop / Ormar / J2 / Boosts / kozmetika / Settings. U tabelu su ušli samo nalazi koje sam provjerio u kodu ili probom.
- **Smoke petlja:** svi `scripts/dev/*_smoke.gd`, svaki na praznom `user://` (kao `smoke-all.ps1 -CleanSave -Workers 1`), headless, `--audio-driver Dummy`, isti kriterij prolaza (exit 0 + „… OK“ + bez SCRIPT ERROR / Parse Error), timeout 420 s. Nijedan nije pao, pa su 3 puta ponovljeni oni koje dokumenti builda 23 / 24 vode kao nestabilne.
- **Igra iz paketa (phone-like):** paket exportovan iz ovog stabla (`--export-pack "Android Release APK"`, 17,8 MB, 0 grešaka; bez `sync-svg-src`, bez AAB), RAM ≥ 2,5 GB provjeren. Iz paketa: matrica na 20:9 i 21:9 (stari save) i 16:9, plus `svg_source_smoke`, `touch_scroll_smoke`, `daily_goals_smoke` — sve prolazi, sve slike i skinovi su tu; Q-01 se vidi i u paketu.

## Nalazi

Težina: **blokira** = ne bi trebalo na telefon / public bez popravke; **važno** = igrač gubi nešto ili vidi očito pokvaren ekran; **sitno** = kozmetika, rijetki slučaj ili UX.

| # | Težina | Ekran / tok | Tačni koraci | Šta se desi → šta treba | Slika | Vjerovatni fajl i linija | Prijedlog popravke |
|---|---|---|---|---|---|---|---|
| Q-01 | **blokira** | Home polje sezone, Level Path, izbor Endlessa — dugme **Play** | Telefon koji **nije** širok tačno 1080 px (720p HD+, 1440p, tablet). Otvori polje sezone i sačekaj ≥ 10 s bez dodira. | Tekst „Play“ postane **pun crni pravougaonik** i ostaje takav dok se dugme ne precrta (dodir). A/B: s `GlyphCacheTrim.enabled=false` tekst je ispravan, s uključenim se pokvari tačno u trenutku brisanja keša. U matrici: 21:9, 16:10 i 4:3, osnovno, Reduce motion i ljevoruko; isto i u igri **iz exportovanog paketa** (21:9: Daily gift, Endless izbor, Level Path). → Tekst mora ostati tekst. | `qa-slike/play-crni-trim-ab.png`, `qa-slike/play-crni-21x9-level-path.png`, `qa-slike/play-crni-iz-paketa-21x9.png` | `scripts/visual/glyph_cache_trim.gd:72-78` (`trim_font` briše **sve** keševe, i one iz kojih se upravo crta); `scripts/ui/home_v3_play_button.gd:165-180` (tekst se crta u `_draw` kroz `UiHomeV3.draw_text`, `scripts/visual/ui_home_v3.gd:283-292`) | Za ovaj build: `GlyphCacheTrim.enabled = false` (ušteda je mala, šteta vidljiva). Kasnije: brisati samo keš na 1,0 (ne onaj na oversamplingu ekrana) ili poslije brisanja precrtati sve (`get_tree().root.propagate_call("queue_redraw")`). Stres-test `MM_GLYPH_TRIM=force` ide headless i **ne može** vidjeti crne glifove (vidi Q-15). |
| Q-02 | **blokira** | Android Back — svuda (Home, Ormar, pauza, **usred runa**, loot) | Android, bilo koji ekran. Pritisni Back ili napravi gest „nazad“ s ivice ekrana (lako se desi pri swipeu lijevo-desno u runu). | **Igra se ugasi.** `project.godot` nema `application/config/quit_on_go_back`, Godot podrazumijeva `true`. Proba (isti događaj kao Android): Home s otvorenim Ormarom → proces se ugasi; run u stanju RUNNING → proces se ugasi, „QA ALIVE“ se nikad ne ispiše. Run je izgubljen; na loot ekranu i sjeme (Q-03). Back handleri (Ormar se zatvara, pauza = Keep running, Back zatvara polje) se izvrše, ali igra se ugasi u istom frejmu, pa ih igrač nikad ne vidi. → Back zatvara sheet / modal; usred runa pauzira; samo na korijenu Homea izlazi. | log probe (§ Detalji Q-02) | `game/project.godot` (nema ključa); `scripts/run/run_controller.gd:1044-1051` (Back sluša samo na pauzi); `scripts/autoload/reminders.gd:93-96` računa s izlazom na Homeu | `application/config/quit_on_go_back=false`; Back usred runa / odbrojavanja → `_on_pause_pressed()`; na Homeu bez otvorenog ičega → `get_tree().quit()` (podsjetnici već rade kroz `_exit_tree`). Poznato kao „provjeriti na telefonu“ u `build-23/pregled-koda.md:97`, ali nikad provjereno. Od ranije (i u live buildu 20). |
| Q-03 | **važno** | Kraj runa → loot ekran → Android ubije aplikaciju | Završi run (pad ili cilj) s npr. 6 sjemenki. Na loot ekranu (prije „Collect“) pređi u drugu aplikaciju i ubij igru (ili je Android ubije zbog RAM-a). Pokreni ponovo. | Novčići su sačuvani, **sjeme nestane**: `finish_run` upiše coine i snimi, sjeme čeka u `last_seed_bag` samo u memoriji. Proba: novčanik 1000 → 1010, vreća clover 10 → poslije „kill“ i dalje 10, `last_seed_bag={}`. Uz **Revive**: coini s pada se oduzmu i snime prije nastavka, pa kill u nastavljenom runu ostavi 1000 coina i bez sjemena (igrač izgubi i ono što je već vidio u novčaniku). → Plijen koji je igrač vidio na loot ekranu mora preživjeti kill. | log probe (§ Detalji Q-03) | `scripts/autoload/game_state.gd:2218-2226` (coini odmah), `:2533-2543` `deposit_loot_to_camp` (sjeme tek na Collect), `:2494-2513` Revive clawback + save | Snimiti `last_seed_bag` (i `last_run_coins` / Revive stanje) u save na `finish_run`; pri učitavanju, ako postoji, ubaciti u vreću (ili ponovo pokazati loot). Na low-RAM telefonima (D4) Android češće ubija igru u pozadini, npr. dok traje reklama. Od ranije. |
| Q-04 | **važno** | Ormar (Looks) → bottom tab bar → Shop → nazad na Home | Polje sezone → Looks (Ormar otvoren). Dodirni Shop tab (tab bar nije zaključan ni zatamnjen). U Shopu kupi Frost Pip (ili „Wear“ na kupljenom). Dodirni Home tab. Zatvori Ormar (Close, scrim ili Back). | Ormar je **i dalje otvoren** na Homeu i pokazuje stari izgled: „Classic Pip“ u pregledu i Frost kao nekupljen, iako je Frost upravo kupljen (2 500 coina) i obučen. Zatvaranje Ormara onda primijeni stari snimak: **Frost se skine** (Pip ponovo Classic), coini ostaju potrošeni. Isto s „Wear“ u Shopu i s linkom „Wardrobe“ iz Shopa (tada `open()` izađe rano jer je sheet već otvoren, pa ostaje stari `pending`). → Kupljeno ostaje obučeno; Ormar se zatvori kad igrač ode s Homea. | `qa-slike/ormar-preko-shopa.png` | `scripts/ui/main_menu.gd:334-337` `on_meta_page_left` (zatvara samo Daily goals i Level Path); `scripts/ui/wardrobe_sheet.gd:101-112` (`pending` = snimak pri otvaranju), `:136-142` `close` → `apply_wardrobe(pending)`; `scripts/economy/cosmetics.gd:131-150` | U `on_meta_page_left()` zvati `_close_wardrobe(false)` (i `_close_upgrades_sheet()` / `_close_basket_picker()`, koji isto ostaju otvoreni). Uz to: dok je Ormar otvoren, na `GameState.cosmetics_changed` osvježiti `_saved` i `pending`. Nije duplikat N-18. |
| Q-05 | **važno** (vjerovatno) | Run — zavjesa obavještenja, poziv preko igre, „chat head“ | Usred runa povuci zavjesu obavještenja (ili stigne poziv kao baner). | Run **nastavlja** dok igrač ne gleda (pauzira se samo na `APPLICATION_PAUSED`, a zavjesa šalje samo `FOCUS_OUT`) → Pip udari u prepreku. Arena isti slučaj već rješava. → Run se pauzira i na `FOCUS_OUT`. | — | `scripts/run/run_controller.gd:1044-1051`; uzor `scripts/camp/arena_auto_merge.gd:139-143` | U `_notification` dodati `NOTIFICATION_APPLICATION_FOCUS_OUT` uz `APPLICATION_PAUSED` (isti uslovi `_world_ready` i RUNNING / COUNTDOWN). |
| Q-06 | sitno | Run → Pauza (vjerovatno i drugi modali u `_popup_root`) | Pokreni run, dodirni ⏸. | Mali Pip na traci napretka (lijevo, a u ljevorukom desno) crta se **iznad** zatamnjenja i preko ivice prozora „Paused“, nezatamnjen. Dijelovi `UiPip` riga imaju `z_index` do 11, a scrim i modal su na 0 u istom CanvasLayeru. Na Homeu je Pip ispravno ispod scrima. → Sve ispod modala je zatamnjeno. | `qa-slike/pauza-pip-iznad-zatamnjenja.png` | `scripts/visual/ui_pip.gd:594-602, 668-669` (`_part_z`); `scripts/run/run_progress_rail.gd:351-356`; `scripts/run/run_controller.gd:1057-1069` (`_popup_root`) | `_popup_root.z_index = 20` (iznad najvećeg z riga), ili traku napretka staviti u `CanvasGroup` / zaseban sloj ispod popupa. |
| Q-07 | sitno | Run → Pauza bez ičeg skupljenog | Pokreni run i odmah dodirni ⏸ (0 coina, 0 sjemena). | Ispod „If you quit“ je **prazna žuta kutija**. → Tekst tipa „Nothing yet“ ili bez kutije. | `qa-slike/pauza-pip-iznad-zatamnjenja.png` (isti snimak) | `scripts/run/run_controller.gd:1106-1133` `_fill_pause` | Kad su `chips` prazni, ne dodavati `RewardTray` ili dodati jednu sivu stavku „Nothing yet“. Od ranije (2026-10). |
| Q-08 | sitno | Home polje → naljepnica **This week** ispod „Choose“ | Otvori polje sezone, pogledaj gore desno. | Naljepnica je dugme od 180 × 56 px baze (≈ 20 dp visine) s tekstom 22 px (≈ 8 sp): teško se pročita i pogodi prstom (preporuka ≥ 44–48 dp). → Veća meta dodira i čitljiv tekst. | `qa-slike/this-week-naljepnica-zoom.png` | `scripts/ui/weekly_seed_sticker.gd:11-15` | Nevidljivo proširenje mete na ≥ 132 px baze (ili hit-rect veći od crteža), font ≥ 30. Nije N-17 (to je bedž u Journalu). |
| Q-09 | sitno | Ormar → red tabova (Pip / Meadow / Album / Trail) | Otvori Ormar na 16:9 ili 20:9. | Tekst „Meadow“ **dodiruje desnu ivicu** taba: svi tabovi dobiju istu širinu iako je Meadow najširi. → Razmak kao u ostalim tabovima. | `qa-slike/ormar-tab-meadow.png` | `scripts/visual/ui_wardrobe.gd:205-214` (`tabs_fill`), `scripts/ui/wardrobe_sheet.gd:403-428` | Kad se puni red, dijeliti višak proporcionalno prirodnoj širini (ili min. širina = prirodna + padding). |
| Q-10 | sitno | Daily goals preko ponoći | Ispuni jedan cilj, ne pokupi ga, ostavi modal Daily goals otvoren preko ponoći (ili dođi na Home poslije ponoći s nepokupljenim ciljem). | Poslije ponoći: nagrada se sama isplati (+20, ispravno, jednom), ali modal i dalje pokazuje **Claim**; dodir daje +0 bez poruke. Brojač coina gore ostane na starom broju (carry ide kroz `_add_coins` bez `refresh_top_bar`). „Added from yesterday“ pokazuje samo coine (sjeme iz bonusa ne) i samo zadnji propušteni dan. → Modal se osvježi na novi dan, gornja traka pokaže novi iznos. | `qa-slike/ponoc-dnevni-ciljevi.png` | `scripts/autoload/game_state.gd:2802-2821` `ensure_daily_goals`; `scripts/ui/daily_goals_panel.gd:150-163`; `game_state.gd:1883-1887` `_add_coins` | Poslije isplate carryja zvati `call_group("meta_hub","refresh_top_bar")`; panel na roll dana uraditi `rebuild()`; carry sabirati (`+=`) i pokazati i sjeme. |
| Q-11 | sitno | Pauza → Quit to Camp i cilj „Play 3 runs“ | Pokreni run, odmah ⏸ → Quit to Camp. Ponovi 3 puta. | Svaki izlazak u prvoj sekundi se broji kao odigran run → +20 coina za ~10 s. → Izlazak (ili run kraći od par sekundi) se ne broji. | — | `scripts/autoload/game_state.gd:2234-2236` (`quit` se ne prosljeđuje), `scripts/economy/daily_goals.gd:177-181` | Proslijediti `quit` u `_daily_goals_note_run` i ne brojati `RUNS` kad je `quit` (kao `_note_fail_streak` na `:2241`). |
| Q-12 | sitno | Home ostaje otvoren preko ponoći → pločica Gift | Pokupi današnji poklon, ostavi igru otvorenu na Homeu preko ponoći. | Tačka na Home tabu se upali, a **pločica Gift na polju ne** (osvježava se samo na `APPLICATION_RESUMED`). → I pločica se upali. | — | `scripts/ui/main_menu.gd:974-979` (pločica samo na resume); tačka: `scripts/meta/meta_hub_controller.gd:124-127` (svake 1 s) | Isti tajmer od 1 s koji pali tačku na tabu neka zove i `_refresh_chest_card()` kad se dan promijeni. Povezano s #231. |
| Q-13 | sitno | Ormar otvoren → app u pozadinu → kill | Ormar → izaberi Frost → Home dugme telefona → ubij igru iz recents. | Izbor se izgubi (primjenjuje se samo na zatvaranje). F3 obećava snimanje „na zatvaranje ili izlaz“. → Što je igrač vidio na Pipu, ostaje. | — | `scripts/ui/wardrobe_sheet.gd:237-241` (`_notification` bez `APPLICATION_PAUSED`) | Na `NOTIFICATION_APPLICATION_PAUSED` / `WM_CLOSE_REQUEST`: `GameState.apply_wardrobe(pending)` + odmah save, sheet ostaje otvoren. Od ranije. |
| Q-14 | sitno (vjerovatno, multi-touch) | Arena → nagib sjemena (C7) s dva prsta | Drži sjeme A jednim prstom, sjeme B drugim, pusti A. | Svi nagnuti susjedi se isprave iako je B još u prstu (`end()` se zove na svako puštanje). Samo vizuelno. | — | `scripts/camp/merge_arena_controller.gd:784-786`, `:1775` | U `_on_chip_released` zvati `_seed_lean.end()` samo kad je pušteno baš sjeme koje nagib prati. |
| Q-15 | sitno (testovi) | Testovi koji bi trebali uhvatiti Q-01 | — | `glyph_trim_pixel_check.gd` („pikseli 18/18 isti“) poslije brisanja pozove `THEME_CHANGED` i `queue_redraw` na **sve** čvorove pa tek onda slika — igra to ne radi, pa provjera nikad ne vidi tekst koji ostane nacrtan iz obrisanog keša. `MM_GLYPH_TRIM=force` smokeovi idu headless (nema crtanja, pa ni crnih glifova). `screen-matrix.ps1` slika polje prije prvog brisanja (10 s), pa Q-01 vidi samo slučajno. Tablet omjeri na kompjuteru izlaze kao 9:16 (KEEP), pa matrica nikad ne vidi širi raspored. | — | `scripts/dev/glyph_trim_pixel_check.gd:124-128`, `scripts/dev/screen_matrix_capture.gd`, `scripts/screen-matrix.ps1`, `scripts/visual/glyph_cache_trim.gd:26-28, 40` | U pixel-checku dodati sliku B0 poslije brisanja **bez** `THEME_CHANGED` / `queue_redraw` (to je ono što igrač vidi). Plus jedna slika poslije `GlyphCacheTrim.trim_if_needed()` u prozoru (ne headless) na 720 × 1600, s provjerom na pune tamne pravougaonike (kao `qa/blackblock.py` u ovoj sesiji). |

### Detalji i dokazi za vrh liste

**Q-01 — A/B (prozor 675 × 900 → sadržaj 506 × 900, oversampling 0,469):**

```
trim ON : QA trim removed entries: 87   → slika 2 (odmah poslije brisanja) i 3 (1 s kasnije): „Play“ = crni blok; 4 (poslije queue_redraw): ispravno
trim OFF: (MM_QA_NOTRIM=1, GlyphCacheTrim.enabled=false) → sve četiri slike ispravne
```

Automatska provjera svih slika matrice (pun pravougaonik boje teksta 45/52/54, ≥ 12 × 8 px): blok je samo na mjestu teksta „Play“, na 21:9, 16:10 i 4:3 u osnovnom, Reduce motion i ljevorukom prolazu. Na 16:9 / 19,5:9 / 20:9 slika je nastala prije prvog brisanja (10 s), pa blok nije uhvaćen. Na telefonu širokom tačno 1080 px brisanje ne radi (oversampling 1,0), pa ga vlasnik na svom telefonu možda neće vidjeti — vidi listu za telefon.

**Q-02 — Back (headless, `root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)` + `root.go_back_requested.emit()`, isto što Android šalje):**

```
goback_home: QA quit_on_go_back=true setting=true
             QA wardrobe open before back: true
             (proces završi; „QA ALIVE after back …“ se ne ispiše)
goback_run:  QA quit_on_go_back=true setting=true
             QA run state before back: 0   (RUNNING)
             (proces završi; „QA ALIVE after back in run …“ se ne ispiše)
```

Kod igre nigdje ne zove `quit()`; gasi `SceneTree._main_window_go_back` jer je `quit_on_go_back` uključen.

**Q-03 — kill na loot ekranu (pad: 20 coina, 6 clovera → 50 % = 10 coina, 3 clovera; „kill“ = `NOTIFICATION_APPLICATION_PAUSED` pa izlaz, kao Android):**

```
bez Revivea:  A  wallet=1010 bag clover=10 last_seed_bag={ "clover": 3 }
              B  wallet=1010 bag clover=10 last_seed_bag={ }        ← 3 clovera nestala
s Reviveom:   A  wallet=1010 … → poslije request_revive: wallet=1000
              B  wallet=1000 bag clover=10 last_seed_bag={ }        ← i coini i sjeme
```

**Q-04 — proba (Shop / Home tab pravim `InputEventScreenTouch`; Ormar zatvoren pozivom `WardrobeSheet.close()`, isto što zove Close dugme — `WardrobePressable` sluša miš emuliran iz dodira, a `root.push_input` emulaciju ne pravi; kupovina kroz `cosmetics.buy_with_coins`, isti put kao dugme u Shopu):**

```
QA wardrobe open=true skin= wallet=5000
QA after Shop tab tap: page=0 wardrobe open=true
QA shop buy: Purchased Frost Pip! owns=true skin=pip_frost wallet=2500
QA after Home tab tap: page=2 wardrobe open=true skin=pip_frost   ← Ormar još otvoren, pokazuje Classic Pip
QA closing via WardrobeSheet.close() (what Close tap calls)
QA after Wardrobe Close: wardrobe open=false skin= owns frost=true wallet=2500   ← Frost skinut, 2 500 coina potrošeno
QA RESULT wardrobe_over_shop=BUG final_skin=
```

## Šta je dobro

- **Matrica bez slomljenih ekrana** (osim Q-01 i sitnog u Q-06 – Q-09): na 6 omjera, s Reduce motion, ljevoruko i low RAM nema odsječenog teksta preko ivice ekrana, praznih kartica ni elemenata van ekrana. Reduce motion mijenja samo kretanje: statični ekrani su isti kao osnovni (razlika je samo u runu, gdje su prepreke nasumične).
- **Ljevoruko:** u runu pauza lijevo, napredak desno; u Areni Pip desno; prekidač se ne može promijeniti usred runde (zupčanik i tabovi zaključani).
- **Stari save (doba builda 20, `version` 12)** se učita bez dodira stanja: 2 740 coina, 4 otključane sezone, Amber Canopy aktivna. Taj save ima `tutorial_complete: false`, pa igra traži jedan run („Tap Play to start“, Goals „Unlocks after your first run“, Play s polja ide pravo u run) — po dizajnu, prvi run završi tutorijal. I igra iz exportovanog paketa (20:9 i 21:9 sa starim saveom, 16:9) ima sve slike, Pipa i skinove; `svg_source_smoke`, `touch_scroll_smoke` i `daily_goals_smoke` iz paketa prolaze.
- **Dnevni ciljevi preko ponoći** plaćaju nepokupljeno **tačno jednom** (+20, dodir na stari Claim daje +0, ne duplo); claimovi su idempotentni i snimaju se odmah.
- **Daily gift / streak:** modal s danima 1–7 i nagradom (coini + sjeme) radi na svih 6 omjera.
- **J2 (Free coins) isključen do kraja:** nema reda „Free coins“, nema „×2“ na nagradi Level Patha, `AdManager.placement_open` odbija; nigdje prazna rupa.
- **Plaćeni motivi tema:** samo na plaćenim sezonama, Ember Fen skriven, besplatne bez motiva; tekstura koja fali ne ruši igru.
- **Arena:** Nibbs nikad ne pojede sjeme u prstu; „pair buzz“ jednom po partneru, najviše 4 / s, tih kad je vibracija isključena; nagib (C7) je siguran kad se sjeme spoji ili nestane.
- **Run:** Brisk ciljevi i rekord, let cvijeta na nadogradnji (#17), korpa (#14), zlatni grm / kombo i Second wind rade po čitanju koda.
- **Boosts → Camp kad fali cvijet:** shake, pa prelaz u Camp s oznakom; otkazuje se ako je igrač u međuvremenu zatvorio sheet ili otišao s Homea.
- **Home modali:** Pip na polju je ispravno zatamnjen ispod Daily goals / Gift / Boosts / Endless izbora.
- **Ormar:** `apply_wardrobe` nikad ne obuče nekupljeno ili pogrešan slot; cijene paketa 2 i 3 odgovaraju specifikaciji; Back s otvorenim Ormarom zatvara Ormar, ne polje (kad Back ne gasi igru, vidi Q-02).

## Šta vlasnik treba provjeriti na telefonu

1. **Back (Q-02):** na Homeu, s otvorenim Ormarom, na pauzi i **usred runa** pritisni Back (ili gest „nazad“ s ivice). Gasi li se igra? Ako koristiš gestovnu navigaciju, probaj i swipe s same ivice u runu.
2. **Crni „Play“ (Q-01):** tvoj telefon je možda širok 1080 px, pa ga nećeš vidjeti. Ako možeš, telefon s 720 px (HD+) ili 1440 px, ili emulator 720 × 1600: otvori polje sezone i sačekaj 15 s.
3. **Zavjesa obavještenja usred runa (Q-05):** povuci je i drži 3 s. Pauzira li se run ili Pip udari?
4. **Kill na loot ekranu (Q-03):** završi run, na loot ekranu prebaci se u recents i ugasi igru. Ponovo pokreni: ima li sjemena iz tog runa u vreći?
5. **Ormar preko Shopa (Q-04):** Looks → Shop tab → kupi ili „Wear“ → Home tab → Close. Ostaje li novi izgled?
6. **This week naljepnica (Q-08):** može li se pogoditi palcem iz prve i pročitati bez naočala?
7. **Pauza (Q-06, Q-07):** vidi li se Pip s trake preko zatamnjenja i prazna žuta kutija?
8. **Stari save:** prvo pokretanje novog builda preko live builda 20 (ne čist install) — sve sezone, coini i izgled na mjestu.

## Smoke petlja (`-CleanSave`, jedan worker)

- **Pun prolaz: 174 / 174 OK** za 159 min (2026-12-29), stablo `6b9a851`, jedan Godot u isto vrijeme, uz 3 tuđa Godota druge sesije (watchdog je pauzirao petlju kad je trebalo). Najsporiji: `text_clip_audit_smoke` 111 s, `daily_goals_smoke` 71 s, `reduce_motion_smoke` 69 s, `endless_goals_smoke` 61 s.
- **Nestabilni, 3 ponavljanja** (lista iz `build-23/integracija.md` § 3 i `build-23/K1-ocjena-i-tehnika.md` (d2)):

| Smoke | Pun prolaz | Ponavljanja | Palo |
|-------|-----------|-------------|------|
| `journal_claim_smoke` | OK 23 s | OK 20 / 48 / 32 s | 0 / 3 |
| `muncher_rig_smoke` | OK 12 s | OK 8 / 20 / 9 s | 0 / 3 |
| `season_home_smoke` | OK 28 s | OK 23 / 40 / 28 s | 0 / 3 |
| `boost_missing_to_camp_smoke` | OK 30 s | OK 30 / 40 / 38 s | 0 / 3 |
| `field_harvest_smoke` | OK 31 s | OK 22 / 36 / 33 s | 0 / 3 |
| `fix_tel6_smoke` | OK 30 s | OK 34 / 31 / 30 s | 0 / 3 |
| `level_path_smoke` | OK 28 s | OK 23 / 34 / 32 s | 0 / 3 |

- **Šum u logovima (nije nalaz):** 116 logova ima „resources still in use / ObjectDB instances leaked at exit“ (gašenje skriptom bez prozora). `save_lost_notice_smoke` namjerno kvari JSON („Parse JSON failed“, „unreadable save moved to …corrupt…“). Upozorenja „written by a newer game … read-only“ dolaze iz testa zaštite savea. Nijedna druga greška nije ispisana.
- **Šta smokeovi ne pokrivaju:** sve prolazi, a Q-01 i Q-02 su ipak u buildu. Smokeovi rade headless (bez crtanja teksta), a `glyph_trim_pixel_check.gd` sve precrta prije slike (Q-15). Četiri smokea šalju Back (`daily_goals`, `journal_detail`, `run_pause_sound`, `run_head_contact`), ali samo kao `propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)` ili poziv `_notification` na runu. To zaobiđe `Window.go_back_requested` → `SceneTree._main_window_go_back`, a to je put kojim telefon gasi igru (`quit_on_go_back`). Zato su zeleni, a Q-02 ostaje. Test za Q-02 mora emitovati i `get_root().go_back_requested`.

## Povezano

- [[06-production/_index|06-production]] · [[06-production/sljedeci-build/integracija|integracija sljedećeg builda]] · [[06-production/sljedeci-build/review-bug-security|review N-01 … N-22]]
- [[05-technical/godot/greske-katalog|greske-katalog]] (#140 / #142 / #144 / #195 — GlyphCacheTrim)
- Slike: `docs/06-production/sljedeci-build/qa-slike/`
