---
type: tehnicko
status: draft
milestone: M8
tags: [ui-redesign, performanse, fps, godot, shop, journal]
povezano:
  - _index
  - vizuelni-jezik
  - performanse
  - shop-seasons
  - shop-looks
  - shop-boosters
  - journal
  - greske-katalog
ai_sažetak: "Mjerenje u Godotu 4.7 (gl_compatibility, 1080×2400) najtežih efekata redizajna Shopa i Journala prije ugradnje, ≥ 2 tehnike po efektu, 3 naizmjenična ponavljanja pod opterećenjem: svi efekti staju u budžet i jeftiniji su od ekrana koje zamjenjuju ako se pokret radi u vertex shaderu, ekran ispod pop-upa sakrije, a gradnja (livada, stranica, detalj, smjena sezone) radi unaprijed; bez clip_children, bez 8 sezona u memoriji."
---

# FPS budžet redizajna u Godotu (Shop + Journal)

Roditelj: [[04-experience/_index|Iskustvo]] · budžet i prenos: [[vizuelni-jezik]] § 9–10 ·
mjerenja igre: [[05-technical/performanse|performanse]] · mockupi: [[shop-seasons]], [[shop-looks]],
[[shop-boosters]], [[journal]].
Mockupi: `design/ui-redesign/shop-seasons/`, `shop-looks/`, `shop-boosters/`, `journal/` (spec.md u svakom).
Izmjereno 2026-12-27 na HP laptopu (AMD Radeon iGPU, OpenGL 3.3), **prije ugradnje** — u igri se ništa
ne mijenja; bench je u `game/scripts/dev/redesign_bench*.gd`.

## Sažetak

| Efekat | Preporučena tehnika | GPU ms | main ms | draw | Memorija | Jednokratno | Poređenje (danas) |
|---|---|---|---|---|---|---|---|
| Seasons lista (3 kartice) | slojevi kartice pečeni, dijelovi = mreža + vertex shader, **kreće se samo kartica u fokusu** | 5,0–5,1 | 0,6 skrol / 0,2 mirno | 84–97 | ~7 MB po kartici (3 sloja 1016 × 591), držati vidljive ±1 | — | Shop: 7,4–8,4 GPU, 228–264 draw |
| Pop-up sezone | prava livada Homea (`SeasonField`), bina u shaderu, **lista ispod skrivena** | 4,3–4,5 | ~4,0 (livada, kao Home) | 65–90 | bina 2 × 309 px | livada **gotova prije** (inače 14 ms) | Home polje: 9,0–10,5 GPU, 4,8–6,1 main |
| Looks — snimak runa | pravi run kod u kadru, **pejzaž pečen** u 1 + 1 teksturu po krilu, smjena **pripremljena** | 5,3 | 1,7 | 57 | 11,5 MB po sezoni, tekuća + sljedeća | smjena ~10 ms (bez pripreme 127–136) | Shop: 7,4–8,4 GPU |
| Looks — bina Pip Blossom | slojevi **pečeni u 2** (iza / ispred Pipa), latice u shaderu | 4,7 | 0,26 | 25 | 38 MB → ~11 MB (procjena) | — | |
| Boosters — Merge Hint | pravi kod Arene (`ArenaSeedChip`, `MuncherRig`, `MergeHintMark`) | 3,9 | 0,6 | 62 | atlasi Arene (već u igri) | gradnja ~35 ms (prvi put ~600 ms s pečenjem sjemenki) → pri otvaranju Shopa, ne na tap | — |
| Journal — stranica | njihanje / sjaj / čestice u shaderu | 4,55 | 0,15 | 80 | | | Journal: 4,2 GPU, 99 draw |
| Journal — okret stranice | `scale.x` + sjena, sljedeća stranica **gotova unaprijed** | 5,3 | 0,23 | 98 | 2 stranice | 0 (na tap 22–27 ms) | |
| Journal — claim / Collect N | `ScatterBurst` iz bazena | 4,5–4,8 | 0,4 / 1,9 | 83–108 | | | |
| Journal — detalj cvijeta | detalj **gotov unaprijed**, stranica ispod `visible = false` dok je detalj otvoren | 4,6 otvoren / 7,0 ulaz–izlaz | 0,2 | 91–94 | | 0 (na tap 16–19 ms) | |

GPU / main su medijani 3 naizmjenična ponavljanja na laptopu pod punim opterećenjem (prazan ekran:
GPU 1,2 ms, main 0,14 ms). Za telefon srednje klase računati ~2–3× GPU i ~2× CPU (§ 1).
Sa preporučenom tehnikom **nijedan efekat ne treba izbaciti ni promijeniti izgled** — svi su
jeftiniji od ekrana koje zamjenjuju ili blizu njih. Tri stvari bi bez ovih pravila oborile 60 fps
na telefonu: **gradnja na tap** (14–136 ms zastoja), **ekran ispod pop-upa / detalja koji se i
dalje crta** (+3–5 ms GPU-a) i **`clip_children` na karticama** (+4 ms GPU-a). GDScript koji
svaki frejm piše položaje dijelova (Sprite2D, `_draw`, MultiMesh) košta 2,3–3,8 ms glavne petlje
za 79 dijelova liste — pokret ide u vertex shader. `GPUParticles2D` nije sporiji na ovom laptopu,
ali ne nudi ništa što shader ne radi (putanje nisu iz umjetnosti, prvi frejm kompajlira, GPU
tajmer daje neispravne odgovore) — § 10 vizuelnog jezika ostaje: bez njega.

Slike (prvo ponavljanje svakog mjerenja, pola rezolucije): § 11.

## 1. Kako je mjereno

**Bench** (dev, ne ulazi u igru): `game/scripts/dev/redesign_bench.gd` + po jedan fajl za efekat
(`redesign_bench_seasons_list.gd`, `_season_popup.gd`, `_looks_run.gd`, `_merge_hint.gd`, `_journal.gd`)
i zajednički `redesign_bench_kit.gd` (umjetnost iz ui-art grane, atlasi, shader čestica). Efekti su
napravljeni od **pravog koda igre** gdje on postoji: livada pop-upa je `SeasonField` iz
`season_stage.tscn` (isti kod kao Home), snimak runa koristi `LaneBackground`, `UiPip`,
`coin_visual.gd` i `obstacle_visual.gd`, Merge Hint koristi `ArenaSeedChip`, `ArenaChipBake`,
`MergeHintMark`, `ArenaMeadowBg`, `MuncherRig`, Journal koristi `ScatterBurst` i `PickupArt`.
Umjetnost kartica, bina skina i pozadina cvijeća je iz `claude/ui-art-0421fe` (`design/ui-redesign/art`),
rasterizovana jednom i keširana (u igri bi bila uvezena kao tekstura).

**Način** kao `perf_suite_bench.gd`: `SubViewport` 1080 × 2400 (20:9, visina telefona, nikad
konstanta 1920), vsync isključen, `max_fps = 0`. Po scenariju: frejm (prosjek, p50, p95, p99,
najgori, broj > 16,7 ms), draw pozivi, primitivi, **GPU** i **CPU rendera** viewporta
(`viewport_get_measured_render_time_*`), **main** = vrijeme glavne petlje u frejmu prije crtanja
(od `process_frame` do `frame_pre_draw`: korak efekta, `_process` čvorova, tweenovi), memorija
tekstura, broj čvorova, plus jednokratne gradnje / zastoji koje efekat sam izmjeri (info kolona).
Svaki case: 0,6 s zagrijavanja (upload tekstura, kompajliranje shadera) pa 4–10 s mjerenja,
**3 ponavljanja, varijante naizmjenično** (svako ponavljanje počinje drugom varijantom); u
tabelama je medijan, u zagradi raspon. Reduce motion je zaseban red gdje ga efekat ima.
`TIME_PROCESS` se ne koristi: Godot ga osvježava jednom u sekundi i daje najveće vrijeme u toj
sekundi (u prvom testu je pokazivao gradnju, 200–1500 ms). GPU odgovor > 1 s je neispravan
(dešava se uz MultiMesh / GPU čestice) i ne ulazi u prosjek.

**Provjera:** `redesign_bench_check.gd` (headless) za svaki efekat × case × varijanta × RM
napravi scenu, vrti je 26 frejmova, provjeri da gradnja dodaje čvorove, a teardown ih sve
uklanja, i broji greške skripti i motora (`Logger`) — svaka greška obara provjeru. I sam bench
na kraju ispiše broj grešaka (u svim mjerenjima: 0).

**Opterećenje laptopa** (vlasnik igra pregled igre na istom laptopu, radi još 8 sesija):
`typeperf` svake sekunde (CPU ukupno, GPU 3D drugih procesa, slobodan RAM) i petlja pokretača
(broj drugih Godot procesa). Tokom svih mjerenja: **CPU 100 %**, drugi procesi koriste
**~15–25 % GPU-a**, 4–8 drugih Godot procesa, 0,5–2,0 GB slobodnog RAM-a (medijan 1,3). Zato:

- **frejm (avg / p95 / p99) je šum** — i prazan ekran ima prosjek 3,4–5,1 ms, a scene s GPU-om
  4–5 ms imaju p50 12–16 ms jer proces čeka na CPU / GPU drugih programa. Skokovi od 100–350 ms
  u p99 su zastoji laptopa, ne efekta (javljaju se i u mirnoj listi i u postojećem Homeu);
- **upoređuju se GPU, CPU rendera i main** — njihov raspon u 3 ponavljanja je obično ≤ 5 %, a
  A/B je naizmjeničan, pa je razlika između varijanti pouzdana i pod opterećenjem;
- apsolutni GPU je i dalje malo napuhan dijeljenjem GPU-a (prazan ekran 1,2–1,3 ms za jedan
  `ColorRect`), pa je bitnije **poređenje s postojećim ekranima** (§ 2) izmjerenim isto.

**Projekcija na telefon** (procjena, nije mjereno): laptop je AMD Radeon (Ryzen iGPU, OpenGL 3.3).
Telefon srednje klase (Mali-G57/G68, Adreno 619) ima otprilike **2–3× sporiji GPU** i
**~2× sporiju jednu CPU jezgru** (GDScript je na jednoj). Za 60 fps (16,6 ms) to znači na ovom
laptopu otprilike **GPU ≤ 5,5 ms i main + CPU rendera ≤ 6 ms po ekranu**, a jednokratni zastoj
(gradnja u frejmu) ≤ ~6 ms da na telefonu ne pređe jedan frejm. Postojeći ekrani (§ 2) su već
blizu ili iznad toga, pa je pravilo za redizajn: **nov ekran ne smije biti skuplji od ekrana
koji zamjenjuje** i mora stati u gornje brojeve. Mjerenje na pravom telefonu ostaje otvoreno
(i u [[05-technical/performanse|performanse]]).

**Komande** (prozor van ekrana, bez zvuka, `APPDATA` na praznoj kopiji — pravi save se ne dira,
ne gasi nijedan Godot, čeka ≥ 1 GB slobodnog RAM-a):

```powershell
.\scripts\redesign-bench.ps1                                   # sve 3 grupe, 3 ponavljanja (~40 min)
```

```powershell
.\scripts\redesign-bench.ps1 -Groups "empty,list_focus" -Shots   # jedan case, sa slikama
```

```powershell
.\scripts\redesign-bench.ps1 -Check -Groups "list,popup,looks,hint,journal"   # headless provjera
```

```powershell
python scripts\perf\redesign_bench_report.py --runs <Out>\01_empty+list+popup+base --out report.md --sheet <Out>\shots sheet.jpg
```

Env koje skripta postavlja: `MM_ONLY` (efekat ili prefiks case-a; `empty`, `base` = osnovica),
`MM_VARIANTS`, `MM_REPS` (3), `MM_SECS` (množilac trajanja), `MM_SIZE` (1080x2400), `MM_OUT` (CSV),
`MM_SHOTS` (PNG svakog case-a), `MM_ART_DIR` (umjetnost redizajna; podrazumijevano
`design/ui-redesign/art` iz `claude/ui-art-0421fe`, bez nje bench crta zamjenske slojeve).
Izvještaj spaja CSV s opterećenjem (`perf.csv`, `*.load.csv`) i daje medijan + raspon po
case / varijanti / RM — iz njega su sve tabele ispod.

## 2. Osnovica: postojeći ekrani (isto mjereno, isti laptop, isto opterećenje)

Pravi hub (`meta_hub.tscn`) u istom `SubViewport`-u 1080 × 2400, poslije 6 s smirivanja. Osnovica
je mjerena na početku 1. i 3. serije (prije Seasons liste i poslije Journala): 6 ponavljanja,
medijan i raspon.

| Ekran (danas u igri) | GPU ms (raspon) | CPU rend. ms | main ms (raspon) | draw | primitivi |
|---|---|---|---|---|---|
| prazan ekran (`ColorRect`), 9 ponavljanja | 1,30 (1,12–4,97) | 0,49 | 0,14 | 1 | 2 |
| Home, kartica sezone | 5,81 (5,70–6,10) | 5,75 | 0,49 | 96 | 26 434 |
| **Home, polje sezone** (SeasonField, Pip, ambijent) | **9,39** (9,03–10,50) | 7,13 | **6,05** (4,84–6,12) | 322 | 23 139 |
| Shop, mirno | 7,88 (7,40–8,01) | 7,34 | 0,28 | 228 | 17 346 |
| Shop, skrol | 8,38 (7,81–9,18) | 7,69 | 0,80 | 264 | 22 568 |
| Journal, mirno | 4,24 (4,21–4,38) | 3,08 | 0,25 | 99 | 17 500 |
| Journal, skrol | 5,68 (5,59–5,95) | 3,11 | 5,24 (4,13–5,52) | 113 | 20 007 |

Home polje je danas najskuplji ekran menija: ~9,4 ms GPU-a i 5–6 ms glavne petlje (skoro sve je
animacija livade — u Reduce motion pop-upa ista livada troši 0,24 ms). Shop je skup na CPU-u
rendera (228–264 draw poziva, puno StyleBoxova i teksta). Skrol današnjeg Journala troši ~5 ms
glavne petlje (ovdje nije razloženo na šta).

## 3. Efekat 1 — Shop › Seasons lista (3 kartice na ekranu)

Kartica 1016 × 591 px (k 0,941), 9 kartica u listi, 3 vidljive, art iz ui-art (`season_cards`),
6 cvjetova T3 se njiše, paralaksa slojeva pri skrolu, lijepljenje po kartici (0,36 s). U ovim
redovima se **kreću sve tri vidljive kartice sa svim dijelovima umjetnosti (79 dijelova)** — to je
3× više od budžeta speca (samo kartica u fokusu, ≤ 24); spec-verzija je u § 3.1.

| Varijanta (lista miruje) | GPU ms | CPU rend. | main ms | draw | Napomena |
|---|---|---|---|---|---|
| `static` (pečeno, bez petlje) | 5,11 | 2,49 | 0,21 | 84 | fx sloj = cijela tekstura kartice |
| `nodes_tex` (Sprite2D po dijelu, svoja tekstura) | 5,17 | 3,99 | **2,87** | 173 | GDScript piše transform 79× |
| `nodes_atlas` (Sprite2D, jedan atlas) | 5,05 | 2,94 | **2,79** | 134 | |
| `draw` (`_draw` po kartici, mreža iz vremena) | 5,09 | 2,44 | **3,77** | 84 | obrazac `SeasonAmbient` |
| `multimesh` (CPU puni buffer) | 5,29 | 2,64 | 2,27 | 84 | GPU tajmer povremeno neispravan |
| **`shader`** (mirna mreža, pokret u vertex shaderu) | **4,81** | 2,66 | **0,23** | 84 | CPU 0 po frejmu |
| `cpu_particles` (CPUParticles2D po vrsti) | 4,80 | 2,99 | 0,29 | 90 | putanje nisu iz umjetnosti (nasumične) |
| `gpu_particles` (GPUParticles2D) | 4,71 | 3,05 | 0,26 | 90 | prvi frejm: kompajliranje process shadera |

Skrol (svakih 0,9 s jedna kartica): isti poredak — `shader` 5,07 GPU / 0,62 main, `static`
5,17 / 0,66, `draw` 5,63 / 4,75, `nodes_atlas` 5,62 / 3,96. Reduce motion (skrol bez
lijepljenja, ništa se ne kreće): sve varijante ~5,0 GPU, main 0,34–0,41 — osim `nodes_atlas`
(2,63: GDScript i dalje piše transform svaki frejm iako je sve mirno).

| Ugao kartice (radius 28 dp) | GPU ms | |
|---|---|---|
| maska uglova u boji stranice (4 male teksture) + rub | **4,73** | preporuka |
| kvadratni uglovi (bez maske, samo za poređenje) | 4,63 | maska košta ~0,1 ms |
| `clip_children` (render u teksturu po kartici) | **8,81** | +4,1 ms (+86 %) — ne koristiti |

**Zaključak:** lista je GPU-om ograničena umjetnošću kartica (~4,8–5,1 ms za 3 kartice × 3–4
sloja preko cijele kartice), ne dijelovima koji se kreću. Pokret u vertex shaderu je praktično
besplatan (main +0,02 ms, GPU čak 0,3 ms manje od `static`, jer `static` ima sloj fx kao još
jednu prozirnu teksturu preko cijele kartice, a shader crta samo male četvorouglove). Svaki
pristup gdje GDScript svaki frejm piše položaje (Sprite2D, `_draw`, MultiMesh) košta 2,3–3,8 ms
glavne petlje za 79 dijelova (~35–48 µs po dijelu na laptopu, ~2× na telefonu). Nova lista je i
sa svim dijelovima jeftinija od današnjeg Shopa (GPU 4,8 vs 7,9; 84 vs 228 draw poziva).

### 3.1 Budžet iz speca: kreće se samo kartica u fokusu

Spec (`shop-seasons/spec.md` § 3): animira se **samo kartica u fokusu** (≤ 24 dijela + njihanje
cvijeća), ostale stoje. Mjereno u skrolu (svakih 0,9 s nova kartica u fokusu), 3 ponavljanja:

| Varijanta (skrol) | GPU ms | CPU rend. | main ms | draw | dijelova na ekranu |
|---|---|---|---|---|---|
| `static` (pečeno, ništa se ne kreće) | 5,21 | 2,79 | 0,64 | 97 | 0 |
| `shader`, sve 3 kartice, svi dijelovi | 5,01 | 3,00 | 0,63 | 97 | 79 živih |
| **`shader_focus`**, samo fokus, ≤ 24 | 5,08 | 3,50 | 0,67 | 97 | 72, od toga 24 živa |
| `draw` (GDScript `_draw`), sve 3 kartice | 5,96 | 2,76 | **4,76** | 97 | 79 živih |
| `draw_focus`, samo fokus, ≤ 24 | 5,01 | 2,76 | **1,52** | 97 | 72, od toga 24 živa |

Budžet iz speca je ono što bi GDScript tehniku učinilo podnošljivom (4,8 → 1,5 ms glavne petlje),
ali uz vertex shader nije potreban radi brzine (0,63 vs 0,67 ms — u šumu); ostaje radi mira i
čitljivosti (§ 9 vizuelnog jezika). `shader_focus` ima +0,5 ms CPU-a rendera u sva 3 ponavljanja
jer je ovdje svaka kartica dobila svoj materijal za njihanje (da bi se zaustavilo samo njeno
cvijeće) → u igri **dva zajednička materijala (živ / miran)** i pri promjeni fokusa se zamijeni
`material`, a ne materijal po kartici. Teksture: ~7 MB po kartici (3 sloja 1016 × 591 RGBA8), za 9
kartica ~65 MB ako su sve u memoriji → držati vidljive ±1 (spec procjena 7 MB po kartici se slaže).

## 4. Efekat 2 — pop-up sezone (prava livada Homea + ladica)

Livada = `SeasonField` (isti kod kao Home polje) 1080 × 1589, Coral Tide, 13 mjesta, Pip FSM;
preko nje zaglavlje, 9 latica, 2 prstena; ladica 880 px: 6 čipova, bina cvijeta 309 px (dvije
ui-art pozadine u pretapanju, 2 zrake, prsten zvjezdica, ≤ 15 iskrica, latice), veliki cvijet
T1 → T3, dugmad.

| Case / varijanta | GPU ms | CPU rend. | main ms | draw | Napomena |
|---|---|---|---|---|---|
| mirno, bina `nodes` | 4,30 | 2,48 | 4,18 | 90 | main = livada (kao Home) |
| mirno, bina `shader` | 4,52 | 2,22 | 4,04 | 65 | bina u fragment shaderu: −25 draw, +0,2 GPU |
| mirno, Reduce motion | 3,88–4,32 | 2,2 | **0,24** | 65–71 | livada stoji |
| igra (tap na Pipa / cvijet / čip svakih 1,1 s) | 4,31–4,53 | 2,3–2,5 | 4,05–4,35 | 68–92 | reakcije Pipa ne prave skokove |
| ulaz / izlaz (`apply_reveal` iz karte), livada **gotova** | 3,23 | 1,94 | 4,81 | 67 | |
| ulaz / izlaz, livada se **gradi pri otvaranju** | 3,12 | 1,86 | 4,52 | 67 | **+14 ms u frejmu otvaranja** (×4, laptop) |
| lista ispod **skrivena** (`visible = false`) | 4,54 | 2,54 | 4,59 | 90 | |
| lista ispod vidljiva, mirna | **9,87** | 4,92 | 5,40 | 175 | +5,3 ms GPU — ne smije |
| lista ispod vidljiva, animirana | 9,45 | 5,39 | 5,06 | 176 | |

**Zaključak:** pop-up je jeftiniji od Home polja na GPU-u (4,3–4,5 vs 9,4 ms) jer nema huba ispod;
glavna petlja (~4 ms) je cijena postojeće livade, ne novog dizajna. Bina u shaderu štedi 25 draw
poziva, ali ne i GPU — obje varijante su OK; preporuka je **shader za zrake / prsten / iskrice**
(jedan `ColorRect`, CPU 0) jer RM i pauza su jedan uniform. Livada se mora **napraviti prije
otvaranja** (14 ms na laptopu ≈ 2 frejma na telefonu), a lista ispod mora biti **skrivena** dok
pop-up pokriva ekran (+5 ms GPU-a i kad lista miruje).

## 5. Efekat 3 — Looks: snimak runa i bina skina

Bina 1005 × 1411 px, kadar 771 × 1096 (pogled kamere 500 × 718 px igre, k 1,49), u kadru pravi run
kod (`LaneBackground`, `UiPip` top `run_gallop`, 4 coina, 2 prepreke), kamera prati Pipa, staza
520 px/s, Pip sam mijenja trake, smjena sezone svakih 3,2 s, pejzaž sezone u dva krila oko kadra
(≤ 30 živih čestica, paralaksa).

| Varijanta (snimak runa) | GPU ms | CPU rend. | main ms | draw | teksture pejzaža | gradnja |
|---|---|---|---|---|---|---|
| `layers_nodes` (5 slojeva × 2 krila, čestice Sprite2D) | 6,64 | 1,87 | 1,84 | 63 | 57,5 MB (2 sezone) | 684 ms |
| `layers_shader` (5 × 2, čestice u shaderu) | 6,69 | 1,84 | 1,72 | 63 | 57,5 MB | 678 ms |
| **`baked_shader`** (krilo = 1 tekstura iza + 1 ispred kadra) | **5,33** | 1,87 | 1,71 | 57 | **23,0 MB** | 371 ms |
| `subvp_baked_shader` (kadar kroz SubViewport 1080 × 718) | 4,62 | 1,22 | 1,69 | 56 | 23,0 MB + 3 MB | 365 ms |
| Reduce motion (staza stoji, bez smjene i paralakse) | 4,56–6,29 | 1,1–1,6 | 1,14–1,28 | 42–54 | isto | |

| Smjena sezone (svakih 3,2 s) | zastoj u frejmu smjene | teksture | gradnja |
|---|---|---|---|
| `rebuild_sync` (`apply_theme` + pejzaž u istom frejmu) | **127 ms prosj. / 136 max** | 34,5 MB | 155 ms |
| **`prepared`** (slike u `WorkerThreadPool`, tekstura po frejmu, `apply_theme` rezervne staze 1 s prije) | **9,9 / 10,2 ms** | 34,5 MB | 155 ms |
| `prebuilt8` (svih 8 sezona unaprijed) | 0,2 ms | **92 MB** | 986 ms |

| Bina Pip Blossom (6 slojeva + UiPip `stage_idle` + 18 latica) | GPU ms | main ms | draw | teksture |
|---|---|---|---|---|
| latice Sprite2D (`nodes`) | 4,63 | 0,74 | 34 | **38 MB** (slojevi 1005 × 1411) |
| latice u shaderu | 4,67 | **0,26** | 25 | 38 MB |

**Zaključak:** snimak runa sa pečenim pejzažom (`baked_shader`) košta 5,3 ms GPU-a i 1,7 ms
glavne petlje (od toga je većina Pip rig i staza) — u budžetu i jeftinije od Shopa danas. Slojevit
pejzaž (5 slojeva po krilu) je +1,3 ms GPU-a i 2,5× više memorije bez vidljive razlike (paralaksa
±11 dp se vidi samo na rubu) → **peći**. SubViewport za kadar štedi još 0,7 ms GPU-a, ali dodaje
render target i složenost; vrijedi tek ako telefon pokaže da je GPU tijesan. **Smjena sezone se
mora pripremiti unaprijed** (bez toga 127–136 ms zastoja na laptopu, na telefonu ¼ sekunde);
`prepared` ostavlja ~10 ms (učitavanje pejzaža u teksturu u jednom frejmu) — razdvojiti upload
krila u 2 frejma. `prebuilt8` ne: 92 MB za pejzaže na telefonu. Bina Pip Blossom je jeftina za
crtanje, ali **38 MB tekstura** — peći u 2 sloja (iza / ispred Pipa) i učitati samo dok je pop-up
otvoren (spec traži +3–5 MB).

## 6. Efekat 4 — Boosters › Merge Hint mini-Arena

Sheet s pravom mini-Arenom 984 × 880: `ArenaMeadowBg`, 13 sjemenki `ArenaSeedChip` (pečene
`ArenaChipBake`), `MergeHintMark`, prst s talasom, dva spajanja (T2 s 8 iskri, T3 sa svjetlom i 12
iskri), T3 leti u ugao, Pip (`merge_t2` / `merge_t3`), Muncher (`MuncherRig`) hoda i jede, zaledi
se na T3; petlja 10 s.

| Varijanta | GPU ms | CPU rend. | main ms | draw |
|---|---|---|---|---|
| **`real`** (pravi čvorovi kao u Areni) | 3,88 | 1,77 | **0,59** | 62 |
| `one_draw` (sve sjemenke u jednom `_draw` svaki frejm) | 3,88 | 1,68 | 1,16 | 59 |
| `no_muncher` (koliko košta Muncher) | 3,85 | 1,60 | 0,47 | 53 |
| Reduce motion (3 mirne slike, smjena 2,4 s) | 4,00 | 1,86 | 0,30 | 68 |

**Zaključak:** najlakši od svih efekata. Pravi kod Arene je najbolji izbor (sjemenka je pečena i
pomjera se samo transform); „sve u jednom `_draw`" je duplo skuplje na CPU-u jer svaki frejm
iznova gradi crtež. Muncher košta ~0,12 ms i 9 draw poziva. Procjena speca (1–2 ms na slabom
telefonu) se slaže s mjerenjem (0,6 ms laptop).

## 7. Efekat 5 — Journal (stranica, listanje, claim, detalj cvijeta)

Stranica sezone 1080 × 1780: scena 277 px (pečena karta sezone + ≤ 12 čestica + ★3 cvijet koji
se njiše), traka 171 px, mreža 6 kartica 320 × 475 (3 u redu, cvijet se njiše, kartica s
nagradom ima zlatni sjaj koji diše), livada 229 px s 13 mjesta. Brojevi iz `journal/spec.md`
§ 3.3–3.5, 6, 7.

| Case / varijanta | GPU ms | CPU rend. | main ms | draw | Napomena |
|---|---|---|---|---|---|
| **stranica miruje, `shader`** (njihanje / sjaj / čestice u shaderu) | 4,55 | 2,23 | **0,15** | 80 | |
| stranica miruje, `process` (GDScript piše rotaciju / alpha svaki frejm, #96) | 4,52 | 2,17 | 0,67 | 82 | +0,5 ms main za ~20 čvorova |
| Reduce motion (obje) | 4,46–4,54 | 2,1–2,3 | 0,17–0,18 | 80 | |
| *danas: Journal u hubu, mirno* | *4,23* | *3,17* | *0,25* | *99* | |
| **okret, sljedeća stranica gotova** (`scale.x` + sjena pregiba, 520 ms / 1,3 s) | 5,33 | 2,63 | 0,23 | 98 | 2 stranice dok traje okret |
| okret, stranica se gradi u frejmu okreta | 5,11 | 3,14 | 0,38 | 94 | **zastoj 22 ms prosj. / 27 max** |
| okret kroz snimak (stara stranica u SubViewport jednom) | 4,93 | 2,34 | 0,37 | 81 | zastoj 4,7 / 6,4 ms, +15 MB |
| Reduce motion (crossfade 160 ms) | 4,66–4,93 | 2,4–2,8 | 0,20–0,36 | 81–84 | gradnja na tap: isti zastoj ~21 ms |
| **claim ★3, bazen** (`ScatterBurst` + prsten / iskre iz bazena) | 4,48 | 2,34 | 0,41 | 83 | svakih 1,4 s |
| claim, novi čvorovi + tweenovi po claimu | 4,45 | 2,34 | 0,47 | 83 | razlika u šumu |
| Collect N (6 cvjetova po 140 ms, ≤ 12 coina), bazen / novi | 4,78 / 4,66 | 2,9 | **1,90 / 1,79** | 108 | najskuplji CPU trenutak Journala (~1,5 s) |
| Reduce motion (jedan coin kod brojača) | 4,43–4,49 | 2,2–2,3 | 0,18–0,19 | 80 | |
| detalj otvori / zatvori (zastor, FLIP, stagger 7 stavki), detalj gotov | **7,03** | 2,52 | 0,23 | 91 | |
| detalj otvori / zatvori, detalj se gradi na tap | 7,08 | 3,10 | 0,37 | 91 | **zastoj 16 ms prosj. / 19 max** |
| detalj otvoren, njihanje + disanje u shaderu | 7,54 | 2,67 | 0,18 | 94 | stranica se crta ispod |
| detalj otvoren, rotacija iz `_process` | 7,58 | 2,71 | 0,23 | 94 | |
| **detalj otvoren, stranica ispod `visible = false`** | **4,57** | 1,30 | 0,17 | 27 | −3,0 ms GPU, −67 draw (dodatno mjerenje) |

**Zaključak:** nova stranica je jeftinija od današnjeg Journala (GPU +0,3 ms, CPU rendera −0,9,
draw 80 vs 99) — procjena speca (+0,6–0,9 ms) je pesimistična. Okret stranice košta +0,8 ms GPU-a
dok traje (spec: +1,5–2) ako je sljedeća stranica **gotova unaprijed**; gradnja u frejmu okreta je
22–27 ms na laptopu (≈ 3 frejma na telefonu) — spec to već traži („graditi 2 frejma ranije"),
mjerenje kaže: i ranije, u pozadini, dio po frejmu. Snimak stranice u SubViewport štedi 0,4 ms
GPU-a, ali dodaje render target (+15 MB) i ~5 ms u frejmu snimanja — ne vrijedi. Claim je jeftin
(+0,3 ms); bazen vs novi čvorovi se ne razlikuje mjerljivo po frejmu, bazen ostaje radi stalnog
broja čvorova. **Detalj cvijeta je najskuplji** (GPU 7,0–7,5, spec je procijenio +0,5 ms): hero
(3 sloja scene preko 1032 × 635 + 16 čestica + okvir) crta se preko pune stranice koja je i dalje
ispod zastora → kad je detalj otvoren do kraja, **stranicu ispod treba sakriti** (`visible = false`):
GPU 7,54 → 4,57 ms, draw 94 → 27 — tada je detalj jeftiniji od same stranice. Za vrijeme ulaza /
izlaza (≤ 340 ms) crtaju se oboje (7,0 ms). Detalj se mora napraviti unaprijed (16–19 ms na tap).

## 8. Šta pojednostaviti iz mockupa (izgled ostaje)

Nijedan efekat ne treba izbaciti: s preporučenom tehnikom svi su u budžetu i jeftiniji od ekrana
koje zamjenjuju. Pojednostavljenja su u **tehnici i memoriji**, ne u izgledu:

| Gdje | Mockup / naivno | U igri | Dobitak (laptop) | Vidi se? |
|---|---|---|---|---|
| Seasons lista | svi dijelovi umjetnosti na sve 3 kartice | samo kartica u fokusu, ≤ 24 dijela (kao spec) + shader | uz shader ~0 (već besplatno); uz GDScript `_draw` −3,2 ms main | ne (spec to već traži) |
| Seasons lista | sloj fx kao prozirna slika preko cijele kartice | dijelovi kao mreža, mirni u postojećim slojevima | −0,3 ms GPU | ne |
| Seasons lista | zaobljen ugao kroz `clip_children` | maska uglova u boji stranice | −4,1 ms GPU | ne |
| Pop-up sezone | lista ispod ostaje nacrtana | lista `visible = false` dok je pop-up otvoren | −5,3 ms GPU | ne (pokrivena) |
| Pop-up sezone | livada se gradi na tap | livada gotova prije (ili ista instanca kao Home) | −14 ms zastoja | ne |
| Snimak runa | pejzaž 5 slojeva × 2 krila s paralaksom po sloju | 1 tekstura iza + 1 ispred kadra po krilu, paralaksa cijelog krila | −1,3 ms GPU, −34 MB | jedva (paralaksa ±11 dp samo na rubu) |
| Snimak runa | smjena gradi stazu i pejzaž u frejmu | sljedeća sezona spremna 1 s prije (thread + tekstura po frejmu) | −117 ms zastoja | ne |
| Snimak runa | svih 8 sezona u memoriji | tekuća + sljedeća | −58 MB | ne |
| Bina Pip Blossom | 6 slojeva 1005 × 1411 | 2 pečena sloja (iza / ispred Pipa), samo dok je pop-up otvoren | ~−25 MB | ne |
| Journal | njihanje / sjaj iz `_process` na Control | shader na Sprite2D | −0,5 ms main | ne |
| Journal | stranica ispod otvorenog detalja se crta | stranica `visible = false` kad je detalj otvoren | −3,0 ms GPU | ne (pokrivena) |
| Journal | stranica / detalj se grade na tap | sljedeća stranica i detalj gotovi unaprijed | −22 ms (okret) / −16 ms (detalj) zastoja | ne |
| Merge Hint | sve sjemenke u jednom `_draw` | pravi `ArenaSeedChip` (pečen, pomjera se transform) | −0,6 ms main | ne |

## 9. Pravila implementacije (dopuna § 9 i § 10 vizuelnog jezika)

Sve iz § 9 ostaje (≤ 24 čestice ambijenta, ≤ 2 petlje, 1 animiran Pip, bez GPUParticles2D,
van ekrana ne animira). Mjerenje dodaje:

1. **Pokret dijelova umjetnosti = statična mreža + vertex shader iz `TIME`.** Jedan `MeshInstance2D`
   po sceni (kartica, scena stranice, hero), parametri u maloj RGBAF teksturi (4 tekseli po dijelu),
   atlas dijelova pečen pri importu. CPU 0 po frejmu, 1 draw poziv. Reduce motion i pauza = jedan
   uniform (`still`), bez obilaska čvorova. GDScript koji svaki frejm piše `position` / `rotation`
   / `modulate` (Sprite2D, Control) ili gradi `_draw` košta ~35–50 µs po dijelu na laptopu —
   dozvoljeno samo za ≤ ~10 dijelova i samo dok se nešto stvarno kreće. Kad se kreće samo dio
   (kartica u fokusu): dva zajednička materijala (živ / miran) i zamjena `material`, ne materijal
   po kartici (+0,5 ms CPU-a rendera).
2. **Njihanje cvijeća u shaderu na `Sprite2D`** (pivot dno-sredina kroz `offset`), ne
   `rotation` na `TextureRect` iz `_process` (greske-katalog #96 — u Journalu to je +0,5 ms main).
   Faza iz položaja čvora; ako dva cvijeta mogu biti na istom x, fazu dati kroz instance uniform.
3. **Ne peći čestice u sloj preko cijele kartice.** Prozirna tekstura veličine kartice košta više
   GPU-a (fill) nego crtanje istih dijelova kao malih četvorouglova (lista: `static` 5,11 vs
   `shader` 4,81 ms). Pečeni mirni dijelovi idu u postojeći sloj (mid / rim), ne u novi.
4. **Bez `clip_children` na karticama** (+4 ms GPU-a za 3 kartice). Zaobljeni ugao = 4 male maske
   u boji stranice + rub preko (0,1 ms), ili `Panel` s `clip_contents` za pravougaonik.
5. **Ekran ispod pop-upa / sheeta / detalja je `visible = false`** dok ga pokriva (lista ispod
   pop-upa: +5,3 ms GPU-a i kad miruje; stranica Journala ispod detalja: +3,0 ms). Zastor je
   jedan `ColorRect`. (Već pravilo 20 u performanse.md — ovdje izmjereno za redizajn.)
6. **Ništa se ne gradi u frejmu tapa.** Livada pop-upa (14 ms), stranica Journala (22–27 ms),
   detalj cvijeta (16–19 ms), smjena sezone u snimku runa (127–136 ms) — sve na laptopu, na
   telefonu ~2× — sve se pravi unaprijed: kad se otvori lista / tab, u pozadini (`WorkerThreadPool` za slike,
   jedna tekstura po frejmu), ili jednom pa se samo sakriva / pokazuje. Zastoj u frejmu ≤ 6 ms
   na laptopu.
7. **Teksture po ekranu:** pejzaži i bine pečeni u 1–2 sloja (iza / ispred), u veličini u kojoj se
   prikazuju, učitani samo dok je pop-up otvoren; najviše tekuća + sljedeća sezona u memoriji
   (ne svih 8). Velike pozadine uvesti kao VRAM Compressed (ETC2/ASTC) ako izgled dozvoli.
8. **Bez SubViewporta za kadrove i okretanje stranica**, osim ako mjerenje na telefonu pokaže da
   je GPU tijesan (snimak runa: −0,7 ms GPU, +6 MB i složenost; okret stranice snimkom: vidi § 7).
9. **Kratki praskovi (claim, merge) iz bazena** (`ScatterBurst` i sl., prewarm), ne novi čvorovi i
   tweenovi po događaju; razlika je mala po jednom događaju, ali bazen drži broj čvorova stalnim
   i nema `queue_free` talasa poslije „Collect N".
10. **Reduce motion mora zaista zaustaviti petlju** (main pada na ~0,2–0,4 ms): shader uniform,
    `set_process(false)`, bez pisanja u čvorove svaki frejm „da ostanu na mjestu".
11. **Mjerenje na telefonu prije puštanja** (cilj: GPU ≤ 5,5 ms i main + CPU rendera ≤ 6 ms na
    ovom laptopu po ekranu, vidi § 1) — bench se pokreće s `MM_ONLY=<efekat>` na svakom koraku
    prenosa (§ 10.3 vizuelnog jezika, korak 6).

## 10. Šta ostaje otvoreno

1. **Mjerenje na pravom telefonu.** Sve ovdje je laptop + procjena (§ 1). Bench je `SceneTree`
   skripta (`-s`), pa na Androidu ne radi kako jeste: za telefon treba mala dev scena koja
   pokrene isti efekat (ili mjerenje ugrađenog ekrana kad dođe korak 6 prenosa iz § 10.3
   vizuelnog jezika). Emulator na ovom laptopu nije mjerodavan za GPU.
2. **Home livada (`SeasonField`) troši 4–6 ms glavne petlje** (Home polje 4,8–6,1 ms, isto u
   pop-upu sezone; u Reduce motion 0,24 ms). To nije trošak redizajna, ali pop-up ga nasljeđuje i
   na telefonu je to ~10 ms samo za livadu. Kandidat za zaseban posao: ambijent i njihanje livade
   po pravilu 1–2 (vertex shader umjesto GDScript petlje).
3. **Detalj cvijeta za vrijeme ulaza / izlaza** (340 ms) ostaje 7,0 ms GPU-a jer se crtaju i
   stranica i hero (3 sloja scene 1032 × 635 + zastor). Pečenje hera u 1 sloj bi to spustilo, ali
   nije izmjereno.
4. **Smjena sezone u snimku runa** s pripremom ostavlja ~10 ms u jednom frejmu (upload pejzaža) —
   razdvojiti krila u 2 frejma; nije izmjereno.
5. **Prva gradnja Merge Hinta** prije prvog ulaska u Arenu: ~600 ms (`ArenaChipBake` peče
   sjemenke prvi put). U igri bi Boosters tab to platio ako ga igrač otvori prije Arene → peći u
   pozadini pri startu huba ili pri otvaranju Shopa, ne na tap kartice.
6. **Bine ostalih skinova** nisu mjerene (samo Pip Blossom, jedina s punom umjetnošću na
   ui-art grani); pravilo 7 važi za sve.
7. Bench mjeri tehnike na **umjetnosti iz ui-art grane rasterizovanoj u bench-u** (keš u
   `user://rb_cache`); u igri će teksture biti uvezene (`.import`), što ne mijenja cijenu crtanja,
   ali mijenja vrijeme gradnje (uvoz je brži od rasterizacije SVG-a).
8. Mockupi su mjereni u stanju prije svoje „Faze 1 — pokret, zvuk, FPS" (2026-12-27). Ta faza ih
   dodatno smiruje (Seasons: bina pop-upa se smiri poslije 1,1 s, prsten bez pulsa, prasak 24
   čestice; Boosters: iskre na T2 / T3 se uklanjaju, kao u igri), pa su brojevi ovdje **gornja
   granica** za te efekte. Kad Faza 2 (kit v1.1) završi, jedan krug `.\scripts\redesign-bench.ps1`
   s izmijenjenim efektima potvrdi brojeve.

## Pitanja za vlasnika

1. **Paralaksa pejzaža u snimku runa (Looks):** pečeni pejzaž (−1,3 ms GPU-a, −34 MB) pomjera
   cijelo krilo, ne svaki od 5 slojeva posebno. Razlika se vidi samo na rubu kadra (±11 dp).
   Može li tako?
2. **Telefon za mjerenje:** na kojem telefonu srednje klase (model) da se izmjeri prije
   puštanja redizajna? Bez toga su brojevi za telefon procjena 2–3× od laptopa.
3. **Home livada (4–6 ms glavne petlje):** da li da optimizacija livade ide kao zaseban posao
   prije redizajna (pop-up sezone je nasljeđuje), ili poslije?

## 11. Slike (prvo ponavljanje, 1080 × 2400 umanjeno)

Snimci iz bench-a (`MM_SHOTS`), ne iz igre: tekst i dugmad su pojednostavljeni, umjetnost,
broj slojeva, čestice i raspored su kao u mockupu.

| | | |
|---|---|---|
| ![[fps-budzet-godot-ref/list_scroll_shader.jpg\|240]] | ![[fps-budzet-godot-ref/list_focus_shader_focus.jpg\|240]] | ![[fps-budzet-godot-ref/list_clip_shader_clip_children.jpg\|240]] |
| Seasons lista, shader (4,8–5,1 ms GPU) | samo kartica u fokusu (5,1) | `clip_children` (8,8 — ne) |
| ![[fps-budzet-godot-ref/popup_idle_shader.jpg\|240]] | ![[fps-budzet-godot-ref/popup_over_list_list_visible_still.jpg\|240]] | ![[fps-budzet-godot-ref/base_home_field_hub.jpg\|240]] |
| pop-up sezone (4,5) | isti pop-up, lista ispod vidljiva (9,9) | danas: Home polje (9,4) |
| ![[fps-budzet-godot-ref/looks_run_baked_shader.jpg\|240]] | ![[fps-budzet-godot-ref/looks_stage_shader.jpg\|240]] | ![[fps-budzet-godot-ref/base_shop_idle_hub.jpg\|240]] |
| snimak runa, pečen pejzaž (5,3) | bina Pip Blossom (4,7) | danas: Shop (7,9) |
| ![[fps-budzet-godot-ref/hint_loop_real.jpg\|240]] | ![[fps-budzet-godot-ref/journal_idle_shader.jpg\|240]] | ![[fps-budzet-godot-ref/base_journal_idle_hub.jpg\|240]] |
| Merge Hint mini-Arena (3,9) | Journal stranica (4,55) | danas: Journal (4,2) |
| ![[fps-budzet-godot-ref/journal_turn_scale_prebuilt.jpg\|240]] | ![[fps-budzet-godot-ref/journal_claim_pool.jpg\|240]] | ![[fps-budzet-godot-ref/journal_detail_idle_sway_shader.jpg\|240]] |
| okret stranice (5,3) | claim ★3 (4,5) | detalj cvijeta, stranica ispod (7,5) |
| ![[fps-budzet-godot-ref/journal_detail_idle_page_hidden.jpg\|240]] | | |
| detalj, stranica skrivena (4,6) | | |

## Povezano

- [[04-experience/_index|Iskustvo]] — roditelj
- [[vizuelni-jezik]] § 9 (budžet animacije) i § 10 (prenos u Godot) — ovaj dokument ih dopunjuje (§ 9 ovdje)
- [[shop-seasons]], [[journal]] — mockupi; `design/ui-redesign/shop-looks/spec.md`, `shop-boosters/spec.md`
- [[05-technical/performanse|performanse]] — bench tabela i pravila 1–20 za animacije
- [[05-technical/godot/greske-katalog|greske-katalog]] #96 (pisanje transforma Controla u `_process`)
