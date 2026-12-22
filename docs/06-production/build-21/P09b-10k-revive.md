---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-21, run, revive, reklame]
povezano: [plan-build-21, run-controller, P07-10d-reklame]
ai_sažetak: "Build 21 P9b: nastavak runa poslije Revive reklame — Pip ustane, 3 → 2 → 1, staza ubrzava od 40 % do brzine pri padu za 2,5 s (eksponencijalno), bez prepreka dok ubrzava; vrijeme runa teče × k pa su cilj i rekord tačni; pauza i aplikacija u pozadini rade."
---

# P9b — šta se dešava poslije Revive reklame (10k)

> Roditelj: [[plan-build-21]] · zahtjev: [[plan-build-21#10k — nastavak poslije Revive|§ 10k]]

## Cilj

Vlasnik: „šta se dešava kada igrač pregleda reklamu za revive? Kako ponovo starta igru? Da li se prepreke i loot oko njega u nekom radiusu uklanjaju i kako starta u nastavak, možda da se eksponencijalno ubrzava kroz nekoliko sekundi i dostiže brzinu kojom je išao dok se sudario.“

## (a) Odgovor vlasniku — kako je bilo do sada (build 20)

**Level i Endless, korak po korak:**

1. Pip udari u prepreku → kratak „fail“ trenutak (~0,5 s) → ekran plijena (Loot) s dugmetom **Revive**.
2. Igrač pogleda reklamu do kraja i zatvori je → igra vrati onaj dio plijena koji je pri padu već upisan u novčanik (da se ne plati dvaput) i **iznova učita run scenu**.
3. Run se nastavi **odmah**, u istom frejmu u kojem se scena učitala:
   - vrijeme runa (sat levela / Endless sat), coini, sjeme i parovi su **sačuvani** — isti run;
   - **cijeli svijet je prazan**: sve prepreke, coini i sjemenke koji su bili na ekranu nestanu (ne samo oko Pipa); ono što je već skupljeno ostaje;
   - Pip stoji u **srednjoj stazi**, a staza ide **punom brzinom** kao u trenutku sudara (Endless: ista stepenica „Pace“);
   - prvi red prepreka dolazi s vrha ekrana poslije običnog razmaka. Prazan ekran je nekoliko sekundi slučajno sigurna zona, ali to niko nije planirao.
4. Revive se može iskoristiti **jednom po runu**.

**Šta je bilo loše za igrača:**

- **Nema pripreme.** Igrač tek zatvara reklamu (prst je na „X“, pogled nije na stazi), a staza već juri punom brzinom.
- **Nema „ustajanja“.** Pip ima animaciju `revive_getup`, ali se nigdje nije puštala, i nije bilo zvuka „kreni“. Nastavak je izgledao kao da je igra preskočila.
- **Puna brzina od prve sekunde.** U kasnijim levelima i u Endlessu brzina pri sudaru je velika, pa je drugi pad brzo slijedio.
- Run se nije pauzirao kad aplikacija ode u pozadinu (poziv, zaključan ekran), ni usred odbrojavanja. Povratak je išao pravo u stazu.

## Stanje u kodu (2026-12-21)

- `loot_screen._on_rewarded_completed("revive")` se zove kad se reklama **zatvori** (nagrada odgledana), pa `GameState.request_revive()` → `_apply_revive_clawback()` (`revive_used_this_run`, `resume_pending`) → `go_to_scene(SCENE_RUN)`.
- `run_controller._ready` → `_resume_run()`: vrati `elapsed`, `carry_raw_*`, parove → `_reset_common()` → `_STATE_RUNNING` odmah, svijet očišćen, `_apply_run_level_config()` (Endless: ista stepenica po `elapsed`).
- Brzina levela: `base × (1 + ramp)^int(elapsed / 15)`; Endless: brzina stepenice. Nema odbrojavanja ni zagrijavanja.

## Dizajn i odluke

| # | Odluka | Zašto |
|---|--------|-------|
| 1 | **Priprema:** Pip pusti `revive_getup`, na sredini ekrana ide **3 → 2 → 1** — ista komponenta kao poslije pauze (`RunResumeCountdown`, 2,1 s, otkucaj po broju; Reduce motion: brojevi se samo smijene). Na kraju zvuk `run_go`. Staza stoji. | Igrač vrati prst i pogled na stazu. Ista slika kao pauza, pa je odmah jasno. |
| 2 | **Ubrzanje** poslije odbrojavanja: staza kreće na **40 %** brzine pri padu i **eksponencijalno** raste do pune za **2,5 s**: `k = 0,4^(1 − t / 2,5)` (vlasnik je predložio eksponencijalno). Brzina pri padu se ne mijenja (level: ista stepenica, Endless: isti Pace). | Kriva je blaga na početku, a kraj ne kasni. Obje konstante (`REVIVE_K0`, `REVIVE_WARM_SEC`) vlasnik može pomjeriti poslije probe na telefonu. |
| 3 | **Vrijeme svijeta × k:** dok traje ubrzanje, sat runa, spawn i put staze teku × k. Pip i dodir rade normalno. | Staza pređe tačno onoliko puta koliko sat kaže. Tako cilj levela (`remaining_distance`) stigne do Pipa tačno kad istekne vrijeme, a Endless rekord ne dobija „besplatne“ spore sekunde. Level traje ~1 s duže u stvarnom vremenu. |
| 4 | **Sigurna zona:** svijet je prazan (kao i prije), a **dok traje ubrzanje ne stvara se nijedna prepreka**. Prvi red dolazi s vrha tek poslije običnog razmaka nakon ubrzanja. **Plijen** (coini i sjeme) ide normalno, svojim udjelom: prepreka koja bi izašla postaje „ništa“, ne dodatni plijen. Grm ostaje na svom rasporedu. | Prvih ~2,1 + 2,5 s plus put od vrha nema čega da se izbjegava. Plijen u zoni je mali poklon za odgledanu reklamu, ali bez viška koji bi pomjerio ekonomiju. |
| 5 | **Bez štita.** Kratka zaštita sa svjetlucanjem nije dodana. | Sigurna zona već garantuje da nijedna prepreka ne stigne do Pipa prije punog nastavka, a štit bi bio još jedan efekat na ekranu bez koristi. |
| 6 | **Prst na ekranu:** dodir je isključen dok traje odbrojavanje (kao poslije pauze). Prst koji je ostao na ekranu ne pomjera Pipa ni poslije, jer novi potez kreće tek od novog dodira. | Slučajan potez u prvoj sekundi bi bio nepravedan. |
| 7 | **Pauza** radi u pripremi i u ubrzanju. Ubrzanje i sat stoje dok je pauza; Keep running → opet 3 → 2 → 1, a ubrzanje nastavi gdje je stalo. | Isto kao danas za pauzu. |
| 8 | **Aplikacija u pozadini** (`NOTIFICATION_APPLICATION_PAUSED`) usred runa ili odbrojavanja → pauza. Na povratku ide meni pa 3 → 2 → 1. Ovo vrijedi za sve runove, ne samo poslije Revive. | Dosad se run nastavljao pravo u stazu. Prvi korak odbrojavanja je ograničen na 0,1 s, pa dug prvi frejm poslije učitavanja scene ne pojede broj. |
| 9 | Reklama: nagrada se obrađuje na **zatvaranju** reklame (`on_ad_dismissed`), pa run scena kreće tek kad je reklama zatvorena. | Provjereno u `ad_manager.gd`. |

## Koraci implementacije

1. `run_controller.gd`:
   - konstante `REVIVE_WARM_SEC`, `REVIVE_K0`, `COUNTDOWN_MAX_STEP`;
   - `_resume_run` → `await _reset_common()` → `_begin_revive()`;
   - `revive_warm_factor()`, `is_revive_warming()`, `full_speed()`;
   - u `_process`: `delta × k` za svijet, `scroll_speed = puna × k`, `_shift_world(delta, puna)`;
   - nema prepreka dok traje ubrzanje (`_try_spawn`, tok prepreka);
   - `_next_row_gap` i postavljanje cilja koriste punu brzinu;
   - `_notification(APPLICATION_PAUSED)` → pauza;
   - `run_go` na kraju pripreme.
2. Novi smoke `dev/run_revive_resume_smoke.gd`.
3. Postojeći testovi: `levels_endless_smoke` (rekord poslije Revive), `loot_logic_smoke`, `loot_ad_retry_smoke`, `run_redesign_smoke`, `run_pickups_smoke`, GUT.

## Save i migracija

Ništa novo. `resume_pending` i `carry_*` su kao prije.

## Testovi

`run_revive_resume_smoke` ide pravim tokom: run → sudar → Loot → nagrada Revive → nova run scena. Provjerava:

- **Level:**
  - odbrojavanje je na ekranu, a vrijeme i coini su sačuvani;
  - svijet je prazan;
  - prst tokom i poslije odbrojavanja ne pomjera Pipa;
  - pauza i Keep running rade u pripremi;
  - ubrzanje: prva brzina ≈ 0,4 × brzine pri padu, raste monotono i za ≤ 2,8 s stigne punu, koja je jednaka brzini pri padu;
  - nijedna prepreka se ne stvori dok traje ubrzanje;
  - sat runa ide sporije od stvarnog vremena, a put staze = puna brzina × sat runa;
  - drugi pad nema Revive.
- **Level pred kraj:** Revive 4 s prije kraja → run završi **ciljem** (ne kao pad), a traka cilja je kod Pipa kad istekne vrijeme.
- **Endless** (s Reduce motion):
  - ista stepenica i ista brzina;
  - pauza usred ubrzanja zaustavi ubrzanje i sat;
  - bez prepreka dok ubrzava;
  - aplikacija u pozadini → pauza.
- **Telefon (interni test):** pogledaj Revive reklamu u levelu i u Endlessu. Je li 3 → 2 → 1 jasno i je li ubrzanje ugodno, ni presporo ni naglo? Ima li prepreka odmah? Probaj i zaključati ekran usred runa (treba pauza).

## Rizici

- Level traje ~1 s duže u stvarnom vremenu poslije Revive. To je namjerno (spore sekunde se broje kao spore).
- Pauza kad aplikacija ode u pozadinu je nova i za obične runove. Na telefonu treba provjeriti da se ne okida kad ne treba, npr. kad se spusti traka s obavještenjima. Na Androidu ona ne pauzira aktivnost; to je samo fokus, a ne `APPLICATION_PAUSED`.

## Kriterij „gotovo“

- Testovi iz § Testovi prolaze, postojeći revive testovi ostaju zeleni.
- Odgovor vlasniku (a) je u ovom fajlu i u poruci.

## Rezultat

**Urađeno (2026-12-22)** — `run/run_controller.gd`, sve po § Dizajn i odluke:
- `REVIVE_WARM_SEC` 2,5, `REVIVE_K0` 0,4, `COUNTDOWN_MAX_STEP` 0,1;
- `_begin_revive` (Pip `revive_getup`, ulaz isključen, 3 → 2 → 1), `run_go` na kraju pripreme;
- `revive_warm_factor` / `is_revive_warming` / `full_speed`;
- svijet × k u `_process`: `scroll_speed` = puna × k, a put = puna × vrijeme svijeta;
- bez prepreka dok traje ubrzanje (`_try_spawn` s istim brojem `randf` poziva kao prije; tok prepreka čeka);
- `_next_row_gap` i postavljanje cilja koriste punu brzinu;
- `NOTIFICATION_APPLICATION_PAUSED` → pauza.

**Mjereno** (`run_revive_resume_smoke`):
- level s brzinom pri padu **481 px/s**: prvi frejm poslije odbrojavanja **195 px/s** (0,405 ×), puna brzina za **2 477 ms**, 449 frejmova, monotono, 0 prepreka;
- staza je prešla tačno puna brzina × vrijeme runa (± 4 %);
- Revive 4 s prije kraja levela → run završi **ciljem**, traka cilja je **0,2 px** od Pipa kad istekne vrijeme;
- Endless: ista stepenica i brzina kao pri padu;
- pauza usred ubrzanja zaustavi i ubrzanje i sat;
- aplikacija u pozadini → pauza;
- drugi pad nema Revive.

**Testovi:** novi `run_revive_resume_smoke` OK; postojeći (smoke-all, filter run / guide / fix_tel6 / levels_endless / loot / tutorial / touch_scroll, među njima `loot_logic`, `loot_ad_retry`, `levels_endless`, `run_redesign`, `run_pickups`): **23 / 23 OK**; GUT **184 / 184**.

**Telefon (interni test):** vidi § Testovi (Revive u levelu i Endlessu; zaključan ekran usred runa).

## Povezano — [[plan-build-21]] · [[P07-10d-reklame]] · [[_index|← Produkcija]]
