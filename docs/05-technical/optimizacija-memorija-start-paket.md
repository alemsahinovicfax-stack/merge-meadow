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
ai_sažetak: "Build 24: memorija, start i paket izmjereni; izgled i ponašanje nepromijenjeni. Primijenjeno: susjedne stranice huba u threadu (prvi frejm huba −20 %), napušteni poslovi atlasa više ne drže slike (−16 MB static), keš fonta na 1,0 se na ekranima ≠ 1080 px briše (−29 do −32 MB static, isti pikseli; § 3.6.1), a loot ekran ponovo rasterizuje glifove huba pa povratak u hub ne plaća to brisanje (gradnja huba −50 do −98 ms; § 3.6.2), S1 i S2 (paket −0,57 MB). Static < 150 MB sada na 720 i 1080 px u svim fazama, na 1440 px osim Arene (150–154). U1 odbačen mjerenjem; D4 (mali RAM) gotov na grani claude/opt-mem-decisions i čeka odluku vlasnika (§ 8)."
---

# Optimizacija memorije, starta i paketa (build 24)

Grana `claude/opt-mem-start-pkg-33cc01` iz `claude/build24-integration` (`a483b75`); D4 je na grani
`claude/opt-mem-decisions` (= ova grana + 1 commit, § 8.1). Polazište: mjerenje build 23 na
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
| Static: napušteni poslovi atlasa više ne drže slike (A/B 3 + 3, 720 × 1600) | 162–166 / 146–150 / 166–170 MB | **146 / 130–131 / 150–151 MB**, −16 MB | `49cbc5a` |
| Static Home / run / Arena: keš fonta na 1,0 se briše na ekranu ≠ 1080 px (A/B 3 + 3, ustaljeno, § 3.6.1) — 720 × 1600 | 147 / 134–135 / 151–153 MB | **118 / 103 / 119–120 MB**, −29 do −32 MB | `8ee076f` |
| isto — 1440 × 3200 (1080 × 2400: brisanje se ne pali, isto) | 174 / 165–168 / 182–187 MB | **145 / 133–137 / 150–154 MB**, −29 do −32 MB | isti |
| Povratak u hub poslije runa: add_child + prvih 11 frejmova (A/B u istom procesu, 12 + 12, § 3.6.2) — 720 × 1600 | 636–640 ms (bez brisanja: 526–557) | **542–554 ms**, −82 do −98 ms | `b1cc3b8` |
| isto — 1440 × 3200 (1080 × 2400: predgrijavanje se ne pali) | 544–620 ms (bez brisanja: 475–532) | **494–567 ms**, −50 do −53 ms | isti |

- **Izgled se nije mijenjao:** jedina izmjena koja dira font je brisanje keša na 1,0 (§ 3.6.1). Iz tog keša se na
  ekranu ≠ 1080 px ne crta; slike prije / poslije na 720, 1080 i 1440 px (hub sa 5 stranica i run) su **iste
  piksel po piksel**. Ostale izmjene ne diraju crtanje, teksture ni raspored.
- **Ponašanje:** igrač na startu vidi isti hub, s istim stranicama spremnim prije prvog frejma; samo se dio učitavanja
  radi u threadu dok glavni thread gradi Home. Čistač napuštenih poslova (§ 3.3) samo ranije pušta sliku koju niko
  ne koristi.
- Cilj „RAM < 150 MB" (static) je bio na Homeu i Areni **malo prekoračen** (152 / 155 MB, 1080 × 1920). S čistačem
  (§ 3.3) i brisanjem keša na 1,0 (§ 3.6.1) je **ispunjen na 720 px (Home 118, run 103, Arena 120) i 1080 px (141 /
  128–130 / 144–146)**, a na 1440 px na Homeu (145) i u runu (133–137); Arena na 1440 px je na granici (150–154 MB). Static spušta i D3
  (glyph keš, −19 MB u runu); D1 / D2 štede memoriju tekstura (~32 MB), ne static — § 8. U1 („hub prije runa")
  je **odbačen mjerenjem**: prelaz hub → run ne pravi vrh memorije (§ 4.3, katalog #133). Cilj „paket < 80 MB"
  je ispunjen (72,7 MB AAB).
- Na telefonu širokom 1440 px static je bio **+30 do +33 MB** veći nego na 1080 px, a na 720 px +5 do +9 MB:
  raspored teksta puni keš fonta na 1,0 slikama koje se tamo nikad ne crtaju (katalog #140, #142). Brisanje tog keša
  ga uklanja; cijena je bila ponovna rasterizacija glifova huba pri povratku iz runa (+70–110 ms CPU gradnje huba na
  opterećenom laptopu) — § 3.6.1. **Predgrijavanje na loot ekranu (§ 3.6.2) tu cijenu vraća:** gradnja huba je opet
  kao bez brisanja, najgori od prvih 11 frejmova −17 do −41 ms, loot ekran nije sporiji (frejmovi predgrijavanja
  ≤ 5,8 ms). Za to dok je loot otvoren static drži keš huba na 1,0 (+26 do +30 MB, kao bez brisanja; na 1440 px
  loot 163 MB), a Home, run i Arena u ustaljenom stanju i vrh static su isti. Teksture rastu s ekranom (+26 MB na 1440 px, −28 na 720 px) i nisu
  mijenjane.
- **D4** („mali RAM": D1 + D2 samo na telefonima s ≤ 3 GB) je napravljen i testiran na zasebnoj grani
  `claude/opt-mem-decisions`: −37 MB tekstura na Homeu, u runu i Areni; čeka odluku (§ 8.1).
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
  - `MM_PHONE=1440x3200` (i `720x1600`, `1080x2400`): SubViewport pravih piksela telefona, logička širina 1080
    (kao `canvas_items` stretch u igri) → oversampling fonta W / 1080, kao na telefonu (§ 3.6).
  - `MM_JOURNAL=1`: poslije Homea 6 s na Journalu (susjed Shopa) — tu D4 crta atlase pregleda (§ 8).
  - `ATLAS` red uz svaki `MEM`: Pip atlasi, koji su crtani na glavnom threadu i koliko je napuštenih poslova na
    niti (§ 3.3). `TRANS` tačke: static i vrh oko prelaza hub → run.
  - `GLYPH` red uz svaki `MEM`: unosi i slike keša fonta na 1,0 u tom trenutku i da li se briše (§ 3.6.1);
    `MM_GLYPH_TRIM=0` isključi brisanje (A/B), `MM_IDLE=11` doda 11 s mira prije mjerenja Homea i Arene (ustaljeno
    stanje, katalog #143).
  - `MM_LOOT=4`: poslije runa pravi loot ekran 4 s (faza `loot`), pa povratak u hub; red `HUBBUILD` (`add_child` huba
    + prvih 11 frejmova, faza `hub_in11`) i red `PREWARM` (zapamćeni glifovi, koliko je nacrtano, u koliko frejmova);
    `MM_GLYPH_PREWARM=0` isključi predgrijavanje (A/B, § 3.6.2).
- **`game/scripts/dev/hub_loot_prewarm_bench.gd`** (§ 3.6.2): A/B predgrijavanja u **istom procesu** — izlaz huba →
  brisanje → pravi loot ekran 2 s → gradnja huba, varijante A (brisanje), B (+ predgrijavanje), W (bez brisanja)
  naizmjenično; uz svaki spori loot frejm piše koliko je predgrijavanje radilo baš u njemu.
- **`game/scripts/dev/glyph_trim_pixel_check.gd`**: slike prije / poslije brisanja keša na 1,0, piksel po piksel, na
  hubu i u runu (`run_bench.ps1 -Script … -Shots -Env "MM_PHONE=1440x3200"`); `MM_PIX_PREWARM=1`: poslije brisanja
  odmah ponovo rasterizuje zapamćene glifove (kao loot), pa B crta njih (§ 3.6.2).
  - **Vrh static memorije se čita samo iz prolaza bez `MM_TEX`**: popis sam privremeno zauzme ~26 MB i podigne vrh
    (katalog #133).
- **`game/scripts/dev/hub_run_transition_bench.gd`**: prava putanja tap na Play → `SceneRouter` → run, static / vrh
  / teksture po frejmu (`run_bench.ps1 -Script … -Resolution 540x960`, po želji `-Movie` za snimak prozora).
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
| run (country_bloom, 12 s) | 115,9 MB | 139,5 (204,6*) MB | 129,3 MB | 397 |
| Arena (povratak iz runa + sipanje) | 117,3 MB | 154,7 (204,6*) MB | 133,9 MB | 3 204 |

\* Vrh 204,6 MB je napravio **sam popis tekstura** (`MM_TEX=1`, poslije reda „Home"), ne igra (katalog #133).
Prolaz bez popisa (1080 × 2400): vrh procesa je vrh iz boota, 183,6 MB, i run ga ne pređe.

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

Zaključak: glyph keš je drugi trošak po veličini, ali svaka ušteda na **kešu iz kog se crta** mijenja izgled ili
dodaje trzaj; ostaje kakav jeste, opcija D3 je u § 8. Na ekranu ≠ 1080 px postoji i drugi keš (na 1,0, za raspored),
koji se briše bez promjene izgleda — § 3.6.1.

### 3.3 Pip atlasi (najveći pojedinačni trošak)

`UiPip` drži jedan atlas po skinu (static `_atlas`, ImageTexture RGBA8). Na Homeu ih je 6: opremljeni
skin + 5 pregleda u Shop → Looks, koje Shop traži čim je kartica vertikalno blizu vidljivog dijela skrola (katalog
#126 — namjerno, da kartice budu spremne prije prvog ulaska u Shop). Shop se gradi u pozadini dok je igrač na
Homeu, pa 5 atlasa (~24 MB sirovo, ~32 MB u brojaču) postoji i kad igrač Shop nikad ne otvori, i ostaje kroz run.

Svaka ušteda ovdje mijenja ponašanje → odluke **D1** i **D2** u § 8.

**Napušteni poslovi na niti (popravljeno, commit `49cbc5a`, katalog #141).** Kad rasterizacija atlasa na niti traje duže
od `ATLAS_WAIT_MSEC` (1,2 s), `UiPip` nacrta atlas na glavnom threadu i napusti posao. Posao kasnije završi i upiše
sliku od ~4 MB u svoj rječnik, a `WorkerThreadPool` je drži dok posao niko ne sačeka — do tada je to radio samo
`_drain_jobs` pri izlasku. Na opterećenom laptopu se to desi 4 od 7 atlasa u svakom bootu huba (bench red `ATLAS`),
a na Androidu kad ThorVG na niti stoji. Sada `_reap_abandoned()` dok ih ima svaki frejm sačeka svaki završen
napušten posao (bez blokiranja; posao koji još radi ostaje za `_drain_jobs`). Izgled i ponašanje isti; A/B
naizmjenično 3 + 3, 720 × 1600:

| | Bez čistača | S čistačem |
|---|---:|---:|
| Home static | 162,0–165,9 MB | **145,9–146,0 MB** (−16) |
| run static | 146,4–150,4 MB | **130,4–131,2 MB** (−16) |
| Arena static | 165,7–169,7 MB | **149,6–151,1 MB** (−16) |
| Teksture Home / run / Arena | 85,7 / 99,1–100,0 / 95,5–96,0 MB | isto (85,7 / 99,1–99,8 / 95,1–96,3) |
| Čvorova Home / Arena | 3 093 / 3 280 | isto |
| Vrh static (boot) | 190,1–193,9 MB | 186,7–191,5 MB |
| Vrh RAM-a procesa (laptop) | 471–475 MB | 456–467 MB |
| Napušteni poslovi na Homeu (završeni, drže sliku) | 4 | 0 |
| Do smirenog Homea | 17,9–18,5 s | 17,6–18,2 s |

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

### 3.6 Memorija po veličini ekrana telefona (1440 × 3200, 1080 × 2400, 720 × 1600)

Bench `MM_PHONE=WxH`, bez popisa tekstura (čist vrh, katalog #133), čist save, laptop 100 % CPU. Logička širina je
uvijek 1080 (stretch u igri), pa se razlikuje samo oversampling fonta i veličina render targeta. Mjereno na kodu
**prije čistača napuštenih poslova** (§ 3.3): static u sve tri kolone sadrži i ~16 MB slika napuštenih atlasa
(s čistačem je na 720 × 1600 Home 146, run 130–131, Arena 150–151 MB).

| | 720 × 1600 | 1080 × 2400 | 1440 × 3200 |
|---|---:|---:|---:|
| Oversampling fonta | 0,667 | 1,000 | 1,333 |
| Prolaza | 4 | 1 (+1 raniji) | 2 |
| Prazna scena: teksture (render target) | 8,8 MB | 19,8 MB | 35,2 MB |
| Home: static (vrh procesa) | 165,7–169,4 (193,1–195,5) MB | 156,6–156,8 (183,6–185,4) MB | 185,6–189,6 (217,0–219,9) MB |
| Home: teksture | 85,7 MB | 113,4 MB | 139,5 MB |
| Run: static / teksture | 150,2–154,3 / 99,1–99,7 MB | 140,1–145,1 / 129,4 MB | 179,1–179,6 / 152,0–154,5 MB |
| Arena: static / teksture | 169,6–173,5 / 95,1–95,7 MB | 159,1–161,1 / 126,5 MB | 197,0–197,9 / 153,2–157,3 MB |
| Vrh RAM-a procesa na laptopu (working set) | 468–482 MB | 476 MB | 527–538 MB |

- **Teksture** rastu s pikselima ekrana: render target (prazna scena 8,8 → 35,2 MB) i GPU kopija glyph keša koji se
  crta (u oversamplingu ekrana). Popis tekstura po čvorovima je isti na sve tri veličine (50,8 MB).
- **Static** je najmanji na 1080: na svakoj drugoj širini glyph keš fonta postoji **dvaput** (katalog #140). Keš na
  1,0 pravi raspored teksta (i pri tome rasterizuje glifove — #142), a crta se iz keša u oversamplingu ekrana; CPU
  kopija oba je u static memoriji. Riješeno u § 3.6.1. Na 720 px drugi keš je 0,667² ≈ 0,44 osnovnog (+9 MB), na 1440 px 1,333² ≈ 1,78 osnovnog (+30–33 MB).
  Ostatak (glyphi bez razlike) je isti. Proba (`font_size 32`) to potvrđuje: na 1440 px postoji i unos od 42 px s
  `viewport_oversampling` 1,328 i teksturom 1 MB umjesto 256 KB.
- **Cilj „static < 150 MB"** na 1440 px telefonu je bio dalje nego na 1080: Home ~186–190 MB, Arena ~197 MB (prije
  čistača i brisanja; poslije — § 3.6.1).
- Opcija (nije mjerena ni probana): MSDF font (`multichannel_signed_distance_field` na Nunitu) ima jedan keš za sve
  veličine i sve oversamplinge; ivice teksta se crtaju drugačije (mijenja izgled, treba pogledati na telefonu) →
  samo kao ideja u § 10.

### 3.6.1 Brisanje keša fonta na 1,0 — `GlyphCacheTrim` (katalog #142, commit `8ee076f`)

**Uzrok drugog keša** (proba `font_size 32`, 1440 px): samo raspored (`TextLine`, `get_minimum_size`, bez crtanja)
napravi unos 32 px **sa slikom** od 256 KB — raspored rasterizuje svaki glif na veličini fonta i oversamplingu 1,0.
Crtanje doda unos 42 px (`viewport_oversampling` 1,328, slika 1 MB). Na 1080 px je to jedan unos. Na svakoj drugoj
širini slike na 1,0 samo stoje u RAM-u. Iz njih se ne crta, pa ne idu na GPU, i zato se teksture ne mijenjaju.
`FontFile.oversampling = 1,333` ne pomaže (oba unosa ostaju).

**Izmjena:** `scripts/visual/glyph_cache_trim.gd` + tajmer pod `SceneRouter`-om (autoload). Svakih 10 s, ako je
|oversampling korijena − 1| > 0,01, obriše svaki unos koji vraća `FontFile.get_size_cache_list`. To su baš unosi na
1,0, za Nunito i zadani font teme. Crtanje ostaje iz svog keša. Raspored poslije toga ponovo napravi samo glifove
teksta koji se ponovo rasporedi, s istim mjerama: GUT poredi redove, veličine i položaje svih glifova prije i poslije.
Na 1080 px ne radi ništa. Na mirnom hubu se poslije brisanja ništa ne vrati: proba je 12 s gledala Home, Shop, Camp i
Arenu, i keš je ostao 0. Na Homeu na 1440 px static pada 173,1 → 156,4 MB.

**Izgled — piksel po piksel** (`game/scripts/dev/glyph_trim_pixel_check.gd`). Pravi hub (Home, Shop, Journal, Camp,
Arena) i run se crtaju u SubViewportu veličine telefona. Za svaki ekran: stablo je na pauzi, a shaderi s `TIME` su
privremeno bez materijala. Zatim slika **A2** (prije), pa brisanje keša na 1,0 i ponovni raspored **svog** teksta
(`NOTIFICATION_THEME_CHANGED` ponovo oblikuje tekst), pa slika **B** (poslije). Šum se mjeri kao A → A2, tri frejma
bez brisanja, i mora biti 0. Brisanje je prisilno i na 1080 px, gdje se briše i keš iz kog se crta (najgori slučaj).

| Ekran (oversampling) | Ekrana | Šum A → A2 | **Prije A2 → poslije B** | Obrisano unosa na 1,0 (hub / run) |
|---|---:|---:|---:|---:|
| 720 × 1600 (0,667) | 6 (Home, Shop, Journal, Camp, Arena, run) | 0 piksela | **0 piksela** | 88 → 44 po stranici / 46 |
| 1080 × 2400 (1,000, prisilno) | 6 | 0 | **0** | 92 → 44 / 46 |
| 1440 × 3200 (1,333) | 6 | 0 | **0** | 88 → 44 / 46 |

Svih 18 parova slika je i bajt po bajt isti PNG. Slike su u bilješkama koordinatora (`glyph-trim-slike/<širina>/<ekran>_A.png`
i `_B.png`), a u scratch folderu sesije uz `pix.txt`. Bijeli pravougaonici na slikama su čvorovi sa shaderom koji
koristi `TIME`, namjerno bez materijala tokom provjere (isti na A i B; u igri se crtaju normalno).

**Memorija** — A/B naizmjenično 3 + 3 po ekranu, ustaljeno stanje (`MM_IDLE=11`: Home i Arena još 11 s mirno prije
mjerenja, katalog #143), čist save, s čistačem (§ 3.3), laptop 100 % CPU:

| Static | 720 × 1600: bez → s brisanjem | 1080 × 2400: bez → s | 1440 × 3200: bez → s brisanjem |
|---|---:|---:|---:|
| Home | 146,6–146,8 → **117,5–117,7** MB | 141,2–141,5 → 141,2–141,5 | 174,1 → **144,9–145,0** |
| run | 134,4–135,2 → **103,0–103,4** | 127,6–129,7 → 127,5–129,6 | 165,0–167,8 → **133,1–136,8** |
| Arena | 151,1–152,5 → **119,2–120,4** | 143,9–146,2 → 144,0–146,1 | 181,7–186,5 → **150,0–154,4** |
| Vrh static (boot huba) | 187–192 → 187–192 | 179–182 → 180–181 | 212–215 → 212–213 |
| Teksture Home | 85,7 → 85,2 | 113,4 → 113,4 | 139,5 → 139,5 |
| Vrh RAM-a procesa (laptop) | 450–476 → 445–464 | 459–472 → 459–472 | 515–534 → 510–514 |

- Ušteda: **−29 MB na Homeu, −31 do −32 MB u runu i Areni**, na 720 i na 1440 px. To je više od samih slika
  (16,6–18,6 MB): s unosom odu i podaci po veličini (mapa glifova, FreeType / HarfBuzz objekti za tu veličinu).
- 720 px je sada **ispod** 1080 px: crta se manji keš, a drugog keša nema.
- Vrh static se ne mijenja; pravi ga boot huba prije prvog brisanja.
- Prvi A/B (bez `MM_IDLE`) je pokazao Home isti s brisanjem i bez njega. Dug prvi frejm huba je poravnao tajmer, pa
  se brisanje svaki put desilo poslije mjerenja Homea (katalog #143).

**Cijena:** tekst koji se ponovo rasporedi ponovo rasterizuje svoje glifove na 1,0. U mirovanju toga nema: frejmovi
Homea i Arene u 11 s mira imaju isto ili manje frejmova > 100 ms nego bez brisanja. Kod ponovne gradnje huba poslije
runa (SceneRouter ga instancira iznova) cijena postoji:
- proba u istom procesu, 1440 px, naizmjenično 3 + 3: gradnja huba od instanciranja do smirenog 1 268–1 706 ms
  toplo prema 1 369–1 816 ms poslije brisanja, **+70–110 ms CPU (+5–8 %)**; najgori frejm +2–25 ms, frejmova
  > 100 ms isto;
- bench, faza `arena_in` (prvih 11 frejmova huba poslije runa): prosjek 23–27 → 26–37 ms, najgori 66–76 → 79–118 ms
  (720 i 1440 px); na 1080 px bez razlike.

Na telefonu je to jedan kratak trošak po povratku iz runa, uz gradnju huba koja već traje sekundu ili više.
**Riješeno u § 3.6.2:** loot ekran te glifove rasterizuje unaprijed.

**Zašto ne samo slike (`clear_textures`):** mjere bi ostale, pa raspored ne bi rasterizovao ponovo — ali proba
pokazuje da ih raspored ipak dijelom napravi ponovo (11,3 ms prema 21,4 ms), a kad se oversampling vrati na 1,0
(sklopivi telefon), tekst se crta iz unosa bez slika: 203 987 pogrešnih piksela (katalog #144). Briše se zato cijeli
unos: ako oversampling postane 1,0, brisanje stane, a keš se crta i puni normalno.

**Cilj „static < 150 MB":** ispunjen na 720 px (najviše 120,4) i 1080 px (najviše 146,2) u svim fazama; na 1440 px
Home 145 i run 133–137, a **Arena 150,0–154,4** (na granici). Razlika 1440 / 1080 u Areni (+4–8 MB) je keš iz kog se
crta (oversampling 1,333, ~1,78 × veći od keša na 1,0). Njega se može osloboditi samo uz trzaj pri sljedećem crtanju
(D3, § 8). Ostale stavke static memorije su skripte i scene koje drži `SceneRouter` (katalog #78). I one mijenjaju
ponašanje, pa ništa dalje bez promjene ponašanja nije nađeno. Predgrijavanje (§ 3.6.2) ovo ne mijenja; dok je loot
otvoren, static je kao bez brisanja (1440 px: 163 MB).

### 3.6.2 Predgrijavanje glifova huba na loot ekranu (katalog #195, commit `b1cc3b8`)

**Problem:** brisanje (§ 3.6.1) svakih 10 s tokom runa ukloni i glifove huba na 1,0. Hub se poslije runa gradi
iznova i raspored ih rasterizuje ponovo, u frejmovima gradnje.

**Izmjena** (`glyph_cache_trim.gd`, 1 red u `meta_hub_controller.gd` `_exit_tree`, 1 red u `loot_screen.gd` `_ready`):
- **Pamćenje:** pri svakom brisanju dok je hub na ekranu (`GameState.meta_hub_active`) i kad hub izlazi iz stabla,
  `GlyphCacheTrim` zapamti koje glifove keš na 1,0 ima (po kešu varijacije i veličini; unija). Trošak: 5–10 ms
  ukupno za cijeli bench, ~1 000 brojeva u memoriji.
- **Predgrijavanje:** loot ekran u `_ready` pozove `prewarm_for(self)`. Čvor `GlyphPrewarm` pod `SceneRouter`-om
  čeka 0,5 s (modal i nagrade se animiraju), u prvom radnom frejmu obriše keš na 1,0 (ostaci runa i loota, 0,2–0,3
  ms), pa po frejmu rasterizuje zapamćene glifove (`FontFile.render_glyph`) dok ne potroši 1,5 ms. Redoslijed je
  redoslijed pamćenja, pa prvo idu glifovi prve gradnje huba. Kad loot izađe iz stabla, čvor nestane; što nije
  stigao, napravi gradnja huba, kao prije.
- **Zadrška brisanja:** dok je loot otvoren (najviše 60 s) i još 4 s poslije (hub se gradi, susjedne stranice stižu
  iz niti), periodično brisanje ne briše. Poslije toga briše kao prije, pa Home, run i Arena u ustaljenom stanju
  imaju istu static memoriju.
- Samo kad brisanje radi (ekran ≠ 1080 px ili stres `force`); na 1080 px se ne dešava ništa. Glavna nit, bez
  dodatne niti: TextServer i FreeType sa dvije niti nad istim fontom su rizik koji se na laptopu ne vidi, a 1,5 ms po
  frejmu na mirnom ekranu se ne primijeti.
- Prvi pokušaj je u unutrašnjoj klasi koristio ime `GlyphCacheTrim` — u ovom worktreeu klasa nije u kešu globalnih
  klasa, pa skripta nije prevedena, a s njom ni `SceneRouter` i `GameState` (katalog #196). Unutrašnja klasa sada
  dobija stanje kao `Dictionary`.

**A/B u istom procesu** (`hub_loot_prewarm_bench.gd`, 2 procesa × 6 brojanih krugova po varijanti, laptop 91–100 %
CPU). A = brisanje bez predgrijavanja (stanje poslije § 3.6.1), B = s predgrijavanjem, W = bez brisanja:

| | 720 × 1600 A | **B** | W | 1440 × 3200 A | **B** | W |
|---|---:|---:|---:|---:|---:|---:|
| Gradnja huba: `add_child` + prvih 11 frejmova | 636 / 640 ms | **542 / 554** | 526 / 557 | 544 / 620 | **494 / 567** | 475 / 532 |
| Najgori od prvih 11 frejmova | 234 / 237 ms | **193 / 208** | 188 / 198 | 196 / 224 | **176 / 207** | 172 / 190 |
| Do smirenog huba + 30 frejmova | 1 054 / 1 075 ms | **924 / 950** | 881 / 953 | 1 106 / 1 188 | **1 047 / 1 139** | 1 017 / 1 091 |
| Loot, prozor 0,5–1,5 s: prosjek / p95 frejma | 3,3–3,5 / 5,1–5,6 ms | **3,5–3,6 / 5,7–5,8** | 3,3 / 5,2 | 9,3 / 10,4–10,5 | **9,3–9,4 / 10,4–10,5** | 9,3 / 10,2–10,4 |
| Najduži frejm samog predgrijavanja | — | **3,6–5,8 ms** | — | — | **2,1–5,7 ms** | — |
| Static na lootu (2 s) | 93,7 MB | 112,0 | 112,0 | 123,5 | 141,8 | 141,8 |

(Dva broja = dva procesa; rasponi su prosjeci po procesu.)
- Gradnja huba s predgrijavanjem je **kao bez brisanja** (B ≈ W, razlika manja od šuma između procesa); prema A
  **−82 do −98 ms** na 720 px i **−50 do −53 ms** na 1440 px, najgori od prvih 11 frejmova −29 do −41 / −17 do −20 ms.
- **Loot nije sporiji:** svih 10 loot frejmova > 33 ms u 72 koraka (A 4, B 2, W 3, nasumično) je imalo **0,0 ms**
  predgrijavanja u sebi (B: 75 ms u 0,26 s — prije početka; 65 ms u 1,12 s — poslije kraja). Najsporiji frejm u
  prozoru u kom je predgrijavanje radilo: 8,1 ms (od toga 5,8 ms predgrijavanje) na 720 px; najgori loot frejm je
  uvijek ulazni (8–29 ms). Najduži frejm predgrijavanja je ~1,5 ms budžeta + jedan skup glif (nova veličina ili nova
  stranica teksture) — na telefonu taj jedan frejm može biti 2–3× duži.
- Static na lootu je s predgrijavanjem **isti kao bez brisanja** (W): hub keš na 1,0 je opet tu, malo ranije nego
  bi ga napravila gradnja huba.

**A/B između procesa** (`startup_memory_bench.gd`, `MM_LOOT=4`, `MM_IDLE=11`, 3 + 3, P0 = brisanje, P1 = + predgrijavanje,
T0 = bez brisanja; laptop 100 % CPU):

| | 720 × 1600 P0 → **P1** (T0) | 1080 × 2400 P0 → P1 | 1440 × 3200 P0 → **P1** (T0) |
|---|---|---|---|
| `HUBBUILD` prosjek (raspon) | 549 (502–640) → **481** (398–628) (494) | 553 → 577 (isti kod: šum ±25) | 639 (581–695) → **613** (559–677) (611) |
| Najgori od prvih 11 frejmova, prosjek | 204 → **183** (178) | 197 → 209 | 234 → **228** (225) |
| Static Home | 117,6–117,9 → 117,7–118,0 | 141,2–141,3 → isto | 144,8–145,0 → 144,9–145,1 |
| Static run | 103,4–105,0 → 102,3–103,3 | 127,4–129,2 → 127,7–128,9 | 132,8–136,3 → 135,9–137,4 |
| Static loot (4 s) | 102,3–104,1 → **128,7–129,8** (131,6–132,8) | 124,7–126,4 → isto | 133,1–136,1 → **162,8–162,9** (162,2–165,3) |
| Static Arena (ustaljeno) | 119,6–120,4 → 119,4–119,9 | 144,1–146,0 → 144,5–145,9 | 150,2–154,5 → 154,7–154,9 |
| Vrh static (boot huba) | 185–192 → 186–191 | 180–181 → 179–181 | 211–214 → 212–216 |
| Predgrijavanje na lootu | 1 020 glifova, 49–59 frejmova, 94–121 ms | — | 1 014 glifova, 52–55 frejmova, 107–113 ms |

- Između procesa je šum gradnje huba ±25 ms (1080 px, isti kod u obje varijante); na 720 px se dobit vidi i ovdje.
- Arena na 1440 px ima dvije vrijednosti, 150 i 154,5–155 MB, i ranije (§ 3.6.1: 150,0–154,4). Ide zajedno s
  memorijom tekstura (152,6 prema 157,3 MB), a keš na 1,0 je u Areni prazan u svim prolazima. Proba: predgrijavanje
  **ne pravi GPU teksture** (hub 1440 px: teksture 137,62 MB prije i poslije, static 141,2 → 170,1 = keš smirenog
  huba 169,5; 3 kruga predgrijavanja i brisanja vraćaju static na 141,38).
- Zapamćeni skup raste kako hub prikazuje novi tekst: 1 014–1 020 glifova poslije prvog huba, 1 554–1 561 poslije
  povratka u Arenu sa sipanjem (brojevi, +N natpisi, tekst loota). Ograničen je sadržajem igre; predgrijavanje ide
  od najstarijih, pa kratko zadržavanje na lootu preskoči samo kraj liste.

**Izgled:** predgrijavanje dira samo keš na 1,0, iz kog se na ekranu ≠ 1080 px ne crta. Na 1080 px se uz `force`
crta upravo iz njega, pa je tamo provjera stroga: `glyph_trim_pixel_check.gd` s `MM_PIX_PREWARM=1` (pamćenje →
brisanje → `render_glyph` svih zapamćenih glifova → novi raspored i crtanje) na **720, 1080 i 1440 px × 6 ekrana (hub
sa 5 stranica i run): 0 različitih piksela, šum 0** (1 014–1 611 predgrijanih glifova po ekranu). GUT poredi i mjere i
piksele svakog glifa (`test_prewarm_bitmaps_match_layout`).

**Cijena i granice:**
- Dok je loot otvoren, static drži keš huba na 1,0: **+26 do +30 MB** (720 px 129–130, 1440 px 163 MB — na 1440 px
  iznad 150 dok traje loot). To je ista memorija koju hub drži prvih ~10 s poslije gradnje i bez ovoga; Home, run i
  Arena u ustaljenom stanju i vrh static se ne mijenjaju.
- Igrač koji ode s loota prije kraja predgrijavanja (laptop ~0,5 s; telefon vjerovatno 1–2 s) dobije djelimičnu
  korist. Retry s loota: predgrijavanje bude uzalud (≤ 1,5 ms po frejmu), a sljedeće brisanje ga ukloni.
- Na telefonu nije mjereno. Za D4 („mali RAM", § 8.1) prirodno je predgrijavanje isključiti (`prewarm_enabled = false`
  u `LowRamMode`), jer ta grana štedi baš memoriju — nije urađeno, odluka uz D4.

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
  (`change_scene_to_packed`). Izmjereno pravom putanjom igre (`hub_run_transition_bench.gd`: tap na Play →
  `main_menu._start_run()` → `SceneRouter`, po frejmu): instanciranje runa dok je hub živ dodaje **+0,3 MB**;
  Godot obriše hub **prije** `_ready` runa, a run svoje teksture i čvorove (+3–6 MB static, +6–11 MB tekstura) pravi
  tek poslije toga. Static u prelazu ostaje na nivou Homea (183,7 MB u tom mjerenju), vrh procesa ostaje vrh iz
  boota (192,8 MB), prvi frejm runa 512 ms od tapa (laptop pod opterećenjem). Raniji „vrh 204,6 MB u fazi runa"
  je bio artefakt popisa tekstura u benchu (katalog #133) — zato je U1 odbačen (§ 8).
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

### 6.1 Čistač napuštenih poslova i D4 (2026-12-27 popodne)

- GUT (scratch APPDATA, cijelo stablo s D4): **564 / 564**, 9 923 asserta — novi `test_ui_pip_abandoned_jobs.gd` (2)
  i `test_low_ram_mode.gd` (7, samo na grani D4).
- Smokeovi na konačnom kodu (`smoke-all.ps1 -Workers 1 -CleanSave`): normalno **12 / 12** (`low_ram_atlas`,
  `menu_play`, `meta_hub_flow`, `pip_rig`, `premium_pip`, `run`, `season_run`, `shop_cosmetic_buy`, `shop_looks_v2`,
  `shop_open`, `svg_source`, `wardrobe`); s `MM_LOW_RAM=1` **7 / 7** (`menu_play`, `premium_pip`, `run`,
  `shop_looks_v2`, `shop_open`, `svg_source`, `wardrobe`). Prije čistača, s D4: normalno 15 / 16 i `MM_LOW_RAM=1`
  10 / 10 (još `meta_hub`, `shop_nav`, `shop`, `swipe_snap`, `run_progress_stones`).
- `field_pip_life_smoke` pada („no seasonal interaction" na svim sezonama) i **na kodu bez D4 i bez čistača** (isti
  pad u istom satu; FPS sesija ga je zapisala kao pad pod opterećenjem i sa starim kodom) — nije od ovih izmjena.
- `low_ram_atlas_smoke` je prvo pao na kompajliranju (`ItemPreview` kao tip u `-s` skripti, katalog #46) i na
  čekanju „smirenog" huba (Settings se pod opterećenjem gradi > 40 s); sada klase učitava u toku rada i čeka samo
  Home i Shop.

### 6.2 Brisanje keša fonta na 1,0 (2026-12-28)

- GUT (scratch APPDATA, cijeli paket): **563 / 563**, 9 922 asserta — novi `test_glyph_cache_trim.gd` (6: kad se
  briše, briše li sve unose na 1,0, **isti raspored** poslije brisanja za težine 400 / 800 i 24 / 37 / 64 px — redovi,
  veličine i položaji glifova, prati `target` i prekidač, `force`, tajmer). U headless testovima je oversampling
  korijena 0,033 (prozor 64 px), pa brisanje radi svakih 10 s i u cijelom GUT-u i svim headless smokeovima.
- Smokeovi (`smoke-all.ps1 -Workers 1 -CleanSave`): normalno **11 / 11** (`collection_journal`, `home_layout`,
  `hub_chrome`, `loot_next_level`, `menu_play`, `meta_hub_flow`, `run`, `run_hud_v2`, `settings_screen`,
  `shop_open`, `text_clip_audit` — 1 584 teksta na 116 ekrana i 4 veličine prozora).
- Stres `MM_GLYPH_TRIM=force` (brisanje svakih 0,5 s, i na 1,0): 6 / 7 u prvom prolazu. `text_clip_audit` je javio
  „Twin Seeds" 16 px ispod ruba stranice u sheetu nadogradnji, a ponovljen prolaz je bio **OK**. Sheet ulazi preko
  `SheetSlide`, koji na sporim frejmovima namjerno usporava. Uz brisanje svakih 0,5 s (ponovna rasterizacija pri
  svakom novom rasporedu) nije stigao do kraja za 0,6 s koliko audit čeka. Audit mjeri položaje kontrola, ne keš.
- Provjera piksela (§ 3.6.1): 18 / 18 ekrana isto.
- `run_bench.ps1` propušta i redove `GLYPH`.

### 6.3 Predgrijavanje glifova na lootu (2026-12-28)

- GUT (scratch APPDATA, cijeli paket): **570 / 570**, 9 954 asserta. `test_glyph_cache_trim.gd` ima 13 testova, 7
  novih: predgrijavanje vraća iste glifove u keš na 1,0, a novi raspored poslije njega ne dodaje nijedan; isti
  raspored poslije predgrijavanja; **iste mjere i pikseli** svakog glifa (`render_glyph` prema rasporedu, 160
  glifova); brisanje čeka dok je loot otvoren i 4 s poslije; zadrška prestaje poslije 60 s; ništa se ne dešava kad je
  brisanje isključeno ili na 1080 px; brisanje dok je hub na ekranu pamti glifove.
- Smokeovi (`smoke-all.ps1 -Workers 1 -CleanSave`), svi koji otvaraju loot ili izlaze iz huba: normalno **20 / 21**
  (`collection_journal`, `endless_goals`, `field_run_gate`, `fix_tel6`, `home_layout`, `hub_chrome`, `levels_endless`,
  `loot_ad_retry`, `loot_camp_nav`, `loot_next_level`, `menu_play`, `meta_hub_flow`, `run_hud_v2`, `run_redesign`,
  `run_revive_resume`, `run`, `settings_screen`, `shop_open`, `text_clip_audit`, `tutorial_flow`).
  `run_golden_bush_smoke` je javljen kao „no OK line": ispisuje `run_golden_bush_smoke: OK` (s dvotačkom), a
  `smoke-all.ps1` traži `<ime> OK`. Izašao je s 0, a u logu piše OK, pa je smoke prošao. Neslaganje je postojalo i
  prije (`3a3b2f4`) i nije dirano.
- Stres `MM_GLYPH_TRIM=force` (brisanje svakih 0,5 s; zadrška i predgrijavanje rade na svakom lootu): **7 / 7**
  (`levels_endless`, `loot_ad_retry`, `loot_camp_nav`, `loot_next_level`, `meta_hub_flow`, `run_revive_resume`,
  `text_clip_audit`).
- Provjera piksela s `MM_PIX_PREWARM=1`: 18 / 18 ekrana isto (§ 3.6.2). Slike za 1080 px (A = prije, B = crtano iz
  predgrijanih glifova) su u bilješkama sesije (`glyph-prewarm-slike/1080`).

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

#### V1 — šta pogledati u Play Consoleu prije odluke

**Važno prije svega:** V1 igraču ne smanjuje skidanje ni za bajt. Iz AAB-a Play svakom telefonu šalje samo
biblioteku za njegov ABI, pa telefon s arm64 i danas skida ≈ 46 MB. V1 smanjuje samo AAB (72,7 → ~46,8 MB) i
skraćuje export. Cijena je da telefoni koji imaju **samo** 32-bitni ABI (armeabi-v7a) više ne mogu instalirati
igru, a oni koji je imaju ne dobijaju ažuriranja. To su najčešće Android Go telefoni s 1–2 GB RAM-a: 64-bitni čip,
ali 32-bitni Android. Zato je prag strog.

Koraci (nazivi menija su iz Googleove pomoći; u konzoli mogu biti malo drugačiji, nisam ih vidio uživo):

1. **Play Console → Release → Reach and devices → Overview** (Doseg i uređaji). Ako tu postoji podjela publike
   po ABI-ju / „Native platform", pročitaj udio uređaja koji imaju samo `armeabi-v7a`. To je broj za odluku.
2. Ako te podjele nema:
   - **Release → Reach and devices → Device catalog** → filter **All devices** → dugme za export (gore desno).
     CSV ima kolone RAM, System on Chip i **ABIs**.
   - **Statistics** → metrika **Installed audience** (aktivni uređaji), period 30 dana, podjela po **Device** →
     export CSV. Isto ponoviti za **Device acquisitions** (nove instalacije).
   - U tabeli spojiti ta dva CSV-a po modelu uređaja (VLOOKUP). „Samo 32-bit" su uređaji kod kojih kolona
     ABIs ima `armeabi-v7a`, a nema `arm64-v8a`.
   - Udio = zbir aktivnih instalacija na „samo 32-bit" modelima / sve aktivne instalacije. Isto za nove
     instalacije.
3. Dodatna provjera, bez rizika: AAB bez armeabi-v7a postaviti samo na **interno testiranje**. Na stranici
   izdanja Play Console javlja koliko uređaja manje podržava. U Device catalogu ti uređaji imaju razlog
   „Unsupported ABI". AAB za Play pravi samo `release-check.ps1`, pa bi taj AAB trebao svoj preset kroz kapiju.
   Zato je ovo samo opcija.

**Prag za odluku:**

| Udio „samo 32-bit" | Odluka |
|---|---|
| ≥ 0,5 % aktivnih uređaja **ili** ≥ 0,5 % novih instalacija (30 dana) | **Ne raditi V1.** Gubi se stvarna publika, a igrač ništa ne dobija. |
| < 0,5 % i jedno i drugo | V1 je moguć, ali dobit je samo manji AAB i brži export. Raditi ga samo ako AAB ili vrijeme exporta postanu problem: Play dozvoljava 200 MB za osnovni modul, a imamo 72,7 MB. |

Moja preporuka: V1 ne raditi dok AAB ne postane problem, bez obzira na udio.

## 8. Odluke za vlasnika (memorija i start)

Ništa od ovoga nije primijenjeno: svaka stavka mijenja ono što igrač vidi ili kada nešto radi. Uštede su u brojaču
tekstura renderera (≈ × 1,33 sirovog) na telefonu 1080 px.

| # | Šta | Ušteda | Šta igrač primijeti / rizik | Effort |
|---|---|---:|---|---|
| **D1** | Pregledi Pipa u Shop → Looks traže atlas tek kad je Shop trenutna ili susjedna stranica (ne već na Homeu) | **~32 MB** na Homeu i u runu (dok igrač ne otvori Shop) | Pri prvom swipeu Journal → Shop kartice Looksa 1–2 s pokazuju rezervu dok se atlasi crtaju; 5 uploada atlasa (svaki frejm ~270 ms na opterećenom laptopu, katalog #126) pada dok igrač gleda Journal/Shop umjesto na startu. Poništava namjernu odluku iz #126 („spremne prije prvog ulaska"). | S |
| **D2** | Pri ulasku u run osloboditi atlase svih skinova osim opremljenog | **~32 MB** tokom runa (run je faza s najviše tekstura, 116 MB) | Poslije runa Shop ponovo crta preglede (CPU na pomoćnoj niti + upload na glavnoj) → kartice opet kratko prazne; Wardrobe/izbor skina može sinhrono crtati atlas (trzaj). | S–M |
| **D3** | Pri ulasku u run `clear_size_cache()` na Nunitu (na ekranu ≠ 1080 px keš na 1,0 se već briše — § 3.6.1; D3 bi tamo štedio samo keš iz kog se crta) | do ~25 MB tekstura + ~19 MB static tokom runa (manje za veličine koje run sam crta) | Prvi frejmovi runa crtaju svoje veličine (mali trzaj); povratak u hub ponovo crta ~30 veličina ≈ 125 ms na opterećenom laptopu (vidljiv trzaj na ulazu u hub). | S |
| **D4** | „Mali RAM" način: D1 + D2 samo na telefonima s ≤ 3 GB RAM-a (`OS.get_memory_info()`). **Napravljen na grani `claude/opt-mem-decisions`** (1 commit na vrhu te grane, nije na ovoj grani) — § 8.1 | **−37 MB tekstura** na Homeu, u runu i u Areni (dok igrač ne ode na Journal / Shop); static ~isto (−1,6 MB); vrh static −4 do −9 MB | Na jačim telefonima sve ostaje isto; na slabim: kartice Looksa se crtaju tek kad igrač dođe na Journal (frejmovi Journala do ~78 ms dok se atlasi uploadaju), poslije runa opet. Dvije putanje koda. | M (gotovo) |
| ~~U1~~ | ~~Osloboditi hub **prije** instanciranja runa~~ — **odbačeno mjerenjem, nije napravljeno** | **0** — Godot već obriše hub prije `_ready` runa; preklapanje je samo instanciranje runa (+0,3 MB), static u prelazu ostaje na nivou Homea (183,7 MB), vrh procesa je vrh iz boota (192,8). Raniji broj „204,6 → ~150–160 MB" je bio artefakt bencha (katalog #133). | U1 bi **dodao** snimak ekrana za prelaz (~10 MB slika + tekstura na 1080 × 2400) i jedan frejm kašnjenja. | — |
| A1 | Manje slike: `title_bloom_album.png` 2160 → 1080 px, `seed.png` 512 → 256 | −0,7 + −0,75 MB sirovo | Blago mekše na 1440 px telefonima — treba pogledati. | S |
| A2 | Cvijeće 256² → 192² | ~−5,7 MB sirovo | Detalj cvijeta u Journalu crta veće → mekše; mijenja izgled. | S |
| S-P1 | Start: prvi autoload odmah traži `main_menu.tscn` u threadu, da se scena huba i Home učitavaju dok se GameState prevodi (8,2 s autoloada + 2,7 s scene huba se danas ne preklapaju) | procjena nekoliko sekundi na opterećenom laptopu; na telefonu nemjereno | **Srednji–visok:** dvije niti istovremeno prevode GDScript s istim zavisnostima; Godot 4.7 to podržava, ali greška bi bila rijedak pad na startu. Treba zaseban zadatak: A/B + mnogo startova na telefonu. | M |

Preporuka: ništa od D1–D3 za sve telefone. Static je s čistačem (§ 3.3) na nivou cilja, a teksture nisu u tom broju.
Prvo pogledati Android vitals (LMK / ANR po RAM-u uređaja); ako slabi telefoni padaju, spojiti D4 s grane
`claude/opt-mem-decisions` (gotov i testiran, § 8.1).

### 8.1 D4 — „mali RAM" način (grana `claude/opt-mem-decisions`, 1 commit na vrhu ove grane)

- **Kada:** `LowRamMode.on()` — `OS.get_memory_info()["physical"]` ≤ 3,2 GiB. Android javlja MemTotal bez dijela
  kernela: telefon od „3 GB" ~2,7–2,9 GiB, od „4 GB" ~3,4–3,7 GiB. Nepoznat RAM (−1) → isključeno. `MM_LOW_RAM=1/0`
  za testove i bench.
- **D1** (`ItemPreview._may_request_atlas`): pregled skina u Looksu traži atlas tek kad je i vertikalno blizu
  vidljivog dijela skrola (kao do sada) **i** najviše jednu stranicu huba lijevo / desno (`near_hub_page`) — sa Homea
  (Shop je dvije stranice dalje) ne traži ništa, sa Journala da.
- **D2** (`run_controller._ready` → `UiPip.release_unused_atlases()`): pri ulasku u run (hub je već obrisan, § 4.3)
  ostaju nošeni skin i skinovi živih Pipova; napušteni poslovi se čiste kao u § 3.3.
- **Ne mijenja:** jači telefoni (ista putanja koda), Pip na polju / u runu / traka (uvijek nošeni skin), Wardrobe i
  kupovina (crtaju svoj atlas kao do sada).

A/B naizmjenično na konačnom kodu (s čistačem), 720 × 1600 (tipičan ekran telefona od 3 GB), 3 + 3, laptop 100 % CPU:

| | Normalno | D4 |
|---|---:|---:|
| Home teksture / static | 85,7 / 145,9–146,0 MB | **48,4** / 144,3 MB |
| Home čvorova | 3 093 | 2 628 (Pip u 5 kartica Looksa se ne pravi) |
| Journal teksture / static | 90,1 / 143,7 MB | 90,1 / 143,6–143,7 MB (atlasi napravljeni) |
| run teksture / static | 99,1–99,8 / 130,4–131,2 MB | **61,9–62,5** / 130,2–131,0 MB |
| Arena teksture / static | 95,1–96,3 / 149,6–151,1 MB | **57,9–58,9** / 148,0–149,5 MB |
| Vrh static | 186,7–191,5 MB | 182,5 MB |
| Vrh RAM-a procesa (laptop) | 456–467 MB | 441–450 MB |
| Home: frejmova > 100 ms (najgori) | 3 / 3 / 3 (283–338 ms) | 1 / 2 / 0 (67–108 ms) |
| Journal: frejmova > 100 ms (najgori) | 0 / 0 / 0 (14–41 ms) | 0 / 0 / 0 (66–78 ms) |
| Do smirenog Homea | 17,6–18,2 s | 17,5–18,2 s |

Na 1080 × 2400 (1 + 1, prije čistača) isto: teksture Home 113,4 → 76,1, run 129,4 → 92,0, Arena 126,5 → 89,1 MB.
Prvi A/B (prije čistača) je pokazivao i −20 MB static — to je bio napušten posao (katalog #141), ne D4.

**D4 s brisanjem keša fonta na 1,0** (§ 3.6.1; grana je 2026-12-28 rebase-ovana na vrh ove grane, i dalje 1 commit iznad nje). Brisanje ne dira
atlase ni D4 kod, pa su uštede nezavisne i sabiraju se. A/B 720 × 1600, 2 + 2 naizmjenično, `MM_IDLE=11`,
`MM_JOURNAL=1`, laptop 100 % CPU:

| | Normalno | D4 |
|---|---:|---:|
| Home teksture / static | 85,2 / 117,7–117,8 MB | **47,9** / 116,0 MB |
| Journal teksture / static | 89,6 / 114,9–115,1 MB | 89,6 / 114,9–115,0 MB |
| run teksture / static | 98,8–99,3 / 99,3–101,9 MB | **61,3–62,0** / 100,0–101,8 MB |
| Arena teksture / static | 94,8–95,8 / 119,1–120,4 MB | **57,7–58,4** / 117,9–118,8 MB |
| Vrh static | 191,9–195,4 MB | 182,5 MB |
| Vrh RAM-a procesa (laptop) | 461–462 MB | 428–431 MB |

Testovi grane na novom vrhu: GUT **570 / 570** (9 950 asserta); smokeovi `low_ram_atlas`, `menu_play`, `run`
normalno 3 / 3 i `menu_play`, `run`, `shop_open` s `MM_LOW_RAM=1` 3 / 3.

Testovi grane: GUT `test_low_ram_mode.gd` (prag, prekidač, `near_hub_page`, oslobađanje, napušteni poslovi, živi
Pipovi), smoke `low_ram_atlas_smoke` (Home samo nošeni skin, Journal crta atlase, Shop pokazuje Pipa na vidljivim
karticama, run samo nošeni, Home poslije runa samo nošeni) i povezani smokeovi u oba načina (§ 6).

## 9. Za sesiju „Optimizacija FPS-a" (vrijeme frejma — zapisano, nije mijenjano)

- Boot huba: frejmovi 260–300 ms, jedan s +5,3 MB tekstura (atlas Pipa završen na glavnom threadu).
- Home prvih 3 s: dva frejma ~270–280 ms, svaki +5,3 MB tekstura = upload Pip atlasa (`UiPip` finish na glavnom).
- Home prvih 6 s na 720 × 1600: 3–6 frejmova 270–340 ms. Dvije vrste: upload atlasa (+5,3 / +10,7 MB tekstura,
  skripte ~15 ms) i `UiPip._raster_on_main` (skripte ~270–300 ms: posao na niti nije završio za 1,2 s pa se atlas
  crta na glavnom threadu — 4 od 7 atlasa pod opterećenjem). D4 ih na slabim telefonima pomjera na Journal
  (tamo najgori frejm 66–78 ms, § 8.1).
- Ulaz u Arenu poslije runa: +491 čvor u jednom frejmu (91 ms) i +196 čvorova / +4,4 MB u prvom.
- Run (country_bloom): frejmovi ~295 ms u 10,7 s i 164 ms u 11,65 s (skripte 295 ms) — bez novih čvorova i
  tekstura.
- Arena sipanje: najgori 78 ms.

## 10. Otvoreno

- **Cold start < 3 s** se na ovom laptopu ne može provjeriti (prazan projekat 109–176 s). Treba mjerenje na
  telefonu: Play Console → Android vitals → vrijeme pokretanja, ili `adb shell am start -W` na pravom uređaju.
- **Memorija na 1440 px i 720 px telefonu** izmjerena (§ 3.6). Drugi glyph keš se briše (§ 3.6.1, −29 do −32 MB
  static); Arena na 1440 px je ostala na 150–154 MB. Ideja, nije probana: MSDF font za Nunito (jedan keš za sve
  veličine; mijenja ivice teksta). Cijenu brisanja pri povratku u hub vraća predgrijavanje na lootu (§ 3.6.2);
  koliko traje na telefonu nije mjereno (laptop ~0,5 s loota).
- Odluke D1–D4, A1–A2, S-P1 (§ 8) i paket V1–V3, S3-W (§ 7.4) čekaju vlasnika (U1 je odbačen mjerenjem). D4 je
  gotov na grani `claude/opt-mem-decisions` (= ova grana + 1 commit).
- Sve izmjene su provjerene na laptopu (A/B, GUT, smokeovi); na telefonu nisu probane.

## Povezano

- [[performanse]] · [[06-production/build-23/paket-i-performanse|paket-i-performanse]] · [[greske-katalog]] ·
  [[scope-i-granice]] · [[05-technical/_index|← Tehničko]]
