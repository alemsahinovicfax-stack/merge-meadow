---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, plan, izmjene, telefon]
povezano: [plan-build-21, plan-build-22, play-uploads, scope-i-granice, CHECKPOINT]
ai_sažetak: "Build 22 (1.0.3, code 22): 16 izmjena koje je vlasnik tražio poslije probe builda 21 na telefonu — Shop na Looks, zvuk u pauzi, swipe i tap kontrola, Camp sekcije zamijenjene, Sell all s coinom, Journal bez skrola i ★3 claim, tačke ujednačene, tačka na Basketu, Pip i pickupi, Revive čisti donju polovicu, puni redizajn Run HUD-a; plus boost Auto Merge (P10, vlasnik 2026-12-23: ide u build 22) i P11 (Journal claim sa zvukom, vodič na tap, plijen po sezoni) i P12 (Auto Merge let se uvijek završi, odsječeni repovi slova, lekcija Basketa tek kad ima izbora, tačka na tabu Home) i P13 (novi Pip i na traci runa i u Garderobi, stari crtež obrisan; Auto Merge ne uzima sjemenku iz ruke; zaobljen reflektor vodiča) i P14 (oblačić s polja ne prelazi na drugu stranicu) i P15 (ažuriranje s Playa: Googleov ekran na hubu, od 3. dana igra zaključana dok ne ažurira, bez interneta igra normalno); koraci P0–P15 s testovima i odlukama."
---

# Build 22 (1.0.3) — izmjene poslije probe builda 21

> **Vlasnik 2026-12-22:** uploadao je build 21 na interni test, probao ga na telefonu i traži nove izmjene (sređeno u poruci glavne sesije).
> Stari spisak [[plan-build-22]] (Daily Goals, ocjena, niz dana…) ostaje **backlog za build 23+**.
> Pod-planovi su u `docs/06-production/build-22/PNN-*.md`. Svaki korak: pod-plan, kod, GUT + smoke (APPDATA = scratch), FPS za svaku novu animaciju, Reduce motion svuda, docs, commit + push.

## Pravila

- Prozor igre se nikad ne pali na ekranu; slike se prave van ekrana (SubViewport, prozor van ekrana kao u P10 builda 21).
- Godot samo kroz `scripts/godot-*.ps1` ili headless; emulator i Gradle nikad istovremeno.
- AAB samo kroz `scripts/release-check.ps1`, i tek kad vlasnik odobri novi izgled HUD-a.
- Commit samo svojih fajlova, eksplicitne putanje. Commit poruka na engleskom.

## Koraci

| Korak | Pod-plan | Sadržaj (broj izmjene) | Testovi | Status |
|---|---|---|---|---|
| P0 | ovaj plan | Plan, scope, backlog | — | ✅ 2026-12-22 |
| P1 | `build-22/P01-hud-smjerovi.md` | **14** Run HUD: 3 smjera kao slike (header + rail, više omjera, početak / sredina / kraj, low, Endless) → vlasnik bira | capture van ekrana | ✅ 2026-12-22: smjerovi A / B / C / D na slikama (`build-22/P01-slike/`), preporuka D; vlasnik izabrao **D** (traka napretka doraditi → P8) |
| P2 | `build-22/P02-shop-camp.md` | **1** Shop iz menija na Looks · **5** Camp: rezerva GORE, višak DOLE, izbor uvijek iz viška · **6** „Sell all“ + ikona coina (i modal) · **7** Seeds tekst bez „sell only when the bag is full“ | shop_open, iap_off, meta_hub_flow, camp_sell_sections, camp_* , guide | ✅ 2026-12-22 |
| P3 | `build-22/P03-swipe-tap.md` | **3** druga traka u istom potezu traži duži potez · **4** tap lijeva / desna polovina = jedna traka (prekidač u Settings) | run_lane_swipe (pravi touch) §11–§12, settings | ✅ 2026-12-22 · **P3b** dorada: `CHAIN_PX` 200 (prije b21 P9, 1,3 cm) → 120 (P3, 0,8 cm) → **160 px (≈ 1,0 cm)**; lijeva → desna 210 px ≈ 1,4 cm |
| P4 | `build-22/P04-pauza-zvuk.md` | **2** dugme za zvuk u pauzi → panel s istim kontrolama kao Settings → Sound | novi pause_sound smoke (pravi touch, back) | ✅ 2026-12-22 |
| P5 | `build-22/P05-pickupi-revive.md` | **13** pickup u trenutku skupljanja uvijek preko cijelog Pipa · **15** Revive čisti samo donju polovicu, gornja ostaje | run_pickups, run_revive_resume, novi fair-ness test | ✅ 2026-12-22 |
| P6 | `build-22/P06-journal.md` | **8** Journal bez skrola do novog cvijeta · **16** ★3 claim tapom na sliku cvijeta | collection_journal, journal_new_snapshot, novi journal_claim (pravi touch) | ✅ 2026-12-22 — lista od vrha; ★3 = 30 / 60 / 120 coina tapom na kristal; efekat je shader (+0,7 ms za 6 redova) |
| P7 | `build-22/P07-home-tacke.md` | **10** poruka zaključanog Endlessa iznad Pipa · **11** tačka na Basketu · **12** sve tačke iste + tabela · **9** Stats (odluka, bez koda) | novi dots smoke, basket, field_pip_walk | ✅ 2026-12-22: `NotifyDot` na 10 mjesta (tabela u pod-planu), Basket `basket_seen`, poruke polja z 40 (Pip ≤ 32); FPS u šumu; 43 smokea + GUT OK |
| P8 | `build-22/P08-hud.md` | **14** implementacija smjera koji vlasnik izabere | run_hud_v2, run_redesign, perf, novi run_progress_stones | Vlasnik izabrao D (naljepnice); traka: Pip cijelim tijelom skače po kamenovima. Ciklus 1 odobren kao smjer. **Ciklus 2** (puni upgrade) gotov 2026-12-22: topli kamenovi s oznakama, tamni pojas, Pip 1,5× s obrubom, cvijet kroz 6 faza, skok / treptaj / uši / finale, sve iz atlasa (≤ +0,15 ms naspram stare trake); slike `sheet_c2_*` u `build-22/P08-slike/`; **vlasnik odobrio 2026-12-23** („Odobravam“) |
| P9 | `build-22/P09-release.md` | GUT, cijeli smoke-all (čist save), screen-matrix, FPS, `release-check.ps1` → code **22** / **1.0.3**, uputa za upload | release-check | Priprema ✅ 2026-12-22: verzija 22 / 1.0.3, GUT, smoke-all (2 pala popravljena), slike van ekrana, FPS tabela, `upload-build-22.md`; HUD odobren 2026-12-23; prvi `release-check` prekinut sleepom laptopa (08:34), drugi zaustavljen jer boost ulazi u build 22 → **`release-check` ponovo na spojenom masteru (P10)** |
| P10 | `build-22/boost-auto-merge.md`, `build-22/boost-auto-merge-bugovi.md` | **Novi boost Auto Merge** (vlasnik 2026-12-22, posebna sesija): 4. staza boostova, svakih 8 / 6 / 4 / 2 s spoji nasumičan par istih sjemenki u Areni; cijena kao ostale staze. Bug-hunt (posebna sesija): 5 grešaka ispravljeno (AM-01…AM-05) | arena_auto_merge, _touch, _bughunt (22), _hub (8), GUT test_auto_merge + test_auto_merge_bughunt | ✅ spojeno u master 2026-12-23 (vlasnik: „ide odmah u sljedeći build“); GUT 213/213 na čistom saveu |
| P11 | `build-22/P11-journal-tutorial-sezone.md` | **Vlasnik 2026-12-23 (proba na laptopu, prije uploada):** **A** ★3 claim u Journalu: zvuk i rasipanje coina kao berba na Homeu (bio je nijem, #100) · **B** vodič: tap na ono na šta reflektor pokazuje završi korak (bez Next / Got it na koracima s jednim ciljem; područja primaju tap; odlazak sa stranice skloni lekciju i nastavi je kasnije, #101) · **C** plijen po sezoni: Camp, Arena, header, tačke, Sell all, Trade i dnevni poklon vide samo aktivnu sezonu (bez migracije) | journal_claim (§5, §7), guide_tap_through, novi guide_touch (pravi touch), novi season_inventory, GUT test_season_inventory (10) | ✅ kod + testovi 2026-12-23; čeka probu vlasnika, pa novi `release-check` |
| P12 | `build-22/P12-automerge-tekst-tacke.md` | **Vlasnik 2026-12-23 (druga proba na laptopu):** **1** Auto Merge: let koji je krenuo se uvijek završi spojem; ni prst, ni ručni spoj iste grupe, ni Nibbs, ni pauza, ni skrivena stranica, ni Camp ga ne prekidaju; sjemenka u letu se ne može uhvatiti (#102) · **2** odsječeni repovi slova (g, j, p, q, y), popravljeno opšte (#103) · **3** lekcija Basketa tek kad picker ima sjeme · **4** tab Home u donjem meniju ima tačku dok na Homeu nešto čeka (Basket, Boosts, Gift, berba aktivne sezone, Level Path, Looks); Journal brojač svjetluca kao tačka | arena_auto_merge (4 smokea prepisana, novi § 5 brza igra), novi home_tab_news, novi text_clip_audit, notify_dots, GUT test_auto_merge_flight (5) + test_guide_basket_gate (4) + test_home_news (6) | ✅ kod + testovi 2026-12-23; čeka probu vlasnika, pa novi `release-check` |
| P13 | `build-22/P13-pip-automerge-reflektor.md` | **Vlasnik 2026-12-24 (proba na laptopu):** **A** Pip na traci napretka u runu i u Garderobi je novi rig u opremljenom skinu (i Sir Pip); stari jednodijelni crtež, `PipAssets`, `PipDraw` i mrtav kod obrisani (#105) · **B** Auto Merge nikad ne uzme sjemenku iz ruke: par nišani 0,25 s, uhvaćen par se odbaci i bira se drugi, upravo puštena je 0,6 s igračeva; P12 pravilo (let se završi) ostaje (#104; usput #106) · **C** reflektor vodiča u svim lekcijama zaobljen: izrez, sjaj i obrub istog radijusa, krug / pilula za okrugle ciljeve | svg_source, run_progress_stones (rig na traci), arena_auto_merge (4 smokea, touch § 6 pravi prst), guide (3), GUT test_auto_merge_hand (6) + test_guide_spotlight (6); iz paketa svg_source / touch_scroll / shop_open / stones / premium_pip; FPS trake A/B isto kao staro | ✅ kod + testovi 2026-12-24; čeka probu vlasnika, pa novi `release-check` |
| P14 | (ovaj plan, red P14) | **Vlasnik 2026-12-24 (proba P13 na laptopu):** oblačić „Blooms after … cleared level“ s Home polja više ne prelazi na sljedeću stranicu: `NeedCoinsBubble` se gasi kad hub pauzira njegovu stranicu (važi i za oblačić na kartici sezone u Campu) (#107) | GUT test_need_bubble_page_leave (4), field_harvest_smoke (tap → Camp → skriven) | ✅ kod + testovi 2026-12-24; čeka probu vlasnika, pa novi `release-check` |
| P15 | `build-22/P15-azuriranje.md` | **Vlasnik 2026-12-24:** ažuriranje s Playa (Google In-App Updates). Naš Android plugin `PlayAppUpdate` (`android-plugins/play_app_update`, `app-update:2.1.0`) + autoload `AppUpdate`: kad Play ima noviju verziju, na hubu se igra sačuva i otvori Googleov ekran (immediate); prva 3 dana smije se zatvoriti, od 3. dana drži ga naš ekran „Update needed"; bez interneta / Playa / sideload / greška → igra radi normalno; tok u toku se nastavlja; analitika `update_*`; kapija traži plugin u AAB-u | GUT test_app_update (24), app_update_smoke (4 omjera, pravi dodir), text_clip_audit, APK export + emulator (sideload) | ✅ kod + testovi 2026-12-24; novi `release-check` |

**Redoslijed:** P1 ide prvi jer vlasnik bira smjer HUD-a. Dok on gleda slike, rade se P2–P7. P8 tek poslije izbora, P9 zadnji. P10 (boost) je rađen u posebnim sesijama i spojen prije P9 `release-check`.

## Odluke (glavne; detalji u pod-planovima)

| # | Izmjena | Odluka | Zašto |
|---|---|---|---|
| 1 | Shop | Ulaz iz huba (donji meni, swipe) otvara **Looks**. Ulaz iz Ormara („More in Shop“) i dalje Looks sa slotom. Drugih ulaza nema (boost bez resursa vodi u Camp, ne u Shop). | Vlasnikov zahtjev; ostali ulazi zadržavaju svoje ponašanje. |
| 3 | Swipe | `CHAIN_PX` 70 → 120 (≈ 0,8 cm) → **160** (P3b, ≈ 1,0 cm; vlasnik: između 120 i 200 prije b21 P9). Druga traka u istom potezu se ne okida sama kad Pip sleti: prst se poslije slijetanja mora još pomaknuti prema istoj strani (najmanje 16 px). Prva traka (50 px, odmah u potezu) se ne mijenja. | Vlasnik: „kad drži prst, swipe je prejak“. Duži potez je njegov zahtjev. Uslov „prst se još miče“ gasi i slučaj iz builda 21 (brz potez od 3 cm uz zadržan prst dao dvije trake), koji se samom dužinom ne može riješiti. |
| 4 | Tap kontrola | **Prekidač u Settings → Gameplay „Tap to move“, po defaultu isključen.** Uključen: tap u lijevu ili desnu polovinu = jedna traka. Tap = pušten prst, pomak < 24 px, kraće od 0,3 s. Ne okida se na dugmetu za pauzu, dok vodič radi, u pauzi i u odbrojavanju. | Bije se sa swipeom: kratak potez < 50 px je sada „ništa“, a kao tap bi pomaknuo Pipa, možda i na suprotnu stranu. Bije se i s dugmetom za pauzu (Player dobija svaki dodir). Postojeći igrači nikad nisu tapkali po ekranu, pa uključen tap ne smije iznenaditi nikoga ko ga nije sam uključio. |
| 5 | Camp | Redoslijed: Not recommended to sell (gore) → Recommended to sell (dolje, sa Sell all). Izbor: prvo višak; kad se vrsta potroši → sljedeći čip **viška**; tek kad viška nema → prvi čip rezerve (gore). | Vlasnikov zahtjev. |
| 9 | Stats (5 tapova na verziju) | **Ostaje skriveno u buildu 22, bez izmjene.** Briše se (ili ostaje samo „Copy ads info“) kad prave reklame budu potvrđene u produkciji → [[plan-build-22]]. | Igraču ne treba, slučajno se ne otvori (5 tapova za 3 s), a nama treba za dijagnostiku reklama. |
| 12 | Tačke | Jedna tačka za cijelu igru: crvena `#E8504A`, Ø 36 px, rub 4 px tinte `#2D3436`, gore desno s prepustom 10 px, „diše“ (1 → 1,12 svakih 1,6 s) u shaderu; svjetlucanje preko elementa kao na tabu Flowers. Reduce motion: tačka mirna, bez svjetlucanja. Brojač Journala ostaje brojač, ali iste boje. | Vlasnik: „sve iste (veličina, boja, shimmer, Reduce motion)“. Crvena je već tačka „novo“ iz builda 21. |
| 13 | Pip i pickupi | Pickup se u trenutku skupljanja crta **preko cijelog Pipa** (coin, sjeme, cvijet). Na stazi (prije dodira) ostaje ispod Pipa. | Skupljanje je nagrada: igrač treba da je vidi, a ne da mu je glava Pipa pokrije. Ispod tijela bi coin nestao iza Pipa. |
| 14 | Run HUD | Tri smjera kao slike, vlasnik bira (P1). Broj elemenata i funkcija ostaju; mijenja se izgled. FPS ≤ sadašnjeg + 0,3 ms. | Vlasnik: „baš se fokusiraj“; izbor smjera je njegov. |
| 15 | Revive | Pri sudaru se pamte prepreke i pickupi iz gornje polovice ekrana. Poslije Revive se vrate na isto mjesto, a donja polovica je prazna. Granica je niža od polovice ako bi brzina pri padu dovela predmet do Pipa za < 1 s (uz ramp 40 % → 100 % za 2,5 s). | Vlasnikov zahtjev uz uslov da ništa ne udari zeca prije nego stigne reagovati. |
| 16 | ★3 claim | Kad cvijet prvi put dođe do ★3 u Albumu, ćelija u Journalu postaje „pokupi me“ (sjaj, iskrice, titranje). Tap na sliku = jednokratna nagrada **30 / 60 / 120 coina** po rijetkosti (6× prodajna vrijednost kristala). Postojeći ★3 cvjetovi u starim saveovima su odmah spremni za claim. Brojač Journala broji i spremne claimove. Reduce motion: mirna zlatna ivica i oznaka „Tap!“. | „Claima se tapom“ traži nagradu, a danas je nema. Iznos je reda dnevnog sanduka (75), pa ne ruši ekonomiju. Pillar 2 OK, bez reklame. |

## Save

- Novo: `journal_t3_claimed` (vrste kojima je ★3 nagrada pokupljena), `basket_seen` (sjeme viđeno u Basketu, za tačku), ~~`revive_world`~~ (P5: samo u memoriji, kao `resume_pending` — Revive ide odmah poslije pada), postavka `tap_to_move` u `settings.cfg`.
- `SAVE_VERSION` se ne mijenja. Svi ključevi su opcioni, a stari save radi bez njih.

## Šta treba od vlasnika

| Kada | Šta |
|---|---|
| P1 | Izbor smjera HUD-a (slike) |
| P8 | Odobrenje izgleda HUD-a (kontakt-list kao za P10) |
| P9 | Upload, proba na telefonu (lista u uputi) |
| P11 | Proba na laptopu (sjeme za jednu sezonu, otvoriti tu sezonu na Homeu), pa OK za novi `release-check` |
| P12 | Proba na laptopu (Arena nivo 4 brzo spajanje; Camp Flowers; tačka na tabu Home), pa OK za novi `release-check` |
| P13 | Proba na laptopu (traka u runu u svakom skinu i Sir Pip; Garderoba; Arena nivo 4: uhvati sjemenku s mint prstenom; Reset tutorial: zaobljen reflektor), pa OK za novi `release-check` |
| P14 | Proba na laptopu (tap na ubran cvijet na polju, pa odmah drugi tab: oblačić nestane), pa OK za novi `release-check` |
| P15 | Na buildu 22: igra se otvara normalno, bez poruke (s internetom i bez). Pravi prompt tek kad build 23 bude na internom testu ([[P15-azuriranje]] § Kako vlasnik testira) |

## Povezano

- [[plan-build-21]] · [[plan-build-22]] (backlog) · [[play-uploads]] · [[scope-i-granice]] · [[CHECKPOINT]]
- [[_index|← Produkcija]]
