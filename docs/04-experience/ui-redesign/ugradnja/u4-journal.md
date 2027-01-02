---
type: produkcija
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, u4, journal, album, fps, reduce-motion, n-17, review, n-53, n-55, n-56, n-57]
povezano:
  - plan-ugradnje
  - journal
  - fps-budzet-godot
  - pokret-i-zvuk
  - u0b-shared
  - greske-katalog
ai_sažetak: "U4-a · Journal (talas 2 ugradnje redizajna): knjiga s 3 taba (Album, Seasons, Blooms), stranica sezone u komadima, kartica cvijeta, jahači sezona u attach_rail, okret stranice shaderom bez SubViewporta, okviri (osnovni, Pressed Petals, Night Sky), priprema kroz kuke huba i prvo crtanje ispod pokrova, N-17 (traka sezone iznad bedževa), ulazna stranica po spec § 3.2; testovi, FPS A/B prema starom Journalu, unosi za katalog (#360–369) i UZ. U4-c: topli tap na detalj izmjeren (brisanje glyph keša #142 ~2 ms samo izolovano, prikovani unosi probani i nisu ušli); U4-c (2): Album traži T1–T2 stranice unaprijed, detalj ne čeka sliku (T3 pa zamjena), A/B u istom procesu −4,3 ms na tapovima koji su čekali sliku, skrol bez promjene, +4 MB tekstura, katalog #445–447. U4-b: novi detalj cvijeta (heroj, portret, ‹ ›, „Not found yet", Android Back), Collect N jednim saveom (claim_journal_t3_batch), detalj nacrtan ispod pokrova, stranica ispod detalja skrivena u RenderingServeru (#369), obrisan stari red i stari dio ui_journal.gd. Popravke reviewa (claude/fix-u4-review): N-55 hero, portret i uglovi detalja stignu pri prvom otvaranju (čekanje kroz tex()), N-56 vraćeni swipe / Settings / claim ne ponavljaju posjetu (stranica i NEW ostaju), N-57 „Not found yet" se zatvara pri odlasku i ne guta Back, N-53 napušteni zahtjevi stranice se preuzmu; A/B stari kod pada, katalog #448, #449, #455, #456."
---

# U4 · Journal — izvještaj ugradnje (U4-a, U4-b, U4-c, popravke reviewa)

Paket **U4** iz [[04-experience/ui-redesign/plan-ugradnje|plana ugradnje]] (§ 6.7), talas 2. Grana
`claude/redesign-u4-journal`, baza integracija `2bd8bff` (U0b `9b86f71`, U5 `a0e5531`, U0a `2bd8bff`).
Izvor dizajna: `design/ui-redesign/journal/spec.md` (9aff0d4) i [[04-experience/ui-redesign/journal|journal]].

Paket je XL, pa je podijeljen kako § 6.7 predlaže:

- **U4-a (`9e20c3c`):** školjka, Album (knjiga, stranica, kartica, jahači sezona, okret), Seasons,
  Blooms, okviri, kuke huba i pokrov, N-17, b24 popravke #2, #6, #7, #11b, ulazna stranica.
- **U4-b (sekcija *U4-b* niže):** detalj cvijeta (`flower_detail_sheet.gd`, #13, 16 čestica J1 A), claim fx
  (pilula, P15), Collect N s jednim saveom (`game_state.gd`), `journal_collect_smoke`, brisanje
  `collection_journal_row.gd` (+ `.uid`) i prelazak `plant_frame_fit_smoke` na `JournalFlowerCard`.
  U4-a je imao Collect N kroz pojedinačne `claim_journal_t3` (N saveova) i stari detalj preko stranice.

## Urađeno

| Fajl | Šta |
|---|---|
| `game/scripts/ui/collection_journal.gd` + `scenes/ui/collection_journal.tscn` | školjka: zaglavlje (traka-oznaka „Bloom Album", „N / M blooms kept"), segment Album · Seasons · Blooms (`tab_slide`), paneli, okvir iz Ormara, kuke huba, pokrov, detalj, toast „Not found yet" (PopupToast), „See in the Shop" → Shop tab Seasons; član `UiMotion.RM_GROUP` |
| `game/scripts/ui/journal/journal_album.gd` (novo) | knjiga s dvije stranice (trenutna + sljedeća, pravilo 7), swipe u knjizi lista stranice (prag kao `swipe_pager`, O4), okret, skok preko jahača, `prewarm_step` (trenutna, pa sljedeća) |
| `game/scripts/ui/journal/journal_page.gd` (novo) | stranica sezone: pečena scena (U5) + ambijent 12, **traka sezone kao pravi čvor iznad ScrollContainera** (b24 #2, #7), kartica uslova / teme / festivala, mreža 3 × 2, livada, pečat „Complete"; gradnja u komadima |
| `game/scripts/ui/journal/journal_flower_card.gd` (novo) | kartica cvijeta (ploča rijetkosti, cvijet najvišeg tiera, znak rijetkosti, NEW, Week na ploči — ime se nikad ne skraćuje, b24 #6), pilula nagrade, siluete |
| `game/scripts/ui/journal/journal_season_rail.gd` (novo) | jahači sezona kroz `TouchScroller.attach_rail` (U0b), tačke nagrada / NEW, lokot |
| `game/scripts/ui/journal/journal_contents.gd` (novo) | tab Seasons: zbir, „N rewards waiting · Show", najava festivala, grupe Events · Seasons · Theme packs; sličica poglavlja je pečena (176 px po sezoni) |
| `game/scripts/ui/journal/journal_index.gd` (novo) | tab Blooms: filteri All · Rewards · New · Missing, blok po sezoni, **zalijepljeno zaglavlje kao pravi čvor** (tap otvara stranicu, nikad pločicu ispod) |
| `game/scripts/ui/journal/journal_button.gd` (novo) | dugme Journala (gold, peach, mint, ghost), radnja na puštanje (O2) |
| `game/scripts/visual/journal_frame_style.gd` (novo) | okviri: osnovni, Pressed Petals, Night Sky (Golden nije u buildu); okvir bez svog reda (npr. Festival Album, b25) gradi se iz `look.frame` |
| `game/shaders/redesign/journal_page_turn.gdshader` (novo) | sjene okreta (traka ivice, meka sjena, sjena stranice ispod) — list se okreće kao pravi čvor (`scale.x`), **bez SubViewporta** (pravilo 8) |
| `game/scripts/visual/ui_journal.gd` | `book_pages`, `entry_page`, `book_totals`, `chapter_text`, `tagline_text`, konstante `J_*`; zajednički keš slika sesije `tex` / `tex_for_draw` (u pozadini, nikad ne blokira), `res_exists` (keš za `ResourceLoader.exists`, #367), `prefetch_flowers` (cvijeće stranice unaprijed) — katalog #365; `fit_line` (jedan red s „…"); stari dio ostaje do U4-b |
| `game/scripts/dev/redesign_real_journal_bench.gd` (novo) | A/B bench Journala (stranica, slojevi, hub, koraci pripreme, detalj), vidi *FPS* |
| `game/scripts/ui/journal_claim_fx.gd` | `show_label` (pilula na kartici crta svoj tekst) |
| `design/ui-redesign/bake/journal.json` (novo) | manifest pečenja Journala (U5 alat), plus `contents.thumb` (sličica sezone 176 px, pravilo 7) |
| `game/assets/ui/redesign/journal/**` | pečene slike (vidi *FPS* za veličinu) |

### Odluke u ugradnji

- **Ulazna stranica (spec § 3.2).** Redom: aktivna sezona ako ima NEW; prva stranica s NEW; stranica na
  kojoj je igrač bio u ovoj sesiji; prva stranica s nagradom; aktivna sezona. Spec kaže da se u istoj
  sesiji vraća na istu stranicu; ovdje **NEW ima prednost** nad tim, jer je NEW razlog da se Journal
  uopšte otvori (bedž na tabu huba). Bez NEW-a zadnja stranica pobjeđuje pravila 3–4.
- **Seasons se osvježava na mjestu.** Poslije claima se ne gradi 8 redova u frejmu tapa na tab (pravilo 6):
  ako je raspored isti (faza festivala + sid:vrsta svih stranica), redovi samo dobiju nove brojeve.
- **Sličice poglavlja su pečene.** Učitavanje 8 velikih scena sezona za tab Seasons bi prekršilo pravilo 7;
  `contents.thumb` peče 5 slojeva scene u 176 px po sezoni.
- **Priprema:** `data` (slika knjige) → `pages` (knjiga + jahači) → `lists` (Seasons) → `lists_index`
  (Blooms) → `head` → `album` (trenutna, pa sljedeća stranica, po 9 komada) → `contents` (red po komad) →
  `index` (sezona po komad) → `cover` (jedan dio po frejmu ispod pokrova huba: stranica, sljedeća stranica,
  sadržaj, indeks). Dio koji dodir prekine ponovi se u sljedećem koraku. Odlazak s Journala samo vrati
  pripremu na `data` (ništa se ne gradi u frejmu swipea); hub je ponovo naoruža. Ulazak ne gradi knjigu
  ponovo ako je slika ista kao u pripremi (#368).
- **Tekst u jednom redu** (tagline i ime u Seasons) dobije „…" kad ne stane (`UiJournal.fit_line`; 16:9 je
  rezao usred riječi). Ime cvijeta na kartici se nikad ne skraćuje (b24 #6).
- **Festival i 9. sezona** se pojave samo ako postoje podaci (`book_pages` gradi stranicu iz zapisa
  kataloga; stranica `event` koristi `event_asset("journal_header")`, a okvir festivala `from_look`). Build
  25 dodaje podatke, ne kod.

## API za U4-b

- `collection_journal.gd`: `album()`, `contents()`, `index()`, `segment()`, `header()`, `select_tab(id,
  animated, filter)`, `open_season_page(sid)`, `open_flower_detail(id, animated)`, `close_flower_detail()`,
  `card_for(type_id)` (= `row_for`), `on_reduce_motion_changed()`.
- `JournalAlbum`: `open_page(sid, sfx, animated)`, `current_page()`, `spare_page()`, `page_for(sid)`,
  `rail()`, `book()`, `is_turning()`, signali `claim_requested(type_id, card)`, `collect_all_requested(sid)`,
  `details_requested`, `mystery_requested`, `navigate_requested(kind, sid)`, `page_changed(sid)`.
- `JournalPage`: `scroll()`, `bar()`, `cards()`, `card_for(id)`, `block(kind)`, `scene_height()`,
  `is_bar_stuck()`, `scroll_to_card(id)`, `refresh(page)`.
- `JournalFlowerCard`: `get_claim_zone()`, `get_claim_fx()`, `show_claimed()`, `burst_origin()`,
  `badge_rects()`, `plate_rect()`, `plate_color()`, `edge_color()`, `rarity_mark()`, `shown_tier()`.
- U4-b mijenja `_on_claim` / `_on_collect_all` u školjci (jedan save) i `open_flower_detail` (novi detalj).

## Testovi

Svi Godot pozivi kroz kapiju čuvara, jedan proces, headless, `--audio-driver Dummy`; smokeovi kroz
`scripts/smoke-all.ps1 -Workers 1 -CleanSave` (pravi save se ne dira).

- **GUT:** 744 / 744 na konačnom kodu (izolovan APPDATA).
- **Smokeovi U4 i mješoviti § 5.3 (`-CleanSave -Workers 1`):** 39 smokeova u jednom krugu, 38 OK. Jedini
  pad je bio `journal_detail` (novi korak 7b-2: ★3 kartica iz drugog reda se na kratkoj stranici ne može
  skrolati ispod zalijepljene trake). Test sada uzima karticu iz prvog reda i vraća stanje; ponovljen: OK.
  Poslije zadnjih rezova pripreme (stranica u 9 komada, Blooms svoj komad, `res_exists`, „…") ponovo 15
  Journal smokeova na konačnom kodu: **15 / 15 OK**.
  - Journal: `collection_journal`, `journal_book` (novo: tabovi, knjiga, swipe, gumica, skok preko jahača,
    zalijepljena traka, N-17, Collect N, Seasons / Blooms → stranica, priprema, Reduce motion),
    `journal_claim`, `journal_detail`, `journal_new_snapshot`, `journal_run_seed`, `touch_scroll_journal`
    (novo, pravi dodir kroz TouchDrive), `hub_prewarm`, `reduce_motion`, `text_clip_audit`,
    `premium_motif`, `rarity_colors_home`, `rarity_marks`, `weekly_seed`, `plant_frame_fit`;
  - mješoviti: `arena_auto_merge_bughunt`, `arena_auto_merge`, `camp_sell_sections`, `ember_fen`,
    `fix_tel5`, `guide`, `guide_touch`, `home_tab_news`, `hub_chrome_icons`, `hub_chrome`,
    `level_path_swipe`, `low_ram_atlas`, `meta_hub_flow`, `meta_hub`, `new_seed_toast`, `notify_dots`,
    `shop_looks_v2`, `shop_open`, `touch_rail`, `wardrobe`, `coin_offers`, `iap_off`, `fixes_1016`, `audio`.
- **Pravi dodir:** `journal_book_smoke`, `touch_scroll_journal_smoke`, `journal_claim_smoke` i
  `journal_detail_smoke` idu kroz `InputEventScreenTouch` / `ScreenDrag` (TouchDrive), kao na telefonu.
- **Slike (6 omjera, `journal_matrix_capture` kroz `scripts/screen-matrix.ps1 -Offscreen`):** 48 slika,
  6 / 6 OK (16:9, 19,5:9, 20:9, 21:9, tablet 16:10 i 4:3; Album, zalijepljena traka, Seasons, Blooms,
  detalj, okviri Pressed Petals i Night Sky, Reduce motion). Na 16:9 je tagline u Seasons bio rezan usred
  riječi; sada dobije „…" (`UiJournal.fit_line`), slika ponovljena.
- **`redesign-bench.ps1 -Check -Groups journal`** (tuđi `redesign_bench_journal.gd`, radi bez izmjene):
  `REDESIGN BENCH OK`.

Slike (scratchpad sesije, ne idu u repo):

- `C:\Users\Alem\AppData\Local\Temp\claude\s\550932387315\scratchpad\u4\matrix\19.5x9_journal_album.png` — Album, ulazna stranica
- `C:\Users\Alem\AppData\Local\Temp\claude\s\550932387315\scratchpad\u4\matrix\19.5x9_journal_album_stuck.png` — zalijepljena traka sezone (N-17)
- `C:\Users\Alem\AppData\Local\Temp\claude\s\550932387315\scratchpad\u4\matrix2\16x9_journal_seasons.png` — Seasons na 16:9 („…")
- `C:\Users\Alem\AppData\Local\Temp\claude\s\550932387315\scratchpad\u4\matrix\20x9_journal_blooms.png` — Blooms
- `C:\Users\Alem\AppData\Local\Temp\claude\s\550932387315\scratchpad\u4\matrix\tab4x3_journal_night.png` — okvir Night Sky na tabletu

## FPS

Mjereno na HP laptopu (AMD iGPU, `--rendering-driver opengl3`, headless prozor van ekrana, `--audio-driver
Dummy`, izolovan APPDATA) kroz kapiju čuvara. Bench: `game/scripts/dev/redesign_real_journal_bench.gd`
preko `scripts/redesign-bench.ps1 -Script`; stari Journal = `2bd8bff` (kopija u `game/_ab_tmp/`, ne ide u
commit). GPU brojke laptopa jako zavise od opterećenja (drugi Godoti na laptopu, kolona *drugi*), pa se A/B
uvijek mjeri u istom krugu.

**Stranica Albuma (`panel`, stari i novi naizmjenično u istom procesu, medijan 3 ponavljanja, bez Reduce
motion, drugi Godoti 2,3).** Budžet plana § 6.7 za mirnu stranicu: 4,50 ms GPU / 0,16 ms main.

| Slučaj | Stari | Novi |
|---|---|---|
| mirna stranica: GPU / draw / čvorova | 3,47 ms / 118 / 796 | **4,45 ms** / 197 / 415 |
| mirna stranica: main | 0,17 ms | 0,73 ms (bez ambijenta 0,15 ms, vidi *Za UZ*) |
| skrol stranice: GPU | 3,58 ms | 4,33 ms |
| skrol stranice: main prosjek / p99 / max | 3,08 / 8,18 / 24,2 ms | **0,93 / 3,04 / 5,22 ms** |
| okret stranice (svakih 0,9 s): GPU, main p99 / max | — | 4,99 ms, 11,2 / 29 ms |
| skrol Blooms: GPU / main | — | 2,04 / 0,46 ms |

Overdraw (`layers`, GPU mirne stranice kad se jedan sloj sakrije, prije rezova): listovi knjige iza
stranice 2,9 ms, kartice 2,6 ms, pozadina 1,1 ms, scena 0,5 ms. Rezovi: listovi iza stranice samo ivica
(`draw_center = false`) i traka papira, sjena kartice samo donja traka, nebo scene se ne crta ispod pečene
pozadine koja ga pokriva. Pod istim opterećenjem mirna stranica 13,3 → 9,7 ms GPU (krug v2, drugi Godoti
~6), pa 4,45 ms u krugu v3.

**Pravi hub i `perf_suite_bench` (`MM_ONLY=journal`, isti scenarij kao baza koordinatora: stari main 4,7 ms,
p99 19–20 ms).** Novi i stari jedan za drugim, drugi Godoti 5,7 / 7,5:

| Slučaj (main prosjek / p99 / max, frejm p99) | Stari | Novi |
|---|---|---|
| `journal_scroll` | 5,01 / 23,95 / 61,8 ms, frejm p99 34,1 | **1,85 / 4,96** / 66,3 ms, frejm p99 **11,2** |
| `journal_scroll_gold` | 5,18 / 9,88 / 11,05 ms | **1,40 / 3,55 / 4,45 ms** |
| `hub_boot_5s` | 2,57 / 37,67 / 65,8 ms, frejm p99 51,8 | 3,95 / **20,59** / 61,4 ms, frejm p99 43,4 |

Max u `journal_scroll` (66 / 62 ms) je prvi frejm slučaja u oba, ne skrol.

**Ulazak u Journal iz huba (`hub`, priprema ispod pokrova huba, pa swipe na Journal).** r0 = prvi ulazak
poslije pokretanja; r1, r2 = hub ponovo učitan (kao poslije runa):

| Ulazak (main ms) | Stari (drugi Godoti 1,8) | Novi (drugi Godoti 2,0) |
|---|---|---|
| r0 hladno: priprema (u pozadini, ispod pokrova) | 963 ms | 6 670 ms |
| r0: najveći komad pripreme | 23,2 | **14,6** |
| r0: prvi frejm Journala | **1 006** | **60,0** |
| r0: frejmova > 33 ms u 1,2 s | 3 | 1 |
| r1 / r2: priprema | 905 / 909 ms | 473 / 455 ms |
| r1 / r2: najveći komad pripreme | 2,44 / 4,76 | 2,92 / 3,09 |
| r1 / r2: prvi frejm Journala | 6,63 / 11,69 | 6,26 / 13,85 |
| r1 / r2: frejmova > 33 ms | 0 / 0 | 0 / 0 |

Hladni prvi frejm novog Journala u svih 5 krugova s konačnim kodom i ranije (drugi Godoti 1,8–7,0):
24–60 ms; starog 1 006–1 260 ms (3 kruga). Topli ulaz: novi 6,3–13,9 ms, stari 6,6–12,8 ms. Prvo crtanje
svih dijelova ide ispod pokrova huba (`_cover_step`, pravilo 14); ostatak hladnog frejma je vozač
(fps.md pravilo 18), vidi *Za UZ*.

**Komadi pripreme (`build`, svaki `hub_prewarm_step` posebno, toplo = hub učitan drugi put).** Pravilo
plana (12): komad ≤ ~2,5 ms, najviše 4,5 ms; hub skuplji komad plati pauzom.

| Komad | Prije rezova, toplo | Sada, toplo (r1 / r2) | Sada, hladno (r0) |
|---|---|---|---|
| `data` (prije: i knjiga, jahači, Seasons, Blooms) | 7,6–11,3 ms | 2,94 / 2,25 | 5,1 (prije 26) |
| `pages` (knjiga + jahači) | u `data` | 1,41 / 1,18 | 9,1 |
| `lists` + `lists_index` (Seasons, Blooms) | u `data` | 0,18 + 4,25 / 0,15 + 1,70 | 0,17 + 4,3 |
| `head` | — | 0,22 / 0,20 | 25,9 (prije 30) |
| početak stranice (`album/next`, `begin()`) | 8,0–9,7 | 0,32 / 0,29 | 0,28 (prije 20) |
| zahtjevi za slike scene (`album/cur0`) | u `begin()` | 2,65 / 0,37 (prije `res_exists` 4,4–6,5) | 16,2 |
| najveći ostali komad stranice | 5,0–9,8 (livada + raspored) | 4,44 / 1,71 (scena) | 12,1 (scena) |
| zbir Seasons (`contents/summary`) | 5,5 (hladno 61–77) | 0,31 / 0,25 | 43,9 |
| red Seasons (`contents/rows`) | 2,5 | 0,41 / 0,35 | 8,2 |
| sezona Blooms (`index/sec`) | 3,2 | 4,20 / 1,57 | 3,9 |
| **najveći komad** | **9,8–11,3** | **4,44 / 2,25** | **43,9** |
| zbir svih komada | — | 32 / 18 | 161 |

Drugi Godoti 2,0. Date su sve tri vrijednosti, jer je r0 hladan i medijan ga sakrije.
Toplo r2 su svi komadi ≤ 2,3 ms; u r1 tri komada oko 4,3 ms (isti frejmovi, šum laptopa), i dalje ispod
4,5. Hladni komadi (prvo pokretanje) hub plati pauzom (`ceil(ms / 2,5) − 1` frejmova, najviše 30), ispod
pokrova; u pravom hubu je hladni najveći komad 14,6 ms (stari 23,2).

Šta je skinuto iz koraka pripreme (katalog #365, #367): grbovi jahača, sličice Seasons, vijenac i Pip
zbira, ornament livade i ikone festivala sada idu kroz `UiJournal.tex` (u pozadini, keš sesije) umjesto
sinhronog `load()` po instanci (hub se poslije runa učita ponovo, pa se sve to dekodiralo opet: 23–27 ms
samo grbovi, 77 ms hladno / 5,5 ms toplo zbir); cvijeće Blooms i stranice se traži unaprijed
(`UiJournal.prefetch_flowers`, jedna sezona po koraku); podaci su u četiri komada (slika knjige · knjiga i
jahači · Seasons · Blooms); zaglavlje je svoj komad; Seasons gradi jedan red po koraku, Blooms jednu
sezonu; stranica ima 9 komada (zahtjevi za slike scene i za cvijeće su svoji komadi, ne `begin()`; livada i
raspored odvojeno). Ulazni frejm više ne gradi knjigu ponovo kad se
od pripreme ništa nije promijenilo (`_begin_visit`: ista slika knjige i ista ulazna stranica).

## Reduce motion

Sve kroz tokene `UiMotion` (spec § 10):

| Šta | Reduce motion | Provjera |
|---|---|---|
| prelaz taba | samo pretapanje, panel se ne pomjera (`tab_slide` = 0) | `journal_book_smoke` 10 |
| okret stranice | i dalje okret, × 0,55 (286 ms) | `journal_book_smoke` 10 (< 450 ms) |
| centriranje jahača, gumica na kraju knjige | × 0,55 | — |
| pilula nagrade | mirna zlatna ivica + „Tap!", bez petlje i titranja; prekidač djeluje odmah (`RM_GROUP`) | `journal_claim_smoke` 7 |
| claim | jedan novčić ravno, bez prstena; zvuk ostaje | `journal_claim_smoke` 7 |
| čestice scene | stoje (`follow_reduce_motion`) | `reduce_motion_smoke` (Journal, 90 frejmova mirovanja) |
| pop cvijeta, pritisak | bez popa; pritisak isti | — |

Cijena s Reduce motion (panel, isti krug): mirna stranica main 0,11 ms, skrol main 0,28 ms, okret GPU 3,95 ms.

## U4-b — detalj cvijeta, Collect N, čišćenje

Ista grana, poslije U4-a `9e20c3c` i spajanja integracije `b06ba0f` (`claude/next-build-integration-88396f`
na `32884c0`: review popravke N-12–N-28 i #304, QA Q-01–Q-14 s Android Back Q-02, FPS krug 8). Pravilo
koordinatora za `game_state.gd`: review-fixes je bio spojen u integraciju, pa je integracija spojena prije
izmjene, a Collect N je obična funkcija iza `claim_journal_t3`. Konflikt samo u
`journal_detail_smoke.gd`: zadržana U4 verzija (već ima N-22 na novom Journalu).

| Fajl | Šta |
|---|---|
| `game/scripts/ui/flower_detail_sheet.gd` | novi detalj (spec § 6): dijete školjke Journala, hub zaglavlje i donji meni ostaju i rade (b24 #13); vrh „⌄", „Country Bloom · 3 of 6", ručka; heroj sa scenom sezone, sjajem i česticama (16, J1 A), portret u ploči rijetkosti, foto-uglovi okvira, ‹ › kroz otkriveno cvijeće sezone; ime, pilule (rijetkost, sezona, Week), Pipova bilješka, brojke, „gdje se nalazi", T1 / T2 / T3, „Collect N coins"; mali sheet „Not found yet" za „???" (Got it); Android Back zatvara gornji sheet i javi `SceneRouter.note_back_handled()` (Q-02); slike kroz `UiJournal.tex`; priprema ispod pokrova (`prewarm_begin` / `prewarm_end`) |
| `game/scripts/ui/collection_journal.gd` | Collect N jednim saveom (`claim_journal_t3_batch`), let novčića kao berba (hubov ScatterBurst, ≤ 24 u zraku, 90 ms po cvijetu, brojač odbroji kad slete), claim i Collect iz detalja, „Not found yet" i toast; detalj pokriva stranicu kroz RenderingServer (#369); detalj je peti dio pripreme ispod pokrova (`COVER_PARTS`) |
| `game/scripts/autoload/game_state.gd` | `claim_journal_t3_batch(type_ids)`: isto pravilo i iznos kao `claim_journal_t3`, novčići kroz `_add_coins` po cvijetu, **jedan** `save_player_save` (prazno = bez savea) |
| `game/scripts/visual/ui_journal.gd` | obrisan stari dio (lista, prozor, red: 73 simbola, 1022 → 747 redova); ostaje što koriste nova knjiga, detalj, claim fx i bench |
| `game/scripts/ui/collection_journal_row.gd` (+ `.uid`) | obrisan |
| `game/scripts/ui/journal_claim_fx.gd`, `journal/journal_flower_card.gd` | komentari bez starog reda |
| `game/assets/ui/redesign/journal/hero/`, `flower/` (+ `.import`) | pečeno iz istog manifesta (`design/ui-redesign/bake/journal.json`, U4-a): heroj po sezoni (8, 1,4 MB), portret po rijetkosti (3), foto-ugao po okviru (3, 244 KB); `_bake.json` +14 stavki |
| `game/scripts/dev/journal_matrix_capture.gd` | nove slike `detail_t3` i `mystery` |
| `game/scripts/dev/journal_collect_smoke.gd` (novo) | Collect N pravim dodirom: jedan save (`.bak`), `collect_all` jednom, ≤ 24 novčića, brojač bez skoka, drugi tap ne plaća, Reduce motion |
| `game/test/unit/test_journal_t3_batch.gd` (novo) | GUT: svaka nagrada jednom, ponovljen id i cvijet ispod ★3 se ne plate, jedan save (`.bak`), bez nagrade bez pisanja, isto kao pojedinačni claim |
| `game/scripts/dev/journal_detail_smoke.gd` | novi detalj: tekstovi, „Not found yet" (Got it pravim dodirom), ‹ ›, tier, claim iz detalja, pravilo 5 (`is_page_covered`), Android Back |
| `game/scripts/dev/plant_frame_fit_smoke.gd` | prava `JournalFlowerCard` umjesto reda; karta se učita u `_run` (kompajlira HubPressable → SceneRouter autoload, koji -s skripta pri parsiranju ne zna) |
| `game/scripts/dev/redesign_real_journal_bench.gd` | detalj u hubu (`MM_MODE=hub MM_DETAIL=1`), trag otvori / zatvori po frejmu (`MM_DETAIL_TRACE=1`), `MM_GLYPH_TRIM=0` |

### Testovi (U4-b)

Sve na konačnom U4-b kodu (stari red i stari dio `ui_journal.gd` već obrisani), kroz kapiju čuvara, jedan
headless Godot, `--audio-driver Dummy`:

- **GUT:** **802 / 802** (izolovan APPDATA), s novim `test_journal_t3_batch` (3 testa).
- **Smokeovi (`smoke-all.ps1 -CleanSave -Workers 1`):** **41 / 41 OK** u jednom krugu (17,7 min): svih 16
  Journal smokeova iz U4-a, novi `journal_collect`, `back_button` (Q-02) i mješoviti iz § 5.3.
- **#241 (sudar krugova):** U4-a krug iz 02:20 je krenuo u istoj sekundi kad i krug integracije, a stari
  `smoke-all.ps1` je folder zvao samo po sekundi, pa su oba Godota dijelila `appdata_0`. Rezultati iz
  02:20–02:24 zato nisu dokaz. Ovaj krug ih sve ponavlja na skripti s popravkom (`c22bd40`, u grani od
  spajanja `b06ba0f`; `godot-lib.ps1`, `smoke-all.ps1`, `godot-lib-test.ps1` isti kao na `ba65ddf`): OK.
- **Pravi dodir (TouchDrive):** Collect N na traci (`journal_collect`), kartica → detalj, „Got it", T1 i
  ‹ › (`journal_detail`), Android Back (`journal_detail` 2, `back_button`).
- **Reduce motion:** `journal_detail` 10 (sheet i „Not found yet" na mjestu, čestice heroja stoje,
  zatvaranje odmah), `journal_collect` 5, `reduce_motion_smoke`.
- **Usput u testovima:** `journal_collect` čeka da priprema Journala napravi hubov burst (do 15 s);
  `journal_detail` čeka kraj izlaznog tweena (0,2 s) poslije „Got it".

Slike detalja (scratchpad sesije, ne idu u repo):

- `C:\Users\Alem\AppData\Local\Temp\claude\s\550932387315\scratchpad\u4\matrix_u4b\19.5x9_journal_detail.png` — novi detalj (heroj, pilule, T1–T3, bilješka, brojke, „Collect 30 coins")
- `C:\Users\Alem\AppData\Local\Temp\claude\s\550932387315\scratchpad\u4\matrix_u4b\19.5x9_journal_detail_t3.png` — isti detalj skrolovan do dna
- `C:\Users\Alem\AppData\Local\Temp\claude\s\550932387315\scratchpad\u4\matrix_u4b\19.5x9_journal_mystery.png` — „Not found yet" za neotkriven cvijet (Got it)
- `C:\Users\Alem\AppData\Local\Temp\claude\s\550932387315\scratchpad\u4\matrix_u4b\16x9_journal_detail.png` — detalj na 16:9 (dugme nagrade prikovano za dno)

### FPS detalja (stari b24 sheet ↔ novi, isti krug)

**Panel** (`fps_ab.ps1 -Step detail`, stari i novi naizmjenično, 3 ponavljanja, bez / s Reduce motion,
drugi Godoti 2,5):

| Slučaj | Stari | Novi |
|---|---|---|
| poziv `open_flower_detail` | 6,0–16,6 ms | **3,7–9,3 ms** |
| otvoren, miran: GPU | 4,0–6,6 ms | **3,5–4,8 ms** |
| otvoren: draw pozivi / čvorovi | 137 / 821 | **94–96 / 460** |
| otvoren, miran: main (bez RM / s RM) | 0,19–0,24 / 0,08–0,11 ms | 0,54–0,82 / 0,11–0,12 ms (čestice heroja, RM ih zaustavi) |

**Frejm po frejm** (`MM_DETAIL_TRACE=1`, 5 × otvori / zatvori). Prvo mjerenje je pokazalo dvije cijene koje
stari sheet nije imao: **zatvaranje 10–14 ms (prvi put 27–36 ms)** u frejmu poslije, jer je školjka
skrivala stranicu ispod kroz `visible`, a ponovo vidljiv CanvasItem pozove `queue_redraw` cijelom
podstablu; i **prvo otvaranje 30–41 ms**, gdje je `_Body._draw` 15–18 ms (glifovi novih veličina fonta).
Poslije popravki (#369; detalj nacrtan ispod pokrova u pripremi):

| Main ms (panel, bez i s RM) | Stari | Novi |
|---|---|---|
| toplo otvaranje: poziv + prvi frejm | 2,7–3,2 + 1,6–4,1 | **1,7–2,5** + 3,5–4,9 |
| zatvaranje: prvi frejm | 0,1–0,3 | 0,1–0,7 (prije popravke 10–14, prvi put 27–36) |
| prvo otvaranje u procesu, bez huba (nema pokrova) | 13,4–14,6 + 6,7–6,9 | 5,6–6,3 + 19,7–30,5 |

U pravom hubu prvo otvaranje plati priprema ispod pokrova (tabela niže); u panel modu nema huba ni pokrova,
pa tu ostaje cijena prvih glifova.

**Pravi hub: prvi tap na detalj poslije ulaska u Journal** (`fps_ab.ps1 -Step hubdetail`, poziv + main
prvog frejma; drugi Godoti 3,1 / 3,6):

| | Stari | Novi | Novi, bez brisanja glyph keša |
|---|---|---|---|
| r0 (prvi u procesu) | 13,0 ms | **12,5 ms** | 7,1 ms |
| r1 / r2 (hub ponovo učitan) | 3,9 / 3,0 ms | 11,1 / 10,8 ms | 7,1 / 9,6 ms |

Hladni prvi tap je sada kao stari (priprema crta detalj ispod pokrova). Topli tap je i dalje skuplji od
starog (bogatiji sheet: heroj, portret, pilule, bilješka, brojke; poziv 2–3 ms + prvi frejm 4–8 ms), a dio
razlike je brisanje glyph keša huba (`GlyphCacheTrim`, katalog #142), koje izbaci glifove detalja pa se
rasterizuju ponovo — vidi *Za UZ*. Jedan frejm na početku klizanja sheeta (0,3 s). **Ispravka (U4-c niže):**
razlika 11 / 7 ms je većinom bila opterećenje laptopa (drugi Godoti 3,6 naspram 1,1); brisanje keša u punom
tapu nije mjerljivo, a pravi trošak toplog tapa je učitavanje slike novog cvijeta.

### Reduce motion (U4-b)

| Šta | Reduce motion | Provjera |
|---|---|---|
| sheet detalja, „Not found yet" | bez klizanja i pretapanja, odmah na mjestu | `journal_detail_smoke` |
| čestice heroja | stoje (`follow_reduce_motion`) | bench (main 0,11 ms) |
| ‹ › u heroju | korak × 0,55 | — |
| Collect N | jedan novčić po cvijetu, isti novčanik, jedan save | `journal_collect_smoke` 5 |

## U4-c — topli tap na detalj i brisanje glyph keša (#142)

Grana `claude/hub-warm-tap` od `7431850`. Zadatak (koordinator): prijedlog iz *Za UZ* — smije li se brisanje
keša na 1,0 (`GlyphCacheTrim`, #142) suziti ili odgoditi, bez gubitka #142; izmjena koda samo ako dobitak
≥ 2 ms i nije rizična.

### Zašto #142 uopšte briše

Raspored teksta u Godotu uvijek rasterizuje glifove u keš fonta na oversamplingu 1,0, a crta iz keša na
oversamplingu ekrana (širina / 1080). Na telefonu koji nije širok tačno 1080 px keš na 1,0 drži slike koje
se nikad ne crtaju: brisanje (tajmer od 10 s pod `SceneRouter`-om) štedi 29–32 MB static (Home 174 → 145 MB
na 1440 px, 147 → 118 na 720 px). Na 1080 px se ne briše ništa — tamo ovaj trošak ne postoji. Brisanje nije
vezano za prelaz ekrana nego za tajmer, pa „odgoda u frejm poslije prelaska" nema šta pomjeriti: igrač tapne
cvijet kad hoće, a keš je obrisan ako je od zadnjeg rasporeda prošlo do 10 s.

### Mjerenja (laptop, prozor 540 px = oversampling 0,5, brisanje aktivno)

Novi bench način `MM_WARM_TAP=1` (`redesign_real_journal_bench.gd`, hub): poslije ulaska u Journal N tapova
na detalj, svaki put **drugi** cvijet (sve sezone otkrivene), naizmjenično „trim" (brisanje 0,4 s prije tapa)
i „keep" (bez brisanja); periodični tajmer stoji. `MM_WARM_PARTS=1` mjeri dijelove `_Body.apply` za
cvjetove koje tapovi nisu otvorili, `MM_WARM_DUMP=1` ispisuje nove glifove po unosu keša.

| Topli tap (poziv + 1. frejm) | Mediana | Prosjek | Raspon |
|---|---|---|---|
| isti cvijet ponovo, trim / keep (2 ulaska × 10 tapova) | 4,75–5,44 / 4,89–5,17 ms | — | 4,4–6,5 (jedan keep 13,6) |
| novi cvijet, trim (20, drugi Godoti 0,5) | 14,0 ms | 13,6 ms | 8,4–19,9 |
| novi cvijet, keep (20) | 12,1 ms | 12,2 ms | 7,8–16,6 |
| novi cvijet, trim / keep, 2 procesa × 40 (drugi 1,3–2,1) | 15,2 / 15,5 ms | 15,8 / 15,5 ms | — |

Isti cvijet ne treba keš na 1,0 (oblikovan tekst je već u kešu fonta): brisanje tu ne košta ništa. Za novi
cvijet brisanje u punom tapu nije razdvojivo od šuma (u istom procesu −0,3 do +1,9 ms, šum ±3–5 ms).

**Dijelovi, izolovano** (8 cvjetova, svaki dio sam):

| Dio `_Body.apply` | poslije brisanja | bez brisanja |
|---|---|---|
| raspored imena (900 / 72 px) | 1,5–3,2 ms | 0,4–0,8 ms |
| raspored bilješke (750 / 40 px) | 1,2–2,1 ms | 0,3–1,2 ms |
| tekstura tiera odmah poslije zahtjeva (`load_threaded_get` čeka) | T1 / T2: 1,9–5,7 ms · T3: 0,01 ms | isto |
| `FlowerAssets.prefetch` T1–T3 (3 × `ResourceLoader.exists`) | 0,8–1,0 ms | isto |
| bilješka, brojka uzgoja | < 0,02 ms | isto |

Brojanje glifova je prvo pokazalo +150 do +800 na tap: Nunito ima ~20 indeksa keša s težinom 900 (svaki
`UiStage.font` s drugim razmakom je svoja varijacija), a dijele isti keš (#207), pa je isti glif brojan 20
puta. Stvarno: novi cvijet rasporedi ~10 glifova na 72 px, ~21 na 40 px i ~15 na 35 px; poslije brisanja
unos od 72 px nastaje ispočetka (stranica 1024²).

### Proba: prikovani unosi (nije ušlo)

`GlyphCacheTrim.pin(owner, [[900, 72], [750, 40]])` dok je Journal trenutna stranica (`hub_page_entered` /
`hub_page_left` / `_exit_tree`, prijava mrtvog vlasnika se sama izbaci); brisanje i Prewarmer preskaču te
unose. GUT 6 / 6 (unos ostaje, druga težina se briše, unpin, oslobođen vlasnik, isti raspored). A/B u istom
buildu, prekidač `MM_TRIM_PIN`, naizmjenično 0 / 1 / 0 / 1 (4 procesa × 40 tapova):

| | bez prijave | s prijavom |
|---|---|---|
| glifova rasporeda po tapu poslije brisanja (mediana) | 49 | 18 |
| tap poslije brisanja, mediana | 15,2 ms | 12,9 ms |
| tap bez brisanja (kontrola — prijava ga ne mijenja), mediana | 15,5 ms | 13,5 ms |
| static dok je Journal trenutan | — | **+2,51 MB** |

Kontrola se pomjerila isto koliko i tap poslije brisanja (−2 ms između procesa), pa dobitak prijave u punom
tapu nije dokazan; izolovano bi bio ~1,8–3 ms. Po pravilu zadatka (< 2 ms dokazano, uz +2,5 MB static na
720 / 1440 px) izmjena **nije ušla**: `GlyphCacheTrim`, školjka i detalj su kao na `7431850`. Diff i test su u
scratchpadu sesije (`u4c_pin_try/pin.diff`, `test_glyph_trim_pin.gd`) ako se odluka promijeni.

### Preporuka

1. **#142 ostaje kako jeste.** Na 1080 px ne radi; na 720 / 1440 px štedi 29–32 MB, a toplom tapu dodaje
   ~2 ms samo izolovano. Ako se ipak želi, gornja prijava je gotova i testirana (+2,5 MB samo dok je Journal
   trenutan).
2. **Pravi trošak toplog tapa na nov cvijet je slika, ne font** (urađeno u *U4-c (2)* niže, s izmjerenim
   dobitkom; ovdje je prvobitna procjena):
   - `_Hero.apply_art` zove `FlowerAssets.get_texture` u istom pozivu u kom je `prefetch` tek poslao zahtjev,
     pa `load_threaded_get` čeka učitavanje: **1,9–5,7 ms** za T1 / T2 (hub unaprijed učitava samo T3 svih
     rostera). Prijedlog: kad stranica Albuma postane vidljiva, `FlowerAssets.prefetch` za T1–T2 njenih
     otkrivenih cvjetova u pozadini (6 cvjetova × 2), i u detalju ne čekati — ako slika još nije gotova,
     pokazati T3 iz keša i zamijeniti je kad stigne. Očekivano −2 do −6 ms na tap.
   - `FlowerAssets.prefetch` zove `ResourceLoader.exists` 3 puta po tapu (~0,8 ms; čita `.import`, #367);
     keš kao `UiJournal.res_exists` bi to skinuo. `FlowerAssets` je zajednički fajl (Home, Shop, polje).
   - Ostatak: prvi frejm 4–8 ms (novi glifovi na oversamplingu ekrana, prvo slanje novih slika na GPU).

## U4-c (2) — slike tierova unaprijed i bez čekanja

Odobrena sva 3 koraka iz *U4-c · Preporuka*, ista grana `claude/hub-warm-tap`.

### Urađeno

1. **Album traži T1–T2 trenutne stranice unaprijed** (`journal_album.gd`). Kad stranica postane trenutna
   (`_arm_idle_build`: ulazak, kraj okreta, Album opet vidljiv), red `[type_id, tier]` za T1 i T2 svakog
   otkrivenog cvijeta (zaključan ne; sezona koja se ne igra ne, jer su kartice siluete bez detalja). Red ide
   u `_idle_step` prije gradnje sljedeće stranice: najviše 2 zahtjeva po frejmu (`ART_PER_FRAME`), samo kad
   je ekran miran (`UiActivity.busy()`: prst dolje ili < 650 ms od pokreta, kinetički skrol). Dok prst radi,
   red čeka, a gradnja sljedeće stranice ide po svom starom pravilu. Na telefonu s malo RAM-a
   (`LowRamMode`) reda nema. Jednom po stranici (`_art_sid`).
2. **Detalj ne čeka sliku** (`flower_detail_sheet.gd`, `_Hero` i `_Tier`). `_Hero.art_texture` pita
   `FlowerAssets.peek_texture`. Ako slika tiera još stiže, veliki cvijet i bunar pokažu T3 (hub ga
   unaprijed ima za svaki roster), nikad prazno. `_process` heroja gleda koje slike stižu (maska bitova); u
   frejmu kad stigne, zamijeni veliki cvijet i ponovo nacrta bunare T1–T3. Zamjena je samo nova tekstura,
   bez tweena i popa (isto i pod Reduce motion); `_process` se ugasi kad nema čekanja.
3. **`FlowerAssets.gd` (zajednički fajl: Home, Shop, polje, Journal):**
   - `has_file(path)` — `ResourceLoader.exists` jednom po putanji, pod `Mutex`-om (sigurno iz threada);
   - `peek_texture(type_id, tier)` — tekstura bez čekanja: iz keša, gotova iz pozadine, ili null i zahtjev;
   - `is_loading(type_id, tier)` — slika zatražena i još nije gotova;
   - `wait_for_art` (static, uvijek false u igri) — prekidač za bench A/B: ponašanje kao prije U4-c.

   `get_texture` i `prefetch` rade kao prije (samo `exists` ide kroz `has_file`).
   **Ispravka moje procjene:** keš za `exists` u tapu ne štedi mjerljivo. `FlowerAssets._cache` već pamti
   svaki ključ, pa se `exists` za istu putanju i prije zvao jednom; keš pomaže samo kod ponovljenog promašaja
   (vrsta bez slike, `prefetch` je pita svaki put). Onih ~0,8 ms `exists` iz tapa sada plaća red Albuma u
   mirnim frejmovima prije tapa.

### Kako je mjereno

Novi način bencha `MM_WARM_PAGE=1` (`redesign_real_journal_bench.gd`, pravi hub): kao igrač, na vidljivoj
stranici Albuma 1 s gledanja, pa tap na svaki otkriven cvijet (detalj, 3 frejma, zatvaranje, 0,5 s), pa
animiran okret na sljedeću stranicu; 40 tapova po procesu, svaki cvijet jednom. Brisanje keša na 1,0 stoji.
Po tapu ispisuje stanje slika T1–T3 prije tapa (`c` u kešu, `L` učitana, `P` učitava se, `-` ništa).

Dvije zamke prije pravog A/B-a:

- **A/B između procesa na zauzetom laptopu ne vrijedi** (drugi Godoti, 2–4 procesa): isti B kod je dao
  medijanu 11,1 ms pa 17,5 ms u sljedećem procesu, a A 12,5 / 13,1 / 20,2 ms. Zato **A/B u istom procesu,
  stranica po stranica** (`MM_ART_AB=1`, `FlowerAssets.wait_for_art`): A, B, A, B…; `MM_ART_PHASE` bira kojom
  počinje, pa svaki cvijet ima i A i B tapove u drugim procesima (upareno po cvijetu).
- **Stanje bencha mora biti igrivo:** u prvoj probi samo prva sezona se igrala; kartice ostalih su siluete
  bez detalja, a bench je ipak otvarao detalj direktno (35 od 40 tapova = slučaj koji u igri ne postoji;
  slike `--c` i u A i u B). Bench sada otključa sve sezone (besplatne `unlocked`, plaćene `owned_paid`) i
  preskače stranicu koja se ne igra.

### Rezultati (4 procesa × 40 tapova, A/B u istom procesu; 80 A + 80 B)

Ko je imao šta prije tapa: kartica učita svoj tier, kartica T1 cvijeta zatraži T2 (b24 #11b), polje na
stranici crta roster cvjetova u T1, hub ima T3 svih rostera. U ovom stanju je bez slike ostao **T2 cvijeta
s karticom T3** (13 od 40 cvjetova, stanje `c-c` u A); B ga je dobio od reda Albuma (`cLc`).

| Topli tap (poziv + 1. frejm) | A (kao prije) | B (U4-c) | Razlika |
|---|---|---|---|
| cvijet kome slika tiera fali (13 cvjetova, 26 + 26 tapova) | med. 13,36 · prosjek 12,94 · p90 17,21 ms | med. 9,03 · prosjek 9,72 · p90 13,23 ms | **−4,3 ms** (upareno po cvijetu med. −4,15, prosjek −3,21; B brži za 10 od 13) |
| isti, po procesu (medijane) | 13,09 · 11,27 · 14,56 · 13,86 | 9,50 · 7,80 · 11,09 · 9,13 | −3,6 · −3,5 · −3,5 · −4,7 |
| cvijet kome su sve slike već tu (27 cvjetova) | med. 9,29 · prosjek 10,08 | med. 9,64 · prosjek 10,19 | ±0 (šum) |
| svi tapovi | med. 9,83 · prosjek 11,01 · p90 16,90 | med. 9,36 · prosjek 10,04 · p90 14,17 | −0,5 / −1,0 / −2,7 |
| najgori od frejmova 0–2 (medijana) | 5,64 | 5,48 | zamjena ne dodaje trzaj |

Dobitak je tačno tamo gdje je tap čekao sliku: −3,5 do −4,7 ms u svakom od 4 procesa. Gdje je slika već
bila tu, nema razlike (ni gubitka). Koliko tapova je „bez slike" zavisi od zbirke: u benchu trećina. Kod
igrača koji je cvijeće uzgojio do ★3 polje crta T3 umjesto T1, pa i T2 cvjetovi ostaju bez T1. Takvih tapova
je onda više, ali to nije izmjereno.

**Memorija:** 7 stranica bez tapova (samo okreti): tekstura A +11,85 MB, B +15,85 MB → **+4,0 MB**
(13 slika ~256 KB). Plaća se samo za stranice koje igrač otvori a cvijeće ne tapne; tap bi iste slike
učitao i u A. Na telefonu s malo RAM-a reda nema.

**Skrol Albuma** (`perf_suite_bench` `journal`, stari i novi fajlovi naizmjenično, 3 + 3 procesa, p99 ms):

| | A (kao `4a5a244`) | B (U4-c) |
|---|---|---|
| `journal_scroll` p99 | 9,58 · 10,89 · 9,68 (prosjek 10,05) | 9,38 · 11,10 · 9,01 (prosjek 9,83) |
| `journal_scroll_gold` p99 | 7,74 · 7,93 · 8,73 (prosjek 8,13) | 6,86 · 8,72 · 9,00 (prosjek 8,19) |

Bez pogoršanja: razlike su u šumu (B2 je trčao pri opterećenju 3,3). Skrol u benchu je programski (bez
dodira), pa red Albuma tu nije ni čekao na `UiActivity`, i opet bez traga.

### Testovi (U4-c)

Na konačnom kodu, kroz kapiju čuvara, jedan headless Godot, `--audio-driver Dummy`:

- **GUT:** **806 / 806** (izolovan APPDATA), s novim `test_flower_assets_cache` (4 testa: `has_file` jednom
  po putanji i za promašaj, isti odgovor iz `WorkerThreadPool` taska, `peek_texture` ne čeka pa vrati istu
  teksturu kao `get_texture`, promašaj je null i ne učitava se).
- **Smokeovi (`smoke-all.ps1 -CleanSave -Workers 1`, isti skup kao U4-b):** **41 / 41 OK** (15,1 min):
  Journal, hub (`hub_prewarm`, `meta_hub`, `meta_hub_flow`, `hub_chrome`…), Home, Shop, polje
  (`FlowerAssets` je zajednički), `reduce_motion`, `low_ram_atlas`, `back_button`.
- **`journal_detail_smoke` 11 (novo):** Album stavi u red 6 slika (T1–T2 tri otkrivena cvijeta), dok je prst
  dolje (`UiActivity.poke(true)`) ne traži ništa, poslije traži sve; zaključan cvijet ne; s `LowRamMode`
  red je prazan. Detalj: T1 nije učitan, tap na T1 odmah poslije otvaranja → veliki cvijet je T3 (nikad
  prazan), slika stigne i zamijeni se u istom frejmu („arrived f0, swapped f0"), `_process` se ugasi; pod
  Reduce motion zamjena bez skaliranja i tweena.
- Izmjena poslije A/B mjerenja: dok prst radi, red slika čeka, a gradnja sljedeće stranice ide po svom
  starom pravilu (prvo je i ona čekala red). U benchu nema dodira, pa je izmjerena putanja ista.

### Odluka

Ostaje. Dobitak ≥ 2 ms je dokazan na tapovima koji su čekali sliku (−4,3 ms medijana, u sva 4 procesa), a
na ostalim tapovima i na skrolu nema gubitka; cijena je do +4 MB tekstura dok igrač lista stranice
(ne na telefonu s malo RAM-a). Prosjek svih tapova u benchu je −1,0 ms, p90 −2,7 ms.

## Popravke reviewa (talas 2: N-55, N-56, N-57, N-53)

Izvor: `docs/06-production/sljedeci-build/review-bug-security.md` (`665bca5`, § 2g i 2h). Grana
`claude/fix-u4-review` od U4-c `dd85bf6`, sa spojenim vrhom integracije `2be1d5d` (bez konflikta), pa
`--import` (šum krajeva redova vraćen). N-55 je popravljen na U4-c verziji `_Hero._process`, kako review traži.
Dirani su samo fajlovi Journala; `meta_hub_controller.gd` i `swipe_pager.gd` (hub) nisu dirani.

### N-55 · Hero, portret i uglovi pri prvom otvaranju detalja (važno)

- **Uzrok:** `UiJournal.tex_pending(path)` je `_tex_wait.has(path)`, a `_tex_wait` briše samo `tex()` (on
  pita status threada i preuzme sliku). `_Hero._process` je čekao `not tex_pending` prije poziva `tex()`, a
  `_draw` je zvao `tex()` samo kad putanja nije na čekanju, pa je scena ostala „na čekanju" dok je sheet
  otvoren. Portret se pitao jednom (null na prvi zahtjev), a uglovi okvira su se crtali bez ponovnog crtanja.
  Slika se pojavila tek na ‹ ›, jer `apply()` ponovo pita.
- **Popravka** (`flower_detail_sheet.gd`):
  - `_process` pita `tex()` svaki frejm dok scena ne stigne (`tex()` nikad ne čeka);
  - portret ima svoje čekanje (`_portrait_wait`) u istom `_process`;
  - `_draw` uzima scenu kroz `tex()` bez uslova;
  - foto-uglovi (`_HeroOver`) i grb sezone u pilulici idu kroz `UiJournal.tex_for_draw`, koji zakaže ponovno
    crtanje dok slika stiže;
  - za testove: `drawn_scene` (hero) i `drawn_corner` (uglovi) pamte šta je stvarno nacrtano.

### N-56 · Swipe koji se vrati i zatvaranje Settingsa ne ponavljaju posjetu (važno)

- **Uzrok:** hub zove `refresh_for_meta_hub` i kad se stranica ne promijeni. `SwipePager._end_drag` uvijek
  pošalje `page_changed`, a `_on_settings_closed` uvijek osvježi trenutnu stranicu. `_begin_visit` je tada
  uzeo novu sliku iz GameStatea, u kojoj je NEW već upisan kao viđen. Slika se razlikovala, pa je knjiga
  građena iznova od ulazne stranice (sinhrono, u tom frejmu) i NEW je nestao. Isto je radio `_after_claim`:
  poslije claima su NEW bedževi nestali do kraja posjete, a `_has_new` je ostao true, pa bi sljedeći
  vraćeni swipe ponovo pustio „discover".
- **Popravka** (`collection_journal.gd`):
  - `_begin_visit` dok je posjeta već aktivna (`_active`) radi samo `_refresh_visit()`. To je ista posjeta:
    stranica knjige, NEW, zvuk i brojač huba ostaju. Nova slika se pravi samo kad se nešto stvarno
    promijenilo, i to na stranici na kojoj je igrač (`_refresh_in_place`, `set_pages` bez ulazne stranice);
  - skup `_visit_new` pamti NEW ove posjete prije `mark_collection_journal_viewed`, a `_visit_entries()` ga
    vrati na unose iz GameStatea. Tako NEW ostaje i poslije claima i povratka huba, a gasi se pri odlasku
    (spec § 3.4, `journal_new_snapshot_smoke` i dalje prolazi);
  - `_after_claim` koristi isti put (`_set_entries`, pa se i `_has_new` računa iznova).
- **Nije u ovom paketu:** hub i dalje sam zove `refresh_top_bar()` u `_on_page_changed` i
  `_on_settings_closed`. Swipe koji se vrati usred leta novčića Collect N zato još pomjeri brojač (#362);
  vidi *Za UZ*.

### N-57 · „Not found yet" se zatvara pri odlasku; Back drugdje nije izgubljen (sitno)

- **Uzrok:** `close_flower_detail` je zatvarao samo detalj (`is_open`). „Not found yet" je drugi sloj istog
  overlaya: ostao je otvoren i vidljiv, a overlay je ostao u grupi `flower_detail_open`. `BackNav.page_idle()`
  je zato mislio da je nešto otvoreno, a prvi Back na drugoj stranici je tiho zatvorio sheet van ekrana.
- **Popravka:**
  - `close_flower_detail` zatvara i „Not found yet" (`collection_journal.gd`);
  - zaštita u `_close_top` (`flower_detail_sheet.gd`): školjka predaje `shell_active` (`is_visit_active`), pa
    Back i Escape ne zatvaraju sheet kad igrač nije u Journalu.

### N-53 (dio U4) · Napušteni zahtjevi stranice se preuzmu (sitno)

- **Uzrok:** `JournalPage.begin()` je praznio `_loading` bez `load_threaded_get`. Godot broji zahtjeve po
  putanji: svaki `load_threaded_request` je +1, svaki `load_threaded_get` −1. Dok brojač nije 0,
  ResourceLoader drži zadatak i sliku. Skok na drugu sezonu prije nego što su slike stigle, ili brisanje
  stranice usred učitavanja (hub ode u run), ostavljao je sliku scene u memoriji do izlaza. To krši pravilo
  „teksture najviše 2 sezone".
- **Popravka** (`journal_page.gd`):
  - `begin()` i `NOTIFICATION_PREDELETE` predaju zahtjeve u toku u statički red `_orphans`;
  - red se prazni na `process_frame` i nikad ne čeka: kad slika stigne (ili ne uspije), uzme se
    `load_threaded_get` i pusti;
  - pri izlasku iz igre se preuzme i ono što je još u threadu (kao `BackgroundLoad._drain`);
  - `orphan_count()` postoji za testove.
- Dijelovi N-53 u U3b i U1 nisu dio ovog paketa.

### A/B: stari kod pada, novi prolazi

Isti test i smoke su pokrenuti na novom kodu, pa na starom (3 fajla privremeno vraćena na `d73d475`, poslije
vraćena i provjerena `cmp`).

| Nalaz | Test | Stari kod | Novi kod |
|---|---|---|---|
| N-53 | `test_journal_page_orphans` (3 testa) | 0/3: nijedan napušteni zahtjev nije preuzet (ni dvostruki zahtjev za istu putanju) | 3/3 |
| N-55 | `journal_visit_smoke` § 2 | scena, portret i uglovi nisu stigli ni poslije 4 s (566 frejmova) | sve stiže za 2 frejma |
| N-56 | `journal_visit_smoke` § 1 | NEW nestane poslije vraćenog swipea, Settingsa i claima; knjiga skoči s `frost_orchard` na `country_bloom` | stranica i NEW ostaju |
| N-57 | `journal_visit_smoke` § 3 | „Not found yet" ostaje otvoren, overlay u `flower_detail_open`, prvi Back u Shopu ne ide na Home | zatvoren pri odlasku, Back → Home |

`journal_visit_smoke` ide kroz pravi hub:
- vraćeni swipe je pravi dodir na zaglavlju Journala: potez od 80 px (ispod praga), prst stane, pa pusti.
  Pager pošalje `page_changed` za Journal, kao na telefonu;
- Settings se otvori i zatvori kroz hub;
- claim ide kroz signal kartice;
- N-55 prvo pusti da stigne sve što je u toku, pa iz keša sesije izbaci slike heroja (scene, portrete,
  uglove). Otvaranje cvijeta druge sezone je onda pravo prvo otvaranje u sesiji. Provjera gleda nacrtanu
  teksturu, ne čvor; na starom kodu sliku u kešu sesije (stari kod nema `drawn_scene`);
- odlazak sa Journala i dalje gasi NEW (§ 3.4).

### Testovi (popravke reviewa)

- Novi: `test/unit/test_journal_page_orphans.gd` (GUT, N-53) i `scripts/dev/journal_visit_smoke.gd`
  (N-55, N-56, N-57).
- GUT na završnom kodu (s integracijom `2be1d5d`): **849/849**.
- Smokeovi: **42/42** za 17,1 min (`-Workers 1`, čist save). To je set U4-b (svi Journal smokeovi,
  `back_button`, `meta_hub`, `meta_hub_flow`, `hub_prewarm`, `hub_chrome`…) plus novi `journal_visit`.
  Nijedan log nema `SCRIPT ERROR`. `journal_new_snapshot` (NEW se gasi pri odlasku) i `journal_detail` (U4-c
  zamjena slike, § 11) prolaze bez izmjene.
- Brzina nije posebno mjerena: izmjene ne diraju skrol ni gradnju stranice. Vraćeni swipe i Settings više
  ne grade knjigu sinhrono (to je bio frejm od 4–9 ms, #368), a heroj pita `tex()` samo dok slika ne stigne
  (u smokeu 2 frejma).

## Headless učitavanje slika (#533, build 1.1.1)

Grana `claude/journal-headless-load` od `e25a47d`. Na grani Garderobe je cijeli GUT jednom pao na
`test_journal_page_orphans` › `test_built_page_still_gets_its_scene` s „Parameter "t" is null". To je ista
headless utrka kao kod bine (#518, #530), samo u Journalu.

**Uzrok:** Journal slike traži u pozadini na tri mjesta: slike scene (`JournalPage._request_scene`), pečene
slike (`UiJournal.tex`) i cvijeće kartica (`FlowerAssets.prefetch`, preko `BackgroundLoad`). U headlessu tako
nit ResourceLoadera pravi teksture, dok glavni thread gradi stranicu. Spremište tekstura dummy renderera nije
thread-safe.

**Ispravka:**
- `scripts/visual/tex_request.gd` (preload, bez class_name): u headlessu se slika učita odmah, na glavnom
  threadu, i drži dok je zahtjev ne nađe u kešu. Zahtjev je zato odmah gotov (LOADED), bez posla u niti;
- ugovor je isti kao na telefonu: zahtjev postoji i vlasnik ga preuzme. Zato napušteni zahtjevi (N-53) i
  `test_journal_page_orphans` i dalje rade kao prije, a `UiJournal.tex` i dalje prvi put vrati null;
- telefon i prozor su nepromijenjeni (posao u niti);
- `FlowerAssets.prefetch` koriste i Shop, run i boostovi, pa i oni u headlessu više ne pune cvijeće iz niti.

Ostala mjesta (sigurna i nesigurna) i prijedlog za `BackgroundLoad` su u katalogu #533.

**Stari kod pada, novi prolazi** (GUT `test_journal_headless_load`, stari = `e25a47d`):

| Test | Stari kod | Novi kod |
|---|---|---|
| `test_scene_requests_are_done_at_once` | pada: slike scene su „in progress" (u niti) odmah poslije zahtjeva | prolazi |
| `test_ui_journal_tex_is_done_at_once_and_still_returns_null_first` | pada | prolazi |
| `test_flower_prefetch_is_done_at_once` | pada | prolazi |
| `test_the_helper_request_finds_the_image_in_the_cache` | prolazi (pomoćnik postoji) | prolazi |

Slika mora biti neučitana prije provjere, jer je inače i stari zahtjev odmah gotov iz keša. Test to sam
traži, a ako je sve već učitano, test je „pending".

**Sonda utrke** (`scripts/dev/journal_load_race_probe.gd`, headless): 400 stranica Journala zaredom. Glavni
thread pravi male teksture dok su slike stranice u niti, kao atlas bine ili cvijeća.

| Put | „t is null" u 400 stranica | Stranice gdje je glavni thread pravio teksture dok je slika bila u niti |
|---|---|---|
| Stari (slike u niti, `MM_TEX_THREADS=1`), 3 kruga | **134, 79, 78** | 399, 397, 400 |
| Novi (headless bez niti), 2 kruga | **0, 0** | 0, 0 |

- Stari put utrku izaziva pouzdano, ~80–130 puta na 400 stranica, pa ispravka nije nagađanje.
- Na novom putu nijedna slika nije u niti, pa glavni thread nema s čim da se sudari. Ostalih grešaka nema
  ni na jednom putu.
- Sonda učitava klase Journala tek u toku rada. Kad ih `--script` skripta zove po imenu, kompajliraju se prije
  autoloada, pa zavisnosti (`hub_pressable.gd` → `SceneRouter`) padnu i stranica se ne sagradi. Prvi krug
  sonde je zato imao 2805 drugih grešaka, i taj krug ne računam.

**Ostale provjere** (novi kod, poslije kapije 1.1):
- testovi Journala 10 / 10, `test_flower_assets_cache` 4 / 4;
- headless smokeovi 14 / 14: `journal_visit`, `journal_detail`, `journal_collect`, `journal_book`,
  `journal_claim`, `journal_collect_hold`, `journal_new_snapshot`, `collection_journal`,
  `touch_scroll_journal`, `season_ready`, `season_sheet`, `home_layout`, `hub_prewarm`, `plant_frame_fit`;
- **cijeli GUT 976 / 976 tri puta zaredom**, bez „t is null", „Invalid Task ID" i SCRIPT ERROR.

## Za katalog (rezervisano #360–369)

- **#360 · Nebo kita je niz, ne boja.** `palette.sky` u kitu sezone je 4 tačke gradijenta (vrh → horizont).
  `UiSeasons.col()` na nizu javi „Invalid color name: [array]" i vrati bijelu. Pravilo: ravna podloga
  stranice uzme srednju tačku (`UiJournal.scene_sky`); boja iz kita se uvijek čita s provjerom tipa.
- **#361 · NEW i nagrade zaključane sezone se ne broje.** Kartica zaključane sezone je „???" (kao mockup),
  pa NEW i pilula nisu vidljivi. Ako ih `book_pages` broji, ulazna stranica (spec § 3.2) vodi na stranicu
  bez vidljivog NEW, a traka nudi Collect koji se ne vidi. `_page()` broji `fresh` / `rewards` samo za
  stranicu koja se igra (ili festival). Uhvatio `journal_claim_smoke` (NEW cvijet u četvrtoj sezoni).
- **#362 · Poslije claima Journal ne zove `refresh_top_bar`.** `refresh_top_bar` postavi brojač novčića na
  novčanik i ne gleda `_harvest_air` (novčići u letu), pa brojač skoči prije nego novčići slete (P11-A:
  broji kako slijeću, svaki komad „otkuca"). Badge taba hub osvježi sam svake sekunde.
- **#363 · Testovi s karticama 3 u redu skrolaju do kartice prije tapa.** Zadnja kartica sezone je ispod
  vidljivog dijela stranice; tap van skrola ne pogodi ništa, a traka sezone (zalijepljena) hvata dodir
  iznad liste. `journal_detail_smoke` skrola karticu ispod trake prije tapa na pilulu.
- **#364 · Pečenje velikog paketa: EOL šum vrati odjednom.** `bake` s `-RevertEolNoise` zove git 2 puta po
  fajlu (867 `.import` fajlova poslije importa u worktreeju) i traje predugo; prekinut ostavi `index.lock`.
  Brže: `git diff --ignore-cr-at-eol --numstat` (fajlovi sa stvarnom izmjenom), pa ostatak
  `git checkout --pathspec-from-file` jednim pozivom.
- **#365 · Hub se poslije runa učita ponovo: sinhroni `load()` u pripremi se plati svaki put.** Grbovi
  jahača (9 slika bez kompresije), sličice Seasons, vijenac i Pip zbira, ornament livade: ResourceCache ih
  drži samo dok ih neko referencira, pa ih svaka nova instanca Journala dekodira ponovo u koraku pripreme
  (grbovi 23–27 ms, zbir 77 ms hladno / 5,5 ms toplo). Pravilo: slika koju panel Journala crta ide kroz
  `UiJournal.tex` / `tex_for_draw` (u pozadini, statički keš sesije); `load()` nikad u `_draw`.
- **#366 · Overdraw na iGPU-u: ono što je pokriveno se ne crta.** Puni listovi papira iza stranice su
  koštali 2,9 ms GPU, sjena kartice kao puni zaobljeni pravougaonik 2,6 ms (6 kartica), nebo ispod pečene
  scene 0,5 ms. Pravilo: list iza stranice je samo ivica + traka koja viri, sjena samo donja traka, nebo samo
  kad pečena pozadina ne pokriva cijelu scenu. Mjeri `MM_LAYERS=1` (GPU po sloju).
- **#367 · Komad pripreme se mjeri pojedinačno, ne po fazi.** Faza `data` je bila jedan komad od 8–11 ms
  toplo (26 ms hladno): unosi GameStatea, knjiga, jahači, Seasons i Blooms u istom frejmu. Bench
  (`MM_BUILD_ONLY=1`) daje max po komadu (`JB steps`, red `st_<faza>`); dijeli se dok komad nije ≤ 2,5 ms.
  Skrivena cijena koju je tek mjerenje unutar komada pokazalo: `ResourceLoader.exists` na uvezenoj slici čita
  `.import` fajl svaki put (~0,4 ms na laptopu), pa je 12 dijelova scene bilo 5 ms. Journal ga pita kroz
  `UiJournal.res_exists` (keš sesije).
- **#368 · Ulazni frejm ne ponavlja pripremu.** `_begin_visit` je uvijek zvao `_refresh_data()` (4–9 ms u
  frejmu swipea) iako je priprema upravo uzela istu sliku knjige. Ulaz sada poredi novu sliku sa zadnjom
  (`Array ==` poredi sadržaj) i ulaznu stranicu; gradi samo kad se razlikuju.
- **#369 · Pokrivenu stranicu sakrij u RenderingServeru, ne kroz `visible`.** Detalj (U4-b) pokriva cijelu
  stranicu; školjka ju je skrivala kroz `visible = false`, a CanvasItem koji ponovo postane vidljiv pozove
  `queue_redraw` cijelom podstablu. Zatvaranje detalja je zato koštalo 10–14 ms main u frejmu poslije
  (prvi put 27–36 ms: sve kartice, trake, tekst). `RenderingServer.canvas_item_set_visible(get_canvas_item(),
  false)` ne javlja Controlu promjenu, pa nema ponovnog crtanja: zatvaranje 0,1–0,7 ms. Pravilo: kad nešto
  privremeno pokriva veliko podstablo koje se ne mijenja, sakrij ga u RS-u; `visible` samo kad se stablo
  stvarno mijenja dok je skriveno. Pazi da RS i `visible` ostanu usklađeni (vrati RS vidljivost na
  `n.visible and not covered`).

## Za katalog (U4-c, #445–449)

- **#445 · Brojanje glifova po indeksu keša pretjera ~20 puta.** Nunito ima ~20 indeksa keša s težinom 900:
  svaki `UiStage.font` s drugim razmakom je svoja `FontVariation`, a varijacije iste težine dijele isti keš
  (#207). Zbir po indeksima je isti glif brojao 20 puta (+150 do +800 „novih" glifova po tapu umjesto ~45).
  Pravilo: brojač glifova grupiše po (težina, veličina) i uzima max, ne zbir.
- **#446 · A/B između procesa na zauzetom laptopu ne dokazuje ništa; i stanje bencha mora biti igrivo.**
  Isti kod je u dva uzastopna procesa dao medijanu toplog tapa 11,1 pa 17,5 ms (drugi Godoti, 2–4 procesa
  opterećenja), više nego razlika koja se mjeri. A/B ide u istom procesu, naizmjenično po jedinici (stranica
  Albuma), s prekidačem u kodu (`FlowerAssets.wait_for_art`, kao `GlyphCacheTrim.enabled`) i pola procesa
  počne s A, pola s B. Drugo: bench je prvo otvarao detalj cvijeća sezona koje se ne igraju (kartice su tamo
  zaključane siluete, detalja nema) — 35 od 40 tapova je bio slučaj koji u igri ne postoji. Ispis stanja
  prije svakog tapa (koje slike su u kešu) je to pokazao.
- **#447 · `load_threaded_get` odmah poslije zahtjeva je sinhrono učitavanje u frejmu tapa.** Detalj je
  zvao `FlowerAssets.prefetch` pa u istom pozivu `get_texture`: zahtjev još nije ni krenuo, pa
  `load_threaded_get` učita sliku na glavnom threadu (1,9–5,7 ms po slici). Pravilo: ono što ekran može
  pokazati drugačije dok slika stiže pita `FlowerAssets.peek_texture` (null dok stiže) i zamijeni sliku u
  frejmu kad stigne; slike koje će tap trebati traže se ranije, u mirnim frejmovima (red Albuma).

## Za katalog (popravke reviewa, #448–449 i #455–459)

- **#448 · Zastavicu „na čekanju" briše samo getter: čekaj kroz getter.** `UiJournal.tex_pending(path)` je
  `_tex_wait.has(path)`, a `_tex_wait` briše samo `UiJournal.tex()`, jer tek on pita status threada i
  preuzme sliku. Hero detalja je čekao `not tex_pending` prije poziva `tex()`, pa je čekao zauvijek (N-55).
  Scena i portret su se pojavili tek na ‹ ›. Pravilo: slika koja stiže se čeka kroz getter (`tex()` svaki
  frejm u `_process`, ili `tex_for_draw` u `_draw`), nikad samo kroz zastavicu. Test zaboravi sliku iz keša
  sesije i provjerava nacrtanu teksturu, ne čvor. Stari smoke je otvarao samo cvijet koji je priprema već
  otvorila, pa greška nije bila vidljiva.
- **#449 · Kuka „stranica je na ekranu" se zove i kad se stranica nije promijenila.** Hub zove
  `refresh_for_meta_hub` i za swipe koji se vrati (`SwipePager._end_drag` uvijek pošalje `page_changed`) i
  poslije zatvaranja Settingsa. Ulazak u posjetu mora biti idempotentan: kad je posjeta aktivna, samo
  osvježi na mjestu (stranica, NEW, zvuk). Ono što GameState briše pri ulasku (NEW) za vrijeme posjete drži
  školjka, i za svaku novu sliku usred posjete (claim). Test: pravi kratak potez ispod praga (18 % širine), a
  prst stane prije puštanja, inače brzina > 320 px/s okrene stranicu.
- **#455 · Odlazak zatvara sve slojeve overlaya; Back ga dira samo dok je stranica aktivna.** „Not found
  yet" je drugi sloj overlaya detalja. `close_flower_detail` je gledao samo detalj, pa je overlay ostao
  vidljiv i u grupi `flower_detail_open` (N-57). `BackNav.page_idle()` je zato vidio „nešto je otvoreno", a
  prvi Back na drugoj stranici je tiho zatvorio sheet van ekrana. Pravilo: zatvaranje na odlasku pita svaki
  sloj; overlay koji hvata Back pita vlasnika je li njegova stranica aktivna.
- **#456 · `load_threaded_request` i `load_threaded_get` idu u paru, jedan na jedan.** Godot broji zahtjeve
  po putanji (+1 po zahtjevu, −1 po `get`) i dok brojač nije 0 drži zadatak i resurs. Napušten zahtjev (skok
  stranice, obrisan čvor usred učitavanja) drži sliku do izlaza iz igre (N-53). Dvostruki zahtjev za istu
  putanju traži i dva `get`. `load_threaded_get_status(path) == THREAD_LOAD_INVALID_RESOURCE` znači da
  nijedan zahtjev nije ostao, i to je provjera u testu. Pravilo: ko napusti zahtjev, preda ga u red koji ga
  preuzme kad stigne (`process_frame`, bez čekanja) i na izlazu (`JournalPage._orphans`, kao
  `BackgroundLoad`).
- `journal_visit_smoke` je prvo pao na kompajliranju (`preload` skripte detalja, koja zove `SceneRouter`, u
  `-s` skripti). To je već #46: putanje se čitaju preko `load()` za vrijeme rada.

## Za UZ

- **Popravke reviewa (N-55, N-56, N-57, N-53 U4):** dirani su samo fajlovi Journala
  (`collection_journal.gd`, `flower_detail_sheet.gd`, `journal/journal_page.gd`), uz novi test i smoke.
  Zajednički fajlovi nisu dirani.
- **N-56, ostatak na strani huba (`meta_hub_controller.gd`, nije diran):** `_on_page_changed` i
  `_on_settings_closed` i dalje zovu `refresh_top_bar()` i kad se stranica nije promijenila. Swipe koji se
  vrati, ili zatvaranje Settingsa usred leta novčića Collect N, zato postavi brojač na novčanik prije nego
  novčići slete (#362). Prijedlog za vlasnika huba: u `_on_page_changed` za isti indeks ne zvati
  `refresh_top_bar` ni `_refresh_embedded_page` (Journal je sada otporan i bez toga), ili `hold_coins` za
  Collect N.
- **Katalog:** #448, #449, #455, #456 (tekst u *Za katalog (popravke reviewa)*). #457–459 nisu iskorišteni.

- **U4-b → U4-c (riješeno mjerenjem, bez izmjene #142):** brisanje keša (#142) toplom tapu dodaje ~2 ms
  samo izolovano, u punom tapu nije mjerljivo; prikovani unosi bi koštali +2,5 MB static. Pravi trošak
  toplog tapa na nov cvijet je bila slika — urađeno u *U4-c (2)*.
- **U4-c (2) dira zajednički `game/scripts/visual/flower_assets.gd`** (Home, Shop, polje, Journal):
  `has_file` (keš za `exists`, pod mutexom), `peek_texture`, `is_loading`, `wait_for_art` (samo bench).
  `get_texture` i `prefetch` rade isto kao prije. Integracija: ako drugi paket mijenja isti fajl, spojiti
  ručno.
- **U4-c (2), telefon:** dok slika tiera stiže, detalj pokaže T3 pa ga zamijeni (na laptopu u istom frejmu
  kad slika stigne, `journal_detail_smoke` 11). Na sporom telefonu bi se zamjena mogla vidjeti kao kratak
  skok slike ako igrač tapne odmah poslije okreta stranice — vrijedi pogledati na telefonu.
- **Katalog:** #445 (brojanje glifova), #446 (A/B u istom procesu, igrivo stanje bencha), #447
  (`load_threaded_get` odmah poslije zahtjeva) — tekst u *Za katalog (U4-c)*.
- **U4-b, telefon:** prvi frejm otvaranja detalja (~4–8 ms laptop) i čestice heroja dok je detalj otvoren
  (main 0,5–0,8 ms, Reduce motion ih gasi) — vrijedi pogledati na telefonu.

- **`ui_settings.gd`:** poslije promjene prekidača `get_tree().call_group(UiMotion.RM_GROUP,
  "on_reduce_motion_changed")` (isti red kao za U0b / U1). Školjka Journala je član grupe: pilule nagrada na
  obje stranice knjige odmah pređu u mirno stanje (`journal_claim_smoke` korak 7 zove grupu ručno).
- **Zvuk:** `journal_page` (okret, grupa `nav`), `journal_season` (skok na poglavlje, J3 A) i `collect_all`
  (Collect N, utiša ostalo −6 dB na 1 s) su u `sounds.json` s `"pending": "ui-redesign"` — UZ skida
  oznaku. Claim i dalje svira `gift` (zvuk `journal_claim` ne postoji u `sounds.json`; ako ga UZ želi,
  ide s U4-b).
- **Katalog:** unosi #360–369 iz sekcije iznad u `greske-katalog.md`; red u `changelog.md`.
- **Tuđe dev skripte koje U4 nije dirao (dogovor s koordinatorom) i šta im se desi s novim Journalom:**
  - `premium_motif_capture.gd` — **pukne**: čita `_groups`, zove `_add_season`, `list_scroll` (stari kostur liste).
  - `ui_redesign_capture.gd` (dio Journal) — **pukne**: `list_scroll` je null; `order_seasons` nestaje s U4-b.
  - `fix_tel2_capture.gd` — ne pukne: `ListScroll` ne postoji, pa slike „loading" preskoči (knjiga nema
    kostura „Loading…").
  - `weekly_seed_capture.gd` — radi samo ako je kartica sjemenke sedmice na ulaznoj stranici; `_building` je
    null, pa ne čeka gradnju (treba `is_building()` i `album().open_page(sid)`).
- **Ambijent stranice (U0b, `season_ambient.gd`):** 12 čestica su ~0,8 ms main na mirnoj stranici (`layers`:
  bez ambijenta main 0,15 ms, budžet § 6.7 je 0,16 ms). Prijedlog za vlasnika U0b: čestice bez
  `queue_redraw` svaki frejm (MultiMesh ili shader), ili niža kap na Journalu. Journal fajl ne dira.
- **Provjera na telefonu (prvi ulazak poslije pokretanja):** na laptopu je hladni prvi frejm Journala
  24–60 ms (stari 1–1,26 s), topli 6–14 ms. Po fps.md pravilu 18 radi se nešto samo ako je na telefonu
  > 33 ms. Hladna priprema traje ~6,7 s u pozadini (slike se učitavaju u pozadini, skupi komadi se plate
  pauzom). Ulazak prije njenog kraja nastavi pripremu na ekranu: stranica se dograđuje u istim komadima
  (spec § 3.4). Taj slučaj nije posebno mjeren: vrijedi ga probati na telefonu (swipe na Journal odmah
  poslije pokretanja).
