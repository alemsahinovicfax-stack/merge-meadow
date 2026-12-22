---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, run, hud, animacija]
povezano: [plan-build-22a, P01-hud-smjerovi]
ai_sažetak: "Build 22 P8 (izmjena 14): Run HUD po smjeru D — naljepnice u headeru i traka napretka na kojoj Pip u nošenom skinu skače po 9 kamenova. Ciklus 2 (vlasnik odobrio smjer): topli riječni kamenovi s oznakama, tamni pojas, Pip 1,5× s obrubom, cvijet kroz 6 faza, bogatiji skok, treptaj/uši, finale s laticama; sve iz atlasa (FPS ≤ stara traka + 0,15 ms). Reduce motion = fade. Čeka odobrenje vlasnika prije AAB-a."
---

# P8 — Run HUD: naljepnice + Pip skače po kamenovima

## Cilj

- Vlasnik je izabrao **smjer D** iz P1: naljepnice su odobrene, a header ostaje kao na slikama D.
- Traku napretka treba doraditi. Vlasnik: „Ne sviđa mi se portret.“ (okrugla glava Pipa na kamenčićima). Predložio je da Pip skače s kruga na krug, da trči ili potpun redizajn trake.
- Glavni smjer (preporuka roditeljske sesije, vlasnik je pitao za mišljenje): Pip **cijelim tijelom** u skinu koji nosi skače s kamena na kamen. Za poređenje idu još dvije varijante, samo kao slike.
- AAB tek kad vlasnik odobri izgled.

## Stanje u kodu (prije)

- Header: krem čipovi s rubom `#CBC2B6` (`UiRun.chip_style`).
- Traka: bijela cijev od 1400 px (`RunProgressRail`), punjenje i okrugla glava Pipa koja klizi od 1700 do 300 px, zastavica na vrhu.

## Dizajn i odluke

| # | Odluka | Zašto |
|---|---|---|
| 1 | **Naljepnice:** level mint `#A8E6CF`, coini zlatni `#FFD56B`, sjeme `#CDEBC0`, pauza roza `#FFCCD5`. Rub 4 `#2D3436`, r 34, tvrda tamna sjena 6 px, bijeli sjaj pri vrhu. Mjesta i veličine čipova ostaju (`LEVEL_CHIP_RECT`, `COIN_CHIP_RECT`, `SEED_CHIP_RECT`, `PAUSE_RECT`). | Smjer D (vlasnik). Ista mjesta = isti dodir i isti testovi rasporeda; mijenja se samo izgled. Sjaj se crta u `draw` signalu čipa (ispod ikone i broja), jednom. |
| 2 | **9 kamenova** u lijevom pojasu (centri x 82 ± 10, y 1120 → 416, razmak 88). Kamen k = napredak k / 8. Pređeni su mint s rubom i sjajem, sljedeći je krem s mint rubom (cilj), ostali providni. Srednji i zadnji su veći. | Kratka putanja (~700 px umjesto 1400), isti jezik kao Level Path na Homeu. Kraj je fiksan i na visokim ekranima (ne do dna). |
| 3 | **Pip cijelim tijelom** (`PipAssets.get_texture()` = skin koji igrač nosi; Mochi se crta proceduralno), ~85 px, stopala na kamenu. Crta se jednom. | Vlasnik: bez portreta. Skin se vidi i u runu. |
| 4 | **Skok** (0,42 s, jedan `Tween` po skoku): čučanj (squash 1,12 / 0,86) → luk 60 px sa stretchom (0,92 / 1,12) → doskok (squash 1,14 / 0,84), kamen propadne 7 px i vrati se, 5 oblačića prašine se rašire i nestanu. Skače kad napredak pređe na sljedeći kamen (8 skokova po levelu, jedan svakih 7–15 s). Preskok više kamenova odjednom (Revive, test) = bez skoka. | Preporuka roditelja. Svaki trenutak skoka je čista funkcija `t` (`hop_pose`), pa se frejmovi za slike prave tačno. |
| 5 | **Između skokova Pip diše** (lagani squash, 1,7 s) i **trenutni kamen pulsira** (mint prsten, 1,4 s): oba su `canvas_item` shaderi s `TIME`. Traka nema `_process`. | Ne smije stajati mrtav. Stalna animacija ide u shader (`greske-katalog` #92, #96). |
| 6 | **Cilj = cvijet** na stabljici iznad zadnjeg kamena: pupoljak (zeleno + breskvasti vrh) se u zadnjih 17 % otvori u breskvast cvijet sa zlatnim centrom (0,45 s). Na 100 % Pip skoči na zadnji kamen, cvijet poskoči (1,18) i dobije mint prsten; odatle kreće prsten „Time!“. | Preporuka roditelja: cvijet umjesto gole zastavice, u breskvastoj „low“ boji kao sada. |
| 7 | **Reduce motion:** bez luka, squasha, prašine, disanja i pulsa. Pip nestane (0,12 s) i pojavi se na sljedećem kamenu (0,18 s); cvijet se otvori odmah. Prekidač iz pauze važi čim se run nastavi (`sync_motion`). | Pravilo igre (UiMotion). |
| 8 | Varijante **b (staza, trčanje)** i **c (maslačak)** su samo slike (`run_hud_rail_variants.gd`, van igre). | Za poređenje (roditelj). Ako vlasnik izabere b ili c, pravi se u kodu kao glavni smjer. |

## FPS (laptop, AMD iGPU, OpenGL, 1080×1920, bez vsynca, run pauziran)

`run_hud_d_capture.gd` sa `MM_PART=bench MM_OLD_RAIL=<kopija stare trake>`: A / O / B / C / D naizmjenično, 6 krugova; napredak raste svaki frejm kao u igri (level od 90 s). „O“ je stara traka (cijev + glava) iz builda 21, učitana iz kopije bez `class_name`.

| Slučaj | medijan | prosjek | naspram stare trake (O) |
|---|---|---|---|
| A — traka sakrivena | 2,69 ms | 2,82 ms | — |
| **O — stara traka (build 21)** | 3,33 ms | 3,53 ms | osnova |
| B — nova traka miruje (disanje + puls) | 3,56 ms | 3,73 ms | **+0,23 / +0,19 ms** |
| C — nova, skok svake sekunde (u igri: svakih 7–15 s) | 3,50 ms | 3,55 ms | +0,17 / +0,02 ms |
| D — nova + Reduce motion (fade) | 3,42 ms | 3,61 ms | +0,09 / +0,08 ms |

- Cilj iz plana (≤ sadašnji HUD + 0,3 ms) je ispunjen.
- I stara traka je koštala ~0,6 ms (`clip_children` na glavi je dodatni prolaz u GL Compat). Nova crta kamenove jednom, a radi samo shader i jedan tween po skoku.
- Prvo mjerenje bez stare trake (B − A +0,96 ms) poredilo je s praznim pojasom, pa nije bilo fer prema cilju.

## Testovi

- Novi `run_progress_stones_smoke`:
  - reset: Pip na kamenu 0, stanja kamenova, pupoljak zatvoren;
  - jedan kamen naprijed = jedan skok: luk iznad kamena, stretch, kamen propadne, prašina; poslije Pip stoji na kamenu, kamen se vratio, skala 1;
  - bez `_process` u traci; napredak unutar kamena ne skače; preskok više kamenova bez skoka;
  - 80 % pupoljak zatvoren, 86 % otvoren; `finish()` = prsten + Pip na zadnjem kamenu;
  - sve lijevo od staza (x < 170);
  - Reduce motion: shaderi stoje, Pip nikad iznad kamena, fade, cvijet odmah; `sync_motion`.
- `run_hud_v2_smoke` (traka: kamen po napretku, stopala, low, prsten, reset), `run_redesign_smoke`, `levels_endless_smoke`, `run_revive_resume_smoke`, `run_pause_sound_smoke` — 6/6.

## Slike (`P08-slike/`, lokalno)

- `sheet_glavni.png`: glavni smjer — početak, sredina, pred kraj, kraj, Endless; 16:9 i 20:9.
- `sheet_pokret.png`: skok u 5 frejmova, Reduce motion fade, varijanta b (trčanje), varijanta c (maslačak).
- `sheet_poredjenje.png`: glavni / b / c, sredina i pred kraj.

## Ciklus 2 — „puni upgrade“ trake (2026-12-22)

Vlasnik je odobrio glavni smjer (Pip skače po kamenovima). Header s naljepnicama ostaje kakav jeste, a traka dobija drugi ciklus.

Njegove riječi (sređene):
- puno bolji izgled kamenja, Pipa i animacija, i više animacija;
- sve faze cvijeta;
- Pip veći;
- „ako hoćeš“, malo zatamni pozadinu tog dijela;
- kamenje ne mora biti mint, bitno je da se Pip dobro vidi.

### Odluke (ciklus 2)

| # | Odluka | Zašto |
|---|---|---|
| C1 | **Pip 1,5× veći** (okvir 150 px, ~127 px visok), tamni obrub 2,6 px oko cijelog lika (shader, 8 uzoraka alfe), meka sjena ispod stopala koja ostaje na tlu i smanji se dok je Pip u zraku. Ostaje u nošenom skinu (Mochi se crta proceduralno, 2,4×). | Pip mora „iskočiti“: mint na toplom kamenu i tamnom pojasu + obrub. |
| C2 | **Tamni pojas** iza trake: `#10201A`, do 40 % alfe, lijevo do ruba ekrana, desno se meko gasi od x ~95 do 168 (staze počinju na 170), gore i dolje dugi prelaz. Tekstura 32 × 128 razvučena linearnim filterom → bez ijedne ivice. | Bolje se vide traka i Pip, a ne izgleda kao kutija i ne dira lijevu stazu. |
| C3 | **Topli riječni kamenovi** (pijesak / taupe / sivo-smeđe naizmjenično, 9 različitih oblika): tamnija donja strana, svjetliji vrh, odsjaj, pjege, ponekad pukotina, tamni obrub i tvrda sjena (jezik naljepnica), busen trave na vanjskoj strani. Cik-cak x 64 / 106, y 1440 → 576, razmak 108 (Pip je veći, pa je i razmak veći). | Topla paleta → mint Pip kontrastira; parni lijevo / neparni desno da glava Pipa ne pokrije sljedeći kamen. |
| C4 | **Stanja kamenova:** pređeni dobije **oznaku** — jastučić mahovine s cvjetićem (krem / breskva / oba), koji nikne s popom dok Pip odskače s njega. Trenutni ima **topli sjaj** ispod (zlatni, puls u shaderu, 1,6 s). Sljedeći je skoro pune boje, dalji su prigušeni (76 %, 80 % alfe). Pred kraj sjaj postaje **breskvast**. | Smjernice roditelja; „low“ signal ostaje breskvast. |
| C5 | **Cvijet kroz sve faze** na humci (zemlja, kamenčići, trava) desno iznad zadnjeg kamena: kamenovi 0–1 **sjeme**, 2–3 **klica**, 4–5 **listići**, 6–7 **pupoljak**, zadnjih 17 % **otvara se** (međusličica → poluotvoren, breskvast), kraj **pun cvijet**. Svaki prelaz = pop (stretch 1,2 → zamjena sličice → meki odskok) + 3 iskrice na vrhu biljke, tek kad Pip doskoči. Cvijet se stalno lagano njiše (shader, vrh više od humke). | Vlasnik: „sve faze cvijeta“; prelaz se veže za doskok (uzrok → posljedica). |
| C6 | **Skok** 0,5 s: čučanj (squash 1,14 / 0,82, kamen ispod malo popusti) → odraz (stretch 0,9 / 1,16) → luk 72 px s nagibom u smjeru skoka (±0,16 rad) → spuštanje → doskok (squash 1,18 / 0,8, mali odskok), kamen propadne 8 px i **zanjiše se**, 6 oblačića prašine. Jedan tween po skoku. | Smjernice roditelja (priprema, luk, squash/stretch, prašina, zanjihani kamen). |
| C7 | **Između skokova** (sve u shaderu Pipa, `TIME`, nula GDScripta): disanje (1,8 s), **treptaj** svakih 3,7 s (svaki treći put dupli), **mrdanje ušima** svakih 4,6 s. Treptaj samo za skinove koji su recolor `pip_idle.svg` (oči su na poznatom mjestu); pečeni skin i Mochi ga nemaju. | „Povremeni treptaj ili mrdanje ušima“ — oba. |
| C8 | **Kraj:** Pip skoči sa zadnjeg kamena (luk 96 px, 0,56 s) na humku pored cvijeta; pri doskoku cvijet procvjeta (pop 1,3), 8 latica u obliku kapi odleti lepezom (gore i desno, nikad preko Pipovog lica, ne u stazu) i padne, 5 iskrica zatitra, pojavi se **zlatni prsten**; odatle i dalje kreće prsten „Time!“. Ukupno ~0,9 s, prije rezultata. | Smjernice roditelja. |
| C9 | **Reduce motion** za svaku animaciju: shaderi stoje (disanje, uši, treptaj, sjaj, njihanje), skok = meki fade (0,12 + 0,18 s), faze se samo zamijene, kraj = fade do cvijeta + pun cvijet + prsten, bez latica, iskrica i prašine. | Pravilo igre (UiMotion). |
| C10 | **Performanse:** sva umjetnost (9 kamenova, 3 oznake, humka + 7 sličica cvijeta, prašina, latica, iskrica, sjena, sjaj) nacrta se **jednom** u atlas (`SubViewport` 1088 × 512, `UPDATE_ONCE`, premultiplied alfa). Po frejmu traka crta samo sprajtove iz atlasa (batch), Pipa i pojas. Kad se aplikacija vrati iz pozadine, atlas se nacrta ponovo (jedan frejm). | Bogatija umjetnost bez troška po frejmu; poligoni se ne batchaju u GL Compat. |

### FPS (ciklus 2)

Isto mjerenje kao za ciklus 1 (`run_hud_d_capture.gd`, `MM_PART=bench`, 6 krugova, laptop AMD iGPU, OpenGL, 1080×1920, bez vsynca). Novi slučaj **P** je traka ciklusa 1 (kopija bez `class_name`), da se vidi i razlika između ciklusa. Dva puna mjerenja (drugo je imalo više šuma u pozadini):

| Slučaj | mjerenje 1: medijan / prosjek | mjerenje 2: medijan / prosjek | naspram stare trake (O), gore |
|---|---|---|---|
| A — traka sakrivena | 1,92 / 2,06 ms | 1,94 / 2,26 ms | — |
| **O — stara traka (build 21)** | 2,15 / 2,29 ms | 2,25 / 2,57 ms | osnova |
| P — ciklus 1 (P8) | 2,51 / 2,67 ms | 2,80 / 3,16 ms | +0,36 / +0,38 ms |
| B — ciklus 2 miruje (disanje, treptaj, uši, sjaj, njihanje) | 2,17 / 2,38 ms | 2,06 / 2,34 ms | **+0,02 / +0,09 ms** |
| C — ciklus 2, skok svake sekunde (u igri: svakih 7–15 s) | 2,25 / 2,37 ms | 2,04 / 2,19 ms | +0,10 / +0,08 ms |
| D — ciklus 2 + Reduce motion (fade) | 2,30 / 2,55 ms | 1,93 / 2,06 ms | +0,15 / +0,25 ms |

- Cilj (≤ +0,3 ms naspram stare trake) je ispunjen u oba mjerenja; u drugom je ciklus 2 čak ispod stare trake.
- Ciklus 2 je **jeftiniji od ciklusa 1** (~0,3–0,5 ms), iako ima više umjetnosti i animacija. Razlog: atlas — kamenovi i cvijet su sprajtovi iz jedne teksture (batch), umjesto poligona koji se u GL Compat crtaju jedan po jedan.
- Curenje teksture / RID-ova na izlazu iz testa postoji i sa trakom iz builda 22 prije ciklusa 2 (isti brojevi u `run_hud_v2_smoke`), pa nije od ciklusa 2.

### Testovi (ciklus 2)

- `run_progress_stones_smoke` prepisan za ciklus 2:
  - skok: luk, squash/stretch, nagib, kamen propadne i zanjiše se, sjena se smanji, prašina, oznaka nikne s popom;
  - faze: klica tek poslije doskoka (pop + iskrice), listići, pupoljak, otvaranje preko međusličice, sjaj postaje breskvast;
  - kraj: skok do cvijeta, latice pa nestanu, pun cvijet, prsten, oznaka i na zadnjem kamenu;
  - sve lijevo od staza, uključujući tamni pojas;
  - prekidi: novi skok usred doskoka vrati kamen ravno; preskok faza usred popa sakrije iskrice i odmah pokaže novu fazu;
  - Reduce motion: sva tri shadera stoje, fade bez luka i prašine, faze i kraj bez popa i latica.
- Run set (`run_progress_stones`, `run_hud_v2`, `run_redesign`, `levels_endless`, `run_revive_resume`, `run_pause_sound`): 6 / 6. GUT 196 / 196.
- Cijeli smoke-all na čistom saveu (3 radnika): 129 / 131. Pala su dva testa van runa, oba na tajmingu pod opterećenjem: `field_harvest_fast_tap` (752 ms naspram granice 650) i `fix_tel6` (zagrijavanje scena duže od 25 s). Sami za sebe prolaze oba.

### Slike (ciklus 2, `P08-slike/`, lokalno)

- `sheet_c2_glavni.png`: 5 stanja na 16:9 i 20:9 (cijeli ekran).
- `sheet_c2_krupno.png`: isto, samo lijevi pojas krupno.
- `sheet_c2_faze.png`: sve faze cvijeta krupno.
- `sheet_c2_pokret.png`: skok u 6 frejmova, kraj u 6, mirovanje (obično / treptaj / uši), Reduce motion.
- `sheet_c2_poredjenje.png`: ciklus 1 → ciklus 2, isti isječak.

## Šta treba od vlasnika

- Ciklus 1: vlasnik je odobrio glavni smjer i tražio ciklus 2.
- Ciklus 2: odobrenje slika. AAB tek poslije toga.

## Rezultat

- Ciklus 1 gotov 2026-12-22 (odobren smjer).
- Ciklus 2 gotov 2026-12-22; čeka odobrenje vlasnika.

## Povezano

- [[plan-build-22a]] · [[P01-hud-smjerovi]] · [[_index|← Produkcija]]
