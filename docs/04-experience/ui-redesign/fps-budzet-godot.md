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
ai_sažetak: "Mjerenje u Godotu 4.7 (gl_compatibility, 1080×2400) najtežih efekata redizajna Shopa i Journala prije ugradnje, ≥ 2 tehnike po efektu, naizmjenično × 3 pod opterećenjem: svi efekti staju u budžet ako se pokret radi u vertex shaderu, ekran ispod pop-upa sakrije, a gradnja i prvo crtanje rade unaprijed i po komadima (≤ ~2,5–4,5 ms po frejmu); krug 2: pop-up poslije FPS prolaza 2,0 ms main, smjena sezone u Looksu po komadima 0,1 ms, bina Blossom pečena 38 → 8 MB, Merge Hint tap ~10 ms uz gradnju i prvo crtanje pri ulasku u Shop."
---

# FPS budžet redizajna u Godotu (Shop + Journal)

Roditelj: [[04-experience/_index|Iskustvo]] · budžet i prenos: [[vizuelni-jezik]] § 9–10 ·
mjerenja igre: [[05-technical/performanse|performanse]] · mockupi: [[shop-seasons]], [[shop-looks]],
[[shop-boosters]], [[journal]].
Mockupi: `design/ui-redesign/shop-seasons/`, `shop-looks/`, `shop-boosters/`, `journal/` (spec.md u svakom).
Izmjereno 2026-12-27 na HP laptopu (AMD Radeon iGPU, OpenGL 3.3), **prije ugradnje** — u igri se ništa
ne mijenja; bench je u `game/scripts/dev/redesign_bench*.gd`. **Krug 2** (isti dan, poslije
uvlačenja FPS prolaza igre `claude/game-fps-opt-b656cb`): § 4.1, 5.1–5.2, 6.1, 7.1–7.3, pravila 12–15.

## Sažetak

| Efekat | Preporučena tehnika | GPU ms | main ms | draw | Memorija | Jednokratno | Poređenje (danas) |
|---|---|---|---|---|---|---|---|
| Seasons lista (3 kartice) | slojevi kartice pečeni, dijelovi = mreža + vertex shader, **kreće se samo kartica u fokusu** | 5,0–5,1 | 0,6 skrol / 0,2 mirno | 84–97 | ~7 MB po kartici (3 sloja 1016 × 591), držati vidljive ±1 | — | Shop: 7,4–8,4 GPU, 228–264 draw |
| Pop-up sezone | prava livada Homea (`SeasonField`), bina u shaderu, **lista ispod skrivena** | 4,2–4,5 | **~2,0** poslije FPS prolaza igre (bilo ~4,0; livada ~1,7 od toga) | 65–90 | bina 2 × 309 px | livada **gotova prije** (inače 14 ms) | Home polje: 9,4–9,6 GPU, 2,2 main (bilo 5,1) |
| Looks — snimak runa | pravi run kod u kadru, **pejzaž pečen** u 1 + 1 teksturu po krilu, smjena **pripremljena po komadima** | 5,0–5,3 | 1,7 | 57 | 11,5 MB po sezoni, tekuća + sljedeća | smjena 0,1 ms, komadi ≤ 2,4 ms tokom 1,6 s prije (priprema iz kruga 1: 10 ms u frejmu smjene + 18–21 ms frejm ranije; bez pripreme 125–136) | Shop: 7,4–8,4 GPU |
| Looks — bina Pip Blossom | slojevi **pečeni u 2** (iza / ispred Pipa, front isječen), latice u shaderu | **3,0** (slojevi: 4,6) | 0,2–0,4 | 22 | **8,1 MB** (slojevi: 38) | — | |
| Boosters — Merge Hint | pravi kod Arene (`ArenaSeedChip`, `MuncherRig`, `MergeHintMark`) | 3,9 | 0,6 | 62 | atlasi Arene (već u igri) | sheet po komadima + prvo crtanje ispod Shopa pri ulasku u Shop → frejm tapa ~10 ms (bez toga 83–742 ms) | — |
| Journal — stranica | njihanje / sjaj / čestice u shaderu | 4,55 | 0,15 | 80 | | | Journal: 4,2 GPU, 99 draw |
| Journal — okret stranice | `scale.x` + sjena, sljedeća stranica **gotova unaprijed, po komadima** (kao `JournalSkeleton`) | 5,0–5,3 | 0,2–0,3 | 96–98 | 2 stranice | 0; komadi ≤ 4,5 ms (na tap 10–12 ms) | |
| Journal — claim / Collect N | `ScatterBurst` iz bazena | 4,5–4,8 | 0,4 / 1,9 | 83–108 | | | |
| Journal — detalj cvijeta | detalj **gotov unaprijed**, hero **pečen u 1 sloj**, stranica ispod `visible = false` čim je detalj otvoren | 4,2 otvoren / 4,8 petlja (ulaz–izlaz ~6,7) | 0,2 | 25–47 | scena 3,0 MB umjesto 9,1 ako je i stranica koristi | 0 (na tap 5–8 ms) | |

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

**Krug 2** dodaje dvije stvari koje bi i uz ova pravila oborile frejm: **gradnja u jednom komadu**
(smjena sezone u Looksu: `apply_theme` 18–21 ms u jednom frejmu; `ArenaMeadowBg` 22–29 ms) i
**prvo crtanje** (Merge Hint: sve izgrađeno unaprijed, a frejm tapa i dalje 83–190 ms dok se sheet
prvi put crta). Oboje se rješava istim obrascem: gradnja i prvo crtanje **po komadima u mirnim
frejmovima**, ≤ ~2,5 ms po komadu na laptopu, najviše ~4,5 (pravila 12–15). Bench je u krugu 1
precijenio gradnju stranice i detalja Journala (novi shader po gradnji, § 7.1) — ispravljeno.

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
`MM_SHOTS` (PNG svakog case-a), `MM_HINT_COLD=1` (Merge Hint `hint_open`: atlas Munchera i pečene
sjemenke hladni na startu — pokretati jednu varijantu po procesu), `MM_ART_DIR` (umjetnost redizajna; podrazumijevano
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

### 4.1 Poslije FPS prolaza igre (krug 2)

Grana `claude/game-fps-opt-b656cb` (6af541f, uvučena merge-om `f4a6a90`) spustila je glavnu petlju
Home polja: sloj poklon-balona i poklon-kartice, indeksi ambijenta, sloj umjetnosti cvijeta i
njihanje kroz transform, snimanje polja u pozadini, bez druge gradnje cvijeća. Pop-up koristi isti
`SeasonField`, pa je mjeren **A/B**: A = 6 fajlova igre prije prolaza (`seasons.gd`,
`season_field.gd`, `season_field_flower.gd`, `season_ambient.gd`, `home_gift_card.gd`,
`pip_gift_bubble.gd`), B = poslije. Naizmjenično po procesu (A B · B A · A B), 3 kruga; laptop je
cijelo vrijeme bio na **100 % CPU-a** (druge sesije), zato je poređenje samo A/B u istim uslovima.

| Case | main A → **B** (raspon B) | main p95 A → B | GPU A → B | frejm avg A → B |
|---|---|---|---|---|
| pop-up mirno, bina `shader` | 4,25 → **1,95** (1,76–2,20) | 6,0 → 3,8 | 4,33 → 4,23 | 8,3 → 6,5 |
| pop-up mirno, bina `nodes` | 4,66 → **2,11** (2,06–2,27) | 6,4 → 4,1 | 4,02 → 3,85 | 9,1 → 6,5 |
| pop-up igra (tap svakih 1,1 s), `shader` | 4,47 → **1,99** (1,64–2,04) | 6,2 → 3,8 | 4,29 → 4,17 | 8,5 → 6,5 |
| pop-up igra, `nodes` | 4,58 → 2,70 (2,14–2,72) | 6,4 → 4,1 | 4,04 → 3,90 | 9,0 → 7,2 |
| pop-up, Reduce motion (livada stoji) | 0,28–0,34 → 0,26–0,28 | 0,4 → 0,4 | 3,9–4,2 | 5,7 → 5,3–6,1 |
| *Home polje (pravi hub)* | *5,13 → **2,20** (2,08–2,36)* | *7,1 → 4,0* | *9,44 → 9,59* | *16,4 → 14,1* |
| prazan ekran | 0,22 → 0,21 | | 1,13 | |

**Koliko pop-up nasljeđuje od livade:** pop-up sa binom u shaderu troši 1,95 ms glavne petlje; isti
pop-up kad livada stoji (Reduce motion) 0,26 ms. Livada je i dalje ~1,7 ms (**~87 %** glavne petlje
pop-upa), ali je to 2,4 ms manje nego prije (bila je ~4,0 ms, 94 %). Sam pop-up (zaglavlje, ladica,
bina, latice) je ~0,3 ms. GPU se nije promijenio (prolaz je radio na glavnom threadu): pop-up 3,9–4,2,
Home polje 9,4–9,6 ms. Home polje 5,1 → 2,2 ms potvrđuje mjerenje FPS sesije (5,2 → 2,0 ms).
Gradnja livade pri otvaranju **nije** promijenjena (A 21,7–22,7 ms, B 20,2–23,8 ms po gradnji) →
pravilo „livada gotova prije otvaranja" ostaje.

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
| **`prepared`** (slike u `WorkerThreadPool`, tekstura po frejmu, `apply_theme` rezervne staze 1 s prije) | **9,9 / 10,2 ms** + `apply_theme` 18–21 ms u frejmu 1 s ranije (krug 2, § 5.1) | 34,5 MB | 155 ms |
| `prebuilt8` (svih 8 sezona unaprijed) | 0,2 ms | **92 MB** | 986 ms |

| Bina Pip Blossom (6 slojeva + UiPip `stage_idle` + 18 latica) | GPU ms | main ms | draw | teksture |
|---|---|---|---|---|
| latice Sprite2D (`nodes`) | 4,63 | 0,74 | 34 | **38 MB** (slojevi 1005 × 1411) |
| latice u shaderu | 4,67 | **0,26** | 25 | 38 MB |
| pečeno u 2 sloja, front isječen (krug 2, § 5.2) | **2,96** | 0,44 | 22 | **8,1 MB** |

**Zaključak:** snimak runa sa pečenim pejzažom (`baked_shader`) košta 5,3 ms GPU-a i 1,7 ms
glavne petlje (od toga je većina Pip rig i staza) — u budžetu i jeftinije od Shopa danas. Slojevit
pejzaž (5 slojeva po krilu) je +1,3 ms GPU-a i 2,5× više memorije bez vidljive razlike (paralaksa
±11 dp se vidi samo na rubu) → **peći**. SubViewport za kadar štedi još 0,7 ms GPU-a, ali dodaje
render target i složenost; vrijedi tek ako telefon pokaže da je GPU tijesan. **Smjena sezone se
mora pripremiti unaprijed** (bez toga 127–136 ms zastoja na laptopu, na telefonu ¼ sekunde);
`prepared` ostavlja ~10 ms u frejmu smjene i još 18–21 ms `apply_theme` u jednom frejmu prije
nje (krug 1 to nije brojao) → **po komadima, § 5.1** (smjena 0,1 ms, komadi ≤ 2,4 ms). `prebuilt8`
ne: 92 MB za pejzaže na telefonu. Bina Pip Blossom je jeftina za crtanje, ali **38 MB tekstura** —
pečena u 2 sloja s isječenim frontom je **8,1 MB i −1,7 ms GPU-a**, istog izgleda (§ 5.2); učitati
samo dok je pop-up otvoren. Spec traži +3–5 MB: 8,1 MB je iznad, uz VRAM kompresiju ~2 MB (nije
mjereno).

### 5.1 Smjena sezone po komadima (krug 2)

**Ispravka kruga 1:** „~10 ms" smjene sa pripremom nije bilo sve. `prepared` 1 s prije smjene
zove `LaneBackground.apply_theme` rezervne staze — to je **18–21 ms prosj. / 22–26 max u jednom
frejmu** (staza, daleki i bliski sloj pločica, ambijent), a krug 1 ga nije brojao (frejm tog
koraka: 27–30 ms). Smjena u svom frejmu je još 10–13 ms (pejzaž: `ImageTexture` iz gotove slike).
(Koordinator je ovaj nalaz zvao „smjena sezone u Journalu" — riječ je o Looks snimku runa.)

Mjereno 3 naizmjenična ponavljanja u dva kruga: **2b** sa svih 5 varijanti (GPU svih ~5,0 ms,
prazan ekran 1,10) i **2c** sa stazom red po red (GPU svih ~9,2: tada je radilo 6 drugih Godot
procesa, prazan ekran 3,1 — GPU se zato poredi samo unutar kruga, a komadi i frejmovi su CPU).

| Varijanta | u frejmu smjene | najveći komad (laptop) | frejm s komadom: medijan / max | teksture |
|---|---|---|---|---|
| `rebuild_sync` (sve u frejmu smjene) | 125–130 ms prosj. / 132 max | — | frejm smjene 137–205 | 34,5 MB |
| `prepared` (krug 1: slike u threadu, pejzaž iz slike u frejmu smjene, `apply_theme` 1 s prije) | 9,5–13,3 / 13,5 | **`apply_theme` 18–21 / 26** | 27–30 (frejm `apply_theme`) | 34,5 MB |
| `prebuilt8` (svih 8 sezona) | 0,1 | — | frejm smjene 8–10 | **92 MB** |
| `prepared_split` (pejzaž sloj po sloj ×14, `apply_theme` u 4 komada ×8) | 0,1 | 8,3–9,9 (staza 8,2–9,8, daleki sloj 8,3–8,9, bliski 6,6–7,5) | 7,4–10,1 / 11,5–15,7 | 34,5 MB |
| **`prepared_fine`** (pejzaž ×14, `apply_theme` u 86 komada: red po red pločica i staze, spajanja, ambijent) | **0,1** | **1,8–2,4** (spoj daleki 1,8–1,9, spoj bliski 1,4–1,8, spoj staze 1,6–1,7, ambijent 1,5–1,6, red pločica / staze ≤ 1,1, jednom 2,3) | 9,9–10,0 (= običan frejm u tom krugu) / 11,2–15,7 (+ jedan skok 122 ms u 300 frejmova, zastoj laptopa) | 34,5 MB |

Komad pejzaža (jedan sloj krila iz gotove slike u teksturu) je 1,1–1,9 ms prosj. / 1,8–4,7 max.
Frejmova > 16,7 ms u petlji smjena (medijan 3 ponavljanja, 2c): `prepared` 10, `prepared_split` 7,
`prepared_fine` 3 — prazan ekran u istom krugu 2.

**Zaključak:** smjena se može raditi **bez ijednog frejma iznad ~2,5 ms gradnje** — sve se gradi
u ~100 komada tokom ~1,6 s prije smjene (60 fps → 1,6 s je 96 frejmova), a sama smjena je samo
zamjena (0,1 ms). Za to `LaneBackground` treba **postepeni API** — bench ga emulira privatnim
funkcijama (`_tile_mesh` red po red preko `SeasonBackdrop.shape_at`, `merge_meshes`, pločica staze
kao u `_lane_mesh`, `SeasonAmbient.build_parts`), što u igri nije dozvoljeno: prijedlog je
`begin_theme(run_def)` + `step_theme() -> bool` (jedan red pločica / jedno spajanje / ambijent po
pozivu) + `finish_theme()` koji samo zamijeni mreže. **Worker thread nije opcija kako jeste:**
`SeasonBackdrop._shape_cache` i `UiSeasons._colors` su statični rječnici koji se pune lijeno, pa bi
gradnja iz threada pisala u njih istovremeno s glavnim threadom. Telefon (~2× CPU): komad ≤ 2,4 ms
na laptopu je ≤ ~5 ms na telefonu — unutar frejma.

### 5.2 Bina Pip Blossom pečena u 2 sloja (krug 2)

Ista bina (5 slojeva umjetnosti 1005 × 1411 + UiPip `stage_idle` + 18 latica), 3 naizmjenična
ponavljanja. `baked2`: sky + back + ground + side pečeni u **jednu** sliku iza Pipa, front ostaje
ispred (latice u shaderu). `baked2_crop`: isto, a front je isječen na svoj vidljivi pravougaonik
(`Image.get_used_rect`) i postavljen na svoje mjesto.

| Varijanta | GPU ms | CPU rend. | main ms | draw | teksture bine | slojeva |
|---|---|---|---|---|---|---|
| latice Sprite2D (`nodes`) | 4,63 | 1,34 | 0,81 | 34 | 38,0 MB | 5 |
| latice u shaderu (`shader`) | 4,62 | 1,75 | 0,27 | 25 | 38,0 MB | 5 |
| **`baked2`** (1 sloj iza + 1 ispred Pipa) | 3,32 | 1,66 | 0,27 | 22 | 15,2 MB | 2 |
| **`baked2_crop`** (+ front isječen) | **2,96** | 1,32 | 0,44 | 22 | **8,1 MB** | 2 |
| Reduce motion (`shader` / `baked2` / `baked2_crop`) | 4,64 / 3,32 / 2,95 | 1,3–2,0 | 0,17–0,19 | 22–25 | isto | |

**Zaključak:** pečenje u 2 sloja spušta GPU za 1,3 ms (manje punih slojeva preko 1005 × 1411) i
memoriju sa 38 na 15,2 MB; isječen front (stvarno pokriva mali dio bine: 7,6 → 0,5 MB) daje
ukupno **−1,7 ms GPU-a i 38 → 8,1 MB**. Izgled je isti: snimak u Reduce motion (mirne latice) je
piksel-identičan slojevitom (razlika ≤ 1/255). Glavna petlja se ne mijenja (Pip rig + latice;
0,27 vs 0,44 je šum Pip riga pod opterećenjem — RM je 0,17–0,19 za sve). Preporuka: **ui-art
isporuči 2 PNG po bini** (iza: puna bina; ispred: samo vidljivi dio + pozicija), učitano samo dok
je pop-up otvoren. Uvoz kao VRAM Compressed (ETC2 / ASTC) bi dao još ~4× manje — nije mjereno
(izgled gradijenta neba treba provjeriti okom).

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

### 6.1 Prvo otvaranje: prewarm i gdje ide (krug 2)

„~600 ms" iz kruga 1 je bila gradnja u procesu u kojem ništa od Arene još nije postojalo. Krug 2
mjeri **prvo otvaranje** u svježem procesu, svaka varijanta u svom procesu (keš Munchera i
pečenih sjemenki je statičan, pa bi drugo mjerenje u istom procesu bilo toplo), svaka u ≥ 3
svježa procesa naizmjenično (krugovi 2, 2b, 2c, 2d). Hladno na startu: atlas Munchera i pečene sjemenke
(`MM_HINT_COLD=1`); atlas Pipa je topao, kao u igri (Pip je na svakom ekranu). Prewarm počinje
odmah, tap je u 2,5 s.

| Varijanta | prewarm na glavnom threadu (ukupno / najveći komad) | gotovo za | tap na glavnom threadu | **frejm tapa** | max u 1,5 s poslije |
|---|---|---|---|---|---|
| `cold_tap` — sve na tap | — | — | 187–377 ms (atlas Munchera se rasterizuje na glavnom threadu, sjemenke nisu pečene) | **389–742 ms** | = frejm tapa |
| `warm_tap` — atlas (`MuncherRig.request_atlas`, thread) + pečenje sjemenki unaprijed, sheet na tap | 18–26 ms / 8–14 ms (`MuncherRig.data()` JSON) | 0,32–0,51 s | 66–84 ms (gradnja sheeta) | **155–192 ms** | = frejm tapa |
| `prebuilt` — + sheet skriven, 8 komada, 1 po frejmu | 77–110 ms / **22–29 ms** (`ArenaMeadowBg` + `set_season`) | 0,40–0,57 s | 0,4–0,6 ms | **83–190 ms** (prvo crtanje) | 86–190 ms |
| `prebuilt_drawn` — + sheet jednom nacrtan ispod neprozirnog pokrova pa sakriven | isto + 1 frejm crtanja **88–103 ms** (2b: 81–173) | 0,52–0,60 s | 0,4–0,5 ms | **9,6–10,9 ms** | 57–83 ms (1 frejm) |
| **`prebuilt_drawn_split`** — + ispod pokrova otkriva **jedan dio po frejmu** (~46 frejmova) | isto, najveći frejm crtanja **22–28 ms** (`ArenaMeadowBg`) | 0,72–1,11 s | 0,4–0,5 ms | **9,6–15,8 ms** | 60–65 ms (1 frejm) |

Frejm po dijelu prvog crtanja (`prebuilt_drawn_split`, medijan / max; osnova ~5–7 ms jer se
ispod pokrova crta i sve već otkriveno): `ArenaMeadowBg` 22,2–27,5 (gradi svoj keš mreže u prvom
`_draw`), sjemenka `ArenaSeedChip` 9,4–9,5 / 12–14 (×13), iskra 6,2–6,5 / 7,6–8,5 (×12), Pip 6,7–8,1,
Muncher 6,3–7,5, `MergeHintMark` 6,9–7,1, tekst 64 px 6,0–8,2, ostalo 1,4–7,7 ms.

**Pečenje sjemenki** (`ArenaChipBake`, 12 varijanti, jedna po frejmu + čitanje slike iz GPU-a):
frejm 7,8–14,8 ms medijan, ali **jedan frejm 83–273 ms (obično 88–130) u svakom od 22 procesa** sa
mjerenjem po fazi (vidi 2d niže).
To se u igri već dešava: stranica Arene je pozadinska stranica huba i njen `_deferred_boot` zove
`ArenaChipBake.ensure`, a `arena_pest` `MuncherRig.request_atlas()`.

**Krug 2d** (4 procesa, bilježi i kada se spori frejm desi): najsporiji frejm pečenja je u sva 4
procesa **prvi** od 13 (93–130 ms: novi `SubViewport` + prvo čitanje slike iz GPU-a), ostali su
8–15 ms. Spori frejm poslije tapa je u sva 4 procesa **tačno u 1,00 s petlje** (57–73 ms, i u
`prebuilt` uz 139 ms frejma tapa) — prvo podizanje sjemenke: sjemenka prelazi na pečenu teksturu
`dragging` i prvi put se pokaže `MergeHintMark`. Pred-crtanje sheeta to ne pokriva, jer to stanje
u mirnom sheetu još ne postoji.

**Zaključak i gdje ide:**

1. **Zavisnosti (atlas Munchera, pečene sjemenke) ne treba posebno grijati.** U igri ih već
   napravi stranica Arene kad je hub učita u pozadini (poslije Homea i susjeda, jedna stranica po
   mirnom frejmu). Merge Hint samo provjeri `ArenaChipBake.is_ready()` / atlas i, ako igrač otvori
   Boosters prije toga, pozove isto (`ensure` / `request_atlas`) — to je rezerva, ne kritični put.
2. **Sheet se gradi kad se otvori Shop (ili prvi put pokaže Boosters tab), u mirnim frejmovima,
   jedan komad po frejmu** (kao pozadinske stranice huba: preskoči frejm dok je `UiActivity.busy()`
   ili skrol). Ne pri startu huba (kritični put — memorijska sesija je tamo već pomaknula Journal i
   Camp u pozadinu) i ne na tap kartice. Najveći komad je `ArenaMeadowBg.set_season` (22–29 ms na
   laptopu, ~50 ms na telefonu) — **podijeliti ga** (npr. `set_season` bez gradnje keša + keš
   mreže u svom koraku) ili ga graditi tek kad je sve ostalo gotovo.
3. **Prvo crtanje mora biti unaprijed i razdvojeno.** Bez toga je frejm tapa 83–190 ms i kad je
   sve izgrađeno (`prebuilt`): prvi `_draw` svakog dijela (keš `ArenaMeadowBg`, sjemenke, tekst)
   plaća se kad se prvi put nacrta. U igri: sheet jednom iscrtati **ispod neprozirnog ekrana** (iza
   stranice Shopa u redoslijedu crtanja — korisnik ga ne vidi), **jedan dio po frejmu**, pa
   `visible = false`; tap je tada samo `visible = true` (frejm tapa ~10 ms, kao običan frejm).
   Najveći frejm tog koraka je `ArenaMeadowBg` (22–28 ms na laptopu) — dok mu se keš gradi u
   `_draw`, to se ne može razdvojiti dalje; postepena gradnja keša (kao u tački 2) bi ga spustila.
4. Ukupno: ~80–110 ms glavnog threada u ~8 komada + ~46 frejmova crtanja ispod Shopa (~0,8 s pri
   60 fps), memorija samo sheet (atlasi su već u igri).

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
| okret, stranica se gradi u frejmu okreta | 5,11 | 3,14 | 0,38 | 94 | **zastoj 22 ms prosj. / 27 max** (krug 2c: 10–12 / 15, § 7.1) |
| okret kroz snimak (stara stranica u SubViewport jednom) | 4,93 | 2,34 | 0,37 | 81 | zastoj 4,7 / 6,4 ms, +15 MB |
| Reduce motion (crossfade 160 ms) | 4,66–4,93 | 2,4–2,8 | 0,20–0,36 | 81–84 | gradnja na tap: isti zastoj ~21 ms |
| **claim ★3, bazen** (`ScatterBurst` + prsten / iskre iz bazena) | 4,48 | 2,34 | 0,41 | 83 | svakih 1,4 s |
| claim, novi čvorovi + tweenovi po claimu | 4,45 | 2,34 | 0,47 | 83 | razlika u šumu |
| Collect N (6 cvjetova po 140 ms, ≤ 12 coina), bazen / novi | 4,78 / 4,66 | 2,9 | **1,90 / 1,79** | 108 | najskuplji CPU trenutak Journala (~1,5 s) |
| Reduce motion (jedan coin kod brojača) | 4,43–4,49 | 2,2–2,3 | 0,18–0,19 | 80 | |
| detalj otvori / zatvori (zastor, FLIP, stagger 7 stavki), detalj gotov | **7,03** | 2,52 | 0,23 | 91 | |
| detalj otvori / zatvori, detalj se gradi na tap | 7,08 | 3,10 | 0,37 | 91 | **zastoj 16 ms prosj. / 19 max** (krug 2c: 5–8 / 8,5, § 7.1) |
| detalj otvoren, njihanje + disanje u shaderu | 7,54 | 2,67 | 0,18 | 94 | stranica se crta ispod |
| detalj otvoren, rotacija iz `_process` | 7,58 | 2,71 | 0,23 | 94 | |
| **detalj otvoren, stranica ispod `visible = false`** | **4,57** | 1,30 | 0,17 | 27 | −3,0 ms GPU, −67 draw (dodatno mjerenje) |

**Zaključak:** nova stranica je jeftinija od današnjeg Journala (GPU +0,3 ms, CPU rendera −0,9,
draw 80 vs 99) — procjena speca (+0,6–0,9 ms) je pesimistična. Okret stranice košta +0,8 ms GPU-a
dok traje (spec: +1,5–2) ako je sljedeća stranica **gotova unaprijed**; gradnja u frejmu okreta je
22–27 ms na laptopu (krug 2c s dijeljenim shaderom: 10–12 ms, ≈ 2 frejma na telefonu) — spec to već traži („graditi 2 frejma ranije"),
mjerenje kaže: i ranije, u pozadini, dio po frejmu (§ 7.2: po komadima bez zastoja). Snimak stranice u SubViewport štedi 0,4 ms
GPU-a, ali dodaje render target (+15 MB) i ~5 ms u frejmu snimanja — ne vrijedi. Claim je jeftin
(+0,3 ms); bazen vs novi čvorovi se ne razlikuje mjerljivo po frejmu, bazen ostaje radi stalnog
broja čvorova. **Detalj cvijeta je najskuplji** (GPU 7,0–7,5, spec je procijenio +0,5 ms): hero
(3 sloja scene preko 1032 × 635 + 16 čestica + okvir) crta se preko pune stranice koja je i dalje
ispod zastora → kad je detalj otvoren do kraja, **stranicu ispod treba sakriti** (`visible = false`):
GPU 7,54 → 4,57 ms, draw 94 → 27 — tada je detalj jeftiniji od same stranice. Za vrijeme ulaza /
izlaza (≤ 340 ms) crtaju se oboje (7,0 ms). Detalj se mora napraviti unaprijed (16–19 ms na tap; krug 2c: 5–8 ms). Pečen hero i skrivanje
stranice: § 7.3.

### 7.1 Ispravka kruga 1: gradnja na tap je bila precijenjena

Bench je u krugu 1 pravio **novi `Shader` za čestice pri svakoj gradnji** stranice i detalja
(`redesign_bench_kit.gd` `particle_shader()`), pa je svaka gradnja plaćala i pripremu shadera.
U igri je shader jedan `.gdshader` resurs (svi materijali ga dijele), pa je od kruga 2c i u
bench-u jedan dijeljeni (`particle_shader()` i `sway_shader()` keširani). Ostali efekti (Seasons
lista, Looks) su već imali svoj keš; pop-up pravi shader jednom po gradnji bine — nije pogođen.

| Gradnja u frejmu tapa (laptop) | krug 1 (shader po gradnji) | **krug 2c (jedan shader)** |
|---|---|---|
| stranica na okret (`scale_build_on_turn`) | 22 prosj. / 27 max | **10–12 / 15 ms** |
| detalj cvijeta na tap (`build_on_open`) | 16 / 19 | **5–8 / 8,5 ms** |
| okret kroz snimak (`snapshot`) | 4,7 / 6,4 | 4,2–4,8 / 6,8 ms |

Zaključci kruga 1 ostaju (i 10–12 ms je ~2 frejma na telefonu), samo su zastoji manji. GPU / main
se nisu promijenili (crtanje je isto). Pravilo koje iz ovoga slijedi: **shader je resurs, nikad
`Shader.new()` po čvoru ili po gradnji** (pravilo 13, § 9).

### 7.2 Okret stranice: sljedeća stranica po komadima (krug 2)

Kao `JournalSkeleton`: sljedeća stranica se gradi skrivena, **jedan komad po frejmu** (scena,
traka, 6 kartica, livada = 9 komada), odmah poslije prethodnog okreta; ako okret dođe prije kraja,
ostatak se dovrši u frejmu okreta. Krug 2c, 3 naizmjenična ponavljanja, petlja okret svakih 1,3 s.

| Varijanta | GPU ms | CPU rend. | main ms | draw | u frejmu okreta | komad gradnje (prosj. / max) | frejmova > 16,7 ms (medijan) |
|---|---|---|---|---|---|---|---|
| sljedeća stranica gotova (`scale_prebuilt`, 2 stranice u memoriji) | 4,99 | 2,63 | 0,21 | 95 | 0 | — | 0 |
| **po komadima** (`scale_chunked`) | 4,97 | 2,60 | 0,29 | 96 | **0** | **1,3–1,7 / 3,4–4,5 ms** (×36) | 1 |
| gradi se na okret | 4,90 | 2,83 | 0,29 | 94 | 10–12 / 15 | — | 6 |
| kroz snimak | 4,93 | 3,67 | 0,32 | 81 | 4,2–4,8 / 6,8 | — | 8 |
| Reduce motion (`scale_prebuilt` / `scale_chunked`) | 4,60 / 4,61 | 2,4–2,7 | 0,18 / 0,24 | 84 | 0 | | |

Po komadu (medijan / max): scena 1,2–3,6 / 4,4 ms, traka 0,8–1,1 / 2,9, kartica 1,1–1,4 / 4,5,
livada 0,9–1,0 / 1,1. (U krugu 2b, sa shaderom po gradnji, scena je bila 10–12 ms i komadi su
dali 14–15 frejmova > 16,7 ms — opet trošak `Shader.new()`.)

**Zaključak:** po komadima je okret bez zastoja i bez ijednog komada > 4,5 ms na laptopu (≤ ~9 ms
na telefonu), uz +0,08 ms main prosjeka dok se gradi. U memoriji su i dalje 2 stranice (tekuća +
sljedeća), kao kod `scale_prebuilt`. Preporuka: **po komadima, kao `JournalSkeleton`** — već postoji
obrazac u igri, a ne traži da sljedeća stranica bude gotova prije nego što igrač uopšte dođe do
Journala.

### 7.3 Detalj cvijeta: hero pečen u 1 sloj (krug 2)

Hero detalja (scena sezone 984 × 635: back + mid + rim, svaki 1167 × 678 px = 3,0 MB) pečen u
**jednu** teksturu; sve ostalo isto (16 čestica, okvir, veliki cvijet, 7 stavki). Krug 2c, 3
naizmjenična ponavljanja, petlja otvori / zatvori 1,6 s (ulaz 340 ms, izlaz 260 ms); krug 2 (bez
keša shadera) daje iste GPU brojeve ± 0,25 ms.

| Varijanta | GPU ms | CPU rend. | main ms | draw | Napomena |
|---|---|---|---|---|---|
| petlja: detalj gotov, hero 3 sloja (`prebuilt`) | 7,20 | 3,30 | 0,22 | 92 | krug 1: 7,03 |
| petlja: **hero pečen u 1 sloj** (`hero_baked`) | 6,70 | 3,20 | 0,22 | 90 | −0,5 ms |
| petlja: **hero pečen + stranica skrivena** čim je detalj otvoren do kraja (`baked_hide`) | **4,79** | 1,98 | 0,23 | 47 | −2,4 ms (prosjek cijele petlje) |
| petlja: detalj se gradi na tap | 6,86 | 2,99 | 0,27 | 91 | zastoj 5–8 / 8,5 ms |
| Reduce motion (`prebuilt` / `hero_baked` / `baked_hide`) | 6,74 / 6,63 / 4,53 | 2,0–3,2 | 0,18–0,20 | 40–90 | |
| otvoren: stranica ispod se crta (shader / `_process`) | 7,54 / 7,64 | 3,0–3,2 | 0,16 / 0,25 | 94 | |
| otvoren: stranica skrivena (`page_hidden`) | 4,52 | 1,34 | 0,17 | 27 | |
| **otvoren: hero pečen + stranica skrivena** (`baked_hidden`) | **4,16** | 1,72 | 0,16 | 25 | |

**Zaključak:** pečenje hera samo po sebi štedi malo (−0,5 ms u petlji, −0,4 ms otvoren), jer za
vrijeme ulaza / izlaza GPU troše **stranica ispod i detalj zajedno**, a pečenje smanjuje samo detalj
(2 puna sloja hera manje). Veliki dobitak je i dalje skrivanje stranice čim je detalj otvoren: s
pečenim herom petlja pada na 4,79 ms, otvoren detalj na 4,16 ms. Pečen hero izgleda isto (snimak:
razlika samo u trenutku čestica i njihanja). Memorija: stranica i detalj koriste iste 3 teksture
sezone (9,1 MB); ako i scena stranice pređe na pečenu teksturu (isti izgled: mirni slojevi u
jednoj slici, čestice u shaderu), oboje troše **3,0 MB** umjesto 9,1; ako samo detalj pređe, to je
+3,0 MB. Preporuka: **peći** (jedan PNG scene po sezoni pri izradi umjetnosti, za stranicu i hero)
i **sakriti stranicu** poslije ulaza. Ulaz / izlaz (ukupno ~0,6 s) ostaje ~6,7 ms GPU-a na laptopu
(≈ 13–20 ms na telefonu): ako mjerenje na telefonu pokaže pad baš tu, sljedeći korak je stranica
kao jedna tekstura dok traje ulaz — nije mjereno.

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
| Snimak runa | smjena gradi stazu i pejzaž u frejmu | sljedeća sezona po komadima tokom 1,6 s prije smjene (slike u threadu, tekstura po frejmu, `apply_theme` red po red) | −125 ms zastoja (ostaje 0,1 ms; komadi ≤ 2,4 ms) | ne |
| Snimak runa | svih 8 sezona u memoriji | tekuća + sljedeća | −58 MB | ne |
| Bina Pip Blossom | 6 slojeva 1005 × 1411 | 2 pečena sloja (iza / ispred Pipa, front isječen), samo dok je pop-up otvoren | −30 MB (38 → 8,1), −1,7 ms GPU | ne (piksel-isto) |
| Journal | njihanje / sjaj iz `_process` na Control | shader na Sprite2D | −0,5 ms main | ne |
| Journal | stranica ispod otvorenog detalja se crta | stranica `visible = false` kad je detalj otvoren | −3,0 ms GPU | ne (pokrivena) |
| Journal | hero detalja u 3 sloja (back, mid, rim) | 1 pečena tekstura scene (i za scenu stranice) | −0,5 ms GPU, 9,1 → 3,0 MB | ne |
| Journal | stranica / detalj se grade na tap | sljedeća stranica po komadima (kao `JournalSkeleton`), detalj gotov unaprijed | −10–12 ms (okret) / −5–8 ms (detalj) zastoja; komadi ≤ 4,5 ms | ne |
| Merge Hint | sve sjemenke u jednom `_draw` | pravi `ArenaSeedChip` (pečen, pomjera se transform) | −0,6 ms main | ne |
| Merge Hint | sheet se gradi i prvi put crta na tap | gradnja po komadima + prvo crtanje ispod Shopa pri ulasku u Shop | frejm tapa 155–742 → ~10 ms | ne |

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
6. **Ništa se ne gradi u frejmu tapa.** Livada pop-upa (14 ms), stranica Journala (10–12 ms),
   detalj cvijeta (5–8 ms), smjena sezone u snimku runa (125–136 ms), sheet Merge Hinta (66–377 ms)
   — sve na laptopu, na telefonu ~2× — sve se pravi unaprijed: kad se otvori lista / tab, u
   pozadini (`WorkerThreadPool` za slike, jedna tekstura po frejmu), ili jednom pa se samo sakriva /
   pokazuje. Zastoj u frejmu ≤ 6 ms na laptopu — i gradnja „unaprijed" ga mora poštovati (pravilo 12).
7. **Teksture po ekranu:** pejzaži, bine i scene pečeni u 1–2 sloja (iza / ispred; sloj ispred
   isječen na svoj vidljivi dio — bina Pip Blossom 38 → 8,1 MB i −1,7 ms GPU-a), u veličini u kojoj se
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
12. **Gradnja „unaprijed" ide po komadima: ≤ ~2,5 ms po frejmu na laptopu, najviše ~4,5.** Jedan
    veliki poziv u „mirnom" frejmu je i dalje zastoj: `LaneBackground.apply_theme` 18–21 ms,
    `ArenaMeadowBg.set_season` 22–29 ms. Obrazac je `JournalSkeleton` / pozadinske stranice huba:
    red poslova, jedan komad po frejmu, preskoči frejm dok je `UiActivity.busy()` ili skrol, na
    kraju se samo zamijeni / pokaže (smjena sezone: 0,1 ms, komadi ≤ 2,4 ms; okret stranice:
    komadi ≤ 4,5 ms). Kod koji gradi u jednom pozivu dobija postepeni API (`begin_…` /
    `step_…() -> bool`), ne thread — statični keševi (`SeasonBackdrop._shape_cache`,
    `UiSeasons._colors`) se pune lijeno i nisu sigurni za `WorkerThreadPool`.
13. **Shader je resurs** (`.gdshader` ili jedan statični `Shader`), nikad `Shader.new()` po čvoru
    ili po gradnji — u bench-u je to udvostručilo gradnju stranice Journala (10–12 → 22–27 ms) i
    detalja (5–8 → 16–19 ms). Materijal po instanci je u redu; shader se dijeli.
14. **Prvo crtanje se plaća jednom i mora biti unaprijed.** Prvi `_draw` dijela (keš mreže
    `ArenaMeadowBg`, sjemenke, tekst) košta i kad je sve izgrađeno: Merge Hint 83–190 ms u frejmu
    tapa. Sheet / pop-up koji se otvara na tap jednom se iscrta ispod neprozirnog ekrana (iza
    stranice u redoslijedu crtanja), **jedan dio po frejmu**, pa `visible = false` — i elementi
    koje petlja pokazuje tek kasnije (iskre, svjetlo, talas), a vjerovatno i prvo stanje događaja
    (sjemenka u povlačenju + oznaka, § 10 tačka 5). Tap je tada samo `visible = true`.
15. **Merge Hint (Boosters):** zavisnosti (atlas Munchera, pečene sjemenke) već grije stranica
    Arene u pozadini huba — Merge Hint ih samo provjeri, a `ensure` / `request_atlas` zove kao
    rezervu. Sheet se gradi i prvi put crta **pri ulasku u Shop** (ili prvom prikazu Boosters taba),
    u mirnim frejmovima, po pravilima 12 i 14 — ne pri startu huba i ne na tap (§ 6.1).

## 10. Šta ostaje otvoreno

1. **Mjerenje na pravom telefonu.** Sve ovdje je laptop + procjena (§ 1). Bench je `SceneTree`
   skripta (`-s`), pa na Androidu ne radi kako jeste: za telefon treba mala dev scena koja
   pokrene isti efekat (ili mjerenje ugrađenog ekrana kad dođe korak 6 prenosa iz § 10.3
   vizuelnog jezika). Emulator na ovom laptopu nije mjerodavan za GPU.
2. **Home livada (`SeasonField`)** — riješeno FPS prolazom igre (`claude/game-fps-opt-b656cb`):
   Home polje 5,1 → 2,2 ms, pop-up sezone 4,3 → 2,0 ms glavne petlje (§ 4.1). Livada je i dalje
   ~87 % glavne petlje pop-upa (~1,7 ms), ali to je sada u budžetu.
3. **Postepeni API u igri** (pravilo 12) ne postoji — bench ga emulira privatnim funkcijama:
   `LaneBackground` (smjena sezone u Looksu, § 5.1) i `ArenaMeadowBg` (najveći komad Merge Hinta,
   § 6.1). To je dio ugradnje redizajna (korak 6 prenosa), ne ovog mjerenja.
4. **`ArenaChipBake` ima jedan frejm od ~90 ms (83–273) na ovom laptopu**, uvijek prvi frejm
   pečenja (novi `SubViewport` + prvo čitanje slike iz GPU-a), u svakom svježem procesu (§ 6.1). To je
   postojeće ponašanje igre: dešava se kad hub u pozadini učita stranicu Arene, dok igrač možda
   gleda Home. Kandidat za FPS sesiju igre (npr. pečenje u trenutku prelaza ekrana ili jedna
   tekstura sa svih 12 varijanti u jednom renderu); redizajn ga ne mijenja.
5. **Merge Hint: jedan frejm od 57–83 ms u 1. sekundi petlje** i kad je sheet unaprijed nacrtan —
   prvo podizanje sjemenke (tekstura `dragging`, `MergeHintMark` se prvi put pokaže). Pred-crtati
   i to stanje ispod Shopa (jedan frejm sa sjemenkom u stanju povlačenja i oznakom) — nije mjereno.
   Isto važi za kasnije događaje petlje (spajanje T2 / T3, svjetlo, Pip `merge_t2` / `merge_t3`),
   koji nisu u prozoru od 1,5 s poslije tapa.
6. **Prvo crtanje drugih ekrana redizajna** (pop-up sezone, detalj cvijeta, bina skina) nije
   mjereno odvojeno — mjereni su ekrani poslije 0,6 s zagrijavanja. Pravilo 14 važi i za njih;
   provjeriti u krugu potvrde na novim mockupima.
7. **Bine ostalih skinova** nisu mjerene (samo Pip Blossom, jedina s punom umjetnošću na
   ui-art grani); pravilo 7 važi za sve.
8. Bench mjeri tehnike na **umjetnosti iz ui-art grane rasterizovanoj u bench-u** (keš u
   `user://rb_cache`); u igri će teksture biti uvezene (`.import`), što ne mijenja cijenu crtanja,
   ali mijenja vrijeme gradnje (uvoz je brži od rasterizacije SVG-a).
9. Mockupi su mjereni u stanju prije svoje „Faze 1 — pokret, zvuk, FPS" (2026-12-27). Ta faza ih
   dodatno smiruje (Seasons: bina pop-upa se smiri poslije 1,1 s, prsten bez pulsa, prasak 24
   čestice; Boosters: iskre na T2 / T3 se uklanjaju, kao u igri), pa su brojevi ovdje **gornja
   granica** za te efekte. Kad Faza 2 (kit v1.1, usklađivanje s igrom) završi, jedan krug
   `.\scripts\redesign-bench.ps1` s izmijenjenim efektima potvrdi brojeve (koordinator javlja).
10. **VRAM kompresija** (ETC2 / ASTC) pečenih bina i pejzaža nije mjerena (bina Pip Blossom
    8,1 MB → ~2 MB po procjeni; izgled gradijenta neba provjeriti okom).

## Pitanja za vlasnika

1. **Paralaksa pejzaža u snimku runa (Looks):** pečeni pejzaž (−1,3 ms GPU-a, −34 MB) pomjera
   cijelo krilo, ne svaki od 5 slojeva posebno. Razlika se vidi samo na rubu kadra (±11 dp).
   Može li tako?
2. **Telefon za mjerenje:** na kojem telefonu srednje klase (model) da se izmjeri prije
   puštanja redizajna? Bez toga su brojevi za telefon procjena 2–3× od laptopa.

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
| ![[fps-budzet-godot-ref/journal_detail_idle_page_hidden.jpg\|240]] | ![[fps-budzet-godot-ref/journal_detail_idle_baked_hidden.jpg\|240]] | ![[fps-budzet-godot-ref/looks_stage_baked2_crop.jpg\|240]] |
| detalj, stranica skrivena (4,6) | krug 2: hero pečen + stranica skrivena (4,2) | krug 2: bina pečena u 2 sloja (3,0; 8,1 MB) |

## Povezano

- [[04-experience/_index|Iskustvo]] — roditelj
- [[vizuelni-jezik]] § 9 (budžet animacije) i § 10 (prenos u Godot) — ovaj dokument ih dopunjuje (§ 9 ovdje)
- [[shop-seasons]], [[journal]] — mockupi; `design/ui-redesign/shop-looks/spec.md`, `shop-boosters/spec.md`
- [[05-technical/performanse|performanse]] — bench tabela i pravila 1–20 za animacije
- [[05-technical/godot/greske-katalog|greske-katalog]] #96 (pisanje transforma Controla u `_process`)
