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
ai_sažetak: "Mjerenje u Godotu 4.7 (gl_compatibility, 1080×2400) najtežih efekata redizajna Shopa i Journala prije ugradnje, ≥ 2 tehnike po efektu, naizmjenično × 3 pod opterećenjem: svi efekti staju u budžet ako se pokret radi u vertex shaderu, ekran ispod pop-upa sakrije, a gradnja i prvo crtanje rade unaprijed i po komadima (≤ ~2,5–4,5 ms po frejmu); krug 2: pop-up poslije FPS prolaza 2,0 ms main, smjena sezone u Looksu po komadima 0,1 ms, bina Blossom pečena 38 → 8 MB, Merge Hint tap ~10 ms uz gradnju i prvo crtanje pri ulasku u Shop; krug 3 (poslije faze 2 mockupa): ništa se ne pogoršava, pop-up −0,45 ms GPU-a, Journal +0,2 (pravi sjaj nagrade), a frejm od ~50 ms u Merge Hintu je prva debela draw_line u procesu — pred-crta se; krug 4: zastoj od 20–30 ms ~0,06 s poslije tapa Merge Hinta nije usipanje nego crtanje + swap (drajver) kad se sheet poslije pauze opet crta, i u fazi 1 — uklanja ga samo sheet nacrtan bez pauze (+3,5–8 ms po frejmu dok čeka), pa se u igri mjeri na telefonu; prsten T3 i kristal idu u 2 frejma, a kristal je prvo crtanje teksture cvijeta T3; krug 5: mjerenje na telefonu je jedna komanda (dev scena + debug APK + scripts/phone-perf-run.ps1, dev scena mjeri isto kao laptop skripta), a pečeno nebo i bine idu kao VRAM Compressed + High Quality (ASTC 4×4 na telefonu: ×4 manje memorije bez vidljive razlike; ETC2 pravi trake na sjaju) u veličini koja je višekratnik 4; krug 5c (s prozorom): skupo je prvo crtanje ekrana, ne otvaranje efekta — stranica Journala s detaljem 255–363 ms, bina 180–301 ms, sadržaj pop-upa ~105 ms u jednom frejmu (topao keš shadera skine ~70 ms), a na već nacrtanom ekranu je prvo otvaranje pop-upa ~20 ms i detalja ~13 ms, pa pravilo 14 treba pop-up i prvi prikaz stranice i bine, a detalj ne; S3TC i BPTC na laptopu ne mijenjaju cijenu crtanja ni prvo crtanje, samo memoriju (×4–5); mjerni APK je ponovo izgrađen s popravkom N-08 i provjeren; poslije reviewa kapija čita version/code samo tri Android preseta po imenu (N-03), a mjerni APK ne šalje analitiku (N-08)."
---

# FPS budžet redizajna u Godotu (Shop + Journal)

Roditelj: [[04-experience/_index|Iskustvo]] · budžet i prenos: [[vizuelni-jezik]] § 9–10 ·
mjerenja igre: [[05-technical/performanse|performanse]] · mockupi: [[shop-seasons]], [[shop-looks]],
[[shop-boosters]], [[journal]].
Mockupi: `design/ui-redesign/shop-seasons/`, `shop-looks/`, `shop-boosters/`, `journal/` (spec.md u svakom).
Izmjereno 2026-12-27 na HP laptopu (AMD Radeon iGPU, OpenGL 3.3), **prije ugradnje** — u igri se ništa
ne mijenja; bench je u `game/scripts/dev/redesign_bench*.gd`. **Krug 2** (isti dan, poslije
uvlačenja FPS prolaza igre `claude/game-fps-opt-b656cb`): § 4.1, 5.1–5.2, 6.1, 7.1–7.3, pravila 12–15.
**Krug 3** (2026-12-28, potvrda poslije faze 2 sva 4 mockupa, A/B faza 1 → faza 2): § 12, pravila 16–17,
konačna tabela odmah ispod. **Krug 4** (2026-12-28, Merge Hint: zastoj poslije tapa, prsten T3 i kristal u 2
frejma): § 13, pravila 16–18. **Krug 5** (2026-12-28, komplet za telefon, VRAM kompresija; usred kruga
vlasnik je zabranio prozore): § 14, pravilo 7. **Krug 5c** (2026-12-28/29, opet s prozorom: novi mjerni APK, prvo
crtanje ekrana, cijena crtanja VRAM-a): § 14.2, 14.3, 14.5, pravilo 14.

## Sažetak

### Konačno — poslije faze 2 (krug 3)

| Efekat | Tehnika | GPU ms | main ms | draw | Faza 2 prema fazi 1 (isti krug) |
|---|---|---|---|---|---|
| Seasons lista (3 kartice) | slojevi pečeni, dijelovi = mreža + vertex shader, kreće se kartica u fokusu; inercija kao `TouchScroller` | 4,88–4,92 | 0,68–0,69 | 92 | isto; bez paralakse −5 draw |
| Pop-up sezone | prava livada Homea, **mirna bina** (pretapanje + rast cvijeta, shader bez `TIME`), lista ispod skrivena | 3,64 miruje / 1,94 ulaz–izlaz | 1,69 / 1,61 | 64 / 36 | **−0,45 ms GPU** miruje; ulaz kao Home kartica: −0,8 GPU, −0,5 main |
| Looks — snimak runa | pejzaž pečen, smjena po komadima, pretapanje 0,22 s, bez swisha | 4,75 | 1,59 | 56 | isto (budžet 24 u benchu ništa ne siječe, § 12.4) |
| Looks — bina Pip Blossom | pečena u 2 sloja, front isječen | 2,96 (krug 2) | 0,2–0,4 | 22 | nije ponovo mjereno: faza 2 je ne mijenja (18 latica ≤ 22) |
| Boosters — Merge Hint petlja | pravi kod Arene; T3 kao Arena (prsten + kristal), usipanje / usisavanje na šavu | 3,63 | 0,61 | 58 | isto |
| Boosters — Merge Hint prvo otvaranje | sheet po komadima + prvo crtanje + **trenutak podizanja** pred-crtani pri ulasku u Shop; **prsten T3 i kristal u 2 frejma**, tekstura cvijeta T3 unaprijed (krug 4) | tap ~10 ms (medijan 9,8) | | | frejm od 51–57 ms na 1,00 s nestaje (5 od 6, § 12.3); ostaje jedan frejm od 20–30 ms ~0,06 s poslije tapa u ~pola pokretanja, i u fazi 1 — drajver, ne usipanje (§ 13.1) |
| Journal — stranica | vertex shader; cvijeće stoji, sjaj nagrade = `JournalClaimFx` igre | 4,50 | 0,16 | 80 | +0,2 ms GPU (pravi sjaj nagrade umjesto panela) |
| Journal — okret | `scale.x` + sjena, sljedeća stranica gotova / po komadima; 0,52 s CUBIC IN-OUT | 5,06 / 5,20 | 0,22 / 0,34 | 96 | +0,2 (isti sjaj) |
| Journal — claim / Collect N | `ScatterBurst` iz bazena, bez bljeska i poskoka | 4,30 / 4,38 | 0,47 / 1,20 | 81 / 95 | Collect N −0,3 main |
| Journal — detalj cvijeta | **sheet igre** (0,32 / 0,28 s), hero pečen, stranica ispod skrivena | 4,79 ulaz–izlaz / 4,06 otvoren | 0,21 / 0,16 | 51 / 25 | isto |

Medijan 3 naizmjenična pokretanja po fazi, laptop pod punim opterećenjem; pokretanja u kojima je GPU
dijelio drugi program su izbačena i ponovljena (§ 12). **Faza 2 ne pogoršava nijedan efekat** i ništa
ne treba izbaciti: najteži ekran je okret stranice Journala (5,1–5,2 ms GPU-a na laptopu), sve je ispod
cilja od 5,5 ms (pravilo 11). Frejm od ~50 ms u Merge Hintu je **prva debela linija u procesu**
(`draw_line` sa širinom, 45–50 ms jednom) i nestaje kad se prvi trenutak pred-crta (pravila 16–17).
Frejm od 20–30 ms ~0,06 s poslije tapa Merge Hinta nije trošak faze 2 ni usipanja (krug 4, § 13.1): ima ga
i faza 1, a sav je u crtanju + swapu kad se sheet poslije pauze opet crta. Pouzdano ga uklanja samo sheet
nacrtan bez pauze, što košta 3,5–8 ms po frejmu dok čeka — zato se u igri mjeri na telefonu (pravilo 18).

### Krug 5 — telefon i VRAM (§ 14)

- **Telefon:** kad vlasnik odabere telefon, mjerenje je jedna komanda (`scripts/phone-perf-run.ps1`): debug APK s
  dev scenom kao glavnom, isti efekti i ista tabela kao na laptopu. Dev scena i laptop skripta mjere isto (GPU
  ×1,00–1,05, isti draw u 11 grupa).
- **VRAM:** pečeno nebo, bine i pejzaži kao `VRAM Compressed` + `High Quality` → ASTC 4×4 na telefonu: **×4 manje
  memorije** (bina Blossom 7,6 → 1,9 MB), razlika se ne vidi (56–68 dB). ETC2 (bez High Quality) štedi ×8, ali
  pravi **trake** na sjaju bine i oreolu mjeseca. Peći u veličini koja je višekratnik 4 (inače Godot ASTC sliku
  skalira i zamuti ivice).
- **Prvo crtanje (krug 5c, § 14.2):** skupo je prvo crtanje *ekrana*, ne otvaranje efekta.
  - Prvi frejm stranice Journala s detaljem je 255–363 ms, bine Pip Blossom 180–301 ms, a sadržaja pop-upa sezone
    kad se prvi put pokaže ~105 ms (laptop). Skoro sve je crtanje + swap (drajver), proces ≤ 15 ms.
  - Topao keš shadera skine ~70 ms kod stranice i bine, kod pop-upa ništa.
  - Kad je ekran već nacrtan, prvo otvaranje pop-upa je ~20 ms, a detalja ~13 ms.
  - Zato pravilo 14 treba pop-up i prvi prikaz stranice i bine. Detalj cvijeta ga ne treba. Merge Hint s
    pred-crtanjem: tap ~10 ms i s hladnim kešom.
- **VRAM, cijena crtanja (krug 5c, § 14.3):** na laptopu S3TC i BPTC ne mijenjaju GPU po frejmu (bina, Looks,
  detalj: ±0,1 ms) ni prvo crtanje (u šumu). Smanje samo memoriju pečenih tekstura (×4–5). Telefon (ASTC) čeka.
- **Mjerni APK** je ponovo izgrađen s popravkom N-08. Kod u paketu je provjeren: ima `perf_build` i `phone_perf`
  (§ 14.5).
- **Review (§ 14.5):** kapija čita `version/code` samo iz tri Android preseta po imenu, pa mjerni preset ne blokira
  izdavanje (N-03). Mjerni APK ne šalje analitiku na ključ igre (N-08).

### Krug 1–2 (prije faze 2)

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
u mirnom sheetu još ne postoji. **Krug 3 (§ 12.3):** skupa je prva debela `draw_line` u procesu
(linije oznake, 45–50 ms); pred-crtanje trenutka podizanja je uklanja.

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
   (ne svih 8). Velike pozadine, nebo i bine se uvoze kao **`VRAM Compressed` + `High Quality`** (ASTC 4×4 na
   telefonu, BPTC na desktopu: ×4 manje memorije, razlika se ne vidi), ne kao `VRAM Compressed` bez High
   Quality (ETC2 / S3TC: ×8, ali trake na sjaju i oreolu). Pečena slika ima stranice koje su **višekratnik 4**
   (za ASTC 8×8 višekratnik 8): inače je Godot pri kompresiji dopuni ili skalira (ASTC), a skaliranje zamuti
   ivice (krug 5, § 14.3).
8. **Bez SubViewporta za kadrove i okretanje stranica**, osim ako mjerenje na telefonu pokaže da
   je GPU tijesan (snimak runa: −0,7 ms GPU, +6 MB i složenost; okret stranice snimkom: vidi § 7).
9. **Kratki praskovi (claim, merge) iz bazena** (`ScatterBurst` i sl., prewarm), ne novi čvorovi i
   tweenovi po događaju; razlika je mala po jednom događaju, ali bazen drži broj čvorova stalnim
   i nema `queue_free` talasa poslije „Collect N".
10. **Reduce motion mora zaista zaustaviti petlju** (main pada na ~0,2–0,4 ms): shader uniform,
    `set_process(false)`, bez pisanja u čvorove svaki frejm „da ostanu na mjestu".
11. **Mjerenje na telefonu prije puštanja** (cilj: GPU ≤ 5,5 ms i main + CPU rendera ≤ 6 ms na
    ovom laptopu po ekranu, vidi § 1) — bench se pokreće s `MM_ONLY=<efekat>` na svakom koraku
    prenosa (§ 10.3 vizuelnog jezika, korak 6); na telefonu `scripts/phone-perf-run.ps1` (§ 14.1).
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
    (sjemenka u povlačenju + oznaka — izmjereno u krugu 3, § 12.3). Tap je tada samo `visible = true`.
    Krug 5c (§ 14.2) je izmjerio ostale ekrane. Najskuplje je prvo crtanje **ekrana**: stranica Journala s
    detaljem 255–363 ms, bina Pip Blossom 180–301 ms i sadržaj pop-upa sezone ~105 ms, svaki u jednom frejmu
    (laptop). Na već nacrtanom ekranu prvo otvaranje pop-upa je ~20 ms, a detalja ~13 ms.
    - Pop-up sezone se pred-crta po ovom pravilu.
    - Stranica i bina se prvi put crtaju ispod pokrova (splash ili iza trenutne stranice), ne pred igračem.
      Po komadima, ako se da: koji dio koliko košta, nije mjereno (§ 10 tačka 6).
    - Detalj cvijeta ne treba pred-crtanje.
15. **Merge Hint (Boosters):** zavisnosti (atlas Munchera, pečene sjemenke) već grije stranica
    Arene u pozadini huba — Merge Hint ih samo provjeri, a `ensure` / `request_atlas` zove kao
    rezervu. Sheet se gradi i prvi put crta **pri ulasku u Shop** (ili prvom prikazu Boosters taba),
    u mirnim frejmovima, po pravilima 12 i 14 — ne pri startu huba i ne na tap (§ 6.1).
16. **Pred-crtanje vrijedi samo ako se dio stvarno nacrta.** Godot ne crta `CanvasItem` s
    `modulate.a` ≈ 0 ni dio van `clip_contents` roditelja: `MergeHintMark` (alfa 0 dok nema mete) u
    krugu 2 je bio „pred-crtan", a nije. Pred-crtati **stanje prvog trenutka** (oznaka vidljiva na meti,
    sjemenka u ruci, prsten para, prsten T3, kristal), **jedan trenutak po frejmu** ispod pokrova, pa
    ga vratiti (§ 12.3). Trenutak skuplji od ~6 ms dijeli se na više frejmova: prsten T3 i kristal idu u
    **2 frejma** (krug 4, § 13.2). Prsten T3 je ~2 ms CPU-a,
    a kristal je skoro sav prvo učitavanje teksture cvijeta T3 (~9 ms): tekstura se učita unaprijed
    (`FlowerAssets.prefetch`, hub to već radi za roster pri startu), pa je kristal ~2,5 ms.
17. **Prva debela linija u procesu košta 45–50 ms** na ovom laptopu: prvi `draw_line(…, width, …)`,
    s antialiasingom ili bez; `draw_circle` nije okidač (§ 12.3, proba obrnutim redom). Plaća se jednom
    po procesu, na mjestu gdje se prva debela linija nacrta. U benchu je to bilo prvo podizanje
    sjemenke (oznaka Merge Hinta). U igri debele linije crtaju i drugi ekrani, pa je trošak možda već
    plaćen ranije — gdje tačno, nije mjereno (§ 10 tačka 11). Ako padne usred ekrana, jedna debela
    linija nacrtana jednom ispod splash ekrana ili pokrova ga sakrije. Izmjereno u krugu 4 (§ 13.3): jedna
    debela linija u frejmu pri startu procesa (tada 94–109 ms) spusti trenutak oznake s 58–92 na 10–43 ms
    (isti period).
18. **Prvi frejmovi poslije pauze.** Sheet koji je pred-crtan pa sakriven (pravilo 14), kad se opet
    pokaže, 3–13 frejmova kasnije može imati jedan frejm od 20–30 ms na laptopu, sav u crtanju + swapu
    (drajver; GDScript i proces < 1 ms), i ispod pokrova. Ne zavisi od usipanja, pokrova ni faze, a
    javlja se u ~pola pokretanja, zavisno od stanja laptopa (§ 13.1). Uklanja ga samo sheet koji ostane
    nacrtan bez pauze, a to košta 3,5–8 ms po frejmu dok čeka — u igri ne. Zato se sheet pokaže u
    frejmu tapa (kao sada), a prvi frejmovi otvaranja se mjere na telefonu. Tek ako su tamo > 33 ms,
    sheet se crta ispod pokrova dok je Boosters tab miran na ekranu (i samo tada).

## 10. Šta ostaje otvoreno

1. **Mjerenje na pravom telefonu.** Sve ovdje je laptop + procjena (§ 1). ~~Bench je `SceneTree`
   skripta (`-s`), pa na Androidu ne radi kako jeste.~~ Krug 5 (§ 14.1): dev scena, debug APK i
   `scripts/phone-perf-run.ps1` su gotovi, scena mjeri isto kao laptop skripta. Mjerni APK je ponovo
   izgrađen s popravkom N-08 (2026-12-28 16:44) i provjeren (§ 14.5). Čeka se izbor telefona (pitanje 2). Emulator na ovom laptopu nije mjerodavan za GPU.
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
5. **Merge Hint: jedan frejm od 51–83 ms u 1. sekundi petlje** — riješeno u krugu 3 (§ 12.3):
   uzrok je prva debela `draw_line` u procesu (oznaka `MergeHintMark`), a pred-crtanje trenutka
   podizanja ga uklanja (5 od 6 pokretanja). Za igru ostaje tačka 11. Kasniji događaji petlje
   (T3, usisavanje) u toploj petlji ne prave zastoj (§ 12.2).
6. ~~**Prvo crtanje drugih ekrana redizajna** (pop-up sezone, detalj cvijeta, bina skina) nije
   mjereno odvojeno.~~ Krug 5c (§ 14.2): izmjereno s hladnim i toplim kešom shadera × 3. Pravilo 14 treba
   pop-up i prvi prikaz stranice Journala i bine, a detalj cvijeta ne. Ostaje:
   - koji dio prvog crtanja stranice i bine koliko košta, i može li se podijeliti po frejmovima (pravilo 12);
   - isto na telefonu.
7. **Bine ostalih skinova** nisu mjerene (samo Pip Blossom, jedina s punom umjetnošću na
   ui-art grani); pravilo 7 važi za sve.
8. Bench mjeri tehnike na **umjetnosti iz ui-art grane rasterizovanoj u bench-u** (keš u
   `user://rb_cache`); u igri će teksture biti uvezene (`.import`), što ne mijenja cijenu crtanja,
   ali mijenja vrijeme gradnje (uvoz je brži od rasterizacije SVG-a).
9. ~~Mockupi su mjereni prije svojih faza 1–2.~~ Krug 3 (§ 12) je izmjerio efekte poslije faze 2
   (A/B s ponašanjem kruga 2 u istom krugu): ništa se ne pogoršava, pop-up −0,45–0,8 ms GPU-a,
   Journal +0,2 (pravi sjaj nagrade). Konačna tabela je na vrhu sažetka.
10. ~~**VRAM kompresija** (ETC2 / ASTC) pečenih bina i pejzaža nije mjerena.~~ Krug 5 (§ 14.3): memorija i
    izgled izmjereni — ASTC 4×4 (`High Quality`) ×4 bez vidljive razlike, ETC2 trake na sjaju; pravilo 7.
    Slike za ocjenu okom su u § 14.3 (pitanje 3). **Cijena crtanja** na laptopu (krug 5c, § 14.3): S3TC i
    BPTC ne mijenjaju GPU po frejmu ni prvo crtanje, samo memoriju. Telefon (ASTC / ETC2) čeka.
11. **Prva debela linija u igri** (pravilo 17): gdje igra prvi put crta `draw_line` sa širinom i koliko
    to košta na telefonu, nije mjereno. Debele linije crtaju npr. `endless_button_face.gd`,
    `shop_card.gd`, `shop_buy_button.gd`, `upgrade_card.gd`. Ako prva padne usred ekrana (npr. prvi
    ulazak u Shop), jedan frejm ispod splash ekrana s jednom debelom linijom je sakrije. Kandidat za
    FPS sesiju igre; isto pitanje važi za druge „prve varijante" crtanja.
12. **Merge Hint, zastoj ~0,06 s poslije tapa** (krug 4, § 13.1): nije usipanje ni faza 2 — ima ga i
    faza 1 (krug 3 je brojao samo > 25 ms). Sav je u crtanju + swapu, 3–13 frejmova poslije nastavka
    crtanja sheeta poslije pauze (29 od 56 pokretanja ≥ 19 ms). Pouzdano ga uklanja samo sheet nacrtan bez pauze
    (2 od 21), uz +3,5–8 ms po frejmu dok čeka. Tačan uzrok u drajveru nije dokazan (treba GPU alat s
    prozorom). Otvoreno: prvi frejm otvaranja izmjeriti na telefonu (pravilo 18). Prsten T3 i kristal
    su izmjereni u 2 frejma (§ 13.2).

## Pitanja za vlasnika

1. **Paralaksa pejzaža u snimku runa (Looks):** pečeni pejzaž (−1,3 ms GPU-a, −34 MB) pomjera
   cijelo krilo, ne svaki od 5 slojeva posebno. Razlika se vidi samo na rubu kadra (±11 dp).
   Može li tako?
2. **Telefon za mjerenje:** na kojem telefonu srednje klase (model) da se izmjeri prije
   puštanja redizajna? Bez toga su brojevi za telefon procjena 2–3× od laptopa. Mjerenje je spremno
   (§ 14.1): telefon na USB, debugging uključen, ekran upaljen — oko 30–40 min.
3. **VRAM, ocjena okom (§ 14.3):** pogledaj 5 slika (gore format, dolje razlika ×8). Prijedlog je ASTC 4×4
   (`High Quality`) za sve pečeno. Može li ASTC 8×8 (×16 manje memorije) za pejzaže kartica, gdje je razlika
   mala, a ASTC 4×4 za bine sa sjajem?
4. ~~**Prozor za mjerenje:** prvo crtanje ekrana (§ 14.2), cijena crtanja kompresovanih tekstura i novi build
   mjernog APK-a (§ 14.5) traže prozor van ekrana i Gradle. Kad smije?~~ Riješeno: vlasnik je opet dozvolio
   prozore 2026-12-28. Sve troje je urađeno u krugu 5c (Gradle i export pri ≥ 2,5 GB slobodnog RAM-a, Godot
   uz čuvara laptopa).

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

## 12. Krug 3 — potvrda poslije faze 2 (2026-12-28)

Faza 2 je gotova u sva 4 mockupa: pokret i zvuk sada kopiraju igru (`UiMotion`, `TouchScroller`,
Arena, `SheetSlide`, `JournalClaimFx`). Bench je usklađen s njom (§ 12.1), a ponašanje kruga 2 je
ostalo iza prekidača `MM_PHASE=1`, pa je svaka razlika izmjerena A/B u istom krugu.

- 3 kruga naizmjenično (1 → 2, 2 → 1, 1 → 2), svaki krug 4 procesa po fazi (lista + pop-up, Looks,
  Merge Hint petlja, Journal), `-Reps 1`, umjetnost iz ui-art grane, `APPDATA` = scratch.
- Laptop je cijelo vrijeme bio na 100 % CPU-a (2–8 drugih Godot procesa, ~9 sesija).
- **Pokretanja u kojima je GPU dijelio drugi program su izbačena** (`--max-empty-gpu 2.0`): prazan
  ekran istog procesa tada pokaže 2,8–42 ms umjesto ~1,1, a svi efekti u tom procesu +3 ms. Bilo ih
  je 4 od 29 (Journal faza 1 u krugovima 1 i 2, Looks faza 2 u krugu 2, jedno dopunsko). Za njih je
  urađen 4. krug, pa svaka faza ima ≥ 3 čista pokretanja.
- **p95 i broj frejmova > 16,7 ms ovdje ne porede faze.** Kad je laptop zagušen, spor je cijeli
  proces, i prazan ekran (prosjek praznog ekrana 8,8 ms u jednom procesu, 2,3 u drugom). Faze se
  porede po GPU-u, glavnoj petlji i draw pozivima; jednokratni zastoji ciljanim mjerenjem (§ 12.3).

### 12.1 Šta je bench promijenio (usklađeno s fazom 2)

Izvor za svaku stavku: odjeljak „Pokret, zvuk i FPS" u [[shop-seasons]], [[shop-looks]],
[[shop-boosters]], [[journal]] (faza 2, vrhovi grana `cf511cb`, `3a47155`, `f21ca50`, `a21a024`) i
kod igre koji mockup sad kopira. Isti case i varijante kao u krugu 1–2; prekidač `MM_PHASE`
(`1` = stanje kruga 2, podrazumijevano `2`) bira fazu, pa A/B ide po procesima.

| Efekat | Faza 1 (krug 1–2) | Faza 2 (krug 3) |
|---|---|---|
| Seasons lista | lijepljenje po kartici 0,36 s; paralaksa 3 sloja (24 / 4 / 4 px); boja stranice po sezoni | inercija kao `TouchScroller` (v·e^(−4,5t)), lista klizi cijelih 0,9 s; **bez paralakse**; stranica mirna `#FBEDD7`. Ambijent kartice u fokusu (≤ 24) i njihanje isti |
| Pop-up sezone | 9 latica preko polja; prsten pod cvijetom pulsira 1,6 s; bina: 2 zrake koje se vrte, prsten zvjezdica, 15 iskrica, 5 latica; ulaz 0,38 s, RM odmah | polje = ambijent + njihanje + Pip; **prsten stoji**; bina = pretapanje dvije pozadine 0,22 s CUBIC IN-OUT + rast cvijeta 0,42 s BACK (shader bez `TIME`); ulaz kao Home kartica → polje 0,56 s CUBIC IN-OUT, izlaz 0,44 s, ladica i natpisi u 0,60–0,92 ulaza (+16 px), RM = isti put × 0,55 |
| Looks — snimak runa | ≤ 15 živih dijelova po krilu (≤ 30); swish iza Pipa; pretapanje pejzaža 0,5 s (oba blijede) | pejzaž dobija **24 − ambijent staze** te sezone, naizmjenično lijevo / desno krilo (`clip.js`); **bez swisha**; pretapanje **0,22 s**, stari pejzaž stoji (alfa 1, čestice stanu) dok se novi pretapa. U benchu: staza 10–14, pejzaž 0–7 živih dijelova po krilu, ukupno 13–20 po sezoni (u logu `looks čestice …`) |
| Looks — bina Blossom | 18 latica | isto (≤ 22 živa dijela; prasak kupovine nije bio u benchu) |
| Merge Hint | 8 iskri na T2; T3: 12 iskri + krug svjetla, T3 čip leti 0,6 s; veo na šavu petlje | **bez iskri i bljeska**; T3 kao Arena: čip odmah ode, prsten 260 px (0,22 s) + kristal `ArenaVacuumFly` 0,52 s CUBIC IN u ugao; šav = **usipanje** (`play_pour_in`, razmak 0,04 s) i **usisavanje** 0,9 s prije kraja (`ArenaVacuumFly`, 0,38 s, razmak 0,05 s); Muncher blijedi 0,3 s na šavu, zalogaj koji ne stiže ne počinje (`m_doze`); prst ulazi 0,55 s |
| Journal — stranica | cvijeće na karticama i ★3 cvijet u baneru se njišu; sjaj nagrade = panel, alfa 1,6 s | cvijeće **stoji**; nagrada = **pravi shader igre** `JournalClaimFx.SHADER_CODE` (sjaj 1,2 s, tamnozlatna ivica, 4 iskre na uglovima, pomak faze po cvijetu) + crtež koji zatitra svakih 2,4 s (5°, 0,5 s; vertex shader) |
| Journal — okret | smoothstep; RM = pretapanje 0,16 s | 0,52 s CUBIC IN-OUT; RM = isti okret × 0,55 (0,29 s) |
| Journal — nagrada / Collect N | bljesak i poskok kartice, „+60", prsten, iskre, 6 coina; Collect N razmak 0,14 s, 3 coina po cvijetu | bez bljeska, poskoka i „+60"; pilula i sjaj nestanu odmah; prsten + 8 iskri, crtež 1,18; 6 coina (`ScatterBurst`); Collect N razmak **0,09 s**, **4** coina po cvijetu (≤ 24 u zraku); RM: 1 coin |
| Journal — detalj | FLIP cvijeta 0,34 s, kartica 46 px + fade 0,32 s, 7 stavki jedna po jedna; cvijet diše i njiše se | **sheet igre**: 2 frejma ispod ekrana, pa odozdo 0,32 s CUBIC OUT, zastor 0,2 s; zatvaranje 0,28 s CUBIC IN; cvijet stoji; hero zadržava 16 čestica; RM odmah |

Headless provjera (`redesign_bench_check.gd`) sad zove `phase_check()` svakog efekta: u fazi 2 pada
ako se vrati paralaksa, latica / zraka / iskrica u pop-upu, swish ili pejzaž + staza preko 24, iskre /
bljesak / veo u Merge Hintu (i traži da T3 prsten i usisavanje stvarno krenu), njihanje u Journalu ili
sjaj nagrade koji nije shader igre.

### 12.2 Rezultat: faza 1 → faza 2 (medijan, isti krug)

| Efekat (case / varijanta) | GPU ms | main ms | draw | Zaključak |
|---|---|---|---|---|
| Seasons lista, skrol (`shader`) | 4,90 → 4,92 | 0,67 → 0,69 | 97 → 92 | isto; bez paralakse −5 draw |
| Seasons lista, fokus (`shader_focus`) | 4,90 → 4,88 | 0,66 → 0,68 | 97 → 92 | isto |
| Seasons lista, Reduce motion | 4,88 → 4,90 | 0,38 → 0,67 | 101 → 92 | u fazi 2 lista i uz RM klizi (inercija igre), pa main kao bez RM |
| Pop-up miruje, bina `shader` | 4,09 → **3,64** | 1,80 → 1,69 | 65 → 64 | −0,45 ms GPU: bez latica preko polja, zraka i iskrica |
| Pop-up miruje, bina `nodes` | 3,76 → 3,67 | 1,98 → **1,61** | 90 → 65 | bina bez zraka / iskrica / latica: −0,4 main, −25 draw |
| Pop-up, igra (tap svakih 1,1 s, `shader`) | 4,13 → 3,59 | 1,74 → 1,67 | 68 → 67 | |
| Pop-up ulaz / izlaz (`prebuilt`) | 2,73 → **1,94** | 2,10 → **1,61** | 69 → 36 | put kao Home kartica → polje, ladica tek u 0,60–0,92 ulaza |
| Looks snimak runa (`baked_shader`) | 4,79 → 4,75 | 1,51 → 1,59 | 57 → 56 | isto |
| Looks snimak runa (`layers_shader`) | 6,25 → 6,16 | 1,56 → 1,60 | 63 → 62 | isto |
| Looks smjena sezone (`prepared_fine`) | 4,82 → 4,76 | 1,71 → 1,66 | 57 → 57 | isto; pretapanje 0,22 s umjesto 0,5 |
| Merge Hint petlja (`real`) | 3,67 → 3,63 | 0,62 → 0,61 | 60 → 58 | isto; T3 i usisavanje u toploj petlji bez zastoja |
| Merge Hint petlja (`one_draw`) | 3,64 → 3,64 | 1,22 → 1,24 | 59 → 58 | isto |
| Merge Hint, Reduce motion | 3,70 → 3,67 | 0,30 → 0,31 | 71 → 70 | |
| Journal stranica (`shader`) | 4,29 → 4,50 | 0,17 → 0,16 | 80 → 80 | +0,2 ms GPU: sjaj nagrade je pravi `JournalClaimFx` (392 × 547 px) umjesto panela |
| Journal stranica (`process`) | 4,32 → 4,56 | 0,65 → 0,57 | 82 → 82 | |
| Journal okret (`scale_prebuilt`) | 4,86 → 5,06 | 0,21 → 0,22 | 95 → 96 | +0,2 (isti sjaj) |
| Journal okret (`scale_chunked`) | 4,80 → 5,20 | 0,28 → 0,34 | 95 → 96 | |
| Journal claim (`pool`) | 4,33 → 4,30 | 0,55 → 0,47 | 83 → 81 | bez bljeska, poskoka i „+60" |
| Journal Collect N (`pool`) | 4,40 → 4,38 | 1,51 → **1,20** | 103 → 95 | −0,3 main |
| Journal detalj ulaz / izlaz (`baked_hide`) | 4,71 → 4,79 | 0,22 → 0,21 | 46 → 51 | sheet igre umjesto FLIP-a: isto |
| Journal detalj otvoren (`baked_hidden`) | 4,10 → 4,06 | 0,16 → 0,16 | 25 → 25 | isto |
| Journal detalj otvoren, stranica ispod (`sway_shader`) | 7,36 → 7,65 | 0,18 → 0,16 | 94 → 94 | i dalje ne smije (pravilo 5) |

Faza 1 u krugu 3 je isto ponašanje kao krug 2, izmjereno dan kasnije: GPU je 0,1–0,5 ms niži nego u
krugu 2 (npr. lista 5,07 → 4,90, Looks 5,33 → 4,79, Merge Hint 3,88 → 3,67), jer su pokretanja sa
zauzetim GPU-om sada izbačena. Zato se faza 2 poredi samo s fazom 1 istog kruga.

Sirovo: `redesign_bench_report.py --runs <faza 1> --runs-b <faza 2> --labels "faza 1" "faza 2"
--max-empty-gpu 2.0` (scratch, nije u repou; postupak u § 12.4).

### 12.3 Merge Hint: frejm od 51–57 ms na 1,00 s (prvo podizanje sjemenke)

Svjež proces, hladan keš (atlas Munchera + pečenje sjemenki), sheet građen po komadima i pred-crtan
ispod pokrova (krug 2: `prebuilt_drawn_split`). Nova varijanta `prebuilt_drawn_lift` poslije toga
pred-crta i **stanje prvog trenutka**, jedan po frejmu ispod pokrova: oznaka `MergeHintMark` vidljiva
na meti, sjemenka u ruci (`_begin_drag`), prsten para (`pulse_highlight`), u fazi 2 i prsten T3 +
kristal (`ArenaVacuumFly`); pa sve vrati. 3 kruga × 2 faze × 2 varijante, naizmjenično.

| | faza 1 | faza 2 |
|---|---|---|
| split: frejm na 1,00 s | 51 / 52 / 51 ms (3 od 3) | 57 / 53 / 51 ms (3 od 3) |
| **lift: frejm na 1,00 s** | — / 61 / — (1 od 3) | — / — / — (0 od 3) |
| frejm tapa, split / lift | 7,0–10,0 / 8,5–9,3 ms | 8,7–9,6 / 6,5–9,5 ms |
| pred-crtanje: trenutak „oznaka MergeHintMark" | 46–50 ms | 43–48 ms |
| pred-crtanje: trenutak „prsten T3 + kristal" | — | 9,9–13,4 ms |
| novi frejm na 0,06 s (početak usipanja) | 0 od 6 (prag > 25 ms; krug 4: 22–26 ms i ovdje) | 26–27 ms, 3 od 6 |

Jedno pokretanje faze 2 (lift, krug 1) je imalo 4 zastoja razbacana po prozoru (41–77 ms na
0,20–1,10 s), ne na 1,00 s — to je opterećenje laptopa. Jedno pokretanje faze 2 je imalo i frejm
prije tapa od 246 ms: prvo pečenje `ArenaChipBake` (§ 10 tačka 4).

**Uzrok je prva debela linija u procesu.** Oznaka se crta debelim linijama i krugovima
(`UiShopV2.draw_merge_hint`, linija 18 px). Proba `MM_HINT_PROBE` crta ispod pokrova, prije oznake,
tri mala čvora, svaki u svom frejmu:

| Redoslijed probe | 1. | 2. | 3. | oznaka poslije |
|---|---|---|---|---|
| AA linija 18 px → linija bez AA → krug | **50,5** | 3,3 | 7,0 | 8,2 ms |
| krug → linija bez AA → AA linija | 6,2 | **45,0** | 6,5 | 5,0 ms |

Prvi `draw_line` sa širinom, s antialiasingom ili bez, košta 45–50 ms jednom po procesu; `draw_circle`
ne. Najvjerovatnije je to prvo kompajliranje varijante canvas shadera u gl_compatibility (drajver
AMD-a) — nije dokazano, a na telefonu (keš shadera drajvera) može biti drugačije.

**Za igru:**

1. Trošak se plaća jednom po procesu, gdje god se prva debela linija nacrta. U igri debele linije
   crtaju i drugi ekrani, pa je možda već plaćen prije Merge Hinta — gdje tačno, nije mjereno
   (§ 10 tačka 11, pravilo 17).
2. Pred-crtanje trenutka (lift) i dalje vrijedi za Merge Hint (pravilo 16): **jedan trenutak po
   frejmu**, a prsten T3 i kristal u **dva** frejma (zajedno 10–13 ms, iznad pravila 12).
3. Početak usipanja u fazi 2 (frejm od 26–27 ms na 0,06 s): 13 sjemenki se sakrije i pojavi u skali
   0,6 jedna za drugom (`play_pour_in`); `_art` se ne gradi ponovo, pa uzrok nije gradnja čvora.
   Nije dalje istraženo; prijedlog je i početak usipanja pred-crtati jednom (§ 10 tačka 12).
   **Krug 4 (§ 13.1): nije usipanje** — isti frejm ima i faza 1, a sav je u crtanju + swapu.

### 12.4 Alati kruga 3

- **`MM_PHASE=1|2`** (podrazumijevano 2): prekidač u `redesign_bench_kit.gd` (`KIT.phase()`,
  `KIT.p2()`); svaki efekat ima obje putanje, a info svakog mjerenja počinje s „faza N".
- **`phase_check()`** u svakom efektu; `redesign_bench_check.gd` ga zove poslije frejmova i pada ako
  se u fazi 2 vrati nešto izbačeno (§ 12.1). Headless provjera obje faze: 102 kombinacije, 48
  frejmova, s umjetnošću — **OK**.
- **`redesign_bench_report.py --runs-b … --labels "faza 1" "faza 2"`**: A/B tabela (GPU, omjer, main,
  p95, > 16,7, > 33, draw, CPU sistema, drugi Godot). **`--max-empty-gpu MS`** izbaci pokretanje
  čiji prazan ekran pokazuje zauzet GPU (i ispiše koje).
- **`prebuilt_drawn_lift`** (`hint_open`) i **`MM_HINT_PROBE=1|2`** (proba prvog crtanja, § 12.3).
- Looks piše budžet čestica po sezoni u log (`looks čestice (faza N, staza + pejzaž lijevo /
  desno)`): staza 10–14, pejzaž 0–7 po krilu, ukupno 13–20. Budžet 24 u benchu ništa ne siječe;
  mockup je u fazi 1 imao do 27, jer ima više živih dijelova pejzaža. Razlika je nekoliko malih
  četvorouglova u istom vertex shaderu, ispod šuma mjerenja.

Postupak (jedan Godot u isto vrijeme, tiho):

```powershell
$env:MM_PHASE = "1"   # pa isto sa "2", naizmjenično
.\scripts\redesign-bench.ps1 -Groups "empty,list_scroll,list_focus,popup_idle,popup_play,popup_open","empty,looks_run,looks_switch","empty,hint_loop","empty,journal" -Reps 1 -Secs "1.0" -ArtDir <ui-art>\design\ui-redesign\art -Out <run>
$env:MM_HINT_COLD = "1"   # prvo otvaranje: svaka varijanta svoj proces
.\scripts\redesign-bench.ps1 -Groups "hint_open" -Variants "prebuilt_drawn_lift" -Reps 1 -ArtDir <ui-art>\design\ui-redesign\art -Out <run> -Shots
```

Slike faze 2 (snimci bencha, kao § 11):

| | | |
|---|---|---|
| ![[fps-budzet-godot-ref/popup_idle_shader_p2.jpg\|240]] | ![[fps-budzet-godot-ref/journal_idle_shader_p2.jpg\|240]] | ![[fps-budzet-godot-ref/hint_loop_real_p2.jpg\|240]] |
| pop-up, mirna bina (3,64 ms GPU) | Journal, sjaj nagrade = `JournalClaimFx` (4,50) | Merge Hint petlja, faza 2 (3,63) |

## 13. Krug 4 — Merge Hint: zastoj poslije tapa i T3 u 2 frejma (2026-12-28)

Krug 3 je ostavio dva otvorena nalaza (§ 12.3):

- frejm od 26–27 ms na ~0,06 s poslije tapa;
- trenutak „prsten T3 + kristal" od 10–13 ms u pred-crtanju.

Postupak je isti kao u § 12.3: svjež proces, hladan keš, varijanta `prebuilt_drawn_lift`, faza 2 (dio i
faza 1). Svako pokretanje je svoj proces, a kraci idu naizmjenično.

- 94 pokretanja u 11 serija; u svakoj seriji svaki krak ≥ 3 puta (osim kontrola od 2).
- Uz svako pokretanje zabilježeni su CPU bench procesa i broj drugih Godot procesa.
- Laptop je cijelu noć bio pod punim opterećenjem (0–4 druga Godot procesa, 3 druge sesije), pa se
  brojevi porede samo unutar iste serije.

### 13.1 Zastoj ~0,06 s poslije tapa: crtanje + swap, ne usipanje

**Mjerenje po koracima.** Za svaki frejm u prvih 0,5 s poslije tapa bench bilježi koliko traje skripta
bencha i kako se frejm dijeli:

- proces: `process_frame` → `frame_pre_draw`, tu su i `_draw` i učitavanja;
- crtanje + swap: `frame_pre_draw` → `frame_post_draw`, tj. render, drajver i `SwapBuffers`;
- ostalo;
- GPU tajmer viewporta.

Bilježe se i događaji: broj vidljivih sjemenki, alfa Munchera, prst i reset petlje.

| Frejm na ~0,06 s (primjeri) | ukupno | skripta | proces | **crtanje + swap** | ostalo | GPU |
|---|---|---|---|---|---|---|
| faza 2 | 30,1 | 0,2 | 0,5 | **29,5** | 0,1 | 4,8 |
| faza 1 | 24,9 | 0,2 | 0,4 | **24,4** | 0,1 | 5,2 |
| faza 2 | 23,9 | 0,2 | 0,5 | **23,3** | 0,2 | 4,8 |

- **Cijeli zastoj je u crtanju + swapu.** GDScript i proces ostaju ispod 1 ms, a GPU tajmer viewporta
  pokazuje samo 4–6 ms. Dakle radi drajver na CPU strani, ili CPU čeka GPU u swapu.
- **Isti frejm ima i faza 1** (22–26 ms, 5 od 8 pokretanja), gdje usipanja nema. Krug 3 je brojao samo
  frejmove > 25 ms, pa ga je u fazi 1 promašio (ispravljeno u § 12.3 i § 10 tačka 12).
- Pada 3–13 frejmova poslije prvog crtanja sheeta poslije pauze, ne u frejmu tapa.

**Eksperimenti** (`MM_HINT_TAP_EXP`). Mjeri se najduži frejm koji počinje 0,04–0,10 s poslije tapa:

| Krak | pokretanja | frejm ≥ 19 ms | medijan najdužeg |
|---|---|---|---|
| osnova: pred-crtan, sakriven ~1,6 s, pokazan na tap (sve serije, obje faze) | 56 | **29** | 19,6 ms |
| bez reseta petlje na tap (`noreset`, faza 1) | 2 | 1 | — |
| pokrov ostaje 0,15 s poslije tapa, sheet se crta ispod (`keepcover`) | 3 | 1 (+1 na 0,135 s) | 10,4 ms |
| nacrtan još 0,3 s poslije pred-crtanja, pa sakriven (`hold`) | 4 | 0 (osnova te serije isto 0 od 4) | 6,9 ms |
| ponovo ispod pokrova 0,3 s prije tapa (`rewarm`) | 8 | 2 | 7,5 ms |
| **bez pauze**: nacrtan ispod pokrova od pred-crtanja do tapa (`keepdrawn`) | 21 | **2** | **5,6 ms** |

Zaključak:

- **Nije usipanje** (frejm je isti bez reseta petlje i u fazi 1) i **nije skidanje pokrova**: s
  `keepcover` se zastoj desi i ispod pokrova.
- **Okidač je nastavak crtanja sheeta poslije pauze.**
  - S `rewarm` zastoj padne ispod pokrova, 3.–13. frejm poslije ponovnog prikaza (12,7–32,3 ms, 5 od
    8). Poslije tapa ga ipak ostane u 2 od 8, pa nije pouzdan.
  - Kad se sheet crta bez pauze (`keepdrawn`), zastoj ostaje u 2 od 21. Jedan od njih (85 ms) se
    poklopio sa startom dva Godot procesa drugih sesija.
- **Učestalost zavisi od stanja laptopa:**
  - rano u noći 13 od 16;
  - u jednoj kasnijoj seriji 0 od 8 (`tap_base`, `tap_hold`);
  - u zadnjim serijama 8 od 18.
  Najvjerovatnije drajver ili Windows (WDDM) iznova priprema resurse sheeta poslije pauze, a CPU to
  plati čekanjem u swapu kad se red frejmova napuni. Nije dokazano: za to treba GPU alat s prozorom.

**Cijena „bez pauze".** Sheet nacrtan ispod pokrova košta svaki frejm dok čeka. Prazan frejm prije tapa
tada ima medijan 4,7–9,4 ms umjesto 0,9–1,4 (+3,5–8 ms). Zato to u igri nije rješenje za čekanje od
nekoliko sekundi ili minuta.

### 13.2 Prsten T3 i kristal u 2 frejma

Prekidač `MM_HINT_T3_SPLIT`:

- `0` = jedan trenutak, kao u krugu 3;
- `1` = prsten T3 u jednom frejmu, kristal (+ usisana sjemenka) u sljedećem;
- `2` = još i učitavanje teksture cvijeta T3 (`FlowerAssets.get_texture`) u svom frejmu.

Uz to, `MM_HINT_PREFETCH=1` radi isto što i hub igre pri startu: `FlowerAssets.prefetch_rosters()`
učitava T3 cvijeće svih sezona u pozadinskom threadu (0,19–0,34 s).

Frejm trenutka sadrži i cijeli sheet nacrtan ispod pokrova (4–11 ms crtanja + swapa, a pod opterećenjem
i 20+). Zato je vlastiti trošak trenutka **proces** tog frejma (CPU: `_draw`, učitavanje). Ista serija,
naizmjenično, 3 po kraku:

| Trenutak: proces (frejm), ms | `0` jedan frejm | `1` dva frejma | `2` tri frejma | `2` + prefetch (kao igra) |
|---|---|---|---|---|
| prsten T3 + kristal | **9,2–10,0** (14,6–16,5) | — | — | — |
| prsten T3 | — | 1,9–2,7 (8,1–13,3) | 2,2–2,6 | 1,8–2,4 (8,8–21,3) |
| tekstura cvijeta T3 | — | — | **6,4–9,8**, od toga poziv 4,3–7,4 | **1,5–1,9**, poziv 0,1 |
| kristal T3 + usisana sjemenka | — | **8,9–11,6** (17,4–26,9) | 1,4–4,5 | **2,2–2,6** (9,8–14,0) |
| za poređenje: sjemenka u ruci / prsten para / oznaka | 1,6–3,4 | 1,7–4,3 | 1,9–6,1 | 1,7–5,9 |

Šire (sve serije, frejm cijelog trenutka, medijan):

- jedan frejm „prsten T3 + kristal": 11,0 ms (n 14);
- u 2 frejma: prsten T3 6,0 (n 20), kristal 12,2 (n 20);
- isti krug A/B 4 + 4: najgori trenutak (bez oznake) 13,4 → 11,1 ms.

Šta to znači:

- **Prsten T3 je jeftin** (~2 ms CPU-a). **Kristal je skoro sav prvo učitavanje teksture cvijeta T3**
  (sinhroni `load()` uvezenog SVG-a, 4–7 ms poziva + ostatak u procesu).
- **Sa učitavanjem unaprijed (kao igra) kristal košta koliko i ostali trenuci** (2,2–2,6 ms
  CPU-a), a tekstura 0,1 ms. Podjela na 2 frejma sama spusti najgori frejm samo ~2 ms. Pravi dobitak
  je tekstura unaprijed: ~9 → ~2,5 ms CPU-a u frejmu kristala.
- **Izgled je isti:**
  - Vraćanje poslije pred-crtanja je „čisto" u svih 87 pokretanja koja ga provjeravaju (sjemenka u
    povlačenju, puls, oznaka, ostaci `ArenaVacuumFly` / prstena; `_lift_leftovers`).
  - Završni snimci (2 frejma prema 1 frejmu) razlikuju se 0,12–0,30 % piksela. Dva snimka iste
    postavke razlikuju se 0,00–0,28 %, samo u području koje se animira (vrijeme snimka).

### 13.3 Prva debela linija pri startu (`MM_HINT_LINE_BOOT`)

Jedan čvor s debelom `draw_line` se crta jedan frejm pri startu procesa, prije Merge Hinta. To je kao
predloženi frejm ispod splash ekrana iz pravila 17.

| | bez (`0`) | s linijom pri startu (`1`) |
|---|---|---|
| frejm pri startu | — | 72–138 ms, jednom (n 59; 94–109 u seriji A/B) |
| trenutak „oznaka MergeHintMark", serija A/B (isti period) | 58–92 ms (n 8) | **10–43** ms (n 4) |
| isto, ranije serije (bez: diag / exp; s: t3 / tap) | 50,2 (41–67, n 14) | **7,8** (5,4–17,9, n 24) |

Ovo potvrđuje pravilo 17: trošak se plaća jednom po procesu i može se pomjeriti na start. Na zastoj
poslije tapa nema uticaja (javlja se jednako često s linijom i bez nje).

### 13.4 Za igru

1. **Prsten T3 i kristal u 2 frejma, s teksturom cvijeta T3 unaprijed.**
   - Prije pred-crtanja kristala tekstura mora biti učitana (`FlowerAssets.prefetch([tip], 3)` u
     pozadini) ili bar dohvaćena u svom frejmu (`FlowerAssets.get_texture`).
   - Hub već zove `FlowerAssets.prefetch_rosters()` pri startu (`MetaHubController._finish_boot`), pa
     Merge Hint samo provjeri da je tekstura tu (pravilo 16).
2. **Prva debela linija** ide u frejm ispod splash ekrana, ako mjerenje na telefonu pokaže da pada usred
   ekrana (pravilo 17, § 10 tačka 11).
3. **Zastoj poslije tapa** (~20–30 ms na laptopu, ~0,06 s nakon početka otvaranja, u ~pola pokretanja)
   se pred-crtanjem ne uklanja pouzdano bez cijene (pravilo 18, § 10 tačka 12):
   - sheet se pokaže u frejmu tapa (kao sada);
   - prvi frejm otvaranja se izmjeri na telefonu;
   - tek ako je tamo > 33 ms, sheet se crta ispod pokrova dok je Boosters tab miran na ekranu (i samo
     tada).

### 13.5 Alati kruga 4

Prekidači u `redesign_bench_merge_hint.gd`, svi podrazumijevano isključeni (ponašanje kao u krugu 3).
Postavljeni prekidači se ispisuju u info mjerenja („prekidači: …").

- `MM_HINT_T3_SPLIT=0|1|2` — § 13.2.
- `MM_HINT_PREFETCH=1` — T3 cvijeće unaprijed, kao hub; § 13.2.
- `MM_HINT_TAP_EXP=keepdrawn|keepcover|noreset|hold|rewarm` — § 13.1.
- `MM_HINT_LINE_BOOT=1` — § 13.3.

Info `hint_open` sada ima i:

- **vremensku liniju poslije tapa**: za frejmove u prvih 0,5 s koji traju > 12 ms ili imaju događaj —
  početak, trajanje (skripta; proces / crtanje + swap / ostalo; GPU) [događaji];
- **trenutke pred-crtanja**: frejm ms (poziv; proces / crtanje + swap);
- provjeru „vraćanje poslije pred-crtanja";
- frejmove čekanja po fazi („nacrtan ispod pokrova", „ispod pokrova prije tapa").

Headless provjera (`redesign-bench.ps1 -Check -Groups "hint_loop,hint_open"`) je **OK** u 5 kombinacija:
faza 1 i 2 bez prekidača, faza 2 sa `T3_SPLIT=2` + `PREFETCH` + `LINE_BOOT` + `rewarm`, faza 2 s `keepcover`, i
faza 1 s `hold`. Zamka: `await RenderingServer.frame_post_draw` u `--headless` nikad ne dođe, jer se ne
crta. Zato `LINE_BOOT` u headless provjeri čeka `process_frame`.

```powershell
$env:MM_HINT_COLD = "1"; $env:MM_PHASE = "2"; $env:MM_HINT_LINE_BOOT = "1"
$env:MM_HINT_T3_SPLIT = "1"   # pa "0", naizmjenično; isto za MM_HINT_PREFETCH / MM_HINT_TAP_EXP
.\scripts\redesign-bench.ps1 -Groups "hint_open" -Variants "prebuilt_drawn_lift" -Reps 1 -ArtDir <ui-art>\design\ui-redesign\art -Out <run> -Shots
```

## 14. Krug 5 — telefon jednom komandom, VRAM kompresija (2026-12-28)

Usred kruga vlasnik je zabranio prozore (svaki prozor, i onaj van ekrana, uzme fokus). Od tada Godot radi samo
headless, bez Android exporta, Gradlea i adb-a. Oko 15 h je prozor na kratko bio dozvoljen, ali je zabrana vraćena
prije nego što je ijedno mjerenje počelo (nijedan prozor nije otvoren). Kasnije je vlasnik prozore opet dozvolio,
pa je ostatak urađen u krugu 5c (2026-12-28 16 h – 12-29 01 h; Gradle pri ≥ 2,5 GB slobodnog RAM-a, Godot uz
čuvara laptopa):

| Stavka | Stanje |
|---|---|
| § 10.1 komplet za telefon | **gotov**: scena radi na desktopu i headless, mjeri isto kao laptop skripta; čeka telefon |
| § 10.1 build APK-a | **ponovo izgrađen** 2026-12-28 16:44, s popravkom N-08; kod u paketu provjeren (krug 5c, § 14.5) |
| review N-03, N-08 | **popravljeno** (§ 14.5) |
| § 10.6 prvo crtanje pop-upa, detalja cvijeta i bine | **izmjereno** (krug 5c, § 14.2) |
| § 10.10 VRAM: memorija i izgled | **gotovo** (CPU, headless) |
| § 10.10 VRAM: cijena crtanja | laptop **izmjeren** (krug 5c, § 14.3): nema razlike u crtanju; telefon čeka |

### 14.1 Komplet za mjerenje na telefonu (§ 10.1)

Dijelovi:

- **`redesign_bench_runner.gd`** — jezgro bencha, izdvojeno iz `redesign_bench.gd` bez promjene mjerenja. Laptop
  skripta (`-s`) i dev scena ga zovu isto.
- **`redesign_phone_bench.tscn`** — dev scena. Čita `user://phone_perf/config.json` (`{"tag", "env": {MM_…}}`), drži
  ekran upaljen, utiša zvuk, provjeri da analitika ne radi (§ 14.5) i pokrene runner. Piše `user://phone_perf/out/<tag>.csv` (isti
  format kao laptop), `<tag>.json` i `<tag>.done`, a u logcat (tag `godot`) redove `RB_JSON …`.
- **Preset „Android Phone Perf"** (`export_presets.cfg`): debug APK, paket `com.mergemeadow.game.perf` („MM Perf"),
  dev scena je glavna kroz `command_line/extra_args`. Prava igra (`com.mergemeadow.game`) i njen save se ne diraju.
- **`android-export.ps1 -Preset PhonePerf`**: poslije exporta provjeri da je dev scena u paketu i da je glavna, i
  da paket ima feature `phone_perf` (§ 14.5). Ako se dev scena nađe u `.aab`, ili `phone_perf` u bilo kojem
  drugom presetu, skripta baci grešku.
- **`scripts/phone-perf-run.ps1`** radi ovim redom:
  - export i `adb install`;
  - umjetnost redizajna ide u `user://phone_perf/art`;
  - svako mjerenje je svoje pokretanje aplikacije (svjež proces);
  - skupi CSV, JSON i logcat, plus opterećenje: CPU aplikacije, temperaturu baterije i thermal status;
  - napravi `phone_report.md`, a uz `-RunLaptop` ili `-LaptopDir` i `compare.md` (laptop → telefon).

  Između pokretanja pravi pauzu i čeka da baterija padne ispod 38 °C.
- **Poslovi** (18 po defaultu):
  - 3 grupe kao na laptopu;
  - prvo otvaranje Merge Hinta (`cold_tap`, `prebuilt_drawn_lift`) × 3, naizmjenično (pravilo 18);
  - VRAM `none` / `etc2` / `astc` × 3, naizmjenično.
- **`-DryRun`**: suhi hod bez exporta, adb-a i Godota. Napiše svaki `config.json` i plan, i provjeri APK.

Provjereno:

- **APK** `merge_meadow_phone_perf.apk` (258 MB): Gradle 1 min 9 s, cijeli export ~10 min.
  - `_cl_` ima dev scenu kao glavnu; scena i runner su u paketu.
  - Paket je `com.mergemeadow.game.perf`, debuggable.
- **Release ostaje čist.** Paket „Android Release AAB" iz ove grane (`--export-pack`) ima 2318 fajlova, 0 iz
  `scripts/dev` i `tools`. `release-check.ps1` već pada ako AAB ima `scripts/dev` (redovi 162–163). Release APK
  namjerno nosi `scripts/dev` (testovi iz paketa u release-checku), ali ne ide na Play.
- **Dev scena kao na telefonu** (`config.json`, umjetnost iz `user://`, `MM_VRAM`, snimci): na desktopu s prozorom
  (prije zabrane) 0 grešaka, exit 0, CSV / JSON / `done`. Headless: 12 redova, 0 grešaka.
- **Suhi hod:** 18 pokretanja, `PHONE PERF DRY RUN OK`.
- **Dev scena i laptop skripta mjere isto.** A/B na laptopu (prozor, prije zabrane), 3 kruga naizmjenično, 11
  grupa, 0 grešaka, medijan:

| Grupa | GPU ms skripta → scena | main ms | draw |
|---|---|---|---|
| prazno | 2,08 → 2,07 | 0,43 → 0,40 | 1 → 1 |
| pop-up miruje (RM) | 6,54 → 6,55 (6,54 → 6,54) | 2,23 → 2,41 (0,38 → 0,38) | 65 → 65 |
| Merge Hint petlja (RM) | 6,58 → 6,58 (6,50 → 6,54) | 1,03 → 1,00 (0,45 → 0,46) | 72 → 72 |
| Home kartica | 12,07 → 12,07 | 0,83 → 0,79 | 102 → 102 |
| Home polje | 16,05 → 16,00 | 2,95 → 2,85 | 334 → 334 |
| Shop miruje / skrol | 12,44 → 12,42 / 12,77 → 12,82 | 0,35 → 0,46 / 1,19 → 1,20 | 230 → 230 / 264 → 264 |
| Journal miruje / skrol | 6,98 → 7,22 / 6,42 → 6,77 | 0,34 → 0,33 / 3,92 → 3,74 | 98 → 98 / 106 → 106 |

GPU je u ovoj seriji ~2× veći nego ujutro (prazno 2,1 umjesto 1,2–1,9 ms; 2–4 druga Godot procesa drugih sesija),
pa se poredi samo unutar serije.

**Nalaz:** prva serija nije bila ista. U dev sceni je osnovica imala +4–10 draw callova i +0,5–1,1 ms GPU-a
(×1,09–1,27).

- Uzrok: vodič (`Guide.enabled()`) je pod `-s` isključen, a u sceni uključen, pa je hub nacrtao lekciju „home_*"
  (katalog #205).
- Rješenje: runner za cijelo mjerenje postavi `MM_GUIDE=0`.
- Zamka u ispravci: `Guide.force_enabled` u runneru je pod `-s` srušio hub (266 grešaka), jer ime klase u skripti
  koju `-s` skripta preloada učita skripte huba prerano. Zato ispravka ide kroz env.

Komanda kad vlasnik odabere telefon (USB debugging uključen, telefon otključan, ekran upaljen):

```powershell
.\scripts\phone-perf-run.ps1 -ArtDir <ui-art>\design\ui-redesign\art -RunLaptop          # laptop treba prozor
.\scripts\phone-perf-run.ps1 -ArtDir <ui-art>\design\ui-redesign\art -LaptopDir <Out>    # postojeće laptop mjerenje
.\scripts\phone-perf-run.ps1 -DryRun -ArtDir <ui-art>\design\ui-redesign\art             # suhi hod
```

### 14.2 Prvo crtanje pop-upa, detalja cvijeta i bine (§ 10.6)

Alat je spreman. `MM_FIRST=1` (runner) mjeri prvih `MM_FIRST_S` sekundi (1,0) poslije gradnje, bez zagrijavanja,
po frejmu: trajanje, proces, crtanje + swap i GPU. Ispiše frejm 1, najgori frejm i broj frejmova > 33 i > 16,7 ms.

Jedna komanda: `scripts/redesign-first-draw.ps1` (prozor van ekrana).
Svako mjerenje ide u svježem procesu, s hladnim i toplim kešom shadera × 3, naizmjenično, a na kraju napravi
tabelu `first_draw.md`:

- `popup_open` / `prebuilt`
- `journal_detail` / `baked_hide`
- `looks_stage` / `baked2_crop`
- `hint_open` / `prebuilt_drawn_lift` sa `MM_HINT_LINE_BOOT=1`

Rezultat je niže (krug 5c).

```powershell
.\scripts\redesign-first-draw.ps1 -ArtDir <ui-art>\design\ui-redesign\art    # ~25 min, prozor van ekrana
```

Važno za čitanje ranijih krugova: svako mjerenje u svježem APPDATA ima prazan GL keš shadera
(`user://shader_cache`). Zato su sva „prva otvaranja" iz krugova 2–4 mjerena s **hladnim** kešom. Na telefonu je
keš topao već od drugog pokretanja aplikacije. Koliki dio prvog crtanja (npr. 45–50 ms prve debele linije,
pravilo 17) je kompajliranje shadera, mjeri ovaj korak.

**Rezultat (krug 5c, 2026-12-29 00:15–00:56).** Laptop, prozor van ekrana, svaki run u svom procesu, naizmjenično
hladan / topao keš × 3. Čuvar laptopa je pri svakom startu javio perf 90–115 % (bez prigušenja). Medijan (min–max).
Djelimična serija od 28. 12. (prekinuta restartom aplikacije) ima isti oblik, s većim brojevima (detalj 391–513 ms).

*Bez pred-role:* prvi frejmovi odmah poslije gradnje, pa je to prvo crtanje ekrana i efekta zajedno.

| Ekran (case / varijanta) | keš shadera | frejm 1 ms | najgori ms | kad | proces / crtanje + swap ms |
|---|---|---|---|---|---|
| pop-up sezone (`popup_open` / `prebuilt`) | hladan | 5,3 | **105,5** (102–142) | 0,036 s (#11) | 12,2 / 83,3 |
| | topao | 3,5 | **107,6** (106–120) | 0,036 s | 12,8 / 84,0 |
| detalj cvijeta (`journal_detail` / `baked_hide`) | hladan | **351,0** (343–363) | = frejm 1 | 0 | 14,9 / 335,9 |
| | topao | **276,2** (255–280) | = frejm 1 | 0 | 13,5 / 263,6 |
| bina Pip Blossom (`looks_stage` / `baked2_crop`) | hladan | **252,3** (229–301) | = frejm 1 | 0 | 6,6 / 245,5 |
| | topao | **182,5** (180–192) | = frejm 1 | 0 | 6,5 / 175,9 |

U 17 od 18 runova je to jedini frejm > 33 ms (bina, topao r3: dva). Poslije njega GPU je 2–8 ms, kao u mjerenju.
Pop-up počinje zatvoren (`u` = 0, sadržaj sakriven), pa je njegov frejm 1 lagan, a skupi frejm je trenutak kad se
sadržaj prvi put pokaže.

*S pred-rolom* (`-Pre 0.6`, `MM_FIRST_PRE`): ekran se 0,6 s crta bez efekta, pa se efekat prvi put otvori. To je
kao tap na stranici koja je već na ekranu. Prozor je 2,0 s, pa uđe i drugo otvaranje (na 1,6 s).

| Ekran | keš | najgori ms | kad | proces / crtanje + swap ms | > 33 / > 16,7 ms |
|---|---|---|---|---|---|
| pop-up sezone | hladan | 20,3 (20–21) | 0,036 s | 5,3 / 15,4 | 0 / 1–2 |
| | topao | 20,7 (20–24) | 0,039 s | 4,9 / 15,4 | 0 / 1–2 |
| detalj cvijeta | hladan | 12,9 (12–14) | — | 0,2 / 12,0 | 0 / 0 |
| | topao | 12,3 (12–14) | — | 0,2 / 11,9 | 0 / 0 |
| bina (nema otvaranja, mirna petlja) | hladan | 8,9 (7–13) | — | 0,2 / 8,7 | 0 / 0 |
| | topao | 9,7 (7–13) | — | 0,2 / 9,4 | 0 / 0 |

Drugo otvaranje (1,6–2,0 s) nema nijedan frejm ≥ 12 ms, osim detalja s hladnim kešom (12,4 ms).

*Merge Hint* (`hint_open` / `prebuilt_drawn_lift`, `MM_HINT_COLD=1`, `MM_HINT_LINE_BOOT=1`; pravila 14–17 su već
primijenjena):

| | hladan keš | topao keš |
|---|---|---|
| debela linija pri startu (pravilo 17) | 84,0 (81,5–84,3) | 58,1 (57,2–64,4) |
| frejm prije tapa, max (prvo pečenje čipova Arene, § 10 tačka 4) | 51,1 (47,8–52,5) | 38,5 (36,5–40,5) |
| frejm tapa | 10,2 (10,2–10,4) | 9,6 (7,1–9,7) |
| max u 1,5 s poslije tapa | 10,4 (10,2–10,7) | 9,7 (9,6–19,1) |

Pred-crtanje osnove sheeta ispod pokrova je s toplim kešom 33–37 ms, a s hladnim 9–10 ms. Igrač ga ne vidi (pokrov),
a uzrok nije tražen.

Šta to znači:

- **Skupo je prvo crtanje ekrana, ne otvaranje efekta.**
  - Pop-up ima frejm od ~105 ms kad mu se sadržaj (livada, Pip, ladica) prvi put pokaže. Kad je sadržaj već jednom
    nacrtan (pred-rola), isti trenutak je ~20 ms.
  - Detalj cvijeta na već nacrtanoj stranici je ~13 ms. Frejm od 255–363 ms je zato skoro sav prvo crtanje
    stranice Journala.
  - Bina nema otvaranja: 180–301 ms je njeno prvo crtanje.
- **Skoro sve je crtanje + swap** (drajver), proces ≤ 15 ms. GDScript tu ne može pomoći.
- **Topao keš shadera** skine ~70–75 ms kod stranice i bine i ~26 ms kod debele linije, a kod pop-upa ništa. Na
  telefonu je keš topao od drugog pokretanja, pa je najgore prvo pokretanje poslije instalacije ili ažuriranja.
- **VRAM kompresija ne skraćuje prvo crtanje** (topao keš, n 3 po formatu, isti procesi kao gore). Stranica s
  detaljem: 260 bez kompresije, 244 sa S3TC i 281 ms sa BPTC. Bina: 164, 152 i 168 ms. To je u šumu, iako detalj
  sa S3TC ima 54 MB manje tekstura (122 → 68 MB).
- **Odgovor „treba li im pravilo 14":**
  - **pop-up sezone — da.** Sadržaj se jednom iscrta ispod neprozirnog ekrana prije prvog tapa (−85 ms u frejmu
    otvaranja).
  - **detalj cvijeta — ne.** Prvo otvaranje je ~13 ms (≤ 16,7).
  - **prvi prikaz stranice Journala i bine — da, i to je novo.** Jedan frejm od 180–360 ms na laptopu (na telefonu
    vjerovatno ×2–3) pada u prelaz ekrana. Prvo crtanje treba ispod pokrova (splash pri startu ili iza trenutne
    stranice), po komadima ako se da. Koji dio (pozadina, hero, kartice, slojevi bine) koliko košta, nije mjereno
    (§ 10 tačka 6).
  - **Merge Hint — već ga ima.** Tap je ~10 ms i s hladnim kešom.

```powershell
# s pred-rolom (krug 5c): efekat se prvi put otvara na već nacrtanom ekranu; u 2,0 s uđe i drugo otvaranje
.\scripts\redesign-first-draw.ps1 -ArtDir <ui-art>\design\ui-redesign\art -Only "popup,detail,stage" -Pre 0.6 -FirstSecs 2.0
```

### 14.3 VRAM kompresija pečenih bina i pejzaža (§ 10.10)

Postupak:

- `redesign_vram_crops.gd` (headless) uzme pečene slike iz keša bencha i kompresuje ih istim kompresorima kao
  import (`Image.compress`, sRGB). Zatim ih dekompresuje (tako ih GPU prikaže) i snimi.
- `redesign_vram_sheet.py` pravi isječke 1:1, razliku ×8 i metrike.

Slike:

- bina Pip Blossom iza (sjaj u luku);
- bina Pip Blossom ispred (prozirni rub; poredi se nacrtana preko bine iza);
- pejzaž kartice Country Bloom (dan);
- pejzaž kartice Moonlit Warren (noć, oreol mjeseca);
- krilo pejzaža snimka runa Moonlit Warren (noćno nebo).

Ispod su slike odsječene na višekratnik 8 (`MM_VRAM_ALIGN=1`), da se vidi sama kompresija.

| Format (uvoz) | Gdje | Memorija | PSNR (5 slika) | Najveća greška u isječku (od 255) | Gradijent |
|---|---|---|---|---|---|
| RGBA8 (sada) | svuda | bina 7,56 MB, kartica 2,97 MB | – | – | – |
| ETC2 = `VRAM Compressed` | telefon | **×8** (sa prozirnošću ×4) | 34,3–48,1 dB | 19–80 | **trake** na sjaju bine i oreolu mjeseca |
| **ASTC 4×4** = `VRAM Compressed` + `High Quality` | telefon | **×4** (bina 1,89 MB) | **56,6–68,4 dB** | 4–20 | kao original |
| ASTC 8×8 (samo ručno) | telefon | ×16 (bina 0,47 MB) | 40,3–53,4 dB | 19–74 | pejzaži dobri, blage trake na sjaju bine |
| S3TC = `VRAM Compressed` | desktop | ×8 | 34,7–49,6 dB | 21–45 | trake |
| BPTC = `VRAM Compressed` + `High Quality` | desktop | ×4 | 51,7–58,9 dB | 7–24 | kao original |

Zaključci:

- **Prijedlog:** pečeno nebo, bine i pejzaži idu kao `VRAM Compressed` + `High Quality` (pravilo 7). To je ×4 manje
  memorije bez vidljive razlike.
  - Bina Blossom (2 sloja) 8,1 → ~2,0 MB.
  - Pejzaž kartice 2,97 → 0,74 MB.
  - Projekt već uvozi ETC2 / ASTC (`import_etc2_astc=true`); nijedna tekstura igre još nije VRAM-kompresovana.
- **ETC2 ne za nebo i sjaj:** kad se pogleda okom, krugovi su vidljivi na sjaju bine i oko mjeseca.
- **Veličina:** stranica koja nije višekratnik bloka se mijenja.
  - S3TC, BPTC i ETC2 je dopune do višekratnika 4.
  - ASTC je **skalira** (1411 → 1412; ASTC 8×8 → 1416).
  - Skaliranje samo po sebi zamuti ivice: ASTC 4×4 na bini od 1411 px ima 38,3 dB, a na 1408 px 56,6 dB.
  - Zato se peče u veličini koja je višekratnik 4, a za ASTC 8×8 višekratnik 8.
- **Vrijeme kompresije** (jednom, pri uvozu u editoru, CPU ovog laptopa, po slici): ETC2 i S3TC 20–113 ms, ASTC 4×4
  0,19–1,5 s, BPTC 1,5–4,9 s. U igri se ne kompresuje.
- **Cijena crtanja (krug 5c, laptop).** `MM_VRAM=s3tc|bptc|etc2|astc|astc8` (kit `baked_tex`) kompresuje pečene
  teksture prije prikaza: slojeve kartice sezone, bine, krila pejzaža i hero Journala.
  - Varijanta dobije `@<format>`, a info memoriju prije i poslije.
  - Format koji GPU ne podržava (ETC2 i ASTC na laptopu, S3TC i BPTC na telefonu) ostaje RGBA8, uz napomenu u infou.
    Godot bi ga inače raspakovao uz grešku po teksturi (katalog #206).
  - Laptop ima S3TC i BPTC; ASTC i ETC2 se mjere tek na telefonu.
  - Mjerenje: 4 grupe × (bez kompresije / S3TC / BPTC), naizmjenično × 3 s rotiranim redoslijedom, poslije sjemena
    keša, 2026-12-29 00:28–00:39. Medijan GPU-a po frejmu, ms (min–max):

| grupa / varijanta | bez kompresije | S3TC | BPTC |
|---|---|---|---|
| `looks_stage` / `baked2_crop` | 2,91 (2,87–3,00) | 2,87 (2,84–3,99) | 2,94 (2,61–4,32) |
| `looks_run` / `baked_shader` | 4,85 (4,80–4,88) | 4,78 (4,76–7,72) | 4,76 (4,66–7,76) |
| `journal_detail_idle` / `baked_hidden` | 4,11 (3,87–4,22) | 4,13 (4,09–5,28) | 4,19 (3,72–5,71) |
| `list_focus` / `shader_focus` | 7,30 (4,92–7,35) | 7,06 (6,85–7,83) | 4,91 (4,85–7,94) |

- **Na laptopu kompresija ne mijenja cijenu crtanja.** U prve tri grupe razlika medijana je ≤ 0,1 ms, u šumu.
  - `list_focus` ima dva stanja: GPU ~4,9 ili ~7,1–7,9 ms, nezavisno od formata (nisko: bez kompresije 1 od 3
    runa, S3TC 0, BPTC 2). Razlika medijana u tom redu dolazi od toga, ne od formata.
  - Ni prvo crtanje se ne skraćuje (§ 14.2).
- **Razlika je samo memorija.** U procesu je 77 pečenih tekstura: 234 MB RGBA8 → 47,6 MB (S3TC) / 58,8 MB (BPTC),
  ×4–5. Ukupna memorija tekstura procesa pada s 295–316 na 110–136 MB.
- **Gradnja u benchu je duža** (BPTC +2,6–5,9 s, S3TC +70–190 ms) jer bench kompresuje u procesu. U igri su
  teksture kompresovane pri uvozu, pa toga nema.
- Grafika laptopa dijeli RAM s procesorom, pa bi manje bajtova moglo pomoći. Ovdje nije pomoglo, vjerovatno jer
  na 1080×2400 s ≤ 2 sloja bine propusnost memorije nije usko grlo. Telefon (ASTC 4×4) može biti drugačiji:
  `phone-perf-run.ps1 -VramModes astc`, kad telefon bude spojen.

Slike (gore isječak 1:1 u svakom formatu, dolje razlika ×8 prema originalu; crno = isto):

bina Blossom iza: sjaj u luku:

![[fps-budzet-godot-ref/vram_blossom_bina_iza.png]]

bina Blossom ispred, preko bine iza:

![[fps-budzet-godot-ref/vram_blossom_sloj_ispred.png]]

kartica Country Bloom: sunce i nebo:

![[fps-budzet-godot-ref/vram_kartica_country_bloom.png]]

kartica Moonlit Warren: oreol mjeseca:

![[fps-budzet-godot-ref/vram_kartica_moonlit_warren.png]]

krilo pejzaža snimka runa: noćno nebo:

![[fps-budzet-godot-ref/vram_krilo_moonlit_warren.png]]


### 14.4 Alati kruga 5

| Fajl | Šta |
|---|---|
| `game/scripts/dev/redesign_bench_runner.gd` | jezgro bencha; `MM_JSON`, `MM_FIRST` / `MM_FIRST_S`, `MM_FIRST_PRE` (krug 5c: ekran se crta prije prvog otvaranja efekta), `MM_DUMP_TREE` (stablo huba za poređenje), `MM_GUIDE=0` za vrijeme mjerenja |
| `game/scripts/dev/redesign_bench.gd` | tanki omotač za laptop (`-s`) |
| `game/scripts/dev/redesign_phone_bench.tscn` / `.gd` | dev scena za telefon (§ 14.1) |
| `game/scripts/dev/redesign_bench_kit.gd` | `MM_VRAM`: `baked_tex`, `vram_info`, `vram_supported` |
| `game/scripts/dev/redesign_vram_crops.gd` | VRAM kompresija na CPU-u; `MM_SHOTS`, `MM_RB_CACHE`, `MM_VRAM_ALIGN` |
| `game/export_presets.cfg` | preset „Android Phone Perf" (nije u `runnable_presets`) |
| `scripts/phone-perf-run.ps1` | telefon jednom komandom; `-DryRun`, `-RunLaptop`, `-LaptopDir`, `-VramModes` |
| `scripts/android-export.ps1` | `-Preset PhonePerf` + provjera paketa (dev scena, `_cl_`, feature `phone_perf`) |
| `scripts/release/android-presets.ps1` | tri Android preseta kapije po imenu (N-03); feature tagovi paketa iz `project.binary` (N-08) |
| `scripts/release/android-presets-test.ps1` | proba za oboje, bez Godota (19 provjera) |
| `scripts/redesign-bench.ps1` | `-Scene` — isto mjerenje kroz dev scenu; env `MM_GODOT_GATE=<state.json>` (krug 5c): prije svakog Godota čeka `"ok_godot": true` čuvara laptopa, a run ugašen izvana (bez završnog reda) ponovi do 2 puta |
| `scripts/redesign-first-draw.ps1` | prvo crtanje: hladan / topao keš shadera, svjež proces po mjerenju (§ 14.2); `-Pre` / `-FirstSecs` (krug 5c) |
| `scripts/perf/redesign_bench_report.py` | tabela prvog otvaranja Merge Hinta po varijanti (medijan, min–max, n) |
| `scripts/perf/redesign_vram_sheet.py` | isječci 1:1, razlike ×8, PSNR (§ 14.3) |

Headless provjera (`redesign-bench.ps1 -Check`) je **OK** sa svim novim skriptama.

Zamke:

- Lambda spojena na signal `RenderingServer` iz RefCounted objekta drži taj objekat živim, pa proces pri izlazu
  padne (katalog #204).
- `-s` i dev scena ne vide istu igru: vodič. Ime klase `Guide` u preloadu pod `-s` ruši hub (katalog #205).
- ETC2 i ASTC na laptopu Godot raspakuje uz grešku po teksturi (katalog #206).
- JSON proslijeđen kroz komandnu liniju drugom `powershell.exe` izgubi navodnike (scena tada javi „config.json nije
  ispravan JSON" i radi bez njega). `config.json` se piše u fajl.

### 14.5 Poslije reviewa: N-03 i N-08 (2026-12-28)

Review grana za sljedeći build (`claude/review-bug-sec-e13111`, `docs/06-production/sljedeci-build/review-bug-security.md`)
je našao dvije stvari u mjernom presetu. Obje su popravljene, svaka u svom commitu, s probom ili testom.

**N-03 — mjerni preset blokira kapiju** (`7decfed`).

- **Problem:** `release-check.ps1` je uzimao svaki `version/code=` iz `export_presets.cfg` i tražio da su svi
  isti. Kad vlasnik podigne code u tri preseta, mjerni preset ostane na starom, pa kapija stane s porukom
  „22, 25".
- **Popravka:** `scripts/release/android-presets.ps1` traži po imenu „Android Debug", „Android Release AAB" i
  „Android Release APK" i vraća njihov code i ime verzije.
  - Kapija i dalje pada kad se ta tri razlikuju.
  - Novo: pada i kad nekog nema, kad je preimenovan, dupli ili bez `version/code`. Preset ne može tiho ispasti
    iz provjere.
  - Verzija koja se poredi s `project.godot` dolazi iz AAB preseta, jer on ide na Play.
  - Mjerni preset vodi svoj code (drugi paket, nikad na Play).
- **Proba:** `scripts/release/android-presets-test.ps1` radi na kopijama `export_presets.cfg`. Scenarij iz reviewa
  (tri preseta na novom code-u, perf na starom): stara logika pada, nova pušta. Oba bloka kapije su pokrenuta i na
  kopiji, staro protiv novog. Sam `release-check` nije pokretan.

**N-08 — mjerni APK šalje analitiku na ključ igre** (`03dbe28`, `6e569ac`).

- **Problem:** preset je cijela igra sa svim autoloadima, a dev scena je samo glavna scena. Autoload `Analytics`
  se zato na telefonu uključi i šalje sesije mjerenja na `APP_KEY` igre.
- **Popravka u kodu:** `AnalyticsEvents.should_enable(…, perf_build)`, a autoload predaje
  `OS.has_feature("phone_perf")`. Preset to već ima (`custom_features="phone_perf"`). Buildovi igre se ne mijenjaju.
  - Dev scena samo provjerava: ako je analitika ipak uključena, ugasi je uz upozorenje. Stanje upiše u red
    `PHONE PERF START … | analitika …` (logcat).
- **Provjera paketa:** feature se čita iz `assets/project.binary` (`_custom_features`).
  - `android-export.ps1 -Preset PhonePerf` i `phone-perf-run.ps1` odbiju APK bez `phone_perf`.
  - `android-export.ps1` odbije `phone_perf` u svakom drugom presetu, jer igra iz takvog paketa ne bi slala
    analitiku.
- **Stari APK:**
  - APK od 12:12 ima feature, ali ima i stari `should_enable`, pa bi slao. `.gdc` je komprimovan, pa skripta ne
    može pročitati kod.
  - Zato `phone-perf-run.ps1` odbije APK stariji od zadnjeg commita analitike. U `-DryRun` to je samo upozorenje.
  - ~~Prije mjerenja na telefonu APK se pravi ponovo.~~ **Urađeno u krugu 5c:** APK je ponovo izgrađen
    2026-12-28 16:27–16:44 (`android-export.ps1 -Preset PhonePerf`, Gradle pri 3,6 GB slobodnog RAM-a; 258 MB).
  - Kod u paketu je provjeren dekodiranjem `.gdc` (zstd; identifikatori su UTF-32 s bajtovima XOR 0xb6, stringovi
    obični UTF-8):
    - novi `analytics_events.gdc` ima identifikator `perf_build`, a `analytics.gdc` string `phone_perf`;
    - APK od 12:12 nema nijedno od toga;
    - `should_enable` i `has_feature` se nađu u oba, pa dekoder radi.
- **Proba:**

| Provjera | Rezultat |
|---|---|
| GUT `test_analytics_events` | 12 / 12. Kad se zastavica ignoriše, novi assert pada: 11 / 1 |
| `android-presets-test.ps1` | 19 / 19, s izgrađenim APK-om (`[phone_perf]`) |
| Release AAB i APK builda 22 (glavni checkout, samo čitanje) | feature `[]` |
| Dev scena headless | exit 0, „analitika isključena" |
| `phone-perf-run -DryRun` | OK, uz upozorenje za stari APK |
| `-SkipExport -ExportOnly` | stane na starom APK-u, prije adb-a |
| novi APK (16:44), `.gdc` u paketu (krug 5c) | `perf_build` i `phone_perf` su u kodu; u APK-u od 12:12 nisu |
| `android-presets-test.ps1` s novim APK-om | OK: „izgrađen PhonePerf APK: phone_perf (16:44)" |
| `phone-perf-run -DryRun -SkipExport` s novim APK-om | OK, 18 runova, bez upozorenja za stari APK |
| `redesign-bench -Check` | OK |

## Povezano

- [[04-experience/_index|Iskustvo]] — roditelj
- [[vizuelni-jezik]] § 9 (budžet animacije) i § 10 (prenos u Godot) — ovaj dokument ih dopunjuje (§ 9 ovdje)
- [[shop-seasons]], [[journal]] — mockupi; `design/ui-redesign/shop-looks/spec.md`, `shop-boosters/spec.md`
- [[05-technical/performanse|performanse]] — bench tabela i pravila 1–20 za animacije
- [[05-technical/godot/greske-katalog|greske-katalog]] #96 (pisanje transforma Controla u `_process`); #204–#206 (krug 5: lambda na signalu servera, `-s` i dev scena, ETC2 / ASTC na laptopu)
