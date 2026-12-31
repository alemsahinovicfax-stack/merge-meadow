---
type: tehnicko
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, shop, seasons, u1, fps]
povezano:
  - _index
  - plan-ugradnje
  - shop-seasons
  - fps-budzet-godot
  - u0a-shop-shell
  - u0b-shared
  - u5-art
  - greske-katalog
ai_sažetak: "U1 · Seasons — Shop › Seasons iz odobrenog mockupa u igri: lista od 3 kartice po ekranu (pečena scena sezone, cvjetovi i dijelovi se miču samo na kartici u fokusu, jedan ambijent), pop-up koji raste iz kartice (livada sezone, Pip, ladica s čipovima, binom i tierovima, kupovina), N-25 tekst tema, stara season_pack_card obrisana; prvo crtanje livade se priprema unaprijed (keš geometrije SeasonBackdrop, pravilo 12/14). Popravke reviewa N-53, N-58–N-62 (2026-12-31): dugme na puštanje, zatvaranje otkaže potvrdu, poruke kupovine u pop-upu, Pipov nalaz ostaje Homeu, priprema bez zaglavljivanja, nepreuzeti zahtjevi pozadina pušteni."
---

# U1 · Seasons — izvještaj

Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · plan: [[plan-ugradnje]] § 6.4 · spec:
`design/ui-redesign/shop-seasons/spec.md` · dizajn: [[shop-seasons]] · FPS pravila: [[fps-budzet-godot]] § 9.

Grana `claude/redesign-u1-seasons` (od integracije `2bd8bff`: U0a, U0b, U5 već unutra), nije pushana.
Commit: isti commit kao ovaj izvještaj (`git log --oneline -1 -- docs/04-experience/ui-redesign/ugradnja/u1-seasons.md`). Pillar 2 netaknut: nema tajmera, popusta ni „ograničeno"; traka 3 s u potvrdi je
samo zaštita od dvostrukog tapa (kao u U0a).

## Urađeno

### Novi fajlovi

| Fajl | Šta je |
|---|---|
| `scripts/ui/shop/shop_page_seasons.gd` | Stranica (prepisana): lista kartica, fokus, ambijent, pop-up, Open on Home, `prewarm_step`. `list_defs()` = besplatne po redu, pa plaćene s ponudom; test-zaključane skrivene. U hubu gradnja ima samo kartice (8 koraka); teksture se traže u threadu, a umjetnost se slaže u `prewarm_step` (Home) ili `_process` (igrač na Seasonsu); kartice na ekranu ± 1 odmah pri ulazu |
| `scripts/ui/shop/season_shop_card.gd` | `SeasonShopCard` (extends `ShopCard`): kartica sezone, ime čvora `SeasonCard_<id>` (sonde), dugme `UiCoinPrice` S, tap van dugmeta otvara pop-up |
| `scripts/visual/season_card_art.gd` | `SeasonCardArt`: pozadina (U5 `back`), dijelovi koji se miču (jedan `PartMotion` atlas), prednji sloj, 6 cvjetova koji se njišu, veo, okvir. Teksture u threadu (`request_loads` / `loads_ready`), pa 3 koraka bez dekodiranja; miče se samo kartica u fokusu |
| `scripts/visual/ui_season_shop.gd` | `UiSeasonShop`: tokeni i stanja kartice (buy, confirm, short, owned, active, progress, ready, chain, soon, money), tekst oznake i info naljepnice |
| `scripts/ui/shop/season_sheet.gd` | `SeasonSheet` (extends `ShopSheet` iz U0a): pop-up sezone — livada (SeasonBackdropView + SeasonField u modu pregleda), Pip, ladica (čipovi 6 cvjetova, bina, T1–T3, red sadržaja, red kupovine). Priprema u 14 koraka (pozadine bine u threadu); lista ispod skrivena na RenderingServeru (#339) |
| `scripts/ui/shop/season_sheet_buy.gd` | `SeasonSheetBuy`: red kupovine u ladici (napomena / dva reda uslova + dugme L), ogledalo kartice |
| `shaders/redesign/window_clip.gdshader` | Rez prozora pop-upa (GL Compat ne reže djecu, katalog #24): zaobljen pravougaonik s mekim rubom |
| `data/seasons/flower_palette.json` | Boje ladice po sezoni (iz mockupa) |
| `design/ui-redesign/bake/seasons.json` | Manifest pečenja `flower_bg` (144 slike, 320 px, Lossless po odluci U5) |
| `design/ui-redesign/bake/seasons_card_src.json` + `pack_season_parts.py` | Faze mjeseca (Moonlit) i pakovanje dijelova kartice u atlas po sezoni + `data/seasons/season_card_motions.json` |
| Testovi | `season_shop_list_smoke`, `season_sheet_smoke`, `touch_scroll_seasons_smoke`, GUT `test_season_shop_states`, bench `redesign_real_seasons_bench.gd` |

### Izmijenjeno

- `monetization_config.gd`: opis 4 plaćene teme = N-25 (`Unlock <ime>: a full season with its own seeds,
  level path and rewards. No extra power in runs.`). Isti tekst u `docs/06-production/play-console-sutra.md`
  (redovi tema); u Play Console ga upisuje vlasnik.
- `season_backdrop.gd`: keš pripremljene geometrije livade po sezoni i veličini (`prepare_step` u komadima
  ≤ 2 ms, `PREP_KEEP` 3 sezone, `prep_enabled` za A/B bench). `draw()` koristi keš kad postoji, inače
  računa kao prije. Home polje izgleda isto.
- `season_stage.gd` (Home): `_warm_neighbours` sad priprema i livadu susjedne sezone u komadima (0,05 s
  razmak), pa swipe ne plaća prvo crtanje (10–27 ms) u frejmu prelaza. Izmjena 15+/5−.
- `season_field.gd`: mod pregleda za pop-up (cvjetovi bez žetve, poklona i rasta; `set_preview_tier`,
  `preview_walk_to`, `play_pip_moment`). Home polje se ne mijenja.
- `shop_screen.gd` (U0a): samo tip u `get_season_card` → `SeasonShopCard` preko `season_card_for_sku`
  (izuzetak od § 5, odobrio koordinator).
- `seasons_probe.gd`: `offered_skus` i `has_season` gledaju samo kartice koje se nude (ne „soon").
- `shop_open_smoke.gd` (U0a): blok sezona po dogovoru — broj kartica iz `list_defs()`, `flower_count() == 6`,
  jedno dugme, `get_name_text`, plus izričita provjera da Ember Fen nije na listi dok je zaključan za test.
- `seasons_kit.json`: red mape `season_pack_card.gd` zamijenjen novim karticama.

### Obrisano

- `scripts/ui/season_pack_card.gd` (+ `.uid`). U `game/` (`.gd`, `.tscn`, `.cfg`) nema više nijedne reference na
  `SeasonPackCard` / `season_pack_card`; sonde i capture skripte idu kroz `get_season_card` (sad `SeasonShopCard`).

### Odstupanja od mockupa / plana

| Šta | Mockup / plan | U igri | Zašto |
|---|---|---|---|
| Kartica | širina i radijus iz mockupa | `UiShopV2.CARD_W` 1032, radijus 36, rub 4 | isti tokeni kao ostale kartice Shopa (U0a) |
| Medaljon plaćene teme (#16) | na kartici | nema na Shop kartici; ostaje na Home kartici, u Campu, Journalu i na ekranu plijena | odluka koordinatora 2026-12-29; `premium_motif_smoke` zelen |
| `.tscn` za karticu i pop-up | plan: `season_shop_card.gd / .tscn`, `season_sheet.gd / .tscn` | samo kod (čvorovi se grade u `_init`) | kartica se gradi u koracima ≤ 2,5 ms (pravilo 12); `.tscn` bi se instancirao odjednom |
| `season_shop_list.gd` | poseban fajl | logika liste je u `shop_page_seasons.gd` | `ShopPage` je već ScrollContainer s TouchScrollerom (U0a); drugi sloj bi bio ugniježđen skrol |
| Ember Fen dok je zaključan za test | kartica „Coming soon" | nije na listi (`list_defs`) | sonde i `shop_open_smoke` broje kartice iz iste liste; stanje SOON i dalje postoji za sezonu bez SKU-a |
| Vrh pop-upa | spec § 5: gore lijevo coini („ista vrijednost kao zaglavlje"), desno X | pop-up raste u prostoru školjke Shopa (`add_sheet`, U0a); zaglavlje huba s coinima ostaje vidljivo iznad, pop-up ima samo X | drugi čip bi pokazivao isti broj dva puta, a zaglavlje huba nije U1-ov fajl |
| Veliko dugme pop-upa | cijela širina ladice | `UiCoinPrice` L (360 × 132), napomena lijevo | `UiCoinPrice` nema veličinu cijele širine (U0b) |
| Bina cvijeta | 2 sloja (Blossom) | pečena pozadina `flower_bg/<sezona>/<cvijet>_t<n>.png` + cvijet iz igre | pozadina već nosi zrake i prsten (U5), drugi sloj nije trebao |
| Dijelovi kartice | svi slojevi mockupa | jedan atlas po sezoni (`pack_season_parts.py`); mjesec = 8 faza pečenih iz motiva | pravilo 1 (jedan PartMotion, jedan draw po kartici) |
| Tekst „One-time · yours to keep" | mockup (info naljepnica, potvrda) | isto | tekst je iz odobrenog mockupa; `shop_open_smoke` zabranjuje tu frazu samo u svojstvima čvorova (stari Shop v2), a naljepnica je nacrtana. Vidi *Za UZ* |
| N-25 | — | opis ~107 znakova | Play Console dozvoljava do 4000; tekst je iz plana od riječi do riječi |

## Testovi

Sve headless, `--audio-driver Dummy`, jedan Godot, kroz kapiju čuvara; smokeovi `smoke-all.ps1 -CleanSave -Workers 1`,
APPDATA = prazna kopija (pravi save netaknut).

| Šta | Rezultat |
|---|---|
| GUT, cijeli (`gut_cmdln`, prazna APPDATA) | **751 / 751**, 11566 asserta (uključujući novi `test_season_shop_states`: 7 / 7, 66 asserta). Drugi run u istoj APPDATA: 749 / 751 — tokeni IAP testova iz prvog runa, vidi #338; treći na praznoj: 751 / 751 |
| Svoji smokeovi | `season_shop_list` (stanja kartica, lista iz `list_defs`, fokus, ambijent), `season_sheet` (pop-up: rast, čipovi, T1–T3, kupovina, X / Esc, visina ladice, Reduce motion, hub: Open on Home, umjetnost na Homeu bez ulaska u Shop), `touch_scroll_seasons` (pravi dodir `TouchDrive`, `InputEventScreenTouch`: skrol ne kupuje, tap na puštanje) — svi **PASS** |
| Mješoviti Shop / hub / sezone (§ 5.3), prvi krug (40) | 39 PASS; `low_ram_atlas` pao → #336 i #337 ispravljeni |
| Poslije ispravki (27) | **27 / 27**: low_ram_atlas, season_shop_list, season_sheet, touch_scroll_seasons, hub_prewarm, shop, shop_open, shop_nav, shop_shell, season_iap, ads_only_design, coin_offers, iap_off, ember_fen, text_clip_audit, rarity_marks, rarity_colors_home, plant_frame_fit, touch_scroll, meta_hub, meta_hub_flow, reduce_motion, fixes_1016, audio, premium_motif, season_sync, season_home |
| Ostali iz prvog kruga (zeleni, kod koji ih dira nije mijenjan poslije) | season_meadow, season_kit_all, season_inventory, season_ready, season_unlock, season_run, home_field_overlay, field_pip_walk, field_harvest, field_pip_life, field_ready_cue, swipe_snap, camp_season_link, home_layout, level_path_swipe, meadow_trophy |
| Poslije #339 (skrivanje liste na RenderingServeru, 12) | **12 / 12**: season_sheet (lista sakrivena, ambijent stoji pa se vraća), shop_shell, season_shop_list, touch_scroll_seasons, shop_open, low_ram_atlas, hub_prewarm, reduce_motion, text_clip_audit, season_iap, shop_nav, meta_hub_flow |
| Reduce motion | `season_sheet` (otvaranje / zatvaranje × 0,55: otvoren za 147–185 ms; polje i bina odmah T3, bez `bloom_step`), `reduce_motion_smoke` PASS, bench s `MM_RM=1` (ispod) |
| Pravi dodir | `touch_scroll_seasons_smoke` (TouchDrive) PASS; `touch_scroll` PASS |
| Medaljon plaćenih tema | `premium_motif_smoke` PASS (Home kartica, Camp, Journal, plijen) |
| Slike ekrana | nisu napravljene: prozori nisu dozvoljeni (pravilo vlasnika), headless nema renderer za PNG. Komanda za kasnije je u *Za UZ* |

## FPS

Headless (`redesign-bench.ps1 -Check -Script res://scripts/dev/redesign_real_seasons_bench.gd`), znači **samo CPU
glavnog threada**, debug build, laptop pod opterećenjem (druge sesije). Frejm headless ima pod ~6,9 ms, pa medijan
6,90 znači „nema dodatnog rada"; maksimumi su bučni (lista bez ikakve radnje: do 105 ms), zato A/B ide naizmjenično,
svaka grupa svoj proces. GPU brojke (budžet liste ≤ 4,92 ms GPU, pop-up 3,64) traže prozor — nisu mjerene.

**Swipe Homea na novu sezonu (prvo crtanje livade, zadatak: bilo 10–27 ms)** — 4 procesa off / on / on / off, po 6 swipeova:

| | prvi frejmovi swipea (medijan) | max | crtanje iz keša | najduži korak pripreme |
|---|---|---|---|---|
| bez pripreme (`prep_enabled = false`) | 12,97 / 21,43 ms | 25,5 / 36,7 | 0 pogodaka, 8 promašaja | — |
| s pripremom (U1) | **7,32 / 8,89 ms** | 28,2 / 39,2 (šum) | 4 pogotka, 0 promašaja | 0,41 / 0,53 ms (budžet 2,5) |

Medijan frejma swipea je isti (6,9, pod). Polazište koordinatora (4,9 ms) je GPU mjerenje s prozorom — nije uporedivo s ovim.

**Shop › Seasons (3 ponavljanja)**

| Grupa | Rezultat |
|---|---|
| Lista: miruje / skrol / dno (medijan) | 6,90 / 6,90–7,72 / 6,90 ms (pod); ambijent 22 čestice (≤ 24) |
| Pop-up pripremljen: frejm tapa | **5,2–7,5 ms**; rast medijan 6,9; otvoren miruje 6,9 |
| Pop-up nepripremljen (`popup_cold`, rezerva u frejmu tapa) | 138–376 ms → zato priprema u hubu (pravilo 14) |
| Zatvaranje: frejm tapa, `visible` (prije #339) | 10,6 / 13,8 / 17,0 / 62,9 / 18,4 / 14,1 ms |
| Zatvaranje: frejm tapa, RenderingServer (#339) | **6,64–6,92 ms** (svih 6) |
| Cvijet (čip / tier) | tap čipa 7,8–22 ms (pojedinačni skokovi i u mirovanju), zamjena medijan 6,9; tier 4,1–7,2 ms |
| Reduce motion (`MM_RM=1`) | lista 6,9 (max 7,4 u čistom ponavljanju), pop-up tap 6,6–6,9, zatvaranje 8–14, cvijet medijan 6,9 |

**Priprema u hubu (pravilo 12, sonda koraka po imenu)**

| | prije | poslije |
|---|---|---|
| Korak gradnje kartice (max) | 25,5 ms (`_load_flowers`: dekodiranje u glavnom threadu) | **≤ 3,2 ms**; gradnja Seasons = samo 8 × `_add_card` |
| Gradnja Shopa ukupno | 418 ms, 33 koraka preko 2,5 ms | 126 ms, 10 preko (Looks `_add_cosmetic_card` 34–46 ms nije U1) |
| Pop-up: učitavanje pozadina bine | 16–21 ms po koraku | ~0,2 ms (thread) |
| Mali RAM: najduži komad / preko budžeta / pregledi Looksa | 60,8 ms / 25 / 17,7 s | 7,6 ms / 4 / 8,3 s |
| Normalan RAM: Shop potpuno spreman (umjetnost + pop-up + prvo crtanje) | — | 13,4 s poslije huba; najduži komad 9,6 ms |

Ostatak preko 2,5 ms u pripremi pop-upa (jednom po sezoni, u mirnim frejmovima, hub poslije njih pauzira):
`field_scene` ~10 ms (recept livade), `_apply_season` ~5 ms, prvo pravljenje pop-upa ~6–9 ms. Dijeljenje tih
koraka je sljedeći korak ako ih telefon osjeti.

## Za katalog (rezervisani brojevi #330–339)

Prijedlozi za `greske-katalog.md` (UZ ih upisuje; ovaj paket ne dira zajedničke docove).

**#330 — potklasa ne smije ponoviti `const` / `var` roditelja: „The member "X" already exists in parent class"**
- Simptom: `season_sheet.gd` (extends `ShopSheet`) ne prevodi; svaki fajl koji ga učita pada.
- Uzrok: `const CLOSE_D := 107.0` u potklasi, a `ShopSheet` već ima `CLOSE_D := 96.0`. GDScript 4 ne dozvoljava
  zasjenjivanje člana roditelja (ni `const`, ni `var`, ni signala).
- Rješenje: drugo ime (`X_D`).
- Prevencija: prije pisanja potklase zajedničke baze (U0a `ShopSheet`, `ShopCard`, `ShopPage`) pogledaj
  `grep -n "^const\|^var\|^signal" <roditelj>.gd`. Headless provjera prevođenja odmah poslije pisanja.

**#331 — petlja koja čeka čuvara s ograničenim brojem pokušaja pokrene Godot i bez dozvole**
- Simptom: pomoćna skripta je čekala `ok_godot` u `for i in $(seq 1 240)`, pa poslije sat vremena izašla iz
  petlje i pokrenula Godot iako je čuvar i dalje govorio „ne" (rezervacija integracije).
- Uzrok: kraj petlje je značio „idi dalje", ne „odustani".
- Rješenje: čekanje bez roka (`while true`) i provjera još jednom neposredno prije starta. Ako treba rok:
  poslije roka **izađi s greškom**, nikad ne pokreći.
- Prevencija: svaka kapija ima samo dva izlaza: „dozvoljeno" ili „greška"; nema trećeg puta.

**#332 — PowerShell `-File` + lista za `[string[]]` parametar stiže kao jedan string**
- Simptom: `powershell -File redesign-bench.ps1 -Groups swipe_off,swipe_on` pokrene **jedan** proces s
  `MM_ONLY=swipe_off,swipe_on`; A/B dijeli keš i mjerenje „prije" nije čisto.
- Uzrok: kod `-File` PowerShell ne parsira zarez kao niz.
- Rješenje: `powershell -Command "& 'scripts/redesign-bench.ps1' -Groups 'swipe_off','swipe_on'"`.

**#333 — korijen manifesta pečenja dijeli folder s drugim slikama: provjera zastarjelih ruši pečenje ili `--prune` briše tuđe**
- Simptom (spriječen): `seasons.json` je imao `out` = `assets/ui/redesign/seasons`, a u isti folder `pack_season_parts.py`
  piše atlase kartica (`cards/<sezona>/parts.png`). Puno pečenje bi ih proglasilo zastarjelim (N-35).
- Rješenje: `out` = `assets/ui/redesign/seasons/flower_bg` (putanje u igri iste).
- Prevencija: jedan manifest = jedan korijen koji niko drugi ne puni.

**#334 — prekinut pozadinski lanac (spavanje / restart laptopa) ostavi Godot siroče, a izlaz lanca laže**
- Simptom: `bash: fork: retry: Resource temporarily unavailable`, PowerShell izlaz 127, a Godot `--import`
  iz pečenja je nastavio sam i završio.
- Rješenje: ponovi idempotentan korak (pečenje + uvoz) i vjeruj samo završnom redu (`REDESIGN BAKE OK`),
  ne izlaznom kodu lanca. Prije ponavljanja provjeri da nema procesa iz svog worktreeja (`Win32_Process`, putanja).

**#335 — smoke pretpostavi „Reduce motion = odmah", a spec kaže „× 0,55"**
- Simptom: `season_sheet_smoke` pao: „pop-up should open at once" poslije 3 frejma.
- Uzrok: spec Seasons § 7 — ulaz / izlaz pop-upa je isti put × 0,55 (`UiMotion.dur`), samo polje i bina idu odmah na T3.
- Rješenje: test čeka stanje (`SmokeWait.until(is_fully_open)`), pa provjerava T3 i tišinu (`bloom_log` prazan).
- Prevencija: prije RM provjere pročitaj tabelu Reduce motion u specu ekrana; „odmah" vrijedi samo gdje piše.

**#336 — crtanje ispod pokrivača pomjeri CIJELU stranicu huba: u malom RAM-u pregledi Looksa traže atlase već na Homeu**
- Simptom: `low_ram_atlas_smoke`: „Home: only the equipped skin classic should have an atlas, also: frost" (i „lantern" poslije runa).
- Uzrok: pop-up sezone (dijete školjke Shopa) se prvi put crta ispod pokrivača huba (`draw_under_cover`, pravilo 14).
  Hub za to pomjeri cijelu stranicu Shopa na mjesto Homea; Shop je otvoren na Looksu, pa `ItemPreview.near_hub_page`
  vidi kartice skinova „na ekranu" i u malom RAM-u (D1) zatraži njihove atlase (~24 MB).
- Rješenje: `shop_page_seasons.prewarm_step` u `LowRamMode` preskoči crtanje ispod pokrivača (gradnja i priprema
  livade ostaju). Telefon s malo RAM-a plati prvo crtanje pop-upa pri prvom tapu.
- Prevencija: `draw_under_cover` na dijelu stranice koja nije trenutna = cijela stranica je na ekranu za sve što
  gleda globalni rect. Poslije svakog novog pokrivača pusti `low_ram_atlas_smoke`.

**#337 — korak gradnje dekodira PNG u glavnom threadu: 6–25 ms po koraku, a Looks iza njega kasni sekundama**
- Simptom: hub u malom RAM-u: komad pripreme Shopa do 60,8 ms, 25 preko 2,5 ms, 133 preskočena frejma; pregledi
  Looksa tek 17,7 s poslije starta, pa `low_ram_atlas_smoke` („no Shop skin previews found in the hub").
- Uzrok: kartica sezone je u 3 koraka gradnje učitavala `back.png`, `front.png`, atlas dijelova i 6 cvjetova
  (`load()` = dekodiranje u glavnom threadu), pop-up 18 pozadina bine po 3 u koraku. Školjka gradi stranice redom
  (Seasons prva), pa je svaki skup korak gurao Looks unazad (pauza poslije skupog komada, `PREWARM_MAX_SKIP`).
- Rješenje: gradnja ima samo `_add_card` (8 koraka, kao stara stranica 4); teksture se traže u threadu
  (`BackgroundLoad.request`, `FlowerAssets.prefetch`) u `prewarm_step` (školjka ga zove tek kad su sve stranice
  izgrađene), korak čeka thread bez rada (`load_threaded_get_status`) i tek onda slaže čvorove. Isto za `flower_bg`.
  Rezerva u frejmu tapa ne vrti petlju nego čeka kroz `load_threaded_get`.
- Mjerenje (sonda koraka, headless): korak kartice max 25,5 → 1,6 ms; gradnja Shopa 418 → 126 ms; mali RAM:
  max komad 60,8 → 7,6 ms, preko budžeta 25 → 4, pregledi Looksa 17,7 → 8,3 s.
- Prevencija: u koraku gradnje nema `load()` teksture koja nije u kešu; izmjeri svaki korak po imenu (sonda koja
  sama vodi `_build_steps` i `prewarm_step`) prije nego što se kaže „≤ 2,5 ms".

**#338 — GUT na ponovo korištenoj APPDATA kopiji: IAP testovi tokena padnu drugi put**
- Simptom: drugi puni GUT u istoj scratch APPDATA: 749 / 751; `test_iap_grant.test_loot_burst_token_grants_once`
  i `test_iap_billing_flow.test_consumable_consumes_and_grants_once_per_token` („tok-burst", „tok-lb" već dodijeljen).
- Uzrok: prvi GUT je sačuvao `player_save.json` s tokenima testa (`record_granted_purchase_token`); drugi ga učita.
  Nije greška koda (prvi i treći run na praznoj kopiji: 751 / 751).
- Rješenje: svaki puni GUT na praznoj APPDATA kopiji (kao `smoke-all -CleanSave`).
- Prevencija: helper koji pali GUT pravi novu praznu APPDATA kopiju po runu; testovi tokena mogu koristiti
  jedinstven token po runu (vlasnik testova IAP-a, ne U1).

**#339 — `visible = true` na listi ispod pop-upa ponovo crta cijelo podstablo u frejmu tapa „zatvori"**
- Simptom: bench: frejm tapa „zatvori" 10–63 ms, a otvaranje 5–7 ms (headless, CPU).
- Uzrok: pravilo 5 je sakrilo listu s `under.visible = false` (U0a `ShopSheet._hide_under`). Godot pri
  `visible = true` zove `queue_redraw` na svakom CanvasItemu podstabla: 8 kartica, okviri, umjetnost, dugmad,
  i to u frejmu tapa (pravilo 6).
- Rješenje (samo `SeasonSheet`, override): skrivanje na RenderingServeru
  (`RenderingServer.canvas_item_set_visible(under.get_canvas_item(), false)`); lista zadrži komande crtanja i
  vrati se bez `_draw`. Ambijent liste (CPU čestice) stranica pauzira sama (`under_paused`). A/B naizmjenično:
  `visible` 10,6–62,9 ms, RenderingServer 6,64–6,92 ms (pod frejma), 6 / 6.
- Prevencija: za veliko podstablo koje se samo privremeno pokriva ne koristi `visible`; ostali sheetovi U0a imaju
  isti put — UZ može prenijeti override u `ShopSheet` (njihov fajl), ako se i tamo izmjeri.

## Za UZ

**Tuđi fajlovi koje je U1 dirao (dogovoreno s koordinatorom):**
- `scripts/ui/shop_screen.gd` (U0a): `get_season_card` vraća `SeasonShopCard` preko stranice
  (`season_card_for_sku`). Izuzetak od § 5, odobren 2026-12-29. Ostatak fajla netaknut.
- `scripts/dev/shop_open_smoke.gd` (U0a): blok sezona — broj kartica iz `list_defs()`, `flower_count() == 6`,
  jedno dugme, `get_name_text`; nova izričita provjera da Ember Fen nije na listi dok je zaključan za test
  (da se broj kartica ne pomjeri neprimjetno). Kad se Ember otključa, kartica se sama pojavi i broj prati listu.
- `scripts/ui/season_stage.gd` (Home): samo `_warm_neighbours` (priprema livade susjedne sezone u komadima).
  Plan § 6.4 navodi `season_field*.gd` / `season_backdrop*.gd`; ovo je jedina kuka koja priprema crtanje na
  Home kartici, a zadatak je izričito tražio da swipe ne plaća prvo crtanje. Home polje izgleda isto.

**Za spajanje:**
- `.uid` fajlovi koje je `--import` napravio za tuđe skripte bez `.uid` u repou (`audio_burst_bench`,
  `build24_home_capture`, `build24_pip_gift_capture`, `cosmetics_3_capture`, `ui_redesign_capture`,
  `test_audio_voices`) nisu commitani — to nije U1. UZ ih može dodati jednim commitom.
- Tekst „One-time · yours to keep" / „Free · yours to keep" je iz odobrenog mockupa (info naljepnica,
  napomena u pop-upu). `shop_open_smoke` u `REMOVED` zabranjuje „yours to keep" i „one-time" (odluka
  Shop v2, build 22), ali gleda samo svojstva čvorova, pa nacrtan tekst ne vidi. Ako vlasnik želi i dalje
  bez tih fraza: `UiSeasonShop.S_ONE_TIME`, `S_FREE_KEEP` i napomena u `season_sheet_buy.gd` (jedna linija svaka).
- N-25: isti tekst je u `docs/06-production/play-console-sutra.md`; u Play Console ga upisuje vlasnik.
- Art: `flower_bg` 144 slike + 8 atlasa kartica = **6,23 MB** uvezenih tekstura (Lossless), ispod procjene U5
  (7,16 MB). Ember Fen pozadine su unutra (sezona je spremna, samo zaključana).
- Slike na 6 omjera (`scripts/screen-matrix.ps1`, Shop › Seasons i otvoren pop-up) i GPU mjerenje (budžet lista
  ≤ 4,92 ms GPU, pop-up 3,64) traže prozor; dok vlasnik ne dozvoli prozore, FPS ovdje je samo CPU (headless).
  Kad prozori budu dozvoljeni: `.\scripts\redesign-bench.ps1 -Script res://scripts/dev/redesign_real_seasons_bench.gd -Groups "seasons_list,season_popup,blossom"`.

## Popravke reviewa (N-53, N-58–N-62) — 2026-12-31

Izvor: `docs/06-production/sljedeci-build/review-bug-security.md` (`claude/review-bug-sec-e13111` @ `665bca5`),
§ 2g, tabela N-58–N-62 i U1 dio N-53. Grana `claude/fix-u1-review` od integracije `2be1d5d` (U1 spojen u
`8037bd2`), nije pushana. Commit: isti commit kao ova sekcija
(`git log --oneline -1 -- docs/04-experience/ui-redesign/ugradnja/u1-seasons.md`).

### Urađeno

| Nalaz | Popravka | Fajl |
|---|---|---|
| **N-58** dugme kupovine u pop-upu okida na dodir | `buy.action_on_release = true` (O2, kao X, čipovi i tierovi). Prst koji sklizne s dugmeta ne radi ništa. | `shop/season_sheet_buy.gd` |
| **N-59** zatvaranje ne otkaže potvrdu | Stranica sluša `closing` pop-upa: `confirm_id` sezone se očisti, a osvježe se samo kartica te sezone i red pop-upa. Važi za X, Back, Esc, skrivanje taba i odlazak sa Shopa. | `shop/shop_page_seasons.gd` |
| **N-60** poruke kupovine se ne crtaju | Red pop-upa crta pilulu statusa (ista kao `ShopCard._draw_status`) na mjestu napomene. Sljedeći tap ili druga sezona je skloni. | `shop/season_sheet_buy.gd` |
| **N-61** pregled uzme Pipov nalaz | `_find_allowed()` vraća `false` kad je `preview_tier > 0`. Nalaz poslije runa ostaje Homeu. | `ui/season_field.gd` |
| **N-62** priprema zaglavljena između dvije sezone | Jedan izvor: `_prep_id` prati fokus i dok je pop-up otvoren, a `prewarm_step` priprema isti `_prep_id`. Poslije zatvaranja se kartica u fokusu ponovo priprema ako je pop-up pokazao drugu sezonu. `_process` stranice radi samo dok ima posla (`_needs_process`): otvoren pop-up ga ugasi, zatvaranje, skrol, fokus i ulaz ga pale. | `shop/shop_page_seasons.gd` |
| **N-53** (U1) nepreuzeti zahtjevi pozadina | Kad priprema pređe na drugu sezonu, njeni zatraženi a nepreuzeti PNG-ovi idu u red (`_bg_orphans`). `take_orphans()` ih preuzme čim thread završi i pusti ih, najviše 6 po pozivu. Zove ga svaki korak pripreme i `_process` stranice. Povratak na tu sezonu ih uzme nazad bez novog zahtjeva. Pri brisanju pop-upa se puste gotovi, a oni u threadu ostaju `BackgroundLoad._drain`-u. | `shop/season_sheet.gd` |

**Kako je N-62 potvrđen (tajming test prije popravke):** `season_sheet_review_smoke` korak 4 na starom kodu
(`2be1d5d`):
- lista stane na A, priprema dođe do koraka 8–10;
- skrol na C i tap na B prije 0,25 s;
- fokus pređe na C dok je pop-up otvoren;
- zatvaranje, a „hub" zove `prewarm_step` svaki frejm.

Rezultat: poslije 240 frejmova pop-up **nije spreman** za C, priprema stoji na „lantern_meadow step 1"
(A i C jedno drugom vraćaju korak na 0), a `_process` stranice radi i ispod otvorenog pop-upa.

### Odstupanja i odluke

- **N-59 nije `flow.cancel_confirm()`.** Prva verzija ga je zvala u `SeasonSheet.close()`. A/B: sam
  poziv `close()` je trajao **11–12,5 ms**, sve u frejmu tapa X, jer `changed` osvježi cijeli Shop (`refresh_shop`, sve stranice). To bi
  poništilo #339 (cijeli frejm tapa X 6,6–6,9 ms). Sada stranica sama očisti `flow.confirm_id` (javno polje U0a; fajl
  `shop_purchase_flow.gd` nije diran) i osvježi jednu karticu. Tajmer potvrde ostaje, ali ništa ne radi,
  jer `_on_confirm_timeout` traži isti `confirm_id`. Ako je potvrda neke druge stavke (ne bi smjelo biti, jer
  otvaranje pop-upa otkazuje potvrdu), ide stari `cancel_confirm()`.
- **N-61: `_life_allowed` nije mijenjan** (review kaže „vjerovatno"). Pipov život u pregledu (divljenje,
  kihanje, sezonski rekvizit) je dio odobrenog mockupa. `PipFieldLife` ne čita i ne piše GameState, pa ne
  uzima ništa Homeu.
- **N-58, zvuk u stanju „fali coina":** van liste dugme s `action_on_release` pusti `ui_tap` na pritisak, a
  odbijen tap pusti `ui_denied` na puštanje. Dva zvuka, isto kao dugme u pregledu traka (U3b,
  `boost_track_sheet.gd`). `ShopBuyButton` je U0a fajl, pa ga ne diram. Ako treba jedan zvuk, to je
  `_tap_sound()` za `_DENIED` stanja u `ShopBuyButton`.
- **N-62, najskuplji korak poslije zatvaranja:** novi kod stvarno pripremi C, pa plati uobičajenu pripremu
  (gradnja polja, 4,4–7 ms headless, hub poslije njega preskoči frejmove). Stari kod je stajao na koracima
  0/1 (≤ 6 ms), ali je sljedeći tap plaćao punu pripremu u frejmu tapa (115–211 ms).

### Testovi

| Test | Rezultat |
|---|---|
| `season_sheet_review_smoke` (novi: N-59, N-60, N-61, N-62, N-53, Back u hubu) | **OK** na popravci. Na starom kodu (`2be1d5d`) pada svaki nalaz: N-59 jedan tap na karticu poslije zatvaranja **kupi** sezonu; N-60 red ne crta poruku i tap je ne skloni; N-61 pregled uzme nalaz i Pip ga drži; N-62 kao gore; N-53 **12 od 18** zahtjeva sezone A nikad preuzeto |
| `touch_scroll_seasons_smoke` korak 6 (N-58, pravi `InputEventScreenTouch`) | **OK**: prst koji sklizne s dugmeta ništa, pritisak sam ništa, puštanje naoruža, drugi tap kupi (wallet 0). Na starom kodu klizanje naoruža potvrdu, a sam pritisak poslije toga već kupi |
| `test_season_shop_states.gd` (2 nova GUT testa: N-58, N-60) | oba prošla u punom GUT-u ispod |
| Back sa otvorenim `SeasonSheet`-om | korak 6 novog smokea, u hubu, isti događaj kao `back_button_smoke` (`NOTIFICATION_WM_GO_BACK_REQUEST` + `go_back_requested`): zatvori samo pop-up (akcija `screen`, Shop ostaje), otkaže potvrdu, ne kupi; drugi Back → Home. `back_button_smoke` (opšti `ShopSheet`) u mješovitom krugu |
| GUT, puni, svježi APPDATA | **844 / 844**, 12 469 asserta, 0 `SCRIPT ERROR` |
| Smokeovi `-CleanSave -Workers 1`, jedan po jedan (`smoke-all.ps1` s #241) | **21 / 21**: Seasons (`season_sheet`, `season_sheet_review`, `season_shop_list`, `touch_scroll_seasons`), Shop (`shop_shell`, `shop_open`, `shop_nav`, `season_iap`, `shop`, `iap_off`, `low_ram_atlas`, `hub_prewarm`), mješoviti (`reduce_motion`, `text_clip_audit`, `meta_hub_flow`, **`back_button`**, `touch_scroll`) i polje (N-61: `field_pip_holds_loot`, `premium_motif`, `season_home`, `field_pip_life`) |
| Kompajliranje svih dirnutih skripti | OK (0 loših) |

Reduce motion: popravke ne dodaju animaciju (pilula statusa je statična, kartica se vrati iz potvrde istim
`configure` kao i do sada); `reduce_motion_smoke` i RM korak `season_sheet_smoke` su zeleni.

### FPS / cijena u frejmu (headless CPU, A/B naizmjenično, 2 kruga)

| Mjereno | Stari kod `2be1d5d` | Popravka |
|---|---|---|
| `close()` pop-upa s naoružanom potvrdom | 0,69–0,76 ms (ali potvrda ostaje) | **0,91–1,07 ms** medijan (prva verzija s `cancel_confirm()`: 11,1–12,5 ms) |
| `close()` bez potvrde | 0,57–0,73 ms | 0,54–0,74 ms |
| tap prije pripreme (rezerva, s nepreuzetim zahtjevima) | 140–143 ms medijan | 128–133 ms medijan (šum ±100 ms u oba) |
| `take_orphans()` | — | ≤ 0,14 ms po pozivu |
| najskuplji korak pripreme poslije zatvaranja | ≤ 6 ms, ali priprema nikad ne završi | 4,4–7,0 ms, priprema završi za 20–62 frejma |

Sonda: `review_cost_probe.gd` (scratch, nije u repou), isti scenarij kao smoke.

### Za katalog (#460–#462; blok #330–339 je pun)

- **#460 · Bench `-s` skripta s direktnim imenom UI klase daje brojeve iz pokvarenog Shopa.**
  - Simptom: sonda je ispisala sva mjerenja i izašla s 0, a log ima ~800 `SCRIPT ERROR` (`tab_x0`,
    `season_state`, `price_font_px` „Nonexistent function"). Zatvaranje s potvrdom je pokazalo 0,5 ms,
    a pravo je 11 ms.
  - Uzrok: `UiShopV2.CONTENT_TOP` direktno u skripti pokrenutoj s `-s`. Kompajlira se prije autoloada,
    `ui_shop_v2.gd` padne na `IAPManager` (katalog #250) i ostane pokvaren cijeli run.
  - Prevencija: u `-s` sondama UI klase samo kroz `load()`. Prije nego što se brojevima vjeruje, broj
    `SCRIPT ERROR` u logu mora biti 0.
- **#461 · Zajednički „otkaži" (`flow.cancel_confirm`) košta osvježavanje cijelog Shopa u frejmu tapa.**
  - Simptom: N-59 popravka u `close()` je X tap pomjerila s 0,7 na 11–12,5 ms.
  - Uzrok: `changed` → `refresh_shop()` → `refresh()` svih stranica, sinhrono.
  - Prevencija: u frejmu tapa osvježiti samo ono što se promijenilo (jedna kartica), i izmjeriti A/B svaki
    poziv toka kupovine koji se doda u tap.
- **#462 · A/B novog testa na starom kodu: „Invalid call" prekine korutinu i sakrije ostale provjere.**
  - Simptom: na starom kodu je smoke stao na N-60 i N-53 (`drawn_status`, `has_orphans` ne postoje),
    pa se nije vidjelo pada li i N-53.
  - Prevencija: kuke koje dodaje popravka zvati uz `has_method()`, da test na starom kodu stigne do kraja
    i pokaže svaki pad.

### Za UZ

- Diran samo U1 kod: `season_sheet.gd`, `season_sheet_buy.gd`, `shop_page_seasons.gd`, `season_field.gd`
  (pregled, kao u U1), `touch_scroll_seasons_smoke.gd`, `test_season_shop_states.gd` i novi
  `season_sheet_review_smoke.gd`. Tuđi fajlovi nisu dirani.
- N-59 piše javno polje `ShopPurchaseFlow.confirm_id` (U0a) bez signala `changed`. Ako UZ želi API, to je
  jedna funkcija u toku kupovine („tiho otkaži za id"), pa stranica zove nju.
- Sitnice bez ID-a iz reviewa (§ U1) **nisu** rađene, jer nisu u zadatku:
  - provjera veličine i tipa JSON-a dijelova;
  - pozadine bine samo za indekse 0–5;
  - novi fokus briše `_bg_tex` i gradi polje u jednom koraku;
  - nedovršen `prep_state` u `season_backdrop.gd`;
  - besplatno otključavanje bez „✓ Yours";
  - `shop_open_smoke` broji kartice istom funkcijom koja gradi listu.

  Jedna je usput pokrivena: kupovina iz pop-upa sad provjerava `wallet_coins` (N-58 korak, wallet 0).
