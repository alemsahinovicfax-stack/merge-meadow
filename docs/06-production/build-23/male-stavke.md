---
type: produkcija
status: aktivan
milestone: M8
tags: [build-23, run, hub, header, arena, endless, tacke, ekonomija]
povezano: [plan-build-22, analiza-poslije-builda-21, P12-automerge-tekst-tacke, ekonomija-brojevi, scope-i-granice, greske-katalog]
ai_sažetak: "Build 23, male stavke iz plan-build-22 (vlasnik 2026-12-24): B9 „New seed!“ u runu kad prvi put pokupiš vrstu sjemenke; F4 coini u headeru se odbroje naviše (Reduce motion: skok); C3 tačka na tabu Arena dok aktivna sezona ima ≥ 50 sjemenki za spajanje (sistem P12); B15 Endless ciljevi 1:00–5:00 po sezoni s jednokratnim coinima (950 po sezoni) i cilj poslije svih 25 levela. Svaka stavka svoj commit."
---

# Build 23 — male stavke (B9, F4, C3, B15)

> Vlasnik 2026-12-24: paralelne sesije za backlog iz [[plan-build-22]] (šifre iz [[analiza-poslije-builda-21]] § 7). Ova sesija radi četiri male stavke, svaka u svom commitu. Daily Goals, niz dana i Ember Fen rade druge sesije — njihove dijelove ne diram, a dijeljene fajlove (`game_state.gd`, `meta_hub_controller.gd`, `run_controller.gd`) mijenjam samo s nekoliko redova.

**Pravila za sve četiri:** Pillar 2 (nema reklame, kupovine, roka ni niza), Reduce motion bez pokreta, tekst ne smije biti odsječen (`text_clip_audit_smoke`), dugmad se testiraju pravim dodirom (`InputEventScreenTouch`).

---

## B9 — „New seed!“ u runu

**Šta vlasnik traži:** kratka poruka kad u runu prvi put nađeš novu vrstu sjemenke (po sezoni).

**Kad je sjemenka „nova“:**
- vrsta još nije u Journalu (`GameState.discovered_blooms[vrsta]` je prazno) u trenutku pickupa;
- svaka vrsta pripada tačno jednoj sezoni (`SeedCatalog.season_id_for`), pa je „nova vrsta“ uvijek nova u svojoj sezoni. Prva sjemenka nove sezone, prva ★2 i prva ★3 te sezone dobiju poruku;
- pickup sa staze i sjeme iz grma, oba;
- **jednom po vrsti, zauvijek:** isti pickup upiše vrstu u Journal (`record_seed_pickup_lifetime`), pa sljedeća sjemenka te vrste više nije nova. Twin (+2) je isto jedna poruka.

**Izgled:**
- postojeća poruka „[sjeme] +1 Ime“ ispod brojača sjemena dobije **zlatni natpis „New seed!“** iznad sebe (40 px, 900, tamni obrub — isti stil kao zlatni „+N“ u igri);
- ostaje 2,2 s umjesto 1,4 s; iskoči u istom trenutku kao i sada (kad komadi stignu do brojača);
- zvuk `discover` (isti kao „novo“ u Journalu), tiho preko zvuka sjemena;
- Reduce motion: bez iskakanja (već radi preko `UiMotion.from_scale`).

**Kod:**
- `run_controller.gd`: prije `record_seed_pickup_lifetime` provjera „nova?“ → `_new_seed_types`; feed dobije zastavicu kad poruka iskoči (staza i grm);
- `run_pickup_feed.gd`: `push_seed_toast(type_id, amount, is_new)`; nova poruka je kontejner (natpis + `FloatPop`), slaganje poruka po stvarnoj visini;
- nova mala klasa `RunNews` (`scripts/run/run_news.gd`): čista odluka „je li vrsta nova“ (za GUT).

**Testovi:**
- GUT `test_run_news`: nova vrsta → true; vrsta u Journalu → false; prazna vrsta → false; poslije upisa → false;
- smoke `new_seed_toast_smoke` (pravi run): pickup nove vrste → „New seed!“ jednom; druga sjemenka iste vrste → obična poruka; poznata vrsta → obična; grm s novom vrstom → „New seed!“.

---

## F4 — coini u headeru se odbroje naviše

**Šta vlasnik traži:** broj coina u headeru se odbroji gore umjesto da skoči. Uz Reduce motion broj samo skoči.

**Pravila (prijedlog CD-a iz `design_handoff_hub_chrome` / `_v2`: „0,25 s tween + ikona 1,0 → 1,08 → 1,0“):**
- trajanje `0,25 s + 0,1 s × log10(razlika)`, najviše 0,6 s (+5 → 0,32 s, +100 → 0,45 s, +2000 → 0,58 s); ease-out (brzo pa uspori);
- ikona coina jednom poskoči 1 → 1,08 → 1 na početku brojanja;
- **samo naviše:** potrošnja (Shop, Camp, boostovi) skoči odmah — ima svoj roze „−N“;
- **skok bez brojanja:** Reduce motion, prvo punjenje headera (otvaranje huba), smanjenje;
- novi iznos usred brojanja: brojanje nastavi od broja koji se trenutno vidi do novog cilja (Trade u Campu drži ~10 × u sekundi — broj teče, ne trza);
- čip se ne trese: dok broji, labela drži širinu većeg od dva teksta (početni / krajnji), na kraju se vrati.

**Svi putevi idu kroz jedno mjesto** (`_show_coins` u `meta_hub_controller.gd`):
- `refresh_top_bar` (Camp, Arena combo, Journal claim, Shop, dnevni poklon…);
- `preview_top_counts` (let nagrade Level Patha: broj raste po dolasku letača);
- `_sync_harvest_labels` (berba na polju: broj raste kad zadnji novčić stigne).

**Logika brojanja** je u novoj maloj klasi `CoinCountUp` (`scripts/ui/coin_count_up.gd`, čiste funkcije: trajanje, vrijednost u trenutku k) — za GUT.

**Testovi:**
- GUT `test_coin_count_up`: trajanje (granice, raste s razlikom), vrijednost na 0 / pola / 1, monotono raste, nikad preko cilja;
- smoke `hub_coin_count_smoke` (pravi hub): +500 coina → usred brojanja broj je između, na kraju tačan; potrošnja skoči odmah; Reduce motion skoči; brojanje usred brojanja ide dalje od trenutnog broja; širina čipa se ne mijenja tokom brojanja.

**FPS A/B** (laptop, van ekrana, Home stranica, svakih 0,4 s +137 coina, A = skok, B = brojanje): rezultat u § Rezultati.

---

## C3 — tačka na tabu Arena

**Šta vlasnik traži:** tačka na tabu Arena kad u aktivnoj sezoni ima najmanje 50 sjemenki za spajanje. Isti sistem tačaka kao P12 (tab Home).

**Pravilo:**
- „sjemenke za spajanje“ = `GameState.mergeable_seed_count()`: sjeme **aktivne sezone** u vreći, samo gomile od 4+ (isto što broji pilula „N / 50“ u Areni, P11-C);
- tačka gori kad je taj broj ≥ `UiCamp.GATE_MIN` (50);
- **kao tab Home u P12:** gori i dok je igrač u Areni, gasi se tek kad se riješi (Arena uzme sjeme u rundu i u vreći ostane < 50); upali se sama kad run donese sjeme (hub osvježava tačke 1 × u sekundi);
- isti `NotifyDot`: crvena Ø 36, diše, peach pojas preko taba svake 3 s; Reduce motion: stoji.

**Kod:** `scripts/ui/arena_news.gd` (preload, bez `class_name`, kao `home_news.gd`) + jedan red u `_refresh_tab_badges`.

**Testovi:**
- GUT `test_arena_news`: 49 → ne, 50 → da; gomile < 4 se ne broje; sjeme druge sezone se ne broji;
- smoke `arena_tab_news_smoke` (pravi hub): ispod praga bez tačke; 50 → tačka + pojas; tačka gori i na Areni; pravi dodir na tab Arena otvara Arenu; Arena uzme sjeme u rundu → < 50 → tačka se ugasi; Reduce motion: tačka stoji.

---

## B15 — Endless ciljevi (mini-dizajn)

**Šta vlasnik traži:** nagrade za rekorde i cilj kad se pređu svi leveli. Brojevi po [[ekonomija-brojevi]], bez pritiska.

**Danas:** Endless sezone se otključa poslije levela 15; pamti se samo rekord („New best!“). Poslije levela 25 (put završen) Play ponavlja level 25 bez nagrada — igrač nema cilja.

### Ciljevi

Po sezoni pet ciljeva, svaki jednom. Cilj je pređen kad u jednom Endless runu preživiš to vrijeme:

| Cilj | Coini | Zašto taj broj |
|---|---|---|
| 1:00 | 50 | Skoro svako (medijan casual igrača 1:21); ≈ 2,5 min Endless plijena |
| 2:00 | 100 | Medijan average igrača (1:56), p90 casual igrača (2:24) |
| 3:00 | 150 | p90 average igrača (3:15), iznad medijana vještog (2:32) |
| 4:00 | 250 | p90 vještog igrača (4:16) |
| 5:00 | 400 | Rijetko — najbolji igrači |
| **Zbir po sezoni** | **950** | |

**Brojevi iz [[ekonomija-brojevi]] i [[balans-ciklus-1b-simulacija]]:**
- Endless plijen ≈ 21,5 coina / min (average, bez nadogradnji); cilj vrijedi ≈ 2–5 min tog plijena. Osjeti se, a ne isplati se „farmati“ (svaki cilj je jednom).
- Zbir 950 je manji od same nagrade levela 25 (2000) i ≈ 23 % coina Level Patha sezone (200 + 400 + 600 + 1000 + 2000 = 4200).
- Realno (vremena preživljavanja iz simulacije 1b, uz nekoliko pokušaja): casual uzme 1:00–2:00 (150 C po sezoni), average 1:00–3:00 (300 C), vješt 1:00–4:00 (550 C); svih pet (950 C) samo najbolji. Sezone koštaju 2500 / 4500 / 6500 C → put do sljedeće sezone kraći za ~1–5 %. Simulacija (`economy_sim.gd`) zato nije ponovo puštena; preporuka: uključiti ciljeve u BAL-01.
- Samo coini: cvijeće bi diralo otključavanje sezona i boostove.

### Bez pritiska (Pillar 2)

- Nema roka, niza, dnevnog limita, reklame ni kupovine. Cilj čeka dok ga ne pređeš.
- Pad ne briše napredak: cilj se računa u trenutku kad ga sat pređe.
- Revive (rewarded) nastavlja isti run, pa se vrijeme broji dalje — isto pravilo kao za rekord danas (odluka za vlasnika niže).
- Double (rewarded ×2) ne udvostručuje coine cilja — samo plijen runa, kao do sada.

### Gdje se vidi

1. **U runu:** kad sat pređe cilj, ista zlatna poruka kao B9 ispod brojača: natpis „Goal 2:00!“ + „[coin] +100“. Jednom po cilju.
2. **Kraj runa (loot):** ispod reda Pace / Best nova pilula:
   - pređen cilj (ili više): zlatna „[coin] +100 · Goal 2:00“ (više ciljeva: „+300 · 3 goals“);
   - inače krem „Next goal 3:00 · +150“;
   - svi pređeni: ništa (rekord ostaje).
3. **Poslije svih levela:** Level Path banner „Meadow complete!“ i „▶ Play repeats Level 25“ dobije treći red, lavanda pilulu „Endless goal 3:00 · +150“ (ili „Endless · all goals ✓“). To je cilj kad se pređu svi leveli.
4. **Coini** idu u novčanik na kraju runa (`finish_run`, isto mjesto kao plijen), pa ih header odbroji (F4) kad se igrač vrati u hub.

### Stari rekordi

Igrač koji već ima rekord (npr. 4:25) dobije ciljeve do svog rekorda na kraju sljedećeg Endless runa te sezone (gleda se veće od vremena runa i starog rekorda). Na loot ekranu to piše kao pređeni ciljevi. U runu nema poruke za stare ciljeve.

### Kod

- `scripts/economy/endless_goals.gd` (`EndlessGoals`, novo): tabela, `next_goal`, `goals_between`;
- `LevelPathDomain`: lista pređenih ciljeva po sezoni, save ključ `season_endless_goals` (u istom `to_save_dict` kao rekord — `game_state.gd` save se ne mijenja);
- `game_state.gd` `finish_run` (Endless grana, 4 reda): `last_endless_goals`, `last_endless_goal_coins`, `_add_coins`;
- `run_controller.gd`: sat Endlessa pređe cilj → poruka u feedu;
- `loot_screen.gd` (`_EndlessScore` red cilja), `level_path_view.gd` (`_Banner` treći red).

### Testovi

- GUT `test_endless_goals`: tabela raste; `next_goal`; ciljevi između dva vremena; pređen cilj se ne daje dvaput; po sezoni; save tamo-nazad; stari rekord daje ciljeve na sljedećem runu;
- smoke `endless_goals_smoke`: pravi Endless run, sat prođe 1:00 → poruka „Goal 1:00!“; kraj runa → +50 u novčaniku jednom (i poslije Revivea ne opet); loot pilula; Level Path banner na završenom putu pokazuje sljedeći cilj; Double ne udvostručuje cilj.

---

## Odluke za vlasnika

Ne čekam odgovor — radim po preporuci, a promjena je mala.

1. **C3 tačka gori dok ima ≥ 50** (kao tab Home u P12, „dok se ne riješi“), i kad igrač samo pogleda Arenu i ne spaja. **Preporuka: ostaviti.** Ako bude smetala igračima koji skupljaju sjeme, alternativa je pravilo kao Camp („viđeno“ — gasi se kad otvoriš Arenu, pali se kad run donese novo sjeme): jedna funkcija u `arena_news.gd`.
2. **B15 Revive i ciljevi:** vrijeme poslije Revivea se računa (kao rekord danas). **Preporuka: ostaviti** — isto pravilo za rekord i ciljeve; Revive je jedan po runu. Alternativa: cilj samo bez Revivea.
3. **B15 brojevi:** 1:00–5:00, 50 / 100 / 150 / 250 / 400 coina. **Preporuka: ostaviti do BAL-01.** Ako igrači redovno prelaze 5:00, dodati 6:00 i 8:00.
4. **B15 stari rekordi** se nagrade na sljedećem Endless runu. **Preporuka: da** (malo igrača ima Endless, a nije fer da izgube nagradu).
5. **F4 brojanje samo naviše**, potrošnja skoči. **Preporuka: ostaviti** (roze „−N“ već pokazuje potrošnju).

## Rezultati

(popunjava se poslije testova)

## Slike

Lokalno, `build-23/male-stavke-slike/` (nisu u gitu), 3 omjera (1080×1920, 1080×2400, 1440×1920).

## Povezano

- [[plan-build-22]] · [[analiza-poslije-builda-21]] · [[P12-automerge-tekst-tacke]] · [[ekonomija-brojevi]] · [[scope-i-granice]]
- [[_index|← Produkcija]]
