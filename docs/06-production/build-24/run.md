---
type: produkcija
status: aktivan
milestone: M8
tags: [build-24, run, grm, juice, b1, b2, b10, b11, h6]
povezano:
  - dizajn-sljedeci-talas
  - cd-brief-run-paket
  - plan-fix-tel-9a-grm
  - male-stavke
ai_sažetak: "Build 24 run dio: zlatni grm (jedan po levelu na 25–50 %, Endless 45 s pa svakih 60 s, najrjeđe otključano sjeme + 5 coina), kombo grmova (×1,5 coina od drugog grma zaredom, naljepnice Bush ×2 / ×3), tijesno izbjegavanje „Close!“ sa zabrinutim malim Pipom na traci i „Basket ×3!“ — bez novih nagrada osim grma."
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

- Pip krene u drugu stazu; prepreka u **napuštenoj** stazi stigne do visine Pipa (kutija sudara prepreke dotakne Pipovu po visini — tada bi ga udarila) najviše **0,30 s** od početka poteza → „Close!“. Trenutak dodira se računa tačno (interpolacija), ne po frejmu (katalog #117). Najviše jednom u **2,0 s**. Ne kad Pip udari (run je završen), ne pri Reviveu (svijet i praćenje se brišu).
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

Na prvim slikama su coini letjeli **preko** natpisa „Golden bush!“ (sakrili su „G“). Ispravljeno z redoslijedom i provjereno smokeom; katalog #119.

## Povezano

- [[dizajn-sljedeci-talas]] § 8.1, § 8.7, § 11 · [[cd-brief-run-paket]] · [[plan-fix-tel-9a-grm]] · [[male-stavke]]
- [[_index|← Produkcija]]
