---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, izvjestaj, playtest, run, polje, kamp, boostovi]
povezano:
  - plan-fix-tel-9
  - telefon-playtest-1209b-izvjestaj
  - CHECKPOINT
ai_sažetak: "Izvještaj FIX-TEL-9 (2026-12-10): grm s pravom nagradom i sezonskim izgledom, brže staze, polje bez stropova + Pip hoda do cvijeta, boost bez resursa vodi u Camp, Camp čuva cvijeće za boostove, korpa +20 % samo za izabrano sjeme, revive broji run jednom, slider na tap, album bez T3; build 19, odluke za vlasnika i lista za telefon."
---

# FIX-TEL-9 — izvještaj (2026-12-10)

> Plan: [[plan-fix-tel-9|FIX-TEL-9]] (podplanovi 9a–9f) · prethodni krug: [[telefon-playtest-1209b-izvjestaj|1209b]] · slike: `fix-tel-9-slike/`

## 1. Šta je urađeno

### 9a Grm pokazuje nagradu
- Vrsta sjemena se bira **kad se grm pojavi** (korpa i rijetkost i dalje važe), pa crtež i nagrada su isti.
- Iz grma viri **T2 cvijet te vrste**; 2 sjemena = **2 cvijeta** (opcija 2 je već postojala: grm daje 1–2 sjemena ili 3–5 coina). Coini: nacrtano **tačno koliko ih ima** (podržano 1–5).
- Svaka sezona ima svoj grm (boje i tekstura), 3 oblika + okret + blaga nijansa po grmu — 56 SVG-ova iz `scripts/art/run_bush_gen.py`. Grm je 10 % veći da se 4–5 coina čitaju.
- Iza cvijeta mali disk u boji rariteta (plava / ljubičasta / zlatna). Isti crtež leti u brojač (5 coina = 5 komada).
- Teksture se učitavaju u pozadini (prva verzija je start runa produžila za 0,7 s — katalog #87). Bench: spawn / skupljanje u šumu, start runa 154 → ~95 ms.
- Slike: `9a_prije_*` / `9a_poslije_*` za svih 8 sezona, `9a_poslije_izbliza.png`, `9a_poslije_let_*.png`.

### 9b Brže skakanje po stazama
- Uzrok: potez se okidao tek kad **podigneš prst**, pa je svaki sljedeći čekao novo podizanje.
- Sad: Pip skoči čim prst pređe ~3 mm u stranu. Od praga do skoka **66–351 ms → najviše 1 frejm**; drugi potez se prima odmah (i usred skoka, i s dva palca); povratak u istom potezu (cik-cak) radi.
- Isti smjer u jednom dugom potezu: druga staza tek poslije još ~200 px, da brzi kratki potez ne preskoči dvije staze u prepreku.
- Pri brzom prelazu Pip ne preskoči grm ni coin (provjera putanje).

### 9c Polje bez stropova + Pip hoda do cvijeta
- Uzrok „ne pušta ništa": dnevni stropovi **60 coina i 6 sjemena** — poslije ~4 runa svako branje je davalo 0, a poruka se pokazala samo jednom dnevno (katalog #85).
- Sad: **coini svaki put** kad cvijet izraste (runovi / vrijeme); **sjeme 60 %**, svaki cvijet najviše **jednom dnevno**. Stari saveovi se učitavaju bez problema.
- Pip **ode do cvijeta** koji tapneš — i gore u zadnji red — kroz prolaze između redova, i **smanji se po perspektivi** (zadnji red 0,58, srednji 0,75, prednji 0,90, kod kuće 1); cvijeće ispred njega se crta preko njega. Isto na visokim i niskim telefonima.
- Slike: `9c_pip_back.png`, `9c_pip_front.png`, `9c_pip_walk.png` (+ `_short` za 16:9).

### 9d Boost bez resursa → Camp
- Tap na boost bez dovoljno resursa: dugme se trese do kraja, pa hub **ode u Camp** na pravi tab (Flowers ako fali cvijet, Seeds ako fale samo coini).
- Cvijet koji fali: **roza okvir blinka**, čip se trese, oblačić **„Need 3 more Barn Tulip"**.
- Coini: isto na **coin čipu gore** — „Need 60 more coins" (ako fale samo coini, i savjet „Trade spare seeds for coins").
- Cvijeta nema u Campu: privremeni **„duh" čip** — siva silueta, „Not in your Camp", „0 / 5", i uputa „Merge its seeds in the Arena".
- Tap bilo gdje ili 3,2 s zatvara; Reduce motion: bez tresenja / blinkanja, okvir i tekst ostaju. Nikad ne šalje u Shop.

### 9e Camp čuva cvijeće za boostove
- Cvijeće potrebno za **sljedeći nivo** Magneta / Loot Boosta / Twin Seedsa je zaključano kao zlatni T3 za sezonu: katanac, bedž „Kept · 4 / 10", držanje staje na podu, traka upozori: **„Magnet needs 2 more of these"**, „Magnet & Twin Seeds need 6 more of these", „Frost Orchard & Magnet need 2 more of these".
- Usput popravljen bedž koji je pokazivao samo katanac (#86).

### 9f Sitnice
- ~~Korpa: +10 % šanse za sjeme (izabrana vrsta i dalje ×2)~~ — zamijenjeno u 9g (ispod).
- Slider zvuka: dodir se hvata prije svega ostalog — **tap bilo gdje na baru postavi vrijednost**. Na kompjuteru tap radi i na starom kodu, pa je uzrok na telefonu pretpostavka (skrol liste / swipe huba preuzme dodir, #88) — **provjeri na telefonu**.
- Album: natpis **„T3" izbačen**.

### 9g Korpa: +20 % samo za izabrano sjeme (tvoja odluka poslije izvještaja)
- Prije: +10 % šanse za **svako** sjeme i izabrana vrsta ×2 (zato je pločica pisala „×2" i ličila na Loot Boost).
- Sad: izabrano sjeme pada **tačno 20 % češće nego inače**, ostala sjemena isto kao bez korpe (razliku plate coini — na levelu 10 manje od 1 coina na 100 nagrada). Isto u grmu. Loot Boost ostaje množitelj na kraju runa.
- Izbor korpe: **bez „N in bag"**; podnaslov kratko „The basket seed drops 20% more often than usual in Country Bloom runs. It stays until you clear it."; izabrana pločica ima mint čip **„+20%"**; pločica na polju piše **„+20%"** (font se smanji da stane u pilulu).
- Slike: `9g_poslije_20x9_korpa.png`, `9g_poslije_20x9_polje.png` (+ `16x9`).
- Simulacija (zlatno sjeme u korpi, 25 min dnevno): kraj besplatnog sadržaja average **24,9 dana** (bez korpe 24,8; prethodna korpa 23,2), skilled **19,2** (19,2; 17,9). Nova korpa je skoro kao bez korpe — +20 % za jednu vrstu je malo sjemena ukupno; prethodna je davala i +10 % šanse za **svako** sjeme, pa je igra s njom bila ~7 % brža. Ako korpa treba da se osjeti jače, mijenja se samo jedan broj (npr. +50 %).

### 9h Bug: revive je brojao run dvaput (tvoja prijava)
- Uzrok: kraj runa se upisuje već na padu (da bi se pokazao ekran plijena s ponudom Revivea); poslije Revivea run se nastavi i na kraju se upiše **ponovo** — polje je raslo kao poslije 2 runa (izraslo cvijeće poslije jednog levela), a i statistika („Your stats" runovi) i brojač Endless runova su brojali dvaput.
- Sad: kraj poslije Revivea je kraj **istog** runa — polje, statistika i Endless brojač broje ga jednom; plijen, Level Path i rekord Endlessa rade kao prije. Test `test_revive_counts_the_level_run_once` / `_endless_run_once` (na starom kodu pada: polje 2 koraka umjesto 1). Katalog #89.

## 2. Odluke za tebe

1. **Ekonomija polja (9c):** bez stropova polje daje puno više coina casual igraču. Sim: Amber otključan casual·rush **26,2 → 17,0 dana (−35 %)**, average −12 %, skilled −4 %; kraj besplatnog sadržaja se skoro ne mijenja (−1…−5 %, odlučuju leveli). Ako je previše: coini 1/2/3 umjesto 2/3/5, ili cvjetanje poslije 3 runa. **Odluka vlasnika (2026-12-10): ostaje ovako** — bez ublažavanja.
2. **Grm (9a):** grm daje 3–5 coina (ti si spomenuo 1–4) — crtež podržava 1–5, promjena je jedna konstanta + sim. Disk rariteta iza cvijeta: ostaje ili ne?
3. **Camp (9e):** boostovi čuvaju cvijeće samo za sezonu otvorenu u listi boostova; pod je „mekan" (jedan tap ispod poda i dalje proda 1, kao kod sezone) — ili tvrda zabrana? Tekst „Magnet needs…" ili „Magnet Lv 3 needs…"?
4. **Polje (9c):** pod Reduce motion tap i dalje pošalje Pipa do cvijeta (bez ukrasa) — OK? Poslije njuškanja Pip može ostati na polju — ili da se uvijek vrati?
5. **Staze (9b):** spor dug potez (~3 cm) s ruba daje dvije staze — OK?

## 3. Testovi i build

`release-check.ps1` → **RELEASE OK**, verzija 1.0.1, **code 19** (ponovo napravljen poslije 9g / 9h, 14,8 min). GUT **155 / 155** (novo: korpa +20 % samo za izabrano sjeme, `loadout_seed_chance`, revive broji run jednom — level i Endless); smoke 106 / 114 s tvojim saveom, preostalih 8 (Camp testovi kao ranije, `camp_boost_reserve_smoke`, `home_layout_smoke`) prolazi na čistom saveu; testovi iz exportovanog paketa OK. AAB: `game/export/android/merge_meadow.aab`, 70 MB. **Ovo je AAB za upload** (prvi build 19 od jutros je zamijenjen).

Novi testovi: `run_bush_v2_smoke`, `run_lane_swipe_smoke` (+ bench), `field_pip_walk_smoke`, `boost_missing_to_camp_smoke`, `camp_boost_reserve_smoke`, `settings_slider_touch_smoke`; prošireni `field_harvest_smoke`, `rarity_colors_home_smoke`, `loot_logic_smoke`, `basket_picker_v2_smoke` (bez „N in bag", čip i pilula „+20%"), `guide_smoke`, `test_run_balance`, `test_levels_endless`.

## 4. Šta provjeriti na telefonu

1. Run: grmovi u svakoj sezoni — viri pravi cvijet (2 kad su 2 sjemena), tačan broj coina; skupljeno leti u brojač.
2. Run: brzo skakanje lijevo-desno, dva poteza zaredom, cik-cak; da li 3 mm nije preosjetljivo; da li podizanje prsta ikad pomjeri unazad.
3. Polje: beri puno cvjetova u istom danu — uvijek coini; sjeme najviše jednom po cvijetu dnevno.
4. Polje: tapni cvijet u zadnjem, srednjem i prednjem redu — Pip ode do njega, veličina i preklapanje izgledaju prirodno.
5. Boostovi: tap bez dovoljno cvijeća / coina / oboje / cvijeta kojeg nemaš → Camp, označeno, oblačić.
6. Camp: pokušaj prodati cvijet koji treba za boost — katanac i upozorenje.
7. Settings: **tap** po baru zvuka (ne prevlačenje) — postavi li se vrijednost.
8. Album: nema „T3"; korpa: bez brojeva sjemena, podnaslov i čip kažu +20 %, pločica na polju „+20%".
9. Revive: pad → Revive → završi level → na polju je izraslo cvijeće samo za **jedan** run.
