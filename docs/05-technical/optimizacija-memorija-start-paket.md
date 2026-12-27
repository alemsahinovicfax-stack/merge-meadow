---
type: tehnicko
status: aktivan
milestone: M8
tags: [tehnicko, performanse, memorija, start, paket, build-24]
povezano:
  - performanse
  - paket-i-performanse
  - greske-katalog
  - scope-i-granice
ai_sažetak: "Build 24: memorija, start i paket izmjereni; izgled i ponašanje nepromijenjeni. Glyph keš Nunita je ~22 MB tekstura + 17 MB CPU (ne 203 MB), Pip atlasi Shopa ~37 MB na Homeu. Primijenjeno: susjedne stranice huba u threadu (prvi frejm huba −20 %), S1 i S2 (paket −0,57 MB). Veće uštede memorije mijenjaju ponašanje i čekaju odluku vlasnika (§ 8)."
---

# Optimizacija memorije, starta i paketa (build 24)

Grana `claude/opt-mem-start-pkg-33cc01` iz `claude/build24-integration` (`a483b75`). Polazište: mjerenje build 23 na
grani `claude/package-perf` ([[06-production/build-23/paket-i-performanse|paket-i-performanse]], `6828eb6`).
Cilj iz [[performanse]]: RAM < 150 MB (Godot profiler = static memorija), cold start < 3 s. Granica: vrijeme frejma
(`_process`, `_draw`, draw pozivi) radi sesija „Optimizacija FPS-a cijele igre" — ovdje samo zapisano (§ 9).

> Sve je mjereno na laptopu dok su druge sesije držale CPU na **100 %** (9–14 Godot procesa, Gradle, Edge).
> Memorija i broj čvorova ne zavise od opterećenja i pouzdani su. **Vremena su napuhana 5–50×**: prazan Godot
> projekat treba 109–176 s do prvog frejma. Zato se vremena porede samo A/B, naizmjenično, u istom satu.

## 1. Sažetak

| Šta | Prije (build 24, `a483b75`) | Poslije (ova grana) | Commit |
|---|---:|---:|---|
| Hub: od `_ready` do prvog frejma (A/B, 3 + 3, pod opterećenjem) | 13,07 s (11,3–14,3) | **10,49 s** (10,2–10,8), −20 % | `802b45e` |
| Hub: do smirenog huba (sve stranice gotove) | 18,3 s | **14,6 s**, −20 % | isti |
| CPU vrijeme Godota za cijeli start (isti A/B) | 28,7 s | 28,4 s (isto) | — |
| AAB: nekorišten `lane_background.png` (S1) | — | −0,11 MB | `5eeafe2` |
| AAB: branding slike van PCK-a (S2) | — | −0,46 MB (provjereno exportom, § 7.2) | `4be1385` |
| AAB ukupno (build 22 na Playu → ova grana) | 72,83 MB | 72,71 MB (s build 23 + 24 sadržajem) | — |
| Memorija tekstura Home / run / Arena | 104 / 116 / 117 MB | **isto** — veće uštede mijenjaju ponašanje → § 8 | — |
| Static memorija Home / run / Arena | 152 / 140 / 155 MB | isto | — |

- **Izgled se nije mijenjao:** nijedna izmjena ne dira crtanje, font, teksture ni raspored, pa slike prije / poslije
  nisu potrebne (font je izmjeren, ali nije mijenjan — § 3.2).
- **Ponašanje:** igrač na startu vidi isti hub, s istim stranicama spremnim prije prvog frejma; samo se dio učitavanja
  radi u threadu dok glavni thread gradi Home.
- Cilj „RAM < 150 MB" (static) je na Homeu i Areni **malo prekoračen** (152 / 155 MB). Static spuštaju D3
  (glyph keš, −19 MB u runu) i U1 (vrh pri ulasku u run); D1 / D2 štede memoriju tekstura (~32 MB), ne static —
  § 8. Cilj „paket < 80 MB" je ispunjen (72,7 MB AAB).
- Hipoteza iz zadatka („glyph keš Nunita, 321 tekstura, 203 MB") je **pogrešno brojanje**: stvarno je 31–32
  teksture, ~22 MB u memoriji tekstura (+ ~17 MB kopija u RAM-u). Najveći pojedinačni trošak je 6 Pip atlasa
  (~37 MB), od kojih 5 služi samo Shopu.

## 2. Kako je mjereno

- **Bench** `game/scripts/dev/startup_memory_bench.gd` (prenesen s `claude/package-perf`, popravljen): hub i run u
  SubViewportu 1080 × 1920 (= telefon 1080 px širine, oversampling 1), čist save, prozor van ekrana, bez zvuka.
  Faze: prazno → boot huba → Home 6 s → run 12 s → povratak u hub na Arenu → sipanje.
  - `MM_TEX=1`: popis tekstura po fazi. Novo: glyph keš fonta se broji po **jedinstvenoj slici** (ranije se brojala
    svaka varijacija, a 28 keševa dijeli 4 skupa glifova — § 3.2), statički kešovi se nalaze sami (svaka
    `static var` iz učitanih skripti), prolazi se i kroz pomoćne objekte skripti i meta podatke čvorova.
    `MM_FONT_DETAIL=1` ispisuje svaki keš posebno.
  - `LOAD` redovi: kad je koja stranica huba izgrađena i koliko je tada memorije.
- **`scripts/package-analysis/run_bench.ps1`**: CPU vrijeme se čita s pravog Godot procesa (dijete `_console.exe`
  omotača — ranije je bilo 0), vrh RAM-a procesa, prosječno opterećenje laptopa tokom mjerenja; `-Game` pokreće
  pravu igru (glavna scena = hub) umjesto bench skripte, `-Env` dodaje varijable za A/B.
- **`game/scripts/dev/mem_probe.gd`**: mali pokusi bez huba (glyph keš po veličini, ponovno crtanje glifova,
  backbuffer `clip_children`, kako renderer broji LA8 teksture).
- **Start igre:** prava igra (`run_bench.ps1 -Game`) s privremenim oznakama vremena (`print` s
  `Time.get_ticks_usec()`) u 11 autoloada i hubu. Oznake **nisu commitane**; ubacivale su ih dvije Python skripte
  iz scratch foldera sesije i vraćene su `git checkout`-om prije svakog commita.
- **Paket:** `scripts/package-analysis/aab_table.py` (kategorije, komprimovano), `aab_diff.py` (razlika dva AAB-a po
  fajlu), `dex_pkgs.py`, `unused_assets.py`, `ogg_info.py`. UNCHECKED AAB je potpisan Godotovim **debug**
  keystoreom (`android-export.ps1 -Preset Aab -NoGate`) — veličina ista, a na Play ne može.

## 3. Memorija

### 3.1 Gdje je memorija (bench `b0_full_tex`, čist save, 1080 × 1920)

| Faza | Teksture (renderer) | Static (vrh) | Video | Čvorova |
|---|---:|---:|---:|---:|
| prazno (engine + autoloadi) | 15,9 MB | 46,8 (79,2) MB | 22,0 MB | 29 |
| Home (smiren, sve stranice huba žive) | 104,1 MB | 152,3 (181,3) MB | 120,7 MB | 3 017 |
| run (country_bloom, 12 s) | 115,9 MB | 139,5 (204,6) MB | 129,3 MB | 397 |
| Arena (povratak iz runa + sipanje) | 117,3 MB | 154,7 (204,6) MB | 133,9 MB | 3 204 |

Build 23 (package-perf) je imao Home 92,7 / run 104 / Arena 107 MB tekstura. Build 24 je +11 MB; to se poklapa s
dva Pip atlasa više (6 umjesto 4 na Homeu, +8 MB sirovo ≈ +10,7 MB u brojaču; kozmetika 2, katalog #126), ali po
izvoru nije raščlanjeno.

**Raščlamba tekstura na Homeu** (popis `MM_TEX=1`; renderer broji svaku teksturu ~1,33× sirove veličine — provjereno
na `ImageTexture` LA8 bez mipmapa u `mem_probe.gd`, kao da ima mipmape; zato kolona „u brojaču"):

| Šta | Sirovo | U brojaču (≈ × 1,33) | Napomena |
|---|---:|---:|---|
| Engine na praznoj sceni | — | 15,9 MB | default teksture, isto u svakoj fazi |
| **Pip atlasi** (1 × 1024 × 2048 + 5 × 1024²) | 28,0 MB | ~37 MB | `UiPip._atlas` (static); 5 od 6 su pregledi u Shopu (§ 3.3) |
| **Glyph keš Nunita** (31 tekstura) | 16,6 MB | ~22 MB | + ista kopija slike u RAM-u (static); § 3.2 |
| Cvijeće (52 × 256²) | 13,0 MB | ~17 MB | svih sezona, za karte u Journalu / Campu / Areni |
| Ostalo (chrome ikone, naslov Albuma, `seed.png`, keš `arena_chip_bake`, wardrobe…) | 5,8 MB | ~8 MB | nijedna grupa > 1,4 MB |
| **Zbir** | 63,4 MB | **~100 MB** | od 104,1 MB koje javlja renderer |

U runu: atlasi ostanu svih 6 (5 nevidljivih = 24 MB sirovo), glyph keš 32 teksture (18,6 MB), + `pickup_fx_atlas`,
grmovi, prepreke. U Areni: kao Home + Muncher rig 1024 × 840 (3,3 MB) + keš chipova.

**Static memorija** (Godot profiler, cilj < 150 MB) — šta je u njoj, provjereno pokusima:
- skripte i scene huba (5 stranica, ~3 000 čvorova) i run/loot scena koje drži `SceneRouter` (namjerno, katalog #78:
  povratak iz runa 8–10 s bez toga);
- CPU kopija glyph keša (16,6–18,6 MB; `clear_size_cache` u pokusu spusti static za 18,8 MB). Pip atlas ne drži
  svoj `Image` (u keš ide samo `ImageTexture`);
- `clip_children` na GLES3 **ne** troši backbuffer (izmjereno: 0 MB) — nije kandidat.

### 3.2 Glyph keš fonta Nunito (hipoteza iz zadatka — ispravljena)

**Stari broj (203 MB, 321 tekstura) je dvostruko brojanje.** `UiStage.font()` za svaku kombinaciju težine i
razmaka pravi `FontVariation`; one s istom težinom su „povezane varijacije" (`FontFile.find_variation`) i **dijele
iste teksture glifova**. Bench je sabirao svaku varijaciju: 28 keševa, a stvarno postoje 4 skupa glifova
(bez koordinata + `wght` 700 / 800 / 900). Novi popis broji svaku sliku jednom (`get_instance_id`).

| Faza | Jedinstvenih tekstura | Dimenzije | Sirovo (CPU = GPU) | U brojaču tekstura |
|---|---:|---|---:|---:|
| Home | 31 | 9 × 256², 19 × 512², 3 × 1024² | 16,6 MB | ~22 MB |
| run / Arena | 32 | 9 × 256², 19 × 512², 4 × 1024² | 18,6 MB | ~25 MB |

Po težini (Arena): **900 — 21 veličina, 14,6 MB**; 800 — 7 veličina, 2,4 MB; 700 — 4 veličine, 1,6 MB.
Tekstura po veličini fonta: `max(size × 8, 256)` zaokruženo na stepen dvojke, najviše 1024 → do 32 px = 256²,
33–63 px = 512², od 64 px = 1024² (LA8). Najskuplje su 4 velike veličine po 2,67 MB u brojaču: **80** (ime sezone na
Homeu, `ui_home_v3` NAME_SIZE), **72** (iznos u Campu / `camp_trade_bar` FEEDBACK_PX), **96** (broj u modalu
Arene), **76**.

**Šta se može, i zašto nije primijenjeno** (pokusi u `mem_probe.gd`):
- `clear_size_cache()` oslobodi sve (−24,7 MB tekstura, −18,8 MB static), ali sljedeći frejm sve ponovo crta:
  32 veličine × ~40 glifova ≈ **125 ms hladno** (prema ~27 ms toplo) na opterećenom laptopu = vidljiv trzaj.
  Kao „trim pri ulasku u run" (D3) bi uštedio ~19 MB tokom runa, a platio trzaj na povratku u hub.
- Manje veličina (spojiti 34/36/38, 44/46/48…) = drugačija veličina teksta → **mijenja izgled**, van zadatka.
- MSDF za velike veličine (≥ 64 px): jedna tekstura za sve veličine, ali MSDF varijabilnog fonta s `wght` daje
  artefakte na tankim rubovima i drugačiji antialiasing → mijenja izgled; treba dizajnerska provjera (ideja, ne
  primjena).
- Oversampling: per-viewport oversampling znači da telefon 1440 px širine dobije **veće** teksture glifova (×1,33
  stranica → mnoge 512² postanu 1024²). Na takvom telefonu je glyph keš procjena ~35–45 MB u brojaču. Isključiti
  oversampling = mutniji tekst → ne.

Zaključak: glyph keš je drugi trošak po veličini, ali svaka ušteda na njemu mijenja izgled ili dodaje trzaj; ostaje
kakav jeste, opcija D3 je u § 8.

### 3.3 Pip atlasi (najveći pojedinačni trošak)

`UiPip` drži jedan atlas po skinu (static `_atlas`, ImageTexture RGBA8). Na Homeu ih je 6: opremljeni
skin + 5 pregleda u Shop → Looks, koje Shop traži čim je kartica vertikalno blizu vidljivog dijela skrola (katalog
#126 — namjerno, da kartice budu spremne prije prvog ulaska u Shop). Shop se gradi u pozadini dok je igrač na
Homeu, pa 5 atlasa (~24 MB sirovo, ~32 MB u brojaču) postoji i kad igrač Shop nikad ne otvori, i ostaje kroz run.

Svaka ušteda ovdje mijenja ponašanje → odluke **D1** i **D2** u § 8.

### 3.4 Ostale teksture i uvoz

Stanje uvoza (`*.import`, 634 teksture): **0 s mipmapama** (ništa za skinuti), sve **lossless** (WebP u paketu),
SVG skale 1,0 (366), 1,25 (62), 1,5 (5), 2,0 (164). Atlas za sitne ikone ne bi pomogao memoriji (chrome ikone su
ukupno 1,1 MB). Prevelike u odnosu na ekran (opcije, **nisu primijenjene** jer bi promjena rezolucije mogla
omekšati sliku na 1440 px telefonima):
- `assets/ui/title_bloom_album.png` 2160 × 168 (1,4 MB sirovo) — crta se na širini ekrana 1080; pola rezolucije je
  ušteda 0,7 MB, ali na 1440 px telefonu bi bio blago mekši.
- `assets/pickups/seed.png` 512 × 512 (1 MB) — crta se mnogo manji; 256² bi uštedio 0,75 MB.
- Cvijeće 256² po karti (13 MB): karte su na ekranu ~120–200 px; 192² bi uštedio ~5,7 MB, ali Journal detalj
  cvijeta crta veće → mijenja izgled detalja.

### 3.5 Audio

Već je kako zadatak traži: muzika je Ogg (`oggvorbisstr`, dekodira se tokom puštanja, `AudioManager` drži zadnje 4
teme), SFX (63 WAV, QOA) se učitavaju u pozadinskom threadu jedan po jedan (perf #37). Ništa za promijeniti.

## 4. Start i učitavanje

### 4.1 Faze hladnog starta (prava igra, laptop 100 % CPU)

| Faza | Trajanje (pod opterećenjem) | Šta je | Glavni thread? |
|---|---:|---|---|
| Engine do prvog autoloada | ~130 s | prazan projekat 109–176 s u istom satu → okruženje, ne igra | da |
| Autoloadi (11) | ~8,2 s | skoro sve je **prevođenje skripti**: GameState 2,9–3,3 s, AppUpdate 0,3–0,6, Analytics 0,5, IAP 0,3–0,5, ostali ≤ 0,3 s; svi `_ready` zajedno ~30 ms | da |
| Učitavanje scene huba | ~2,7 s | `main_menu.tscn` s njegovim skriptama (razmak poslije zadnjeg autoloada) | da |
| Hub `_ready` | 0,16 s | | da |
| `_finish_boot`: Home | 7,4–8,8 s | Home gradi sezonu, polje, Pipa (prevođenje + instanciranje) | da |
| `_finish_boot`: Journal + Camp (susjedi) | **1,0 + 2,4–2,9 s** | učitavanje i prevođenje njihovih scena, pa instanciranje | da → **sada thread** (§ 4.2) |
| Shop, Arena | 9–16 ms na glavnom | scena u threadu, instanciranje po jedna stranica u frejmu dok je pager miran | već u pozadini |
| Run i loot scena | 0 na glavnom | `PREWARM_SCENES` u threadu → `SceneRouter.keep` | već u pozadini |

Na mirnom telefonu je sve ovo višestruko kraće; odnosi ostaju. Najveći komad na glavnom threadu je **prevođenje
GDScripta** (GameState, Home), koje se ne može prebaciti u thread bez rizika (vidi § 8, ideja S-P1).

### 4.2 Izmjena: susjedne stranice huba se učitavaju u threadu (`meta_hub_controller.gd`)

Ranije: `_finish_boot` je sinhrono gradio početnu stranicu (Home), pa Journal, pa Camp — svaki svoj `load()` scene
(skripte, resursi) **poslije** Homea. Sada `_ready` odmah traži scene susjeda preko `BackgroundLoad.request`
(`_request_neighbor_pages`), thread ih učitava **dok** glavni thread gradi Home, a `_load_page` ih preuzme preko već
postojećeg puta `_bg_pages` → `load_threaded_get`. Instanciranje ostaje na glavnom threadu i prije prvog frejma, pa
igrač vidi isto što i prije (Journal i Camp spremni za prvi swipe). Samo hladni start: poslije runa su scene već u
`SceneRouter`-u i ništa se ne traži.

A/B (prava igra, naizmjenično A1 B1 A2 B2 A3 B3, laptop 100 % CPU u svakom; vrijeme od `hub _ready` do prvog
`process_frame`):

| | 1 | 2 | 3 | Prosjek | Home | Journal | Camp | Do smirenog huba | CPU Godot |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| A (prije) | 13,56 | 11,29 | 14,35 | **13,07 s** | 8,14 s | 1,06 s | 2,60 s | 18,3 s | 28,7 s |
| B (poslije) | 10,79 | 10,18 | 10,50 | **10,49 s** | 10,00 s | 0,012 s | 0,16 s | 14,6 s | 28,4 s |

- Prvi frejm huba je **−2,6 s (−20 %)**, svaki B je brži od svakog A; ukupni CPU je isti (isti posao, samo paralelno).
- Home je u B ~1,9 s sporiji jer thread na **zasićenom** laptopu otima CPU glavnom threadu. Na telefonu s 4–8 jezgri
  bez druge igre ta borba bi trebala biti manja, pa i dobitak veći (do ~3,7 s koliko su Journal + Camp ranije
  trajali) — **nije mjereno na telefonu**.
- Teksture poslije smirenja iste (59,3 MB u oba, prozor 64 × 64), static 142–152 MB (B) prema 153–175 MB (A) —
  razlika je u šumu (smeće allocatora), nije tvrdnja.
- Rizik: `ResourceLoader.load_threaded_request` za scenu stranice dok glavni thread `load`-a Home — isti put
  (`BackgroundLoad` → `_bg_pages`) hub već koristi za Shop i Arenu, i run/loot prewarm; scene dijele resurse, a
  ResourceLoader to sinhronizuje (zajednički resurs se učita jednom, drugi čeka — zato je Home u B sporiji).
- Testovi: § 6.

### 4.3 Prvi ulazak u run, Arenu i Journal

- **Run:** scena je već u `SceneRouter`-u (prewarm u threadu), pa ulaz = instanciranje runa dok je hub još živ
  (`change_scene_to_packed`). Vrh static memorije (204,6 MB, na Homeu još 181,3) se pojavi u fazi runa —
  najvjerovatnije u tom prelazu, dok su hub i run oba živi (opcija U1 u § 8; trenutak nije posebno mjeren).
- **Journal:** susjed Homea, izgrađen prije prvog frejma; listu gradi `prewarm` 1–2 s kasnije dok je igrač na drugoj
  stranici. Prvi ulazak ne radi ništa novo.
- **Arena:** izgrađena u pozadini poslije prvog frejma (thread + jedna stranica po frejmu). Povratak iz runa u hub na
  Arenu: +491 čvor u jednom frejmu (91 ms) — to je vrijeme frejma, zapisano za FPS sesiju (§ 9).

## 5. Šta je probano i odbačeno

- **Glyph keš:** trim / manje veličina / MSDF — § 3.2 (trzaj ili promjena izgleda).
- **`MM_STOP=init` s `--benchmark`:** proces je vrtio CPU 451 s i nije izašao (vjerovatno `quit()` u `_initialize`);
  bench se ne zaustavlja u toj fazi.
- **`RenderingServer.texture_debug_usage()`** (tačan popis GPU tekstura): u Godotu 4.7 nije dostupan iz GDScripta;
  popis ostaje „šta nađemo u stablu + statički kešovi".

Pouke u [[greske-katalog]]: #128 (glyph keš brojan po varijaciji), #129 (vremena pod opterećenjem, zaglavljeni bench),
#130 (`$shots` / `-Shots`), #131 (`texture_debug_usage`).

## 6. Testovi

Izmjena huba (`smoke-all.ps1 -Workers 1 -CleanSave`, laptop pod punim opterećenjem):

| Smoke | Prvi prolaz (B) | A/B ponovo (isti sat) |
|---|---|---|
| `camp_layout`, `collection_journal`, `hub_chrome`, `menu_play`, `meta_hub_flow`, `meta_hub`, `shop_open`, `swipe_snap` | OK (8/8) | — |
| `home_tab_news` | pao: „harvest picked: Home tab dot should be off" (372 s) | A OK, B OK |
| `arena_tab_news` | pao: „after pouring into the round: Arena tab dot should be off" (355 s) | A OK, B OK |

Oba pada su u provjeri tačke na tabu (hub je osvježava 1 × u sekundi, smoke čeka 3–6 s) u trenutku kad je laptop bio
najopterećeniji (test je trajao 355–372 s, u ponovljenom paru ~200 s); isti testovi prolaze i na staroj i na novoj
verziji, s istim porukama pri izlazu (`2 resources still in use`, 8 ObjectDB). Izmjena dira samo hladni start huba
prije prvog frejma, ne osvježavanje tačaka. Ista vrsta pada je u katalogu #115 / #126.

GUT (`gut-run.ps1`, scratch APPDATA): **555 / 555**, 9 887 asserta.

S2 iz paketa: PCK s filterima preseta „Android Release AAB" (`--export-pack`, 14,6 MB), igra pokrenuta iz praznog
foldera samo s `--main-pack` (headless, 900 frejmova, scratch APPDATA): exit 0, `godot.log` bez ijedne greške, save
zapisan; pri izlazu iste poruke kao u smokeovima (1 CanvasItem RID, 8 ObjectDB, „2 resources still in use").

Svaki headless export / uvoz u ovom worktreeu prepiše ~737 `.import` fajlova (samo kraj reda) — vraćeni
`git checkout`-om prije commita; `git diff --ignore-cr-at-eol` je bio prazan.

Alat `run_bench.ps1` je ostavljao Godot da radi kad istekne rok (900 s): jedan zaglavljeni bench je vrtio CPU 2,5 h
dok ga nisam našao. Sada ugasi svoj proces (provjereno s `-TimeoutSec 30`, ništa ne ostaje).

## 7. Paket

### 7.1 S1 — nekorišten `assets/backgrounds/lane_background.png` (commit `5eeafe2`)

Obrisan PNG i `.import` (od redizajna staze 2026-09-22 koristi se samo skripta istog imena). `git grep` bez
reference; ušteda u AAB-u −0,11 MB.

### 7.2 S2 — `assets/branding/*` van PCK-a (commit `4be1385`)

`exclude_filter` preseta „Android Release AAB" dobio je `assets/branding/*`. Ikone launchera i Android splash pravi
editor pri exportu iz uvezenih slika (ne iz PCK-a), a engine sirove `icon_512.png` (ikona projekta) i `splash_pip.png`
(boot splash) uvijek sprema mimo filtera, jer ih na startu čita kao sliku. Uvezene branding teksture u igri niko
ne učitava (`git grep`: samo `export_presets.cfg`, `project.godot` i dev skripta `make_app_icons.gd`).

Provjera UNCHECKED AAB-om (`android-export.ps1 -Preset Aab -NoGate`, debug potpis, 12:31–13:01, Gradle 5 min 52 s):

| | Build 22 (`merge_meadow.aab`, Play) | Ova grana (UNCHECKED) |
|---|---:|---:|
| Fajl | 72 825 337 B | **72 712 924 B** (−0,11 MB: S1 + S2 skinuli 0,57 MB, build 23 i 24 dodali ~0,29 MB skripti i tekstura; potpis je drugi ključ) |
| Branding `.ctex` + `.import` (7 + 7) | 463 KB | **0** |
| `lane_background.png` `.ctex` (S1) | 106 KB | **0** |
| Sirovi `assets/branding/icon_512.png`, `splash_pip.png` | ima | ima |
| `mipmap-*/icon*.webp`, `mipmap-anydpi-v26/icon.xml`, `drawable/splash_icon.webp`, `drawable-xxxhdpi/splash_icon.png` | ima | ima |
| Provjere u `android-export.ps1` (splash, „SVG tekst u paketu 191 / 191") | — | OK |
| `sync-svg-src.ps1` mijenja `data/svg_src/` | — | ne |

Igra pokrenuta iz PCK-a s filterima AAB preseta (headless, prazan folder, samo `--main-pack`): § 6.

### 7.3 S3 — `drawable-xxxhdpi/splash_icon.png` (nalaz ispravljen, ništa za brisati)

package-perf je pisao „stari 3D render Pipa". Nije: to je **trenutni** dizajn ikone, koji piše `make_app_icons.gd` iz
icon3d mastera (2026-12-17), identičan `game/android_res/drawable-xxxhdpi/splash_icon.png` u repou i kopiji u AAB-u
builda 22 (srednja razlika prema uvećanoj 432 px verziji 1,4 / 255). `android-export.ps1` ga kopira u template.
Splash na xxxhdpi telefonima je dakle isti kao na ostalima, samo oštriji. Opcija (nije primijenjena): WebP lossless
170 792 B umjesto 303 330 B (−0,13 MB) — traži izmjenu provjere APK-a u `android-export.ps1` i brisanje starog
`.png` iz templatea (inače dupli resurs i pad Gradlea).

### 7.4 Veće uštede paketa — odluke vlasnika

Nijedna nije primijenjena. Brojevi „AAB" su iz AAB-a builda 24 ove grane (§ 7.2); „skida igrač" = Play šalje samo
jedan ABI. Stanje builda 24 (`aab_table.py`): Godot biblioteka armeabi-v7a 25,46 MB + arm64-v8a 24,01 MB (68 %),
dex 7,58 MB (10 %), muzika 5,17, teksture 3,75, skripte 1,87, Android res 1,29 MB. Telefon s arm64 skida ≈ 46 MB.

| # | Šta | AAB | Skida igrač (arm64) | Rizik | Effort |
|---|---|---:|---:|---|---|
| V1 | **Samo arm64** (bez armeabi-v7a) | **−25,9 MB** (biblioteka 25,46 + libc++ 0,40) | 0 | **Visok za ciljnu publiku:** najslabiji telefoni (Android Go, 1–2 GB RAM) su često samo 32-bitni i ne bi mogli instalirati igru. Play Console → Statistika / Device catalog po ABI prije odluke. Play i dalje traži 64-bit, pa je arm64 obavezan; samo 32-bit može ispasti. | S (kvačica u presetu) |
| V2 | **Export template bez 3D** (Godot build profil: `disable_3d`, bez nekorištenih modula, `optimize=size`) | procjena −14 do −20 MB | procjena **−7 do −10 MB** | Srednji: svaka nadogradnja Godota traži novi build template-a (oba ABI-ja); modul koji igra koristi (SVG rasterizacija u runtimeu, WebP, Ogg, RegEx, napredni text server) ne smije ispasti. `Node2D`/`Sprite2D` nisu 3D. Pun GUT + smoke + telefon. | L (SCons + NDK, sati po ABI-ju) |
| V3 | **R8 (minify) za dex** | procjena −2,5 do −3,5 MB | isto | Srednji: Godot i pluginovi zovu Javu preko JNI / refleksije → keep pravila (`org.godotengine.**`, `com.poingstudios.**`, plugin igre). Greška se vidi tek na telefonu (reklame, UMP, ažuriranje, ocjena, notifikacije). Template je gitignore → izmjena mora ići kroz `android-export.ps1` ili export plugin. | M |
| S3-W | `drawable-xxxhdpi/splash_icon.png` → WebP lossless | −0,13 MB | −0,13 MB | Nizak, ali dira provjeru APK-a u `android-export.ps1` i template (§ 7.3). | S |

Preporuka (ista kao package-perf, brojevi osvježeni): V2 i V3 kao zaseban zadatak s probom na telefonu (zajedno
~−10 MB skidanja); V1 tek uz podatke o ABI-ju iz Play Consolea.

## 8. Odluke za vlasnika (memorija i start)

Ništa od ovoga nije primijenjeno: svaka stavka mijenja ono što igrač vidi ili kada nešto radi. Uštede su u brojaču
tekstura renderera (≈ × 1,33 sirovog) na telefonu 1080 px.

| # | Šta | Ušteda | Šta igrač primijeti / rizik | Effort |
|---|---|---:|---|---|
| **D1** | Pregledi Pipa u Shop → Looks traže atlas tek kad je Shop trenutna ili susjedna stranica (ne već na Homeu) | **~32 MB** na Homeu i u runu (dok igrač ne otvori Shop) | Pri prvom swipeu Journal → Shop kartice Looksa 1–2 s pokazuju rezervu dok se atlasi crtaju; 5 uploada atlasa (svaki frejm ~270 ms na opterećenom laptopu, katalog #126) pada dok igrač gleda Journal/Shop umjesto na startu. Poništava namjernu odluku iz #126 („spremne prije prvog ulaska"). | S |
| **D2** | Pri ulasku u run osloboditi atlase svih skinova osim opremljenog | **~32 MB** tokom runa (run je faza s najviše tekstura, 116 MB) | Poslije runa Shop ponovo crta preglede (CPU na pomoćnoj niti + upload na glavnoj) → kartice opet kratko prazne; Wardrobe/izbor skina može sinhrono crtati atlas (trzaj). | S–M |
| **D3** | Pri ulasku u run `clear_size_cache()` na Nunitu | do ~25 MB tekstura + ~19 MB static tokom runa (manje za veličine koje run sam crta) | Prvi frejmovi runa crtaju svoje veličine (mali trzaj); povratak u hub ponovo crta ~30 veličina ≈ 125 ms na opterećenom laptopu (vidljiv trzaj na ulazu u hub). | S |
| **D4** | „Mali RAM" način: D1 + D2 (+ D3) samo na telefonima s ≤ 3 GB RAM-a (`OS.get_memory_info()`) | kao gore, samo gdje treba | Na jačim telefonima sve ostaje isto; dvije putanje koda za testirati. Preporuka ako Play Console (Android vitals) pokaže pad / LMK na slabim telefonima. | M |
| U1 | Osloboditi hub **prije** instanciranja runa | vrh static 204,6 MB → procjena ~150–160 MB | Jedan prazan frejm između huba i runa (nema fade prekrivača — trebalo bi ga dodati). | M |
| A1 | Manje slike: `title_bloom_album.png` 2160 → 1080 px, `seed.png` 512 → 256 | −0,7 + −0,75 MB sirovo | Blago mekše na 1440 px telefonima — treba pogledati. | S |
| A2 | Cvijeće 256² → 192² | ~−5,7 MB sirovo | Detalj cvijeta u Journalu crta veće → mekše; mijenja izgled. | S |
| S-P1 | Start: prvi autoload odmah traži `main_menu.tscn` u threadu, da se scena huba i Home učitavaju dok se GameState prevodi (8,2 s autoloada + 2,7 s scene huba se danas ne preklapaju) | procjena nekoliko sekundi na opterećenom laptopu; na telefonu nemjereno | **Srednji–visok:** dvije niti istovremeno prevode GDScript s istim zavisnostima; Godot 4.7 to podržava, ali greška bi bila rijedak pad na startu. Treba zaseban zadatak: A/B + mnogo startova na telefonu. | M |

Preporuka: ništa od D1–D3 sada (cilj „static < 150 MB" je prekoračen za 2–5 MB, a tekstura nije u tom broju).
Prvo pogledati Android vitals (LMK / ANR po RAM-u uređaja); ako slabi telefoni padaju, D4 s D1 + D2.

## 9. Za sesiju „Optimizacija FPS-a" (vrijeme frejma — zapisano, nije mijenjano)

- Boot huba: frejmovi 260–300 ms, jedan s +5,3 MB tekstura (atlas Pipa završen na glavnom threadu).
- Home prvih 3 s: dva frejma ~270–280 ms, svaki +5,3 MB tekstura = upload Pip atlasa (`UiPip` finish na glavnom).
- Ulaz u Arenu poslije runa: +491 čvor u jednom frejmu (91 ms) i +196 čvorova / +4,4 MB u prvom.
- Run (country_bloom): frejmovi ~295 ms u 10,7 s i 164 ms u 11,65 s (skripte 295 ms) — bez novih čvorova i
  tekstura.
- Arena sipanje: najgori 78 ms.

## 10. Otvoreno

- **Cold start < 3 s** se na ovom laptopu ne može provjeriti (prazan projekat 109–176 s). Treba mjerenje na
  telefonu: Play Console → Android vitals → vrijeme pokretanja, ili `adb shell am start -W` na pravom uređaju.
- **Memorija na 1440 px telefonu** nije mjerena: oversampling povećava glyph keš (procjena ~35–45 MB u brojaču
  umjesto ~22). Za to bench treba opciju za veličinu SubViewporta (npr. 1440 × 2560) — nije dodana.
- Odluke D1–D4, U1, A1–A2, S-P1 (§ 8) i paket V1–V3, S3-W (§ 7.4) čekaju vlasnika.
- Sve izmjene su provjerene na laptopu (A/B, GUT, smokeovi); na telefonu nisu probane.

## Povezano

- [[performanse]] · [[06-production/build-23/paket-i-performanse|paket-i-performanse]] · [[greske-katalog]] ·
  [[scope-i-granice]] · [[05-technical/_index|← Tehničko]]
