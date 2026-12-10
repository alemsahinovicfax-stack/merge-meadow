---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, run, grm, art, fx]
povezano:
  - plan-fix-tel-9
  - plan-fix-tel-8a-run-rasipanje
ai_sažetak: "FIX-TEL-9a: grm u runu pokazuje tačno nagradu — cvijet te vrste (T2 crtež) viri iz grma, 2 sjemena = 2 cvijeta, N coina = N nacrtanih (1–5); vrsta se bira pri spawnu (korpa ×2 ostaje); novi sezonski izgled grma (generator, 3 oblika × flip × blaga nijansa), isti crtež leti u brojač."
---

# FIX-TEL-9a — Grm: prava nagrada viri iz grma + sezonski izgled

> Roditelj: [[plan-fix-tel-9|FIX-TEL-9]] · 2026-12-10 · agent „run-grm"

## Zahtjev vlasnika

„Lagani redizajn grmova u runu. Grm treba da odgovara cvijetu koji je u njemu — ako je npr. crveni cvijet rijetkosti 2 iz prve sezone, baš taj cvijet viri iz grma. Ako su 2 cvijeta, pokupe se 2 i 2 vire iz grma. Teksturu i boje grma prilagoditi po sezoni, da je svaki grm malo drugačiji. Isto za coine: 4 coina u grmu → nacrtaj 4; 3 → 3; 2 → 2; 1 → 1. Nisam siguran da uopšte imamo opciju 2 cvijeta iz grma — ako nemamo, dodaj."

## Nalazi iz koda (stanje prije)

| Šta | Gdje | Danas |
|-----|------|-------|
| Nagrada | `UiRun.roll_bush_reward(roll, amount_roll)` | 60 % coin **3–5**, 40 % sjeme **1–2** (50 / 50). **2 sjemena iz grma POSTOJE** (20 % svih grmova) — samo se nisu vidjela. Coin 1–2 se nikad ne dobije. |
| Vrsta sjemena | `run_controller._on_bush_collected` | Bira se tek **pri skupljanju** (`_pick_seed_type_id()` → `GameState.pick_run_seed_type`, korpa ×2) — grm nije ni mogao znati šta nosi. |
| Crtež | `reward_bush.gd` | Back + **jedan** `icon_coin` (64 px) ili **jedna** `icon_seed` vrećica + Front, bez obzira na iznos i vrstu. |
| Sezonski izgled | `assets/run/bush/bush_<sezona>_{back,front,leaf}.svg` (CD paket run_hud_v2) | 8 sezona = **isti oblik**, druga boja + sitan ukras (tratinčice, snijeg, zvijezde…). Amber izgleda kao vekna hljeba; 5 od 8 sezona su skoro iste zelene. Svaki grm iste sezone je identičan. |
| Let | `run_bush_fx.gd` → `ScatterBurst` | Coini: max **4** komada (i za 5); sjeme: T1 **sadnica** (`PickupFx.seed_piece`), max 2. |
| Učitavanje | `RewardBush.bush_texture` | `ResourceLoader.exists` + `load` na svaki spawn (2 dijela × 2 provjere diska). |

Bench prije (laptop, headless, `run_bush_cpu_bench.gd`, min / medijan): spawn **325 / 556 µs**, collect **598 / 1058 µs**, let **45 / 112 µs/frejm**, prepare hladno 8 sezona **154 ms** (max 59 ms); 5 čvorova po grmu. `run_pickups_cpu_bench.gd` prije: ref 142, idle10 193 / 382, fx_typical 86 / 101, fx_worst 1585 / 2058 µs.

## Odluke

### 1. Vrsta i iznos se odluče pri spawnu
`run_controller._spawn_bush` baci `roll_bush_reward` (isti potpis — `economy_sim.gd` ga koristi) i za sjeme **odmah** bira vrstu kroz `_pick_seed_type_id()` (= `GameState.pick_run_seed_type`, korpa ×2 i rariteti levela ostaju). Grm nosi `reward_type_id`; `_on_bush_collected` dodijeli **baš tu** vrstu (rezervni izbor samo ako je prazno — stari testovi koji ručno prebace grm u sjeme). Jedna vrsta × iznos (ne dvije različite): poruka „+2 Tulip" ostaje jasna, a očekivanje po vrsti je isto.

### 2. Koji crtež cvijeta: **T2** (pun cvijet), odrezan (`PickupArt.plant(type, 2)`)
- T1 je sadnica (dva listića + sićušan pupoljak) — „crveni tulipan" se ne prepozna; to je crtež SJEMENA na stazi.
- T3 je kristalna verzija (spajanje) — obećavala bi T3 nagradu, a grm daje sjeme.
- T2 je prirodni cvijet vrste u pravim bojama (tulipan crven, suncokret žut…) → čita se kao „taj cvijet". Odrezan po `FlowerCropTable` (isti AtlasTexture kao pickupi), bez `get_image()`.
- Oblik je različit (h/w 0,43 lokvanj … 2,4 krokus) → cvijet se skalira u kutiju i **sakrije se samo dno** iza prednjeg grma: visoki cvjetovi (stabljika) ~40 %, žbunasti ~28 %, niski / široki (lokvanj, bundeva) ~12 % — glava uvijek viri.

### 3. Raspored nagrade (koordinate crteža 120 × 140, sve u `UiRun`)
- **Cvijet ×1**: sredina, glava iznad prednjih grudvi (vrh ~y 22). **×2**: lijevo / desno (x ≈ 42 / 78), nagnuti ∓10°, desni malo niži — oba ista vrsta.
- **Coini 1–5** (podržano svih 5, iako danas ispadne samo 3–5): gomilica u dva reda, svaki komad vidljiv cijelim licem: 1 = jedan veći; 2 = jedan do drugog; 3 = 2 dolje + 1 gore; 4 = 3 + 1; 5 = 3 + 2. Donji red je malo zavučen iza prednjih grudvi („u grmu"). Veličina 52 → 40 px kako raste broj.
- Raritet (FIX-TEL-8d, samo boja): probati mali oreol boje rariteta (isti `halo2` / `halo3` iz atlasa pickupa, kao sjeme na stazi) iza glave cvijeta — **odluka po slikama** (ako guši crtež, bez oreola).
- Blaga varijacija po grmu: ±3 px / ±4° pomak komada (determinističan po `variant`), nikad preko granice čitljivosti.

### 4. Sezonski izgled: novi generator `scripts/art/run_bush_gen.py`
- Isti „sticker" stil kao cvijeće (tamni obrub iste nijanse, ravne boje, bez blura / gradijenta), ali **tekstura po sezoni**: Country — okrugle grudve, listići + tratinčice; Frost — snježne kape i iskrice; Lantern — tamnozelen, krijesnice + lampion; Amber — šiljato jesenje lišće (narandžasto / crveno) + žir; Moonlit — plavo-tirkizan, srebrne iskrice + mjesec; Coral — koraljni prsti, polipi, školjka; Starfall — metvica + ljubičaste tačke, zlatne zvijezde; Ember — šaš / rogoz iza grma, žeravice.
- **3 oblika po sezoni** (`back` / `front`, v0 zadržava staro ime fajla, `_v1`, `_v2` novi) + list za burst po sezoni (javor za Amber, vlat za Ember…). Vrh kupole (~y 28) i vrh prednjih grudvi (~y 76) isti u svim oblicima → nagrada uvijek sjedne isto.
- Po grmu (pri spawnu, bez troška po frejmu): oblik 0–2, **flip** lijevo / desno, nijansa (modulate ≤ 1, ±4 % vrijednosti, blagi topli / hladni pomak). 8 × 3 × 2 = 48 oblika + nijansa.
- Footprint ostaje 120 × 140 (viri 25 px u svaku stazu), hitbox 120 × 160 nepromijenjen.

### 5. Let = isti crtež
`RunBushFx.play` leti s **istim teksturama**: T2 cvijet te vrste u SeedChip (1–2 komada), `icon_coin` u CoinChip — **N komada za N coina** (`BUSH_MAX_FLY_SPRITES` 4 → 5; budžet prsten 1 + listova 6 + 5 = 12 ≤ 12). Poruka „+N Ime" ostaje (bez pozadine, FIX-TEL-8a). Reduce motion: 1 komad (ScatterBurst), bez idle njihanja.

### 6. Performanse
- Grm = Visual + **jedan** crtež (back, oreol, nagrada, front u jednom `draw` — keširane naredbe, nema `_draw` po frejmu, njihanje je i dalje Tween na `Visual`) + CollisionShape2D → manje čvorova nego prije.
- Teksture grma u statičkom kešu (`RewardBush`), `RunBushFx.prepare` na startu runa zagrije svih 3 oblika sezone + T2 isječke vrsta sezone → spawn ne dira disk.
- Bench prije / poslije: `run_bush_cpu_bench.gd` (novi) + `run_pickups_cpu_bench.gd`.

### 7. Iznosi
Bez promjene (coin 3–5, sjeme 1–2) — sim ne treba. Ako vlasnik hoće i 1–2 coina u grmu, to je jedna konstanta (`BUSH_COINS`) + sim; crtež već podržava 1–5.

## Fajlovi (samo ovi)

`scripts/run/reward_bush.gd`, `scripts/run/run_bush_fx.gd`, `scripts/visual/ui_run.gd` (bush dio), `scripts/run/run_controller.gd` (samo `_spawn_bush` / `_on_bush_collected`), `assets/run/bush/*` (+ `.import`), `scripts/art/run_bush_gen.py`; testovi `scripts/dev/run_bush_v2_smoke.gd` (novi), `run_hud_v2_smoke.gd` (5 komada umjesto 4), `run_bush_capture.gd` (snimke), `run_bush_cpu_bench.gd` (bench). `economy_sim.gd` se ne dira.

## Test plan

1. `run_bush_v2_smoke.gd` → `run_bush_v2_smoke OK`:
   - spawn: sjeme-grm ima `reward_type_id` iz bazena sezone; nacrtani cvijet = `PickupArt.plant(type, 2)`; broj nacrtanih cvjetova = iznos (1 i 2);
   - collect: `seeds_by_type[type]` +iznos **baš za nacrtanu vrstu**; komadi u letu = isti T2 crtež, broj = iznos;
   - coin-grm 1…5: nacrtano tačno N `icon_coin`, kolekcija +N, let N komada;
   - korpa: s izabranom vrstom u bazenu, vrsta grma se bira kroz `pick_run_seed_type` (×2) — statistički (≥ 1,6 × udio bez korpe na 4000 izvlačenja);
   - sezone: sve 3 varijante × back / front / leaf × 8 sezona se učitavaju (`ResourceLoader.exists` + tekstura 120 × 140);
   - varijacija: različiti `variant` daju različit oblik / flip / nijansu; isti `variant` isto;
   - Reduce motion: nema idle tweena, let 1 komad, nagrada i dalje stiže u čip;
   - čvorovi: grm ≤ 5 čvorova, nijedan `_process`.
2. Postojeći: `run_hud_v2_smoke`, `run_pickups_smoke`, `loot_boost_twin_smoke`, `scatter_burst_smoke`, `reduce_motion_smoke` zeleni.
3. Bench prije / poslije (gore). Snimke `run_bush_capture.gd` prije / poslije za 8 sezona → `fix-tel-9-slike/9a_*.png` (vitrina: coini 1–5, sjeme 1 / 2 po raritetu, 5 varijanti iste nagrade; kadar u igri).

## Rezultati

**Gotovo 2026-12-10.** Grm pokazuje tačno nagradu, a u letu je isti crtež. Iznosi su nepromijenjeni (coin 3–5, sjeme 1–2), pa sim ne treba.

### Šta je urađeno
- **Spawn odlučuje sve.** `_spawn_bush` bira iznos (`roll_bush_reward`, isti potpis), vrstu (`_pick_seed_type_id` → `pick_run_seed_type`: korpa ×2 i rariteti levela) i `variant`. `_on_bush_collected` dodijeli `bush.reward_type_id`. Rezervni izbor ostaje samo za stare testove koji grm ručno prebace u sjeme.
- **Crtež.** Grm = `Visual` → `Art` (jedan `draw`: back → disk rariteta → nagrada → front) + `CollisionShape2D`. To su **3 čvora umjesto 5**, bez `_process`; njihanje je Tween na `Visual`.
  - Cvijet je **T2 isječak** (`PickupArt.plant(type, 2)`).
  - 2 sjemena = 2 ista cvijeta (lijevo / desno, ∓10°).
  - Coini: 1–5 u gomilici (`BUSH_COIN_LAYOUT`).
- **Raritet (FIX-TEL-8d).** Mali **disk** `rarity_bg_color` (alpha 0,85) s tankim rubom `rarity_edge_color` iza glave cvijeta — plavo / ljubičasto / zlatno, bez zvjezdica. Nazubljeni `halo2` / `halo3` iz atlasa staze je proban i **odbačen**: iza glave je izgledao kao dodatne latice, a manji je bio šum. Bez oreola je najčistije, ali se onda raritet ne vidi. Isključuje se jednom konstantom: `UiRun.BUSH_FLOWER_HALO`.
- **Veličina.** Crtež grma je **10 % veći** (`BUSH_ART_SCALE` 1,1, oko pivota). Back / front SVG su importovani sa `svg/scale` 1,25, pa je crtež oštar. Bez toga se 4–5 coina i sitni cvjetovi slabo čitaju na kadru 1080 × 1920. Hitbox (`BUSH_HIT`) i šav su isti; vizuelno grm viri ~31 px u stazu umjesto 25.
- **Oblik cvijeta.** Niski / široki cvjetovi (lokvanj, bundeva) dobiju širu kutiju: ×1,3, a u paru ×1,12. Sakriva se samo dno (40 / 28 / 14 % po obliku, min 5 px).
- **Sezone.** `scripts/art/run_bush_gen.py` (deterministički, `zlib.crc32`) generiše 8 sezona × 3 oblika × back / front + list = **56 SVG-ova** (24 prepisana, 32 nova + `.import`). Svaka sezona ima svoju teksturu i ukras: tratinčice / djetelina, snježne kape, krijesnice + lampion, javorovo lišće + žir, mjesec + iskrice, koraljni prsti + školjka, zvijezde + kometa, rogoz + žeravice. Svaki grm dodatno dobije oblik 0–2, flip i blagu nijansu (`bush_look(variant)`).
- **Let.** `BUSH_MAX_FLY_SPRITES` 4 → 5, pa 5 coina = 5 komada (budžet 1 + 6 + 5 = 12). Sjeme leti kao isti T2 cvijet, 1–2 komada. Reduce motion: 1 komad, bez njihanja.
- **Učitavanje.** `prepare` na startu runa sinhrono učita samo list. Oblici grma (`BackgroundLoad`) i T2 cvjetovi vrsta koje mogu izaći (`FlowerAssets.prefetch`, samo otključane) idu u pozadinski thread. Spawn ne dira disk.

### Testovi (svi zeleni)
- `run_bush_v2_smoke OK` (novi) provjerava:
  - pravila iznosa i rasporeda;
  - 8 sezona × 3 oblika × back / front + list;
  - T2 isječak svake vrste i da glava viri;
  - determinističnost varijanti;
  - grm sjemena ×1 / ×2 (nacrtana vrsta = dodijeljena, disk rariteta, let = isti crtež, poruka);
  - coin 1–5 (nacrtano / dodano / u letu = N);
  - korpu: 1500 spawnova, udio `ice_crocus` 0,23–0,27 bez korpe (očekivano 0,244) i 0,38–0,41 s korpom (0,392);
  - Reduce motion i ≤ 3 čvora.
  
  Mutacija (T1 umjesto T2) → pada, exit 1.
- `run_hud_v2_smoke OK` (5 komada umjesto 4, novi čvorovi), `run_pickups_smoke OK`, `loot_boost_twin_smoke OK`, `scatter_burst_smoke OK`, `reduce_motion_smoke OK`, `run_lane_swipe_smoke OK`.

### Bench poslije
Laptop, headless. Paralelno su radili drugi agenti, pa su medijani šumni; ref je 151–165 µs, a prije 142.

| `run_bush_cpu_bench` | Prije (min / med) | Poslije (min / med, 2–4 runde) |
|---|---|---|
| spawn | 325 / 556 µs | 276–401 / 297–624 µs |
| collect | 598 / 1058 µs | 440–760 / 547–1027 µs |
| let (po frejmu) | 45 / 112 µs | 38–50 / 42–75 µs |
| prepare hladno, 8 sezona (glavni thread) | 154 ms (max 59) | **91–98 ms (max 21–23)** |
| prvi grm sa sjemenom odmah poslije prepare (čeka thread) | — | med 5–13 ms, max 18–31 ms |
| prvi grm sa sjemenom 45 frejmova poslije (kao u igri) | — | 0,7–1,2 ms |
| čvorova po grmu | 5 | **3** |

Prva verzija je grijala sve oblike i T2 cvjetove sinhrono. To je dalo 650–740 ms za 8 sezona, pa je prepare prebačen u pozadinski thread.

`run_pickups_cpu_bench` ne dira grm i u šumu je isti: idle10 min 75–121 (prije 193), fx_typical min 74–318 (86), fx_worst min 635–1595 µs (1585).

### Slike (`fix-tel-9-slike/`)
- `9a_prije_<sezona>.png` / `9a_poslije_<sezona>.png` — vitrina za 8 sezona. Redovi: coini 1–5; sjeme r1 ×1, r1 ×2, r2 ×1, r2 ×2, r3 ×1; 5 varijanti istog grma (3 coina); ostale vrste.
- `9a_prije_igra_country_bloom.png`, `9a_poslije_igra_country_bloom.png`, `9a_poslije_igra_amber_canopy.png` — kadar u igri.
- `9a_poslije_izbliza.png` — 2 tulipana / 5 coina (Country) i 2 Aurora tulipana / 5 coina (Starfall), izbliza.
- `9a_poslije_let_sjeme.png`, `9a_poslije_let_coini.png` — 230 ms poslije skupljanja: 2 ista cvijeta / 5 coina lete u čip, poruka „+2 Tulip" bez pozadine.

### Otvoreno
- **Coin 1–2 se nikad ne dobije** (roll je 3–5). Crtež podržava 1–5. Ako vlasnik hoće i manje iznose, mijenja se `BUSH_COINS` + sim.
- Sjeme > 2 iz grma se ne događa. Da se ikad doda, crtaju se najviše 2 cvijeta (`SEED_FLYERS` 2), a dodijeli se puni iznos.
- Disk rariteta je diskretan. Ako ga vlasnik ne želi: `BUSH_FLOWER_HALO := false`.
- Pregled na telefonu (`phone-like-run.ps1`) nije rađen — samo kadar 1080 × 1920 na laptopu.
