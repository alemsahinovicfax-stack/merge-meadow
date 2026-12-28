---
type: tehnicko
status: aktivan
milestone: M8
tags: [tehnicko, audio, zvuk, performanse, paket, build-24]
povezano:
  - zvuk-izvjestaj
  - audio-direction
  - performanse
  - greske-katalog
  - CHECKPOINT
ai_sažetak: "Audit zvuka cijele igre na build 24 (2026-12-28): glasnoća svih 60 efekata i 24 teme je na cilju, rafali rade po pravilima, ali pun bazen od 12 glasova prekine fanfaru, a rafal coina je ~3 dB glasniji od fanfara (do 6,5 kad se tonovi poklope); zvuk je 5,7 MB od 72,8 MB AAB-a i nema uštede koja se ne čuje. 4 pitanja za vlasnika; Z3 i Z4 su spremni na grani claude/audio-z3-z4 (§ 9)."
---

# Audit zvuka — build 24

Roditelj: [[05-technical/_index|Tehničko]] · prvi izvještaj o zvuku: [[zvuk-izvjestaj]] · pravila miksa: [[audio-direction]].

Urađeno 2026-12-28 na grani `claude/audio-opt-b24` (iz `claude/build24-integration` a483b75). Katalog:
`game/data/audio/sounds.json` (60 efekata u 63 fajla, 24 teme). Sve je mjereno tiho
(`--audio-driver Dummy`, Python + ffmpeg), na kopiji savea.

## Ukratko

- **Glasnoća je u redu.** Svaki efekat je tačno na cilju svoje kategorije (odstupanje 0,0 dB po mjeri
  generatora), a kategorije idu pravim redom: UI najtiši, pa meki, igra, nagrade i velike fanfare. Sve 24
  teme su unutar 0,1 dB od svog cilja. Šest kratkih zvukova po standardnom LUFS-u izgleda tiše; to je
  posljedica mjere za vrlo kratke zvukove i namjernih korekcija iz miksa 2026-10-14. Prijedlog: ostaviti.
- **Rafali rade po pravilima** (cooldown, najviše 3–4 glasa istog zvuka, lanac tona). Imaju dva nalaza:
  1. **Pun bazen prekida fanfaru.** Kad 12 glasova svira, AudioManager prekine onaj koji najduže svira. To
     je obično fanfara (`purchase_ok`, `field_clear`, `unlock`). Simulacija i Godot daju isto.
  2. **Rafal coina je glasniji od fanfare.** Do četiri coina sviraju zajedno, a ton raste. S nasumičnim
     pitchem kao u igri rafal je ~3 dB glasniji od fanfare (najviše ~4). Samo kad svi coini imaju isti ton,
     razlika je ~6,5 dB (ispravka u § 3, [[greske-katalog]] #214).
- **CPU je zanemariv.** `play()` traje ~0,2 ms na laptopu (sam Godot ~0,1 ms). Poziv koji cooldown odbije
  traje 5 µs. Više od 12 glasova nikad ne svira.
- **Paket:** zvuk je **5,7 MB od 72,8 MB AAB-a** (muzika 5,17 MB, efekti 0,54 MB). Efekti su već mono i
  kompresovani (QOA), a nijedan od 63 fajla nema tišinu na kraju. **Nema uštede koja se ne čuje.** Najveća
  moguća ušteda je muzika na 32 kbps (−2,3 MB), ali se čuje.
- **Urađeno:** u auditu u zvuku i kodu igre nije mijenjano ništa, jer ništa nije trebalo. Dodan je test
  `audio_burst_bench.gd` za rafale. Poslije toga su Z3 i Z4 urađeni na grani `claude/audio-z3-z4`, gdje
  čekaju odluku (§ 9).
- **Za vlasnika:** 4 pitanja (§ 6), u glavnom spisku pitanja kao Z3–Z6.

## 1. Kako je mjereno

| Šta | Kako |
|---|---|
| Glasnoća 150 ms | Mjera generatora (`sfx_gen.short_term_db`): najglasnijih 150 ms, približno K-ponderisano, dBFS. Po njoj su postavljeni `db` u katalogu i ciljevi kategorija. |
| LUFS-M | ffmpeg `ebur128` (standard BS.1770), najglasnijih 400 ms. Provjera drugom mjerom. Za zvuk kraći od 0,4 s ova mjera daje manju vrijednost. |
| „u igri" | Vrijednost fajla + `db` iz kataloga, SFX slider na 100 (default). Muzika: slider 80 (−3,9 dB). |
| Rafali | (a) `scripts/audio/audit_burst_sim.py`: pravi WAV-ovi se sabiraju po pravilima AudioManagera (cooldown, glasovi, krađa, lanac, `db`); (b) `game/scripts/dev/audio_burst_bench.gd` u Godotu: koliko poziva prođe, glasovi, ko je prekinut, trajanje `play()`. |
| Paket | Veličine `.sample` / `.oggvorbisstr` iz importa i sadržaj `merge_meadow.aab` (build 22, isti zvuk). |
| Prijedlozi | ffmpeg probe: efekti u OGG Vorbis q4, efekti na 22,05 kHz, muzika na 32 kbps. Veličine su izmjerene, ne procijenjene. |

Mjerenje se ponavlja sa `python scripts/audio/audit_measure.py out.json` (glasnoća, format, stereo, tišina,
visoke frekvencije; treba numpy + ffmpeg) i `python scripts/audio/audit_burst_sim.py` (rafali).

## 2. Glasnoća

### 2.1 Po kategoriji

| Kategorija | Efekata | Cilj (150 ms) | U igri (150 ms) | LUFS-M u igri (raspon · sredina) | Najviši vrh |
|---|---:|---:|---:|---|---:|
| ui | 13 | −23 | −23,0 (seed_land −25, korekcija −2) | −35,4 … −27,5 · −28,6 | −6,4 (`reward_tick`) |
| soft | 17 | −21 | −21,0 | −27,6 … −23,3 · −25,3 | −6,8 (`pip_cough`) |
| game | 16 | −18 | −18,0 (6 s korekcijom: −19 … −23) | −28,1 … −20,2 · −22,6 | −4,4 (`run_hit`, `run_seed`) |
| reward | 10 | −16 | −16,0 | −19,6 … −17,5 · −18,3 | −7,0 (`run_fail`) |
| big | 4 | −15 | −15,0 | −17,2 … −15,8 · −16,9 | −5,8 (`unlock`) |

- Svih 60 efekata je `source: synth` i svaki je na cilju (odstupanje 0,0 dB): katalog odgovara fajlovima.
- Red kategorija važi i po LUFS-u: sredine −28,6 < −25,3 < −22,6 < −18,3 < −16,9.
- Nijedan efekat ne klipuje: najviši vrh u igri je −4,4 dBFS, a Master ima limiter na −1 dB.

### 2.2 Muzika

24 teme, sve OGG Vorbis, mono, 24 kHz, 35–53 kbps, 22,9–61,9 s:

| Nivo | Teme | U fajlu (LUFS) | Sa `db` iz kataloga | U igri (slider 80) |
|---|---:|---|---|---|
| home | 8 | −17,0 … −12,6 | **−24,0** (sve) | −27,9 |
| arena | 8 | −17,6 … −13,4 | **−24,0 … −24,1** | −28,0 |
| run | 8 | −16,9 … −12,6 | **−27,0 … −27,1** | −30,9 |

Sezone su izjednačene unutar 0,1 LU. Run je namjerno 3 dB tiši, da se čuju coini i prepreke.

### 2.3 Šta odskače (prijedlog: ostaviti)

Šest efekata je ≥ 3 LU ispod sredine svoje kategorije po LUFS-u. Po mjeri generatora su svi na cilju.

| Zvuk | Kategorija | Od sredine (LUFS-M) | Zašto | Prijedlog |
|---|---|---:|---|---|
| `seed_land` | ui | −6,8 | 50 ms (LUFS kratki zvuk mjeri niže) + namjerna korekcija −2 dB: sipanje u Areni je bilo najglasniji trenutak miksa (2026-10-14) | ostaviti |
| `ui_slider` | ui | −5,9 | 30 ms, svira svakih 55 ms dok se slider vuče; tih po zamisli | ostaviti |
| `seed_pick` | ui | −3,7 | 60 ms klik | ostaviti |
| `muncher_chomp` | game | −5,5 | namjerna korekcija −5 dB (žvakanje se ponavlja) | ostaviti |
| `run_seed` | game | −3,2 | namjerna korekcija −3 dB (sjemenke u runu su česte) | ostaviti |
| `lane` | game | −3,1 | namjerna korekcija −2,5 dB (svaki potez prstom) | ostaviti |

S druge strane, najviše iznad sredine je `muncher_awake` (+2,4 LU), pa `crystal_fly` (+2,0) i `ui_play` (+1,6).
To su duži zvukovi (0,5–0,75 s), a duži zvuk po LUFS-u izgleda glasnije. Razlika je ispod 3 LU, pa nije
nalaz.

Cijela tabela je u § 8.

## 3. Rafali i polifonija

**Kako radi AudioManager:**
- 12 playera za efekte i 2 za muziku.
- Svaki zvuk ima `cooldown_ms`: poziv unutar tog vremena se tiho odbije.
- Svaki zvuk ima `max` glasova; kad ih je više, prekine se njegov najstariji.
- Kad je svih 12 playera zauzeto, prekine se zvuk koji najduže svira, bez obzira koji je.
- Lanac podiže ton svakim korakom (`coin` +1 polustepen, do 7; `reward_tick` do 12; `merge` korak izvana,
  do 9).

**Gdje ima rafala u igri:**
- `reward_tick`: komad stiže svakih 45 ms (ScatterBurst), najviše 24 komada u letu (berba, ★3 u Journalu,
  žbun u runu).
- `coin`: Level Path nagrada (komad po komad), držanje „Sell” u Campu (ton se penje), coini u runu i Areni.
- `merge`: combo u Areni.

| Rafal | Poziva | Prođe (Godot) | Najviše glasova | Glasnije od jednog (150 ms) | Vrh zbira | Limiter reže | Prekinut tuđi zvuk |
|---|---:|---:|---:|---:|---:|---:|---|
| `reward_tick` svakih 45 ms | 30 | 30 | 3 | +4,0 dB | −6,4 dBFS | 0 | — |
| `reward_tick` svakih 15 ms (3–4 rafala odjednom) | 30 | 16 | 3 | +5,0 dB | −6,2 | 0 | — |
| `reward_tick` u istom frejmu | 30 | 1 | 1 | 0 | −6,4 | 0 | — |
| `coin` svakih 20 ms | 30 | 19 | 4 | **+9,5 dB** | −5,0 | 0 | — |
| `coin` svakih 40 ms | 30 | 30 | 4 | **+9,5 dB** | −5,0 | 0 | — |
| `merge` combo, svakih 90 ms | 20 | 20 | 3 | +2,6 dB | −7,2 | 0 | — |
| oluja: tick + coin + merge + tap svakih 8 ms | 60 | 26–50 | 12/12 | +8,1 dB (od coina) | +0,2 | 1,2 dB | rijetko, samo kratki (tick, coin) |
| ista oluja, a prije nje `purchase_ok` + `field_clear` + `unlock` | 63 | 17–36 | 12/12 | — | +1,9 | 2,9 dB | **fanfare** (u 4 od 5 pokretanja sve tri, u 1 samo `purchase_ok`) |

„Prođe” u oluji zavisi od opterećenja laptopa: 3–4 druge sesije i ~1 s rastegnute petlje. Glasnoća i vrh su iz
simulacije, a ostalo iz Godota (5 pokretanja, isti obrazac).

**Šta znači:**
- **Rafal ne zvuči slomljeno.** Odbijeni poziv je tih. Prekinut glas istog zvuka odmah zamijeni isti
  zvuk, a Godot 4 pri zaustavljanju radi kratak fade, pa klik ne bi trebalo da se čuje. Ovo nije slušano,
  jer je mjereno s Dummy driverom. Limiter radi samo u vještačkoj oluji (do 2,9 dB).
- **Fanfara se prekida.** U `_voice_for`, kad je bazen pun, prekine se „najstariji” glas, a to je baš
  najduži i najvažniji zvuk. U igri se to desi kad fanfara (kupovina, otključavanje, čisto polje) svira dok
  se puni rafal od 12 kratkih zvukova. To je rijetko, ali baš u trenucima nagrade. → pitanje **Z3**.
- **Rafal coina je preglasan.** −8,5 dB u 150 ms je 6,5 dB iznad cilja fanfara (−15), jer 4 coina
  sviraju zajedno, a ton raste. To je najgori slučaj; tipično je ~3 dB (ispravka ispod). → pitanje **Z4**:

  | Varijanta | Rafal coina (150 ms) | Iznad jednog coina |
  |---|---:|---:|
  | sada: najviše 4 glasa | −8,5 | +9,5 dB |
  | najviše 3 glasa | −9,9 | +8,1 dB |
  | najviše 2 glasa | −12,4 | +5,6 dB |
  | 4 glasa, svaki dodatni −2 dB | −14,5 | +3,5 dB |
  | 4 glasa, svaki dodatni −3 dB | −15,9 | +2,2 dB |

  **Ispravka (2026-12-28, slušanje Z3/Z4):** brojevi iznad su najgori slučaj. Simulacija je svakom coinu davala
  isti ton (sredinu raspona pitcha), pa se talasi sabiraju koherentno. Igra daje svakom coinu nasumičan pitch
  0,99–1,01. S tim (24 nasumična pokretanja, 16 coina svakih 40 ms, `scripts/audio/listen_z3_z4.py`) je:

  | Varijanta | Rafal coina (150 ms), medijana | Iznad fanfare `unlock` (−15,0) | Najviše |
  |---|---:|---:|---:|
  | sada: najviše 4 glasa | −12,0 | +3,0 dB | +4,2 dB |
  | najviše 2 glasa | −13,8 | +1,2 dB | +1,8 dB |
  | 4 glasa, svaki dodatni −2 dB | −15,1 | −0,1 dB | 0,0 dB |

  Zaključak ostaje isti: samo −2 dB po glasu daje rafal glasan kao fanfara. Razlika danas je ~3 dB, a ne 6,5
  ([[greske-katalog]] #214).

### 3.1 CPU

| Mjerenje (laptop, opterećen) | Medijana | p95 |
|---|---:|---:|
| `AudioManager.play()` koji svira | 0,22 ms | 0,5–2 ms |
| sam Godot `AudioStreamPlayer.play()` | 0,10 ms | 0,2–0,4 ms |
| od toga: ponovno postavljanje streama | ~0,03 ms | |
| od toga: izbor glasa (`_voice_for`, 12 playera) | ~0,03 ms | |
| poziv koji cooldown odbije | 0,005 ms | |
| prvo učitavanje efekta koji nije u kešu | 2–4 ms | (desi se samo ako zvuk zatreba prije pozadinskog učitavanja; na startu se svi efekti učitaju u pozadini za 0,7–2,8 s, a prvi put poslije importa za 6,3 s) |

Pojedinačni skokovi do nekoliko ms postoje i kod jednog tapa bez rafala, pa su od opterećenja laptopa, a ne
od zvuka. U rafalu cooldown pusti najviše ~1 zvuk po frejmu po vrsti. Zato je trošak ispod 1 ms po frejmu i
u oluji. Miksanje radi na audio threadu i ima tvrdu granicu od 12 + 2 glasa. QOA i Vorbis su jeftini za
dekodiranje, a A/B FPS iz [[zvuk-izvjestaj]] nije pokazao razliku. **Odluka:** ne optimizovati. Ušteda bi
bila ~0,03 ms po pozivu, a svaka izmjena AudioManagera nosi rizik.

## 4. Import, paket i memorija

### 4.1 Format

| Grupa | Fajlova | Izvor | Import | Petlja | U paketu | U memoriji |
|---|---:|---|---|---|---:|---|
| Efekti | 63 (60 id) | WAV 16-bit **mono** 44,1 kHz, 0,03–1,72 s; izvor 2,7 MB | `compress/mode=2` (QOA), bez trim / normalize / force | ne (`loop_mode=0`) | **0,54 MB** (0,57 MB `.sample`) | ~0,57 MB, svi učitani na startu, u pozadini |
| Muzika | 24 | OGG Vorbis **mono** 24 kHz, 35–53 kbps; 5,15 MB | `oggvorbisstr` | petlju postavlja AudioManager iz kataloga (`loop: true`) | **5,17 MB** (5,55 MB raw) | najviše 4 teme u kešu (`MUSIC_CACHE`), ~0,7–1,4 MB |
| `.import` fajlovi | 87 | | | | 0,01 MB | |

Ukupno je zvuk **5,7 MB od 72,8 MB AAB-a (7,9 %)** (build 22, isti zvuk kao build 24) i **~1,3–2 MB RAM-a**. Cilj RAM-a je < 150 MB.

Pojedinačne veličine efekata su u § 8 (trajanje). Najveći je `run_finish.sample`: 30 KB.

### 4.2 Bez pitanja (ne čuje se) — provjereno, ništa za uraditi

| Provjera | Rezultat | Akcija |
|---|---|---|
| Stereo, a L = R | 0 od 63 efekta i 0 od 24 teme su stereo (sve je već mono) | — |
| Tišina na kraju > 100 ms ispod −70 dB | 0 od 63 (generator reže rep na −66 dB); i na početku 0 | — |
| Postavke importa | efekti: QOA, bez `force/*`, bez trim/normalize; muzika: stream | — |
| Fajlovi koje katalog ne koristi | 0 | — |
| Izvorni WAV/OGG u paketu | ne, u AAB-u su samo importovani (`.sample`, `.oggvorbisstr`) | — |

### 4.3 Prijedlozi (čuje se ili ne vrijedi) — izmjereno

| Prijedlog | Ušteda u AAB-u | Šta se mijenja | Preporuka |
|---|---:|---|---|
| Muzika 24 kHz mono **32 kbps** (sada ~45) | **−2,3 MB** (5,15 → 2,83 MB izvor) | Vorbis na 32 kbps gubi sjaj zvona i harfe. Ponovno kodiranje postojećeg OGG-a = gubitak još jednom; treba `music_gen.py` iz izvora | **ne sada**; pitanje Z5 |
| Efekti na **22,05 kHz** | −0,29 MB (0,57 → ~0,29 MB) | 31 od 63 efekta ima zvuk iznad 11 kHz (iskre, led, zvona: `muncher_thaw`, `muncher_freeze`, `crystal_fly`, `field_clear`, `gift`…), on bi nestao | ne |
| Efekti u **OGG Vorbis** (q4) | −0,06 MB | Vorbis ima zaglavlje ~3–4 KB po fajlu pa kod kratkih zvukova skoro ništa ne štedi; dekodiranje sporije od QOA | ne |
| Efekti na **IMA-ADPCM** | 0 | ista veličina kao QOA, lošiji zvuk | ne |

Za manje skidanje je bolji put V2 + V3 (Godot bez 3D + R8, ~10 MB) iz [[optimizacija-memorija-start-paket]]
(grana `claude/opt-mem-start-pkg-33cc01`). Zvuk je samo 5,7 MB cijelog paketa.

## 5. Provjera

Testovi su na grani bez izmjena u igri, jedan Godot proces, tiho, `APPDATA` na kopiji:

| Test | Čist save | Kopija savea vlasnika |
|---|---|---|
| `audio_smoke` | ✅ 44 s | ❌ (vidi niže) |
| `journal_claim_smoke` | ✅ 58 s | ❌ (vidi niže) |
| `hub_coin_count_smoke`, `run_golden_bush_smoke`, `arena_pest_rescue_smoke`, `daily_goals_smoke`, `meadow_trophy_smoke`, `new_seed_toast_smoke`, `run_near_miss_smoke`, `endless_goals_smoke`, `ember_fen_smoke`, `arena_tab_news_smoke`, `fix_tel6_smoke`, `app_update_smoke` | ✅ svih 12 (39–134 s) | — |
| GUT | ✅ 555 / 555 testova, 9887 provjera | — |
| `audio_burst_bench` | radi (5 pokretanja), § 3 | |

- Čist save je ono što koristi `release-check.ps1` (kapija za Play).
- `run_golden_bush_smoke` i `run_near_miss_smoke` pišu `ime: OK` (s dvotačkom). Exit je 0 i nema
  `SCRIPT ERROR`, pa su prošli.
- Na kopiji savea vlasnika ova dva testa padaju zbog stanja savea, ne zbog koda. Kod igre na grani je isti
  kao na `claude/build24-integration` (`git diff --ignore-cr-at-eol` je prazan):
  - `audio_smoke`: tap na vreću otvori kapiju Arene (prag 50 sjemenki za prvu sesiju), pa umjesto
    `pour` svira `ui_open`;
  - `journal_claim_smoke`: u saveu čekaju i druge ★3 nagrade, pa značka poslije dva claima nije 0.
- `smoke-all` nije pokretan.

## 6. Pitanja za vlasnika

Ova 4 pitanja su u glavnom spisku [[pitanja-zvuk-pokret-fps]] (grana `claude/ui-kit-f5144a`) pod istim
oznakama, **Z3–Z6**, u grupi Zvuk. Z1 i Z2 tamo su pitanja redizajna (novi zvukovi, `bloom_step`).
Odgovara se tamo.

### Z3 · Fanfara se ne smije prekinuti rafalom
Kad je svih 12 glasova zauzeto, AudioManager prekine zvuk koji najduže svira. To je obično fanfara
kupovine, otključavanja ili čistog polja.
- **Opcije:** A) zaštititi nagrade i fanfare: prekinuti najstariji od UI / mekih / zvukova igre, a fanfaru
  samo ako su svih 12 fanfare · B) ostaviti.
- **Preporuka:** A. Malo koda u `_voice_for` (~10 redova), čuje se samo u tom rijetkom trenutku, i to na
  bolje.
- **Sada:** B u igri. A je spremno na grani `claude/audio-z3-z4` (`cf6f5b7`), a odgovor A znači spajanje
  (§ 9). Za slušanje: [[slusanje-z3-z4]].

### Z4 · Rafal coina je glasniji od fanfare
Do četiri coina sviraju zajedno i ton raste. Rafal je ~3 dB glasniji od fanfare (najviše ~4), a kad se tonovi
poklope, do 6,5 dB (§ 3, ispravka).
- **Opcije:** A) ostaviti · B) najviše 2 glasa (+1,2 dB iznad fanfare) · C) svaki dodatni glas istog zvuka
  tiši za 2 dB (−0,1 dB, rafal ≈ fanfara).
- **Preporuka:** C, poslije slušanja. Rafal i dalje zvuči bogato (4 glasa, ton raste), ali ne nadjača
  fanfaru. Isto pravilo bi važilo za svaki zvuk sa `max` ≥ 3, ali je na grani uključeno samo za `coin`.
- **Sada:** A u igri. C je spremno na grani `claude/audio-z3-z4` (`4e85940`), a odgovor C znači spajanje
  (§ 9). Za slušanje: [[slusanje-z3-z4]].

### Z5 · Muzika na 32 kbps (−2,3 MB paketa)
- **Opcije:** A) ne · B) da: preslušati 3 teme na 32 kbps na telefonu, pa ako je dobro, ponovo
  izgenerisati sve teme iz `music_gen.py`.
- **Preporuka:** A dok paket ne postane problem. Ušteda je mala prema ~46 MB skidanja, a čuje se.
- **Sada:** A.

### Z6 · Kratki zvukovi tiši po LUFS-u (§ 2.3)
`seed_land`, `ui_slider`, `seed_pick` i namjerno stišani `muncher_chomp`, `run_seed`, `lane`.
- **Opcije:** A) ostaviti · B) dići za 2–3 dB.
- **Preporuka:** A. Po mjeri za kratke zvukove su na cilju, a korekcije su iz slušanja miksa 2026-10-14.
- **Sada:** A.

## 7. Novi alat

`game/scripts/dev/audio_burst_bench.gd`: rafali u Godotu (prolazi, glasovi, ko je prekinut, `play()` µs).
`MM_PART=cost` mjeri samo trajanje `play()`. Pokreće se tiho, na kopiji savea:

```
APPDATA=<scratch> Godot_console --headless --rendering-driver opengl3 --audio-driver Dummy --path game -s res://scripts/dev/audio_burst_bench.gd
```

Nije smoke (nema „OK” ni pad), ne ide u `smoke-all`. Lekcije iz mjerenja su u [[greske-katalog]] #155–#157.
Od Z3/Z4 ispisuje i `stack dB`, tj. zbir glasova istog zvuka iznad jednog glasa na početku i na kraju rafala,
i `kept`, tj. da li fanfare s početka i dalje sviraju.

`scripts/audio/listen_z3_z4.py`: offline miks s pravilima AudioManagera i fajlovi za slušanje
([[slusanje-z3-z4]]).

## 8. Svi efekti

Glasnoća „u igri” = fajl + `db`, SFX slider 100. „Od sredine” = LUFS-M minus sredina kategorije
(⚑ = ≥ 3 LU, § 2.3). Vrh u dBFS.

| Zvuk | Kat. | `db` | Glasnoća 150 ms | Cilj | LUFS-M | Od sredine | Vrh | Trajanje |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| `seed_land` | ui | −13,0 | −25,0 | −25,0 | −35,4 | −6,8 ⚑ | −14,0 | 0,05 s |
| `ui_slider` | ui | −13,5 | −23,0 | −23,0 | −34,5 | −5,9 ⚑ | −14,5 | 0,03 s |
| `seed_pick` | ui | −11,3 | −23,0 | −23,0 | −32,3 | −3,7 ⚑ | −12,3 | 0,06 s |
| `ui_tap` | ui | −10,6 | −23,0 | −23,0 | −30,7 | −2,1 | −11,6 | 0,09 s |
| `ui_back` | ui | −10,5 | −23,0 | −23,0 | −30,6 | −2,0 | −11,5 | 0,09 s |
| `ui_toast` | ui | −11,4 | −23,0 | −23,0 | −28,9 | −0,3 | −12,4 | 0,14 s |
| `ui_toggle_on` | ui | −13,1 | −23,0 | −23,0 | −28,6 | +0,0 | −14,1 | 0,16 s |
| `ui_toggle_off` | ui | −13,3 | −23,0 | −23,0 | −28,6 | +0,0 | −14,3 | 0,16 s |
| `reward_tick` | ui | −5,4 | −23,0 | −23,0 | −28,6 | +0,0 | −6,4 | 0,11 s |
| `ui_tab` | ui | −10,5 | −23,0 | −23,0 | −28,2 | +0,4 | −11,5 | 0,26 s |
| `ui_swipe` | ui | −11,0 | −23,0 | −23,0 | −28,1 | +0,5 | −12,0 | 0,22 s |
| `ui_open` | ui | −10,0 | −23,0 | −23,0 | −27,6 | +1,0 | −11,0 | 0,35 s |
| `ui_close` | ui | −10,7 | −23,0 | −23,0 | −27,5 | +1,1 | −11,7 | 0,35 s |
| `seed_drop` | soft | −8,1 | −21,0 | −21,0 | −27,6 | −2,3 | −9,1 | 0,10 s |
| `pip_land` | soft | −8,4 | −21,0 | −21,0 | −27,5 | −2,2 | −9,4 | 0,10 s |
| `pip_pop` | soft | −9,3 | −21,0 | −21,0 | −27,5 | −2,2 | −10,3 | 0,12 s |
| `pip_bonk` | soft | −7,4 | −21,0 | −21,0 | −26,3 | −1,0 | −8,4 | 0,16 s |
| `pip_thump` | soft | −8,0 | −21,0 | −21,0 | −26,0 | −0,7 | −9,0 | 0,14 s |
| `seed_wobble` | soft | −12,5 | −21,0 | −21,0 | −25,8 | −0,5 | −13,5 | 0,32 s |
| `pip_cough` | soft | −5,8 | −21,0 | −21,0 | −25,8 | −0,5 | −6,8 | 0,16 s |
| `ui_denied` | soft | −9,1 | −21,0 | −21,0 | −25,7 | −0,4 | −10,1 | 0,23 s |
| `vacuum` | soft | −8,7 | −21,0 | −21,0 | −25,3 | +0,0 | −9,7 | 0,43 s |
| `auto_merge` | soft | −12,4 | −21,0 | −21,0 | −25,3 | +0,0 | −13,4 | 0,47 s |
| `field_open` | soft | −9,2 | −21,0 | −21,0 | −25,0 | +0,3 | −10,2 | 0,79 s |
| `field_close` | soft | −9,9 | −21,0 | −21,0 | −25,0 | +0,3 | −10,9 | 0,63 s |
| `pip_blow` | soft | −10,4 | −21,0 | −21,0 | −24,7 | +0,6 | −11,4 | 0,45 s |
| `purchase_fail` | soft | −10,7 | −21,0 | −21,0 | −24,3 | +1,0 | −11,7 | 0,53 s |
| `pip_sneeze` | soft | −8,5 | −21,0 | −21,0 | −23,9 | +1,4 | −9,5 | 0,33 s |
| `muncher_yawn` | soft | −16,9 | −21,0 | −21,0 | −23,5 | +1,8 | −17,9 | 0,65 s |
| `crystal_fly` | soft | −10,6 | −21,0 | −21,0 | −23,3 | +2,0 | −11,6 | 0,75 s |
| `muncher_chomp` | game | −4,9 | −23,0 | −23,0 | −28,1 | −5,5 ⚑ | −5,9 | 0,14 s |
| `run_seed` | game | −3,4 | −21,0 | −21,0 | −25,9 | −3,2 ⚑ | −4,4 | 0,25 s |
| `lane` | game | −9,1 | −20,5 | −20,5 | −25,8 | −3,1 ⚑ | −10,1 | 0,18 s |
| `merge` | game | −7,5 | −18,0 | −18,0 | −23,3 | −0,7 | −8,5 | 0,32 s |
| `loot_reveal` | game | −9,2 | −18,0 | −18,0 | −23,3 | −0,6 | −10,2 | 0,42 s |
| `muncher_wake` | game | −7,0 | −18,0 | −18,0 | −23,0 | −0,4 | −8,0 | 0,25 s |
| `run_hit` | game | −3,4 | −18,0 | −18,0 | −22,9 | −0,2 | −4,4 | 0,25 s |
| `pour` | game | −6,4 | −21,0 | −21,0 | −22,8 | −0,1 | −7,4 | 0,69 s |
| `run_go` | game | −9,7 | −18,0 | −18,0 | −22,5 | +0,1 | −10,7 | 0,64 s |
| `coin` | game | −12,2 | −18,0 | −18,0 | −22,4 | +0,2 | −13,2 | 0,54 s |
| `muncher_hmph` | game | −6,5 | −18,0 | −18,0 | −22,4 | +0,2 | −7,5 | 0,32 s |
| `muncher_freeze` | game | −10,8 | −19,0 | −19,0 | −22,3 | +0,3 | −11,8 | 0,72 s |
| `muncher_thaw` | game | −9,0 | −20,5 | −20,5 | −22,3 | +0,3 | −10,0 | 0,50 s |
| `bush` | game | −11,1 | −18,0 | −18,0 | −22,2 | +0,4 | −12,1 | 0,52 s |
| `ui_play` | game | −10,7 | −18,0 | −18,0 | −21,0 | +1,6 | −11,7 | 0,53 s |
| `muncher_awake` | game | −8,7 | −18,0 | −18,0 | −20,2 | +2,4 | −9,7 | 0,68 s |
| `coins_spend` | reward | −9,3 | −16,0 | −16,0 | −19,6 | −1,3 | −10,3 | 0,77 s |
| `wear` | reward | −8,3 | −16,0 | −16,0 | −19,2 | −0,9 | −9,3 | 0,70 s |
| `gift` | reward | −9,0 | −16,0 | −16,0 | −18,6 | −0,3 | −10,0 | 0,86 s |
| `loot_double` | reward | −7,9 | −16,0 | −16,0 | −18,5 | −0,2 | −8,9 | 0,93 s |
| `gate_open` | reward | −8,5 | −16,0 | −16,0 | −18,4 | −0,1 | −9,5 | 0,99 s |
| `discover` | reward | −8,7 | −16,0 | −16,0 | −18,2 | +0,1 | −9,7 | 0,87 s |
| `upgrade` | reward | −7,8 | −16,0 | −16,0 | −18,1 | +0,2 | −8,8 | 0,86 s |
| `purchase_ok` | reward | −7,3 | −16,0 | −16,0 | −18,0 | +0,3 | −8,3 | 1,55 s |
| `revive` | reward | −7,2 | −16,0 | −16,0 | −17,8 | +0,5 | −8,2 | 1,06 s |
| `run_fail` | reward | −6,0 | −16,0 | −16,0 | −17,5 | +0,8 | −7,0 | 0,72 s |
| `run_finish` | big | −5,7 | −15,0 | −15,0 | −17,2 | −0,3 | −6,7 | 1,72 s |
| `merge_t3` | big | −6,7 | −15,0 | −15,0 | −16,9 | −0,0 | −7,7 | 1,32 s |
| `unlock` | big | −4,8 | −15,0 | −15,0 | −16,8 | +0,1 | −5,8 | 1,50 s |
| `field_clear` | big | −7,2 | −15,0 | −15,0 | −15,8 | +1,1 | −8,2 | 1,22 s |

## 9. Z3 i Z4 na grani `claude/audio-z3-z4`

Urađeno 2026-12-28, odmah poslije audita. Grana je napravljena iz `claude/audio-opt-b24` (`97c88de`). Odgovor
vlasnika „Z3: A, Z4: C” znači samo spajanje grane.

| Commit | Šta |
|---|---|
| `2bf1a2d` | bench: `kept` (da li fanfare prežive rafal) i oluja s jednom fanfarom |
| `cf6f5b7` | **Z3:** pun bazen prekida najstariji kratki zvuk (`ui` / `soft` / `game`), a fanfaru ili nagradu (`reward` / `big`, `KEEP_CATS`) samo kad sviraju svih 12 |
| `4e85940` | **Z4 (C):** `stack_db` u katalogu, a novi glas je tiši za `stack_db` po svakom glasu istog zvuka koji već svira. Samo `coin`: −2 dB. Isto upisuje i `sfx_gen.py` |
| `6fe89aa` | bench: `stack dB` prema jačini iz kataloga, na početku i na kraju rafala |

Z3 i Z4 su odvojeni commiti, pa se mogu uzeti i posebno (vidi [[slusanje-z3-z4]] § Drugi odgovori).

**Kod.** Z3 je ~10 redova u `_voice_for`, a svaki glas pamti `keep` u meta podacima. Z4 je `_stack_db()`,
koji prolazi kroz 12 playera samo za zvuk sa `stack_db`, tj. samo za coin. Prva 4 coina su 0 / −2 / −4 / −6 dB
(zbir +3,6 dB iznad jednog umjesto +6,0). U dužem rafalu novi coin uvijek dođe uz 3 koja sviraju, pa ide s
−6 dB i zbir je ≈ jedan coin na punoj jačini.

**A/B, `audio_burst_bench.gd`** (Godot headless, Dummy driver, kopija savea, opterećen laptop):

| Pokretanje | Kod | Oluja s 3 fanfare: prekinute | Oluja s `unlock`: fanfara | coin: zbir na početku / kraju rafala | `play()` medijana (p95), µs | `_voice_for` medijana, µs |
|---|---|---:|---|---|---:|---:|
| prije 1 | `97c88de` | 3 / 3 | prekinuta | +6,0 | 249 (1725) | 29 |
| prije 2 | `97c88de` | 3 / 3 | prekinuta | +6,0 | 269 (1061) | 33 |
| prije 3 | `97c88de` | 3 / 3 | prekinuta | +6,0 / +6,0 | 225 (351) | 26 |
| Z3 | `cf6f5b7` | 0 / 3 | traje | +6,0 (Z4 još nije tu) | 238 (1080) | 28 |
| Z3 + Z4 | `4e85940` | 0 / 3 | traje | — (stara mjera) | 272 (555) | 31 |
| Z3 + Z4 | `6fe89aa` | 0 / 3 | traje | +3,6 / +0,0 | 295 (1862) | 31 |
| Z3 + Z4 | `6fe89aa` | 0 / 3 | traje | +3,6 / +0,0 | 252 (401) | 28 |

- Poslije Z3 se umjesto fanfara prekidaju `coin`, `merge` i `reward_tick` (2–6 po oluji). Taj glas odmah
  zamijeni sljedeći kratki zvuk iz rafala.
- CPU: nema razlike koja se može izmjeriti. `play()` je prije 225–269 µs, a poslije 238–295 µs, što je šum
  opterećenja (raspon između pokretanja istog koda je veći). `_voice_for` je 26–33 µs prije i 28–31 µs poslije.
- Prvo mjerenje „Z3 + Z4” je još imalo staru mjeru `stack dB`, relativnu prema najglasnijem glasu. Ona je
  pokazivala +6,0, jer su u dugom rafalu svi glasovi jednako tihi (−6 dB). Zato je mjera promijenjena u `6fe89aa`.

**GUT:** 565 / 565 (10 novih u `test_audio_voices.gd`: 5 za Z3, 5 za Z4). Testovi za Z3 padaju na starom kodu
(3 od 5), pa hvataju bag. Testovi ne zavise od pozicije reprodukcije ([[greske-katalog]] #215).

**Smokeovi** (čist save, jedan po jedan, tiho): svih 14 kao u § 5 prolazi: `audio_smoke`, `journal_claim`,
`hub_coin_count`, `run_golden_bush`, `arena_pest_rescue`, `daily_goals`, `meadow_trophy`, `new_seed_toast`,
`run_near_miss`, `endless_goals`, `ember_fen`, `arena_tab_news`, `fix_tel6`, `app_update`. `smoke-all` nije pokretan.

**Slušanje:** [[slusanje-z3-z4]] — 5 M4A fajlova u `docs/04-experience/ui-redesign/slusanje/` (`z3_*`, `z4_*`),
s tablicom šta slušati i izmjerenim vrhom i LUFS-om.

## Povezano

- [[pitanja-zvuk-pokret-fps]] — glavni spisak pitanja vlasniku (ova pitanja su tamo Z3–Z6)
- [[zvuk-izvjestaj]] — kako je zvuk napravljen i prvo mjerenje miksa (2026-10-14)
- [[audio-direction]] — ciljevi kategorija, pravila miksa
- [[performanse]] — ciljevi RAM / paket
- [[optimizacija-memorija-start-paket]] — V2 + V3, veće uštede paketa (grana `claude/opt-mem-start-pkg-33cc01`)
- [[slusanje-z3-z4]] — fajlovi za slušanje Z3 i Z4
- [[05-technical/godot/greske-katalog|greske-katalog]] #155–#157, #214–#216
