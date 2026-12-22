---
type: produkcija
status: aktivan
milestone: M8
tags: [build-21, tutorijal, vodic, onboarding, arena, analiza, 10h]
povezano: [plan-build-21, P05-10h-tutorijal-analiza, P06-10i-bez-practice, plan-fix-tel-6e-tutorijal, greske-katalog]
ai_sažetak: "Pregled i kritika tutorijala (kod 2026-12-21): put novog igrača, sve lekcije, Muncher bug, šta je predugo / nejasno / blokira; prioritetna lista 16 popravki — T1–T12 u P6 (bez Campa), T13–T15 u P12 (Camp), T16 build 22."
---

# Analiza tutorijala — build 21 (10h)

> Vlasnik (2026-12-21): „Želim u buildu još detaljni pregled, analizu, kritiku na tutorijal i prepravke. Na primjer kada u areni teče tutorijal, dio kada igrač treba da spoji dva sjemena, muncher se u tom momentu kreće i jede a ne bi trebao dok se ne spoji prvo sjeme. Tutorijal treba da se prilagodi novom prikazu kampa i novim opcijama.“

Izvor: pregled koda 2026-12-21 (svi fajlovi tutorijala, vodiča, Arene i testova). Tekst u igri je engleski; ovdje su citati u originalu.

## 1. Ukratko

- Tutorijal danas = **2 Practice runa** (45 s bez prepreka, pa 60 s s preprekama) + **18 kartica vodiča** („Got it“) raštrkanih po ekranima. Tek poslije toga Level 1.
- **Najveći problemi:**
  1. Muncher u Areni lovi i jede baš dok vodič kaže „spoji dva sjemena“ (poznat bug).
  2. Do Arene se dolazi tek **nekoliko runova poslije tutorijala**: vrata traže 50 sjemenki, a run daje ~8. Igrač prvi spoj (srce igre) vidi kasno.
  3. Practice runovi traju i ništa ne pomjeraju (Level Path stoji), a tekst „Reach the gate … move along your path“ kaže suprotno.
  4. Vodič na nekim karticama pokazuje ruku koja „tapka“ dugme, a tap na to dugme ne radi (prozirni sloj ga proguta).
  5. Lekcija o Muncheru dođe **prije** lekcije o T3, pa „Merge a T3 to freeze him“ nema smisla.
  6. Poslije tutorijala Home lekcija ima **7 kartica zaredom**.
- **Popravke:** 16 stavki (§ 7). Sve osim jedne idu u ovaj build: P6 (bez Campa), P12 (s novim Campom).

## 2. Put novog igrača danas (korak po korak)

| # | Šta igrač vidi | Tapova | Problem |
|---|---|---|---|
| 1 | Android splash → Home (sezonska kartica) | 0 | — |
| 2 | Pristanak za reklame (samo EU/UK/CH) — Googleov prozor preko Homea | 1–2 | vodič ne čeka prozor; kartica „Welcome!“ ide ispod/uz njega |
| 3 | Vodič `home_seasons`: „Welcome!“ → „Your meadows“ → „Play“ | 3 | treća kartica pokazuje tap na Play, ali tap na Play ne radi dok se ne pritisne „Got it“ |
| 4 | Play (otvara polje) → Play (run) | 2 | — |
| 5 | **Practice 1** (45 s): lekcija „Swipe to move“ (svijet stoji dok ne pomjeri lijevo **i** desno), „Grab coins“, „Collect seeds“, „Reach the gate“ | 4 kartice | 0 prepreka; „Reach the gate … move along your path“, a put se ne pomjera |
| 6 | Plijen → „To Camp“ (glavno dugme) ili „Continue“ | 1 | Camp nema lekcija prije kraja tutorijala, nema Play; igrač ne zna kuda dalje |
| 7 | **Practice 2** (60 s): „Dodge!“, „Bushes“ | 2 kartice | prepreke već od 1,2 s (prije „scenarijske“ na 25 s); pad ili izlazak takođe završi tutorijal |
| 8 | Plijen poslije Practice 2: pojave se dugmad za reklame (Double, Revive) | 1 | Revive poslije pada nastavi kao „Level 1“ i pomjeri put |
| 9 | Level 1 (tek sad) | — | — |
| 10 | Home: lekcija `home_field` — **7 kartica** (Play, Endless, Boosts, Choose seeds, Daily gift, Looks, Pages) | 7 | predugo; Endless se otključava tek na Levelu 15 |
| 11 | Camp `camp_seeds` (5 kartica), `camp_flowers` (3) | 8 | „Arena“ korak pokazuje tab koji je još zaključan (vrata) |
| 12 | Arena: vrata „N / 50“ | — | ~8 sjemenki po runu → **6+ runova** do prvog sipanja |
| 13 | Arena: `arena_pour` → (Muncher se budi) `arena_muncher` → `arena_merge` → `arena_tiers` | 4 | redoslijed pogrešan; Muncher jede za vrijeme `arena_merge` |

**Mjere (izvedeno iz koda):**
- Do prvog runa: **5 tapova** (+ pristanak), ~15–25 s.
- Do Levela 1: ~105 s Practice runova + 6 prekida vodiča + 2 ekrana plijena → **~2,5–3 min**.
- Do prvog spoja u Areni: vrata 50 sjemenki u gomilama od ≥ 4; Practice ~8 + Level 1–2 ~7,5 po runu (ne uhvati se sve) → **~6–8 runova poslije tutorijala ≈ 10–14 min**. Cilj iz koda (`activity_log.gd`: „first merge < 4 min“) je nedostižan.
- Analitika (Aptabase) ima samo `tutorial_done` pa `first_merge` pa `level_5` — ne vidi se gdje igrač odustane između.

## 3. Kritika po dijelovima

### 3.1 Practice runovi
- **Predugo i bez nagrade za napredak:** 105 s igre koja ne pomjera Level Path. Igrač ne zna da je ovo „vježba“ osim natpisa „Practice“.
- **Kontradiktoran tekst:** „Reach the gate — Make it to the end to clear the level and move along your path.“ u runu koji nije level.
- **Practice 2 nije „prva prepreka“:** slučajne prepreke kreću od 1,2 s, a scenarijska tek na 25 s.
- **Izlazak iz Practice 1 = „Retry“** koji zapravo pokrene Practice 2; pad u Practice 2 = „Retry“ koji pokrene Level 1. Natpisi lažu.
- Odluka vlasnika (10i): **izbaciti oba**; tutorijal kreće od Levela 1.

### 3.2 Lekcije u runu
- Dobre: „Swipe to move“ (svijet stoji dok igrač ne proba obje strane) i „Dodge!“ (svijet stoji kad je prva prepreka u Pipovoj stazi) — igrač ne može izgubiti zato što ne zna kontrole.
- „Grab coins“, „Collect seeds“, „Bushes“, „Reach the gate“ su kartice s pauzom — kratke, ok. Sa Levelom 1 kao prvim runom svih 6 dođe u **jedan** run od 60 s → previše prekida? Procjena: Swipe (0,6 s) + Dodge (~6–9 s) + Coins + Seeds + Bush + Gate = 6 prekida u 60 s. Prihvatljivo jer su 4 kratke kartice, ali **„Bushes“ prebaciti na drugi run** (grm nije bitan za preživljavanje) — vidi T4.
- Level 1 je sad težine starog Levela 5 (P4): ~16 redova prepreka u minuti, parne prepreke od starta. Bez Practice 2 prvi susret s preprekom je u Levelu 1 → treba **mirni početak** prvog runa (T3).

### 3.3 Home
- `home_seasons` (3 kartice) je dobar uvod, ali korak „Play“ pokazuje tap koji ne radi (T5).
- `home_field` = **7 kartica** jedna za drugom odmah poslije prvog runa. Igrač to ne zapamti; pola stvari (Endless — tek Level 15; Daily gift; Looks) mu tada ne treba. → razbiti na kratke lekcije kad stvar postane bitna (T8).
- Zaključan dnevni poklon za vrijeme tutorijala daje samo zvuk odbijanja, bez teksta (T9).
- Korpa: oblačić „Unlocks after your first 2 runs“ — bez Practice runova to postaje „after your first run“ (T1).

### 3.4 Camp (P12 — novi izgled iz P10)
- Lekcije `camp_seeds` / `camp_flowers` opisuju stari Camp (jedna lista, „Kept for later“). Novi Camp ima sekcije **Recommended to sell** / **Not recommended to sell**, crvenu tačku, svjetlucanje i **Sell all extra** → lekcije se pišu iznova (T13).
- Korak „Arena“ u `camp_seeds` pokazuje Arena tab i kad su vrata zatvorena (T14).
- Između prvog runa i sljedećeg Camp nema Play, a „To Camp“ je glavno dugme na plijenu → igrač može zapeti (T6).

### 3.5 Arena
- **Vrata 50 sjemenki** su visoko za prvi put (T7). Srce igre (spajanje) igrač vidi tek poslije ~10+ min.
- **Muncher bug** (§ 4).
- **Redoslijed lekcija:** `arena_muncher` („Merge a T3 to freeze him“) se provjerava prvi i pali se čim se Muncher probudi (pri prvom sipanju) — prije nego igrač zna šta je T3. Treba: sipanje → spoji → T2/T3 (`arena_tiers`) → tek onda Muncher (T2).
- **Dva imena za istog lika:** vodič i kraj runde kažu „Nibbs“, oblačić „Muncher's awake!“ i poruka „Muncher's awake — a T3 freezes it 1s.“ kažu „Muncher“ (T10).
- Stari ArenaCue tekstovi („Tap the bag to pour“, poruka o Muncheru) se u pravoj igri nikad ne vide (vodič ih guši), ali zastavica `arena_pest_shown` se ipak upiše → mrtav kod (T11).

### 3.6 Vodič uopšte
- „Skip“ preskoči samo tu lekciju (plan 6e je htio cijelu oblast). Ok za sada — kartice su kratke; ne mijenja se (zabilježeno).
- Lekcije u runu nemaju uslov tutorijala → pale se i kasnije za igrača koji ih nije vidio. To je dobro (igrač koji je preskočio dobije savjet kad zatreba).
- Vodič ne čeka Googleov prozor za pristanak (T12 — provjera izvodljivosti).

### 3.7 Testovi
- Svi smokeovi rade s **isključenim vodičem** osim `guide_smoke` i `run_lane_swipe_smoke` — a oba **uklone Munchera**. Zato bug nije uhvaćen. Novi testovi moraju imati Munchera (T2).
- Debug build sam završi tutorijal kroz „test vreću“ (`dev_flags.cfg`) — za ručnu probu tutorijala isključiti „Test seeds“ u Developer postavkama. „Reset tutorial“ ne resetuje `merged` ni `arena_pest_shown` (T11).

## 4. Poznat bug — Muncher jede za vrijeme lekcije „Merge“

**Šta se dešava (iz koda, vremenska linija):**
1. Lekcija `arena_pour`: igrač tapne korpu → sjemenke padnu → `merge_arena_controller._pour_available_seeds` → `_pest.on_seeds_poured(true)` → Muncher se budi (0,3 s + animacija 1,4 s).
2. ~0,7 s poslije: `arena_muncher` kartica (pauza) — jer se provjerava **prva** i Muncher je već „aktivan“.
3. „Got it“ → igra teče → lekcija `arena_merge` („Drag a seed onto another seed of the same kind.“) — **bez pauze**, dodiri prolaze do igre.
4. Muncher završi buđenje → lovi (110 px/s) i jede T1/T2 sjemenke (0,5 s po sjemenki) **dok igrač tek uči da spaja**.
5. Ako pojede baš par koji vodič osvjetljava, osvjetljenje i ruka nestanu, a lekcija i dalje čeka spoj.

**Zašto:** `merge_arena_controller._process` zove `_pest.tick(delta)` svaki frejm; ništa ne gleda `tutorial.merged`. Test `guide_smoke` uklanja Munchera (`arena.set("_pest", null)`), pa bug nije pokriven.

**Popravka (T2):** Muncher **spava u gnijezdu** (ne budi se, ne kreće, ne jede, nema oblačića) dok `tutorial.merged` nije `true`. Prvi uspješan spoj ga probudi (kao da su sjemenke tek sipane). Lekcije: `arena_merge` → `arena_tiers` (pauza) → `arena_muncher` (pauza). Novi smoke s pravim Muncherom i uključenim vodičem.

## 5. Usklađenost s ostatkom builda 21

| Promjena u buildu 21 | Šta znači za tutorijal | Popravka |
|---|---|---|
| P6 / 10i: nema Practice runova | prvi run je Level 1; tutorijal se završi poslije prvog runa | T1, T3, T4 |
| P4 / 10j: Level 1 = stari Level 5 | prvi susret s preprekama je brži i gušći | T3 (mirni početak prvog runa) |
| P3 / 10a: polje raste od pređenih levela | tekst lekcije `home_pick` već kaže „2 cleared levels or 2 min in Endless“; prvi run se broji ako je pređen | (urađeno u P3) |
| P10 / 10b + g4: Camp sekcije, crvena tačka, Sell all extra | lekcije Campa zastarjele | T13 |
| P11 / g1: Mochi u Ormaru | nova opcija bez objašnjenja | T15 |

## 6. Mjerenje poslije popravki (cilj)

| Mjera | Danas | Cilj poslije P6 |
|---|---|---|
| Tapova do prvog runa | 5 (+ pristanak) | 4 (tap na Play u lekciji radi) |
| Vrijeme do Levela 1 | ~2,5–3 min | ~20 s (prvi run JE Level 1) |
| Prekida vodiča u prvom runu | 4 (Practice 1) | 5 (Swipe, Dodge, Coins, Seeds, Gate); Bushes u drugom runu |
| Kartica na Homeu poslije prvog runa | 7 | 2 (+ kratke lekcije kad stvar postane bitna) |
| Do prvog spoja | ~6–8 runova poslije tutorijala | ~2 runa (prva runda Arene traži manje) |
| Analitika | `tutorial_done`, `first_merge`, `level_5` | + `level_1` (prvi pređen Level 1) |

## 7. Lista popravki (prioritet)

**P6 — bez Campa** (svaka sa smoke testom):

| # | Popravka | Zašto | Effort |
|---|---|---|---|
| T1 | **Bez Practice runova:** prazan save → prvi run je Level 1 (konfiguracija levela, natpis „Level 1“, uvod levela, pomjera Level Path kad se pređe). Tutorijal se završi na kraju prvog runa (pređen, pad ili izlazak). Stari saveovi u RUN1 / RUN2 → pravo na Level 1 (ništa se ne gubi). Natpis „Practice“ i Practice konstante / scenarijski događaji van. Oblačić korpe „Unlocks after your first run“. | zahtjev vlasnika 10i | M |
| T2 | **Muncher spava dok prvi spoj nije napravljen**; prvi spoj ga budi; redoslijed lekcija `arena_merge` → `arena_tiers` → `arena_muncher`. | poznat bug; lekcija o T3 prije Munchera | S |
| T3 | **Mirni početak prvog runa** (samo dok tutorijal nije završen): prva prepreka ne prije 8 s od starta (poslije „Swipe to move“), prva 3 reda prepreka bez parova. | Level 1 je sad težak kao stari 5; igrač ne smije izgubiti zbog kontrola | S |
| T4 | Lekcija „Bushes“ tek od drugog runa (ne u prvom). | manje prekida u prvom runu; grm nije za preživljavanje | XS |
| T5 | **Tap na osvijetljeni cilj radi:** na kartici s gestom „tap“ (Home „Play“, berba cvijeta, tabovi Campa) tap u osvijetljenom pravougaoniku završi lekciju **i** izvrši tap. | danas ruka pokazuje tap koji ne radi | S |
| T6 | Plijen: dok igrač nije napravio prvi spoj, glavno dugme je **„Next level“ / „Retry“**, „To Camp“ sporedno. | rani igrač nema šta raditi u Campu; drži ga u petlji | XS |
| T7 | **Prva runda Arene traži 8 sjemenki** (dvije gomile po 4) umjesto 50 — samo dok `merged` nije `true`. Kasnije 50 kao danas. | prvi spoj za ~2 runa, ne 10+ min | S |
| T8 | **Home lekcija kraća:** `home_field` = 2 kartice (Play, Pages). Ostalo kao lekcije od 1 kartice kad postanu bitne: Boosts (prvi put kad je nešto kupljivo), Choose seeds (korpa otključana), Daily gift (poklon spreman), Looks (nova odjeća), Endless (otključan na 15). | 7 kartica zaredom se ne zapamti | M |
| T9 | Zaključan dnevni poklon za vrijeme tutorijala → oblačić „Unlocks after your first run“ (kao korpa). | zvuk bez objašnjenja | XS |
| T10 | Jedno ime: **Nibbs** u svim tekstovima igre (oblačić „Nibbs is awake!“, poruka). | „Muncher“ i „Nibbs“ za istog lika | XS |
| T11 | Čišćenje: mrtvi Practice / ArenaCue tutorijal tekstovi, `notify_camp_play` / CAMP1 put, `should_highlight_first_bed`, neiskorišteni `S_HINT_PLAY` / `S_RUN_TUT_COINS`; debug „Reset tutorial“ resetuje i `merged` i `arena_pest_shown`. | mrtav kod zbunjuje; testiranje tutorijala | S |
| T12 | Analitika: nova prekretnica `level_1` (prvi pređen Level 1) prije `level_5`; `tutorial_done` = kraj prvog runa. Vodič ne kreće dok je Googleov prozor za pristanak otvoren (ako plugin to javlja; inače build 22). | vidi se gdje igrač odustane | S |

**P12 — s novim Campom** (poslije P10 / P11):

| # | Popravka | Zašto | Effort |
|---|---|---|---|
| T13 | Lekcije Campa iznova za sekcije Recommended / Not recommended to sell, crvenu tačku i Sell all extra (tekst kratak, 1–3 kartice). ✅ 2026-12-22 u P10: nova lekcija `camp_sell` (1–3 kartice), `camp_seeds` s tekstom o Areni i tački | stari tekstovi opisuju stari Camp | S |
| T14 | Korak „Arena“ u lekciji Campa samo kad su vrata otvorena. | ne pokazivati zaključan tab | XS |
| T15 | Kratka lekcija u Ormaru za Mochija (g1) kad se prvi put otvori. | nova opcija | XS |

**Build 22** (zabilježeno u [[plan-build-22]]):

| # | Šta | Zašto ne sad |
|---|---|---|
| T16 | Događaji analitike za greške / odustajanje (prvi pad, Skip lekcije, pristanak) | ide zajedno s izmjenom politike privatnosti za događaje o greškama (već planirano za build 22) |

## 8. Testovi za popravke

- Novi `tutorial_level1_smoke` (prazan save, vodič uključen): prvi run = Level 1 (natpis, trajanje, uvod), bez „Practice“; mirni početak (nema prepreke prije 8 s, prva 3 reda bez parova); Bushes ne u prvom runu; kraj prvog runa završi tutorijal i (ako pređen) pomjeri Level Path; stari save RUN1 / RUN2 → Level 1.
- Novi `arena_first_merge_smoke` (vodič uključen, **pravi Muncher**): poslije sipanja Muncher stoji u gnijezdu ≥ 5 s i ništa ne pojede; prvi spoj ga probudi; redoslijed lekcija merge → tiers → muncher; prva runda vrata 8.
- `guide_smoke`: tap na cilj završi lekciju i izvrši tap; kraći `home_field`; nove kratke Home lekcije.
- Prepravljeni: `tutorial_flow_smoke`, `run_hud_v2_smoke` („Practice“), `loot_next_level_smoke` („Continue“), `muncher_rig_smoke` (buđenje), GUT `test_game_state_tutorial.gd`.

## Povezano — [[plan-build-21]] · [[P05-10h-tutorijal-analiza]] · [[_index|← Produkcija]]
