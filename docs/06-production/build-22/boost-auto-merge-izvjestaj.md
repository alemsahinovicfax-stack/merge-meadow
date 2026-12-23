---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, boost, arena, auto-merge, izvjestaj]
povezano: [boost-auto-merge, plan-build-22a, scope-i-granice]
ai_sažetak: "Izvještaj za vlasnika o boostu Auto Merge: šta je napravljeno, odluke, slike, testovi, FPS, pitanja i izbor build 22 ili 23. Grana claude/boost-auto-merge, nije spojena u master."
---

# Auto Merge — izvještaj za vlasnika

> Pisano dok je boost bio na grani **`claude/boost-auto-merge`** (vlastiti worktree).
> **Vlasnik 2026-12-23:** ide u **build 22** („Neka ide odmah u sljedeći build sa svim ostalim, ne želim da čekam“). Prihvatio je i da auto spoj ne broji combo i cijenu nivoa 4 (5 × ★3 + 800 coina). Grana `claude/frosty-mayer-99740b` (boost + 5 ispravki iz bug-hunta) spojena je u master 2026-12-23.
> Puna specifikacija (za bug sesiju): [[boost-auto-merge]].

## Šta je napravljeno

Novi, četvrti boost **Auto Merge**. Kupuje se kao Magnet, Loot i Twin Seeds: Home → polje sezone → Boosts, 4. kartica. U Areni sam spoji jedan nasumičan par istih sjemenki:

| Nivo | 0 | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|
| Svakih | isključeno | 8 s | 6 s | 4 s | 2 s |
| Cijena (isti šablon kao ostale staze) | — | 5 × ★2 + 100 coina | 10 × ★2 + 250 | 2 × ★3 + 500 | 5 × ★3 + 800 |

Nivoi su po sezoni, kao i kod ostalih boostova.

**Kako izgleda:**
1. Obje sjemenke dobiju mint prsten „par“ i čuje se mekan povjetarac.
2. Kliznu jedna prema drugoj po blagom S-luku (0,32–0,55 s) i malo narastu.
3. Spoje se isto kao ručni spoj, uz mali vrtlog. ★3 ima isti „T3 trenutak“ kao kad ga sam napraviš.
4. Mala značka na Pipovom donjem desnom uglu pokazuje prsten koji se puni do sljedećeg auto spoja.

**Reduce motion:** ravan let od 0,30 s, bez rasta, bez vrtloga i bez popa značke. Sjemenke se i dalje pomjeraju, jer je to stanje igre.

## Slike (van ekrana, bez zvuka)

| | |
|---|---|
| Arena prije | ![[boost-auto-merge-slike/arena_1_prije.png]] |
| Značka uz Pipa | ![[boost-auto-merge-slike/arena_znacka.png]] |
| Par u letu | ![[boost-auto-merge-slike/arena_2_u_letu.png]] · izrez ![[boost-auto-merge-slike/arena_2_u_letu_izrez.png]] |
| Spoj (vrtlog) | ![[boost-auto-merge-slike/arena_3_spoj_izrez.png]] |
| Poslije | ![[boost-auto-merge-slike/arena_4_poslije.png]] |
| Reduce motion u letu | ![[boost-auto-merge-slike/arena_5_u_letu_reduce_motion.png]] |
| Kartica, nivoi 0–4 | `kartica_auto_l0.png` … `kartica_auto_l4.png` |
| Cijeli Boosts sheet, 20:9 i 16:9 | `sheet_20x9_auto_l0..l4.png`, `sheet_16x9_auto_l0..l4.png` |
| Dugme Boosts (4 reda tačkica) | `dugme_boosts_20x9.png`, `dugme_boosts_16x9.png` |

Sve je u `docs/06-production/build-22/boost-auto-merge-slike/`. Na 16:9 (najniži telefon) sve 4 kartice i Close stanu ispod gornje trake.

## Odluke koje sam donio (detalji i razlozi u specifikaciji § 3)

1. **Ime „Auto Merge“**, opis „Merges a matching pair for you“. Ime je poznato iz merge igara, a povjetarac je ostao u ikoni i animaciji.
2. **Par:** prva sjemenka je nasumična, druga je njoj najbliža iste vrste i tiera (kratak let). ★3 se ne spaja.
3. **Nikad ne otima igraču:**
   - ne dira sjemenku koju držiš, ni nijednu iste vrste i tiera;
   - ne dira Magnet partnera ni metu Merge Hinta;
   - ako uhvatiš sjemenku usred leta, let se odmah poništi i sjemenka ostane pod prstom;
   - sljedeći pokušaj je za 1 s.
4. **Nibbs:**
   - ne smije pojesti sjemenku koja leti;
   - auto spoj ne bira sjemenku koju on lovi;
   - ne bira par koji bi se spojio uz budnog Nibbsa (170 px).
5. **Tajmer stoji** kad:
   - je Arena skrivena;
   - je aplikacija u pozadini;
   - traje tutorijal ili vodič;
   - je otvoren bilo koji popup.

   Ako nema para, tajmer stoji pun i spoji čim se par pojavi. Boost se nikad ne troši u prazno.
6. **Save usred leta:** stanje se mijenja tek pri slijetanju, jednim pozivom. Pozadina ili kraj runde ponište let i ništa se ne spoji.
7. **Šta se broji:**
   - Journal, „blooms made“ i dnevni zadaci za T2 i T3 se broje;
   - **combo se ne broji i ne prekida**, inače bi boost svake 2 s besplatno punio combo coine;
   - statistika igračeve aktivnosti (RET-01) se ne broji;
   - nema novog analytics događaja.
8. **Camp „Kept for Boosts“** automatski čuva cvijeće i za 4. stazu. Po sezoni, sve 4 staze do max traže +5 / +10 / +7 cvjetova i +1 650 coina više nego ranije.
9. **Stari saveovi** se čitaju kao nivo 0, bez migracije (ima test).

**Pillar 2 (Fair F2P):**
- boost se plaća samo cvijećem i coinima iz igre;
- ručno spajanje ostaje besplatno i jednako brzo;
- nema reklame ni pravog novca.

## Testovi

| Šta | Rezultat |
|---|---|
| GUT (svi unit testovi, uključujući 11 novih) | **207 / 207** prije rebasea, poslije P6/P3b i poslije P8 |
| Svi headless smokeovi (`smoke-all.ps1 -CleanSave`) prije rebasea | **130 / 130 OK** |
| Isto poslije rebasea na master (P5, P6, P3b) | **130 / 131** — pada samo `plant_frame_fit_smoke`, i to zbog koda s mastera (vidi dolje), ne zbog Auto Mergea |
| `arena_auto_merge_smoke` (nivoi 1–4, pravila 1–9, + Journal ★3 nagrada iz P6) | OK (poslije rebasea) |
| `arena_auto_merge_touch_smoke` (pravi dodir prstom) | OK (poslije rebasea) |
| `journal_claim_smoke` (P6, s Auto Mergeom u kodu) | OK |
| Poslije rebasea na P8 (`c4ac6e6`): moja 2 smokea, Boosts / Camp smokeovi (`upgrade_sheet_v2`, `camp_boost_reserve`, `boost_missing_to_camp`, `camp_sell_sections`, `boost_price`, `upgrades_per_season`, `loot_boost_twin`, `home_field_overlay`), P8 (`run_hud_v2`, `run_progress_stones`), P6 (`journal_claim`) | **13 / 14 OK**, pada samo `plant_frame_fit_smoke` (isti uzrok s mastera) |

**Nalaz za build 22 (nije s ove grane):**
- Šta: `plant_frame_fit_smoke` na masteru visi do timeouta.
- Uzrok: P6 (`f508b9c`) je u `collection_journal_row.gd:311` dodao `GameState.claim_journal_t3`. Smoke radi s `-s` i zove `CollectionJournalRow.new()`, pa se skripta ne kompajlira („Identifier not found: GameState“).
- Moja grana te fajlove ne dira.
- Posljedica: `release-check.ps1` za build 22 neće proći dok se to ne popravi.
- Moguća ispravka: u redu Journala doći do GameStatea preko čvora (`get_node("/root/GameState")`), ili smoke prepraviti da ne pravi red direktno.

Četiri postojeća smokea su prilagođena četvrtoj stazi, svaki s komentarom zašto. Nijedan stari test nije obrisan.

## FPS

Na laptopu, polje s 30 sjemenki, nivo 4:
- **+0,25 ms po frejmu** u prosjeku (4,30 → 4,55 ms od 16,7 ms koliko ima frejm na 60 FPS);
- to je unutar šuma između dva mjerenja bez boosta;
- slijetanje košta ~1,3–1,8 ms jednom po spoju, isto kao ručni spoj.

Poslije prvog mjerenja sam smanjio cijenu:

| Šta | Prije | Poslije |
|---|---|---|
| Značka | 15 draw poziva | 5 |
| Izbor para | ~1 ms | ~0,45 ms |

Detalji su u specifikaciji § 6. Na telefonu nije mjereno.

## Prijedlozi (nisam ih radio)

1. **Sjemenke na polju se ne snimaju.** To je od ranije, nije uvela ova funkcija: ako Android ubije igru usred runde, sjemenke s polja se izgube. Vrijedi posebna stavka.
2. **Analitika v2:** događaj `boost_buy {track, level}` i dnevni zbir auto spojeva. Bez toga ne znamo koliko se boost kupuje.
3. **Provjera na telefonu:** jedan prolaz s FPS overlayom na nivou 4 i punim poljem, kad emulator i telefon opet smiju.

## Pitanja za tebe

1. **Build 22 ili 23?** Moja preporuka je **build 23**, osim ako build 22 ionako čeka. Build 22 je već pun tvojih 16 izmjena, a ovo je nova mehanika u Areni koja zaslužuje svoj test na telefonu.
2. **Combo:** odlučio sam da se auto spoj ne broji u combo (ekonomija). Ako želiš da se broji, to je jedna linija, ali onda treba smanjiti combo coine.
3. **Cijena:** ista je kao za ostale staze. Ako ti je nivo 4 (svake 2 s) prejak za 5 × ★3 + 800 coina, najlakše je podići samo zadnji nivo ove staze.

## Git

- Grana: `claude/boost-auto-merge`, rebaseana na lokalni master `c4ac6e6` (Build 22 P8). Oba puta jedini konflikt bio je u `changelog.md` (svi unosi zadržani). `game_state.gd` se spojio sam.
- Zadnji commit: hash je u završnoj poruci sesije (commit ne može sadržati svoj hash)
- Nije pushano i nije spojeno u master.

## Povezano

- [[boost-auto-merge]] — specifikacija i pravila 1–9
- [[plan-build-22a]] · [[scope-i-granice]]
