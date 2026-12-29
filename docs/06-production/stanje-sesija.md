---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, sesije, grane, build-23, build-24, build-25]
povezano:
  - CHECKPOINT
  - play-uploads
  - scope-i-granice
ai_sažetak: "Gdje je stao rad svih paralelnih sesija (25. 12. 2026): grane na GitHubu, šta je gotovo i testirano, šta je nedovršeno i kako se nastavlja. Prije nastavka builda 23/24/25 čitaj ovo."
---

# Stanje paralelnih sesija (25. 12. 2026)

> Roditelj: [[06-production/_index|06-production]] · Operativni hub: [[06-production/CHECKPOINT|CHECKPOINT]]

**Novo 28. 12. 2026:** sve se spaja u jedan sljedeći build, vidi § 8.

**Ukratko.** Build 22 je na `master` (RELEASE OK, čeka upload). Build 23 je spojen na grani `claude/build23-integration`. Build 24 se spajao na `claude/build24-integration` kad je rad zaustavljen. Dizajn builda 25, 9. sezona, pregled koda builda 24, plan zvuka i Play Games dostignuća su gotovi na `cloud/*` granama. Ništa od toga nije u masteru.

**Sve grane su na GitHubu** (`origin`), jer je vlasnik odobrio push grana sesija da se rad ne izgubi. Nedovršen rad je commitan kao `WIP` na grani svoje sesije. Uz svaku granu je status fajl `docs/06-production/wip/<grana>.md` (šta je gotovo, šta je netestirano, koraci za nastavak).

**Sesije su sačuvane** (nisu arhivirane). Svaka se može nastaviti porukom u istoj sesiji; ima cijeli kontekst svog posla.

## 1. Kako nastaviti

1. Pročitaj ovaj fajl i status fajl grane (`git show <grana>:docs/06-production/wip/<ime>.md`).
2. Nastavi u istoj sesiji (link u tabeli) ili u novoj, iz te grane.
3. Redoslijed spajanja: build 23 → master (uz vlasnikovu riječ, version bump, `release-check.ps1`), pa build 24 integracija na build 23, pa build 25.
4. Pravila paralelnog rada: jedan Godot proces po sesiji, pokreni ga tek kad je ≥ 1 GB RAM-a slobodno, puni smoke-all samo na integracionoj grani.

## 2. Build 23 (spojen, čeka merge u master)

| Grana | Šta | Stanje |
|---|---|---|
| `claude/build23-integration` | Spoj 8 grana builda 23 | Gotovo. GUT 418/418, smoke-all 146/151 (5 palih prošlo na ponovljeni test). Izvještaj `docs/06-production/build-23/integracija.md`. Preview pck pravljen iz `37c6ab9`. |
| `claude/daily-goals-7795df` | G1 Daily Goals | Gotovo, spojeno |
| `claude/daily-streak-b30d57` | G2–G4 niz dana, poklon za povratak, Pipov poklon | Gotovo, spojeno |
| `claude/ember-fen-trophy-34fbdf` | E1 Ember Fen, D3 vijenac livade | Gotovo, spojeno |
| `claude/in-app-review-tech-1e71f2` | K1 ocjena u igri, zaštita savea | Gotovo, spojeno |
| `claude/analytics-v2-a41dcb` | Analitika v2 | Gotovo, spojeno |
| `claude/small-polish-0d1dcf` | B9, F4, C3, B15 | Gotovo, spojeno |
| `claude/featuring-store-ad4e4d` | Featuring prijava, listing, release notes (bez koda) | Gotovo, spojeno |
| `claude/design-next-wave-f58516` | Dizajn builda 24, 58 odluka za vlasnika | Gotovo. `docs/06-production/build-23/dizajn-sljedeci-talas.md`, `odluke-za-vlasnika.md` |

**Popravke i testovi za build 23 (nedovršeno):**

| Grana | Sesija | Šta je urađeno | Šta ostaje |
|---|---|---|---|
| `claude/b23-review-fixes` | Dizajn sljedećeg talasa (`local_3726bcb1-cc8f-4c70-8dce-f963a07aea9a`) | `3d428b0`. Pregled koda builda 23 gotov (`docs/06-production/build-23/pregled-koda.md`). 5 grešaka popravljeno, svaka s testom (#130–#134): stari sanduk iz builda 22 = dan 1 niza; Gift poslije ponoći; Back dok je otvoren prozor zadataka; „Welcome back!“ preko prozora poklona; nevidljiv vijenac. GUT 421/421, 8 smokeova | Spojiti u integraciju, pun smoke-all. Vlasnik: In-App Review čeka 60 dana i kad Play ne pokaže karticu; provjeriti Back na Homeu na telefonu |
| `claude/b23-test-hardening` | Ocjena u igri (`local_0aa964b5-2a77-4b4c-93c0-f11f8168edee`) | `ba86eb2` (WIP). 45 smokeova čeka stanje umjesto fiksnog vremena; 13 pokrenuto i prolazi (3 i sa `-FrameDelayMs 80`). Alati u `docs/06-production/wip/b23-test-hardening/` | 32 smokea nikad pokrenuta (9 run, 14 home/polje, 9 arena/kamp). Prvo `run_pickups`, `run_revive_resume`, `audio`, `levels_endless`, `tutorial_flow`, `home_layout`, `arena_session_end`. Pa svih 45 sa `-FrameDelayMs 80`, ključne 3× zaredom, A/B, GUT |

## 3. Build 24 (u izradi)

| Grana | Sesija | Šta je gotovo i testirano | Šta je nedovršeno |
|---|---|---|---|
| `claude/build24-integration` | Daily Goals (`local_7fcfa14b-c4c0-4502-b0e7-1b0db7499b6c`) | `a483b75` (WIP). Svih 6 b24 grana spojeno, katalog #118–#127, analitika `gb`, `weekly_bloom`, `look_buy`, `e_week`. GUT 555/555. Popravljen sudar: slogan sezone preko vijenca „Claim 300“ (vijenac sad ispod). Home na 3 omjera bez preklapanja. Ekonomija 23+24: Amber casual 61 → 45 dana, average 44,6 → 34,6 | Pun smoke-all `-CleanSave -Workers 1` (164 smokea, ~1,5–2 h), `journal_detail_smoke` poslije izmjene slogana, pale ponovo, A/B na build 23, dopuniti `build-24/integracija.md` (nacrt) |
| `claude/b24-run` | Male dorade (`local_040d7539-b5fa-41d8-947d-c4a74644bd7e`) | `3b69cb5` (WIP). #14 korpa na Pipovim leđima: gotovo, 5 smokeova + GUT 342/342, FPS u šumu. #17 let cvijeta: 7 GUT testova prolazi | #17: `upgrade_sheet_v2_smoke` nije pokrenut, `main_menu.gd` nije kompajliran, fali bench i slike. #18 Endless Calm/Brisk: nije počet, plan sa mjestima u kodu je u status fajlu |
| `claude/b24-arena-c9892b` | Arena (`local_800a3a1f-bba2-4a3a-a20e-c0b579fb81b0`) | `b2445df` (WIP). #20 sjemenke se nagnu prema podignutoj: kod u igri, GUT 308/308, smoke pravim dodirom, slike | #20 FPS nije potvrđen (prvo +1,83 ms, optimizovano +0,59 / medijan +0,25 ms, uslov +0,3 ms, mjereno pod opterećenjem) — ne ide u master dok mjerenje na mirnoj mašini ne prođe. #19 mod za ljevake: dva patcha u `docs/06-production/wip/b24-arena/k11/` (`git apply --check` prolazi), nije primijenjen |
| `claude/b24-journal-season-a60a0c` | Journal i sezona (`local_7ce6706b-820a-4dde-912f-74a5a6126648`) | `3b0d348`: #15 Pip drži najbolji plijen, 11 smokeova, GUT 20/20, FPS p95 isti (14,48 ms) | `f21b450` (WIP): #16 motivi plaćenih tema — patch za 5 fajlova i 5 skripti u `docs/06-production/wip/b24-journal/`, netestirano. Prvo probno spojiti #15 sa G4 granom `claude/daily-streak-b30d57`; ideja za sjeme y −42 → −52, okvir 60 → 64 |
| `claude/b24-cosmetics-3` | Ember Fen (`local_19213df6-77cf-4c47-97df-a8c4b5c1665d`) | `d1ff52e`. Paket 3, slot Trail: 6 ukrasa staze za 14 500 C (Flower Arches 1500, Paper Lanterns 2000, Little Windmills 2000, Mushroom Rings 2500, Bunting Flags 2500, Crystal Posts 4000), Shop/Ormar/run/pregled. GUT 309/309, 16 smokeova, FPS u budžetu (vjetrenjača +0,22 ms) | Slike (`cosmetics_3_capture`), `.uid` za tu skriptu, ponovno mjerenje memorije huba na mirnoj mašini, spajanje poslije paketa 2 |
| `claude/b24-rewarded` | Analitika v2 (`local_b7aa900e-663f-4d5f-93f5-dd84f40abf25`) | `540eec1` (kod i testovi) + `5be36bb` (status i model). J2 „Free coins“ i „×2 coins“, isključeno po defaultu (`game/data/ads/rewarded_spots.json`). GUT 326/326, `test_ad_placements` 16/16, `rewarded_spots_smoke`, 13 srodnih smokeova | Spajanje s drugim b24 granama, emulator, `release-check`. Uključiti tek poslije ≥ 7 dana i 300 zahtjeva. Preporuka: Free coins 2 × 40 i ×2 samo na sanducima 5–15 (spec kako je napisan ubrzava besplatne sezone 24–28 %). `level_path_smoke` pada i na osnovnom kodu |
| `claude/b24-cosmetics` | — | H3 paket 2: 10 izgleda, 23 100 C | Gotovo (spojeno u integraciju) |
| `claude/b24-level-difficulty` | — | Blaža kriva L15–25 + Second wind iza prekidača (isključeno) | Gotovo; uključiti tek po podacima analitike |
| `claude/notifications` | — | G5 MeadowNotify plugin, GUT 323/323, APK provjeren | Gotovo; čeka odluku vlasnika |
| `claude/package-perf` | Niz dana (`local_69b03b92-e3f6-48c3-8f8e-60a4e6c1604d`) | `6828eb6` (WIP). Izmjereno: AAB 72,8 MB (Godot biblioteke za 2 ABI-ja 68 %), skidanje ~45 MB, instalacija ~108 MB; memorija tekstura Home 93 MB, run 104, Arena 107. Glavni sumnjivac: glyph keš fonta Nunito (321 tekstura) | Ništa nije primijenjeno. Uštede: S1 −0,11 MB, S2 −0,46 MB, S3 stari splash. Za odluku vlasnika: samo arm64 (−25,5 MB), template bez 3D (−7…−10 MB), R8 (−2,5…−3,5 MB). Vremena ponoviti na mirnoj mašini |
| `claude/store-media` | Featuring i store (`local_d0de3684-84ef-4099-b19b-17fa24c89f47`) | `23e467c`. K3: 8 screenshotova 1080×1920 + završni kadar, HTML izvori, sirovi kadrovi; video 28,2 s (16,3 MB) i 13,8 s (8,4 MB) commitani | Niko nije pogledao video do kraja; provjeriti natpis „nothing to buy“ (igra ima plaćene sezone). Upload tek kad je build 23 u produkciji. Sirovi AVI (572 MB) samo lokalno u worktreeju |

**Greške builda 24 koje treba popraviti prije merga** (pregled iz oblaka, `cloud/b24-review`): slogan sezone preko vijenca (popravljeno na integraciji, necommitano u trenutku pregleda), tap na zalijepljeno zaglavlje Journala otvori skriveni red, sjemenka sedmice se mijenja usred sedmice kod novih igrača, izlaz iz runa se broji kao pad (kvari podatke za BAL-01). Još 10 malih.

## 4. Build 25 i dalje (dizajn, sesije u oblaku)

| Grana | Šta |
|---|---|
| `cloud/design-b25` | `docs/06-production/build-25/dizajn-build-25.md`: top 10 (Bloom festival 18. 3.–7. 4. 2027, kartica za dijeljenje, brojači za dostignuća, korpa s 3 pregrade, kozmetika 3, pravi zvuk, formacije prepreka, Pip drži plijen, motivi tema, Pipov sedmični dnevnik), 15 pitanja, sim `b25_sim_report.py` |
| `cloud/season-9` | `docs/06-production/build-25/sezona-9.md`: preporuka Rainpetal Hollow kao 5. besplatna sezona (8500 C + 55 Amber Magnolia), build 26 |
| `cloud/b24-review` | `docs/06-production/build-24/pregled-koda-oblak.md` |
| `cloud/zvuk-plan` | `docs/04-experience/plan-zvuka.md`: 84 sintetizovana zvuka, 17 prvih za zamjenu (CC0), ambijent po sezoni, +2,3 MB |
| `cloud/g7-dostignuca` | `docs/06-production/build-25/play-games-dostignuca.md`: 22 dostignuća, CSV, plugin `MeadowGames` |
| `claude/liveops-research-762262` | `docs/06-production/build-25/istrazivanje-eventi-liveops.md`: Play promotivni sadržaj, eventi bez FOMO-a, kalendar 2027 |
| `claude/design-b25-01be43` | Lokalne izmjene sima (`scripts/analytics/b24_economy_sim.py`: festival, korpa, vrijeme u runu, Bramble) i nova `scripts/analytics/b25_sim_report.py` — **necommitano**, sesija (`local_8511806a-dbb8-4287-a281-948010013875`) čeka vlasnikovu potvrdu za WIP bilješku, commit i push. Uporedi sa `cloud/design-b25` |
| `claude/season-9-design-145f2b` | `df86090`. Simulacija 9. sezone (`docs/06-production/wip/season-9-sim.md`, `scripts/analytics/season9_sim.py`): besplatna → otključa 60/47/27 dana (casual/average/skilled), kao tema 10 000 C → 128/98/55. Besplatna sezona odgađa sve 4 teme 9–16 dana. Dopune za `cloud/season-9`: smokeovi sa listama sezona, `surfaces` u kitu, rezervna tema Kitewind Heights |

## 5. Odluke koje čekaju vlasnika

- Upload builda 22 (AAB SHA `BF6078A1…`), pa red u [[play-uploads]].
- Merge builda 23 u master, verzija (preporuka 1.1), A1 politika privatnosti prije uploada builda 23. Sve u `odluke-za-vlasnika.md` (58 odluka).
- 9. sezona: besplatna ili tema (preporuka besplatna).
- Top 10 builda 25 i festival.

## 6. UI redizajn (počeo 25. 12. 2026)

Shop i Journal, mockupi za odobrenje. Golden Album se radi zadnji. Rezultati: `design/ui-redesign/` i `docs/04-experience/ui-redesign/`. Grane su pushane na GitHub 27. 12. 2026.

| Grana | Sesija | Stanje 26. 12. |
|---|---|---|
| `claude/ui-capture-b98683` | ui-capture (`local_4582b64c-ac52-46c9-b4f1-72d655337883`) | Gotovo: 138 snimaka (Shop 57, Journal 46, ostalo 35), `inventar-shop-journal.md`, `vizuelni-snimak-stila.md` (`f658c73`); ponovo ih pravi `scripts/ui-redesign-capture.ps1`. Art tačke 5–7 (`49bb679`): boosteri (Merge Hint polje, ruka, Muncher jede, Loot Burst), čestice i ukrasi kartica, Journal papir/okviri sa `frames.json`; spisak u `design/ui-redesign/art/README-5-7.md` |
| `claude/ui-kit-f5144a` | ui-kit (`local_4ce9790b-a401-445e-a381-8dcde175a448`) | Gotovo: kit v1 (`73715d1`) — tokeni, telefon 20:9 i 16:9, pravi Pip/Muncher rig, cvijeće, komponente, 10 preseta čestica, `demo.html`, `gallery.html`, Edge render u PNG/MP4/GIF; `docs/04-experience/ui-redesign/vizuelni-jezik.md`. Poslije spajanja: red u `ui-redesign/_index.md` i `python design/ui-redesign/kit/gallery.py` |
| `claude/ui-art-0421fe` | ui-art (`local_196064fb-4d7e-42da-aa4b-6279e391c810`) | Gotovo (`8d7027e`): kartice 8 sezona sa slojevima i motivima, `palettes.json`, bine za 9 skinova, pozadine za 48 cvjetova × 3 tiera, Meadow tint staza (6 izgleda + staze 8 sezona). Nije probano u Godotu (validator: bez rastera, filtera, teksta) |
| `claude/mock-shop-seasons-d6f2bf` | mock-seasons (`local_9e05ca6c-4bd2-487d-92eb-4c9a54f24973`) | Gotovo (`6344dd1`): 37 PNG (30 na 20:9, 7 na 1080×1920), 2 videa (demo, tura kroz listu), prototip i spec. 5 pitanja u `shop-seasons.md` |
| `claude/mock-shop-looks-5266e5` | mock-looks (`local_b662590c-bfd1-4819-8e21-f5c627508b03`) | Gotovo, v2 (`4e9c9b9`; v1 `4ca95b2`): 65 PNG, 2 videa; pop-upi sa snimkom runa u pejzažu sezone, Pip 1.8× veći, svaka kartica u svojoj sezoni. 11 pitanja u `shop-looks.md` |
| `claude/mock-shop-boosters-cf6204` | mock-boosters (`local_60477599-475b-4f3c-b4a6-c6abbf71bb16`) | Gotovo (`8e0aaf3`): 45 PNG (40 + 5 na 1080×1920), 3 videa (Merge Hint, Auto Merge, Loot Burst + Support), plan po fajlovima u `spec.md` § 6. 5 pitanja u `shop-boosters.md` |
| `claude/mock-journal-b1da3d` | mock-journal (`local_98b52e53-1ca5-4e12-a1e7-af2d8bac3f7c`) | Gotovo (`368f337`): 53 stanja × 20:9 i 16:9 (106 PNG), 3 videa, `opis.json`; prvi prijedlog Golden Album okvira (`27_frame_golden_temp`). 4 pitanja u `journal.md` |

Pregled svih mockupa za vlasnika: `design/ui-redesign/_pregled/` (lokalno, ne commita se) i privatna galerija na claude.ai, ažurirana 26. 12. 2026.

## 7. Zvuk, animacije i FPS redizajna (počelo 27. 12. 2026)

Vlasnikov zahtjev: uskladiti zvuk i animacije novih dizajna s ostatkom igre (igra je uzor) i optimizovati FPS i ostalo. Vlasnik je prije toga dobio pregled builda 24 (paket `%TEMP%\mm_preview_b24\merge_meadow_b24.pck`, probni save, pravi save netaknut).

| Sesija | Grana | Zadatak |
|---|---|---|
| ui-kit (`local_4ce9790b-a401-445e-a381-8dcde175a448`) | `claude/ui-kit-f5144a` | Referenca pokreta i zvuka iz koda igre, `kit/motion.js`, `kit/audio.js`, video sa zvukom, `docs/04-experience/ui-redesign/pokret-i-zvuk.md` |
| mock-seasons / mock-looks / mock-boosters / mock-journal | svoje mock grane | Faza 1: inventar animacija, mapa zvukova, FPS prototipa (CPU 4×/6×) i optimizacija. Faza 2 (kad je kit gotov): usklađivanje s tokenima igre, zvuk u videima |
| redesign-godot-perf (`local_6983ce43-bbb7-4f66-a381-29916fc4f774`) | `claude/redesign-godot-perf-15636b` | Bench najtežih efekata redizajna u Godotu, `docs/04-experience/ui-redesign/fps-budzet-godot.md` |
| game-fps-opt (`local_75a43913-bef1-4e0e-bb06-35590040be24`) | `claude/game-fps-opt-b656cb` | Vrijeme frejma cijele igre (build 24), `docs/05-technical/fps-optimizacija-b24.md` |
| opt-mem-start (`local_3a073977-7f1e-416a-b64b-2385e4ceaab0`) | `claude/opt-mem-start-pkg-33cc01` | Memorija (glyph keš Nunito), start, paket (S1–S3), `docs/05-technical/optimizacija-memorija-start-paket.md` |
| redesign-sfx (`local_bbbdfb24-b4e3-4acd-867b-b7ce1c93cb2f`) | `claude/redesign-sfx-dc426e` | Novi sintetizovani zvukovi za nove interakcije, `docs/04-experience/ui-redesign/novi-zvukovi.md` |

Nove grane su iz `claude/build24-integration` (`a483b75`). Ništa nije u masteru.

Dodatne sesije (krug 2): `reduce-motion-gaps` (`local_5052d1d3-e865-4d9a-a90f-c7cdd79626dc`, grana `claude/reduce-motion-gaps-4ee6ea`) za rupe u Reduce motionu, i grana `claude/opt-mem-decisions` (D4 „mali RAM” način) iz sesije opt-mem-start.

### Stanje 28. 12. 2026 (poslije 4. kruga)

| Grana | Zadnji commit | Šta je urađeno |
|---|---|---|
| `claude/ui-kit-f5144a` | `54677d6` | Kit svira zvukove iz kataloga igre (`bloom_step`, `look_try` = `wear` punom jačinom, ambijent samo uz `?amb=1`). Jedan spisak pitanja za vlasnika: `docs/04-experience/ui-redesign/pitanja-zvuk-pokret-fps.md` (34 pitanja sa Z3–Z6 iz audita zvuka, top 5, 16 odluka po pravilu) |
| `claude/redesign-sfx-dc426e` | `e8eefa8` | Novi zvukovi `journal_page`, `journal_season`, `collect_all`, `bloom_step`, ambijent `amb_shop_seasons`; popravljen `audio_smoke` (zavisio od savea); katalog #134 |
| `claude/audio-opt-b24` | `97c88de` | Audit zvuka cijele igre (`docs/05-technical/zvuk-audit-b24.md`): svih 60 efekata na cilju, zvuk je 5,7 MB od 72,8 MB AAB-a, nema uštede koja se ne čuje; nalazi za vlasnika Z3–Z6 (pun bazen prekida fanfaru, rafal coina preglasan). Zvuk i kod igre nisu mijenjani; katalog #155–#157 |
| `claude/mock-shop-seasons-d6f2bf` | `cf511cb` | Faza 2: inercija bez lijepljenja (`?snap=1` varijanta), bez praska, pop-up se otvara kao polje na Home; live test 40/40; 39 slika, 2 videa |
| `claude/mock-shop-looks-5266e5` | `3a47155` | Faza 2: 35 redova usklađeno, bez praska pri kupovini, ≤ 24 čestice; live test 25/25; 52 slike, 2 videa sa zvukom |
| `claude/mock-shop-boosters-cf6204` | `f21ca50` | Faza 2: pritisak 4 px, sheet 0,32 s / 0,28 s CUBIC kao u igri, bez iskri, Loot Burst kao danas; 45 slika, 3 videa sa zvukom |
| `claude/mock-journal-b1da3d` | `a21a024` | Faza 2: smoke 32 koraka (sa i bez Reduce motiona), 53 stanja, 3 videa sa zvukom, coini sviraju `reward_tick` kao u igri |
| `claude/redesign-godot-perf-15636b` | `16b7fc7` | Faza 2 ništa ne pogoršava (A/B, konačna tabela u `fps-budzet-godot.md`); zastoj ~50 ms pri prvom podizanju u Merge Hintu = prvo crtanje debele linije, pred-crtanje ga uklanja; zastoj poslije tapa je drajver (pravilo 18); kristal T3 = učitavanje teksture (igra ga već radi unaprijed). Samo bench i dokument |
| `claude/game-fps-opt-b656cb` | `0acc980` | Home polje 5,2 → 2,0 ms; prvo otvaranje polja 240 → ~110 ms; najgori frejm učitavanja Arene 79–173 → 55–69 ms; postepena gradnja staze i livade (API za redizajn); skriveni oblačić i Pip rigovi stoje (Home 0,36 → 0,27 ms). GUT 566/566. Katalog #145–#149, #190–#193 |
| `claude/opt-mem-start-pkg-33cc01` | `19cd5bb` | Hub 20 % brže, paket −0,57 MB, curenje atlas poslova (#141) −16 MB; dupli keš slova (#140) uklonjen: −29–32 MB na 720 i 1440 px, pikseli isti; predgrijavanje glifova na loot ekranu vraća gradnju huba na staro vrijeme. GUT 570/570. Katalog #142–#144, #195–#197 |
| `claude/opt-mem-decisions` | `57aacff` | D4: „mali RAM” način za telefone ≤ 3,2 GiB, teksture −37 MB; rebase na `19cd5bb`; GUT 577/577. Čeka odluku vlasnika (M1) |
| `claude/reduce-motion-gaps-4ee6ea` | `ed12661` | 15 rupa u Reduce motionu popravljeno; GUT test kapije Arene ne zavisi od savea (#151); Settings ne vrti i ne crta hub ispod sebe (main 1,7 → 0,3 ms, GPU 9,0 → 2,3 ms preko polja), skriveni StageHint stoji (#152, #153). GUT 555/555 |

Sve grane su pushane na GitHub 28. 12. 2026. Ništa nije u masteru. Galerija mockupa (artifact „Merge Meadow redizajn: Shop i Journal”) je ažurirana 28. 12. 2026: 474 fajla, 10 videa sa zvukom igre.

Odluke koje čekaju vlasnika su sve na jednom mjestu: `pitanja-zvuk-pokret-fps.md` na grani `claude/ui-kit-f5144a`. Top 5: F1 telefon za mjerenje, M1 „mali RAM” način (D4), M4 manji paket (V2 + V3), S2 zvuk kad sezona postane tvoja, F3 save Ormara u pozadini. Sve sesije su mjerile samo na laptopu; mjerenje na telefonu je otvoreno.

Slobodni brojevi kataloga: #154, #194 i od #198 dalje (provjeriti grepom po granama prije upotrebe; #160–#161 i #180–#181 su na granama builda 24).

### Stanje 28. 12. 2026 (poslije 6. kruga)

| Grana | Zadnji commit | Šta je urađeno |
|---|---|---|
| `claude/ui-kit-f5144a` | `258369c` | Kit v1.3: K2–K6 kao opcije (skrol prstom kao TouchScroller, povlačenje sheeta, položaj toasta, pritisak kartice 0,08 s, tab skalira samo natpis); `selftest.py` 38/38, A/B 92/92 identičnih kadrova. Spisak pitanja ima 40 pitanja i odgovore vlasnika |
| `claude/redesign-sfx-dc426e` | `0a903cf` | 6 MP3 fajlova za slušanje i `slusanje.md` (opcije Z1, Z2, S2, L1, J3, B1) |
| `claude/audio-z3-z4` | `cce8efa` | Z3 A (fanfara se ne prekida), Z4 C (svaki dodatni coin 2 dB tiši), `test_audio_voices.gd` |
| `claude/mock-shop-seasons-d6f2bf` | `c42613d` | `_konzistentnost.md`: 12 zajedničkih pravila, razlike po mockupu, K1–K7, O1–O7 |
| `claude/mock-shop-looks-5266e5` | `89b5f49` | Krug 6: L1–L10, O6 (‹ › svira samo `wear`), O7; živi test 29/29 i 25/25 (i uz RM) |
| `claude/mock-shop-boosters-cf6204` | `15e7cdb` | Krug 6: 6/6 razlika; B1 A (tih pregled), B3 B („Open on Home”); živi test 47/47 |
| `claude/mock-journal-b1da3d` | `9aff0d4` | Krug 6: 6/6 razlika; smoke 33/33 sa i bez RM |
| `claude/game-fps-opt-b656cb` | `4275809` | UiPip čuva izgrađene poglede (#200): `release_pip` 9,4 → 5,4 ms; slike Pipa 19/19 iste; popravke reviewa N-09 (#201) i N-10 (#202); GUT 579/579 |
| `claude/fps-f3-wardrobe-save` | `f3ec60e` | F3: Ormar snima izgled kad se zatvori, u pozadini |
| `claude/opt-mem-decisions` | `3d436c4` | D4 na 1440 px: teksture −37,4 do −37,8 MB u svakoj fazi; popravka N-04 u `run_bench.ps1` |
| `claude/reduce-motion-gaps-4ee6ea` | `0c1d8a0` | Ekran zvuka preko pauziranog runa pauzira run ispod (main 1,21 → 0,41 ms, GPU 5,04 → 1,56 ms, #211) |
| `claude/redesign-godot-perf-15636b` | `c57b1d2` | Preset „Android Phone Perf”, `-Preset PhonePerf`; N-03 (kapija čita kod samo iz tri Android preseta po imenu, `7decfed`); N-08 (perf APK nikad ne šalje analitiku; `phone-perf-run` odbija stari APK) |
| `claude/review-bug-sec-e13111` | `160495a` | Bug i security review faze 1: 11 nalaza (N-01–N-11), svaki dodijeljen; N-02 (kapija traži plugin `MeadowNotify`) i N-05 (zastavica kapije i lozinka keystorea ne ostaju u terminalu) |
| `claude/redesign-port-plan-cdd1d0` | `b46e297` | `docs/04-experience/ui-redesign/plan-ugradnje.md`: talas 0 (preduslovi), paketi U0a, U0b, U5 (talas 1), U1–U4 (talas 2), UZ (talas 3), mapa vlasništva fajlova |
| `claude/next-build-integration-88396f` | `5640bd7` (u toku) | Integracija sljedećeg builda, vidi § 8 |

Sve grane su pushane na GitHub 28. 12. 2026.

## 8. Sljedeći build (od 28. 12. 2026)

**Odluka vlasnika (28. 12.).** Sve se spaja odjednom u jedan sljedeći build: build 23, build 24, optimizacije (FPS, memorija, D4, F3, Reduce motion, zvuk Z3/Z4) i redizajn Shopa i Journala. Golden Album ide poslije. Vlasnik proba build na svom telefonu, javi popravke, pa ide javni upload. Build 22 ostaje gotov za upload, ako ga vlasnik želi prije.

**Odgovori vlasnika:** zvukovi po preporuci (Z1, Z2 A, Z3 A, Z4 C, Z5 A, Z6 A, S2 B, L1 A, J3 A, J2 A, B1 A), M1 = A (D4 uključen), F3 = B, mockupi odobreni, sva ostala pitanja po preporuci. Koordinator je po dozvoli „ako se odlučiš na nešto bitno, radi” odlučio: budžet paketa za art do +25 MB AAB-a, bez događaja `look_view`.

**Sesije:**

| Sesija | Grana | Posao |
|---|---|---|
| Integracija (`local_1f4460dc-1d1e-475d-b818-942a19a29d6b`) | `claude/next-build-integration-88396f` | Talas 0 iz plana ugradnje, § 4: build 24 grane, sve optimizacije, dizajn grane; popravke pregleda builda 24; GUT i `smoke-all -CleanSave` |
| Plan ugradnje (`local_1c74b4a3-8351-422a-a1ad-fcc179ab0d18`) | `claude/redesign-port-plan-cdd1d0` | Gotovo; paketi kreću kao nove sesije kad je talas 0 zelen |
| Review (`local_c00302f8-424a-4039-9cb4-65a293d58e6b`) | `claude/review-bug-sec-e13111` | Faza 2 kad se sve spoji: review cijelog `master...integracija`, pa popravke |
| b24-run, b24-arena, b24-journal | svoje grane | Završavaju #16–#20 (motivi tema, let cvijeta, Endless Calm/Brisk, mod za ljevake, nagib sjemenki) |

**Redoslijed:** talas 0 zelen → talas 1 (U0b, U5, U0a) → talas 2 (U1 Seasons, U2 Looks, U3 Boosters + Support, U4 Journal) → UZ → review faza 2 i popravke → version bump → `release-check.ps1` → build za telefon vlasnika.

**Prozori:** zabranjeni od ~13:55, ponovo dozvoljeni od ~14:30 28. 12. (van ekrana, uvijek `--audio-driver Dummy`). Pravilo se mijenja s onim što vlasnik radi; ako nije jasno, radi headless.

**Za vlasnika:** keystore prebaciti iz Grok chata na USB ili privatni Drive; W-8BEN u AdMobu; Featuring prijava do sredine januara; model telefona i USB debugging za mjerenje (F1).

### Stanje 29. 12. 2026 (~02:00)

**Gotovo i pushano od 28. 12. uveče:** #16 motivi plaćenih tema (`771434e`), #17 let cvijeta i #18 Endless Calm/Brisk (`claude/b24-run` @ `bbd5bc2`), #19 mod za ljevake i #20 nagib sjemenki (`claude/b24-arena-c9892b` @ `fb461f0`), perf APK bez analitike + prvo crtanje + VRAM (`claude/redesign-godot-perf-15636b` @ `054dad2`), plan ugradnje s podjelom U3a/U3b (`1631445`), Booster pop-upovi krug 7 (`claude/mock-shop-boosters-cf6204` @ `f8b9476`), review faza 1b (`f975b97`, nalazi N-12 do N-22), priprema Bloom festivala (`claude/funny-liskov-aae114` @ `46018c5`). Integracija `6b9a851`: sav talas 0 spojen; čeka GUT / `smoke-all` izvještaj.

**Vlasnik (01:5x):** „uključi još … provjere, optimizacije, kritičare … samo neka se nešto radi”. Pokrenuto od vrha integracije `6b9a851`:

| Sesija | Posao |
|---|---|
| U0b zajedničko (`local_55668af4-0de0-45a9-8989-c752d9ac4e67`) | talas 1: skrol, pritisak, pokret, zvuk, `touch_drive.gd` |
| U5 art (`local_ff6fe364-1bf5-4091-8d39-d10a55aee93f`) | talas 1: pečenje SVG → PNG, uvoz, mjerenje veličine paketa (budžet +25 MB) |
| U0a Shop školjka (`local_1a65977f-b7ba-4566-969a-67b976caaa38`) | talas 1: podjela `shop_screen.gd`, tok kupovine, sheet, tab traka |
| Popravke reviewa (`local_355aa075-71e6-4ca0-bb8f-96ef771641fa`) | N-12 do N-22 (N-17 ide u U4); katalog od #400 |
| QA kritičar (`local_c4af297d-4cfb-4d64-9c3d-32d33d1dfd12`) | `screen-matrix`, tokovi novih funkcija pravim dodirom, izvještaj `qa-kriticar.md` |
| Review (`local_c00302f8-424a-4039-9cb4-65a293d58e6b`) | faza 1c: model prihoda za 3 profila, eksploati, Pillar 2 (N-23 naviše) |
| FPS (`local_75a43913-bef1-4e0e-bb06-35590040be24`) | merge integracije, `perf_suite_bench` p99, Otvoreno 3, novi efekti builda 24 |
| Boosters mockup (`local_60477599-475b-4f3c-b4a6-c6abbf71bb16`) | pitanja 15–17 po preporuci, krug 7 odobren za U3b |
| Integracija | GUT + `smoke-all`; spaja perf / plan / review dokumente; poslije spaja talas 1 i popravke |

**Odluka koordinatora:** jednokratni cilj Endlessa 5:00 Brisk igrač dobija tek poslije 5:00 stvarne igre (dio popravke N-12).

**Čuvar resursa:** `C:\Users\Alem\mm-watchdog\watchdog.ps1` radi 24 h od 28. 12. 23:28; sesije pale Godot samo uz `"ok_godot": true` (manje od 3 agent Godota, ≥ 1,5 GB RAM-a, bez prigušenja). Budilnik `mm-koordinator-budilnik` svaki sat.

### Stanje 29. 12. 2026 (~06:20)

**Talas 1 redizajna je gotov (sve pushano):** U0b `claude/redesign-u0b-b4b6cb` @ `9c24c11` (GUT 716/716, 176/176 smokeova), U5 `claude/redesign-u5-32e2d8` @ `db79c49` (art 13,7 MB AAB-a od dozvoljenih 25), U0a `claude/redesign-u0a-8a5e3f` @ `1192995` (Shop školjka; zastoj #302 nađen i popravljen). Integracija ih spaja redom U0b → U5 → U0a, pa pun `smoke-all` u tihom prozoru (`reserve.txt` u `C:\Users\Alem\mm-watchdog`, rezervaciju radi integracija sama; čuvar ignoriše rezervaciju stariju od 4 h).

**Gotovo i spojeno u integraciju (`767a712`):** kapija izdanja (`claude/release-gate`: version code, granica AAB-a 103 MB, `pending` zvukovi, lista za telefon 48 stavki, probne instalacije bez analitike), FPS krugovi 6–7 (`home_open_close` p99 51,6 → 28,6 ms), review faze 1c–1e, QA kritičar (174/174 smokeova na čistom saveu; 15 nalaza), Boosters krug 7 odobren.

**Talas 2 (počinje čim integracija spoji U0a), sesije mockupa ugrađuju svoj dizajn:**

| Paket | Sesija |
|---|---|
| U4 Journal (čeka samo U0b) | mock-journal `local_98b52e53-1ca5-4e12-a1e7-af2d8bac3f7c` |
| U1 Seasons | mock-seasons `local_9e05ca6c-4bd2-487d-92eb-4c9a54f24973` |
| U2 Looks | mock-looks `local_b662590c-bfd1-4819-8e21-f5c627508b03` |
| U3a Boosters + Support | U0a sesija `local_1a65977f-b7ba-4566-969a-67b976caaa38` |
| U3b Boosts (4 traka, Shop + Home) | mock-boosters `local_60477599-475b-4f3c-b4a6-c6abbf71bb16` |

Zajednička uputa: `side-session-notes/local_2860351a-…/talas2-zajednicko.md`.

**Popravke u toku:** review N-12–N-28 + #304 (`local_355aa075-71e6-4ca0-bb8f-96ef771641fa`), QA Q-01/Q-02/Q-04/Q-05 (small-polish `local_040d7539-b5fa-41d8-947d-c4a74644bd7e`, grana `claude/qa-fixes`). FPS: trzaji i hladan start. Vodič za upload: `docs/06-production/sljedeci-build/upload-sljedeci-build.md` (na `claude/release-gate`).

**Za vlasnika prije uploada:** objaviti dopunjenu politiku privatnosti (N-29; tačan tekst u vodiču za upload).
