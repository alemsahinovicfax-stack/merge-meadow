---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, build-23, integracija, merge, testovi]
povezano:
  - plan-build-22
  - odluke-za-vlasnika
  - daily-goals
  - G2-G4-dnevni-pokloni
  - ember-fen-trofej
  - K1-ocjena-i-tehnika
  - analitika-v2
  - male-stavke
  - featuring-store-paket
  - dizajn-sljedeci-talas
  - greske-katalog
  - ekonomija-brojevi
ai_sažetak: "Integraciona grana build 23 (claude/build23-integration, lokalno, nije pushana): 8 grana spojeno redom, sukobi i kako su riješeni, katalog grešaka #109–#116 prenumerisan (AdMob nalaz spojen u #111), izvori coina za analitiku, provjera Homea na 3 omjera, ekonomija svih novih poklona zajedno, rezultati GUT-a i smoke-alla, šta popraviti prije builda i odluke za vlasnika."
---

# Build 23 — integraciona grana

> **Grana:** `claude/build23-integration`, napravljena od `master` (6ebfd5f) 2026-12-25, samo lokalno u worktreeu `quizzical-boyd-46890b`. **Nije pushana, master nije diran.** Version code / name nisu dirani, `release-check.ps1` nije pokrenut. U master je spaja glavna sesija kad vlasnik kaže.

## Ukratko

- Spojeno svih **8 grana** builda 23 (redom ispod). Grane builda 24 nisu spojene: `b24-*` i `claude/notifications` (G5 Pipovi podsjetnici, napravljena iz `daily-streak`, pod-plan u `build-24/notifikacije.md`).
- Sukobi su bili u analitici, `game_state.gd`, Home tačkama, Home pločicama i dokumentima. Sve funkcije su zadržane i rade zajedno.
- Katalog grešaka je prenumerisan: **#109–#116 jedinstveni**; isti AdMob nalaz je bio upisan 4 puta, sada je jedan unos **#111**. Novi **#117** je lekcija same integracije.
- Novi coini sada imaju svoj izvor u analitici (`e_goals`, `e_chest`, `e_streak`, `e_path`, `e_field`).
- Home sa svim novim stvarima odjednom: **bez preklapanja** na 16:9, 19.5:9 i 21:9.
- GUT **418 / 418** (42 / 42 skripte). Pun smoke-all **146 / 151**. Svih 5 palih je na kraju zeleno: 3 su bila stvaran sudar grana u testovima, a ne u igri (Pipov poklon kao novi razlog Home tačke, F4 odbrojavanje coina), 2 su bila teret. A/B na čistom masteru je urađen za oba koja su ostala crvena i s `-Workers 1`.
- U kodu igre integracija nije našla ništa što blokira build 23 (§ 6).

## 1. Redoslijed spajanja i sukobi

Svaka grana je spojena s `git merge --no-ff`. Sve su počinjale od `6ebfd5f`.

| # | Grana | Tip grane | Merge | Sukobi | Kako riješeno |
|---|---|---|---|---|---|
| 1 | `claude/in-app-review-tech-1e71f2` (K1 + tehnika) | 1fb4e64, pa 2037689 | c739fe0, 53dabc0 | drugi put: changelog, `field_harvest_smoke`, `season_home_smoke` | K1 je istog dana prepravio još 5 smokeova da čekaju stanje; changelog: oba reda; `field_harvest`: K1 čekanje stanja (pokriva i F4 odbrojavanje); `season_home`: K1 `landed` + G2 poruka greške |
| 2 | `claude/analytics-v2-a41dcb` | 346dece | f527b92 | `analytics_events.gd`, `analytics.gd`, `game_state.gd`, katalog | K1 `note_review` ostao uz cijeli v2 dio; stari `batch()` izbačen (v2 ima `batch(now, session)`); `save_from_newer` (K1) i `save_load_report` (v2) oba u `load_player_save` |
| 3 | `claude/daily-goals-7795df` (G1) | 5171ddd | 83713e4 | analitika ×2, `game_state.gd`, katalog, scope, changelog | `note_goal` uz `note_review`; `_note_goal` koristi v2 `_day()` / `_queued()`; berba i prodaja: v2 izvor coina + G1 brojanje zadatka; coini zadataka dobili izvor `goals` |
| 4 | `claude/daily-streak-b30d57` (G2–G4) | 4f2b8bc | f1ed4b1 | `game_state.gd` (dnevni sanduk), `home_news.gd`, `plan-build-22.md`, dokumenti | uzet G2 kod sanduka (niz od 7 dana); izvori `chest` (sanduk) i `streak` (Pipov poklon); u `HomeNews` oba razloga, `goals` pa `pip_gift`; u planu K1, G2, G3, G4 (i G1) označeni |
| 5 | `claude/small-polish-0d1dcf` (B9, F4, C3, B15) | 7975008 | 2c96432 | scope, changelog | redovi zadržani; coini Endless ciljeva dobili izvor `path` |
| 6 | `claude/ember-fen-trophy-34fbdf` (E1 + D3) | e934ab6 | cbbcd0c | `home_news.gd`, `main_menu.gd`, `home_tab_news_smoke.gd`, ekonomija, P12, scope, changelog | razlozi `goals`, `pip_gift`, `trophy` svi; pločica Goals i vijenac oboje u `main_menu` i u listi za blokadu swipea; u smokeu korak 3b (Pipov poklon) + priprema stasha za vijenac; vijenac dobio izvor `field` |
| 7 | `claude/featuring-store-ad4e4d` | 7619946, pa 0e07429 | 51d67cc, 3e4a428 | — | ponovo spojena kad je dobila novi commit (samo dokumenti) |
| 8 | `claude/design-next-wave-f58516` | cff845e, pa 467ab1d | 09f0df2, 3b83c44 | — | isto (dokumenti + Python sim) |

Commitovi same integracije (poslije spajanja):

| Commit | Šta |
|---|---|
| 687bfa9 | izvori coina za analitiku: Endless ciljevi `path`, vijenac `field` |
| 4506cd4 | katalog #109–#116 prenumerisan, AdMob unosi spojeni u #111 |
| 3d125df | `.uid` za `daily_gift_capture.gd` (traži predaja G2–G4) |
| 8194964 | `scripts/dev/build23_home_capture.gd` — Home sa svim novim stvarima + provjera preklapanja |
| a864cc5 | ekonomija ukupno, red Goals u P12 tabeli tačaka, izvori coina u [[analitika-v2]] |
| ec18f13 | popravke smokeova koje su pukle kad su se grane srele (#117) i `journal_claim` header; `.uid` skripte slika |
| 6ebe436 | changelog: red integracije i red Featuring paketa (grana ga nije imala) |

## 2. Katalog grešaka (prenumerisan)

| Broj | Unos | Grana | Bilo |
|---|---|---|---|
| #109 | Aptabase tiho baca događaje starije od 24 h | analytics-v2 | #109 |
| #110 | `level_1` se gubio poslije restarta | analytics-v2 | #110 |
| #111 | svjež worktree: `--import` visi na AdMob downloadu (+ Android export nema template) | analytics-v2, K1, G2–G4, E1/D3 | #111 + #116 + #109 + #109 (spojeno) |
| #112 | unutrašnja klasa ne vidi statičke funkcije vanjske skripte | daily-goals | #112 |
| #113 | ikona u `_draw` je bijeli pravougaonik (tekstura oslobođena) | daily-goals | #113 |
| #114 | smoke vidi početnu vrijednost tweena | small-polish | #114 |
| #115 | testovi „sačekaj N s“ padaju na opterećenom laptopu | K1 | #115 |
| #116 | samo napomena „spojeno u #111“ | K1 | #116 |
| #117 | smoke traži tačno određene razloge Home tačke, a druga grana doda novi (Pipov poklon) | **integracija** (novo) | — |

Reference ispravljene: `changelog.md` (K1 red, G2–G4 red, E1/D3 red), [[G2-G4-dnevni-pokloni]], [[ember-fen-trofej]], [[K1-ocjena-i-tehnika]]. Reference na #109 u kodu analitike (`analytics_events.gd`, `analytics.gd`, `test_analytics_v2.gd`) su na Aptabase unos i ostaju. Poruka commita `616e6fb` (K1) još kaže „catalog #109“; to se ne mijenja.

**Za build 24:** nespojene grane builda 24 već koriste brojeve koji se sudaraju s ovim: `b24-arena` #110, `b24-level-difficulty` #112, `b24-journal-season` #115 i `b24-run` #117. Pri njihovom spajanju prvi slobodan broj je **#118** (#117 je uzela ova integracija); unosi se dodaju redom, a sadržaj ostaje isti.

## 3. Da li sve radi zajedno

### Home (slike u `integracija-slike/`, ne commitaju se)

`build23_home_capture.gd` upali sve odjednom: Gift (dan 3 niza), Goals (nagrada čeka), Pip drži poklon, puna livada (vijenac „Claim 300“), dovoljno sjemena za tačku na Areni (C3). Zatim otvori Gift prozor, Goals modal i Ember Fen polje. Usput provjeri da se Gift, Goals, Basket, Boosts, Looks, Play, Endless, Seasons, vijenac i naslov sezone ne preklapaju (preklapanje = izlaz 1).

| Omjer | Prozor | Home tačka — razlozi | Preklapanja |
|---|---|---|---|
| 16:9 | 506 × 900 | gift, harvest, goals, pip_gift, trophy | nema |
| 19.5:9 | 415 × 900 | isto | nema |
| 21:9 | 386 × 900 | isto | nema |

- Slike: `<omjer>_1_home_all`, `_2_gift_streak` (traka 7 dana), `_3_goals_modal`, `_4_ember_fen` (vijenac i na Ember Fenu).
- **„New seed!“** je u runu (traka plijena), ne na Homeu: `male_stavke_capture.gd` (`MM_PART=run`) na 1080×1920, 1080×2400 i 1440×1920 → `run_*_b9_new_seed.png`, `run_*_b15_goal_toast.png`. Tekst se ne preklapa s HUD-om.
- Odsječena slova: `text_clip_audit_smoke` (u punom smoke-allu) pregleda Goals modal (i „sve pokupljeno“) i ostale `Label` / `Button` ekrane. Traka niza od 7 dana i pilula vijenca crtaju tekst sami (`draw_string`), pa ih audit ne vidi. Pilula računa širinu iz teksta, a traku sam pregledao na slikama sva 3 omjera: ništa nije odsječeno.
- Greška #113 (tekstura učitana u `_draw` pa oslobođena = bijeli pravougaonik): pregledane sve promijenjene skripte. Vijenac i Goals ploča čuvaju teksturu u kešu, a `run_controller` je učitava samo pri postavljanju. Drugih slučajeva nema.

### Analitika

- U `analytics_events.gd` je **19 imena događaja**, nijedno dva puta. Nijedna konstanta ni funkcija nije duplirana. Novi: `goals_open` / `goal_done` / `goals_bonus` (G1), `review_prompt_shown` (K1), `update_*` (P15), v2 `summary`, `boost_up`, `season_unlock`, `first_fail`, `guide_skip`, `consent`, `err_*` (ugašeni).
- Svaki poziv iz igre ide na funkciju koja postoji (`Analytics.*` i `events.*`).
- **Izvori coina:** do integracije su dnevni zadaci, sanduk niza, Pipov poklon, Endless ciljevi i vijenac išli u `e_other`. Sada idu u `e_goals`, `e_chest`, `e_streak`, `e_path` i `e_field`. Tabela je dopisana u [[analitika-v2]].
- K1 `review_prompt_shown` {m} ostao u svom obliku (Play ne javlja ništa više); v2 `batch()` ga kao i svaki događaj dopuni vremenom slanja ako je stariji od 20 h.

### Save šema

Novi ključevi: `build` (K1), `daily_gift` (G2–G4), `meadow_trophies` (D3), `daily_goals` (G1). Nijedan se ne ponavlja, a `SAVE_VERSION` je isti. Stari save radi bez njih (GUT save testovi).

## 4. Ekonomija — svi novi pokloni zajedno

Igrač koji dođe svaki dan i uzme sve:

| Izvor | Coini / dan | Sjeme / dan |
|---|---|---|
| Sanduk niza (G2), prosjek 7 dana: 75 / 80 / 85 / 90 / 100 / 110 / 150 | 98,6 | 6,3 |
| Pipov dnevni poklon (G4) | 20 | 1 |
| Daily Goals (G1), sva tri + bonus | 100 | 3 |
| **Ukupno** | **≈ 219** | **≈ 10** |
| prije builda 23 (ravni sanduk) | 75 | 5 |
| **razlika** | **+144** | **+5** |

Jednokratno: Endless ciljevi (B15) **950 C po sezoni**, vijenac (D3) **300 C po sezoni** = 1 250 C po sezoni (8 sezona → do ~10 000 C kroz cijelu igru, otprilike jedna tema). Povratak poslije 3+ dana pauze (G3): 150 C + 6 rijetkih sjemenki.

Simulacija sva tri dnevna poklona zajedno ([[odluke-za-vlasnika]] A4, 25 min / dan, prve 2 sedmice): casual 568 → 748 C / dan (**+32 %**), prosječan 861 → 1045 (**+21 %**), vješt +7 %. Zadnja besplatna sezona: casual 61 → 50 dana (−19 %), prosječan 45 → 38.

**Ocjena:** nije previše za cilj builda 23 (igrači se vraćaju; najviše dobija casual igrač, a njegov zid na L15–25 je vještina, ne coini). Ipak je na gornjoj granici. S paketom builda 24 (C6) casual dođe do Ambera 27 % brže, a uz više coina ima i manje razloga za ×2 reklamu i kupovinu tema. Preporuka: ne mijenjati prije statistike (`e_goals`, `e_chest`, `e_streak` u `summary`, ~2 sedmice poslije izlaska). Ako treba smanjiti, svaka poluga je jedan broj: Pip 20 → 10 C, 7. dan 150 → 120 C, zadatak 20 → 15 C. Upisano i u [[ekonomija-brojevi]] (red „Build 23 ukupno“).

## 5. Testovi

- **Import** (AdMob `bin` folderi su već bili u worktreeu): bez grešaka. Import je promijenio 416 `.import` fajlova i `project.godot` samo zbog kraja reda, pa su vraćeni (`git diff --ignore-cr-at-eol` prazan). Isto i poslije drugog importa (za `.uid` skripte slika).
- **GUT:** **418 / 418**, 42 skripte = 42 fajla `test_*.gd` (nijedna nije preskočena; K1 nalaz o tihom preskakanju ovdje nije slučaj). JSON greške u logu su namjerne (testovi pokvarenog savea). Poslije GUT-a su mijenjani samo smokeovi, dokumenti i Python, ne kod igre.
- **Pun `smoke-all -CleanSave -Workers 2`** (jednom; 1,6 GB slobodnog RAM-a; u isto vrijeme radilo 4–6 Godot procesa drugih sesija): **146 / 151 OK** za 61,9 min. Prošli su i `level_path`, `home_tab_news`, `season_home` i `text_clip_audit` (Goals modal), koji su drugim sesijama znali pasti.
- **Pali, ponovljeni s `-Workers 1`:**

| Smoke | Šta je palo | Uzrok | Urađeno | Poslije |
|---|---|---|---|---|
| `daily_goals_smoke` | „HomeNews should name only 'goals', got [goals, pip_gift]“ | **sudar grana:** G4 Pipov poklon je novi razlog Home tačke, a postavka G1 testa ga ne gasi (#117) | postavka gasi Pipov poklon | OK |
| `ember_fen_smoke` | „Home tab dot should be off (reasons [pip_gift])“ | isto (#117) | postavka gasi Pipov poklon i označi današnje zadatke pokupljenim (berba u testu može završiti zadatak) | OK |
| `meadow_trophy_smoke` | prošao, ali ista zamka (korak C traži tačno `[trophy]` poslije berbe) | isto (#117) | ista postavka, unaprijed | OK |
| `fix_tel6_smoke` | run / loot scena nije predučitana za 60 s (2 ×) | **ne blokada:** dijagnoza uslova lanca (stranice → Settings → pozadinski load) pokazuje da sve prođe; A/B pod istim teretom master 37,8 s, build 23 42,1 s (run scena 4,9 → 7,0 s, više sadržaja) | K1 je u drugoj rundi isti dan nezavisno podigao rok na 150 s (uzeto pri ponovnom spajanju; moj rok od 90 s povučen) | OK; master A/B OK |
| `journal_claim_smoke` | 1. ljuljanje kristala nije uhvaćeno; 2. „header coins should reach the wallet ('129', want 130)“ | 1. teret (#115); 2. **sudar grana:** F4 (male stavke) odbrojava coine u headeru još 0,25–0,6 s poslije zadnjeg novčića, a test gleda fiksno poslije 1,2 s | provjera headera čeka stanje (`SmokeWait.until`, rok 6 s) | OK; master A/B OK |
| `muncher_rig_smoke` | „last 0.25 s should be m_thaw“ | teret (prozor od 0,25 s, Muncher nije mijenjan) | ništa | OK |

- **Poslije ponovnog spajanja K1** (5 smokeova koje je K1 prepravio, na spojenom kodu, `-Workers 1`): `boost_missing_to_camp`, `field_harvest`, `fix_tel6`, `level_path`, `season_home` — **5 / 5 OK**.
- **Slike:** Home sa svim novim stvarima na 3 omjera bez preklapanja (§ 3); „New seed!“ i Endless cilj u runu na 3 rezolucije.

## 6. Šta popraviti prije builda 23

U kodu igre integracija nije našla ništa što blokira build. Svi sudari su bili u testovima i popravljeni su. Prije uploada ostaje:

1. **Vlasnik:** odluke A1 (politika privatnosti) i A2 (broj verzije, 1.1) iz [[odluke-za-vlasnika]]. Bez A2 se ne zna `version_name`, a ova grana ga nije dirala.
2. **Glavna sesija:** spojiti `claude/build23-integration` u master kad vlasnik kaže. Potom `scripts/release-check.ps1` (jedini put do AAB-a).
3. **Kapija i nestabilni smokeovi:** `release-check` pušta smokeove na čistom saveu. K1 je u drugoj rundi prepravio `season_home`, `fix_tel6`, `boost_missing_to_camp`, `field_harvest` i `level_path`. Od onih koji su ovdje pali pod teretom ostaju s „sačekaj N s“ samo `journal_claim` (ljuljanje kristala, 2,7 s) i `muncher_rig` (prozor 0,25 s). Preporuka: kapiju pokrenuti kad druge sesije ne vrte Godot, ili prije toga prepraviti ta 2 po #115 (posao: sitno).
4. **Pratiti, ne blokira:** hub i pozadinsko učitavanje run scene su na opterećenom laptopu ~11 % sporiji nego na masteru (run scena se učitava u pozadinskom threadu, igrač to ne čeka). Na telefonu provjeriti hladan start s `scripts/phone-like-run.ps1` uz kapiju.
5. **Sitno u dokumentima (van integracije):** `plan-build-22.md` § Build 23 još ima stari rok Indie Corner (~25. 2.) i „Major update za Featuring“ ([[featuring-store-paket]] kaže ~15. 1. i da Featuring forma ne prima ažuriranja). `CLAUDE.md` upućuje na `docs/06-production/otvorena-pitanja.md`, a fajl je u `docs/07-meta/`.

## 7. Odluke za vlasnika

Sve odluke iz grana su na jednom mjestu u [[odluke-za-vlasnika]] (§ 0 deset najvažnijih, § A prije builda 23). Integracija dodaje ove:

| # | Pitanje | Izabrano (urađeno) | Alternativa |
|---|---|---|---|
| I1 | Kojem izvoru u statistici idu novi coini | zadaci `goals`, sanduk niza `chest` (nastavak starog dnevnog sanduka), Pipov poklon `streak`, Endless ciljevi `path`, vijenac `field` | posebni izvori `pip`, `endless` i `trophy` (treba nova imena u `COIN_SOURCES` i u čitaču statistike) |
| I2 | Ekonomija svih poklona zajedno | ostaviti brojke, gledati statistiku ~2 sedmice (= A4) | smanjiti jednu polugu odmah (Pip 20 → 10 je najmanje vidljivo) |
| I3 | Četiri AdMob unosa u katalogu | jedan unos #111, #116 napomena | ostaviti sva četiri (zbunjuje) |

## Povezano

- [[06-production/_index|← Produkcija]] · [[plan-build-22]] · [[odluke-za-vlasnika]] · [[05-technical/godot/greske-katalog|greske-katalog]] · [[02-design/ekonomija-brojevi|ekonomija-brojevi]]
- Grane: [[K1-ocjena-i-tehnika]] · [[analitika-v2]] · [[daily-goals]] · [[G2-G4-dnevni-pokloni]] · [[male-stavke]] · [[ember-fen-trofej]] · [[featuring-store-paket]] · [[dizajn-sljedeci-talas]]
