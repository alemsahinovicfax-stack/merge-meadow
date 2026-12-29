---
type: produkcija
status: aktivan
milestone: M8
tags: [build-24, run, grm, juice, b1, b2, b10, b11, h6, b8, d6, b14]
povezano:
  - dizajn-sljedeci-talas
  - cd-brief-run-paket
  - plan-fix-tel-9a-grm
  - male-stavke
ai_sažetak: "Build 24 run dio: zlatni grm (jedan po levelu na 25–50 %, Endless 45 s pa svakih 60 s, najrjeđe otključano sjeme + 5 coina), kombo grmova (×1,5 coina od drugog grma zaredom, naljepnice Bush ×2 / ×3), tijesno izbjegavanje „Close!“ sa zabrinutim malim Pipom na traci i „Basket ×3!“ — bez novih nagrada osim grma. Drugi talas: korpa na Pipovim leđima, let cvjetića pri nadogradnji boosta i Endless Calm / Brisk (start od 2:00 uz rekord ≥ 4:00)."
---

# Build 24 · run — zlatni grm, kombo, tijesno izbjegavanje, niz korpe

> Spec: `dizajn-sljedeci-talas.md` § 8.1 i § 8.7 na grani `claude/design-next-wave-f58516`; brojke iz § 11 (commit `cff845e`) zamjenjuju one u § 8.1. Art: CD paket još ne postoji, pa po specu ide rezerva — zlatna paleta u `scripts/art/run_bush_gen.py` i statičan sjaj.
> Grana `claude/b24-run` (iz `claude/small-polish-0d1dcf`). Ne dira master, ne pusha.

## 1. Zlatni grm (B1)

**Kad:**
- **Level run:** tačno jedan, u trenutku `trajanje × U(0,25; 0,50)` (izvučeno na startu runa). Ne u prvom runu tutorijala (`GameState.is_first_run()`).
- **Endless:** prvi na 45 s, pa svakih 60 s po rasporedu (45, 105, 165 …).
- Zamjenjuje obični grm: kad dođe vrijeme i na ekranu nema grma, sljedeći grm je zlatni (ne čeka 8–12 s razmaka). Ako je grm već na ekranu, zlatni dolazi čim on ode. Na ekranu je i dalje najviše jedan grm.
- Revive (isti run) ne daje drugi zlatni grm u levelu; Endless raspored ide dalje.

**Nagrada:** 1 sjeme **najrjeđe vrste u spawn poolu sezone** (najveća rijetkost; ★3 samo ako je otključan, inače ★2, a na samom početku i ★1) + **5 coina**. Više vrsta iste rijetkosti → nasumično među njima. Korpa ne mijenja izbor; Twin i magnet ne važe; Loot Boost važi na kraju (kao sve). Kombo množi i ovih 5 coina (×1,5 → 8).

**Izgled:**
- *Najava:* grm se stvori 1,0 s iznad ekrana; dok ne uđe, zlatna iskra stoji ispod headera iznad šava (lagano pulsira; Reduce motion: miruje).
- *Na stazi:* zlatno lišće (nova paleta `golden`, 3 oblika, ista u svih 8 sezona — čitljiva i na noćnim), statičan meki zlatni sjaj iza (jedan keširan crtež, ništa po frejmu), cvijet nagrade viri kao kod običnog grma.
- *Skupljanje:* zvuk `gift`, veći prsten (×1,3, zlatni rub), 8 zlatnih iskrica (0,45 s), naljepnica **„Golden bush!“** iznad Pipa 0,9 s, rasipanje: cvijet u čip sjemena, 5 coina u čip coina. Reduce motion: bez prstena, lišća i iskrica; naljepnica mirna; nagrada i dalje stiže.
- *Propušten:* ništa (bez poruke).

## 2. Kombo grmova (B2)

- Niz = grmovi pokupljeni zaredom; zlatni se broji. Prekida ga grm koji prođe ispod Pipa nepokupljen i novi run. Revive ne prekida (prenosi se kroz `GameState.carry_run_bonus`).
- **Coini ×1,5 (nagore) od drugog grma u nizu**, bez ×2 (§ 11.4): 3 → 5, 4 → 6, 5 → 8. Sjeme se ne množi.
- Množi se **pri spawnu** (grm koji dolazi dok niz traje već crta pomnožen broj coina — crtež = nagrada). Raspored coina u grmu proširen na 6–8 (bilo do 5).
- Naljepnica **„Bush ×2“** / **„Bush ×3“** (i za 4., 5. … „×3“) iznad Pipa 0,8 s. Nema „Combo lost“.

## 3. Tijesno izbjegavanje (B10) + briga na licu (H6)

- Pip krene u drugu stazu; prepreka u **napuštenoj** stazi stigne do visine Pipa (kutija sudara prepreke dotakne Pipovu po visini — tada bi ga udarila) najviše **0,30 s** od početka poteza → „Close!“. Trenutak dodira se računa tačno (interpolacija), ne po frejmu (katalog #120). Najviše jednom u **2,0 s**. Ne kad Pip udari (run je završen), ne pri Reviveu (svijet i praćenje se brišu).
- Potvrda frejm kasnije: tek ako run i dalje traje (sudar iz fizike ne stigne poslije poruke).
- *Efekat:* krug od 6 iskrica oko Pipa 0,4 s; naljepnica **„Close!“** 0,6 s; zvuk `lane` s višim tonom; mali Pip na traci `hud_worried` + kap znoja 0,8 s.
- *Revive:* mali Pip na traci `hud_worried` kad run krene poslije odbrojavanja.
- *Reduce motion:* samo naljepnica; Pip na traci samo lice (UiPip `expr`: bez skaliranja), bez kapi.
- **Bez nagrade** (namjerno).

## 4. Niz korpe (B11)

- Korpa djeluje (vrsta u poolu sezone, `GameState.loadout_boost_type()`): sjeme sa staze te vrste 3 puta zaredom → efekat, niz na 0. Drugo sjeme sa staze prekida; coini i grmovi ne prekidaju i ne broje se. Bez korpe nikad.
- *Efekat:* čip sjemena 1 → 1,12 → 1 (0,35 s), mint odsjaj preko čipa, naljepnica **„Basket ×3!“** 0,8 s. Reduce motion: samo naljepnica.
- **Bez nagrade.**

## 5. Naljepnice

Stil headera (`UiRun.sticker_style`: boja, debeo tamni rub, tvrda sjena, sjaj), Nunito 900 · 40 px (≥ 34). Iznad Pipa, ne preko njega ni preko prepreke ispred; više istovremenih se slaže naviše. Crtaju se iznad letećih coina i cvijeća (`RunBonusFx` z 45 > `ScatterBurst` z 40) i iznad svojih iskrica. Iskoči (UiMotion.from_scale), stoji, digne se 24 px i nestane. Boje: zlatni grm `STICKER_COIN`, kombo krem, Close! roza (`STICKER_PAUSE`), korpa mint (`STICKER_SEED`).

## 6. Kod

- `scripts/run/run_balance.gd`: konstante (`GOLDEN_BUSH_*`, `BUSH_COMBO_MULT`, `NEAR_MISS_*`, `BASKET_STREAK`) i čiste funkcije (vrijeme zlatnog grma, Endless raspored, kombo coini, najrjeđa vrsta).
- `scripts/run/run_bonus.gd` (novo, preload): mali trackeri `BushCombo`, `NearMiss`, `BasketStreak` — bez scene, za GUT.
- `scripts/run/run_bonus_fx.gd` (novo, preload): naljepnice, iskrice tijesnog izbjegavanja i zlatnog grma, najava, puls čipa. Bazen napravljen na startu runa; ništa se ne crta kad miruje.
- `reward_bush.gd`: `golden`, `bonus_coins`, zlatna tekstura i sjaj; `run_bush_fx.gd`: zlatni pop i dva leta (sjeme + coini).
- `run_controller.gd`: raspored zlatnog grma, kombo pri spawnu, promašen grm, praćenje poteza za „Close!“, korpa, Revive prenos, telemetrija.
- `run_progress_rail.gd`: `worry()` — `hud_worried` + kap znoja.
- `game_state.gd`: `carry_run_bonus` (Revive) i `last_run_golden` (loot) — 2 vara + reset.
- `loot_screen.gd`: „1 golden bush“ u pečatu uz „N twins“.
- `ui_run.gd`: raspored 6–8 coina, boje / tajming naljepnica.
- `RunTelemetry`: `golden_bush_seen`, `golden_bush_taken`, `bush_combo_max`.

## 7. Testovi

- GUT `test_golden_bush`: prozor 25–50 %; nikad u tutorijalu; Endless 45 / 105 / 165; najrjeđa vrsta; ★2 kad ★3 nije otključan; nikad ★3 kad nije otključan.
- GUT `test_bush_combo`: 1 → 2 → 3 → 4; 3 → 5, 4 → 6, 5 → 8; naljepnica ×3 i dalje; sjeme se ne množi; promašen prekida; Revive ne.
- GUT `test_near_miss`: 0,29 da, 0,31 ne, cooldown 2 s, ne poslije udarca, ne poslije Revivea.
- GUT `test_basket_streak`: 3 zaredom, prekid drugim sjemenom, coini / grm ne prekidaju, bez korpe nikad.
- Smoke `run_golden_bush_smoke` (pravi run, pravi touch swipe preko šava): čipovi porastu tačno za nagradu, naljepnica, iskrice (Reduce motion: bez), kombo naljepnica i pomnoženi coini.
- Smoke `run_near_miss_smoke` (pravi touch swipe uz postavljenu prepreku): „Close!“, `hud_worried` na traci, kap; cooldown; Reduce motion; „Basket ×3!“ s pulsom čipa.
- Zeleni ostaju: `run_bush_v2`, `run_pickups`, `run_progress_stones`, `run_hud_v2`, `new_seed_toast`, `endless_goals`, `text_clip_audit`.
- FPS A/B: `run_bonus_bench` — A / B naizmjenično po 2,5 s u istom runu: obični grm vs zlatni, ništa vs najava, pop običnog vs pop zlatnog, ništa vs „Close!“, ništa vs „Basket ×3!“, plus isto s Reduce motion.
- Slike: `run_bonus_capture` (prozor van ekrana, bez zvuka) → `build-24/run-slike/` (ne commita se).

## 8. Korpa na Pipovim leđima (#14, B8 · § 12.4)

Kad je za run izabrana korpa (boost sjemena u loadoutu), Pip je nosi na leđima, a u korpi je cvijet te vrste.
- **Run (pogled odozgo):** korpa sjedi na tijelu, iznad repa i ispod glave. Sjeme je 24 px.
- **Traka napretka (pogled sprijeda):** korpa viri iza Pipa desno. Sjeme je 30 px.
- **Bez korpe u loadoutu:** nema ni korpe na leđima.
- **Skinovi:** važi za sva 4 skina. Kod Sir Pipa korpa ide preko plašta.
- **Kad se rig ponovo izgradi** (skin, Reduce motion): korpa ostaje.
- **Art:** `scripts/art/pip_basket_gen.py` → `assets/run/basket/pip_basket_{top,front}.svg`, raster 2×. Pletivo i remenje su u boji korpe iz HUD-a.
- **Kod:**
  - `UiPip.set_basket()` / `_attach_basket()` (`BASKET_ATTACH` po pogledu);
  - `PipVisual.set_basket()`, `RunProgressRail.set_basket()`;
  - `run_controller._apply_back_basket()` u `_reset_common`.

## 9. Let cvijeta pri nadogradnji (#17, D6 · § 12.7)

Kupovina nivoa boosta u sheetu nadogradnji:
- Od cijene poleti 3–5 cvjetića plaćene vrste (T3, isječena slika) i 1 coin, do tačke novog nivoa.
- Tajming: prvi komad 0,45 s (rasip 0,12 + zastoj 0,03 + let 0,30), svaki sljedeći 0,05 s kasnije.
- Tačka se upali tek kad komadi stignu i „popne" 1 → 1,2 → 1 (0,2 s).
- „Done" na dugmetu, zvuk i haptika ostaju kao i prije.
- **Reduce motion:** nema leta, tačka se upali odmah, kao prije.
- **Rezerva:** ako se sheet zatvori usred leta, tačka se upali poslije `flight_time + 0,3 s`.
- **Kod:**
  - `UpgradeCard.play_buy_flight()` / `is_flying()` / `flight_time()`;
  - `UpgradePriceButton.flower_point()` / `coin_point()`;
  - `ScatterBurst` ima tajming po instanci (podrazumijevani se ne mijenja, pa run, grm i polje lete isto kao prije);
  - `CampPlantDraw.cropped_texture()`;
  - `main_menu._play_upgrade_flight()` iz `_flash_upgrade()`.

## 10. Endless Calm / Brisk (#18, B14 · § 12.8)

- **Kad se nudi:** uz rekord Endlessa sezone ≥ 4:00. Tada dodir na Endless otvara modal „Endless" (lavanda pločica s prstenovima) s dva dugmeta:
  - `Start: Calm` · `Start: Brisk`, s podnaslovom `Skip the easy first 2 minutes.`;
  - zapamćeni izbor sezone je istaknut (primary, breskva), a red dugmadi je uvijek isti;
  - tap van modala zatvara, run ne kreće.

  Bez tog rekorda Endless kreće odmah (Calm), kao i prije.
- **Brisk:** sat i težina kreću od 2:00 (Pace 12).
  - Plijen po pickupu je isti, a rekord je zajednički (sat je rezultat).
  - Ciljevi do 2:00 su već pređeni rekordom, pa nema toasta na startu.
  - Prvi zlatni grm dolazi 45 s od starta (2:45), dalje svakih 60 s, isti ritam kao Calm.
  - Retry zadržava Brisk, a level uvijek kreće od 0:00.
- **Polje broji stvarno odigrano vrijeme:** `elapsed − start` ≥ 2 min. Brisk 2:00 → 3:30 = 90 s se ne broji.
- **Pamćenje:** izbor se pamti po sezoni u saveu (`endless_brisk_seasons`: sezona → true; Calm ne ostavlja ključ).
- **Obrisano:** stari enum `EndlessDifficulty` (EASY / NORMAL / HARD) i ključ `endless_difficulty`. Stari saveovi ga imaju, ali se ignoriše.
- **Kod:**
  - `game_state.gd`: `ENDLESS_BRISK_*`, `is_endless_brisk_open()`, `endless_brisk_chosen()`, `set_endless_brisk_choice()`, `run_start_clock()`, `begin_endless_run(brisk)`, polje u `finish_run`;
  - `run_controller.start_run()`: sat i prvi grm od starta;
  - `RunBonus.GoldenPlan.start_endless(start_sec)`;
  - telemetrija: `start_sec`;
  - `main_menu.open_endless_start_choice()`;
  - `UiLevels.S_START_*`.

## 11. Testovi drugog talasa

- **#14:**
  - smoke `run_basket_back_smoke`: run i traka, 4 skina, z-red, pravi swipe (korpa prati Pipa), Reduce motion, run bez korpe;
  - zeleni ostaju: `run_progress_stones`, `pip_rig`, `run_hud_v2`, `run_lane_swipe`.
- **#17:**
  - GUT `test_upgrade_flight` (7): tajming, 3–5 + coin, tačka čeka let pa popne, Reduce motion bez leta, start i cilj, ScatterBurst default nepromijenjen, isječak;
  - smoke `upgrade_sheet_v2_smoke` § 3b: pravi dodir na Loot Lv2 → Lv3, let ★3 cvijeta, trajanje, pop, komadi vraćeni, Reduce motion bez leta.
- **#18:**
  - GUT `test_endless_brisk` (8): enum obrisan, otvara se uz 4:00, start 2:00 i config iz 2:00, Retry / level, polje po stvarnom vremenu, zajednički rekord, pamćenje i save, loš save, zlatni grm 2:45;
  - smoke `endless_start_choice_smoke` (pravi dodir, opisano niže).
- **Smoke `endless_start_choice_smoke` po koracima:**
  1. 3:59 → bez izbora, Calm od 0:00;
  2. 4:00 → modal (tekstovi, redoslijed, Calm primary, tekst stane);
  3. tap van modala;
  4. Brisk → sat 2:0x, Pace 12, zlatni grm 2:45, izbor u saveu;
  5. Brisk sad primary → Calm od 0:00;
  6. druga sezona bez rekorda; Reduce motion bez skale.
- **FPS A/B** (`b24_items_bench`, `MM_BENCH` = `basket` / `upgrade` / `brisk`).
- **Slike** (`b24_items_capture`, `MM_PART` = `basket` / `upgrade` / `brisk`) → `run-slike/`, ne commita se.

## Odluke za vlasnika

Sve je urađeno po preporuci; vlasnik može promijeniti bilo koju stavku.

1. **„Do visine Pipa“ = dodir kutija sudara, ne centar prepreke na Pipovoj visini.** Pip izađe iz staze za ~0,015 s, a dodir kutija počinje ~124 px prije nego što je centar prepreke na Pipovoj visini. Kad bi se mjerio centar, pri 400–500 px/s pravi tijesni potezi bi upadali u prozor od samo 0,01–0,06 s, pa „Close!“ gotovo nikad ne bi iskočio. Ovako: „bila bi te udarila za ≤ 0,30 s“. *Preporuka: ostaviti.*
2. **Briga na licu traje 1,2 s, a kap 0,8 s.** Postojeća animacija `hud_worried` traje 1,2 s, spec kaže 0,8 s. Nova animacija nije pravljena. *Preporuka: ostaviti.*
3. **Zlatni grm ne čeka razmak 8–12 s.** Kad je na redu, izlazi čim na ekranu nema grma. Stvori se 1 s iznad ekrana, a iskra ga najavi. Spawn običnih grmova poslije njega ide normalno. U Endlessu sljedeći dolazi po rasporedu, računato od trenutka kad je zakašnjeli izašao, pa nikad ne dođu dva zaredom. *Preporuka: ostaviti.*
4. **Zvuk zlatnog grma je `gift` umjesto `bush`.** Isti zvuk kao poklon, kako spec kaže; bez novog zvuka. *Preporuka: ostaviti.*
5. **Art je rezerva iz speca, jer CD paket još ne postoji:**
   - zlatna paleta `golden` u `scripts/art/run_bush_gen.py` (3 oblika + list, iste za svih 8 sezona; postojećih 56 SVG-ova se ne mijenja);
   - statičan sjaj kao `GradientTexture2D`, nacrtan jednom u keširani crtež grma;
   - iskrice i kap iz postojećih `fx/sparkle.svg` / `fx/sweat.svg`, rasterizovane oštro kroz `SvgSource`.
   
   Kad CD paket stigne, zamjenjuju se SVG-ovi i boje, a kod ostaje. *Preporuka: tako.*
6. **Pečat na kraju runa: „1 golden bush“ ide zadnji.** Kad pečat ne stane (Loot Boost + twins + zlatni), zlatni dio otpadne prvi, jer Loot Boost objašnjava zašto su brojevi veći. *Preporuka: ostaviti.*
7. **Telemetrija:** `golden_bush_seen`, `golden_bush_taken` i `bush_combo_max` su na kraju CSV-a, pa stari logovi i `economy_sim --calibrate` (čita po imenu) rade. Polje `gb` u dnevnoj analitici (§ 8.1) nije dodano, jer je analitika v2 na drugoj grani. Dodaje se poslije spajanja. *Preporuka: follow-up.*
8. **Revive sa starog savea** (bez `carry_run_bonus`): u levelu nema novog zlatnog grma, a Endless nastavlja po rasporedu od tog trenutka. *Preporuka: ostaviti.*

**Drugi talas (#14, #17, #18):**

9. **#14 · art korpe je iz koda** (`pip_basket_gen.py`), u bojama HUD korpe, a ne iz CD paketa. Kad stigne CD art, zamjenjuju se samo dva SVG-a, pa `BASKET_ATTACH` (pozicija i veličina sjemena), a kod ostaje. *Preporuka: tako.*
10. **#17 · let ide lukom iznad kartice.** Postojeći `ScatterBurst` rasipa komade naviše, pa kod gornje kartice (Magnet) preleti preko naslova sheeta. Tekst „Lv 3 / 4" se promijeni odmah, a samo tačka čeka let. *Preporuka: ostaviti* (0,65 s, isti stil kao run i polje).
11. **#18 · izbor je modal, a ne prekidač na dugmetu.** Dugme Endless (236 × 124) nema mjesta za dvije opcije i podnaslov. Igrač s rekordom ≥ 4:00 ima jedan dodir više, a zapamćeni izbor je istaknut (primary) i na istom mjestu. *Preporuka: modal.*
12. **#18 · „dnevni zadaci broje stvarno vrijeme":** jedini dnevni zadatak (Arena) ne mjeri vrijeme, a dnevni log runova broji runove, ne sekunde. Pravilo je zato primijenjeno samo na polje. Ako dođe dnevni zadatak po vremenu, neka koristi `elapsed − GameState.run_start_clock()`. *Preporuka: ostaviti.*
13. **#18 · zajednički rekord:** Brisk run od 2:30 stvarnog igranja daje rekord 4:30, a Calm za isto treba 4:30. Prve dvije minute se računaju kao „besplatne". Ciljevi do 4:00 su već isplaćeni rekordom koji otvara Brisk, pa nema duple nagrade. *Preporuka: ostaviti* (spec: „rekord se vodi zajedno").
14. **#18 · modal je dijete Home stranice**, kao i sheet nadogradnji: crta se iznad svega (z 60) i blokira swipe huba. U smokeu je Home testiran sam (`main_menu.tscn`), a ne u hubu sa tabovima. *Preporuka: pri testu na telefonu dodirnuti traku tabova dok je modal otvoren.*

## Rezultati

**Testovi**
- GUT 335 / 335. Novih testova je 34: `test_golden_bush` 16, `test_bush_combo` 7, `test_near_miss` 6, `test_basket_streak` 5.
- `run_golden_bush_smoke` i `run_near_miss_smoke`: OK, više puta zaredom.
- **Mutacije** (provjera da testovi hvataju grešku):
  - `NEAR_MISS_WINDOW` 0,10 → near-miss smoke pada;
  - `combo_coins` bez ×1,5 → golden smoke pada;
  - natpisi ispod letača (z 30) → golden smoke pada.
  
  Sve vraćeno.
- **Povezani smokeovi**, svi OK:
  - `run_bush_v2`, `run_pickups`, `run_progress_stones`, `run_hud_v2`, `new_seed_toast`, `endless_goals`, `loot_boost_twin`, `levels_endless`, `run_revive_resume`, `run_lane_swipe`, `economy_balance`;
  - `text_clip_audit` OK.
  
  `run_pickups` i `run_revive_resume` su u nizu pali po vremenu: „event started during the magnet flight“ i „full speed after 2815 ms, want ≤ 2800“. Tada je bilo slobodno 1–1,3 GB RAM-a, a Godot je radio iza Godota. Pojedinačno su oba prošla iz prve. Kod koji ti testovi mjere nije diran (magnet i ubrzanje poslije Revivea).

**FPS A/B** (laptop, opengl3, prozor van ekrana; 4 ponavljanja; ms po frejmu, B − A):

| Efekat | Δ prosjek | Reduce motion |
|--------|-----------|---------------|
| zlatni grm na stazi (sjaj) | −0,14 … −0,02 | — |
| najava (iskra) | −0,19 … +0,08 | — |
| pop zlatnog vs običnog | −0,08 … +1,43 | +0,34 … +0,75 |
| „Close!“ | +0,01 … +0,37 | −0,30 … +0,50 |
| „Basket ×3!“ | +0,13 … +0,58 | −0,01 … +0,67 |

- Frejm je u prosjeku 3,3–5,3 ms, a budžet za 60 fps je 16,7 ms. Šum mjerenja je ±0,3–0,5 ms: grm na stazi i najava ne koštaju ništa mjerljivo.
- Najgori frejmovi od 50 do 300 ms javljaju se i u A i u B, dakle dolaze od opterećenja laptopa, a ne od efekta.
- **Prvi poziv** (sonda, jednom po runu): spawn zlatnog grma 1,2 ms, prvi zlatni pop 2 ms. Prvi „Close!“ je trošio 2,7 ms na raster kapi; kap se sad rasterizuje na startu runa, uz iskrice.

**Slike** (`run-slike/`, 1080×1920, 1080×2400, 1440×1920; ne commita se):
- najava pod headerom, zlatni grm na šavu;
- pop: „Golden bush!“ + „Bush ×2“ iznad Pipa, 8 iskrica, coini i cvijet lete u čipove;
- „Bush ×3“ na grmu s 8 coina;
- „Close!“ uz bale, a na traci zabrinut Pip s kapi;
- „Basket ×3!“ s mint odsjajem oko čipa sjemena;
- Reduce motion: samo natpisi;
- loot pečat „2 twins · 1 golden bush“.

Na prvim slikama su coini letjeli **preko** natpisa „Golden bush!“ (sakrili su „G“). Ispravljeno z redoslijedom i provjereno smokeom; katalog #121.

### Drugi talas (#14, #17, #18) — 2026-12-25 … 2026-12-28

**Testovi**
- **GUT:** novi testovi `test_upgrade_flight` (7) i `test_endless_brisk` (8). Cijeli GUT: **350 / 350** (42 skripte, 3070 asserta).
- **Novi smokeovi:** `run_basket_back_smoke`, `endless_start_choice_smoke` i dopunjen `upgrade_sheet_v2_smoke` (§ 3b). Svi su OK, pravi dodir i swipe.
- **Mutacije** (sve vraćene):
  - let isključen → `upgrade_sheet_v2_smoke` pada (5 grešaka);
  - Brisk kreće od 0:00 → `endless_start_choice_smoke` pada (5 grešaka: sat, čip, Pace, zlatni grm, prvi grm).
- **Povezani smokeovi**, svi OK:
  - #14: `run_progress_stones`, `pip_rig`, `run_hud_v2`, `run_lane_swipe`;
  - #18: `levels_endless`, `endless_goals`, `field_run_gate`, `run_golden_bush`, `economy_balance`;
  - `text_clip_audit`: OK.
- **Šta je pronađeno:** `run_golden_bush_smoke` je uhvatio da je raspored zlatnog grma računat od trenutnog sata umjesto od sata na startu runa. Smoke ga zove usred runa i dobio je 105 s umjesto 45. Popravljeno na `GameState.run_start_clock()`.

**FPS A/B** (laptop, opengl3, prozor van ekrana, A / B naizmjenično po 2,5 s, 2 kruga; ms po frejmu):

| Stavka | A | B | Δ |
|--------|---|---|---|
| #14 korpa (run + traka) | 4,38 / 4,29 | 4,52 / 4,84 | +0,14 / +0,56 |
| #14 korpa, Reduce motion | 3,74 / 4,87 | 3,89 / 3,58 | +0,15 / −1,28 (šum) |
| #17 pop tačke vs let (svake 1 s) | 8,95 / 9,26 | 9,08 / 8,81 | +0,13 / −0,46 |
| #18 prve sekunde Calm vs Brisk | 2,16 / 3,18 | 2,53 / 3,80 | +0,37 / +0,62 |

- **#14:** korpa su 2 Sprite2D po Pipu, a trošak je na nivou šuma.
- **#17:** prosjek je isti. Sam poziv leta košta 0,7–3 ms, jednom, na frejmu dodira. Sonda je pokazala da skokovi od 50–120 ms dolaze nasumično i uz pop i uz let, dakle od laptopa.
- **#18:** Brisk na 2:00 ima bržu i gušću stazu, isto kao Calm run kad stigne do 2:00. Razlika je od igre, a ne od same funkcije.

**Slike** (`run-slike/`, ne commita se):
- **#14:** `b14_classic` / `blossom` / `sky` / `knight` (Pip u runu i mali Pip na traci s korpom tulipana), `b14_rm`, `b14_none`.
  - Poslije prve slike korpa na traci je podignuta (`pos (58, -46)`), jer je bila prenisko, kod kamena.
- **#17:** `b17_before` / `spread` / `fly` / `pop` / `after` / `rm`, plus `*_card` (kartica 2×).
  - Tačka Lv3 je prazna dok cvjetići (★3 bundeva) i coin lete, a upali se kad stignu.
- **#18:**
  - `b18_choice_calm` / `brisk` / `rm`: modal na Home polju, rekord 4:12;
  - `b18_run_calm` (0:03 · Pace 0) i `b18_run_brisk` (2:03 · Pace 12, crvena pilula, gušća staza).

## Povezano

- [[dizajn-sljedeci-talas]] § 8.1, § 8.7, § 11, § 12.4, § 12.7, § 12.8 · [[cd-brief-run-paket]] · [[plan-fix-tel-9a-grm]] · [[male-stavke]]
- [[_index|← Produkcija]]
