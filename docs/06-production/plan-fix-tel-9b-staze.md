---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, run, input, touch, swipe]
povezano:
  - plan-fix-tel-9
  - input-touch
  - lane-run
ai_sažetak: "FIX-TEL-9b: brže skakanje po stazama — potez se okida čim prevlačenje pređe prag (prag → potez 66–350 ms → ≤ 1 frejm), svaki prst ima svoje sidro (brz drugi swipe, dva palca), cik-cak i namjerno dugo prevlačenje u jednom potezu (brz dug flick ostaje jedna staza), grm/coin se ne preskaču ni kad Pip preleti stazu u jednom frejmu. Kod gotov i testiran; čeka telefon."
---

# 9b — brže skakanje po stazama

> Roditelj: [[06-production/plan-fix-tel-9|plan-fix-tel-9]] · priručnik [[05-technical/godot/input-touch|input-touch]] · dizajn [[02-design/mehanike/lane-run|lane-run]] („responsivan swipe < 100 ms").
> Fajlovi: `game/scripts/run/player.gd` (prepisan), novi `game/scripts/dev/run_lane_swipe_smoke.gd` i `game/scripts/dev/run_lane_swipe_bench.gd` (+ `.uid`). `run_controller.gd` nije diran.
> **Status: kod gotov, testovi zeleni (2026-12-10); čeka probu na telefonu** (§ Otvoreno).

## Zahtjev

„Hoću brže skakanje s trake na traku. Ne mora biti brzina same animacije skoka, nego kad skočiš na traku, sljedeće skakanje malo čeka."

## Uzrok (kod prije 9b)

`player.gd`:

- `_input` na **pritisak** zapamti `_touch_start`; na **puštanje** (`ScreenTouch` / `MouseButton` released) zove `_handle_swipe(kraj)` → jedan potez ako je `|dx| ≥ 50` i `|dx| ≥ |dy|`.
- Dakle Pip krene tek kad prst **digne**. Prst pređe prag za ~35 ms, ali gesta traje 90–180 ms, a ko na kraju „drži" prst, čeka još duže (izmjereno ispod: **66–350 ms** od praga do poteza).
- Drugi potez traži novi pritisak → opet čeka svoje puštanje. To je „sljedeće skakanje malo čeka".
- Usput: jedno zajedničko sidro za sve prste (drugi palac prepiše `_touch_start` prvog), a cik-cak u jednom prevlačenju (desno pa lijevo) dao je **potez u pogrešnu stranu** (gleda se samo zbir: +150 − 200 = lijevo).
- Telefon uz svaki dodir šalje i emulirani miš (`DEVICE_ID_EMULATION`); stari kod ga je primao kao drugi izvor istog poteza (bez štete samo zato što je okidao na puštanje).
- Tween `position:x` 0,12 s (quad-out) nije uzrok: novi potez ga i prije prekida i kreće s trenutne x.
- Tastatura: nema ulaza za staze (samo dodir / miš) — ništa za mijenjati.

## Dizajn (urađeno)

1. **Okidanje tokom prevlačenja.** `ScreenDrag` (i pravi miš s pritisnutim lijevim dugmetom) — čim je `|dx| ≥ SWIPE_THRESHOLD` od sidra i pokret pretežno vodoravan (`|dx| ≥ |dy|`), potez se desi odmah, prst je još na ekranu.
2. **Sidro po prstu** (`SwipeStroke` po `index`-u dodira, miš = −1). Novi pritisak = novo sidro, bez hlađenja: drugi swipe se prima odmah, i dok prvi tween još traje; dva palca ne smetaju jedan drugom.
3. **Više poteza u jednom prevlačenju:**
   - **povratak** (cik-cak) `SWIPE_THRESHOLD` od najdalje tačke → potez nazad, odmah (jasna namjera); radi i iz zida (smjer se pamti i kad staze nema);
   - **isti smjer**: dok Pip još leti na stazu (tween 0,12 s), sidro ide s prstom — ostatak istog flicka se **ne broji**; kad Pip sleti, još `CHAIN_PX = 200` px (~1,3 cm) = još jedna staza.
   - Zašto ovako, a ne „isti prag ponovo": ista gesta je ranije uvijek bila jedna staza, pa igrači swipeaju i dugo. S pragom 50 za drugu stazu, flick od 2–3 cm sa ivične staze bi preskočio stazu (i u prepreku) — gore od čekanja. Prva verzija (sidro na tački poteza, `CHAIN_PX` 270, bez čekanja slijetanja) u benchu je flick od 2,5 cm sa staze 0 pretvorila u dvije staze → odbačena.
4. **Vertikala se ignoriše.** Pretežno vertikalan pokret nikad ne pomjeri Pipa; kad vertikala pređe prag, sidro klizne za prstom, pa vodoravni nastavak iste geste (L-potez) kreće ispočetka.
5. **Puštanje ne okida dvaput.** Puštanje je samo zadnji uzorak istog poteza (mjeri se od već pomjerenog sidra). Pritisak + puštanje bez ijednog `ScreenDrag` i dalje daju jedan potez. Otkazan dodir (`canceled`) se samo zaboravi.
6. **Emulirani miš** (`DEVICE_ID_EMULATION`) se ignoriše — gesta ide samo kroz touch (obrazac `touch_scroller.gd`, katalog #60). Pravi miš na kompjuteru radi kao prst.
7. **Isključen ulaz** (pauza, kraj runa) briše poteze u toku — prst koji je bio dolje ne pomjeri Pipa poslije „Keep running".
8. **Prag ostaje 50 px baze.** Širina je uvijek 1080 px baze (visoki telefon s `expand` raste samo u visinu), pa je 50 px ≈ 3,3 mm na ekranu širokom ~70 mm. Bench: prag 40 bi potez dao samo 4–5 ms ranije na flicku (10 ms na sporom potezu) — dobitak je u okidanju tokom prevlačenja, ne u pragu, a manji prag diže rizik slučajnog poteza od drhtaja palca. `run_redesign_smoke` i dalje drži 50 i 0,12.
9. **Tween ostaje 0,12 s** quad-out: Pipova animacija `lane_left/right` (animations.json) je složena baš na 0,12 s, Pip izađe iz zone prepreke za ~14 ms poteza, a vlasnik kaže da brzina skoka nije problem.
10. **Kolizije pri brzim potezima (provjera puta).** Dva poteza zaredom pretvore let u jedan tween preko dvije staze (do ~140 px po fizičkom frejmu na 60 FPS), a na sporom telefonu / zastoju frejma Pip pređe i cijelu stazu odjednom. `area_entered` uzorkuje samo pozicije, pa grm na šavu ili coin u stazi kroz koju Pip samo protrči padnu između dva uzorka. Zato `player._physics_process`: kad je korak ≥ `SWEEP_MIN_PX` (100 px — ispod najuže zone preklapanja: sjeme 108, coin 128, grm 176, gdje `area_entered` dokazano ništa ne preskoči), pravougaonik tijela od prošle do sadašnje x se provjeri protiv grupa `reward_bush` i `pickup` (grubo sito po centru, pa tačan oblik: pravougaonik / krug) i pozove `collect()` (idempotentan). **Prepreke ne** — ostaju na `area_entered`, brži potez ne uvodi novi način pada. Teleport (`reset_lane`, `_apply_lane(false)`) ne provjerava put.
11. **Vodič `run_swipe`** broji smjerove iz `lane_changed` (run_controller) — signal isti; lekcija radi i s cik-cakom u jednom prevlačenju. `_handle_swipe(kraj)` i `_touch_start` ostaju kao stari put za `guide_smoke` / `fix_tel6_smoke`.
12. Zvuk / haptika nepromijenjeni: svaki potez = jedan `lane_changed` = jedan „fwip"; potez u zid ne emituje ništa.

## Test

`run_lane_swipe_smoke.gd` — **pravi** `InputEventScreenTouch` / `InputEventScreenDrag` kroz `root.push_input` (obrazac `touch_scroll_smoke`), uz emulirani miš prije svakog dodira prsta 0 kao na Androidu:

1. prevlačenje preko praga mijenja stazu **prije** puštanja (na prvom uzorku ≥ 50 px, Pip se pomjera dok je prst dolje); nastavak do prag + CHAIN − 20 i puštanje = i dalje jedna staza;
2. desno, prst stane dok Pip sleti, pa dalje = **dvije staze** u jednom prevlačenju; brz flick od 3 cm (sav prije slijetanja) = jedna; nastavak poslije slijetanja kraći od `CHAIN_PX` = jedna;
3. dva swipea zaredom = dvije staze; drugi swipe u **istom frejmu** kad prvi prst digne (prvi tween tek krenuo) primljen odmah; dva palca preklopljeno = oba poteza;
4. cik-cak u jednom prevlačenju = desno pa lijevo (mali povratak < praga = ništa); zid = bez signala, povratak iz zida okida odmah;
5. tap, mali pomak, vertikala, strma dijagonala = ništa; vertikalni početak pa vodoravno = jedna staza;
6. pritisak + daleko puštanje bez drag uzorka = tačno jedan potez; otkazan dodir = ništa;
7. bez emuliranog miša isto; pravi miš okida tokom prevlačenja; miš bez dugmeta (hover) ništa;
8. ulaz isključen usred poteza → isti prst poslije ništa, novi swipe radi;
9. provjera puta: teleport preko šava ne kupi; **kontrola** — bez provjere puta (Pipov `_physics_process` ugašen) skok preko šava u jednom fizičkom frejmu promaši grm, s provjerom ga pokupi; skok 0 → 2 pokupi coin u stazi 1, a prepreka u stazi 1 ne obara; dva swipea u istom frejmu (0 → 2 jednim tweenom) preko grmova na **oba** šava pokupe oba, na običnoj brzini i na 15 FPS; držani dug potez preko grma ga pokupi;
10. lekcija `run_swipe` (MM_GUIDE): svijet stoji, pravi swipe desno (lekcija još traje) pa lijevo → lekcija završi (ne kao Skip), run nastavi.

**Mutacije** (privremene kopije `player.gd` kroz isti smoke, pa obrisane): stari `player.gd` pada na 20+ provjera; bez čekanja slijetanja padaju „brz flick 3 cm" i „nastavak kraći od CHAIN"; bez provjere puta padaju skok preko šava, coin u stazi 1 i grm na šavu 0 pri 15 FPS (na 60 FPS ga `area_entered` uhvati — kako i treba po računu); bez filtera emuliranog miša 7 provjera dobije duple poteze. Smoke prolazi 3× zaredom paralelno pod opterećenjem.

`run_lane_swipe_bench.gd` (`-- --old=<putanja>` za stari `player.gd`): iste geste za stari i novi kod, uzorci prsta svakih 1 ms, isporuka jednom po frejmu 60 Hz (kao `use_accumulated_input`), emulirani miš uz dodir, stvarno vrijeme (Pipov tween teče).

## Rezultati

Bench (ms od pritiska prsta; „prag → potez" = od trenutka kad prst pređe 50 px):

| Gesta | Staze stari → novi | 1. potez stari → novi | Prag → potez stari → novi |
|---|---|---|---|
| kratak flick 1 cm / 90 ms | 1 → 1 | 100 → **50** | 66 → **16** |
| flick 2 cm / 140 ms | 1 → 1 | 150 → **50** | 113 → **13** |
| swipe pa drži 120 ms | 1 → 1 | 283 → **50** | 239 → **6** |
| spor potez 2 cm / 350 ms (staza 0) | 1 → 1 | 383 → **100** | 292 → **9** |
| spor potez 3 cm / 400 ms (staza 0) | 1 → **2** | 433 → **83** | 351 → **1** |
| dva flicka, prst gore 70 ms | 2 → 2 (2. potez 250 → **200**) | 100 → **50** | 66 → **16** |
| flick desno pa lijevo | 2 → 2 (2. potez 250 → **200**) | 100 → **50** | 66 → **16** |
| cik-cak u jednom prevlačenju | **lijevo (pogrešno)** → desno, lijevo | 233 → **50** | 194 → **11** |
| dug potez 4 cm / 350 ms (staza 0) | 1 → **2** (67, 283) | 350 → **67** | 287 → **4** |
| flick 2 / 2,5 / 3 cm sa staze 0 | 1 → **1** | 150–183 → **50** | 113–146 → **13** |

- Prag → potez: **66–351 ms → 1–16 ms** (ostatak je samo čekanje sljedećeg frejma; cilj dizajna < 100 ms ispunjen).
- Prst pređe 30 / 40 / 50 / 60 px za 25 / 30 / 34 / 38 ms (kratak flick) i 69 / 81 / 91 / 101 ms (spor potez) → prag 40 umjesto 50 = 4–10 ms; ostaje 50.
- Provjera puta: radi samo na koraku ≥ 100 px (jedan potez na 60 FPS: 0 puta; dva poteza u istom frejmu: ~2 fizička frejma). Cijena jednog poziva u debug binarnom headless na ovom laptopu (pod opterećenjem drugih agenata): ~0,1–0,2 ms kad je sve daleko, do ~1,3 ms u najgorem slučaju (30 coina tik uz put) — rijetko i kratko.

Smokeovi (izolovani APPDATA): `run_lane_swipe_smoke` OK, `run_redesign_smoke` OK, `run_hud_v2_smoke` OK, `run_pickups_smoke` OK, `run_head_contact_smoke` OK, `touch_scroll_smoke` OK, `run_smoke` OK, `tutorial_flow_smoke` OK. `guide_smoke`: dio za run (`run_swipe`, `run_obstacle`) prošao; pada kasnije na lekcijama Homea/Campa (`home_pick` ostaje aktivan — posao 9c/9d u toku). `fix_tel6_smoke`: provjere poteza (visina zvuka desno/lijevo, zid) prošle; pada na prewarmu hub stranica / run scene — **isto i sa starim `player.gd`** (provjereno). `levels_endless_smoke`: pada na Endless rekordu („Best 0:30", „New best!") — **isto i sa starim `player.gd`** (provjereno). Dakle nijedan od ta tri pada nije 9b.

## Otvoreno (telefon)

- Osjećaj na telefonu: da li je okidanje na 50 px (~3 mm) dovoljno brzo i bez slučajnih poteza.
- Dugo prevlačenje: spor potez od ~3 cm sa ivične staze sada daje dvije staze (namjerno: „prst ide dalje = Pip ide dalje"). Ako vlasnik to ne želi → `CHAIN_PX` gore (npr. 300) ili ugasiti (vrlo velik broj); brzi flickovi do 3 cm su u svakom slučaju jedna staza.
- Cik-cak u jednom prevlačenju je nov (prije je davao pogrešan smjer) — provjeriti da povratak prsta na kraju swipea ne pravi neželjen potez nazad (treba ≥ 3 mm unazad).

> **Nastavak (build 21, 10c, 2026-12-21):** `CHAIN_PX` 200 → 70 px, put tokom skoka se broji, druga staza okida pri slijetanju i kad prst stoji — [[build-21/P09-10c-staze|P09-10c-staze]].
