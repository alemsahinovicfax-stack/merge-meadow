---
type: iskustvo
status: draft
milestone: M8
tags: [ui-redesign, shop, looks, mockup, kozmetika]
povezano:
  - shop-looks
  - kozmetika-3
  - kozmetika-2
  - vizuelni-jezik
ai_sažetak: "Spec mockupa Shop · Looks v3: sticky traka sekcija, mreža 2 kolone s izlozima, pop-up (sheet) za svaku stavku — Pip u ukrašenoj bini reaguje na tap, Meadow tint kao run kroz 8 sezona, Trail ukras uz stazu; kupovina i dalje direktno s kartice."
---

# Shop · Looks v3 — spec mockupa

> Mockup za odobrenje. U `game/` se ništa ne mijenja dok vlasnik ne odobri.
> Prototip: `design/ui-redesign/shop-looks/index.html`. Slike: `png/`. Video: `video/`.
> Mjere su u **CSS px** (telefon 405 × 900 = 1080 × 2400). U Godot: `px = css × 2,667`.

## 0. Šta se mijenja (ukratko)

| Danas | Novo |
|---|---|
| Jedna kolona, kartica 1032 × ~470, isti zeleni pregled za sve | **Mreža 2 kolone** s „izlozima": svaka stavka ima svoju ukrašenu scenu |
| Tap radi samo na dugmetu cijene | **Tap na karticu otvara pop-up**; dugme cijene i dalje kupuje direktno |
| Naslov slota (ikona + ime) | **Sticky traka sekcija** (skok na sekciju, brojač, filter) + zaglavlje sekcije s napretkom |
| Meadow = tamna staza s Pipom | Meadow = **živi run** s nijansom; u pop-upu kroz 8 sezona |
| Trail (paket 3) = statičan pregled | Trail = ukras uz desni rub staze, **prolazi pored Pipa** |
| Kupljeno = „Yours", oblačenje samo u Ormaru | Kupljeno = **„Wear"** na kartici i u pop-upu; nošeno = „Wearing" |

Album (slot `journal_frame`, Golden Album i ostali) **nije u ovom mockupu**. Sekcija postoji u listi kao rezervisano mjesto. Radi se poslije Journal mockupa.

## 1. Ekran Looks

### 1.1 Raspored (od vrha)

1. Hub zaglavlje (kit `phone.js`): coini, sjemenke, cvijeće, postavke.
2. Tenda s tabovima Seasons · **Looks** · Boosters (zajednička za cijeli Shop; ne mijenja se ovdje).
3. **Traka sekcija** (sticky, 56 visoka) — §1.2.
4. **Spotlight** „New in the meadow" (samo kad ima novih stavki) — §1.3.
5. Sekcije po slotu, redom iz `cosmetics.json` (`order`): **Pip · Meadow · Trail · Album**.
6. Kraj taba: pilula „Wardrobe" (kao danas) + red „New looks arrive with updates".

Rub stranice 12. Razmak kartica 10 (vodoravno) i 12 (okomito). Razmak između sekcija 28.

### 1.2 Traka sekcija (sticky)

- Pilule: ikona slota (iz `slots[].icon`) + ime + brojač „3/9" (kupljeno / ukupno). Visina 44, dodirna meta 48.
- Aktivna pilula (sekcija koja je trenutno pod trakom) = breskva `--peach`; ostale bijele s obrubom.
- **Tap** na pilulu: glatki skrol do zaglavlja sekcije (320 ms, `--ease-out`); zaglavlje bljesne (1,2 s, kao danas `SLOT_FLASH_SEC`).
- Pilula sekcije s novim stavkama ima ružičastu tačku (8 px).
- Desno: dugme **Filter** (48 × 44, ikona lijevka). Tap otvara mali meni (popover) ispod dugmeta:
  - `All looks` (default) · `Not yours yet` · `Yours`.
  - Izbor se pamti dok je igrač u Shopu. Kad filter nije `All`, dugme je breskva i ima tačku.
  - Prazna sekcija pod filterom pokazuje jedan red: „Nothing here yet" (sekcija se ne sakriva — skok i dalje radi).
- Kad slotova bude više od 4, pilule se skrolaju vodoravno (filter ostaje fiksan desno, s blagim rubnim zasjenčenjem preko pilula).
- Traka se „zalijepi" ispod tende čim njeno mjesto dođe do vrha; ispod nje tanka tvrda sjena (0 3 0).
- Scroll-spy: aktivna pilula se mijenja kad zaglavlje sekcije pređe 30 % visine stranice.

### 1.3 Spotlight „New in the meadow"

- Široka kartica (381 × 132): lijevo ilustracija paketa (mini scena), desno naslov paketa (`Trail decor`), red „6 new looks", pilula „Take a look ›".
- Pojavljuje se samo kad u katalogu ima stavki s `new_since == catalog_version` koje igrač nema.
- **Tap**: skok na prvu sekciju s novim stavkama (kao pilula).
- Bez odbrojavanja, bez „limited", bez cijene. Samo vijest (Pillar 2).
- Nestaje kad igrač kupi sve nove stavke ili dođe novi paket (tada pokazuje novi).

### 1.4 Zaglavlje sekcije

- Medaljon 40 (krug, boja slota) s ikonom slota, naslov `fs-h1` 24, ispod podnaslov 13:
  - Pip: „One look at a time · Home, Arena, Runs, Camp"
  - Meadow: „Tints the run lanes · every season"
  - Trail: „Decor beside the run lane"
  - Album: „Album frames" (rezervisano)
- Desno: pilula napretka „3 / 9" (mint kad je sve kupljeno: „All yours").

## 2. Kartice (izlozi)

Sve kartice su iste širine (2 kolone: 186,5 × N). Vrh kartice je **izlog**: zaobljen luk gore, krem okvir 4, unutra scena stavke. Ispod: ime, jedan red opisa, dugme.

### 2.1 Pip skin — kartica

| Dio | Mjera | Opis |
|---|---|---|
| Kartica | 186 × 292, radius 20, obrub 2,5 ink, sjena 0 4 0 | bijela; kupljena `#FFF6D6` |
| Izlog | 170 × 168, luk radius 70 gore / 12 dolje | scena skina (§4) u malom, bez čestica |
| Pip | ~118 visok, poza `pose_<skin>` (three_q) | stoji na postolju scene |
| Oznake | NEW (ružičasta pilula, gore lijevo), Special (lavanda, Sir Pip) | |
| Značka nošenja | krug 30, breskva, bijela kvačica, gore desno | samo kad je nošeno |
| Ime | 17 / 900 | jedan red, skraćuje se s „…" |
| Opis | 12,5 / 650, `--ink-sub` | iz `description`, jedan red |
| Dugme | 162 × 48, radius pill | §3 |

### 2.2 Meadow tint — kartica

- Ista kartica. Izlog pokazuje **pravu run stazu aktivne sezone** (3 trake, odozgo) s nijansom stavke, Pip odozgo u galopu (mirna sličica), 2 coina.
- Gore desno u izlogu: mali „mood" čip (sunce / mjesec / magla) u boji nijanse — samo ikona.
- Pošteno: izlog ne pojačava nijansu. Nijanse su suptilne (množenje 0,86–1,08), zato pop-up ima „Compare".

### 2.3 Trail — kartica

- Izlog: desni rub staze (uvećano), ukras stoji uz rub, dio Pipa u traci pored.
- Ukras je pravi SVG iz `game/assets/run/trail/` (paket 3).

### 2.4 Album — rezervisano

- Zaglavlje sekcije + 3 prazne kartice s isprekidanim obrubom i napomenom (samo u mockupu): „Album frames — dizajn poslije Journal mockupa".

### 2.5 Interakcija kartice

- **Tap na karticu** (bilo gdje osim dugmeta) → pop-up te stavke (§5).
- Pritisak: kartica se spusti 2 px (sjena 4 → 2), 80 ms. Okida na **puštanje**; ako se prst pomjeri > 10 px, to je skrol, ne tap.
- **Tap na dugme** → kupovina direktno (§3), pop-up se ne otvara.
- Dugi pritisak: ništa (bez skrivenih radnji).

## 3. Dugme i stanja kupovine (kartica i pop-up isto)

Tok je isti kao danas (`ShopBuyButton`, `UiCoinPrice`), samo s novim stanjima „Wear" / „Wearing".

| Stanje | Izgled | Tap |
|---|---|---|
| `coins.buy` | zlatno `--gold`, coin ikona + „2,500" | → `coins.confirm` |
| `coins.confirm` | ink, bijela kvačica + „2,500", traka ispod se skuplja 3 s | → kupovina; 3 s bez tapa → nazad na buy |
| `buying` | mint + „✓ Yours" + prsten (0,42 s), ukupno 0,6 s | — |
| `coins.short` | blijedo `#F1EAE0`, obrub ink 35 % | drhtaj 0,32 s + puls coin chipa + oblačić „Need 1,359 more coins" 1,6 s |
| `owned` (nije nošeno) | mint, „Wear" | → obuci; toast „Pip wears Frost Pip" |
| `wearing` | krem s mint obrubom, „✓ Wearing" | ništa (na kartici); u pop-upu ispod je link „Take off" |
| `money.buy` (Sir Pip kad se IAP vrati) | lavanda, „€3.99" | Play kupovina |
| `money.busy` | lavanda blijeda, tri tačke (jedini loop) | — |

- Poslije kupovine s kartice: Pip u izlogu skoči (`stage_hop`), coin chip „−2,500" (`_spend_pop`), kartica postaje krem. Ne otvara se ništa samo od sebe.
- Poslije kupovine u pop-upu: Pip uradi `apply` + potpis, iz bine pršti 8 čestica skina; dugme postaje „Wear" (jedan tap više — svjesno, da igrač bira kad obući).
- „Take off" vraća default slota (Classic Pip / Season colors / No decor).
- Pillar 2: nigdje nema odbrojavanja, popusta ni „samo danas". Svaki pop-up ima red „Looks only — no effect on play".

## 4. Bine (scene) za Pip skinove

Svaki skin ima svoju scenu, istu u izlogu kartice (mala, mirna) i u pop-upu (velika, s česticama). Ravne boje, ink obrubi kao Pip, bez blura.

| Skin | Scena | Čestice (pop-up) |
|---|---|---|
| Pip Blossom | Cvjetni voćnjak: grane trešnje u gornjim uglovima, travnati humak s ružičastim cvjetićima, klupica | latice padaju |
| Pip Sky | Brdo u oblacima: veliki oblaci u 3 sloja, zmaj (kite) na konopcu, maslačci | oblaci plove |
| Sir Pip | Turnir na livadi: zastavice na konopcu, šator na pruge, dvorac na brdu | zastavice vijore, zlatne iskre na tap |
| Frost Pip | Snježni voćnjak: smrznuto drvo, smetovi, mali snjegović | pahulje |
| Lantern Pip | Sumrak s lampionima: tamno nebo, mjesec, niz lampiona, visoka trava | krijesnice |
| Acorn Pip | Jesenji gaj: hrast, gomila lišća, žirevi | listovi padaju |
| Honey Pip | Pčelinji vrt: košnica na stalku, suncokreti, saće | pčele kruže |
| Gardener Pip | Povrtnjak: gredica, ograda, saksije, kanta | leptiri |
| Classic Pip (default) | Livada Country Bloom (za „Take off" i Ormar) | latice |

## 5. Pop-up (sheet) stavke

Jedan komponent za sve slotove; mijenja se samo bina (stage).

### 5.1 Okvir

- Sheet odozdo, visina 92 % ekrana (na 1080 × 1920: 94 %), radius 28 gore, krem `--cream`, sjena `--sh-sheet`.
- Zastor `--veil` (plum 48 %) iza. Tap na zastor = zatvori.
- Ulaz: sheet klizi gore 320 ms `--ease-out`, zastor fade 200 ms. Izlaz 200 ms `--ease-in`.
- Zatvaranje: X (48 × 48) gore desno, tap na zastor, sistemsko „nazad", povlačenje drške dolje > 120 px.
- Gore lijevo coin chip (stanje novčanika, isto kao u zaglavlju; pulsira na kupovinu i „short").

### 5.2 Sadržaj (odozgo)

1. **Bina** 381 × 400 (radius 22, okvir ink 2,5). Strelice ‹ › (48 × 48) na bokovima: prethodna / sljedeća stavka iste sekcije. Swipe lijevo-desno radi isto.
2. Tačke stranica ispod bine (koliko stavki ima sekcija; aktivna je breskva).
3. Oznake: NEW / Special.
4. Ime `fs-h1` 26 / 900, opis 15 / 650.
5. Red „Shows in": čipovi površina iz `applies_to` → `surfaces` (Home, Arena, Runs, Camp).
6. Red „Looks only — no effect on play" (ikona listića, 13).
7. **Dugme** 357 × 56 (§3), ispod link „Take off" kad je nošeno.

### 5.3 Pip skin — bina

- Pip (box 200) u pogledu `three_q` stoji na postolju scene, `stage_idle` petlja.
- Ulaz: `apply` skok (0,56 s), pa poza `pose_<skin>` 1,0 s, pa `stage_idle`.
- **Tap na Pipa** — redom, krug se ponavlja:
  1. potpis skina `sig_<skin>` (1,3–1,5 s),
  2. `binky` (skok s okretom, 1,1 s),
  3. `greet` (mahanje šapom, 1,4 s),
  4. `tap_giggle` (kikot, 0,7 s).
  Novi tap dok traje animacija prekida je tek poslije 50 % (da se ne „trza").
- **Tap na tlo** bine: Pip okrene glavu, pa skakuće (`hop`, pogled `side`, 0,42 s ciklus, 150 px/s) do mjesta tapa; stigne → `three_q` + mali skok. Granice: lijevo-desno unutar postolja.
- Oblačić „Tap Pip!" iznad Pipa 1,5 s poslije otvaranja, samo dok igrač prvi put ne tapne (pamti se po posjeti Shopu).
- Prekidač ispod bine: **Stage · Run** (segmented, 48 visok). „Run" pokazuje Pipa u ovom skinu u runu (§5.4 bina, bez nijanse), tap lijevo/desno mijenja traku.
- Sir Pip: kad Pip miruje 6–10 s, `idle_knight` (kaciga sklizne). Ogrtač ide `k_cape_idle`.

### 5.4 Meadow tint — bina „run kroz sezone"

- Bina je run odozgo: 3 trake, tlo, materijal staze, daljina, blizina i ambijent **iz Season Kita** (`seasons_kit.json` → `kits[*].run`), pomnoženo nijansom stavke (`look.tint`).
- Staza se kreće (skrol 520 px/s u bazi igre), Pip galopira (`run_gallop`, pogled `top`) i sam mijenja trake (`lane_left` / `lane_right`) svakih 1,4–2,2 s; povremeno coin (`pickup_coin`) i prepreka sezone koju zaobiđe.
- **Sezone se smjenjuju** svakih 3,5 s: Country Bloom → Frost Orchard → Lantern Meadow → Amber Canopy → Moonlit Warren → Coral Tide Garden → Starfall Glade → Ember Fen. Prelaz: novi sloj „dođe odozgo" sa stazom (kao da Pip pretrči granicu), 0,6 s. Ime sezone u pilulici gore lijevo.
- Ispod bine: 8 tačaka sezona (tap = skok na sezonu, auto-smjena pauza 6 s).
- Tap lijevo / desno od Pipa na bini = promijeni traku (igrač može „voziti").
- Dugme **Compare** (drži): dok je pritisnuto, nijansa je isključena („Season colors"). Natpis u bini „Season colors" dok se drži.

### 5.5 Trail — bina

- Ista run bina (§5.4), bez nijanse livade, s ukrasom stavke uz **desni rub** (x 995/1080, kao u igri).
- Ukras prolazi pored Pipa svakih ~2,6 s (u igri svakih 2800–4400 px — u pregledu češće, da se vidi). Njegov pokret (njihanje / okret / vijorenje / odsjaj) iz `trail_decor.json`.
- **Tap na ukras**: pokret jednom (≤ 1,5 s); luk i gljive poskoče (kao `ItemPreview` trail).
- Sezone se smjenjuju kao u §5.4 — vidi se da isti ukras stoji u svih 8 sezona.
- Red ispod: „One at a time, beside the lane. No effect on the run."

## 6. Animacije i trajanja

| Šta | Trajanje | Krivulja | Reduce motion |
|---|---|---|---|
| Pritisak kartice / dugmeta | 80 ms | linear | samo boja sjene |
| Skok na sekciju (skrol) | 320 ms | ease-out | trenutno |
| Bljesak zaglavlja | 1,2 s | — | ostaje (boja, bez pokreta) |
| Sheet ulaz / izlaz | 320 / 200 ms | ease-out / ease-in | fade 120 ms |
| Promjena stavke ‹ › | 260 ms klizanje bine | ease-out | trenutno |
| Pip ulaz (`apply`) | 0,56 s | iz klipa | poza bez skoka |
| Pip idle | 3,2 s petlja | iz klipa | mirna poza `pose_<skin>` |
| Tap na Pipa | 0,7–1,5 s | iz klipa | ostaje (odgovor na radnju), bez čestica |
| Tap na tlo (hod) | po udaljenosti, 150 px/s | — | isključen (Pip ostaje) |
| Čestice bine | petlja | — | isključene |
| Run skrol + galop | petlja | — | staza stoji, Pip u pozi galopa |
| Smjena sezone | 3,5 s + prelaz 0,6 s | ease-in-out | bez auto-smjene; tačke / strelice |
| Promjena trake | 0,12 s (kao `player.gd`) | quad-out | trenutno |
| Ukras uz stazu | iz `trail_decor.json` | — | miran; tap pusti pokret jednom |
| Kupovina (prsten) | 0,42 s / 0,6 s | cubic-out | prsten bez skale |
| Coin chip „−N" | 0,7 s | — | bez leta |

## 7. Skalabilnost

- Sekcije, pilule i kartice dolaze iz `cosmetics.json` (`slots`, `items`, `order`). Novi slot = nova sekcija i pilula, bez koda.
- Mreža 2 kolone raste u redove. Kartice imaju fiksnu visinu po slotu (Pip 292, Meadow 292, Trail 292).
- Traka sekcija se skrola vodoravno kad pilula ne stane; filter ostaje.
- NEW: oznaka na kartici, tačka na pilulici, Spotlight — sve iz `new_since` i `catalog_version` (kao paket 2).
- Redoslijed se ne mijenja kad igrač kupi stvar (nema preslagivanja); filter `Not yours yet` je način da se sakrije kupljeno.
- Kad sekcija pređe 16 stavki: prvih 8 + kartica „Show all 16" (otvara puni red) — tek tada, ne sad.
- Pop-up radi za svaki slot s `preview` vrstom: `companion` (Pip bina), `meadow` (run + nijansa), `trail` (run + ukras), `album` (kasnije).

## 8. Pristupačnost i dodir

- Dodirne mete ≥ 48 (dugmad 48–56, pilule 44 + 4 nevidljivo, X 48, strelice 48).
- Dugmad u skrol listi okidaju na puštanje; pomak > 10 px = skrol.
- Tekst ≥ 13 CSS px (34 u igri). Kontrast ink na kremi ≥ 7:1.
- Stanja se ne razlikuju samo bojom: buy ima coin, confirm kvačicu, wearing kvačicu + riječ.

## 9. Performanse (procjena za slabije telefone)

| Dio | Cijena | Kako |
|---|---|---|
| Lista (kartice) | ~0 ms po frejmu | izlog = jedna tekstura pečena jednom (scena + Pip poza), lijeno blizu vidljivog dijela (kao `async_atlas`) |
| Traka sekcija | ~0,05 ms | scroll-spy samo na `scroll` događaj |
| Pop-up Pip | +1,0–1,8 ms CPU | jedan `UiPip` (~30 spriteova) + bina iz 4–6 tekstura + ≤ 14 čestica |
| Pop-up run (Meadow / Trail) | +1,5–2,5 ms | `LaneBackground` slojevi se crtaju jednom, skrol samo pomjera; jedan `UiPip` top; jedan ukras |
| Smjena sezone | jednokratno 5–15 ms | `apply_theme()` gradi kit; ili 8 pečenih tekstura (bolje, +6 MB) |
| Memorija | +4 MB po atlasu skina | atlas samo za otvoreni pop-up + vidljive kartice (pečene, ~0,9 MB po izlogu na 1080) |

Cilj: pop-up ≤ 16,6 ms p95 na emulatoru Pixel 4 API 33. Mjeriti kao `cosmetics_2_bench`.

## 10. Plan za Godot (poslije odobrenja)

| Fajl | Šta |
|---|---|
| `game/scripts/ui/shop_screen.gd` | `_queue_looks`: traka sekcija, Spotlight, `GridContainer` 2 kolone po slotu; `_on_card_open(item_id)` otvara sheet |
| `game/scripts/ui/shop_look_card.gd` (novo) | zamjena za `ShopCosmeticCard` + `ShopPremiumLookCard`: izlog, ime, opis, dugme, oznake; signal `open_requested` |
| `game/scripts/ui/shop_look_window.gd` (novo) | peče scenu + Pip pozu u teksturu (SubViewport jednom), lijeno |
| `game/scripts/ui/look_sheet.gd` (novo) | pop-up: okvir, ‹ ›, info, dugme (isti `ShopBuyButton`), „Take off" |
| `game/scripts/ui/look_stage_pip.gd` (novo) | bina skina + `UiPip` + tap logika (redoslijed, hod do tapa) |
| `game/scripts/ui/look_stage_run.gd` (novo) | mini run: `LaneBackground`, `RunTrailDecor`, `UiPip` top, smjena sezona, Compare |
| `game/scripts/ui/looks_rail.gd`, `looks_filter_menu.gd` (novo) | sticky traka, scroll-spy, filter |
| `game/scripts/visual/ui_shop_v2.gd` | tokeni v3 (mjere iz ovog speca × 2,667) |
| `game/data/cosmetics/look_stages.json` (novo) | po stavci: scena, čestice, mood ikona |
| `game/assets/ui/shop/stages/*.svg` (novo) | slojevi bina (iz `design/ui-redesign/shop-looks/art/`) |
| Testovi | `shop_looks_v3_smoke` (tap otvara, kupovina s kartice i iz pop-upa, wear, take off, short), `touch_scroll_smoke` za mrežu, GUT za scroll-spy i filter |

Analitika: ništa novo obavezno; opcija rijedak događaj `look_view` (otvoren pop-up) — odluka vlasnika.

## 11. Pitanja za vlasnika

Vidi `docs/04-experience/ui-redesign/shop-looks.md` § Pitanja.
