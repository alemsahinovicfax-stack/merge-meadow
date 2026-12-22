---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, plan, build-21, glavni-plan]
povezano:
  - CHECKPOINT
  - plan-fix-tel-10
  - analiza-poslije-builda-21
  - analiza-reklame-2026-12-21
  - plan-build-22
  - scope-i-granice
  - play-uploads
ai_sažetak: "Glavni plan za build 21 (v1.0.2, 2026-12-21): 14 koraka P0–P13. Svaki korak prvo dobije svoj pod-plan u build-21/, pa implementaciju, testove i commit. Jedna sesija ih radi redom. Sadrži odluke vlasnika od 2026-12-21: prihvaćene sve preporuke, pregled tutorijala, bez 2 Practice runa, težina Levela 1 = stari Level 5."
---

# Build 21 — glavni plan (v1.0.2)

> **Zahtjev vlasnika 2026-12-21:**
> - „Prihvatam preporuke“ — svih 10 otvorenih pitanja iz [[plan-fix-tel-10]] riješeno je po preporuci.
> - Novo u buildu: pregled, analiza, kritika i prepravke tutorijala; izbacivanje dva Practice runa; težina Levela 1 kao sadašnji Level 5.
> - „Neka jedna sesija bude zadužena za ovaj build … da radi jedno po jedno. Dajem ti sve dozvole, radi po svom.“
>
> Ovo je **plan za pravljenje planova**: svaki korak ispod (P0–P13) prvo dobije svoj **pod-plan** u `docs/06-production/build-21/`. Tek onda slijede implementacija, testovi, dokumentacija i commit, pa sljedeći korak.

## Kako sesija radi jedan korak

1. **Pročitaj** red koraka u tabeli i izvorni dio plana (najčešće [[plan-fix-tel-10]] § 10x).
2. **Istraži kod uživo** (putanje i linije u starim planovima mogu biti zastarjele). Napiši pod-plan `build-21/PNN-<kratko>.md` po šablonu ispod. Pod-plan je stvarni plan: tačni fajlovi, funkcije, migracija savea, testovi i rizici.
3. **Implementiraj** po pod-planu. Ako tokom rada promijeniš plan, upiši to u pod-plan (§ Odluke tokom rada).
4. **Testiraj**:
   - novi smoke ili GUT za ono što je urađeno;
   - `scripts/gut-run.ps1`;
   - `scripts/smoke-all.ps1` (ili `-Filter` za brzi krug pa cijeli na kraju koraka);
   - za UI: `scripts/screen-matrix.ps1`;
   - za trošak: bench.
   - Uvijek s izolovanim `APPDATA` (kopija u scratch), nikad na vlasnikovom saveu.
5. **Dokumentacija:**
   - `changelog.md`;
   - [[greske-katalog]] kad nešto pukne i potroši vrijeme;
   - izvorni plan: označi ✅;
   - ovaj fajl: kolona Status.
6. **Commit** samo svojih fajlova (eksplicitne putanje, **nikad** `git add -A` / `git add .`). Poruka je na engleskom, s `Co-Authored-By` linijom.
7. Sljedeći korak. Poslije sažimanja konteksta: ovaj fajl → prvi red čiji Status nije ✅.

### Šablon pod-plana

```
---
type: produkcija
status: draft → aktivan → zatvoreno
milestone: M8
tags: [build-21, …]
povezano: [plan-build-21, plan-fix-tel-10]
ai_sažetak: "…"
---
# PNN — naslov
## Cilj (riječi vlasnika ako postoje)
## Stanje u kodu (fajl:linija, kako radi danas)
## Dizajn i odluke (sa razlogom; „Odluka agenta“ gdje vlasnik nije rekao)
## Koraci implementacije
## Save i migracija (stari igrači, stari saveovi)
## Testovi (novi + postojeći koji se mijenjaju + bench/telefon)
## Rizici
## Kriterij „gotovo“
## Rezultat (popunjava se na kraju: šta je urađeno, testovi X/Y, commit)
## Povezano — [[plan-build-21]] · [[_index|← Produkcija]]
```

## Pravila za ovu sesiju

**Dozvole i odluke**
- Vlasnik je dao **sve dozvole**: odluke donosiš sam i upisuješ ih u pod-plan.
- Vlasnika pitaš **samo** za ono što ne možeš sam (lista: [§ Kad treba vlasnik](#kad-treba-vlasnik)). Tada nastavi sa sljedećim korakom koji ne zavisi od odgovora.
- Bez ⚠️ SCOPE bloka: sve ovdje je eksplicitan zahtjev; red je u [[scope-i-granice]].

**Git**
- Commit poslije svakog završenog koraka; `git push origin master` na kraju P12 i P13.
- Bez feature grana i PR-ova.
- **`marketing/poster/` ne diraj** — paralelno ga radi druga sesija (promotivni plakat).

**Godot i testovi**
- Prozor igre **ne paliti** osim kad vlasnik traži; sve provjere su headless.
- Godot samo preko `scripts/godot-*.ps1` (OpenGL).
- Emulator i Gradle nikad u isto vrijeme (laptop ima 6 GB RAM-a).

**Release**
- AAB samo kroz `scripts/release-check.ps1` → `RELEASE OK`.
- Verzija se diže tek u P13.
- Sva ostala pravila iz `CLAUDE.md` važe (`FileAccess` / `res://`, bez 1633/1920, touch test, `.import` za nove assete).

## Odluke vlasnika 2026-12-21 (otvorena pitanja iz plan-fix-tel-10)

| # | Pitanje | Odluka |
|---|---|---|
| 1 | 10a: rast polja i po vremenu (2 h po koraku)? | **Da** |
| 2 | 10a: broje li se tutorijalski leveli? | **Da** — svi pređeni leveli (Practice runovi ionako nestaju, P5) |
| 3 | 10a: „Fields grow only from cleared levels“ na plijenu poslije pada? | **Da**, samo kad izdanak čeka |
| 4 | 10b: crvena tačka | **Samo novi višak** (gasi se kad se otvori Flowers) |
| 5 | 10b: rezerva boostova za sve otključane sezone | **Da** |
| 6 | 10b: dizajn | **Kratki CD brief** (Claude Design paket) |
| 7 | 10d: filter reklama | **PG** (odlučeno 2026-12-18) |
| 8 | 10f: Auto Backup | **Da** |
| 9 | 10g7: politika privatnosti | **Ime i prezime + država + email podrške** |
| 10 | 10g1: izbor Mochija | **Ormar** |
| 11 | 10f3: poruka za nečitljiv save | „Your saved progress couldn't be read, so a new game was started. Sorry about that!“ |

## Već urađeno prije ovog plana (nije commitano)

- **Ekran pri pokretanju:** jedna slika pri pokretanju (`greske-katalog` #90, `android_res/`, `splash_android_432.png`).
- **Nova 3D ikona:** `make_app_icons.gd`, `pip_icon_3d.py`.
- **Polje:** znak „spreman“ na ★3 cvijeću polja (FIX-HOME-1, `field_ready_cue_smoke`).
- **Ekran plijena:** „Next level“ / „Play again“ (`loot_next_level_smoke`).
- **Reklame (dio 10d):** nove AdMob jedinice u `monetization_config.gd` ([[analiza-reklame-2026-12-21]]).
- **Dokumentacija:** [[analiza-poslije-builda-21]], [[plan-build-22]], [[plan-fix-tel-10]], `greske-katalog` #93.

## Koraci

| # | Pod-plan (napravi) | Šta | Izvor | Zavisi od | Vlasnik | Status |
|---|---|---|---|---|---|---|
| P0 | `build-21/P00-osnova.md` | Stanje stabla, puni testovi (GUT + smoke-all na čistom saveu), **commit dosadašnjeg rada** („Build 21 groundwork …“) | ovaj fajl | — | — | ✅ 2026-12-21 (GUT 165/165; smoke 108/117 pod 100 % CPU, 4 vremenska pada → ponovo u P12) |
| P1 | `build-21/P01-10b-cd-brief.md` | **Samo CD brief** za Camp (sekcije Recommended / Not recommended to sell, crvena tačka, svjetlucanje, „Sell all extra“) → predati vlasniku odmah, da Claude Design radi dok ide ostalo | [[plan-fix-tel-10]] § 10b, g4 | P0 | pokreće CD, vraća zip | ✅ 2026-12-21 brief [[camp-sell-cd-brief]] pushan; **čeka vlasnika:** CD prompt iz §8 → zip `design_handoff_camp_sell/` |
| P2 | `build-21/P02-10f-hitno.md` | 10f: kategorija Game, rupa u snimanju savea, nečitljiv save + poruka (pitanje 11), Auto Backup, dev skripte van AAB-a, simboli, 8 testova neovisnih o saveu, higijena | § 10f | P0 | simboli za build 20 (Play Console) | ✅ 2026-12-21 [[P02-10f-hitno]]; **čeka vlasnika:** simboli za build 20 (uputa u § Rezultat pod-plana) |
| P3 | `build-21/P03-10a-polje.md` | 10a: polje raste samo od pređenog levela ili 2+ min Endlessa (+ vrijeme, pitanja 1–3) | § 10a | P0 | — | ✅ 2026-12-21 [[P03-10a-polje]] (casual sporiji do Ambera ~10 d — prihod polja je bio od padova) |
| P4 | `build-21/P04-10j-tezina.md` | **10j (novo):** težina Levela 1 = sadašnji Level 5; 1–15 preraspoređeno; 16+ isto ([§ 10j](#10j--težina-1-15)) | ovaj fajl | P0 | — | ✅ 2026-12-21 [[P04-10j-tezina]] (L1 casual prolaz 89 → 80 %) |
| P5 | `build-21/P05-10h-tutorijal-analiza.md` | **10h-a (novo):** detaljan pregled, analiza i kritika cijelog tutorijala → izvještaj `build-21/analiza-tutorijala.md` + lista popravki ([§ 10h](#10h--tutorijal-pregled-kritika-prepravke)) | ovaj fajl | P4 | — | ✅ 2026-12-21 [[P05-10h-tutorijal-analiza]] → [[analiza-tutorijala]] (T1–T12 u P6, T13–T15 u P12, T16 build 22) |
| P6 | `build-21/P06-10i-bez-practice.md` | **10i (novo):** izbaciti 2 Practice runa; tutorijal kreće od Levela 1. Uz to popravke iz P5 koje ne zavise od Campa (npr. **Muncher u Areni miruje dok se ne spoji prvo sjeme**) ([§ 10i](#10i--bez-practice-runova)) | ovaj fajl, P5 | P5 | — | ✅ |
| P7 | `build-21/P07-10d-reklame.md` | Ostatak 10d: backoff, pristanak na povratku, živo „No ad now“, dijagnostika, Aptabase `ad_fail` (+`http_403`), **PG**, `ads-emulator-check.ps1`. Uz to g7: politika privatnosti (PG rečenica + ime, država, email) | § 10d, g7 | P0 | država (ako nije u docs); objava politike je push | ✅ 2026-12-21 [[P07-10d-reklame]] (GUT 184/184; politika ide s pushom u P12; emulator vidi pod-plan) |
| P8 | `build-21/P08-10e-berba.md` | 10e: berba na polju glatko (prvo bench, pa popravka) | § 10e | P3 | — | ✅ 2026-12-22 — siv izdanak ~0,8 s → ~0,2 s poslije tapa (latice u svom sloju), prewarm ★1/★2 + sivi shader, bazen rasipanja 24 |
| P9 | `build-21/P09-10c-staze.md` | 10c: druga staza uz malo povlačenja | § 10c | P0 | proba na telefonu (može u internom testu) | ✅ 2026-12-22 — druga staza sa ivice uz ~120–150 px (bilo 370–610), korak čeka slijetanje; čeka telefon (interni test) |
| P9b | `build-21/P09b-10k-revive.md` | **10k (novo, vlasnik 2026-12-21):** šta se dešava poslije Revive reklame — odgovor vlasniku + nastavak runa: priprema / odbrojavanje, ubrzanje do brzine pri sudaru, sigurna zona ([§ 10k](#10k--nastavak-poslije-revive)) | ovaj fajl | P9 (oba diraju osjećaj runa) | proba na telefonu (interni test) | ✅ 2026-12-22 — Pip ustane, 3-2-1, ubrzanje 0,4 → puna brzina za 2,5 s bez prepreka, cilj i sat tačni, pauza i povratak u aplikaciju; čeka telefon (interni test) |
| P10 | `build-21/P10-10b-camp.md` | 10b + g4: Camp sekcije, tačka, svjetlucanje, Sell all extra — **po CD paketu** (benchmark animacija, FPS) | § 10b, P1 | CD zip | zip | ✅ 2026-12-22 **bez CD zipa** (vlasnik: „probaj sam“) — dizajn po briefu, odluke u § Odlučeno; T13 urađen; GUT 196 / 196, novi `camp_sell_sections_smoke`, A/B FPS bez regresije (Trade na cvijetu brži); **slike u `build-21/P10-slike/` čekaju vlasnika** |
| P11 | `build-21/P11-10g-dorade.md` | g1 Mochi u Ormaru, g2 Pip reaguje na tap, g3 Rate dugme, g5 Pip gleda sjemenku, g6 Ormar → Shop | § 10g | P0 | — | ✅ 2026-12-22 — svih 5 + T14 / T15 iz P5; 2 nova smokea, 52 / 52 + GUT 184 / 184 |
| P12 | `build-21/P12-10h-tutorijal-camp.md` | **10h-b:** tutorijal prilagođen novom Campu i novim opcijama (10b, g1, g4…), ostatak popravki iz P5; završni pregled: GUT + smoke-all, screen-matrix (6 omjera), phone-like-run, FPS bench; push | P5, P10, P11 | P10, P11 | — | ✅ 2026-12-22 bez Campa — GUT 184 / 184, smoke 126 / 126 (1 nestabilan prolazi sam), 6 testova iz paketa, matrica (ispravljena pilula Mochi), A/B FPS u šumu; T14 / T15 uz P11; **T13 čeka P10** |
| P13 | `build-21/P13-release.md` | Verzija 21 / 1.0.2 → `release-check.ps1` RELEASE OK → emulator `ads-emulator-check` (200) → interni test → produkcija; red u [[play-uploads]]; simboli; push | § „Na kraju builda“ | sve | upload u Play Console, testni uređaj, proba na telefonu | ✅ agent 2026-12-22: RELEASE OK (code 21 / 1.0.2, AAB 69,4 MB), ADS OK na emulatoru za obje jedinice, push; uputa [[upload-build-21]]. **Čeka vlasnika:** AdMob testni uređaj → upload na interni test → proba na telefonu → produkcija; poslije uploada red u [[play-uploads]] |

**Redoslijed je preporuka.**
- P1 ide rano jer CD paket traje.
- Dok vlasnik ne vrati zip, rade se P2–P9, P9b i P11; P10 tek kad zip stigne.
- Ako nešto čeka vlasnika, preskoči na sljedeći nezavisan korak i upiši „čeka vlasnika: …“ u Status.

## 10h — tutorijal: pregled, kritika, prepravke

> ✅ **Analiza urađena 2026-12-21 (P5):** [[analiza-tutorijala]] — popravke T1–T12 u P6, T13–T15 u P12, T16 u [[plan-build-22]].

**Zahtjev:**
> „Želim u buildu još detaljni pregled, analizu, kritiku na tutorijal i prepravke. Na primjer kada u areni teče tutorijal, dio kada igrač treba da spoji dva sjemena, muncher se u tom momentu kreće i jede a ne bi trebao dok se ne spoji prvo sjeme. Tutorijal treba da se prilagodi novom prikazu kampa i novim opcijama.“

**P5 — analiza.** Izvještaj `build-21/analiza-tutorijala.md`, na bosanskom, jednostavnim riječima. Pokriva:
- **Cijeli put novog igrača:** prvo pokretanje → pristanak (UMP) → Level 1 → plijen → Home / polje → Level Path → Camp (Flowers, Seeds, boostovi) → Arena (vrata, prvi spoj, Muncher, štetočina) → Shop / Ormar → Endless.
- **Svaku lekciju:** `Tutorial` (`economy/tutorial.gd`), `GuideOverlay` / `guide_seen`, `should_prompt_merge`, `arena_pest_shown`, savjeti u runu i na plijenu.
- **Kritiku:** šta je nejasno, predugo, prerano ili prekasno; šta igrača ostavi bez vođenja; šta se ponavlja; šta blokira; šta se može preskočiti slučajno; tekst (engleski u igri, kratko i jasno).
- **Poznat bug:** u Arena lekciji „spoji dva sjemena“ Muncher se kreće i jede. Treba da **miruje** (ne kreće se, ne jede, ne prijeti) dok igrač ne napravi prvi spoj, pa tek onda kreće, uz lekciju o Muncheru ako postoji.
- **Usklađenost s novim stvarima u buildu 21:** nema Practice runova (P6); teži Level 1 (P4); Camp sekcije Recommended / Not recommended to sell, crvena tačka, Sell all extra (P10); Mochi u Ormaru (P11); polje raste od pređenih levela (P3).
- **Mjerenje:** koliko tapova i sekundi do prve igre, prvog spoja i prve kupovine; gdje bi igrač mogao odustati. Ako Aptabase već ima funnel događaje (`analytics_events.gd`), koristi njih.
- **Ishod:** prioritetna lista popravki. **Sve popravke idu u ovaj build:** one bez Campa u P6, one s Campom u P12. Lista se ne skraćuje osim ako je stavka očito za build 22 (tada u [[plan-build-22]] s razlogom).

**P6 / P12 — popravke** po listi iz P5, svaka sa smoke testom. Testovi prolaze cijeli tutorijal od praznog savea: `tutorial_*` / `guide_*` / `arena_*` smoke.

## 10i — bez Practice runova

> ✅ **Urađeno 2026-12-21 (P6)** — [[P06-10i-bez-practice]]. Vlasnik usred koraka: „izbaci practice, ostavi tutorijal na prvom lvlu“ → sve lekcije Practice runova (i zagarantovano sjeme) su sada u Levelu 1, s mirnim početkom (prve prepreke od 8 s, prva 3 reda bez parova). Uz to iz P5: Nibbs spava do prvog spoja, prva runda Arene 8 sjemenki, tap u reflektoru radi, Home kartice jedna po jedna.

**Zahtjev:**
> „Želim u potpunosti da izbacim dva practice levela na početku i odmah da tutorijal kreće od prvog levela.“

**Danas:** tutorijal su dva vođena runa `TutorialStep.RUN1` (coini, zagarantovano sjeme) i `RUN2` (prva prepreka), s natpisom „Practice“ (`visual/ui_run.gd` ~l.224). Tek onda dolazi Level Path / Level 1 (`economy/tutorial.gd` header).

**Novo:** novi igrač odmah igra **Level 1**. Ono što su Practice runovi učili (pomjeranje, coini, sjeme, prva prepreka) ide kao **kratki savjeti unutar Levela 1** i njegovog plijena. Šta tačno ostaje, odlučuje P5. Kriterij: igrač ne smije izgubiti Level 1 zato što nije znao kontrole. Level 1 je sad težak kao stari Level 5 (P4), pa možda treba blaži uvod u prvih nekoliko sekundi (npr. prvih ~8 s bez prepreka, ili prva prepreka u jednoj stazi).

**Save i migracija:**
- Igrač usred RUN1 / RUN2 (stari save) → tutorijal ide naprijed na stanje „Level 1 dostupan“, ništa se ne gubi (zagarantovano sjeme dati ako ga nije dobio).
- Završeni tutorijal ostaje isti.
- Enum vrijednosti se ne brišu (stari saveovi).

**Ostalo:**
- Ukloniti mrtav kod i tekstove Practice runa, sa svim pozivima.
- Testovi: prazan save → prvi run je Level 1; stari save u RUN1 / RUN2 → ispravna migracija.
- Svi smoke testovi koji očekuju „Practice“ (grep) se prepravljaju.
- Analitika: postojeći funnel događaj za tutorijal (ako postoji) mora i dalje imati smisla.

## 10j — težina 1–15

> ✅ **Urađeno 2026-12-21 (P4)** — brojevi, simulacija i testovi: [[P04-10j-tezina]].

**Zahtjev:**
> „Želim da težina prvog levela bude kao da kreće od petog trenutno levela, mislim na brzinu i neprijatelje i prepreke, zatim prilagodi ostale levele prema tome, ne pomjeraj težinu dalje od 15 lvla.“

**Gdje je:** `data/run_levels/levels.json`. Level N je iste težine u svakoj sezoni.
- **Težina:** `scroll_speed_mult`, `speed_ramp`, `obstacle_chance`, `pair_chance` (+ globalni `obstacle_rate_mult` = 3.0).
- **Trajanje i plijen ostaju po levelu:** `duration_sec`, `spawn_*`, `pickup_seed_chance`, `rare*`.

**Pravilo:**
- Novi Level 1 = stari Level 5; novi Level 15 = stari Level 15; između linearno: novi Level n ≈ stari level `5 + (n−1)·10/14`.
- **Level 16+ se ne mijenja.**
- Endless se ne mijenja (osim ako P4 pokaže da njegov start postaje lakši od Levela 1; tada se odluka upisuje).
- „Neprijatelji“: u runu postoje samo prepreke (i parne prepreke). Ako P4 nađe vrste prepreka koje se otključavaju po levelu, i one se pomjeraju po istom pravilu.

**Prijedlog (izračunato 2026-12-21 linearnom interpolacijom; P4 provjerava i fino podešava):**

| Level | ≈ stari | Brzina (sada → novo) | Ramp | Prepreke | Parne |
|---|---|---|---|---|---|
| 1 | 5,0 | 1.080 → 1.140 | 0.0240 → 0.0270 | 0.108 → 0.158 | 0.040 → 0.106 |
| 2 | 5,7 | 1.090 → 1.154 | 0.0250 → 0.0277 | 0.120 → 0.167 | 0.054 → 0.119 |
| 3 | 6,4 | 1.110 → 1.164 | 0.0260 → 0.0284 | 0.132 → 0.177 | 0.071 → 0.132 |
| 4 | 7,1 | 1.130 → 1.173 | 0.0260 → 0.0290 | 0.145 → 0.187 | 0.088 → 0.145 |
| 5 | 7,9 | 1.140 → 1.187 | 0.0270 → 0.0290 | 0.158 → 0.196 | 0.106 → 0.158 |
| 6 | 8,6 | 1.160 → 1.201 | 0.0280 → 0.0296 | 0.171 → 0.206 | 0.124 → 0.172 |
| 7 | 9,3 | 1.170 → 1.213 | 0.0290 → 0.0303 | 0.185 → 0.216 | 0.142 → 0.186 |
| 8 | 10,0 | 1.190 → 1.220 | 0.0290 → 0.0310 | 0.198 → 0.226 | 0.161 → 0.200 |
| 9 | 10,7 | 1.210 → 1.234 | 0.0300 → 0.0317 | 0.212 → 0.237 | 0.180 → 0.214 |
| 10 | 11,4 | 1.220 → 1.244 | 0.0310 → 0.0324 | 0.226 → 0.247 | 0.200 → 0.228 |
| 11 | 12,1 | 1.240 → 1.253 | 0.0320 → 0.0330 | 0.241 → 0.257 | 0.220 → 0.242 |
| 12 | 12,9 | 1.250 → 1.267 | 0.0330 → 0.0330 | 0.255 → 0.268 | 0.239 → 0.256 |
| 13 | 13,6 | 1.270 → 1.276 | 0.0330 → 0.0336 | 0.270 → 0.279 | 0.259 → 0.271 |
| 14 | 14,3 | 1.280 → 1.286 | 0.0340 → 0.0343 | 0.285 → 0.289 | 0.280 → 0.286 |
| 15 | 15,0 | 1.300 → 1.300 | 0.0350 → 0.0350 | 0.300 → 0.300 | 0.300 → 0.300 |

**Važno za P4:**
- Gustina prepreka = `60 / spawn_interval × spawn_chance × obstacle_chance × obstacle_rate_mult`. Kod starog Levela 5 to je ~16 redova u minuti, a kod starog Levela 1 ~9,7.
- `spawn_interval` / `spawn_chance` ostaju po levelu (plijen), pa P4 bira: ili `obstacle_chance` po tabeli, ili `obstacle_chance` tako da **prepreka u minuti** odgovara starom levelu iz kolone „≈ stari“. **Preporuka:** prepreke u minuti, jer to igrač osjeti.
- **Provjera:**
  - postojeći balans testovi (grep `levels.json`, `run_balance`, `run_level_config`);
  - bench ili simulacija runa: Level 1 mora biti prelazan bez Practice runova, uz savjete iz P6;
  - `_doc` u `levels.json` dopuniti (ciklus 1c, 2026-12-21).

## 10k — nastavak poslije Revive

**Zahtjev (vlasnik, 2026-12-21):**
> „Također za build dodaj pitanje i istraživanje i rješenje problema o tome šta se dešava kada igrač pregleda reklamu za revive? Kako ponovo starta igru? Da li se prepreke i loot oko njega u nekom radiusu uklanjaju i kako starta u nastavak, možda da se eksponencijalno ubrzava kroz nekoliko sekundi i dostiže brzinu kojom je išao dok se sudario i ostalo.“

**Danas (brzi pregled, P9b provjerava):**
- `loot_screen._on_revive_pressed` → reklama → `GameState.request_revive()` (`_apply_revive_clawback`: skine coine isplaćene pri padu, `revive_used_this_run`, `resume_pending`) → `go_to_scene(SCENE_RUN)` — scena runa se učita **ispočetka**.
- `run_controller._ready` → `_resume_run()` vrati `elapsed`, sirovi plijen i twinove → `_reset_common()` → odmah `_STATE_RUNNING`.
- Posljedice: **nema odbrojavanja** (pauza ima 3-2-1), **nema zagrijavanja** (`scroll_speed` odmah puna brzina za taj `elapsed`; Endless ista stepenica), **nema zaštite**; svijet prazan (nestane i plijen ispred), prvi red prepreka poslije jednog normalnog razmaka (na kasnim levelima i u Endlessu kratko); nema `run_start` animacije ni `run_go` zvuka; pozadina možda kreće od početka.

**P9b daje:**
- (a) **odgovor vlasniku** na bosanskom: šta se dešava korak po korak (level i Endless) i šta je loše;
- (b) **nastavak:** kratka priprema (Pip „oživi“ + odbrojavanje / „Ready?“ u stilu `resume_countdown`), **ubrzanje od niže brzine do brzine pri sudaru kroz ~2–3 s** (ease-in / eksponencijalno, izmjeriti), **sigurna zona** bez prepreka (plijen u njoj — odluka agenta), po potrebi kratka zaštita sa svjetlucanjem; usklađeno: vrijeme levela, cilj (`remaining_distance` / finish gate), Endless rekord; pauza tokom pripreme i ubrzanja; prst na ekranu; Reduce motion; povratak iz reklame (app resume);
- (c) **testovi:** novi smoke za revive u levelu i Endlessu (nema prepreke u sigurnoj zoni, brzina raste monotono i stigne brzinu sudara za N s, plijen sačuvan, `elapsed` i cilj tačni, jedan revive po runu, pauza tokom ubrzanja); postojeći revive testovi (grep `revive`) prolaze; uputa za probu na telefonu.

## Kad treba vlasnik

| Kada | Šta | Kako |
|---|---|---|
| P1 | Pokrenuti Claude Design s briefom, vratiti zip | Brief s punim putanjama (CD čita repo samo po tačnoj putanji); poslije paketa `.md` izvještaj na bosanskom i FPS benchmark animacija |
| P2 | Simboli za build 20 u Play Console | Uputa korak po korak (vlasnik klikće) |
| P7 | Država za politiku privatnosti | Prvo potraži u docs (Play Console nalog, W-8BEN bilješke); ako nema, pitaj jednom kratko |
| P9 / P9b / P13 | Proba staza, nastavka poslije Revive i reklama na telefonu | Interni test, uputa šta probati |
| P13 | Testni uređaj u AdMobu | Vlasnik daje ID uređaja s telefona (ili logcat); agent ga može upisati u AdMob u browseru (`authuser=1`) |
| P13 | Upload AAB-a i slanje na pregled | Uputa korak po korak; agent ne unosi lozinke |

## Na kraju builda (P13)

1. `project.godot` / `export_presets.cfg`: version code **21**, name **1.0.2**.
2. `scripts/release-check.ps1` → **RELEASE OK**.
3. `scripts/ads-emulator-check.ps1` → `ADS OK`: `mads/gma` 200 s reklamom za obje nove jedinice (Rewarded `…/7206790065`, Interstitial `…/7733403673`). Emulator tek kad Gradle završi.
4. Vlasnik: testni uređaj u AdMobu → interni test → „Test Ad“ na telefonu → produkcija.
5. Red u [[play-uploads]]; simboli; `changelog`; CHECKPOINT `sljedeci_korak`; memorija (launch status).
6. `git push origin master`.

## Povezano

- [[plan-fix-tel-10]] — detalji 10a–10g
- [[analiza-poslije-builda-21]] · [[analiza-reklame-2026-12-21]] · [[plan-build-22]] (sve što nije u ovom buildu)
- [[scope-i-granice]] · [[CHECKPOINT]] · [[play-uploads]]
- [[_index|← Produkcija]]
