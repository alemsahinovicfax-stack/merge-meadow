---

status: aktivan

tags: [meta, changelog]

---



# Changelog



## Sažetak



Promjene u dizajnu i dokumentaciji kroz vrijeme.



## 2027-01-02

- **Verzija 1.1 (code 23), sljedeći build ([[06-production/sljedeci-build/integracija|integracija]]):** `version/code=23` i `version/name="1.1"` u sva četiri Android preseta (Debug, Release AAB, Release APK, Phone Perf; iOS nije diran), `config/version="1.1"` i `config/version_code=23` u `project.godot`. Kapija gleda tri preseta po imenu (Phone Perf ne blokira, review N-03); pravila verzije: 23 > zadnji uploadan 21 i > zadnji izgrađen 22, „1.1" > „1.0.3". U buildu: redizajn Shopa (Looks, Boosters, Support, Boosts), Journala, Seasons i Garderobe, Trail v2, Mochi izbačen, Tap to move po defaultu, prilagodljiva težina, konačni zvukovi, `PriorityLoad` za binu (N-73, N-74), hardening testova v3. Na vrhu integracije prije bumpa: GUT 3 × 972 / 972 bez „t is null", ciljani smokeovi 11 / 11; pun krug na `a871d07` 211 / 211. `release-check` pokreće koordinator.

## 2026-12-31

- **Scope (vlasnik, poslije probe na laptopu):** Mochi izlazi iz igre; Looks dobija meni s kategorijama i ispravan tap; ukrasi uz stazu — više odjednom, nasumičan raspored, neki izlaze, dolaze sezonski; kompletan redizajn Garderobe. Detalji u [[06-production/scope-i-granice|scope-i-granice]].
- **Sljedeći build · „Tap to move" po defaultu (grana `claude/run-tap-default`, ide u sljedeći build; [[06-production/sljedeci-build/run-tap|run-tap]]):**
  - Vlasnik: tap na lijevu / desnu stranu ekrana = Pip skoči lijevo / desno, „da mogu klikati prstima lijevo-desno". Prekidač u Settings ostaje, swipe radi isto (bench: iste staze, isti prvi potez).
  - **Default uključen**, i za postojeće igrače koji prekidač nisu dirali. Nova zastavica `tap_to_move_chosen` u settings.cfg postavlja se samo dodirom prekidača, pa ručno isključeno ostaje isključeno. Migracija po vrijednosti ne radi, jer Settings snima cijeli rječnik (katalog #430).
  - **Dva palca naizmjenično:** L-D-L-D svakih 60–170 ms, i s preklopljenim dodirima (index 0 i 1), daje korak po tapu, bez izgubljenih i dvostrukih. `player.gd` nije mijenjan.
  - **Lekcije** „Swipe to move" i „Dodge!" kažu „or tap" kad je tap uključen. Tap u njima radi van kartice lekcije (kartica + 16 px, tu je Skip) — katalog #431. HUD, pauza (i u modu za ljevake), odbrojavanje, kraj runa i Revive i dalje ne primaju tap.
  - **Analitika:** postavka se ne šalje; prolazi / padovi po levelu i `guide_skip` za prvu lekciju poslije ovog builda nisu uporedivi s buildom 20 jedan na jedan.
  - **Testovi:** GUT 755 / 755 (novih 11: `test_tap_to_move_default`); `run_lane_swipe_smoke` §13 (pravi dodir, dva prsta) i `settings_screen_smoke` OK; 5 mutacija (stara migracija, stari default, stari gate, gate bez kartice, prekidač bez zastavice) — svaka pada; bench A/B `run_lane_swipe_bench` OK. Svih 178 smokeova još nije prošlo (kapija zatvorena) — [[06-production/sljedeci-build/run-tap|run-tap]] § 6.
  - Katalog grešaka #430, #431.
- **Sljedeći build · sitne popravke reviewa N-46–N-48 (grana `claude/fix-review-small`; [[06-production/sljedeci-build/review-bug-security|review-bug-security]]):** N-46 `cbb8f6c`: poslije skoka sata unaprijed dan igre se vrati na današnji kad je više od 2 dana ispred, a varanje ne daje ništa više nego danas (event `err_clock`, katalog #414). N-47 `68822de`: dev skripta s pravim APPDATA ne piše ništa i izađe sa 3 (`MM SMOKE REFUSED`, `MM_ALLOW_REAL_SAVE=1` namjerno; dev-workflow § 2, katalog #415). N-48 `2e76e41`: tap sa splasha više ne okida Play (potvrđeno smokeom pravim dodirom, katalog #416).
- **Testovi ne padaju pod opterećenjem — treća runda (#115, grana `claude/b23-test-hardening-v3`, zadnja baza integracija `d370cae`; [[06-production/build-23/testovi-pod-opterecenjem|testovi-pod-opterecenjem]]):** pregled svih smokeova, tabela rizika; 38 smokeova prepravljeno da čeka stanje umjesto „sačekaj N s pa provjeri“ (4 je integracija već ojačala; `companion_picker` otišao s Mochijem), svaki 2× normalno + 1× `--frame-delay 80`; talas 2 prolazi FD80 bez izmjene; A/B s ubačenim bugovima pada na ciljanoj provjeri. Nove lekcije u katalogu: SheetSlide / odbrojavanje / Auto Merge idu sporije od pravog vremena, tajmeri idu prije tweenova u frejmu, test vozi sat, trajanje u vremenu igre, kratko stanje preko signala. Pokretač `run_smoke.ps1` piše ispis Godota u fajl (granica 50 MB) i čeka kapiju čuvara. Kod igre netaknut. Dopuna 2. 1. (#39, `arena_nav_lock` „Parse Error“ pri izlazu u punom krugu): zajednički izlaz smokeova (`CampSmokeUtil.restore_save`) sad prvo sačeka pozadinska učitavanja dok motor radi; `arena_nav_lock` 10 / 10 (5× FD70, 5× kroz `smoke-all`); pad se lokalno nije ponovio ni bez zaštite, izvor nije nađen.
- **Sljedeći build · adaptivna težina (#411, grana `claude/adaptive-difficulty`; [[06-production/build-24/tezina-levela|tezina-levela]] § 10):** vlasnik 2026-12-29: „ne želimo nikoga zarobiti … da svi pređu svih 25 levela“. Second wind ima stepenice u podacima (`levels.json` → `second_wind_steps`): 2 / 3 / 5 / 7 padova zaredom na kamenu na kojem Pip stoji → 25 / 45 / 70 / 95 % manje redova prepreka, od 5 padova bez parova. Zadnja stepenica je mreža za slabog igrača. Do sada 3 / 6 / 9 → 10 / 20 / 30 %. Prva dva pokušaja na svakom levelu su tabela. Pilula je tiha: `A gentle breeze helps you`. Besplatno, bez reklame (Pillar 2). Stepenica runa se čita izvana (`GameState.second_wind_step_of_run()`) za lakše formacije u buildu 25. `gentle_curve` ostaje isključen. Katalog #411, #412.
- **GUT kapija (#413):** `gut-run.ps1` (i `release-check.ps1`) izlazi sa 5 kad GUT preskoči test skriptu koja se ne parsira („Ignoring script … does not extend GutTest“). Do sada je krug ostao zelen: A/B na starom kodu je prijavio 786 / 786 bez 14 novih testova, a zastario keš klasa 775 umjesto 800.

## 2026-12-29

- **Scope (vlasnik):** u sljedeći build ulaze „Tap to move“ uključen po defaultu, šira prilagodljiva težina (Second wind od L15, ranije stepenice, garantovan prolaz) i novi izgled Home liste Boostsa (mockup krug 8 prije koda); formacije prepreka s lakšim varijantama idu u build 25 (spec). Detalji u [[06-production/scope-i-granice|scope-i-granice]].
- **Sljedeći build · popravke QA nalaza (grana `claude/qa-fixes`; [[06-production/sljedeci-build/qa-popravke|qa-popravke]]):**
  - **Q-01 crni tekst:** `GlyphCacheTrim` više ne briše unos keša fonta iz kog se crta (sudar ključeva raspored / crtanje, npr. 540 px). Pixel-check ima sliku bez precrtavanja (B0) i ekran polja; A/B na 540 px: stari kod 1498 / 2416 px razlike, novi 0. Cijena na 540 px +1,4 do +2,7 MB static. Katalog #420.
  - **Q-02 Android Back:** `quit_on_go_back = false` i `BackNav` pod `SceneRouter`om: ekran ili prozor se zatvori → stranica huba → Home → „Press back again to exit" (drugi Back u 2 s). U runu Back pauzira. Smoke `back_button_smoke`. Katalog #421.
  - **Q-04 / Q-13 Ormar:** zatvara se kad igrač ode s Homea, ne skida izgled kupljen ili obučen u Shopu, a izbor se snima i kad aplikacija ode u pozadinu. Katalog #422.
  - **Sitno:** Q-05 pauza runa na gubitak fokusa (telefon), Q-06 pop-upovi runa iznad svega u HUD-u (Pip na traci, naljepnica bonusa), Q-07 pauza bez prazne kutije, Q-09 tabovi Ormara prirodne širine, Q-12 pločica Gift se pali preko ponoći, Q-14 nagib sjemena s dva prsta.
  - **Testovi:** novi smokeovi `back_button_smoke` i `qa_fixes_smoke` (pada sa starim kodom), GUT `test_wardrobe_tabs`, a `test_glyph_cache_trim` i `test_arena_seed_lean` su prošireni. Q-03 nije diran (review sesija); Q-08, Q-10 i Q-11 su u izvještaju s prijedlogom.

## 2026-12-28

- **Build 24 · run, drugi talas (grana `claude/b24-run`, ide u sljedeći build; [[06-production/build-24/run|run]] § 8–11):**
  - **#14 korpa na Pipovim leđima (B8):** kad je korpa u loadoutu, Pip je nosi na leđima, s cvijetom te vrste. Važi u runu (odozgo) i na traci napretka (sprijeda), za sva 4 skina. Art je iz koda (`pip_basket_gen.py`).
  - **#17 let cvijeta pri nadogradnji (D6):** pri kupovini nivoa boosta 3–5 cvjetića plaćene vrste i coin polete od cijene do tačke novog nivoa (0,45 s + 0,05 s razmak). Tačka se upali kad stignu i „popne". Reduce motion: bez leta.
  - **#18 Endless Calm / Brisk (B14):**
    - uz rekord sezone ≥ 4:00 dodir na Endless nudi `Start: Calm` · `Start: Brisk` („Skip the easy first 2 minutes."), uz zapamćen izbor po sezoni; Calm je default;
    - Brisk kreće od sata i težine 2:00, uz isti plijen i zajednički rekord; polje broji stvarno odigrano vrijeme;
    - obrisan je stari enum `EndlessDifficulty` (EASY / NORMAL / HARD) i ključ `endless_difficulty` u saveu.
  - **Testovi:**
    - GUT 350 / 350 (novih 15: `test_upgrade_flight` 7, `test_endless_brisk` 8);
    - novi smokeovi `run_basket_back`, `endless_start_choice` i `upgrade_sheet_v2` § 3b (pravi dodir);
    - 10 povezanih smokeova i `text_clip_audit` OK; mutacije padaju.
  - **FPS A/B:** korpa ≤ +0,6 ms (šum), let ±0,5 ms (poziv 0,7–3 ms jednom na dodiru), Brisk +0,4–0,6 ms (gušća staza na 2:00).
  - Katalog grešaka #250, #251. Odluke za vlasnika 9–14 su u [[06-production/build-24/run|run]].
- **Build 24 · Motivi plaćenih tema (#16, [[06-production/build-24/pip-plijen-motivi|pip-plijen-motivi]] § 12.6):**
  - Svaka plaćena tema nosi mali statičan medaljon (ink obrub, plava traka „Special“, tamna sredina) sa svojim crtežom: Moonlit Warren polumjesec (novi SVG), Coral Tide školjka, Starfall Glade zvijezda padalica, Ember Fen žar (tek kad izađe). Besplatne sezone bez motiva.
  - Mjesta: Home kartica (gornji desni ugao), Camp kartica (iza imena — kartica reže sve van okvira, a ugao drži cijena), Journal zaglavlje (iza imena), naslov ekrana plijena poslije runa u toj temi.
  - Testovi: GUT `test_theme_motif` (6), smoke `premium_motif_smoke` (3 teme × 4 mjesta, besplatne bez motiva), povezani smokeovi i `text_clip_audit_smoke`; FPS A/B u pod-planu.
  - Probno spajanje s G4: kod bez konflikta, 3 docs konflikta „oba dodala na isto mjesto“.
- **Plan ugradnje redizajna Shopa i Journala** (grana `claude/redesign-port-plan-cdd1d0`; [[04-experience/ui-redesign/plan-ugradnje|plan-ugradnje]]):
  - Vlasnik je odobrio mockupe Shop › Seasons, Looks, Boosters i Journal; idu u sljedeći build. Plan ih dijeli na 8 paketa: U0a Shop školjka, U0b zajedničko (skrol, pritisak, pokret, kuke huba, S2 B), U5 art (pečenje i uvoz), pa U1 Seasons, U2 Looks, U3 Boosters + Support, U4 Journal, i UZ završni korak.
  - Svaki fajl ima tačno jednog vlasnika (mapa vlasništva, sonde za mješovite smokeove), pa sesije rade paralelno bez sukoba; rezervisani brojevi u katalogu grešaka #300–379.
  - Preduslovi na `claude/next-build-integration-88396f` (build 23/24 grane, `game-fps-opt`, `reduce-motion-gaps`, `audio-z3-z4`, dizajn grane) s rezultatom probnog spajanja na suho.
  - Rizici: veličina AAB-a (~77 Mpx pečenih slika; U5 mjeri prije talasa 2; budžet najviše +25 MB AAB-a, ponovo poslije mjerenja), FPS na telefonu (F1; vlasnik proba build na svom telefonu), ThorVG crtanje arta, analitika i save idu postojećim putevima, Pillar 2 OK.
- **Plan ugradnje, dopuna (vlasnik, 28. 12. popodne):** Magnet, Twin seeds i Loot Boost dobijaju sheet s pregledom po šablonu Auto Mergea, u Shop › Boosters i u Boosts sheetu na Homeu (isti pop-up); kad fali cvijet ili coini, oba mjesta vode u Camp (FIX-TEL-9d), nikad u Shop. U3 podijeljen na **U3a** (Shop Boosters + Support, L) i **U3b** (Boosts, 4 traka, XL; vlasnik `main_menu.gd` samo za Boosts sheet, `upgrade_card.gd`, `upgrade_price_button.gd`, `field_upgrades_button.gd`, `boost_missing_to_camp_smoke`), zadnji u talasu 2 jer čeka krug 7 Boosters mockupa. Prozori su opet dozvoljeni (van ekrana) od ~14:30.
- **Scope:** Boosts, 4 traka u Shopu i na Homeu, dodani u sljedeći build ([[06-production/scope-i-granice|scope-i-granice]]).
- **Scope:** redizajn Shopa i Journala ušao u sljedeći build ([[06-production/scope-i-granice|scope-i-granice]] § UX / flow); Golden Album je OUT do kraja (radi se posljednji).

## 2026-12-25

- **Build 24 · integraciona grana (`claude/build24-integration`, od `build23-integration`, lokalno, nije pushana; [[06-production/build-24/integracija|integracija]]):**
  - Spojeno 6 grana redom: težina levela, G5 podsjetnici, run, Arena (+ E3, K10), Journal / sezona spremna / Pip na polju, kozmetika paket 2. Sve funkcije zadržane (sukobi i rješenja u § 1).
  - Katalog grešaka builda 24 prenumerisan na **#118–#126** (grane su uzele #110, #112, #115, #117–#120), reference ispravljene.
  - Analitika povezana poslije spajanja: `gb` u dnevnom zbiru (i Endless; poslije Revivea samo novi), `weekly_bloom` {s, d} iz `GameState.try_weekly_bloom`, `look_buy` {it, c, d}; Weekly bloom coini dobili izvor `e_week`.
  - Ekonomija build 23 + 24 na spojenim podacima = dizajn § 11.9 (Amber casual −26 %, average −23 %); nove skripte slika `build24_pip_gift_capture.gd` i `build24_home_capture.gd`.
  - **Sudar grana popravljen:** tagline sezone (§ 8.6) je prelazio preko vijenca pune livade (D3); vijenac sada ide ispod taglinea (`SeasonStage.tagline_bottom_in`), `meadow_trophy_smoke` to provjerava; katalog #127. GUT 555 / 555; pun smoke-all još nije pušten (WIP, [[06-production/wip/build24-integration|wip status]]).
- **Build 24 · kozmetika paket 3 — slot Trail (vlasnik, grana `claude/b24-cosmetics-3`; [[06-production/build-24/kozmetika-3|kozmetika-3]]):**
  - **6 ukrasa pored staze za coine** (zbir 14 500 C): Flower Arches, Paper Lanterns, Little Windmills, Mushroom Rings, Bunting Flags, Crystal Posts. `catalog_version` 3, `new_since: 3`; novi slot `trail` (Ormar 4. tab, Shop · Looks sekcija Trail) i vrsta pregleda `trail`.
  - **Run:** novi čvor `TrailDecor` (`run_trail_decor.gd`) između `Background` i `World`: desni rub (x 995 baze), najviše jedan na ekranu, prvi poslije 1600–2400 px skrola pa svakih 2800–4400 px, ide s tlom, bez kolizije i nagrade; pokretni dio (sway / spin / flutter / glint) samo dok staza teče i bez Reduce motion.
  - **Art (prva verzija, SVG):** generator `scripts/art/trail_decor_gen.py` piše `assets/run/trail/*.svg` (import `svg/scale=1.25`), ikonu `slot_trail.svg` i `data/cosmetics/trail_decor.json`; tabela zamjene za Claude Design u podplanu § 4.
  - **Shop:** pregled u Shopu učitava ukras tek kad je kartica blizu vidljivog dijela skrola (pravilo iz #120); save i analitika bez novog ključa.
  - Testovi: GUT `test_trail_decor_catalog` (6) i `test_trail_decor_spawn` (8), cijeli GUT 309 / 309; novi `run_trail_decor_smoke` (pravi run, level i Endless); `shop_looks_v2_smoke` (pravi dodir) i `wardrobe_smoke` dobili korak Trail; FPS A/B i memorija u podplanu § 6.1.
- **Build 24 · H3 kozmetika paket 2 (vlasnik, grana `claude/b24-cosmetics`; [[06-production/build-24/kozmetika-2|kozmetika-2]]):**
  - **10 izgleda za coine** (zbir 23 100 C; spec je pogrešno sabrao 22 300): Frost, Lantern, Acorn, Honey i Gardener Pip; livade Moonbeam, Peach Haze, Mint Morning; okviri Albuma Pressed Petals i Night Sky. `catalog_version` 2, `new_since: 2`.
  - **Art (prva verzija, SVG u stilu igre):** generator `scripts/art/pip_cosmetics_2_gen.py` piše dodatke skinova (`assets/pip/overlays/`), dijelove Gardenera (`assets/pip/parts_gardener/`), fx `drop` / `sprout`, HUD portrete i ukrase Albuma (`assets/ui/album/orn_*.svg`) te upisuje čvorove u `rig.json`, skinove u `skins.json` i pozu + potpis (1,5 s) po skinu u `animations.json`. Tabela za zamjenu Claude Design artom: `kozmetika-2.md` § 4.
  - **Shop:** oznaka NEW na novim karticama, tačka na tabu Looks i na Shop tabu huba dok igrač ne vidi Looks (novi opcioni save ključ `looks_seen`, `SAVE_VERSION` isti). `skins.json` više nema cijena (izvor je samo `cosmetics.json`). Album: boje okvira, papir i ukrasi iz kataloga (`AlbumOrnaments`), Golden Album nepromijenjen.
  - **Analitika:** kupovina zove `note_analytics("look_buy", …)` samo ako GameState to ima (analitika v2, nije spojena); zbir `s_look` dolazi iz v2 bez novog koda.
  - **Memorija:** Shop u hubu se gradi dok je igrač na Homeu, pa bi svih 9 Pip atlasa (48 MB) nastalo odmah. Pregled u Shopu sada traži atlas tek kad je kartica blizu vidljivog dijela skrola, a atlas se pakuje „prvi red u koji stane" (Frost i Gardener 1024 × 1024). Na Homeu 28 MB atlasa (baza 20), poslije skrola kroz Looks 40 MB. Katalog #126.
  - Testovi: GUT `test_cosmetics_catalog` (12) i 5 novih u `test_game_state_cosmetics`, cijeli GUT 295 / 295; novi `shop_looks_v2_smoke` (pravi dodir); 20 povezanih smokeova (uključujući `text_clip_audit`) prolazi, 6 postojećih prilagođeno novom katalogu. FPS A/B: run, nijanse i Album u šumu; potpis u pregledu Shopa +0,2 … +1,0 ms (`kozmetika-2.md` § 6.1). Pillar 2 OK.
- **Build 24 · Pip drži najbolji plijen (#15, [[06-production/build-24/pip-plijen-motivi|pip-plijen-motivi]]):**
  - Poslije runa (prošao ili pao) Pip na Home polju drži sjeme najrjeđe vrste iz plijena (rijetkost → broj → ime) u skupljenim šapama, 20 s ili do tapa. Tap: oblačić „Best find: Barn Tulip ×3“, sjeme nestane, pa uobičajena tap reakcija. Plijen bez sjemena → ništa.
  - Sat teče samo dok je polje na ekranu; berba usred držanja ga prekine pa se držanje nastavi; dok G4 poklon čeka, nalaz čeka. Mochi i vodič: nema držanja. Reduce motion: drži mirno, tap skloni odmah. Ne snima se.
  - Testovi: GUT `test_pip_best_find` (8, uz § 8.5 ukupno 20 / 20), smoke `field_pip_holds_loot_smoke`, 10 povezanih smokeova i `text_clip_audit_smoke` zeleni. FPS A/B: p95 isti (14,48 ms), prosjek u šumu. Katalog #160–#161.

- **Build 24 · Pip živi na polju (top 10 #5, [[06-production/build-24/pip-polje|pip-polje]]):**
  - Iz `data/pip/behaviors.json` → `field` uvezano na Home polje: idle varijante (Pip stoji 3–7 s pa odigra jednu: periskop, zijevanje, binky…; težine i cooldown), kihanje poslije njuškanja (30 %), divljenje cvijetu koji izraste dok je polje otvoreno (Pip ode do njega) i 2 sezonske interakcije po sezoni s rekvizitom (leptir, pahulja, svitac, list, iskrice, školjka, latica; razmak 14–28 s, cooldown 35–50 s, nikad ista zaredom). Ember Fen čeka E1.
  - Nikad usred hoda, tap reakcije, sna, berbe ni vodiča; tap na Pipa prekida odmah i skloni rekvizit. Zvuk −6 dB, najviše jedan po interakciji. Samo kad je Pip aktivni ljubimac.
  - Reduce motion: Pip stoji i povremeno promijeni samo izraz lica; na tap cvijeta klizi do njega bez skakutanja (Q3).
  - G4 (Pipov poklon, druga grana): tap ostaje netaknut, spajanje bez konflikta; dok Pip drži poklon nema sezonskih rekvizita.
  - Testovi: GUT `test_pip_field_life` (12), smoke `field_pip_life_smoke` (pravi tap, ubrzan sat), 14 povezanih smokeova zeleni (`-Workers 1`). FPS A/B na Home polju: −0,12 ms (kao u igri) / −0,52 ms (sezonska za sezonskom) prema isključenom, cilj ≤ +0,3 ms. `season_home_smoke` više ne treperi (provjera početka puta, katalog #125).

- **Build 24 · Journal detalj i sezona spremna (top 10 #6 i #8, [[06-production/build-24/journal-sezona|journal-sezona]]):**
  - **Detalj cvijeta u Journalu (§ 8.6):** tap na red otkrivenog cvijeta otvara sheet: velika slika najvišeg tiera, T1–T3 (neotkriveni tier je silueta), ime, rijetkost, sezona, jedna rečenica (`data/journal/flower_notes.json`, 48 rečenica, čeka odobrenje vlasnika), `Grown: N` i `Found in <Season> runs`. Zatvara se na Close, scrim, povlačenje dolje i Back (Back zatvara sheet, ne Journal). Tap na ★3 koji čeka claim i dalje radi claim.
  - **Tagline sezone:** u zaglavlju sezone u Journalu (zaglavlje sezone ostaje zalijepljeno na vrhu dok se skrola kroz nju) i na Home polju ispod imena sezone. Uvod vodiča: „Help Pip bring color back to the meadow — run, collect seeds, grow crystal flowers.“
  - **Sezona spremna (§ 8.8):** kad igrač ima coine i ★3 za sljedeću besplatnu sezonu, tačka na tabu Home i na kartici sezone (Home i Camp), mint kvačica u ispunjenom čipu uslova i na kraju pune trake u Campu, poruka `{Season} is ready to unlock!` jednom po sezoni. Otvaranje kartice na Homeu gasi tačku do sljedeće promjene stanja. Plaćene teme ne ulaze. Save: `season_ready_seen`, `season_ready_toast`.
  - Testovi: GUT `test_flower_notes` (5), `test_season_ready` (14); smoke `journal_detail_smoke`, `season_ready_smoke` (pravi dodir), prošireni `home_tab_news_smoke` i `text_clip_audit_smoke`. Cijeli GUT 297 / 297, pun smoke-all 141 / 142 (`season_home_smoke` nestabilan pod opterećenjem, sam prolazi). Katalog #124.
- **Build 24 · Arena (§ 8.9 + Q11, grana `claude/b24-arena-c9892b`, nije u masteru):** [[06-production/build-24/arena|arena]]
  - **Q11 (greška):** sjemenka koju igrač uhvati dok je Nibbs jede ostaje u prstu — jelo staje u istom frejmu, Nibbs ne počinje jesti sjemenku iz prsta, kontroler je ne briše ni kao zaštita u dubinu. Katalog #122.
  - **C2 spas:** spašena sjemenka se vrati u pozu pod prstom (puna boja), `pip_pop`, Nibbs „hmph“ i 0,6 s bez mete i bez hoda.
  - **C4 vibracija para:** 12 ms kad vučena sjemenka uđe u magnetni krug para (182 px); jednom po partneru u potezu, najviše 4/s, poštuje Vibration (`ArenaPairBuzz`).
  - **C8 pilula zaliha:** tap na `N / 200` / `N / 50` → oblačić 3 s („Up to 200 seeds per round. {N} more wait in your bag.“ / „The Arena opens at 50 seeds. You have {N}.“); ne sipa, ne otvara modal. `NeedCoinsBubble.life_sec`.
  - Testovi: GUT `test_pest_rescue` (5), `test_arena_pair_buzz` (4); smokei pravim dodirom `arena_pest_rescue_smoke`, `arena_pair_buzz_smoke`, `arena_count_tip_smoke`; svi `arena_auto_merge*` zeleni. Slike: `arena_b24_capture.gd`.
- **Build 24 · Sjemenka sedmice (§ 8.4 / E3, ista grana):** [[06-production/build-24/sjemenka-sedmice|sjemenka-sedmice]]
  - Po sezoni jedna otključana ★2 / ★3 vrsta (po ISO sedmici, bez servera) pada ×1,5 češće u runu (×1,8 s korpom; grm isto). Šansa sjemena i Loot Burst bez izmjene.
  - Prvi T3 te vrste u Areni → **+150 C jednom sedmično ukupno** (`Weekly bloom! +150`, let coina). Drugi T3 iste sedmice ništa. Bez odbrojavanja.
  - Home: naljepnica `This week` ispod korpe (tap → oblačić u tri reda; poslije nagrade mint kvačica). Bedž `This week` u Journalu (otkriven red), `Week` na pločici u pickeru korpe, zlatna iskra na sjemenki u runu.
  - Kod: `WeeklySeedDomain` (`economy/weekly_seed.gd`, save ključ `weekly_seed`, bez SAVE_VERSION), `RunBalance` dobija `extra_mults`, `NeedCoinsBubble` više redova, `WeeklySeedSticker`, `WeekBadge`.
  - Testovi: GUT `test_weekly_seed` (9; GUT 296 / 296), smoke `weekly_seed_smoke` pravim dodirom; 21 povezani smoke zelen. Analitika `weekly_bloom` čeka analitiku v2.
- **Build 24 · Rijetkost i oblikom (§ 8.10 / K10, ista grana):** [[06-production/build-24/rijetkost-oblik|rijetkost-oblik]]
  - Uz boju rijetkosti mali znak: **Common tačka, Rare romb, Epic kristal** (krem obrub, boja `RARITY_DEEP_*`). Gornji lijevi ugao okvira (disk: rub gore lijevo; Journal: ispred imena). Tri rijetkosti se razlikuju i u sivoj slici (plava i ljubičasta imaju kontrast 1,04 : 1).
  - Mjesta: Camp (Seeds, Flowers, Trade bar, kartica sezone), Journal, Shop portret, čip nagrade, „You need more seeds!“, cijene u Boosts, korpa (polje i picker), Level Path, Home kartica. Ne u Areni i runu.
  - Settings → Gameplay **Rarity shapes** („Shows a shape next to each rarity color.“), po defaultu uključeno; djeluje odmah.
  - Kod: jedna funkcija `UiPalette.draw_rarity_mark` (jedan mesh s bojama vrhova po znaku, bez tekstura), prekidač `UiPalette.rarity_shapes`, čvor `RarityMark` (`attach` / `inline`), grupa `rarity_mark` za precrtavanje.
  - Testovi: GUT `test_rarity_mark` (6; GUT 302 / 302), smoke `rarity_marks_smoke` (sva mjesta, prekidač pravim dodirom); 45 povezanih smokeova zeleno. FPS A/B (2 + 2 prolaza): prosjek frejma +0,09 ms (šum), +1 draw poziv po znaku na ekranu (Home +6, Camp +7). Prva verzija (poligoni + AA linije) je dodavala do +84 draw poziva, pa je zamijenjena jednim meshom.
  - Katalog: #108 dopunjen (`class_name` koja koristi autoload), #123 (smoke u Areni: probna vreća i zaključani tabovi).
- **Build 24 · Iste sjemenke se „pogledaju“ (§ 12.10 / C7, ista grana):** [[06-production/build-24/sjemenke-se-gledaju|sjemenke-se-gledaju]]
  - Dok igrač drži sjemenku u Areni, do **8 najbližih iste vrste i tiera** nagne crtež do **±6°** prema njoj za 0,2 s; prate prst, na puštanje se vrate. Dodatak na puls istih (C1).
  - Ne naginju se: par Auto Mergea (nišan i let), sjemenka koju Nibbs jede, sjemenka u letu iz vreće; Reduce motion isključuje. Rotira se samo crtež (dodir, magnet, Auto Merge isti).
  - Kod: `ArenaSeedLean` (kandidati pri hvatanju, izbor 8 najbližih jednim prolazom najviše svakih 0,15 s i tek kad se prst pomjeri ≥ 12 px), `ArenaSeedChip.set_lean` okreće `Node2D` „Tilt“ (roditelj crteža), ne Control — rotacija Controla ga svaki frejm ponovo iscrta (katalog #171).
  - Testovi: GUT `test_arena_seed_lean` (6), smoke `arena_seed_lean_smoke` pravim dodirom (uklj. Auto Merge let dok se drži treća sjemenka). GUT 314 / 314 (2026-12-29).
  - FPS uslov (200 sjemenki ≤ +0,3 ms) **prošao** 2026-12-29, A/B naizmjenično u istom polju, 8 blokova po stanju: medijan Δ −0,02 ms, prema susjednim blokovima +0,23 ms; draw calls isti (849). Isti nagib kroz rotaciju Controla: +0,67 / +0,75 ms. Historija: prvi pokušaj +1,83 ms, pa +0,59 ms (pod opterećenjem).
- **Build 24 · Mod za ljevake (§ 12.9 / K11, ista grana, 2026-12-28):** [[06-production/build-24/mod-za-ljevake|mod-za-ljevake]]
  - Settings → Gameplay **Left-handed** (default off, djeluje odmah): u runu pauza lijevo, Level · Coin · Seed pomjereni desno istim redom, traka napretka zrcalno u desnom pojasu; pauza → Sound: X nad pauzom lijevo, naslov desno od X. U Areni Pip i značka Auto Mergea dolje desno (korpa ostaje u sredini). Swipe, tap i staze isti.
  - Kod: `UiRun.pause_rect / hud_rect / rail_position / rail_scale`, `UiArena.pip_position`, grupa `UiSettings.LEFT_HANDED_GROUP` → `on_left_handed_changed` (Arena, run), `GameState.left_handed`.
  - `Guide.rect_of` = omeđujući pravougaonik transformisanog recta (katalog #170: `get_scale()` zrcaljenje stavlja na Y).
  - Testovi: GUT `test_left_handed` (6; GUT 314 / 314), smoke `left_handed_smoke` pravim dodirom (3 omjera × oba moda: run, Arena, Settings), `text_clip_audit_smoke` i srodni smokeovi OK; slike 16:9 / 18:9 / 20:9 pregledane.
- **Build 24 · run (grana `claude/b24-run`, čeka spajanje; [[06-production/build-24/run|run]]):**
  - **B1 zlatni grm:** jedan zagarantovan po levelu, na 25–50 % levela (ne u tutorijalu); u Endlessu prvi na 45 s, pa svakih 60 s. Nagrada: sjeme najrjeđe otključane vrste sezone (nikad zaključan ★3) i 5 coina.
    - Najava: iskra pod headerom dok je grm iznad ekrana.
    - Pop: prsten ×1,3, zlatni listovi, 8 iskrica i natpis „Golden bush!“.
    - Loot pečat „1 golden bush“.
    - Art je rezerva: paleta `golden` u `run_bush_gen.py` i statičan sjaj, dok ne stigne CD paket.
  - **B2 kombo grmova:** od drugog grma zaredom coini ×1,5 (4 → 6, 5 → 8), sjeme se ne množi. Natpis „Bush ×2“ / „Bush ×3“. Promašen grm prekida niz; Revive ga čuva.
  - **B10 + H6:** „Close!“ kad bi prepreka iz napuštene staze udarila Pipa ≤ 0,30 s poslije poteza (dodir kutija sudara; cooldown 2 s; ne poslije udarca). Ide uz to: 6 iskrica, zvuk staze na višem tonu, zabrinut mali Pip na traci i kap znoja. Revive pokazuje samo zabrinuto lice.
  - **B11:** „Basket ×3!“ kad tri sjemena zaredom pogode korpu iz loadouta; čip sjemena pulsira, mint odsjaj.
  - Reduce motion: samo natpisi, bez iskrica, pulsa i kapi.
  - Telemetrija `golden_bush_seen`, `golden_bush_taken` i `bush_combo_max` (na kraju CSV-a).
  - Testovi: GUT 335 / 335 (34 nova); novi smokeovi `run_golden_bush` i `run_near_miss` (pravi swipe); 11 povezanih smokeova i `text_clip_audit` OK; mutacije padaju.
  - FPS A/B: pop zlatnog grma košta do +1,4 ms, ostalo ≤ 0,6 ms, a staza i najava nemaju mjerljiv trošak.
  - Katalog #120 i #121. Odluke za vlasnika (8) su u [[06-production/build-24/run|run]].
- **Build 24 · G5 Pipovi podsjetnici (vlasnik 2026-12-25, paralelna sesija; grana `claude/notifications` iz `claude/daily-streak-b30d57`, [[notifikacije]]):**
  - Lokalne notifikacije **samo uz pristanak**: jednom, poslije zatvorenog prozora dnevnog poklona (ne na dan prvog pokretanja), Pip pita „Little reminders?“ · „Pip can let you know when a gift is waiting. At most once a day, never on days you play.“ — „Yes, please“ / „No thanks“ (tap van prozora = ne). Na Androidu 13+ tek „Yes“ otvara sistemski prozor za `POST_NOTIFICATIONS`; odbijanje se poštuje (igra više sama ne pita, Settings tada vodi u Androidove postavke).
  - Kad igrač izađe: sutra 18:00 („Pip saved you a gift“ / „Your flowers are ready“, naizmjenično) i 3. dan 18:00 („Pip is waiting for you“, prag G3). Ulazak u igru sve briše → nikad na dan igre, najviše 1 dnevno. Bez brojeva, isteka i niza u tekstu; nema nagrade za dolazak s notifikacije (Pillar 2).
  - Settings → Gameplay: prekidač **Reminders** („A gentle note from Pip, at most once a day.“), samo na Androidu. Stanje u `settings.cfg` (`reminders`, `reminders_asked`, `reminders_denied`), ne u saveu; ključeve snima samo autoload `Reminders`.
  - Kod: Android plugin `MeadowNotify` (`android-plugins/meadow_notify`, Java: WorkManager `ReminderWorker` + NotificationCompat, kanal „Reminders“, ikonica cvijeta), export `game/addons/meadow_notify`; `ReminderPolicy` (čista pravila), autoload `Reminders` (bez plugina ne radi ništa); `game_state.gd` netaknut. Biblioteka: samo `androidx.work:work-runtime:2.7.0`, ista koju AdMob već nosi; jedina nova dozvola `POST_NOTIFICATIONS`.
  - Privatnost: ništa ne izlazi s uređaja → Data safety bez izmjene; politika bez obavezne izmjene, predložena jedna rečenica za § 5 u [[notifikacije]] (objava je vlasnikova).
  - Rezultati: AAR BUILD SUCCESSFUL; debug APK (Gradle OK) ima `POST_NOTIFICATIONS` kao jedinu novu dozvolu, `org.godotengine.plugin.v2.MeadowNotify` u manifestu, `MeadowNotifyPlugin` + `ReminderWorker` u dexu, WorkManager i dalje 2.7.0. GUT 323 / 323 (`test_reminders` 17 / 17); smoke `reminders_smoke` (pravi hub, lažni plugin, pravi dodir, 3 omjera) i 10 povezanih (dnevni poklon, Settings, vodič, P15, tekst) **11 / 11 OK** sa `-Workers 1`. Pravi prikaz na telefonu nije proban.
  - [[greske-katalog]] #119: WorkManager ne donosi `androidx.core` na compile classpath plugina.

- **Build 24 · Težina levela 15–25 (grana `claude/b24-level-difficulty`, BAL-01, Q14):** blaža kriva i „Second wind“ u kodu, oba prekidača u `levels.json` → `"assist"` isključena (igra ista kao prije). Kriva kalibrisana modelom iz dizajna: prosječan igrač L20 5 → 30 % po pokušaju, L25 0 → 16 %; casual uz Second wind L20 za ~8 pokušaja umjesto ~330; samo tok prepreka i parovi, brzina i plijen isti. Second wind: 3 / 6 / 9 padova zaredom → ×0,9 / ×0,8 / ×0,7 prepreka, zaključan po runu (Revive ga ne mijenja), pilula `Second wind · fewer obstacles`. Niz padova u saveu (`season_fail_streak`). Analitika `sw` (broji i kad je isključeno), `swr` / `swp`, `second_wind`; `retention_forecast.py aptabase` ispiše presudu za uključivanje. `b24_level_calib.py` za ponovnu kalibraciju. → [[06-production/build-24/tezina-levela|tezina-levela]]
- **Build 23 · integraciona grana (`claude/build23-integration`, lokalno, nije pushana; [[06-production/build-23/integracija|integracija]]):** spojeno 8 grana builda 23 redom (K1, analitika v2, G1, G2–G4, male stavke, E1 + D3, Featuring, dizajn sljedećeg talasa), sve funkcije zadržane. Katalog grešaka prenumerisan #109–#116 (četiri AdMob unosa → jedan #111); novi coini dobili izvor u statistici (`goals`, `chest`, `streak`, `path`, `field`); Home sa svim novim stvarima bez preklapanja na 3 omjera; ekonomija svih poklona zajedno u [[ekonomija-brojevi]] („Build 23 ukupno“: ≈ 219 C + 10 sjemena / dan, bilo 75 + 5); red Goals u P12 tabeli tačaka.
- **Build 23 · Featuring i store paket (grana `claude/featuring-store-ad4e4d`, upisano pri integraciji jer grana nije imala red):** [[06-production/build-23/featuring-store-paket|featuring-store-paket]] (Featuring forma kao nova igra, Indie Games Corner do ~15. 1. 2027, Major update kartica), press kit u `marketing/press/` (nije objavljen), K2 video plan, [[release-notes-build-23]] (487 / 500), njemački listing (nacrt, lokalizacija OUT v1), [[k4-ab-test-plan]], [[checkpoint-prijedlog]]; čišćenje dokumentacije: 2 D0 checkliste i stari plan-prompt fajlovi u `_archive/` s bannerom, ~30 docsa ispravljeno prema kodu.
- **Build 23 · K1 + tehnika (vlasnik 2026-12-24, grana `claude/in-app-review-tech-1e71f2`, [[06-production/build-23/K1-ocjena-i-tehnika|K1-ocjena-i-tehnika]]):** (a) Googleov prozor za ocjenu poslije preuzete nagrade na Level Pathu (5–25), najviše jednom u 60 dana, nikad prvi dan, poslije poraza ni usred lekcije / Arene; naš plugin `PlayInAppReview` (`android-plugins/play_in_app_review`, Googleov `review:2.0.2`) i autoload `InAppReview`; `release-check` traži plugin u AAB-u. (b) Save iz novije verzije igre (polje `build`) se učita, ali se ništa ne snima; hub kaže „Update the game". (c) Dev test-vreća bez `dev_flags.cfg` isključena (#84, #91). (d) 8 testova s mjerenjem vremena čeka stanje (`SmokeWait`), `smoke-all.ps1 -FrameDelayMs` ponavlja opterećen laptop; katalog #115, #111 (bivši #116). Commitovi `b0d7244` (c), `b85be95` (b), `616e6fb` (d), `e1e2e3e` (a). GUT 300 / 300; stari testovi pod `-FrameDelayMs 80` 7 / 8 padaju, novi 8 / 8 prolaze i svaki pada na ubačenoj grešci; debug APK nosi plugin (dex + manifest). Version code nije diran, kapija nije pokretana.
- **Build 23 · još 5 nestabilnih smoke testova (roditeljska sesija 2026-12-25, ista grana, [[06-production/build-23/K1-ocjena-i-tehnika|K1-ocjena-i-tehnika]] § (d2)):** `season_home` (Pip „na nogama" u trenutku predaje, veo praćen svaki frejm), `fix_tel6` (ton zvuka kad krene, granice brzine po izmjerenoj sporosti laptopa), `boost_missing_to_camp` (shake gledan u trenutku pritiska, dupli tap u istom frejmu), `field_harvest` (tap u istom frejmu, let novčića praćen svaki frejm, „run" tek poslije berbe) i `level_path` (hub po stanju, duži rokovi) čekaju stanje, ne vrijeme; katalog #115 § Druga runda. Svih 8 (i `home_tab_news`, `season_sync`, `field_ready_cue`) prolazi pod stvarnim opterećenjem, 5 novih i uz `-FrameDelayMs 80`; A/B: svaki pada na ubačenoj grešci u igri. Mijenjani samo testovi.
- **Build 23 · G2 / G3 / G4 dnevni pokloni (vlasnik 2026-12-24, paralelna sesija; grana `claude/daily-streak-b30d57`, [[G2-G4-dnevni-pokloni]]):**
  - **G2 niz dana:** dnevni poklon raste kroz 7 dana (75 / 80 / 85 / 90 / 100 / 110 / 150 C, 5–8 sjemena, 7. dan rijetke otključane vrste aktivne sezone). Propušten dan niz samo zaustavi; poslije 7. dana opet dan 1. Prozor poklona ima traku od 7 dana; „Tomorrow: Day N“ zamijenio „Back in Nh“ (bez odbrojavanja), a u njegovoj traci je današnji dan s kvačicom i sutrašnji istaknut.
  - **G4 Pipov poklon:** Pip na Home polju jednom dnevno drži malu lavanda kutiju u oblačiću; prvi tap na Pipa (ili kutiju) → `binky`, 20 C + 1 sjeme rasipanjem do brojača, oblačić „A gift from Pip!“. Tab Home ima tačku dok poklon čeka (razlog `pip_gift`). Uz desni rub polja oblačić prelazi lijevo od glave (ne izlazi s ekrana, ne pokriva Looks).
  - **G3 „Pip te čeka“:** poslije 3+ dana pauze Pip drži zlatnu kutiju; tap → `greet` + prozor „Welcome back!“ · „Pip saved this for you“ (glava Pipa) s 150 C + 6 rijetkih sjemena. Jednom po pauzi, ne ističe, taj dan zamjenjuje mali poklon.
  - Kod: novi `DailyGiftDomain` (save ključ `daily_gift`, stari save kreće od dana 1, zadnji viđeni dan = zadnji otvoreni sanduk), `DailyStreakStrip`, `PipGiftBubble`; `game_state.gd` mijenjan samo uz linije dnevnog sanduka (merge s G1). Testovi: GUT `test_daily_gift`, `test_home_news`; smoke `daily_gift_smoke` (pravi dodir), `home_tab_news_smoke`, `field_pip_tap_smoke`. Simulator ekonomije: niz + Pip (`MM_SIM_GIFT=flat` = staro). Dev skripta slika `daily_gift_capture.gd` (3 omjera, van ekrana).
  - Rezultati: GUT 306 / 306; pun `smoke-all -CleanSave -Workers 2` 131 / 141 uz 8–14 tuđih Godot procesa, sami 7 / 10 od palih; ostala 3 (`field_ready_cue`, `level_path`, `season_home`) vremenska — prva dva padaju isto na 6ebfd5f (A/B, dopuna [[greske-katalog]] #95). Sim A/B (`MM_SIM_GIFT=flat` vs niz + Pip): average / skilled do ciljeva 0–3 dana ranije, casual 2–13 dana. Slike na 3 omjera u `build-23/G2-G4-dnevni-pokloni-slike/` (ne commitaju se).
  - [[greske-katalog]] #111 (bivši #109): `--import` u svježem worktreeu visi jer AdMob plugin skida binarne fajlove — prvo kopirati `addons/admob/*/bin` iz glavnog checkouta.


- **Build 23 · male stavke B9 / F4 / C3 / B15 (grana `claude/small-polish-0d1dcf`, čeka spajanje; [[male-stavke]]):**
  - **B9:** poruka sjemena u runu („[sjeme] +1 Ime") dobije zlatni natpis „New seed!" kad igrač prvi put nađe tu vrstu (nije još u Journalu; staza i grm), 2,2 s, zvuk `discover`.
  - **F4:** broj coina u headeru se odbroji naviše (0,25–0,6 s, ease-out, ikona 1 → 1,08 → 1); potrošnja i Reduce motion skoče. FPS A/B: +0,07–0,36 ms po frejmu.
  - **C3:** crvena tačka na tabu Arena kad aktivna sezona ima ≥ 50 sjemenki za spajanje (P12 sistem tačaka).
  - **B15:** Endless ciljevi po sezoni 1:00 / 2:00 / 3:00 / 4:00 / 5:00 → 50 / 100 / 150 / 250 / 400 coina, jednom (ukupno 950, [[ekonomija-brojevi]]). Poruka „Goal 1:00!" u runu, pilula na lootu, lavanda pilula sljedećeg cilja na završenom Level Pathu; stari rekord se nagradi na sljedećem runu. Save ključ `season_endless_goals`.
  - GUT 301 / 301; novi smokeovi `new_seed_toast`, `hub_coin_count` (+ bench), `arena_tab_news`, `endless_goals`; `text_clip_audit` OK; cijeli smoke-all 139 / 144 (pali ponovljeni OK, osim `field_ready_cue` koji pada i prije grane na opterećenom laptopu). `greske-katalog` #114 + dopuna #108. Odluke za vlasnika u [[male-stavke]] (7, sve s preporukom „ostaviti").
- **Build 24 · Dva nova rewarded mjesta J2 (grana `claude/b24-rewarded`):** „Free coins" u Shopu · Looks (40 C po reklami, 3 dnevno, „N / 3 today" = ostalo, „Come back tomorrow") i „×2 coins" ispod Claim na sanduku Level Patha (coini ×2, cvijeće ×1, Claim čeka reklamu). U kodu, oba prekidača u `game/data/ads/rewarded_spots.json` **isključena**. Nagrada samo na odgledanu reklamu; reklama nije stigla → „No ad · Retry", bez nagrade, Claim radi. AdManager odbija isključeno mjesto (`placement_open`), dupli tap = jedna reklama. Analitika: `q_` zahtjev, `x_` nije stigla, `w_` nagrada, `o_` ponuda po mjestu u `summary` (i za Revive / dupli plijen, pa se dolazak mjeri prije uključivanja); čitač dobio sekciju „Rewarded po mjestu" s presudom (data · fix · off · chest · on, prag 70 % / 50 %, ≥ 300 zahtjeva u ≥ 7 dana). Model ekonomije: spec ubrzava besplatne sezone 24–28 % za igrača koji gleda sve → preporuka 2 × 40 i ×2 na sanducima 5–15 (lista u data fajlu). [[06-production/build-24/rewarded-mjesta|rewarded-mjesta]]

## 2026-12-24

- **Build 23 · Analitika v2 (grana `claude/analytics-v2-a41dcb`):** dnevni `summary` (coini po izvoru / namjeni, Camp, pad / prelaz L10–25, prihod reklama po mjestu iz AdMob paid eventa — dodatak ga već ima, bez izmjene), `boost_up`, `season_unlock`, T16 (`first_fail`, `guide_skip`, `consent`), `err_*` iza `ERROR_EVENTS_ENABLED = false`; zastarjeli događaji dobiju vrijeme slanja + `late` (Aptabase tiho baca starije od 24 h, katalog #109); `level_1` se više ne gubi poslije restarta (#110); `retention_forecast.py aptabase` čita CSV export. Prijedlog teksta politike i Data safety (*Crash logs*) za vlasnika. → [[06-production/build-23/analitika-v2|analitika-v2]]

- **Build 23 · G1 Daily Goals (DG-01, vlasnik 2026-12-24, grana `claude/daily-goals-7795df`, nije u masteru; [[06-production/build-23/daily-goals|daily-goals]]):** 3 dnevna zadatka iz radnji koje igra već ima + bonus kad su sva tri gotova. Domena `economy/daily_goals.gd` (izbor po danu i onome što igrač može: Arena tek poslije prvog spoja, Endless kad je otključan, berba kad polje ima izrasla mjesta, prodaja kad ima ≥ 3 viška; Revive broji run jednom; save ključ `daily_goals`, `SAVE_VERSION` isti). Kuke u `GameState`: kraj runa (poslije tutorijala), berba, Arena spoj / cvijet / combo, Trade i Sell all. Pločica „Goals“ na Home polju ispod Gifta (tri tačkice napretka, tačka dok nagrada čeka), modal „Daily goals“ (Claim po redu, bonus, „New goals tomorrow“, „Added from yesterday: +N“), claim sa zvukom `seed_pick` + `gift` i rasipanjem coina do headera kao berba. Nagrade 20 po zadatku + bonus 40 coina i 3 sjemenke aktivne sezone (100 / dan); nepokupljeno se samo doda sljedeći dan. Tab Home: razlog `goals` u `HomeNews`. Analitika `goals_open` / `goal_done` / `goals_bonus`. Pillar 2: bez odbrojavanja, niza, kazne, reklama i kupovine. Testovi: GUT `test_daily_goals` (23) + `test_home_news` (goals), smoke `daily_goals_smoke` (pravi dodir), `text_clip_audit` i `home_tab_news` dopunjeni. Katalog #112 (unutrašnja klasa i statičke funkcije), #113 (tekstura u `_draw` se oslobodi → bijeli pravougaonik).
- **Build 23 · E1 Ember Fen + D3 sezonski trofej (vlasnik 2026-12-24, grana `claude/ember-fen-trophy-34fbdf`; [[06-production/build-23/ember-fen-trofej|ember-fen-trofej]]):**
  - **E1:** Ember Fen izlazi kao 8. sezona. `LOCK_UNRELEASED_SEASONS = false` i `"soon": false` u kitu; tema za 10000 coina, osma po redu (bez izmjene cijene i reda). Shop, Home (Themes) i Camp je nude kao ostale teme. Store tekst „8 meadows · 200 levels“ je samo prijedlog u podplanu.
  - **D3:** kad svih 13 mjesta na polju sezone izraste, ispod imena sezone na polju se pojavi vijenac (novi `assets/ui/home/meadow_wreath.svg`, generator `scripts/art/meadow_wreath_gen.py`) s ★3 cvijetom sezone. „Claim 300“ jednom po sezoni (`MeadowTrophyDomain`, save `meadow_trophies`), rasipanje coina kao berba; vijenac ostaje. Kartica „Meadow complete“, tačka na kartici i na tabu Home (`HomeNews.TROPHY`) do claima. Bez tajmera i reklama — Pillar 2 OK.
  - Testovi: GUT `test_meadow_trophy` (11), cijeli GUT 289 / 289; novi `ember_fen_smoke` i `meadow_trophy_smoke` (pravi dodir); `season_unlock`, `season_home` i `home_tab_news` smokeovi prilagođeni; pun smoke-all 134 / 142 pod opterećenjem (4 prolaze sami, 4 padaju isto i na masteru). FPS: vijenac +7 draw callova (+2 poslije claima), vrijeme frejma u šumu; polje Embera u rasponu ostalih tema (`meadow_trophy_bench`). Katalog #111 (bivši #109; import u svježem worktreeju visi na AdMob downloadu).
- **Build 22 kapija poslije P15:** `release-check` → `RELEASE OK` iz `985565b` (30,9 min). GUT 278 / 278; 140 smoke testova (20 palo na kopiji vlasnikovog savea, svih 20 prošlo na čistom); 3 / 3 iz paketa; plugin PlayAppUpdate u AAB-u (dex + manifest). AAB 1.0.3 / code 22, 69,5 MB, SHA-256 `BF6078A1…`; AAB od 19:09 (`9FA4676A…`) zamijenjen. → [[06-production/build-22/upload-build-22|upload-build-22]] § 0
- **Build 22 · P15 — ažuriranje s Playa (vlasnik 2026-12-24, ide u build 22):** naš Android plugin `PlayAppUpdate` (`android-plugins/play_app_update`, Googleov `app-update:2.1.0`, AAR u `game/addons/play_app_update`) i autoload `AppUpdate`. Kad Play ima noviju verziju, na hubu se igra sačuva i otvori Googleov ekran za ažuriranje (immediate); prva 3 dana smije se zatvoriti, od 3. dana igru drži ekran „Update needed" (`BLOCK_AFTER_DAYS`); bez interneta / Playa / sideload / greška → igra radi normalno; tok u toku se nastavlja. Analitika `update_*` (samo dani). `release-check` traži plugin u AAB-u. GUT test_app_update (24), `app_update_smoke`, `text_clip_audit` s novim ekranom. [[P15-azuriranje]]; AAB od 19:09 više ne ide na Play.
- **Build 22 — novi AAB (vlasnik: „Može, napravi AAB“):** `release-check` → `RELEASE OK` iz commita `0be6f26` (P11–P14 uključeni), 69,4 MB, SHA-256 `9FA4676A…912A`. GUT 254 / 254; 21 smoke pao na kopiji vlasnikovog savea, svi prošli na čistom; 3 / 3 iz paketa. [[upload-build-22]] § 0 i release notes (470 znakova) osvježeni.
- **Build 22 — P14 (vlasnik poslije probe P13 na laptopu):** oblačić „Blooms after … cleared level“ s Home polja više ne prelazi na drugu stranicu i ne ostaje nad Campom. `NeedCoinsBubble` se gasi kad hub pauzira njegovu stranicu (isto i oblačić na kartici sezone u Campu). GUT `test_need_bubble_page_leave` (4), `field_harvest_smoke` provjerava tap → Camp. Katalog #107.
- **Build 22 — P13 (vlasnik poslije probe na laptopu, prije uploada; [[P13-pip-automerge-reflektor]]):**
  - **Pip svuda novi:** traka napretka u runu nosi `UiPip` rig u opremljenom skinu (i Sir Pip), Garderoba i portreti crtaju glavu novog dizajna. Stari jednodijelni crtež (`pip_idle` / `sniff` / `sleep`, pečeni `pip_blossom` / `pip_sky`), `PipAssets`, `PipDraw`, `CompanionSlot` i mrtav kod obrisani (katalog #105).
  - **Auto Merge ne uzima iz ruke:** izabran par prvo nišani 0,25 s (mint prsten, može se uhvatiti); uhvaćen par se odbaci i bira se drugi, upravo puštena sjemenka je 0,6 s igračeva. Let koji je krenuo i dalje se uvijek završi ([[boost-auto-merge]] pravilo 4b, katalog #104). Usput: obrisana Magnet meta u tipiziranom parametru (#106).
  - **Reflektor vodiča zaobljen** u svim lekcijama: izrez u zatamnjenju, meki sjaj i obrub istog radijusa; krug / pilula za okrugle ciljeve (Pip u runu, Nibbs, par sjemenki).
  - Testovi: GUT `test_auto_merge_hand` (6) i `test_guide_spotlight` (6); `arena_auto_merge_touch_smoke` § 6 pravim prstom; `svg_source_smoke` traži da stari crtež ne postoji; `run_progress_stones_smoke` provjerava rig na traci i više ne pada pod opterećenjem. Provjereno i iz exportovanog paketa; FPS trake isti kao prije.

## 2026-12-23

- **Build 22 — P12 (vlasnik poslije druge probe na laptopu, prije uploada; [[P12-automerge-tekst-tacke]]):**
  - **Auto Merge:** let koji je krenuo se uvijek završi spojem. Ni prst, ni ručni spoj iste vrste, ni Nibbs, ni pauza, ni skrivena stranica, ni „Back to Camp“ ga više ne prekidaju. Sjemenka u letu se ne može uhvatiti: dodir se proguta. Skrivena stranica i Camp spuste par odmah (`finish_now`). Ranije je hvatanje iste vrste poništavalo let, pa je pri brzoj igri animacija „gličovala“ u krug (katalog #102).
  - **Odsječeni repovi slova:** `clip_text` je izbačen iz cijele igre i zamijenjen s „…“ kroz `UiTextLayout.ellipsize`, uz isti raspored. Tijesni fontovi su rezali repove g, j, p, q, y na Camp chipu, u Trade traci, Journalu i drugdje (katalog #103).
  - **Lekcija Basketa** kreće tek kad picker nudi bar jedno sjeme.
  - **Tačke:** tab Home u donjem meniju ima tačku s pojasom dok na Homeu nešto čeka: Basket, Boosts, Gift, berba na polju izabrane sezone, Level Path, Looks. Journal brojač svjetluca kao tačka. Hub osvježava tačke menija jednom u sekundi. FPS: razlika je u šumu.
  - Testovi: 4 Auto Merge smokea prepisana, uz novi § 5 „brza igra“ pravim dodirom. Novi `home_tab_news_smoke` i `text_clip_audit_smoke` (88 ekrana na 4 veličine); `notify_dots_smoke` ažuriran. GUT: `test_auto_merge_flight` (5), `test_guide_basket_gate` (4), `test_home_news` (6).
- **Build 22 — P11 (vlasnik poslije probe na laptopu, prije uploada; [[P11-journal-tutorial-sezone]]):**
  - **Journal ★3 claim:** zvuk (`seed_pick` + `gift` + haptika) i isto rasipanje coina kao berba na Homeu; brojač u headeru raste dok coini stižu. Claim je ranije bio nijem: kod je tražio `/root/Sfx`, a autoload je `AudioManager` (katalog #100).
  - **Vodič:** tap na ono na šta reflektor pokazuje završi korak, bez „OK“ prije toga. Koraci s jednim ciljem (Play, cvijet, poklon, Basket, Boosts, Looks, Endless, tabovi Flowers / Arena, Mochi) nemaju Next / Got it, nego oznaku „Your turn!“ i Skip. Područja (traka tabova, lista sjemena, Trade, kartica sezone, staza nivoa) primaju tap i zadrže Next. Sell all je jedan korak na dugme i zadrži Got it. Kad igrač ode na drugu stranicu, lekcija se skloni i kasnije nastavi od istog koraka (ranije je ostajala preko druge stranice, katalog #101).
  - **Plijen po sezoni:** Camp (Seeds, Flowers, Trade, Sell all, tačke), Arena (sipanje, vreća, vrata), brojači u headeru i dnevni poklon vide samo sjeme i cvijeće aktivne sezone (polje otvoreno na Homeu). Spremište je jedno, a svaka vrsta pripada jednoj sezoni, pa stari saveovi ne trebaju migraciju. Coini su zajednički. Otključavanje sljedeće sezone i Loot Burst ostaju kao prije.
  - Testovi: `journal_claim_smoke` (zvuk, rasipanje), `guide_tap_through_smoke` (prošireno), novi `guide_touch_smoke` i `season_inventory_smoke` (pravi hub i pravi dodir), GUT `test_season_inventory` (10). Tri stara testa prilagođena novom pravilu (`camp_layout`, `camp_boost_reserve`, `seed_draw_pour`). GUT 223 i `smoke-all -CleanSave` 137 prolaze.
- **Build 22 — kapija (release-check) poslije spajanja Auto Mergea:** laptop je bio stalno na punom CPU-u (vlasnikov rad), pa su testovi s rokom padali.
  - `fix_tel6_smoke`: zagrijavanje run / loot scene čeka do 60 s (bilo 25 s). A/B prije i poslije spajanja: isto vrijeme (23–26 s pod opterećenjem), spajanje nije ništa usporilo. Katalog #95.
  - **Ispravka u igri (#99):** kad se Reduce motion uključi baš dok spreman ★3 cvijet na Home polju radi kratku igru, cvijet je ostajao nagnut do 5°. `SeasonFieldFlower.settle_ready_cue()` sad primijeni transformaciju. `field_ready_cue_smoke` to provjerava deterministički (bez ispravke pada svaki put).
  - `field_harvest_smoke`: čekanje da izdanci izrastu najviše 10 s (bilo 4 s); padao je i bez izmjena (A/B).
  - Vodič za upload: Auto Merge u release notes (494 znaka) i 9 redova za probu na telefonu (17–25).

## 2026-12-22

- **Build 22 — P8 ciklus 2: puni upgrade trake napretka (izmjena 14):**
  - Vlasnik je odobrio smjer (Pip skače po kamenovima) i tražio ciklus 2. Header s naljepnicama ostaje.
  - Pip je 1,5× veći, ima tamni obrub (shader) i meku sjenu na tlu. Iza trake je tamni pojas bez ivica (do 40 %), koji se gasi prije lijeve staze.
  - Kamenovi su topli riječni (pijesak / taupe / sivo-smeđi), s odsjajem, pjegama i busenom trave. Pređeni kamen dobije jastučić mahovine s cvjetićem (pop). Trenutni kamen ima topli sjaj (pred kraj breskvast), a dalji kamenovi su prigušeni.
  - Cvijet raste kroz sve faze: sjeme → klica → listići → pupoljak → otvara se → pun cvijet. Svaki prelaz ima pop i iskrice, i to poslije doskoka.
  - Skok: priprema, luk s nagibom, squash/stretch, kamen se zanjiše, prašina. Između skokova Pip diše, trepće i mrda ušima (sve u shaderu). Na kraju Pip skoči do cvijeta, cvijet procvjeta, latice i iskrice se rasprše i pojavi se zlatni prsten.
  - Reduce motion: shaderi stoje, Pip se mekim fadeom premjesti, a faze i kraj se samo zamijene.
  - Sva umjetnost se nacrta jednom u atlas (`SubViewport`, UPDATE_ONCE); po frejmu se crtaju samo sprajtovi. FPS: ≤ +0,15 ms (medijan) naspram stare trake u dva mjerenja, što je jeftinije od ciklusa 1.
  - `run_progress_stones_smoke` je prepisan za ciklus 2. Slike `sheet_c2_*` su u `build-22/P08-slike/` (lokalno).
  - Release notes (prva tačka) i tabela probe u `upload-build-22.md` su prilagođeni. Čeka odobrenje vlasnika prije AAB-a.
- **Build 22 — P9 priprema (bez AAB-a):**
  - Verzija 22 / 1.0.3 (tri Android preseta + `project.godot`). GUT 196/196; cijeli smoke-all na čistom saveu 129/131, a oba pala su popravljena.
  - `collection_journal_row` / `journal_claim_fx` (P6) više ne zovu autoloade imenom; zona za tap se učitava u runtimeu (`plant_frame_fit_smoke` se nije kompajlirao, katalog #46 dopuna).
  - `level_path_smoke` provjerava početak skoka prije prvog frejma (tajming pod opterećenjem, #95).
  - Uputa za upload `06-production/build-22/upload-build-22.md` (tabela probe za svih 16 izmjena, release notes 454 znaka) i `P09-release.md` (FPS svih novih animacija na jednom mjestu).
  - `release-check` čeka da vlasnik odobri izgled trake u runu (P8).
- **Build 22 — P7: jedna tačka za cijelu igru, tačka na Basketu, poruka iznad Pipa (izmjene 9–12):**
  - Nova `NotifyDot` (crvena Ø 36, rub 4, gore desno +10, diše, peach pojas preko elementa, mirna uz Reduce motion; jedan shader, bez `_process`) zamjenjuje 4 boje i 3 veličine tačaka. Mjesta: footer Camp, tab Flowers, kartica sezone (bez pojasa), Play, Upgrades, Gift, Looks, Ormar (tab slota, Mochi) i novi Basket.
  - Journal brojač ostaje brojač, ali u boji tačke i na istom sidru.
  - Traka tabova u Ormaru ima 14 px zraka, pa tačka više nije odrezana.
  - Basket: tačka kad picker nudi sjeme većeg rariteta koje igrač još nije vidio u korpi; otvaranje pickera je gasi (save `basket_seen`, opcion).
  - Poruke polja (zaključan Endless, „Endless unlocked!", toast Ormara) crtaju se iznad Pipa (z 40 naspram ≤ 32), a ispod sheetova (45).
  - Stats ostaje skriveno (odluka).
  - Novi `notify_dots_smoke`; FPS sa 7 tačaka u šumu. Pod-plan: `06-production/build-22/P07-home-tacke.md`.
- **Build 22 — boost Auto Merge (spojeno u master 2026-12-23; vlasnik izabrao build 22, prihvatio combo bez auto spoja i cijenu nivoa 4 = 5×★3 + 800 coina):**
  - 4. staza boostova po sezoni (`automerge`): svakih 8 / 6 / 4 / 2 s sam spoji jedan nasumičan par istih sjemenki u Areni. Cijena je ista kao kod ostalih staza.
  - Pravila 1–9 su u [[06-production/build-22/boost-auto-merge|boost-auto-merge]]: ne dira sjemenku u prstu, Nibbs ne jede sjemenku u letu, combo i RET-01 se ne broje, tajmer pauzira na pozadini, vodiču i popupima, stari save se čita kao nivo 0.
  - Boosts sheet je visok 1486 (4 kartice). Camp „Kept for Boosts“ čuva cvijeće i za 4. stazu. Izvještaj: [[06-production/build-22/boost-auto-merge-izvjestaj|boost-auto-merge-izvjestaj]].
  - Bug-hunt (grana `claude/frosty-mayer-99740b`): 5 grešaka nađeno i ispravljeno u `merge_arena_controller.gd` — drugi prst nije štitio svoju grupu (AM-01), dodir na sjemenku u letu hvatao je sjemenku ispod (AM-02, katalog #97), slijetanje i prekid leta gurali su sjemenku u prstu (AM-03 / AM-04, #98), „Field cleared" je smanjivao sjemenku u prstu (AM-05). Novi `arena_auto_merge_bughunt_smoke` (22 slučaja), `arena_auto_merge_hub_smoke` (8, pravi hub) i GUT `test_auto_merge_bughunt` (6). Tabela: [[06-production/build-22/boost-auto-merge-bugovi|boost-auto-merge-bugovi]].
- **Build 22 — P8 Run HUD: naljepnice + Pip skače po kamenovima (izmjena 14, smjer D):**
  - Header: čipovi su naljepnice (level mint, coini zlatni, sjeme zelenkasto, pauza roza), debeli tamni rub, tvrda sjena i bijeli sjaj. Mjesta i veličine ostaju.
  - Traka napretka (`RunProgressRail`, novi kod): 9 kamenova umjesto cijevi. Pređeni su mint, sljedeći krem s mint rubom, a trenutni pulsira (shader).
  - Mali Pip cijelim tijelom u skinu koji igrač nosi (ili Mochi) skače s kamena na kamen: čučanj, luk sa stretchom, doskok sa squashom, kamen propadne, prašina. Jedan tween po skoku. Između skokova diše (shader).
  - Na vrhu je pupoljak koji se u zadnjih 17 % otvori u breskvast cvijet; na kraju Pip skoči do njega, cvijet poskoči i dobije mint prsten.
  - Reduce motion: meki fade umjesto skoka, bez disanja i pulsa.
  - FPS naspram stare trake: +0,23 ms mirno, +0,17 ms sa skokom svake sekunde.
  - Novi `run_progress_stones_smoke`; `run_hud_v2_smoke` prati kamenove. Slike: glavni smjer, frejmovi skoka i dvije varijante za poređenje (staza s trčanjem, maslačak; samo slike). **AAB čeka odobrenje vlasnika.** Pod-plan: `06-production/build-22/P08-hud.md`.
- **Build 22 — P3b swipe: druga traka 160 px (izmjena 3, dorada):** vlasnik: sa 120 px druga traka i dalje dolazi prelako, a 200 px (prije build 21 P9) je bilo predugo. `CHAIN_PX` 120 → **160 px** (≈ 1,0 cm; lijeva → desna u jednom potezu ≈ 1,4 cm). Prva traka (50 px) i pravilo „prst se mora još pomaknuti poslije slijetanja“ ostaju. Bench: spor potez 1,2–1,3 cm sada daje jednu traku (ranije dvije), 1,5 cm i duži i dalje dvije. `run_lane_swipe_smoke` traži vrijednost strogo između 120 i 200; bench ima tri nova poteza u toj zoni. Pod-plan: `06-production/build-22/P03-swipe-tap.md` § P3b.
- **Build 22 — P6 Journal bez skrola · ★3 claim (izmjene 8, 16):**
  - Ulazak u Journal uvijek počinje od vrha (`scroll = 0`), pa je sezona na vrhu cijela na ekranu. NEW oznaka, tekst i zvuk ostaju. Izbačen je skrol do novog cvijeta.
  - ★3 cvijet u Albumu daje jednom 30 / 60 / 120 coina (po rijetkosti) tapom na kristal (`claim_journal_t3`, save ključ `journal_t3_claimed`; stari save: svaki ★3 je odmah spreman). Tekst reda: „Tap the crystal for N coins!“.
  - Dok nagrada čeka: zlatni sjaj, prsten, iskrice (jedan shader), oznaka „Tap!“ i titranje cvijeta. Tap: prsten se širi, iskre lete, 5 coina leti do brojača u headeru. Reduce motion: mirna zlatna ivica i jedan coin.
  - Brojač Journala broji NEW i spremne nagrade. Journal lista skrola prstom i preko kristala (`TouchScroller`).
  - FPS: 6 redova koji čekaju +0,7 ms po frejmu (ranije verzije +4 do +12 ms; `greske-katalog` #96).
  - Novi `journal_claim_smoke` (pravi touch) i `journal_claim_capture` (slike i bench). Pod-plan: `06-production/build-22/P06-journal.md`.
- **Build 22 — P5 pickupi preko Pipa · Revive čuva gornju polovicu (izmjene 13, 15):**
  - Pri skupljanju se pickup (coin, sjeme, cvijet) crta preko cijelog Pipa: `PickupFx` je na z 40 i nijedan sloj nije ispod Pipa. Na stazi pickupi ostaju ispod.
  - Pri padu se pamti sve iznad granice (`snapshot_revive_world`): prepreke s izgledom i parom, coini, sjeme i grm. Poslije Revive se vraćaju na isto mjesto (`restore_revive_world`), a donji dio je prazan.
  - Granica je pola ekrana. Ide više ako bi predmet stigao do Pipa za < 1 s uz ubrzanje (`revive_keep_y`, `revive_distance`).
  - Snapshot je samo u memoriji (`GameState.revive_world`), ne u saveu.
  - `run_pickups_smoke` provjerava z naspram cijelog Pipa. `run_revive_resume_smoke` provjerava gornji dio (isto mjesto i izgled), prazan donji dio i ≥ 1 s do Pipa.
- **Build 22 — P4 pauza → zvuk (izmjena 2):**
  - U pauzi je treće dugme „Sound“. Otvara SettingsScreen samo sa sekcijom Sound (`open_sound_over`, `sound_only`): Music, Sound effects i Vibration, isti `settings.cfg`.
  - X je u traci iznad pauze. Back zatvara samo zvuk, a run ostaje na pauzi.
  - Novi `run_pause_sound_smoke` (pravi touch) i capture `run_pause_sound_capture.gd`.
- **Build 22 — P3 swipe + tap (izmjene 3, 4):**
  - Druga traka u istom potezu: `CHAIN_PX` 70 → 120, i okida tek kad se prst poslije slijetanja pomakne ≥ 16 px. Korak na čekanju je izbačen, pa prst koji stoji ne daje drugu traku.
  - Settings → Gameplay „Tap to move“ (default isključen, `settings.cfg`): tap lijevo / desno = jedna traka. Ne radi u HUD-u, vodiču, pauzi ni odbrojavanju.
  - Testovi pravim touch eventima: `run_lane_swipe_smoke` §11–§12, `settings_screen_smoke`.
- **Build 22 — P2 Shop + Camp (izmjene 1, 5, 6, 7):**
  - Shop iz menija otvara Looks (`UiShopV2.entry_tab`).
  - Camp Flowers: rezerva („Not recommended to sell“) gore, višak dolje. Izbor i prodaja (tap i držanje) idu na sljedeći čip viška; rezerva dolazi na red tek kad viška nema.
  - „Sell all“ + „+N“ s ikonom coina; modal „Sell all?“.
  - Seeds tekst bez „sell only when the bag is full“.
  - Provjera skoka u testu ide preko brojača (ne zavisi od tempa).
  - Testovi prilagođeni.
- **Build 22 — P1 Run HUD smjerovi (izmjena 14):** četiri smjera kao slike na pravom kadru runa (start / sredina / kraj / pred kraj / Endless, 16:9 i 20:9), napravljene van ekrana (`run_hud_dirs_capture.gd`, prototipi u `run_hud_dirs.gd`):
  - A — Livadska traka: tamna traka gore + vodoravna loza;
  - B — Naljepnice i loza: obojene naljepnice + kratak kolac;
  - C — Kamenčići: brojevi bez kutija + 9 kamenčića, Pip skače;
  - D = B + C (preporuka).

  Slike su u `build-22/P01-slike/` (lokalno, nisu u gitu). Čeka se izbor vlasnika.
- **Build 22 (1.0.3) — P0 plan:** vlasnik je probao build 21 na telefonu i traži 16 izmjena → [[plan-build-22a]] (P0–P9). Odluke:
  - Shop iz menija na Looks;
  - druga traka u istom potezu: `CHAIN_PX` 70 → 120, i prst se mora još micati poslije slijetanja;
  - „Tap to move“ kao prekidač u Settings, isključen po defaultu;
  - Camp: rezerva gore, višak dolje;
  - jedna crvena tačka za cijelu igru;
  - pickup u trenutku skupljanja preko cijelog Pipa;
  - Revive čisti samo donju polovicu;
  - ★3 claim tapom na cvijet (30 / 60 / 120 coina);
  - Stats ostaje skriven do potvrde reklama;
  - Run HUD: 3 smjera kao slike, vlasnik bira.

  Stari [[plan-build-22]] je backlog za build 23+. `scope-i-granice` i CHECKPOINT ažurirani.
- **Build 21 — P13 izdanje 1.0.2 (code 21): RELEASE OK + ADS OK, AAB spreman za upload:**
  - **Verzija:** 21 / 1.0.2 u tri Android preseta i u `project.godot`.
  - **Kapija:** `release-check.ps1` je prvi put pala (`RELEASE BLOCKED`) na 3 testa s mjerenjem vremena. Sami prolaze; pod opterećenjem laptopa padaju (`greske-katalog` #95). Pali testovi se sad ponavljaju s jednim radnikom, a nijedan se ne preskače. Drugi put: GUT 196/196, smoke 120/127 + ponavljanje 7/7 na čistom saveu, 3/3 iz paketa, AAB 69,4 MB → **RELEASE OK** (27,2 min).
  - **Reklame:** `ads-emulator-check.ps1 -Rebuild` → **ADS OK** (Rewarded i Interstitial HTTP 200 s reklamom).
  - **Uputa za vlasnika** `build-21/upload-build-21.md`: AdMob testni uređaj, interni test pa „Promote release“ u produkciju, release notes (459 znakova), šta probati na telefonu, simboli.
  - **Dnevnik:** red za code 21 čeka pod „Sljedeći“ u `play-uploads` dok AAB ne bude uploadan.
  - **Build 22:** robusniji testovi s mjerenjem vremena i zastoj šestog tapa berbe → `plan-build-22`.
  - Pod-plan `build-21/P13-release.md`.
- **Build 21 — P10 novi Camp (10b + g4 + T13), bez CD paketa:** Flowers je podijeljen na **Recommended to sell** (višak) i **Not recommended to sell** (rezerva: sljedeći nivo boostova svih otključanih sezona + ★3 za sljedeću sezonu). Podjela je po komadima: ista vrsta može biti u obje sekcije, a tap na donji čip dok gore ima viška prebaci izbor gore uz kratak skok. Seeds ima zaglavlje „Not recommended to sell“. Crvena tačka i breskvasto svjetlucanje (shader) su na tabu Flowers, a tačka na Campu u footeru gori samo za **novi** višak (save `camp_flowers_seen`); s Reduce motion ostaje samo tačka. **Sell all extra** ima potvrdu sa zbirom i let novčića i nikad ne dira rezervu ni Seeds. Nova lekcija `camp_sell`, novi tekst `camp_seeds`. Logika je u novom `FlowerExtraDomain`. GUT 196 / 196, novi `camp_sell_sections_smoke`, 9 starih testova prilagođeno. A/B FPS: tačka košta +0,1–0,25 ms, a držanje Trade na cvijetu je brže (10,5 → 7,5 ms). Slike za vlasnika su u `build-21/P10-slike/` (nisu u gitu). P13 čeka vlasnikov pogled.
- **Build 21 — P12 završni pregled (bez novog Campa):** GUT 184 / 184; cijeli smoke-all 126 / 126 (`level_path_smoke` padne samo pod opterećenjem, sam prolazi); 6 testova iz exportovanog paketa OK; screen-matrix na 6 omjera, sa novim snimkom Ormara. Matrica je našla bug: „Mochi" je izlazio iz pilule; sad je širina po imenu, uz provjeru u `companion_picker_smoke`. A/B FPS Arene i Ormara (prije / poslije P11) je u šumu. T13 (lekcije novog Campa) čeka P10 / CD zip.
- **Build 21 — P11 brze dorade (10g):**
  - **Mochi se opet bira**: pilule Pip | Mochi u Ormaru, izbor se sprema odmah; zaključan Mochi pokaže kako se otključa; mint tačka dok novog Mochija nisi vidio.
  - **Pip na polju reaguje na tap**: hihot → skok → duri se → padne u nesvijest (prozor 3 s); spava → probudi se. Spreman cvijet ispod prsta ima prednost.
  - **Settings → „Rate Merge Meadow“**: Play Store aplikacija, rezerva web.
  - **Pip u Areni gleda sjemenku koju vučeš** (najviše 10× u s, ne s Reduce motion).
  - **Nekupljen Blossom / Sky u Ormaru vodi u Shop na svoju karticu** (ranije samo Sir Pip).
  - Uz to iz analize tutorijala:
    - T14: lekcija Campa pokazuje Arenu samo kad su vrata otvorena;
    - T15: kartica vodiča za Mochija u Ormaru.
  - Novi `companion_picker_smoke`, `field_pip_tap_smoke`; dopune `settings_screen_smoke`, `arena_session_end_smoke`, `guide_smoke`.
- **Build 21 — P9b nastavak poslije Revive (10k, pitanje vlasnika):** poslije reklame Pip ustane (`revive_getup`), odbrojavanje 3-2-1 s isključenim prstom, pa **ubrzanje 0,4 → puna brzina pri padu za 2,5 s** (svijet × k: sat levela i put idu sporije, pa cilj i Endless rekord ostaju tačni), bez novih prepreka dok traje ubrzanje (redoslijed slučajnih brojeva isti), `run_go` zvuk na kraju pripreme; aplikacija u pozadini tokom runa = pauza; korak odbrojavanja ograničen na 0,1 s (zastoj poslije reklame ne pojede broj). Ranije: odmah puna brzina, bez pripreme. Novi `run_revive_resume_smoke` (level, cilj poslije Revive, Endless, pauza usred ubrzanja, drugi pad bez Revive).
- **Build 21 — P9 staze (10c):** druga staza u istom smjeru uz **~120–150 px** povlačenja (bilo 370–610): `CHAIN_PX` 200 → 70, put prsta tokom skoka se broji, a korak čeka da Pip sleti i okine i kad prst stoji; prst dignut prije slijetanja = jedna staza (brz flick ostaje jedna staza); sidro poslije poteza je tačka praga, pa brzina prsta ne mijenja razmak. Bench `run_lane_swipe_bench` (+4 geste), `run_lane_swipe_smoke` § 11 (drugi korak 108 ms poslije prvog). Na telefonu provjeriti brz flick od ~3 cm koji traje duže od 170 ms (sada dvije staze).
- **Build 21 — P8 berba (10e):** ubrani cvijet postaje siv izdanak na kraju naklona (**~0,2 s** poslije tapa; ranije ~0,8 s — tek kad latice odlete), latice idu preko u svom sloju i ostaju u boji; cijela berba 0,8 s (bila 1,12 s). Pri otvaranju polja se zagrijavaju izdanak i pupoljak (★1/★2) i sivi shader, bazen rasipanja coina 24 (bio 12). Bench `field_harvest_tap_bench` (2 / 5 / 8 tapova u s, prije / poslije), novi `field_harvest_fast_tap_smoke`; `field_harvest_smoke` više ne pada zbog dev „Test seeds" vreće.
- **troskovi-launcha — projekcija prihoda ažurirana** prema trziste-analiza-2026-12: ads-only (v1 bez kupovina), ARPDAU $0.01–0.03, realno **4–8 mjeseci** do prvih ~100 USD (bilo 2–4), eCPM od januara −20–40 %, plaćene instalacije se ne isplate; tabela DAU za $0.01–0.05.

## 2026-12-21

- **Build 21 — P7 reklame (10d) + politika (g7):** reklame se oporavljaju same — ponovni pokušaj 30 s → 1 → 2 → 5 min (ranije 30 s zauvijek), povratak u igru i otvaranje plijena pokušaju odmah, pristanak (UMP) se traži ponovo ako start nije uspio (ranije reklame do restarta ugašene); na plijenu **„No ad · Retry“** je aktivno dugme i vrati se u Double / Revive čim reklama stigne; razlog greške (`http_403`, `no_fill`, `network`, `timeout`, `no_consent` …) se vidi u Your stats (+ Copy ads info) i ide u Aptabase kao `ad_fail` jednom dnevno po razlogu; filter reklama **G → PG** (odluka vlasnika 2026-12-18); politika privatnosti: Alem Šahinović, Bosnia and Herzegovina, PG rečenica, razlog kad reklama ne stigne (objava s pushom); nova `scripts/ads-emulator-check.ps1` (ADS OK / 403 / EMPTY / NONE iz logcata). GUT 184/184, smoke 15/15.
- **Plan builda 21: novi korak P9b (10k)** — šta se dešava poslije Revive reklame i nastavak runa (priprema, ubrzanje do brzine pri sudaru, sigurna zona), po zahtjevu vlasnika.
- **Build 21 — P6 bez Practice runova (10i) + popravke tutorijala (10h):** novi igrač odmah igra **Level 1** (natpis „Level 1“, Level Path ide na 2 kad ga pređe); sve lekcije Practice runova ostaju u Levelu 1 (vlasnik: „izbaci practice, ostavi tutorijal na prvom lvlu“) — Swipe, Dodge!, Grab coins, Collect seeds, Bushes, Reach the gate, zagarantovano sjeme na 30 s; **mirni početak** samo u prvom runu: prepreke od 8 s, prva 3 reda bez parova. `tutorial_done` = kraj prvog runa (pređen ili ne); nova prekretnica `level_1` (stare instalacije je ne šalju naknadno). Stari save u Practiceu → Level 1, ništa se ne gubi. **Nibbs spava dok igrač ne spoji prvo sjeme** (sipanje ga ne budi; prvi spoj ga probudi, oblačić „Nibbs is awake — a T3 freezes him 1s.“); lekcije Arene: pour → merge → Grow → Nibbs. **Prva runda Arene traži 8 sjemenki** (poslije prvog spoja 50). Plijen: „Next level“ je glavno dugme dok igrač nije spajao, osim kad plijen otvara Arenu („To Camp“). **Tap na osvijetljeni cilj u lekciji radi** (prolazi do dugmeta i završi korak; miš i prst). Home: `home_play` 2 kartice (Pages, Play) umjesto 7, pa po jedna kartica kad stvar postane bitna (poklon, korpa, Boosts, Ormar, Endless), najviše jedna u 45 s; stari igrači ih ne dobiju. Zaključan poklon → „Unlocks after your first run“. Jedno ime: **Nibbs**. Vodič čeka dok je otvoren Googleov prozor za pristanak. Testovi: novi `arena_first_merge_smoke` (pravi Muncher), `guide_tap_through_smoke`; `tutorial_flow_smoke` prepisan; GUT 175/175.
- **Uzrok „nema reklama“ pronađen:** `06-production/analiza-reklame-2026-12-21.md`. Obje AdMob jedinice (Nagrađeni `7270218917`, Međuprostorni `1774736691`) imaju označeno „Partnersko licitiranje“ → Google svaki zahtjev iz igre odbije s HTTP 403 i ne broji ga (AdMob: 0 zahtjeva za cijelo vrijeme). Dokaz: AdMob konzola + logcat build 20 na emulatoru (`mads/gma` → 403). Ranija procjena „no fill“ ispravljena. Popravka u `plan-fix-tel-10` § 10d (nove jedinice bez kvačice, novi ID-evi u buildu 21, provjera na emulatoru `ads-emulator-check.ps1`, `ad_fail` s HTTP kodom, razmak ponovnog pokušaja); `greske-katalog` #93; upozorenje u `admob-setup`.
- **Nove AdMob jedinice (standardne, bez partnerskog licitiranja):** Rewarded direct `…/7206790065`, Interstitial direct `…/7733403673`; upisane u `monetization_config.gd` (ide u build 21). Stare `…/7270218917` i `…/1774736691` ostaju u AdMobu pod „Partnersko licitiranje“.
- **Build 21 — P5 analiza tutorijala (10h):** izvještaj `06-production/build-21/analiza-tutorijala.md` — put novog igrača danas, kritika (Practice runovi, 7 Home kartica zaredom, tap u lekciji ne radi, Arena traži 50 sjemenki, Muncher jede za vrijeme lekcije „Merge“, dva imena za istog lika), mjere i lista popravki T1–T16 (P6 / P12 / build 22; T16 analitika odustajanja upisana u `plan-build-22.md`). Pod-plan: `06-production/build-21/P05-10h-tutorijal-analiza.md`.
- **Build 21 — P4 težina levela 1–15 (10j):** Level 1 je težak kao dosadašnji Level 5 (brzina ×1.14, 16 redova prepreka u minuti, parovi 10,6 %); 1–15 raspoređeni ravnomjerno do starog 15; pickupa u minuti isto; 16+ i Endless isto (`levels.json` ciklus 1c). `economy_balance_smoke` provjerava novi L1 i L15. Sim: prolaz L1 casual 89 → 80 %, do L15 casual +8 min igre, average +1,6, skilled +0,7. Testovi: economy_balance, levels25, levels_endless, run_hud_v2, GUT 171/171. Pod-plan: `06-production/build-21/P04-10j-tezina.md`.
- **Build 21 — P3 polje raste od pređenih levela (10a):** Home polje se pomjera samo kad je level pređen ili je Endless trajao 2+ min (najviše jednom po runu, i kroz Revive); sat (2 h po koraku) ostaje. Mjehurić „Blooms after 2 cleared levels · or …“, vodič „… 2 cleared levels or 2 min in Endless“, na plijenu poslije pada „Fields grow only from cleared levels“ kad izdanak čeka. Novi `field_run_gate_smoke` (pao na starom kodu), GUT 171/171. Sim: prihod polja casual 26k → 2,5k po putovanju (bio je od padova), Amber casual +10 d, average +1–2 d, skilled isto. Pod-plan: `06-production/build-21/P03-10a-polje.md`.
- **Build 21 — P2 hitne tehničke popravke (10f):** igra se Androidu prijavljuje kao igra (`app_category=2`), Auto Backup uključen, dev skripte van AAB-a; save se piše bez brisanja živog fajla i učitava redom živi → `.tmp` → `.bak`; nečitljiv save se skloni u `player_save.corrupt-*.json`, igra kreće iznova i SNIMA, a hub jednom pokaže „Sorry! Your saved progress couldn't be read…“; kapija provjerava kategoriju, backup i dev skripte; `scripts/symbols-trim.ps1` za simbole rušenja; 8 Camp/Home smokeova ne zavisi od vlasnikovog savea. GUT 170/170, novi `save_lost_notice_smoke`. Pod-plan: `06-production/build-21/P02-10f-hitno.md`.
- **Build 21 — P1 CD brief za Camp:** `04-experience/design-drafts/camp-sell-cd-brief.md` — Flowers na Recommended / Not recommended to sell (vrsta s viškom u obje sekcije), Seeds jedno zaglavlje, crvena tačka + svjetlucanje (tab Flowers, Camp u donjem meniju), „Sell all extra“ s potvrdom; prompt za Claude Design u §8. Implementacija u P10 kad stigne zip.
- **Build 21 — P0 osnova:** sav dosadašnji rad za build 21 (jedan ekran pri pokretanju, 3D ikona, znak „spreman“ na polju, Next level / Play again, nove AdMob jedinice, 5 testova na čistom saveu) prošao GUT 165/165 i smoke testove (108/117 dok je laptop bio na 100 % CPU; 9 palih su mjerenja vremena, 5 prošlo u ponovnom krugu, 4 se ponavljaju u P12) i commitan kao jedna cjelina. Pod-plan: `06-production/build-21/P00-osnova.md`.
- **Glavni plan builda 21:** `06-production/plan-build-21.md` — vlasnik prihvatio sve preporuke iz plan-fix-tel-10 (pitanja 1–11); novo: pregled i popravke tutorijala (10h), bez 2 Practice runa (10i), težina Level 1 = stari Level 5, 1–15 preraspoređeno (10j). Build vodi jedna sesija, korak po korak (P0–P13), svaki s pod-planom u `06-production/build-21/`. Scope: red u `scope-i-granice`.

## 2026-12-17

- **🎉 Merge Meadow je objavljen na Google Playu** (build 20, 1.0.1, produkcija, 177 zemalja + ostatak svijeta): https://play.google.com/store/apps/details?id=com.mergemeadow.game — pregled trajao ~6 dana (poslano 2026-12-11). Na stranici: PEGI 3, „Contains ads“, 8 screenshotova, stari opis.
- **Play listing paket B uživo** (isti dan, pregled par sati): naslov „Merge Meadow: Cozy Flower Run“, novi kratki i puni opis, 3D ikona, 7 screenshotova (bez 05 „140 levels“).
- **AdMob povezan s Google Playom** (`com.mergemeadow.game`), pregled aplikacije u toku; **Aptabase** Release prima događaje; testeri skinuti s lista testiranja. Sljedeće: build 21 s 3D ikonom u igri.
- **Ekran pri pokretanju (za build 21):** umjesto dva ekrana (taman Androidov s odrezanim Pipom, pa Godotov) sada je jedan: krem pozadina i okrugla 3D značka, dok se igra ne učita, i u tamnom modu na Androidu ≤ 11. Oštra xxxhdpi slika, a export pada ako je nema (`greske-katalog` #90). Verzija još nije podignuta, jer vlasnik dodaje sitnice.
- **Home polje (za build 21):** ★3 cvijet spreman za berbu „zove“ na tap: topli sjaj iza glave diše, 3 iskrice trepere, a svakih ~4 s cvijet kratko zaigra (±5°). Samo dok polje prima tapove; berba ga gasi odmah. Sjaj i iskrice animira GPU (shader); prva verzija iz GDScripta je koštala 0,5 ms po frejmu za 13 cvjetova, sada je oko +6 µs po cvijetu. Reduce motion: mirna slika. Test `field_ready_cue_smoke`.
- **Testovi na čistom saveu:** 5 starih testova (`arena_pour_light`, `arena_round_cap`, `arena_nav_lock`, `fixes_1016`, `levels_endless`) padalo je samo sa `-CleanSave` — razvojna test-vreća se bez savea ubaci tek pri otvaranju Arene, a Frost Orchard je zaključan. Testovi sada drže svoju vreću i otključaju svoju sezonu (`greske-katalog` #91); igra nije mijenjana.
- **Plan FIX-TEL-10 (za build 21, nije implementirano):** polje raste samo od pređenog levela ili 2+ min Endlessa; Camp Flowers podijeljen na Recommended / Not recommended to sell + crvena tačka i svjetlucanje; run — druga staza u istom smjeru uz malo povlačenja. Dopuna 2026-12-18: 10d reklame (build 20 ima prave AdMob jedinice i app-ads.txt; „No ad now“ poslije tapa = Google još ne šalje reklame novoj aplikaciji; popravke: ponovni pokušaj pristanka, živo dugme, dijagnostika, Aptabase razlog) i 10e glatka berba na polju (siv izdanak se danas pojavi tek 0,8 s poslije tapa). Rad kreće 2026-12-21. Detalji: `plan-fix-tel-10.md`.
- **Kraj runa (za build 21):** dugme za novi run piše „Next level“ (bilo „Continue“), a poslije zadnjeg levela sezone (25) „Play again“; pad i Endless i dalje „Retry“, tutorijal „Continue“. Test `loot_next_level_smoke`.
- **Analiza „šta ostaje poslije builda 21“ (2026-12-18):** `06-production/analiza-poslije-builda-21.md` — četiri analize (posao, dokumentacija, kod/tehnika, ideje) i lična provjera u kodu i AAB-u builda 20. Hitno a van plana: aplikacija prijavljena Androidu kao *accessibility* (`app_category=0`) umjesto igre, rupa u snimanju savea (brisanje prije preimenovanja), pokvaren save šuti, dev skripte (~1 MB) u Play paketu, simboli za rušenja nisu uploadovani; Auto Backup isključen. Rokovi: DG-01 ~7.1., Featuring ~sredina januara, Indie Corner ~25.2., API 37 do avg. 2027. 86 ideja čeka (provjereno u kodu; Mochi picker nestao, Pipove tap reakcije neuvezane, svi zvukovi generisani), 17 namjerno odbačenih samo nabrojano.
- **Build 21 dopunjen, ostalo zabilježeno (2026-12-18):** vlasnik: „Daj hitne stvari odmah da planiramo za build 21, kao i stvari koje ti ne bi uzele puno vremena … ostalo sve zabilježi za sljedeći build“. `plan-fix-tel-10.md` dobio **10f** (kategorija Game, rupa u snimanju savea, pokvaren save ne šuti, Auto Backup, dev skripte van AAB-a, simboli za rušenja, 8 testova neovisnih o saveu, higijena) i **10g** (Mochi se opet bira, Pip reaguje na tap na polju, dugme Rate, Sell all extra uz 10b, Pip u Areni gleda sjemenku, Ormar → Shop, ime i država u politici privatnosti) + pitanja 8–11. Novi `06-production/plan-build-22.md`: build 22 (zadržavanje i ocjena), build 23 (Ember Fen + Featuring), februar, kasnije (34), v2 (23), tehnika, posao vlasnika, dokumentacija, iOS.

## 2026-12-11

- **Build 20 poslan na pregled za produkciju** (Data safety + Analitika; upravljano objavljivanje ostalo isključeno jer ne radi za prvo objavljivanje, pa igra izlazi sama po odobrenju) — `06-production/play-uploads.md`. Nove promjene listinga (3D ikona, paket B) čekaju neposlane dok build 20 ne izađe, jer novo slanje vraća aplikaciju na kraj reda za pregled.
- **Store listing paket B** (ASO): naslov „Merge Meadow: Cozy Flower Run", novi kratki i puni opis bez zvjezdica, provjeren u kodu — `06-production/store-listing-en.md`, `play-listing-paste.txt`.
- **Nova 3D ikona** (zahtjev vlasnika): Pip s kristalnim božurom, renderovan iz koda na GPU-u (`scripts/art/pip_icon_3d.py` + `.glsl`), zlatni sat pozadina, krupni kadar; Play 512, adaptivni slojevi, mono za teme i splash značka (bijeli prsten) — izvještaj `04-experience/design-drafts/ikona-3d-izvjestaj.md`. Stari 2D master ostaje u `marketing/store/design/source/icon/`. U igri od builda 21.

## 2026-12-10

- **FIX-TEL-9 — grm, staze, polje, Camp, sitnice** (plan `06-production/plan-fix-tel-9.md` + 9a–9f, izvještaj `06-production/telefon-playtest-1210-izvjestaj.md`):
  - 9a **grm pokazuje nagradu**: vrsta sjemena se bira pri spawnu (korpa ×2 ostaje), iz grma viri T2 cvijet te vrste (2 sjemena = 2 cvijeta), coini nacrtani tačno (1–5); 56 sezonskih SVG-ova (8 sezona × 3 oblika × prednji/zadnji + list, `scripts/art/run_bush_gen.py`), flip i blaga nijansa po grmu; isti crtež leti u brojač; teksture u pozadini (#87).
  - 9b **brže skakanje po stazama**: potez se okida tokom prevlačenja (prag → pomak 66–351 ms → ≤ 1 frejm), sidro po prstu, cik-cak i drugi potez odmah, provjera putanje za grm / pickup pri brzom prelazu.
  - 9c **polje bez stropova** (#85): coini svaki put kad izraste, sjeme 60 % najviše jednom dnevno po mjestu; Pip hoda do tapnutog cvijeta po x i y kroz prolaze, s perspektivom (zadnji red 0,58, srednji 0,75, prednji 0,90) i redoslijedom crtanja po dubini.
  - 9d **boost bez resursa → Camp**: poslije trzaja hub ode u Camp na pravi tab, cvijet koji fali dobije roza prsten (blinka), trzaj i oblačić „Need N more …"; coini — isto na coin čipu gore; cvijeta nema → privremeni „duh" čip „Not in your Camp · 0 / N" s uputom; nikad Shop.
  - 9e **Camp čuva cvijeće za boostove**: sljedeći nivo Magneta / Loot Boosta / Twin Seedsa rezerviše cvijeće kao sezona (katanac, pod pri držanju, „Magnet needs 2 more of these", kombinacije sa sezonom); bedž „Kept · 3 / 5" se opet vidi (#86).
  - 9f ~~korpa +10 %~~ (zamijenjeno 9g); slider zvuka hvata dodir prije GUI-ja (tap postavi vrijednost, #88); album bez natpisa „T3".
  - 9g **korpa: +20 % samo za izabrano sjeme** (odluka vlasnika; ostala sjemena kao bez korpe, i u grmu) — umjesto +10 % za svako sjeme i ×2 za izabranu vrstu; izbor korpe bez „N in bag", kratak podnaslov, čip „+20%" na izabranoj pločici, pločica na polju „+20%".
  - 9h **bug: revive je brojao run dvaput** — polje je raslo kao poslije 2 runa, statistika i Endless brojač dvaput; sad se isti run broji jednom (#89).
  - Build 1.0.1 (19).
- **Produkcijski pristup odobren** (Play Console, 2026-12-10) — koraci do objave i nacrt odgovora u `06-production/produkcija-prijava.md`.
- **RET-01 — analitika Aptabase** (odluka vlasnika za prvi produkcijski build): autoload `Analytics` (vlastiti klijent, red neposlanih događaja u `user://analytics.json`, šalje samo Android s ključem) + `AnalyticsEvents` — `day` jednom po aktivnom danu (dan od instalacije, kohorta, napredak, sažetak prethodnog dana: runovi, minute, sesije, reklame), `return_d1/2/3/7/14/30`, lijevak `tutorial_done` … `season_2` jednom po instalaciji, bez ID-a; stari save samo označi dostignuto. `AdManager.interstitial_shown`, `GameState.today_key()`. Verzija u igri iz `project.godot` (`config/version` 1.0.1 umjesto zastarjelog 0.1.0 + novi `config/version_code`); kapija na početku provjerava da se slaže s exportom i da Aptabase ključ postoji. Politika privatnosti (`privacy/index.html`) i Data safety odgovori ažurirani. Testovi: GUT `test_analytics_events` (165 / 165), `analytics_send_smoke` (pravi HTTP do lokalnog servera). Version code 20 — čeka App Key vlasnika.

## 2026-12-09

- **FIX-TEL-8 — rasipanje, raritet bojom, polje, boostovi** (plan `06-production/plan-fix-tel-8.md` + 8a–8e, izvještaj `06-production/telefon-playtest-1209b-izvjestaj.md`):
  - 8a **rasipanje nagrade** u runu: svaki novčić, sjeme i grm idu istom animacijom (zajednički `ScatterBurst`) — komadi se raspu pored Pipa i odlete u brojač; samo ilustracija (bez krem pilule i diska); poruka „+N Ime" bez diska; run halo i prstenovi po raritetu.
  - 8b **polje**: bug #83 (ubrani cvijet ne posivi — Pipovo njuškanje ubijalo tween); berba rasipa novčiće do brojača; **sjeme uz berbu** 60 %, max 6 / dan (sim).
  - 8c **dnevni sanduk**: pravi drveni sanduk u sva tri stanja na pločici koja se klikće i u „Back in Nh" popupu.
  - 8d **raritet samo bojom** (plava / ljubičasta / zlatna, `UiPalette` jedini izvor), bez zvjezdica svuda; tier se ne boji (neutralni okvir, natpis „T2/T3"); Arena čipovi po raritetu, novi krem hint prsten umjesto zlatnog.
  - 8e **redizajn** liste boostova (ikona, nivoi kao tačke, sada → poslije, dugme cijene s cvijetom u boji rariteta) i „Basket seed" (podnaslov s pravim pravilom, kartice po raritetu).
  - 8f **korpa stvarno bira vrstu** (odluka vlasnika): sjeme u korpi pada **×2** češće u runu i grmu ove sezone (`GameState.LOADOUT_TYPE_WEIGHT`, i dalje po svojoj rijetkosti), plus postojećih +5 % šanse za sjeme; Loot Burst van runa ignoriše korpu; pločica na polju „×2“, podnaslov s pravilom. Sim (zlatni tip u korpi, najgori slučaj): otključavanje Frost Orcharda −14 %, kraj besplatnog sadržaja −3…−10 % dana; ×1,5 daje skoro isto (prag T3 za sezonu), pa ostaje ×2.
  - Build 1.0.1 (18).

- **FIX-TEL-7 — Home redizajn** (plan `06-production/plan-fix-tel-7.md` + 7a–7d):
  - 7c **berba na polju**: novi domen `FieldHarvestDomain` (save `field_harvest`); tap na izrasli ★3 cvijet daje 2 / 3 / 5 coina (rijetkost 1 / 2 / 3), dnevni strop 60; ubrani cvijet je sivi ★1, pa ★2, pa ★3 — korak = 1 završen run ili 2 sata; oblačić na izdanku („Blooms after …") i na zemlji („Grow X to T3 in the Arena"); Pip dotrči; jednokratni savjet `home_pick`. Analiza: 13 mjesta, isti šablon u svih 8 sezona.
  - 7a prostor ispod kartice sezona, 7b dugme za povratak, 7d izgled dnevnog sanduka — detalji u izvještaju `06-production/telefon-playtest-1209-izvjestaj.md`.

## 2026-12-08



- **FIX-TEL-6** (plan `06-production/plan-fix-tel-6.md` + 6a–6e, izvještaj `06-production/telefon-playtest-1208-izvjestaj.md`):

  - 6a: novi `lane` zvuk (mekan „fwip", kategorija game), pitch po smjeru poteza.

  - 6b: `UiMotion` — Reduce motion za cijelu igru (odskoci, tresenje, konfete, petlje, letovi, prelazi); UiPip pauzira „expr" petlje; prekidač djeluje odmah; `reduce_motion_smoke`.

  - 6c: `SceneRouter` drži scene cijelu sesiju; `UiActivity` — pozadinska gradnja huba čeka mir; prewarm run / loot; `camp_return_bench` (katalog #78).

  - 6d: `SafeAreaHelper` preko `DisplayServer` (stari API ne postoji, katalog #79); Settings traka; `screen-matrix.ps1 -SafeTop`.

  - 6e: vodič `scripts/ui/guide/` (Guide, GuideOverlay, GuideHub) + lekcije u runu; save `guide_seen`; `guide_smoke`.

  - Version code 16.



## 2026-11-21



- **FIX-TEL-5 — prijave s telefona (build 14):**

  - Roza tačka „čeka sanduk na Level Pathu" u polju stoji na uglu Play dugmeta i na visokom telefonu (lebdjela je nasred polja; katalog #76).

  - Journal: NEW samo kad vrsta stigne do tiera koji još nije imala (katalog #77).

  - Jednokratni reset napretka pri updateu, na zahtjev vlasnika: save bez `reset_epoch` se na telefonu briše pri prvom pokretanju (`GameState.SAVE_RESET_EPOCH = 1`); nove instalacije nisu pogođene. **Poslije javne objave taj broj se ne smije dizati.**

  - Store tekst: 175 levela (bilo 140).

  - Version code 15.



## 2026-11-14



- **FIX-TEL-4 — balans i 25 levela** (plan `06-production/plan-telefon-playtest-1114.md`, izvještaj `06-production/telefon-playtest-1114-izvjestaj.md`; sve na zahtjev vlasnika):

  - **25 levela po sezoni:** `levels.json` 21–25 nastavljaju korak 16–20; `MAX_RUN_LEVEL` i `LevelPathDomain.LEVELS` = 25; `layout.json` produžen za 1030 px (kamenje 21–25, veliki sanduk i zastavica na 25); peti pojas „Blitz" (`tag_5`, `tag_5_peak`, `flag_5`). Stari save s završenim putem nastavlja od levela 21.

  - **Level najviše 2 minute** (`RunLevelLibrary.MAX_LEVEL_SEC`).

  - **Pragovi Journey sezona:** 40 / 45 / 50 (bilo 30 / 35 / 40).

  - **Sanduci Level Patha:** 10 × prvi ★2, 15 i 20 × drugi ★2, 5 i 10 × ★3; coini 200 / 400 / 600 / 1000 / 2000.

  - **Endless:** `pace_strength` 1,1 (korak težine po Paceu), `spawn_rate_mult` 1,2.

  - **Boost dugme:** boja tiera cvijeta (lavanda / zlatna), portret 96 px, „× N" iznad coina.

  - Version code 14. Simulacija ekonomije nije ponovo puštena.



## 2026-11-12



- **FIX-TEL-3 — treći krug poslije playtesta na telefonu (build 12)** (plan `06-production/plan-telefon-playtest-1112b.md`, izvještaj `06-production/telefon-playtest-1112b-izvjestaj.md`; sve na zahtjev vlasnika):

  - **Arena, štekanje pri tapu na vreću:** odgođeni save piše na disk u pozadinskoj niti (padao je 0,5 s poslije sipanja, usred leta); korpa se ne crta ponovo kad se promijeni samo broj; sjemenka pri sipanju je jedan čvor (crtež stiže u letu); rub crteža cvijeta iz generisane tabele `FlowerCropTable` (bez čitanja teksture s grafičke). Katalog #71, #72.

  - **Home:** s otvorenog Level Patha vodoravan potez mijenja stranicu huba; odlazak s Homea gasi put (povratak pokazuje polje).

  - **Journal:** sjeme pokupljeno u runu odmah upisuje ★T1 (NEW); T2 se upisuje prvim spajanjem u T2 u Areni, T3 prvim T3.

  - **Muncher:** brzina 85 → 110,5 px/s (+30 %), zaleđenost poslije T3 2 → 1 s.

  - **Ekonomija:** pragovi sezona (Journey) 22 / 26 / 30 → **30 / 35 / 40** ★3 cvjetova prethodne sezone (Themes i dalje samo coini). **Boostovi:** cijena po levelu u T3 cvjetovima sezone — 5 × prvi ★2, 10 × drugi ★2, 2 × ★3, 5 × ★3 (bilo 2 / 2 / 3 / 3 ★3); coini uz to isti (100 / 250 / 500 / 800).

  - Version code 13.

- **FIX-TEL-2 — drugi krug poslije playtesta na telefonu (build 11)** (plan `06-production/plan-telefon-playtest-1112.md`, izvještaj `06-production/telefon-playtest-1112-izvjestaj.md`; sve na zahtjev vlasnika):

  - **Run:** kontakt glavom — kolizija Pipa 56 × 92 (od vrha glave), prepreka 64 × 92 produžena prema Pipu, coin r 36; razmak redova prepreka 300 → 366 px (isti prostor za izmicanje). **Vjetar ×5:** nalet gurne stazu 50 px × (brzina / 400), najviše ×2,5, bez povratka. **Odbrojavanje 3 → 2 → 1** poslije „Keep running". **Endless: Pace svakih 10 s** (bilo 20; težina po Pace-u ista, stiže duplo brže — `ENDLESS_KEY_SEC_PER_TIER`).

  - **Home:** Basket desno ispod Boostova; Ormar — skinovi cijeli u okviru (katalog #67), katanac pun bedž u uglu iznad Pipa; Ormar / Boosts / Basket ulaze kroz `SheetSlide` (gradnja prije animacije, spor frejm ne preskače put), mreža Ormara se gradi unaprijed.

  - **Camp trejd:** 31 ms → 1,4 ms po trejdu (katalog #68), novčići kao pickupi u runu (`CoinStreamFx`).

  - **Journal:** sezona odmah zauzme punu visinu, redovi stižu jedan po jedan preko kostura „Loading…".

  - **Arena:** najviše **200 sjemenki po merge rundi** (`UiCamp.GATE_MAX`); pilula iznad vreće „N / 50" → „N / 200" (mint, puls) kad se može igrati.

  - Kapija: ispravljena putanja izolovanog GUT savea (#70). Version code 12.



## 2026-11-11



- **FIX-TEL — ispravke poslije prvog playtesta na telefonu** (plan `06-production/plan-telefon-playtest-1111.md`, izvještaj `06-production/telefon-playtest-1111-izvjestaj.md`):

  - **Skinovi, novi Pip i Nibbs u buildu:** export nije nosio sirove SVG-ove iz kojih se likovi rasterizuju (0 `.svg` u AAB-u). `SvgSource` + kopije `data/svg_src/*.svgsrc` (168), `sync-svg-src.ps1`, čuvar u `android-export.ps1`. Katalog #63.

  - **Svi omjeri ekrana:** Level Path do dna, „Looks" dolje desno, Camp lista do dna na visokim telefonima (#64). Tableti: igra ostaje portrait stupac s trakama sa strane (odluka: ukrasne strane kasnije).

  - **Dodir:** Shop skrola prstom preko kartica i dugmadi (`TouchScroller`, tap na puštanje), sjeme u Areni prati prst (#65), prsten oko coin čipa tačan (#66).

  - **Sitno:** loot ekran piše „Continue" poslije pređenog levela; kraj merge runde ima oznaku („Round over" + ishod); „Open meadow" / „Merge in Arena" imaju SVG strelicu umjesto znaka „↗"; novčići trejda iz poola.

  - **Journal:** lista se gradi u pozadini (prewarm iz huba), izlazak je ne skraćuje, novi napredak ne ruši redove; ulazak 7–20 ms → ~4 ms na laptopu (`hub_switch_bench`).

  - **Kapija prije uploada:** `scripts/release-check.ps1` (testovi na čistom saveu, testovi iz exportovanog paketa, version code, sadržaj AAB-a, lista za ručnu provjeru), `phone-like-run.ps1`, `screen-matrix.ps1`, `play-uploads.md`. Version code 11.

  - **AAB zaključan iza kapije:** `android-export.ps1 -Preset Aab` radi samo kad ga pozove `release-check.ps1`; ručno traži `-NoGate` i tada pravi `merge_meadow_UNCHECKED.aab` (ne ide na Play). Kapija na početku briše stari `merge_meadow.aab`, pa poslije pada ne ostaje build koji izgleda kao da je prošao.



## 2026-11-10



- **Playtest na telefonu** (snimak internal testa): visok ekran više nije 16:9 s crnim trakama (expand samo kad je prozor viši od 16:9, Android `edge_to_edge`, safe area u viewport px; donji red Homea prati dno na ekranu višem od 1633). Zeko u runu se pojavi i kad pozadinski SVG atlas ne završi (glavni thread + proceduralni fallback). „Play a run" na praznoj Areni ostaje u hubu (`go_to_meta_home`) — Home više ne ostane bez headera i taba. Hint „Tap Play to start" samo dok dugme stvarno kaže Play. Pečat „Kept half" ima lijevi razmak 32 (van zaobljene kape). „Basket" → „Choose" poslije 2. vođenog runa je namjerno, nije dirano. `phone_playtest_smoke`. Katalog #61, #62.



## 2026-10-29



- **STORE-CD — Play Store paket u projektu** (na zahtjev; izvještaj `04-experience/design-drafts/store-assets-izvjestaj.md`):

  - Claude Design, 3 kruga: hook **Run. Merge. Bloom.**, feature graphic svijetla (Country Bloom) i tamna (Starfall), 8 screenshotova 1080×1920 iz pravih kadrova, promo 1200×630, „hero Pip" (cijeli zec s kristalnim cvijetom, samo za marketing), nova ikona.

  - `marketing/store/`: `app-icon-512.png`, `feature-graphic.png` (+ `-dark`), `promo-1200x630.png`, `screenshots/01_…08_`; stari emulator screenshoti (07-2026) obrisani; CD izvor i pregled u `design/`.

  - **Ikona u igri:** `make_app_icons.gd` čita CD mastere (`marketing/store/design/source/icon/`) — 512 i adaptivni fg / bg / mono 1:1, 192 i splash značka izvedeni. Release AAB 68,9 MB s novom ikonom.

  - `store-listing-en.md` prepisan (7 livada, 140 levela, Endless, bez kupovina; nema više „100 levels" ni Easy / Normal / Hard), `store-screenshots.md` zatvoren, `play-console-sutra` / `play-internal-test` / `launch-prep-plan` upućuju na nove fajlove.



## 2026-10-28



- **CD-ADS — paket `design_handoff_ads_only` u igri** (na zahtjev; izvještaj `04-experience/design-drafts/ads-only-prenos-izvjestaj.md`):

  - Paket provjeren u pregledaču (Playwright): § 6.3 drži; 5 sitnica u mockovima (preklapanje u PremiumTag, prelijevanje u CoinPrice, „Seasonsaktivan“, Play / Yours na Homeu, font kupljenih stanja) — CD ih ispravio u drugoj verziji, ta je prenesena (README § Odlučeno prenumerisan).

  - **Tenda:** `UiShopV2.tab_w / tab_step / tab_x0` iz broja vidljivih tabova — 3 taba 336 (x 24 / 372 / 720), 4 taba 249 (= Shop v2).

  - **Coin cijena:** `UiCoinPrice` — S 300 / M 320 / L 360, fiksna širina u svakom stanju; potvrda = `check_confirm.svg` + traka 3 s; kupovina = mint „✓ Yours“ + prsten 0,42 s; cijene i „Need N“ kroz `UiChrome.format_count` („10,000“). Shop (`ShopBuyButton.size_key`), Home kartica teme (L), Camp (`_PriceFace` S).

  - **„Need N more coins“:** `NeedCoinsBubble` iznad dugmeta (Camp ispod), 1,6 s — zamjenjuje Shop pilulu i Home / Camp toast.

  - **„Special“:** `SpecialTag` L / M / S (#C2E2FA + zvjezdica) umjesto „Premium“ / „PREMIUM“ (Shop Sir Pip, Camp, Ormar); Home tabovi **Journey / Themes**, plavi rub teme, pilula štednje „4,200 / 10,000“. Kupljeno nenošeno: „Yours“ (bilo „Owned“).

  - **Testovi:** novi `ads_only_design_smoke`; ažurirani `coin_offers`, `iap_off`, `shop_cosmetic_buy`, `season_home`; GUT 149/149, smoke 80/83 (`arena_nav_lock`, `fixes_1016`, `levels_endless` padaju isto i prije prenosa u Linux okruženju).



## 2026-10-27



- **ADS-ONLY drugi krug — teme 10000 C, ★3 ×2, Shop header, CD brief** (na zahtjev):

  - **Cijena tema:** sve plaćene teme (Moonlit, Coral, Starfall, Ember) **10000 C** (bile 3000 / 3500) — `MonetizationConfig.PREMIUM_SEASON_COINS`. Sir Pip 3000, Merge Hint 1500, Loot Burst 1000 nepromijenjeni.

  - **★3 sjeme ×2:** `rare3_mult` ×2 u levelima i Endless ključevima, ali svaki ★3 tip ostaje rjeđi od svakog ★2 tipa — L1–7 puni ×2 (L1 0,15 → 0,30), od levela 8 i u Endlessu od 1 min ★3 = ★2 − 0,01 (L20 0,375 → 0,59); `RunBalance.BASE_RARE3` 0,12 → 0,24 (tutorijal, dnevni poklon, Loot Burst bez cilja). ★3 = 7,3 → 12,3 % sjemena u levelima, 8,8 → 13,6 % u Endlessu. `economy_balance_smoke` i dalje traži težinu ★1 > ★2 > ★3 po tipu (sad u svih 20 levela), plus ★3 ≤ 13 % u levelima, L1 ≥ 6 %.

  - **Simulacija** (`coin-ponude-simulacija.md`, drugi krug): casual Frost / Lantern / Amber 8,3 / 18,9 / 33,4 → **5,9 / 14,1 / 30,9** dana; average i skilled skoro isto. Tema 10000 za štedišu: casual 19 / average 9,0 / skilled 6,7 dana; u normalnoj igri average 41.–50. dan. Loot Burst 1000 i dalje 0 % ubrzanja.

  - **Shop header:** bez kupovina 3 taba, a pozadina se crtala za 4 pozicije (bijele pilule ispod pomjerenih tabova) → `ShopTabBar._draw` crta samo vidljive tabove.

  - **Claude Design:** izvještaj sesije `04-experience/design-drafts/ads-only-cd-izvjestaj.md` i brief po šablonu `ads-only-cd-brief.md` (Shop tenda za 3 taba, Home „Free / Premium" kad se sve kupuje coinima, coin pilule / potvrde / „Need N more coins", ljubičasta „Premium" boja, Camp kartica teme); 16 snimaka u `ads-only-ref/` (`scripts/dev/ads_only_capture.gd`).

  - **Testovi:** GUT 149/149, `economy_balance_smoke` OK, smoke 82/82; poslije ograničenja ★3 ispod ★2: GUT 149/149, balance OK, smoke 81/82 (`season_home_smoke` pao na vremenu animacije pod opterećenjem, sam prolazi).

- **v1 samo s reklamama — IAP stvari za coine (ADS-ONLY)** (na zahtjev, odluka o scopeu; BiH nije Google Play merchant zemlja; izvještaj `06-production/ads-only-coini-izvjestaj.md`). Kod je većim dijelom ušao u commit `bd3d677` (napravila ga druga sesija 2026-10-27); ovdje konačne cijene, simulacija i dokumentacija.

  - `MonetizationConfig.IAP_ENABLED = false`; `coin_price` u `IAP_PRODUCTS`, `coin_price()` / `sells_for_coins()`, `shows_paid_offer(owned, sku)`. `IAPManager.buy_with_coins` — provjere prije trošenja, `GameState._try_spend_coins`, **isti** `_grant_product` kao Play (ista save polja i otključavanje), isti signali; neuspjeli grant vraća coine. `get_price_label` bez IAP-a nikad ne vrati „€".

  - **Shop:** tabovi Seasons · Looks · Boosters (Support s Remove Ads / Starter Pack / Restore samo s IAP-om); teme, Merge Hint, Loot Burst i Sir Pip istim dugmetom kao kozmetika (coins.buy → ✓ → kupljeno), Ember dok nije u igri ne. Bez dovoljno coina: drhtaj + puls coin čipa + pilula **„Need N more coins"** (N = koliko fali) — i u Looks. **Home:** Premium tab nudi teme za coine (zlatna pilula 🪙 + cijena, blijeda kad fali, dva tapa, toast). **Camp:** kartica sljedeće teme poslije besplatnih sezona za coine (dva tapa, toast umjesto „Purchase cancelled"). **Ormar:** Sir Pip se vraća (pod velom, tap → Shop). Coin kupovina svira `coins_spend`.

  - **Cijene** (`coin_offer_sim.gd`, model iz `economy_sim.gd`, `02-design/coin-ponude-simulacija.md`): Merge Hint **1500** (casual 2,1 / average 1,5 / skilled 1,2 dana), Loot Burst **1000** (početni prijedlog 500 → casual otključa Frost Orchard 37 % ranije; 750 → 27 %; 1000 → 0 % za sve profile), Moonlit / Starfall / Sir Pip **3000**, Coral / Ember **3500** (u normalnoj igri poslije besplatnih sezona: average 37.–42. dan). `economy_balance_smoke` čuva granice.

  - **Build:** Billing plugin isključen u `project.godot` → AAB bez dozvole `com.android.vending.BILLING` (probni AAB 68,2 MB, potpisan). Povratak: plugin on + `IAP_ENABLED = true` + proizvodi u Play Consoleu.

  - **Docs:** `play-console-sutra` (odluka, Data safety bez Purchase history, IARC Digital purchases / Random items = No, § 6 i § 9 tek uz merchant, bez „Purchases in the test are free"), `store-listing-en` (bez kupovina), politika privatnosti (ova verzija nema kupovina; Billing dio ostaje uz napomenu), `scope-i-granice`, `monetizacija`, `iap-billing-setup`, `launch-prep-plan`, `ekonomija-brojevi`.

  - **Testovi:** GUT `test_coin_offers` (12: cijene, dovoljno / premalo coina, dupla trajna kupovina, Loot Burst 2× s ciljem i bez cilja, Remove Ads / Starter Pack sakriveni, Ember, IAP on odbija coin kupovinu, on/off + Play restore bez gubitka vlasništva), `test_iap_switch`, `test_iap_billing_flow` (`iap_override = 1`); smoke `coin_offers_smoke` (novi), `iap_off_smoke` (coin režim + skener teksta), Play tok u `camp_paid_card`, `camp_season_link`, `premium_pip`, `season_iap`, `shop_booster_guard`, `shop_open` kroz `iap_override = 1`; `season_home` i `settings_screen` prate režim. GUT 149/149.



## 2026-10-26



- **RET-01 — procjena i mjerenje igrača** (na zahtjev; strategija `06-production/procjena-igraca.md`):

  - **Brojač aktivnosti** (`ActivityLog`, `game/scripts/economy/activity_log.gd`): opcioni save ključ `activity` (bez SAVE_VERSION) — dani 0–30 od prvog pokretanja po lokalnom datumu (isti ključ kao dnevni poklon), sesije (povratak iz pozadine poslije 5 min = nova), vrijeme igre (tick 30 s, najviše 90 s po koraku — skok sata ne upisuje sate), runovi i najviši level po danu, najdalja besplatna sezona, dan tutorijala i Endlessa, prvi merge u sekundama igre; poslije dana 30 samo broj dana. Sat unazad i promjena vremenske zone ne prave duple ni negativne dane. Stari save: prvi dan iz `first_launch_unix`, raniji dani „nepoznati". Radi u release buildu, isključen u headlessu, **ništa ne šalje** (politika i Data safety isti). Na pauzu se snima i kad ništa drugo ne čeka.

  - **Ekran „Your stats"** (skriven, i u releaseu): Settings → 5 dodira na red verzije za 3 s — dan od prvog pokretanja, D1 / D3 / D7 / D14 / D30, prvih 14 dana, ukupno (sesije, minute, runovi), napredak, **Copy for the developer** → jedan red `mm1,…` za kalkulator.

  - **Protokoli:** `testiranje.md` — playtest prvog iskustva sa 5–10 nepoznatih (list za posmatrača, KPI) i closed test (ne podsjećati, statistika + anketa 15. dan ili kasnije, tumačenje malog uzorka s Wilson intervalom); `play-console-sutra.md` § 7 — poziv najavljuje anketu, poruka za kraj testa EN/BS.

  - **Odluka o analitici** za javni launch u `procjena-igraca.md` § 8 (opcije Aptabase / Firebase / GameAnalytics / bez / vlastiti endpoint) — preporuka Aptabase dnevni sažetak bez ID-a; čeka odluku.

  - **Simulator u danima** (`economy_sim.gd`): `--day-min`, `--parts`, dio C `--day-mins=10,15,25,40` (kalendarski dani do kraja besplatnog sadržaja po profilu), zid za casual (L15–20), milestone „sve besplatne sezone pređene"; izlaz `02-design/sadrzaj-trajanje-simulacija.md` — average ~64 / 47 / 27 / 18 dana, skilled ~48 / 34 / 21 / 13 (10 / 15 / 25 / 40 min dnevno), casual zapne na L15–20. Dijelovi A / A2 / B isti kao ciklus 1b.

  - **Kalkulator** `scripts/analytics/retention_forecast.py` (samo standardna biblioteka): `forecast` (kriva R(t)=a·t^-b iz D1/D7 ili najmanji kvadrati s D14/D30, DAU po danu, priliv stalan ili lansiranje s opadanjem), `scenarios`, `cohort` (redovi `mm1` sa ekrana → D1/D3/D7/D14/D30 s Wilson intervalom, lijevak, prosjeci; dan kopiranja se ne broji). `testeri-primjer.csv`, 19 unittest testova.

  - Testovi: GUT `test_activity_log` (19), `test_game_state_save_migration` (+2); smoke `activity_stats_smoke`.

  - **Provjera:** GUT 132/132, smoke 81/81 (`run_hud_v2_smoke` jednom pao pod opterećenjem dok se palio emulator, sam prolazi), `python -m unittest discover scripts/analytics` 19/19. **Release APK na emulatoru:** ekran se otvara 5 dodira (3 ne), povratak poslije 10 min = nova sesija, pauza se ne broji, podaci prežive update APK-a, Copy → „Copied"; ekran zbijen da stane na jedan screenshot.

  - **Usput nađeno (nije popravljeno):** na telefonu jedan dodir na X u Settingsu dok je otvoren Credits / „Your stats" zatvori cijeli Settings — `HubPressable` (i vjerovatno `UiClickButton`) emituje klik i na touch i na emulirani miš. Predložena zasebna sesija.

- **Telefon: jedan dodir = jedan klik** (katalog #60): Godot uz svaki dodir pošalje i emulirani miš (`DEVICE_ID_EMULATION`) prije touch-a, pa su vlastita dugmad kliktala dvaput — X u Settingsu zatvarao cijeli Settings iz Credits / „Your stats", coin kupovina u Shopu išla na jedan tap. Grana za miš sad preskače emulirani miš u `HubPressable` (sva hub dugmad, tabovi, Shop dugmad, popup dugmad), `UiClickButton`, `ShopBuyButton` (coins.short), `FieldBasketButton`, `FieldUpgradesButton`, scrimu `PopupModal`, Giftu i dim sheetova u `main_menu`, `CampStashChip`, `ArenaSeedBag`; drag: `drag_scroll` (skrol zalihe u Campu išao duplo brže) i `level_path_view` (fling). Desktop miš isti. Ne duplira (nedirano): `_Tap` u Settingsu, `HomeV3Tabs`, Play dugme, strelice, `SeasonLinkCard`, `CampStashTab`, `CampBed`, `ArenaSeedChip`, `SwipePager`, `WardrobePressable` (samo miš).

  - Test: GUT `test_touch_emulated_click` (5; sekvenca s telefona, pravi miš, čisti touch → 1 klik; na starom kodu 2).

  - **Provjera:** GUT 149/149; smoke 76/81 u paralelnom runu dok je laptop bio pod opterećenjem — 4 prolaze sami, `camp_hold_floor_smoke` povremeno pada i sam (broji prave `_process` frejmove: frejm ≥ 167 ms = jedna prodaja viška; ne prolazi kroz `_gui_input`). **Release APK na emulatoru:** Settings → Credits → X i „Your stats" → X vraćaju na Settings, X na Settingsu zatvara; toggle jedan tap = jedna promjena; coin kupovina sezone dva tapa (potvrda, pa kupljeno), premalo coina → „Need … more coins"; Upgrades pločica otvara sheet, tap na dim zatvara; tabovi huba (Shop, Album, Home, Camp, Arena) rade.



## 2026-10-23



- **Prekidač za kupovine** (na zahtjev; BiH nije Google Play merchant zemlja): `MonetizationConfig.IAP_ENABLED` (default `true`). `false` = v1 samo s reklamama — Shop samo Looks (tabovi centrirani), bez kartica sezona / boostera / supporta / Sir Pipa; Home bez Premium taba; Camp bez kartice plaćene sezone; Ormar bez Sir Pipa; Settings bez Purchases; `IAPManager` ne spaja Billing i odbija kupovinu („unavailable"). Što igrač već ima ostaje vidljivo (`shows_paid_offer`). Testovi `iap_off_smoke`, GUT `test_iap_switch`; za testove `iap_override`.



- **LAUNCH-PREP — sve za Google Play što ne traži naloge** (izvještaj `06-production/launch-prep-izvjestaj.md`, plan `launch-prep-plan.md`):

  - **Release build:** stari ravni `game/android/` (kopija zipa iz jula) obrisan i u `.gitignore`; `scripts/android-export.ps1 -Preset Debug|Apk|Aab` sam instalira build template i pravi Gradle build. Preseti: min SDK 24, **target SDK 36** (Play obavezno od 31. 8. 2026), Internet + Access network state. **Upload keystore** u `game/export_credentials/` (gitignore), lozinka u `credentials.local.md`; AAB potpisan njime (katalog #55, #56).

  - **Google Play Billing 3.3.0** u `addons/`; `IAPManager` ga nalazi po putanji (stari `ClassDB` ga nikad ne bi našao, #54), čita `product_ids` kao PackedStringArray (prava kupovina bi inače pala, #57), cijene iz `one_time_purchase_offer_details_list`; reconnect s backoffom, upit na resume, Shop se otključa na prekid / poslije 120 s, pending se ne daje dok se ne plati, „već kupljeno" vrati vlasništvo, restore čeka acknowledge, vraćeno vlasništvo = `purchase_restored` (bez „kupljeno" zvuka na startu), Android s pluginom nikad ne daje besplatno. GUT `test_iap_billing_flow` (11).

  - **AdMob (Poing 5.1.0) + UMP:** `admob_backend.gd` — pristanak (forma u EEA/UK/CH) → `MobileAds` (reklame samo za sve uzraste, G) → rewarded + interstitial unaprijed. Nagrada samo kad je odgledano. **Interstitial blago:** nikad u tutorijalu ni u sesiji u kojoj je završen, najviše 1 na 3 Retry-ja, min 3 min razmaka, Remove Ads gasi (`InterstitialPacer`; odluka korisnika). *Privacy choices* otvara UMP formu kad treba. Dev: „Consent as EU", „Reset ad consent". Test ID-evi + prazan blok PRODUCTION IDS u `monetization_config.gd` (ID-evi nisu tajne — `sigurnost.md` ažuriran). GUT `test_ad_manager` (9). Katalog #58.

  - **Politika privatnosti:** približna lokacija iz IP-a, dijagnostika, interakcije, šifrovanje u prenosu, tačan ritam interstitiala, SAD opt-out samo gdje Google poruka važi.

  - **Ikona i splash:** `make_app_icons.gd` iz Pip HUD portreta — launcher 192, adaptivna 432 (fg / bg livada / mono), store `marketing/store/app-icon-512.png`, splash značka na kremu; boot splash + Android 12 splash.

  - **Papiri:** `play-console-sutra.md` (Data safety, IARC, ciljna publika 13+, Advertising ID, 9 IAP proizvoda, closed test 12 × 14 dana + poziv EN/BS, payments profile, AdMob GDPR poruka, app-ads.txt). **BiH nije Google Play merchant zemlja** — IAP traži odluku. Šablon `06-production/app-ads/` (mora na GitHub user site).

  - **Alati:** `scripts/smoke-all.ps1` — svi smoke testovi paralelno, svaki radnik svoj APPDATA (pravi save siguran, dev prekidači na defaultu).

  - **Provjera:** GUT 107/107, smoke 79/79, AAB 68,6 MB (targetSdk 36, potpisan upload ključem); emulator: release APK bez crasha, test rewarded reklama → Revive radi. Popravljeno usput: preload reklame se ponavlja za 30 s, zahtjev usred učitavanja dobije rezultat, billing kod 3 (nema Play billinga) ne kuca svakih 60 s, export bez Gradle daemona (visio je i držao log, #59), NDK 29.0.14206865 za strip.



## 2026-10-22



- **Balans ciklus 1b — teže** (playtest „prelagano"; `balans-ciklus-1-izvjestaj` § 6c):

  - Težina levela +5: level 1 = stari level 6, 16–20 ekstrapolirano.

  - Prepreke 3× češće, svojim tokom: razmak ≥ 300 px, pickup nikad na prepreci, par uvijek ostavlja slobodnu stazu.

  - Endless kreće 60 s ispred (kao stari level ~8) i ima 3× prepreke.

  - ★3 sjeme ×1,25.

  - Simulator modelira novi tok. Prosječan igrač: L15 30 %, L20 3 %, Endless medijan 116 s (bilo 81 % / 61 % / 265 s).

  - Katanac na zaključanom Endless dugmetu je centriran u prstenu (CD koordinate su relativne prema prstenu).



- **Tutorijal (playtest „novi igrač"):** tutorijal su sad dva vođena runa (coini + sjeme, pa prva prepreka), poslije njih Level 1 s najavom, Level Path i korpa. Ranije ga je završavao tek prvi merge u Areni, a Arena traži 50 sjemenki — „Practice" na svakom runu. „To Camp" vodi u Arenu tek kad su vrata otvorena (50 sjemenki), inače u Camp; savjet za prvi spoj tada. Play na Homeu više ne ostavlja igrača bez prepreka (stari CAMP1). Stari saveovi se pomjere naprijed. Katalog #53, test `tutorial_flow_smoke`.

- **Playtest „novi igrač":** debug build je na svakom pokretanju i u Areni preskakao tutorijal i punio vreću test-sjemenkama (katalog #52). Novi dev prekidač „Test seeds: on / off" (Settings → Developer, `user://dev_flags.cfg`). Pravi save premješten u `user://backup_prije_novog_igraca_2026-10-22/` (save, settings, balance_log), igra kreće od nule.



- **Paket `design_handoff_leveli_endless` u igri** (izvještaj `design-drafts/leveli-endless-izvjestaj.md`). Brojevi težine i plijena nepromijenjeni — ovo je izgled:

  - **Pojasevi težine** Stroll 1–5 · Jog 6–10 · Dash 11–15 · Sprint 16–20: pločica na svakom kamenu Level Patha (kraj pojasa sa zvjezdicom), zastavica s imenom uz 1 / 6 / 11 / 16, pločica u LevelChipu.

  - **Run:** najava levela na startu (1,12 s, ne blokira swipe; replay „Replay"), nalet na svaku stepenicu brzine, par prepreka kao jedan predmet preko dvije staze (3 varijante × 8 livada), **cilj na kraju levela** (8 sezona) koji Pip presiječe tačno na kraju — traka pukne, luk poskoči, konfete, „Time!". Spawn se zatvara po istom pravilu (preostali put sa stepenicama brzine).

  - **Endless:** dugme zaključano (krem, prsten „N / 15", katanac; tap = tres + „Beat Level 15 to unlock Endless") / otvoreno (lavanda + prstenovi) / rekord sezone „🏆 3:12"; trenutak otključavanja poslije skoka 15 → 16 (jednom po sezoni, save `season_endless_seen`) + „Endless unlocked!"; HUD sat · Pace · Best; pilula nove stepenice; novi rekord u runu; pauza i kraj „All yours" (R5 „Endless" / „New best!", vrijeme, Pace, Best / Was).

  - **Spreman sanduk:** frejmovi closed / peek, odvojena sjena, ravna pločica sadržaja, bez „Claim".

  - **Ispravke paketa:** zastavica para bila je van okvira SVG-a (odsječena) — okvir proširen; `rgba()` boje u 12 SVG-ova Godot crta kao crno (sjena sanduka, zastavice, traka) — pretvoreno u hex + opacity (katalog #50).

  - **Uhvaćeno na snimkama:** efekti su sami kretali jer Godot uključi `_process` kad čvor uđe u stablo — traka cilja nije pucala, Endless dugme se moglo samo „otključati" (#51, straža u svakom `_process`); LevelChip je na kraju levela pokazivao sljedeći level (finish_run ga pomjeri) — čip drži level sa starta; „11 / 15" je izlazio iz dugmeta — tekst se smanji da stane. Revive u Endlessu: „New best!" / „Was" porede s rekordom sa starta runa, ne s prvim padom.

  - **FPS:** run čita trajanje levela jednom po frejmu umjesto 3 puta; efekti samo dok traju (≤ 0,25 ms po frejmu pod opterećenjem). Test `levels_endless_smoke`, bench `levels_endless_bench`, snimke `levels_endless_capture`.



## 2026-10-21



- **Balans ekonomije — ciklus 1** (izvještaj `02-design/balans-ciklus-1-izvjestaj.md`):

  - **Run:** leveli 1–20 u `data/run_levels/levels.json` (zamjenjuje `levels_1_10.json` + krivulju do 100) — svaki level duži (60 → 120 s), brži (start 400 → 520 px/s, ubrzanje 2 → 3,5 % / 15 s), više prepreka (6 → 30 %), od levela 6 **parovi** (dvije staze, treća slobodna, 4 → 30 %), više plijena po levelu.

  - **Sjeme po rijetkosti** (`RunBalance`): ★1 težina 1, ★2 0,40 → 0,60, ★3 0,12 → 0,30 (level 1 → 20) — ★3 je 3–7 % sjemena umjesto 16,7 %; isto za grm. Lanac Country Blooma 10/10/10/12/12 → 8/8/8/6/6.

  - **Endless:** bez tajmera i bez Easy / Normal / Hard — stepenica svakih 20 s (brže, gušće, više prepreka i parova, rjeđe sjeme češće), kreće kao level 2–3; plijen ostaje cijeli; rekord po sezoni (`season_endless_best`); **otključan poslije levela 15** te sezone (zaključan: prigušeno dugme + toast). Čip „Endless · m:ss", Loot ekran „Endless · m:ss" / „Best! m:ss" bez „Kept half" — privremeno do CD paketa.

  - **Cijene:** sezone 500 + 20 ★3 → Frost 2500 + 22, Lantern 4500 + 26, Amber 6500 + 30; nadogradnje 10/20/40/60 C + 2 ★3 → 100/250/500/800 C + 2/2/3/3 ★3; izgledi 120–250 → 800–2500; dnevni poklon 8 C + 3 → 75 C + 5 sjemena; Arena combo 2 (max 10/dan) → 5 (max 30); Starter Pack 100 → 1000 coina. Vrijednost cvijeća i sjemena (Trade) i Level Path nagrade nepromijenjene.

  - **Magnet** 40 + 48 × nivo → 40 + 55 × nivo: max (260 px) prvi put dohvata susjednu stazu.

  - **Alati:** `scripts/dev/economy_sim.gd` (leveli, Endless, vrijednost nadogradnji, put kroz 4 sezone × 3 profila × 3 politike, kalibracija), `RunTelemetry` → `user://balance_log.csv` (samo debug build), `economy_balance_smoke`, GUT `test_run_balance` (78/78); 20 smoke testova sada čita cijene iz podataka umjesto 500 / 20.

- **Poslije playtesta (isti dan):** odluke po preporuci (Endless poslije pređenog levela 15, Starter Pack 1000 C, magnet ostaje 40 + 55/nivo); magnet krug u runu alfa 0,6 → 0,32; pred kraj levela nema spawna koji ne bi stigao do Pipa (bio je plijen ispred Pipa kad run stane — katalog #49); Level Path: pilula „Claim" izbačena (crtala se van zone dodira — #48), dodir hvata sanduk i traku ispod, spremni sanduk skače i klima se (privremeno); CD brief dopunjen: cilj na kraju levela (A6) i spremni sanduk (C), slike e11 / e12.

- **Brief za Claude Design** `leveli-endless-cd-brief.md` — kako izgleda nova težina i Endless (pojasevi težine, najava levela, ubrzanje, par prepreka po sezoni, zaključan / otključan Endless, Endless HUD, kraj i rekord); slike `leveli-endless-ref/` (`balance_capture.gd`).



## 2026-10-20 (2)



- **Paket `design_handoff_level_path` u igri** (izvještaj `design-drafts/level-path-izvjestaj.md`):

  - **Put sezone:** Play u polju otvara skrolabilan put (4900 px, 20 kamenova, ruta i dekor iz novog recepta `kits[id].path` za 8 sezona); Pip stoji na trenutnom levelu; isto Play dugme pokreće run, lijevo „‹ Field" vraća na polje; prelaz 0,56 / 0,44 s s Pipom koji skače polje ↔ kamen.

  - **Napredak po sezoni:** `LevelPathDomain` (save `season_levels`, `season_level_rewards`); `GameState.run_level` je level aktivne sezone; uspješan run → Pip skoči na sljedeći kamen; poslije 20 „Meadow complete!" i Play ponavlja 20. Stari `run_level` prelazi na aktivnu sezonu; težina levela N ista u svim sezonama.

  - **Nagrade 5 / 10 / 15 / 20:** popup (sanduk, ★3 cvijet, 2 chipa, Claim) i let cvijeća i coina u header, brojač raste po dolasku; zaključana → toast; badge na Play u polju i na kartici sezone; „Pip" lokator.

  - **FPS:** put jednako ili brže od polja (draw −6); popup ~+1 ms dok traje. 41 SVG (39 KB bez C2PA). Test `level_path_smoke`, bench `level_path_bench`, snimke `level_path_shots`.



## 2026-10-20



- **Paket `design_handoff_run_pickups` u igri** (izvještaj `design-drafts/run-pickups-izvjestaj.md`):

  - **Pickupi u runu:** idle iz jednog atlasa (512 × 512) bez `_draw`; let magnetom do Pipa (luk, 0,12–0,2 s); dodir sa Pipom po 11 događaja iz paketa (coin n1–n5, sjeme ★1–★3, twin); 4 Pip reakcije (`pickup_coin`, `pickup_seed` zamijenjene, nove `pickup_seed_rare`, `pickup_twin`) s prioritetom; krem pilula „+1 / +2" do čipa — broj raste tek po dolasku; zvuk u trenutku dodira; magnet krug od tačkica, vrti se 18°/s i trzne se.

  - **Camp kartica plaćene sezone:** recept „camp" za Moonlit Warren, Coral Tide, Starfall Glade i Ember Fen; ink po sezoni; PREMIUM + „6 new flowers" + red cvjetova; stanja price / buying (tri tačke) / burst / failed („Purchase cancelled").

  - **FPS:** prva verzija 3,3 ms CPU u najgorem slučaju → 0,35 ms (ispečene staze, tipizirane klase, jedan `transform` upis, bazen); GPU A/B prema starom kodu jednako ili brže, draw pozivi 72 → 45. Pravila 17–19 u `performanse.md`, katalog grešaka #44.

  - Testovi `run_pickups_smoke`, `camp_paid_card_smoke`; benchovi `run_pickups_bench`, `run_pickups_cpu_bench`; `data/run/*.json` dodano u izvoz.

- **7 smoke testova koji su padali i na HEAD-u popravljeno** (katalog grešaka #45): zavisili su od Reduce motion u `settings.cfg` i od pravog savea (Frost nadogradnje, lifetime sjemena, uzgojeno ★3). `CampSmokeUtil.backup_save()` u memoriji gasi Reduce motion; testovi resetuju stanje koje provjeravaju; `loot_logic_smoke` provjerava Loot Burst kroz consume (MEAD-4); `merge_arena_smoke` ispisuje „OK".



## 2026-10-19



- **Brief za Claude Design** `level-path-cd-brief.md` — Level Path po sezoni:

  - Play u polju sezone otvara skrolabilan krivudavi putić od 20 levela; Play dugme ostaje isto i na istom mjestu;

  - Pip stoji na trenutnom levelu; napredak odvojen po sezoni (8 dizajna);

  - nagrade na 5 / 10 / 15 / 20: 2 / 4 / 6 / 10 ★3 cvjetova sezone + 200 / 400 / 600 / 1000 coina, claim tapom uz popup;

  - slike `level-path-ref/` (polje svih 8 sezona, `level_path_capture.gd`); scope dopunjen.



## 2026-10-17



- **Improve tiketi MEAD-2 … MEAD-11** (Jira projekat MEAD):

  - IAP grant tek nakon Play acknowledge; release Android bez billinga ne daruje kupovinu.

  - Release Android ne daje nagradu za reklamu koja nije odgledana. Editor i Windows i dalje koriste stub.

  - Loot Burst ide na `consume_purchase`, ne na acknowledge.

  - Save se piše preko tmp + `.bak`. Neprazan pokvaren JSON se ne pregazi novim profilom.

  - Pip na polju, u runu i na Home kartici čeka atlas u threadu prije `UiPip.new()`.

  - GUT: merge čipova, coin unlock, revive clawback, deposit loota, IAP rute. `merge_arena_smoke` provjerava T1+T1.

  - D0 checklist i CHECKPOINT više ne tvrde cap torbe, Settings placeholder, niti upaljen debug flag.

  - Obrisan mrtav `UiShop`. Poslije brisanja `class_name` treba `godot-import.ps1` (greske-katalog #43).



## 2026-10-16



- **Ispravke poslije playtesta** (izvještaj `design-drafts/ispravke-1016-izvjestaj.md`):

  - **Arena + Settings:** Settings je iznad svega (`SettingsScreen.Z` 200 — Arena ima slojeve do z 60, pa su muncher, pilula i combo virili preko njega). Dok traje runda, zupčanik je zaključan i prigušen kao tabovi.

  - **Muncher:**

    - gnijezdo je u sredini polja (`UiArena.nest_center`, keepout oko njega);

    - lov uvijek ide na sjemenku koja je SADA najbliža — cilj se bira svakih 0,25 s, mijenja se kad je druga bliža bar 24 px; ranije je „zaključao" prvu metu, pa ju je igrač mogao odvući na kraj polja.

  - **Camp link kartica:** kad su sve besplatne sezone otključane, nudi prvu plaćenu koju igrač nema — ime i zlatno dugme s cijenom (bez coina i ★3). Kupovina ide kroz IAPManager, pa burst i Home na kupljenoj sezoni; kartica nestaje kad je sve kupljeno (`next_unowned_paid_id`).

  - **Camp cvijeće:** rezervisani ★3 tip (alert „za sljedeću sezonu") je uvijek zadnji.

  - **Home polje sezone:**

    - raste po ukupno uzgojenom ★3 (`star3_grown` u save-u; Arena T3 i Loot Burst ga dižu, prodaja i otključavanje ne);

    - ranije je čitalo stash, pa se poslije prodaje ništa nije vidjelo, ni novi T3 iz Arene;

    - stari save: brojač iz stasha i Albuma (kept ★3 = bar 1);

    - čip „0 / 13 grown" uklonjen.

  - **Vreća sjemena bez limita** (`SEED_BAG_SOFT_CAP` više nije limit): plijen runa, ostatak Arene i vacuum T2 su se tiho gubili kad je vreća bila blizu 40. Poruka „Bag full" i „pun bag" kod Loot Bursta uklonjeni.

  - **Shop:** štand s tabovima z 20 — Pip u karticama (do z 15) i oznaka „Premium" (z 16) su pri skrolu išli preko njega (z 3).

  - **Nadogradnje na polju** (Magnet / Loot Boost / Twin Seeds):

    - smiju potrošiti sve ★3 sezone;

    - ranije su čuvale onoliko koliko traži sljedeća besplatna sezona, pa je npr. 20 / 20 Crystal Peony na Frostu blokiralo sve tri, a dugme je izgledalo kao „nema cvijeća";

    - kad kupovina zadire u to cvijeće, sheet kaže „Uses flowers saved for <sezona>";

    - Kept granica ostaje za prodaju u Campu.

  - Testovi: novi `fixes_1016_smoke`; `camp_season_link_smoke` (plaćena sezona i kupovina); `home_field_overlay_smoke`, `season_kit_all_smoke`; GUT `test_game_state_seed_bag`. Katalog grešaka #40 (z sloja iznad stranice), #41 (vreća s limitom briše plijen).

- **Loot Boost i Twin Seeds** (playtest: „kao da mi se ne aplicira"):

  - **Bonus na ukupno sjeme:** `scale_loot_seeds` množi ukupan broj i višak dijeli po tipovima (najveći ostatak). Ranije se zaokruživalo po tipu — 1 × 1,25 = 1, pa run s mnogo tipova po jedno-dva sjemena nije dobijao skoro ništa (5 različitih × 1,25 = 5, sada 6). Nijedan tip ne dobije manje nego što je skupljen; coini `round(raw × m)` kao i prije.

  - **Revive:** run se nastavljao s već pojačanim brojevima (`carry_seed_bag`), pa se boost na kraju primijenio drugi put na sve prije pada. Sada se pamte sirovi brojevi (`carry_raw_seed_bag`, `carry_raw_coins`, `carry_twins`) i boost ide jednom.

  - **Vidljivo:** na kraju runa zlatni pečat desno na plijenu — „Loot Boost ×1.25 · 3 twins" (skraćuje se do „ · " ako bi udario u „Kept half"). Pauza već pokazuje plijen s boostom.

  - **Twin Seeds radi:** 8 % po nivou (32 % na nivou 4), samo sjeme sa staze (ne nagradni grm); broj twinova ide u pečat (`last_run_twins`).

  - Nadogradnje su **po sezoni** — kupljeno na polju Frosta važi u runu Frosta (otvaranje polja je postavlja kao aktivnu).

  - Testovi: novi `loot_boost_twin_smoke` (svi nivoi, kupovina po sezoni, pravi run s pickupima, Twin 0 / 4, revive, loot ekran) i GUT `test_game_state_loot_boost` (11); `loot_logic_smoke` (pauza s boostom na ukupno). Katalog grešaka #42.

- **Home polje sezone je puno kad su svih 6 tipova ★3** (playtest: „spojim sve u Areni, a polje nema svih 13"):

  - svako od 13 mjesta sada traži **1** uzgojen ★3 svog tipa (`seasons_kit.json` `spots[*][4]` u svih 8 kitova i `UiHomeField.MEADOW_SPOTS`);

  - ranije pragovi 1 / 5 / 10 (srednji red 1, prednji 5, veliko mjesto 10 najrjeđeg) — sa svim tipovima ★3 polje je stajalo na 6–12 od 13 (tvoj Frost: 11, jer hoarfrost 3 / 5 i silver 4 / 5);

  - testovi: `fixes_1016_smoke` (13 / 13 sa svih 6 tipova, bez jednog tipa fale tačno njegova mjesta, prag 1 u svih 8 sezona, playtest Frost 13 / 13), `season_meadow_smoke` (povratak na polje sa pola rostera).

- **Politika privatnosti** (`privacy/index.html`, `privacy-policy-draft.md`):

  - napisana iznova, 13 sekcija: AdMob i pristanak (EEA / UK / CH), opt-out u SAD-u, kupovine, šta ne skupljamo, pravni osnov, rokovi, prava, djeca, prenos, sigurnost, promjene;

  - lista onoga što mora biti istina u igri prije launcha (UMP, ATT, Data safety, uzrast 13+, identitet).

- **Brief za Claude Design** `run-pickups-cd-brief.md`:

  - (A) puni redizajn pickupa u runu i dodira sa Pipom — slike `run-pickups-ref/`;

  - (B) Camp link kartica za 4 plaćene sezone u Season Kit stilu besplatnih (recept „camp", stanja s cijenom) — slike `camp-paid-card-ref/`;

  - u `scope-i-granice.md` (launch IN) na zahtjev.



## 2026-10-15



- **Muzika po sezoni — drugi ciklus** (zahtjev „radi na unikatnosti, nemoj da zvuči slično kao druge sezone", izvještaj `zvuk-izvjestaj.md` § Drugi ciklus, dizajn `muzika-sezone.md`):

  - Svih 24 tema napravljeno ponovo u 10 rundi, s mjerenjem poslije svake. Svaka sezona je žanr: country / bluegrass, klasični valcer / polka, japanski festival, keltski folk / jig, uspavanka / swing, bossa / calypso, elektronika, modalni „world" (7/8).

  - **Instrumenti:** 101 zvuk, nijedan se ne dijeli između sezona (u prvom ciklusu npr. shaker u 7 sezona, topli pad u 5).

  - **Ritam melodije po žanru:** country „push", valcer s vezanim notama, shakuhachi *ma*, hemiola uspavanke, bossa anticipacije, calypso 3+3+2, tresillo, duduk triole. Ranije su sve sezone koristile iste ćelije (♩♩ u svih 8), bez sinkopa.

  - **Harmonija po žanru:** country II7, klasični V/V i silazni bas, „royal road", keltski bVII, pedal + molska iv, tritonusna zamjena, lidijsko I–II. Ranije je 5 od 8 runova imalo identičnu progresiju.

  - **„Osjećaj" izvođenja:** elektronika kvantizovana, folk labav, jazz melodija kasni iza dobe. Plus tempo, mjera i „soba" (reverb, eho, nagib, sidechain) po sezoni.

  - **Generator:**

    - `fx.py` (soba);

    - zapis vezanih nota (`E5:0.5+1` / `=:1`) i triola (`1/3`);

    - stroži `--lint`: anticipacija prema sljedećem akordu, nota pola tona ispod akorda, nota držana preko promjene akorda;

    - balans dijelova mjeren dok sviraju;

    - akord `7#11`.

  - **`music_report.py`:** sličnost tema po zvuku (MFCC boja, ritam, svjetlina) i iz zapisa — `--structure`, `--melody`, `--harmony`.

  - Kod igre bez promjene: isti nazivi fajlova, katalog `db` preračunat.



## 2026-10-14



- **Muzika po sezoni** (zahtjev „za svaku sezonu posebno muziku na sva tri nivoa", dizajn `muzika-sezone.md`):

  - 24 teme = 8 sezona × home (hub + loot) / arena / run; svaka sezona ima svoj tonalitet, mjeru, instrumente i ambijent — Frost valcer na muzičkoj kutiji, Lantern pentatonika s bambusovom flautom, Amber 6/8 folk i jig, Moonlit uspavanka i noćni swing, Coral bossa nova i calypso, Starfall lidijski sintisajzer, Ember dorijski bordun s tongue drumom; Country Bloom zadržava originalne teme. Arena vraća home motiv (taktovi 5–8), run ga citira takt po takt preko padova.

  - Novi generator: `scripts/audio/theory.py` (akordi iz simbola, voicing s vođenjem glasova, mjere 4/4 · 3/4 · 6/8, lint harmonije), `instruments.py` (35 instrumenata, 14 udaraljki, 14 ambijenata: cvrčci, sova, talasi, galebovi, žar, žabe, lišće, snježni vjetar, meteori…), `season_songs.py` (kompozicije), `music_gen.py` (aranžman, miks, loop bez šava, paralelni render, `--lint`, `--only`, `--out`, `--measure`). Filteri u `dsp.py` brži (isti rezultat), dodat `lowpass2`.

  - `AudioManager.play_level(home | arena | run)` bira temu aktivne sezone i sam pretopi kad se sezona promijeni (provjera svakih 0,25 s); `Sfx.music_level`; u memoriji najviše 4 teme; prva tema = home aktivne sezone. Stare `meadow` / `arena` / `run` teme obrisane (Country Bloom ih nosi).

  - OGG mono 24 kHz q3 (~6 KB/s): 24 teme ≈ 4,5 MB; `AUDIO_BUDGET_KB` 8192. `audio_smoke`: sve 24 teme, praćenje sezone, ograničen keš.



- **Izlaz usred pozadinskog učitavanja** (greske-katalog #39): smoke testovi huba su poslije „OK" ispisivali „Parse Error … shop_screen.tscn" — Shop stranica se još učitavala u threadu kad se test ugasio. Novi `BackgroundLoad` (hub stranice, cvijeće, AudioManager kroz njega) na izlazu preuzme sva nepreuzeta učitavanja: 0 grešaka u 12 prolaza (bilo 4 od 4), `meta_hub_smoke` to provjerava.



- **Zvuk cijele igre** (zahtjev „zvuk za cijelu igru", izvještaj `zvuk-izvjestaj.md`, mapa `audio-direction.md` → aktivan):

  - `AudioManager` (autoload, `scripts/autoload/audio_manager.gd`): pool 12 playera za efekte na busu `SFX`, 2 za muziku na busu `Music` (crossfade 0,9 s, svaka tema nastavlja gdje je stala), cooldown / najviše glasova / grupa (`nav`: tab preduhitri swipe) / slučajan pitch / lanac tona (coini, combo spajanja, chipovi nagrade, `reward_tick`), duck muzike na velike trenutke, pauza muzike dok traje reklama i dok je app u pozadini, haptika uz zvuk (poštuje Vibration). Katalog `data/audio/sounds.json`. `Sfx` (`scripts/visual/sfx.gd`) = ulaz iz bilo koje klase bez statičke veze na autoload (#21).

  - 59 efekata (62 fajla s varijantama) i 3 teme (`meadow` hub 84 BPM, `arena` 100 BPM, `run` ambijent 60 BPM) — **privremeni**, sintetizovani skriptama `scripts/audio/sfx_gen.py` / `music_gen.py` (`dsp.py`: FM zvona, Karplus-Strong, filteri, reverb, loop bez šava). Pravi zvuk: isti naziv fajla + `"source": "real"` + `--measure` (oba generatora), bez izmjene koda.

  - Spojeno svuda: dugmad (`tap_sfx` u `HubPressable`, `UiClickButton`, `WardrobePressable`, Settings), tabovi i swipe huba, Home (polje, Play, otključavanje, korpa, poklon, nadogradnje), Shop (coin kupovina, premium, obuci), IAP (kupovina / neuspjeh preko signala), Ormar, Settings (prekidači, slider tik na 5, Restore), Camp (prodaja, link, stash), Arena (sipanje + slijetanje, uzmi / spusti / vrati, spajanje s combo lancem, T3 + kristal, usisavanje, čisto polje, vrata), Nibbs (buđenje, prvo buđenje, dva zalogaja, „hmph", led / odmrzavanje, zijev), Pip (`sfx:` događaji animacija), run (start, traka, coin / sjemenka, grm + svaki komad koji uleti u čip, udarac, pad, cilj), loot (chipovi redom, ×2, revive), Album (nov cvijet), toast / modal / oblačić.

  - Miks: ciljna glasnoća po kategoriji (ui −23 … big −15, K-ponderisano, najglasnijih 150 ms), muzika ~−25 LUFS u igri (~−28 u runu) na default Music 80 (stereo mjerenje snimka iz igre), limiter −1 dB na Masteru. Slider glasnoće u Settingsu dobio kvadratnu krivu (50 → −12 dB umjesto −6; `settings_screen_smoke` ažuriran).

  - Učitavanje u pozadinskom threadu, efekti po jedan (#37): start huba bez dodatnih kasnih frejmova (A/B sa / bez zvuka u šumu laptopa).

  - Android: `permissions/vibrate=true` (Vibration iz Settingsa ranije nije radio na telefonu, #38).

  - Novi `audio_smoke` (katalog, svaki zvuk negdje pozvan, pozadinsko učitavanje, pravila efekata, muzika / duck / reklama / brzo tamo-nazad između tema, kuke u igri). Suita 72 / 72, GUT 42 / 42, save bez promjene. Brief za pravu muziku: `design-drafts/muzika-brief.md`.



- **Paket `design_handoff_muncher_premium_pip/` u igri** („Character skin design 1.zip", izvještaj `muncher-premium-pip-izvjestaj.md`):

  - **Nibbs, seed-mole — novi muncher.** Bucmasti krtičak boje kajsije s razbojničkom maskom; u igri i dalje „Muncher". `MuncherRig` (`scripts/camp/muncher_rig.gd`, `data/muncher/`): 3 pogleda (naprijed, nazad, bočno; lijevo = zrcaljeno), 16 klipova, jedan atlas (1024 × 840, pravi se u pozadinskom threadu). `ArenaPest` zadržava sva pravila (85 px/s, cilj svakih 0,25 s, jede na 36 px 0,5 s, led 2 s, buđenje 0,3 s) i samo bira klip; krugovi i `_draw` po slojevima su izbačeni.

  - Krtičnjak 270 × 124 (gnijezdo na y 132, keepout sjemenki širi): prednja usna preko munchera samo dok spava / budi se u rupi. Gnijezdo se vidi i kad muncher ode.

  - Prvo buđenje u sesiji: baner „Muncher's awake!" (pločica iz paketa) + m_awake 1,4 s prije lova; tutorial Arene ga sakrije (oblačić već piše isto). Kad mu sjemenka nestane usred lova: „hmph" (m_escaped) preko lova, pogled stoji 0,8 s. Led: zadnjih 0,25 s od 2 s je pucanje (m_thaw).

  - FPS: muncher u Areni je 2–4 draw poziva i ~30 primitiva (bilo 44–51 i 2 300–3 000); frejm s muncherom u lovu +0,4–0,6 ms (bilo +1,9–2,4 ms); logika 0,024 ms po ticku (bilo 0,043–0,051).

  - **Sir Pip · Meadow Knight — prvi premium Pip skin (pravi novac).** Kaciga od žira s perjanicom, naprsnik, plavi ogrtač, štit, čizme. Vlastiti dijelovi u svih 5 pogleda (`skins.json` `replace` + čvorovi sa `"skin": "knight"` u `rig.json`), ogrtač na trećem playeru „Skin", `t3_knight` umjesto merge_t3, `goal_knight` umjesto finish, potpis (barjak + salut), idle detalj (kaciga sklizne), HUD glava.

  - Shop · Looks: premium kartica (oznaka „Premium", „Meadow Knight · Looks only", ljubičasto dugme s cijenom iz prodavnice, €3.99 dok je stub; kupljen → „✓ Wearing", nenošen → „✓ Owned" se tapne i obuče). IAP SKU `pip_knight` (non-consumable): kupovina obuče skin, restore samo vrati vlasništvo, dev reset ga vraća u prodavnicu. Samo izgled (Pillar 2).

  - Ormar: „Free" (Classic) i „Premium" (Sir Pip) su sad pilula ispod imena, kao u paketu — više se ne sudaraju s kvačicom nošenog skina. Nekupljen Sir Pip je pod velom, a tap vodi u Shop na njegovu karticu.

  - Pip u pregledima Shopa / Ormara stoji na `UiPip.HOST_LIFT` (+4 z): sjena i ogrtač više ne padaju pod pozadinu pregleda.

  - Atlas Pip skina više ne rasterizuje overlaye drugih skinova: Sir Pip 185–217 ms u pozadini (bez toga 260–310), Classic 113–144 ms.

  - Testovi: novi `muncher_rig_smoke` (stanja → klipovi, pogledi, baner, led, „hmph", spavanje na mjestu), `premium_pip_smoke` (Shop, kupovina, Owned → nositi, restore, Ormar, dev reset); `pip_rig_smoke` (82 animacije, 4 skina, dodaci viteza), `wardrobe_smoke`, `arena_v2_fields_smoke` ažurirani.

  - Katalog grešaka: #23 dopuna, #34 (zajednička biblioteka animacija), #35 (negativan z ispod pozadine domaćina), #36 (pravilo „bez recolora" iz paketa nije tačno).



## 2026-10-12



- **Sezone između sekcija** (prijava: „na Homeu i u polju jedna sezona, u Areni druga", „kupim sezonu preko linka u Campu, ne primijeni se na Arenu i run", „kupim premium sezonu, kasnije ne piše da je imam"):

  - Hub (i Home stranica) u debug buildu na svakom otvaranju — start igre, povratak iz runa — zvao je `debug_playtest_two_free()`: kupljene premium sezone obrisane, otključane free vraćene na S1 + S2, aktivna prebačena na Frost Orchard, a otvoreno polje ostajalo na staroj sezoni. Ugašeno; pomoć ostaje samo za ručno pozivanje (Dev sekcija u Settingsu, SET-01).

  - Promjena aktivne sezone (kupovina u Shopu, otključavanje u Campu) zatvara polje na Homeu ako je otvoreno na drugoj sezoni (`SeasonsDomain.set_active`).

  - Shop „Play" na kupljenoj sezoni otvara njeno polje na Homeu (ranije samo fokus kartice); Home, kad zatekne polje otvoreno izvana na drugoj sezoni, odmah pokaže tu livadu.

  - Novi test `season_sync_smoke.gd`: 12 koraka kroz Home, polje, Arenu, Camp link, Home i Shop kupovinu, Shop Play, otključavanje na kartici, run i Endless s povratkom u novi hub, ponovo učitan save; poslije svakog koraka iste sezone svuda (Home kartica, polje, Arena livada, Shop kartica, IAP vlasništvo, save na disku). Na starom kodu pada. Korak 12: Dev „Reset seasons" + „Reset tutorial" u Settingsu.

- **Paket `design_handoff_settings_fixes/` u igri** (izvještaj `ispravke-settings-izvjestaj.md`):

  - **Album:** lista skroluje u prozoru; četiri neprozirna poklopca + obrub prozora (zlatni 8 `#D6A82F` / obični 3 `#E3DCD3`) pokrivaju sve van njega — zlatni okvir više ne prelazi preko redova. U zlatnom prozoru tier krugovi 120 (opis ostaje u dva reda). Novi `album_window_smoke`.

  - **Ormar:** Classic Pip je kartica skina s oznakom „Free"; u Pip slotu se vide i nekupljeni skinovi pod velom (prigušeni). Glava na traci napretka u runu prati skin.

  - **Shop:** Starter Pack i „All set here" crtaju Pipa iz riga (ranije stari zec).

  - **Settings:** zupčanik otvara pun ekran — Music / Sound effects (slider + mute, busovi `Music` / `SFX` u `default_bus_layout.tres`), Vibration, Reduce motion, Restore purchases (4 stanja), Remove Ads status, Privacy choices / policy, Contact support, Credits, verzija; Dev sekcija samo u debug buildu (unlock / reset sezona, +1000 coina, reset tutoriala). Postavke u `user://settings.cfg`, primijene se na startu. Ekran se gradi unaprijed u pozadini. Novi `settings_screen_smoke`; toast „Settings coming soon" obrisan.

- **Brief za Claude Design** `ispravke-settings-cd-brief.md` (+ 8 slika u `ispravke-settings-ref/`): zlatni okvir Albuma sa skrolom, Classic Pip kao pravi skin, novi Pip umjesto starog crteža u Shopu (Starter Pack, All set), pun Settings ekran (zvuk spreman za muziku i SFX). U `scope-i-granice.md` (launch IN) na zahtjev.

- **Sitne ispravke poslije playtesta** (bez CD-a):

  - Dev „Reset seasons" u Settingsu vraćao je samo Home na prvu sezonu, a Arena i run su ostajali na drugoj: pozivao je staru debug pomoć (otključa S1 + S2, aktivna Frost). Sada `reset_seasons_to_s1()` — prva sezona svuda, polje zatvoreno, nadogradnje sezone sačuvane i učitane. Pokriveno korakom 12 u `season_sync_smoke`.

  - Tutorial u Areni: oblačić s uputstvom bio je iza pilule „koliko sjemena treba za Arenu". Oblačić se sada postavlja iznad pilule kad je ona vidljiva (`arena_cue.gd`).

  - Album: red sažetka („Album: 10 bloom…") izbačen; prozor liste pomjeren 54 px gore (zlatni i obični).

  - Pip u pogledu three_q (Shop, Ormar) nije imao drugu nogu: `foot_R` je bio iza tijela (`z -1` → `3` u `rig.json`). Popravljeno za sve skinove i poze.

  - Pregled Pipa u kartici više ne crta stari crtež zeca dok se atlas skina pravi.

- **Brief za Claude Design** `muncher-premium-pip-cd-brief.md` (+ 9 slika u `muncher-premium-pip-ref/`): (A) potpuni redizajn munchera u Areni — novi lik, cutout rig, sva stanja i novo gnijezdo; (B) prvi premium Pip skin za pravi novac — potpuno drugačiji dizajn i tema, vlastiti dijelovi i animacije, Shop i Ormar kartica. U `scope-i-granice.md` (launch IN) na zahtjev.



## 2026-10-10



- **FPS pregled, nastavak: start huba, prvi prikazi, Pip u runu** (`performanse.md` § Rezultati 2026-10-10).

  - **Start huba:** ~1 s posle otvaranja, dok igrač gleda Home, pozadinsko dodavanje Shop stranice je zamrzavalo igru 466–498 ms. Sada: Pip atlasi Shopa se rasterizuju u `WorkerThreadPool` (`UiPip.request_atlas` / `atlas_ready`; `ItemPreview.async_atlas` — samo Shop, Ormar ostaje sinhron), a Shop u hubu gradi jednu karticu po frejmu (ulaz u Shop, tab i getteri dovrše ostatak odmah). Frejm dodavanja ~17 ms.

  - **Pip rig:** animacija se pretvara iz JSON-a tek kad se prvi put pusti (ranije cijela biblioteka od 75 animacija, ~45 ms za prvi Pip po pogledu — Home, Shop, Ormar, run); putanje čvorova keširane. Prvi Pip ~2 ms.

  - **Home, prvi prikaz sezone:** cvijeće (tier 3) svih sezona se učitava u pozadini frejm posle starta, prije Shopa i Arene (`FlowerAssets.prefetch_rosters`). Najgori frejm prvog prikaza 47–75 → 5–26 ms.

  - **Run:** magnet prsten oko Pipa je jedna mreža trouglova umjesto 14 AA lukova — Pip 45 → 4 draw poziva, cijeli run frejm 73 → 32.

  - **Home, swipe sezone:** fokus trake i „band" se snimaju odgođeno (`save_player_save_soon`, ranije 2 sinhrona save-a po swipeu); livada svake sezone je svoj sloj kartice (`HomeV3Card`), nacrtan jednom — swipe na već viđenu sezonu je preko 20 ms u 2 od 8 prelaza umjesto 5 od 8.

  - **Save:** odgođeni save ne prepisuje `player_save.json` ako ga je u međuvremenu promijenio neko drugi (`GameState._save_disk_hash`) — smoke testovi koji vrate svoju kopiju savea više ne ostave testno stanje (`greske-katalog.md` #25, dopuna).

  - Bench: novi scenarij `hub_boot_5s` u `perf_suite_bench.gd`. Novi unosi u `greske-katalog.md` #30–#31 (#29 dopunjen).



## 2026-10-09



- **FPS pregled cijele igre** (na zahtjev: „Arena šteka"). Novi `perf_suite_bench.gd` mjeri 30 scenarija (sve stranice huba, swipe, Home kartice / polje / sheet / Ormar, Camp, skrol Journala i Shopa, Arena: sipanje, merge, drag, muncher, usisavanje; run, pauza, loot) — prosjek, p95/p99, najgori frejm, preskočeni frejmovi, draw pozivi, CPU / GPU rendera; `MM_ROOT=1 MM_VSYNC=1` = kao igra na laptopu. Detalji i brojke: `performanse.md` § Rezultati 2026-10-09.

  - **Arena, merge:** frejm posle spajanja 28–46 ms → 11–15 ms. Osnova sjemenke (4–6 AA StyleBoxova, 0,7 ms) se iscrta jednom u teksturu (`ArenaChipBake`); prsten pulsa / partnera / mergea je zaseban sloj (puls = `modulate`, ne novi crtež); korpa se crta samo kad joj se stanje promijeni; save iz Arene (combo coini, dnevni zadatak, ★3, sipanje) ide kroz `save_player_save_soon()` — jedan save 0,5 s kasnije, flush na promjeni scene / izlazu / pauzi; rasuti elementi livade u svom sloju (naklon više ne šalje cijelu livadu); muncher u slojevima (glava se pomjera transformom, gradi se samo kad se promijeni poza / pogled).

  - **Home:** isprekidan rub (`UiHomeV3.draw_dashed_round_rect`) je jedan `draw_multiline` umjesto po jednog AA poziva po crtici — kartica sezone bez cvijeća 1313 → 79 draw poziva (Ember Fen 8,1 → 3,3 ms po frejmu); isto pomaže Shop kartice, Ormar i oznake.

  - **Camp:** grid sjemenki / cvijeća se gradi iznova samo kad se stavke promijene (ulaz u Camp 18 + 10 ms → 2 + 4 ms).

  - **Hub:** stranice van ekrana su zamrznute (`process_mode`); stranice koje nisu susjedi se učitavaju u pozadinskom threadu i instanciraju po jedna kad pager stoji (ranije su se učitavale usred swipea).

  - **Journal:** budžet gradnje redova 6 → 3 ms po frejmu (skrol bez preskočenih frejmova).

  - **Run:** traka napretka bez `clip_children` na stazi.

  - Novi unosi u `greske-katalog.md` #27–#29.

- **Dijamanti izbačeni iz igre** (na zahtjev; `scope-i-granice.md` → OUT). Valuta se nigdje nije trošila — samo se skupljala u runu.

  - Run: nema više pickupa dijamanta (bila je ~1/300 grane sjemena; sad je to uvijek sjeme), ni „+1” popa. Obrisani `diamond_pickup.tscn`, `diamond_pickup.gd`, `diamond_visual.gd`, `run_diamond_pop.gd`, `PickupAssets.get_diamond_texture()` i `DIAMOND_*` konstante u `UiRun`.

  - Save: `wallet_diamonds`, `get_diamonds()` i `add_diamonds()` su izbačeni. Stari save s ključem `wallet_diamonds` se normalno učita (ključ se ignoriše), a sljedeće snimanje ga ne piše. `SAVE_VERSION` ostaje 12.

  - Pip: animacije `pickup_diamond` i `hud_wow` i njihovi „diamond” događaji izbačeni iz `data/pip/` (77 → 75 animacija).

  - Home: Premium tab je bez ikone (prepoznaje se po zlatnom tabu), dugme za kupovinu premium sezone je zlatna cijena bez ikone. `icon_diamond.svg` obrisan.

  - Testovi: `diamond_wallet_smoke` i tri GUT testa za dijamante obrisani; novi GUT test da se stari save s dijamantima učita; `run_hud_v2_smoke` i `run_redesign_smoke` sada provjeravaju da dijamanata nema.

- **Run HUD v2 u igri** (paket `design_handoff_run_hud_v2/`, izvještaj `run-hud-v2-izvjestaj.md`).

  - Header je jedan red na y 60: LevelChip (x 40, „Level N” 48 px / „Endless · X” 42 px bez zastavice / „Practice” sa zastavicom) · CoinChip (x 520) · SeedChip (x 716) · pauza 128 (x 912). Pip portret, prsten, sekunde, dijamant čip i korpa su obrisani (`run_timer_ring.gd` izbačen).

  - Traka napretka lijevo (x 24–140, `RunProgressRail`): Pip glava se penje 1700 → 300, punjenje mint → peach ispod 17 %, zastavica se podigne i dobije mint prsten na 100 %. U Endlessu je sakrivena.

  - ~~Dijamant nema čip: krem pilula „+1” iskoči na mjestu pickupa (`RunDiamondPop`, 0,5 s); dijamant i dalje ide u wallet.~~ Isti dan izbačeno zajedno s dijamantima (vidi gore).

  - Nagradni grm (`RewardBush`) na šavu 405 / 675: prvi posle 6 s, pa svakih 8–12 s, jedan na ekranu, nikad u tutorial runu 1; nema prepreka ±300 px u susjednim stazama. Pokupi se samo prelazom preko šava (magnet ga ignoriše): 60 % 3–5 coina, 40 % 1–2 sjemena sezone; Twin / korpa / magnet se ne primjenjuju. Burst (prsten + 6 listova + ≤ 4 nagrade) je pool napravljen na startu runa (`RunBushFx`).

  - Tvrda sjena 0 6 0 na čipovima se sada stvarno crta (`shadow_size` 1 — 0 je u Godotu ne crta).

  - Bench (`run_hud_perf_bench.gd`, `run_perf_bench.gd`): frame isti kao prije (Country Bloom 3,58 vs 3,56 ms, Starfall 3,34 vs 3,40 ms); grm u mirovanju ~0 ms; burst +0,1–0,2 ms, bez skoka posle poola.

  - Novi test `run_hud_v2_smoke.gd`; `run_redesign_smoke`, `run_smoke` i `season_run_smoke` prešli na nove čvorove.

- **Camp v3 provjeren do kraja** (izvještaj `camp-v3-izvjestaj.md`): modal vrata u Areni se zatvara i tapom van i dugmetom Back, kako paket kaže (stari „need seeds” i dalje samo dugmetom); pilula `N / 50` na 50 prelazi krem → mint za 0,18 s i ima tvrdu sjenu 0 8 0 (bila `shadow_size 0`, koju Godot ne crta); razmak u pilulici 12 → 10; popravljen spojen red u `camp_trade_bar.gd`.

- **Scope: run header, traka napretka i nagradni grm idu u launch** (na zahtjev) — upisano u `scope-i-granice.md` (Core gameplay); brief `run-hud-v2-cd-brief.md` §10 više nema uslov „potvrdi scope”, a grm u `ideje-gameplay-ekonomija.md` §7 više nije v1.1.



## 2026-10-08



- **Camp v3: popravke iz playtesta i provjera paketa** — Camp v3 (rađen u drugoj sesiji) commitan pa pregledan prema `design_handoff_camp_v3/`.

  - Modal „Not enough seeds” je bio iza brojača `N / 50` (brojač z 60, modal z 30); modal je sada z 90, s velikim brojem iz paketa (ikona 84 · N 96 · „/ 50” 56).

  - Pip u Areni je gubio vrhove ušiju: kontrola od 150 px je rezala crtež, a rezanje treba samo HUD portretu (crop glave).

  - Pločica nadogradnji na polju dobija treći red (Twin Seeds); znak je podignut na y 20, redovi idu korakom 18.

  - Ime „Twin Seeds” se nije vidjelo: kartica se kopirala od Loot kartice prije stila, pa je natpis ostao bijel na krem podlozi.

  - Ime sezone u sheetu je sjedilo nisko (natpis iz scene ima visinu 92 i tekst na dnu). Sada je centrirano u pilulici 96, a pilula ima boju te sezone (Country Bloom `#E6F2DB`, ostale iz Season Kita) umjesto plave Frost.

  - `icon_mergeable.svg` nije imao `.import`, pa se oznaka nije učitavala.

  - Oznaka na kartici je uvijek mint; žuti disk na 4 ostaje samo u liniji ispod Tradea.

  - Brojač `N / 50`: „/ 50” je manji i siv, uz kratki pop kad se broj promijeni i kad se vrata otvore.

  - Traka Trade mijenja visinu glatko (0,16 s).

  - Polje sezone više nema natpis „Nothing has grown here yet…” (čvor `MeadowNote` obrisan).

- **Brief za Claude Design: run header, traka napretka, grm** (`docs/04-experience/design-drafts/run-hud-v2-cd-brief.md`, traka RUN-HUD-02).

  - Header u jednom redu: Level · coini · sjemenke · pauza; Pip portret, prsten, sekunde, dijamant čip i korpa idu van.

  - Vertikalna traka napretka uz rub staze, iz ideje od 2026-07-04.

  - Nagradni grm na šavu između traka, iz `ideje-gameplay-ekonomija.md` §7–8; pravila su nacrt.

  - Slike današnjeg HUD-a u `run-hud-ref/` (`run_hud_capture.gd`).

- **Camp v3 u igri** — stranica `#4E3F5A` i plum sjena. Sjeme sa stogom ≥ 4 dobije mint oznaku, a traka kaže „Arena takes all N” (na 4: prodaj 1 i ništa ne ide). Prodaja i dalje ne staje na 4. Arena prije runde pokazuje pilulu `N / 50`; ispod 50 tap otvori „Not enough seeds”. Nadogradnje su po sezoni (nova sezona od 0, povratak vraća nivo): 2 ★3 te sezone iznad Kept granice i coini 10/20/40/60. Treći je Twin Seeds, `8 % × nivo` da pickup u runu broji +2 prije loot množitelja; lifetime i lanac otključavanja i dalje broje +1. Korpa nudi samo sjeme te sezone pokupljeno barem jednom u runu.

- **Arena: prag od 50 mergeable sjemenki** — prvi tap na korpu ne otvara rundu dok zbroj stogova od 4+ nije barem 50. Tip s 1–3 ne ulazi u zbroj i ne nestaje. Ispod praga modal kaže „Not enough seeds” i `N / 50`; stari „You need more seeds!” ostaje samo kad nijedan tip nema 4. Iznad korpe piše isti broj dok runda nije otvorena. Dolijevanje usred runde se ne dira.

- **Paket `design_handoff_camp_v3/`** — Claude Design, raspakovan, nije prenesen u igru. Camp pozadina `#4E3F5A`, mergeable oznaka (dva kruga, mint), vrata arene `N / 50`, upgradei po sezoni (2 ★3 iznad Kept + coini 10/20/40/60). Treći boost je Twin Seeds: na nivou L, `8 % × L` da pickup sjemena u runu broji +2 umjesto +1, prije loot množitelja. Prije koda treba zaključati da ti +2 ne ubrzavaju i lanac otključavanja sjemena (lifetime).

- **Brief za Claude Design: camp, ulaz u arenu, upgradei po sezoni** (`docs/04-experience/design-drafts/camp-v3-cd-brief.md`). Camp gubi zelenu `#2E4733` i dobija oznaku mergeable sjemena (stog ≥ 4, cijeli stog u zbroju; tip ispod 4 ne ulazi). Merge run ne krene ispod 50 takvih sjemenki — CD crta samo vrata, ne polje arene. Magnet i Loot Boost postaju po sezoni (nova sezona od 0), plaćaju se s 2 ★3 te sezone i nacrtom coina 10/20/40/60. CD predlaže jedan treći boost s formulom u JSON-u. Košara nudi samo sjeme te sezone skupljeno barem jednom u runu; +5 % ostaje +5 %. Kod se ovim briefom ne mijenja.



## 2026-10-07



- **Run i Shop: revive, korpa, pauza, Loot Burst** — Revive skida fail-coine već upisane u novčanik, pa 10 coina, pad, revive i kraj bez novih daju +10 (ne +15); drugi pad daje samo svojih 50 %. Korpa ostaje +5 % šanse da pickup bude sjeme, a tip se i dalje vuče ravnomjerno iz poola sezone. Pauza „If you quit" pokazuje isti kept i „was" kao pravi pad (prvo množitelj, pa ceil od pola). Loot Burst na billing restoreu više ne daje +5 ★3 ponovo: token kupovine se pamti u saveu (stari save bez ključa i dalje prolazi), a prazan token na restoreu ne dodjeljuje ništa.

- **Pip: „zzz" preko korpe i isti lik za Blossom / Sky** — FX u rigu imaju z 40, a Godot to zbraja na z polja (20), pa spavanje (efektivno 60) crta iznad korpe, nadogradnji i Ormara (z 45). Dijelovi sada ostaju u uskom rasponu (emote 11, ispod sheeta). Shop i Ormar biraju skin po kraćoj mapi boja iz `cosmetics.json` (3 za Blossom, 2 za Sky); usporedba je tražila istu duljinu kao `skins.json` (7), pa su obje kartice padale na Classic. Sada svaki hex iz kataloga mora postojati u skinu.

- **Pip redizajn u igri** — paket `design_handoff_pip/` (Claude Design) prenesen preko sezona faze 2. Pip je **cutout rig** (dijelovi + overlayi + FX, atlas po skinu, dva AnimationPlayera), ne više jedan `pip_idle.svg` s recolorom. Classic / Blossom / Sky ostaju isti ID i cijene. Isti `UiPip` stoji na kartici sezone, polju (hop u profilu 95 px/s, njuškanje, spavanje, ApplyMoment kao `apply` animacija), Areni (combo hop / T3), runu odozgo (galop prati brzinu svijeta, traka, pickup, pad 0,46 s → fail_dizzy iza Loota; magnet prsten iz faze 2 ostaje skala čvora), HUD portretu 88 (crop glave), Shop Looks kartici (poza + tap potpis) i Ormaru (pozornica `stage_idle`, sličice poza). Novi skin = zapis u `game/data/pip/skins.json`. Stari spriteovi ostaju kao rezerva. Nije u ovoj rundi: tap eskalacija na polju, 16 sezonskih interakcija, Arena look-at. Smoke `pip_rig_smoke`; [[../04-experience/design-drafts/pip-izvjestaj|izvještaj]]

- **Brief za Claude Design: redizajn Pipa** (`docs/04-experience/design-drafts/pip-cd-brief.md`, traka PIP-01). Traži se novi lik od nule (turnaround s pogledom odozgo, ≥ 12 izraza, biblija lika) i tri skina: Classic, Blossom 250 i Sky 200, gdje plaćeni skin ima prepoznatljiv detalj pored boje. Traže se i sve Pipove animacije:

  - Shop i Ormar kao izlog (potpisni pokret skina);

  - Home kartica i polje: hop ciklus, idle varijante, cvijeće, spavanje, tap, ≥ 2 interakcije s prirodom po svakoj od 8 sezona;

  - Arena: look-at za sjemenku koja se vuče, merge, combo, Muncher;

  - run iz ptičije perspektive: galop vezan za brzinu svijeta, prelaz trake u 0,12 s, pad i cilj u postojećim trakama jer zadnji kadar ide na Loot, ustajanje poslije Revive;

  - HUD portret.



  Isporuka je cutout rig sa SVG dijelovima i podacima za Godot (`rig.json`, `animations.json`, `behaviors.json`, `skins.json`). Brief ima i obavezan budžet performansi: samo transformacije, jedan atlas ≤ 1024² po skinu, ≤ 30 dijelova po pogledu, jedan loop po Pipu, ≤ 0,3 ms po Pipu. Nove su i slike današnjeg stanja `pip-ref/` (19), snimljene novim `game/scripts/dev/pip_capture.gd` (krupni plan skinova i poza, veličine i silueta) i postojećim capture skriptama.



## 2026-10-06



- **Arena: muncher ne viri iz gnijezda dok spava** — poza „sleep" iz paketa Arena v2 stavlja rep na y +56 / +64, a gnijezdo je visoko 112, pa je donji dio tijela (i sjena) virio ispod prednjeg ruba (i u CD-ovoj maketi). Spavanje U gnijezdu ima svoju sklupčanu pozu unutar vanjskog ruba (`NEST_SLEEP_SEGS`) i bez sjene na tlu; spavanje van gnijezda i buđenje ostaju po paketu.

- **Performanse animacija (Arena sipanje, run)** — novi `run_perf_bench.gd` i faza „seed pour" u `arena_perf_bench.gd`. Sipanje 30 sjemenki: najgori frejm 28,8 → 14,6 ms, prosjek 7,96 → 6,0 ms (sjemenka u letu pomjera samo dijete s crtežom umjesto da se svaki frejm crta iznova; crtež skriven dok ne dođe red; StyleBox `corner_detail` 16 → 10, primitivi sjemenki −46 %; spawn 9,5 → 3,6 ms). Run: prosjek 4,8–5,8 → 3,5–3,8 ms (pozadina u slojevima nacrtanim jednom, skrol pomjera slojeve; magnet prsten oko Pipa nacrtan jednom, puls je skala). Izgled isti (pikseli tla, staza i šavova identični). Pravila i plan za ostatak: [[../05-technical/performanse|performanse]].

- **Journal: brže otvaranje, novi redoslijed, punjenje po 3 sezone** (popravka bez CD-a) — Journal je gradio svih 48 redova odjednom (6 po frejmu, ~6 ms po redu) i pri prvom otvaranju učitavao svih 144 crteža (~420 ms), pa je ulazak zastajao (~90 ms po frejmu). Sada su sezone poredane: **aktivna sezona prva**, pa sezone s bar jednim (ne svim) otključanim cvijetom, pa potpune, pa one bez ijednog (`UiJournal.order_seasons`). Na ulazu se učitaju **prve tri sezone**, a kad igrač skrola do kraja učitanog, **sljedeće tri** — dok ne ponestane sezona; svaki novi ulazak opet kreće od tri (izlazak zadrži samo prve tri, pa se stranica pri swipeu ne vidi prazna). Redovi i njihovi crteži se grade po vremenskom budžetu od 6 ms po frejmu, StyleBoxovi reda se dijele (keš), a red ne ponavlja theme override koji se nije promijenio. Hladan prvi ulazak (headless): prvi ekran ~76 ms, prve tri sezone ~160 ms u 11 frejmova (najgori ~19 ms). Auto-skrol na prvi NEW učita onoliko trojki koliko treba. `collection_journal_smoke` provjerava redoslijed, 3 → 6 → 8 pri skrolu i 3 poslije izlaska.

- **Bug: ★3 iz Shopa (Loot Burst) nije bio u Journalu** — kupovina je dodavala +5 ★3 samo u stash (Home kartica, polje i Camp ga vide), ali ne u Album, pa Journal nije pokazivao cvijet (prijavljeno za Crystal Peony). Novi `GameState.record_star3_in_album()` koriste i Arena i Loot Burst; stari saveovi se popravljaju pri učitavanju, samo u memoriji do sljedećeg snimanja: T3 u Albumu (+ NEW) dobija svaki ★3 u stashu i ★3 prethodne sezone svake otključane besplatne sezone (otključavanje troši 20 tih ★3 — tako se vraća i Crystal Peony potrošen na Lantern Meadow).

- **Ambijent: čestice se kreću nasumičnije** (playtest) — po kitu sve čestice jednog sloja imaju istu brzinu, isti vektor, isto njihanje i istu rotaciju, pa svaka crta istu putanju pomaknutu u vremenu i to se primijeti. Sada svaka čestica dobija svoju varijantu (brzina ×0,75–1,3, jačina i bočni smjer puta, njihanje, smjer i brzina okretanja, faza); latice i mrvice na vjetru blago lepršaju. Seed po čestici je stalan, pa je slika ista pri svakom pokretanju; CD-ova formula `ambient_at` je ista (GUT parity prolazi). Važi za polje i run.

- **Sezone faza 2 u igri (svih 8 sezona)** — paket `design_handoff_seasons/` faza 2 (Claude Design) prenesen po `PREPORUKE_ZA_CLAUDE_CODE.md` (koraci 0–11). Frost Orchard, Lantern Meadow, Amber Canopy, Coral Tide Garden, Starfall Glade i Ember Fen su sada **mjesta** kao CB i MW: Home kartica i polje (isti recept, prelaz bez šava), Shop panorama (Coral, Starfall, Ember), Camp kartica (Frost, Lantern, Amber — recept `camp` u rubu 3 `#2D3436`, tekst `#3D3D33`, jedna tvrda sjena 0 8 0), Arena (svih 8 spaja kit) i run. `SeasonBackdrop` razumije nove slojeve (red motiva duž grebena ili girlande, poligon s Catmull-Rom zaglađivanjem, elipsa, linija, krošnja odozgo `ridge.up`, nagnuta obala `ridge.tilt`, oblik na listi tačaka, `scatter.noAvoid`); nijedna sezona nema svoj kod. **Ambijent je generički** (drift / fall / rise / float / twinkle / streak, ≤ 24, jedna mreža) i isti kod crta polje i run. **Polje:** njihanje cvijeća ±3° (jedna petlja), Pip spava → ambijent 0,35, Pip njuši → cvijet 1 → 1,08 → 1 i tri čestice oblika ambijenta sezone. Ember „uskoro" dobija isprekidan rub kartice. **Run:** materijal staze iz kita (pruge, kamenčići, daske, trag sanki) između rubova staze, daljina i blizina iz kita, 16 prepreka. **108 novih crteža cvijeća i 12 prepreka.** **Obrisano:** `SeasonTheme` (tint runa i prepreka — pregled livade u Ormaru/Shopu sada uzima boje runa iz kita), trake Home kartice, polja i Shop kartice, `SEASON_HUE`. Namjerno ostaje: tint badgea „Kept" u Campu, trake u vinjeti Loot Bursta, trake u pregledu Pipa u Ormaru. Provjera: kontrast iz geometrije u igri = brojevi CD-ove samoprovjere (Amber 6,42 · Frost 7,35 · CB 7,41 …); GUT `test_season_kit_parity` — `ridge_y`, `scatter_at`, `ambient_at` isti kao `seasons_kit.js`; novi `season_kit_all_smoke`. Odlučeno po preporuci: polje ostaje T3, **Reduce motion gasi i ambijent** (`REDUCE_MOTION_STOPS_AMBIENT = true`, provjerava `season_meadow_smoke`), raster 256 i C2PA ostaju. Čeka: cijene (iznosi, Play Console, Billing plugin); [[../04-experience/design-drafts/seasons-faza2-izvjestaj|izvještaj faze 2]]



## 2026-10-05



- **Smoke testovi više ne pregaze pravi save** — 24 smoke testa i `balance_snapshot.gd` su mijenjali ili brisali `user://player_save.json` (dijele ga s igrom). Svaki test sada uzme backup u `_initialize()` (`CampSmokeUtil.backup_save()`) i izlazi samo kroz `_quit()`, koji vraća save; prazan backup = savea nije bilo, pa se fajl testa briše. Cijeli prolaz ostavlja save bajt-identičnim. `ui_button_click_smoke` se kompajlira (autoloadi iz roota, ne identifikator); [[../05-technical/godot/greske-katalog|greske-katalog]] #25

- **Sezone faza 1 u igri (Country Bloom + Moonlit Warren)** — paket `design_handoff_seasons/` (Claude Design) prenesen. Svaka sezona s kitom je sada **mjesto, ne boja**: novi `SeasonBackdrop` pretvara recept kita (`game/data/seasons/seasons_kit.json`: trake neba, grebeni, pokošene pruge, ograda po grebenu, oblici, rasuti elementi po R2 nizu) u jednu mrežu trokuta jednom po sezoni i crta je u bilo kojem rectu — Home polje 1080 × 1633, kartica izbora (minijatura, isti recept) i Shop kartica (panorama). Prelaz kartica → polje je bez šava (u = 0,999 = u = 1), a cvijeće u prelazu stoji na svojoj pruzi. **CB**: brežuljci, ograda na grebenu, 7 pokošenih pruga, bale sijena, latice na vjetru. **MW**: noćno nebo, mjesec, humke s jazbinama, mahovina i rosa, zvijezde koje trepere + mrvice mjesečine; tekst na livadi krem, stranica izbora ostaje svijetla. **36 novih crteža cvijeća** (CB obnovljen, MW novi — proceduralni krug za 6 MW tipova nestaje svuda), raster podignut na 256 px (`svg/scale 2.0`); na polju se crtež kita reže i puni mjesto kao u maketi. **Pip na polju**: bob pri hodu, njušenje (`pip_sniff.svg`, nagib 7°, cvijet se nakloni + 5 čestica polena), spavanje (`pip_sleep.svg`, sabijanje, tri „z"); skin iz Ormara radi i na pozama. Novo izraslo mjesto raste 0 → 1,12 → 1. **Run**: tlo, materijal staze (CB pruge, MW kamenčići), daljina 0,35×, blizina 1,0×, ambijent i 2 prepreke po sezoni (bala sijena, kapija ograde · humka s jazbinom, oboreno deblo) s ovratnikom u boji kita; tint sezone ne važi za sezone s kitom. **Arena**: kit se spaja preko Arena v2 recepta (CB pokošene pruge + bale). Ostalih 6 sezona nepromijenjeno do faza 2–3. Nađeno i popravljeno: tekstura iz `load()` u `_draw()` se oslobodi i crta bijelo (`greske-katalog` #22). Smoke + GUT zeleni; [[../04-experience/design-drafts/seasons-izvjestaj|izvještaj]]

- **Sezone faza 1: popravke poslije playtesta + brief za fazu 2** — pozadina kartice izbora i Shop kartice više ne izlazi iz okvira (`SeasonBackdrop` reže geometriju na rect; GL Compat na laptopu ne reže ni `clip_contents`, `greske-katalog` #24); Merge Hint se gasi kad se označeni par spoji i na kraju sesije (oslobođen objekat je `== null`, #23); otvoreno polje sezone ponovo čita ★3 poslije Arene; kraj runa piše „Bag full · X of Y seeds fit" kad vreća (soft cap 40) ne prima sve, a Retry / Play prvo spuštaju neuzeti plijen u vreću (prije ga je sljedeći run brisao); korpa i lista korpe crtaju odrezan cvijet kao ostatak igre. Brief [[../04-experience/design-drafts/seasons-cd-brief|seasons-cd-brief]] dobio **fazu 2 = svih 6 preostalih sezona i 108 crteža odjednom** (§12.0), lekcije iz faze 1 (§10.1) i rječnik renderera (§10.2); stari plan 4 faze je sada 3.



## 2026-10-02



- **Pop-upovi v1 u igri** — paket `design_handoff_popups/` (Claude Design) prenesen u potpunosti, svih 22 ID-a (brief je brojao 21). Novi sistem u `game/scripts/ui/popup/` + tokeni `ui_popups.gd`: **Modal** (krem 984, radius 48, rub 4, tvrda sjena; pločica s naslovom 112 na gornjem rubu kaže ton — zlatna poklon, mint završio, roze pao, krem odluka), **Sheet** (rub 4 gore, ručka 120 × 12, povlačenje > 160 px zatvara, ulaz 320 ms / izlaz 280 ms), **Oblačić** (rep 52 × 32 u 4 smjera, redovi s diskom ikone ili crtežom sjemena), **Toast** (ink pilula 100 s kremastim rubom i diskom, najviše 2 u redu), **Leteća poruka** (64/900 s ink obrubom — zarada zlatna leti do brojača, potrošnja roze pada). Jedna porodica dugmadi: primary/secondary 132, reklama lavanda 120 s video oznakom (nikad veća od Retry / To Camp), disabled, loading (tri tačke — jedini loop), done ✓. **Run:** kraj runa (R5) je isti modal za pad i kraj, preko zamrznutog zadnjeg kadra runa (`GameState.last_run_snapshot`), plijen kao chipovi (coin + crtež sjemena + broj), kod pada svaki broj precrtan i prepolovljen uz pečat „Kept half"; status reklame je na dugmetu („Double •••", „Doubled ✓", „No ad now") — red teksta i dugmad od 72 px su izbačeni. Pauza (R3) pokazuje „If you quit" sa šta nosiš na pola i Quit s ikonom ½; kraj vremena „Time!" + „Nothing lost", pad „Ouch!" (≤ 1 s, novo). Tutorial u runu je oblačić prema brojaču coina, ime sjemena je leteća poruka. **Arena:** „You need more seeds!" je mreža pločica (crtež + 4 tačke) — **bug jednog reda popravljen**, svi tipovi iz korpe vidljivi; tutorial oblačić s dva reda sa slikama i „Muncher's awake!" s repom prema muncheru. **Home:** poklon s chipovima nagrade i „Back in Nh" do ponoći (novo, samo prikaz), korpa kao 3 × 2 pločice s okvirom korpe s polja i katancem za zaključane, nadogradnje s dugmetom koje je cijena (crtež cvijeta × 2 / „Need N" / „✓ Max", trenutak kupovine 0,4 s), hint prvog starta i korpe kao oblačići; Ormar dobija tokene sistema (rub 4, ručka 12, Close kao PopupButton). Toastovi Home / Ormar / Settings / Shop i „+N" u Campu i headeru su ista pilula / leteća poruka; „Round in progress" više nije velikim slovima. Nove ikone `icon_video.svg` i `icon_half.svg` (< 1 KB). Obrisan `arena_need_row.gd`; `popups_capture.gd` sada snima sva stanja pod imenima `<ID>_<stanje>` za poređenje s dizajnom; smoke testovi korpe, nadogradnji i ostatka u korpi prilagođeni; [[../04-experience/design-drafts/popups-cd-brief|brief]]



- **Brief: pop-upovi (Claude Design)** — agent je prošao cijeli kod i našao **21 pop-up** u šest zona, svaki u svom izgledu (pet stilova za istu stvar). Brief traži jedan sistem od pet vrsta (modal, sheet, oblačić, toast, leteća poruka) + jednu porodicu dugmadi i `RewardChip`, pa svaki pop-up nacrtan u njemu — nijedan ne ostaje star. Popis s tekstom, mjerama i ponašanjem: Home (hint prvog starta, korpa zaključana, Gift 400 × 320, izbor sjemena za korpu s tekstom 22 px, nadogradnje, Ormar i toastovi), hub/Shop/Camp (Settings toast, coin pop, „Round in progress", Shop toast, Trade „+N"), Arena (tutorial oblačić, muncher, „You need more seeds!"), run (tutorial, ime sjemena, pauza, „Time!", kraj runa pad/završetak s Double Loot i Revive). Nagrada se crta (coin + sjeme + broj) umjesto rečenice; reklame ostaju opcionalne i nikad primarne (Pillar 2). Nađen bug: „You need more seeds!" mjeri listu na jedan red (108 px), pa se vidi samo prvi tip iz korpe — popravlja se pri prenosu. Referentne slike u `design-drafts/popups-ref/` (21 JPG) i novi `scripts/dev/popups_capture.gd`; [[../04-experience/design-drafts/popups-cd-brief|brief §12]]



- **Shop v2 u igri** — paket `design_handoff_shop_v2/` (Claude Design) prenesen u potpunosti. Shop su sada **četiri taba kao četiri zasebna ScrollContainera** (Seasons · Looks · Boosters · Support) ispod tenda-trake; Seasons je prvi i otvara se od vrha pri svakom ulasku iz footera, a dok si u Shopu svaki tab pamti svoj skrol. Zelena `#2E4733` je zamijenjena pergamentom `#FBEDD7`, kartice imaju tvrde sjene. **Jedno dugme po kartici** nosi cijenu i kupuje (`ShopBuyButton`, 8 stanja: novac, coini, potvrda, nedovoljno coina → puls coin chipa, čeka, posjeduješ, Coming soon, greška uz trešnju). Coin kupovina je u dva tapa na istom dugmetu (3 s bez tapa vraća nazad). Seasons: **6 pravih portreta cvijeća ≥ 148 px** umjesto obojenih tačaka. Looks se gradi iz `cosmetics.json` kao Ormar, „Wearing"/„Owned" prati Ormar, a link na kraju vodi u Ormar; „More in Shop" iz Ormara otvara Looks na slotu. Izbačen sav pomoćni tekst iz briefa. **Mehanike:** Merge Hint je jednokratna kupovina (`merge_hint_owned`, non-consumable) — dok držiš sjemenku, najbliža ista dobije `MergeHintMark` (uglovi + puls, histereza 24 px), ostale iste zlatno pulsiraju; Loot Burst se kupuje više puta i odmah daje **+5 ★3 cvjetova sezone koja otključava sljedeću besplatnu**, kartica pokazuje sezonu i traku have/need, a kad je sve besplatno otključano kartica nestaje i Boosters završava s „All set here"; Starter Pack traje **7 dana od prvog pokretanja** (`first_launch_unix`, upisuje se i postojećim saveovima pri prvom učitavanju), daje 100 coina + Pip Blossom (obuče se ako je slot prazan) + po 10 sjemenki clover/daisy/buttercup/tulip/sunflower, bez Merge Hinta; istekao = siv veo + katanac, kupovina se odbija. Stara zaliha boostera migrira (merge_hint > 0 → posjeduješ, preostali loot_burst se dodijele). Pillar 2: sve ponude su prečice ili izgled, ništa iz runova se ne zaključava. Obrisani stari `shop_booster_row`, `shop_jump_chip`, `shop_price_tag`, `shop_purchase_status`, `ui_shop_buttons`, `shop_cosmetic_preview`. Smokeovi `shop_open`, `shop_cosmetic_buy`, `shop_booster_guard` (prepisan), `arena_session_end` (oznaka Merge Hinta), `meta_hub_flow` i `shop_capture` ažurirani; [[../04-experience/design-drafts/shop-v2-cd-brief|brief]]



## 2026-10-01



- **Brief: Shop redizajn 2 (Claude Design)** — Shop postaje četiri taba kao četiri zasebna ekrana sa svojim skrolom; Seasons je prvi i otvara se iz footera, redoslijed ostalih predlaže CD; „More in Shop" iz Ormara otvara Looks. Na svakoj kartici jedno dugme koje nosi cijenu i kupuje; izbacuje se pomoćni tekst („6 flowers for your Album · same runs, same rewards", „Get … / yours to keep", „Need N more / earn in runs", „You have N", „+1 to your stock", „for good, on this account"…). Seasons: veće kartice i veći portreti — nađeno da Shop roster danas crta samo obojene tačke od 96 px, a ne cvijet; brief upućuje na `UiHomeV3.draw_flower()` kao na Home kartici. Looks se gradi iz `cosmetics.json` kao Ormar. Zelena pozadina `#2E4733` ide van; hub header/footer se ne diraju. Tri ponude se mijenjaju (mehaniku radi agent pri prenosu): **Merge Hint** jednokratna kupovina + nova oznaka najbliže iste sjemenke u Areni (CD crta; mora se razlikovati oblikom od pulsa i magnet prstena), **Loot Burst** više puta, odmah +5 ★3 cvjetova sezone koja otključava sljedeću besplatnu, nestaje kad je sve otključano, **Starter Pack** 7 dana od prvog pokretanja, 100 coina + Pip Blossom + po 10 sjemenki prvih 5 tipova, bez Merge Hinta, istekao = siv veo + katanac. Pillar 2 provjera zapisana u §11. Referentne slike iz igre u `design-drafts/shop-v2-ref/` (12 JPG) i novi `scripts/dev/shop_capture.gd`; [[../04-experience/design-drafts/shop-v2-cd-brief|brief §12]]



- **Ormar u igri** — paket `design_handoff_wardrobe/` (Claude Design) prenesen u potpunosti. Na polju sezone je nova pločica **Looks** (876, 1265, 180 × 180, ista naljepnica kao Gift / korpa / nadogradnje, roze glyph s vješalicom) u desnoj koloni 16 iznad donjeg reda; da ne bi stajala na Pipu, `PIP_BASE_ZONE` je sužen na (151, 1306, **614**, 131) — Pip „kod kuće" stoji 25 px pored ormara — a novi keepout (860, 1249, 212, 212) ne siječe nijedno od 13 mjesta. Tap otvara **sheet 1326** iz porodice korpe: pozornica 1032 × 300 pokazuje izabranu stavku u kontekstu (Pip na livadi aktivne sezone s dva cvijeta iz rostera, staza runa u tintu, stranica Albuma) uz chip „gdje se vidi" iz `applies_to`; ispod su tabovi slotova (peach = aktivni; rastegnu se ako stanu, inače skrol) i mreža 4 × 240 × 272 (Default + tvoje stavke + „More in Shop" ili prazno stanje preko 3 kolone). **Jedan tap = izbor**, Default skida, stavke iz Shopa koje nemaš se ne crtaju, nema cijena ni dugmeta za kupovinu (Pillar 2). **Zatvaranje je snimanje**: Close, tap na scrim, povlačenje > 160 px i Android back rade isto — jedan save, pa signal `GameState.cosmetics_changed(slots)` osvježi svako mjesto bez restarta. Ako je promijenjen slot vidljiv na polju, Pip skoči u novom skinu (1,18 / 280 ms) uz jedan krem prsten oko stopala; inače toast iz `slot.toast` („Runs use Sunset Meadow"), 2,6 s. **Katalog je podaci**: `game/data/cosmetics/cosmetics.json` (slotovi s vrstom pregleda `companion / meadow / album / swatch` i `applies_to`, stavke s `look`), isti 5 id / slot / cijena; `CosmeticCatalog.ITEMS` i `get_pip_palette()` obrisani. **Pip skin je sada pravi `pip_idle.svg` s zamijenjenim bojama** (`look.recolor`, rasterizacija jednom po skinu, keš) svuda gdje je Pip — polje, kartica sezone, Arena, Camp, run i HUD, Shop pregled — umjesto proceduralnog PipDraw crteža samo u runu; svaki budući skin = 2–3 hexa u JSON-u. Tint livade ostaje samo u runu (+ Shop / pozornica), okvir Albuma čita `look.frame`. Save format isti (Default = nema ključa), uz opcioni `wardrobe_seen` za mint tačku „new". Novi `wardrobe_smoke` (pločica i keepouti, mjere, 1 Default po slotu, ≤ 1 ShopLink, živi tok Blossom → Close → Default → scrim, povlačenje 100/200, back, toast, i proširenje **samo podacima**: 8 slotova / Pip 11 + Default / demoN 1·5·30), `wardrobe_capture.gd` (PNG stanja) i GUT `test_game_state_cosmetics` (6 testova). Tekst (prijedlog iz paketa, potvrđen): opis Blossoma „Soft pink accents for Pip.", Shop slot Pip „everywhere · wear one", opremljen „Pip wears this everywhere."



## 2026-09-30



- **Brief: Ormar (Claude Design)** — kozmetika se danas bira samo u Shopu i vidi na malo mjesta: Pip skin samo u runu (i tada zamijeni pravi SVG Pipa proceduralnim crtežom), tint livade samo na pozadini runa, okvir samo u Journalu; skinuti se ne može. Traži se ikona ormara na polju sezone dolje desno iznad Endlessa (sukobi s Pipovom zonom i cvijećem su izmjereni i dati CD-u), sheet iz iste porodice kao korpa i nadogradnje, Default u svakom slotu, pregled uživo i primjena na cijelu igru pri izlasku, bez „Save". Najvažnije: ormar se gradi iz podataka — predložena šema `cosmetics.json` (slotovi s vrstom pregleda i `applies_to`, stavke s podacima za izgled), a Specs mora pokazati 8 slotova i 12 stavki napravljenih samo izmjenom podataka. Ormar ne prodaje; Pillar 2. Isporuka: `design_handoff_wardrobe/` u zipu; [[../04-experience/design-drafts/wardrobe-cd-brief|brief §11]]



- **Combo više ne šteka** — tri uzroka, izgled isti. (1) Oznaka „×N" je bila `Label`: svaka promjena veličine (52/58/64/70) i boje (krem/zlatna) preko theme overridea ponovo je oblikovala tekst — **0,3–2 ms baš u frejmu spajanja**. Sada je `ArenaComboMark` koji sam crta tekst istim fontom i obrubom 8 px, a slova svih veličina se iscrtaju jednom nevidljivo pri ulasku u Arenu; combo poziv 0,4–3,6 ms → **~0,25 ms**. „×N" i tri prstena se prave pri pokretanju Arene, ne u prvom comboju. (2) Livada se tokom promjene bujnosti crtala **dvaput po frejmu** (tween traži crtanje nakon što je frejm već nacrtan) — sada najviše jednom, iz `_process`. (3) Tokom naklona (combo 4+) livada se gradila ispočetka svaki frejm; geometrija sezone (oblici, indeksi, pozicije) je sada u kešu, boje se računaju samo kad se mijenja bujnost, a tačke samo za elemente koji se naklanjaju: **0,55 → 0,19 ms po frejmu**. Usput: brz combo više ne može pokrenuti isti prsten iz poola dok mu stara animacija još traje. Poređenje piksela sa prethodnim buildom: 8 livada × nivo 0 i 4 + naklon — identično; „×5" isti izgled.



- **Arena v2 — brže iscrtavanje, isti izgled** — igrač je osjetio blagi pad FPS-a. Livada se crtala kao ~300 zasebnih draw poziva (svaki element sa svojom transformacijom lomi batching) i triangulisala svaki oblik pri svakom crtanju; sada je **jedan mesh** (oblici triangulisani jednom u jediničnom prostoru, pozicija/rotacija/veličina na CPU) → **2 draw poziva**. Muncher se više ne iscrtava svaki frejm dok spava ili je zaleđen — samo kad se kreće, jede, mijenja pozu ili segmenti još klize; StyleBoxovi su keširani umjesto novih svaki frejm. Tijelo korpe je zaseban čvor koji se klati rotacijom, pa se crtež obnavlja samo kad se promijeni količina ili sipanje. Ukupno Arena: draw pozivi 367 → 241 po frejmu, CPU za isti broj frejmova ~25 % manje. Poređenje piksela prije/poslije (8 livada × nivo 0 i 4 + korpa + muncher): 15/16 identično, Coral Tide ≤ 132 piksela na rubu talasića. Novi `scripts/dev/arena_perf_bench.gd` (vrijeme frejma, draw pozivi, primitivi po dijelu).



- **Arena v2 u igri** — paket `design_handoff_arena_v2/` (Claude Design) je prenesen u potpunosti. **Sjemenka** dobija SeedBase: tamni prsten 4 px `#2D3436` ispod krem rima (T2 zaobljen r 42), pa uvijek jedna od dvije ivice ima ≥ 3 : 1 prema livadi. **Muncher** je ljubičasta gusjenica sa žutim pjegama: glava r 50 (centar = centar jedenja) i tri segmenta 38 / 32 / 26 koji lancem prate put glave; stanja se čitaju pozom (sklupčan + zzz, rep gore + „!", ispružen + obrve V, usta širom + mrvice, kocka leda s ledenicama), gnijezdo 250 × 112 s prednjim rubom preko tijela. Logika, brzine i radius jedenja se ne mijenjaju. **Vreća → korpa za piknik** (dodir 300 × 280, usta = centar otvora): gomila do 12 cvjetova (`count·12/40`), prazna pokazuje tamni otvor, sipanje nagne korpu −12° oko dna uz 2–3 cvijeta u letu; brojač ostaje. **Osam livada**: `ArenaMeadowBg` crta recept aktivne sezone iz `UiArenaV2.FIELDS` (3–4 sloja poligona + 4–6 vrsta rasutih elemenata, R2 raspored bez RNG-a, 0 PNG); bujnost mijenja oblike, crossfade 0,6 s ostaje. **Combo na polju**: „×N" iskoči na mjestu spajanja (52–70 px, zlatan od 5), prsten ispod sjemenki (r 90 → 260/320/380), svjetlo boje sezone preko livade (alpha 0,04–0,13, povratak 0,35 s kad prozor od 1,4 s istekne), od 4 se elementi livade u krugu talasa naklone, Pip skače (veći na 5), a na 5 novčić 56 px odleti do coin chipa pa ide postojeći „+N". Iznos (+2) i dnevni limit (10) netaknuti — Pillar 2. Novi `arena_v2_fields_smoke` (8 sezona: slojevi ≤ 4, vrste 3–6, bez teksture, svi poligoni triangulisani; korpa, SeedBase, combo, poze) i `arena_capture.gd` (PNG svih 8 livada na nivou 0 i 4 + combo + led); `arena_feel_a_smoke` sada poredi boju tla sezone.



- **Brief: redizajn Arene 2 (Claude Design)** — četiri stvari. **Muncher** je danas ljubičasti krug r 52 s ušima i ustima, dakle smajli; treba stvorenje koje guta cvijeće, uz šest stanja koja ostaju razlučiva i bez boje (spava u gnijezdu, spava gdje je stao, budi se, lovi, jede, zaleđen). **Korpa** 214 × 178 izgleda smiješno i količinu sjemena odaje samo brojač — treba redizajn u kojem sjeme viri iz nje. **Osam livada, jedna po sezoni**: Arena danas ima jednu tamnozelenu površinu za sve, a treba da prati sezonu koju igrač igra, i to kao osam različitih mjesta a ne jedan crtež u osam paleta. **Combo** se na polju uopšte ne vidi otkad je HUD obrisan (2026-09-24) — treba prikaz koji živi u polju i reakcija polja dok combo traje. Brief nosi dvije tvrde granice koje CD inače ne bi znao: sjemenka ima tamni well `#22342A` pa se na svijetlim sezonama gubi (traži se kontrast ≥ 3 : 1 na svih osam), i **budžet** — cijeli sadržaj igre je 0,44 MB od ~26 MB downloada, pa osam punih PNG pozadina 1080 × 1589 ne dolazi u obzir; svaka livada mora biti recept od ravnih oblika koje igra crta sama. Iznos combo nagrade (+2 na combo 5, dnevno najviše 10) ostaje van dizajna — Pillar 2. Isporuka: novi paket `design_handoff_arena_v2/`; [[../04-experience/design-drafts/merge-arena-cd-brief|brief §11–§12]]



- **Imena cvijeća na kartici sezone se više ne preklapaju (runda 4)** — paket `design_handoff_home_v3/` je stigao s ispravkom i prenesen je isti dan. Ime je sada **34/900** (bilo 38), **12 px ispod diska** (bilo 18) i prelama se na **220 px** (bilo 300): jedan red ako stane, inače dva uravnotežena, tri nikad. Diskovi stoje u tri kolone **istim korakom 240 u oba reda** (x 276 / 516 / 756; donji red je imao samo 228), a drugi red je spušten na 560. Najmanji razmak između dva susjedna imena je sada **36,4 px** umjesto 46 px preklapanja; ime ispod donjeg reda završava na 820 uz status red na 830, a ispod velikog diska na 530 uz donji red na 560. Nijedno ime se ne izbacuje. Uz dizajn je došlo i **pravilo za sadržaj**: svako novo ime cvijeta mora stati u dva reda od ≤ 234 px na 34/900 (`MISSING_NAME_CONTENT_MAX_W`). `season_home_smoke` sada prolazi kroz **svih 8 sezona sa svih šest imena odjednom** (najgori slučaj = nova igra) i pada ako se dva imena dodirnu, ako linija pređe 234 ili ako ime uđe u disk, strelice ili status red; provjereno mutacijom na vrijednosti runde 3. Suite 56/56; [[../04-experience/design-drafts/home-v3-izvjestaj|izvještaj § Runda 4]]



- **Ime nosi svaki vidljivi cvijet na kartici**, ne samo onaj koji igraču fali. Paket crta ime samo ispod nenađenog cvijeta, pa je kartica govorila šta igraču nedostaje umjesto šta u sezoni raste — a sezona se bira po ovom drugom. Raspored je izdržao bez ijedne promjene, jer je runda 4 mjerena na najgorem slučaju (svih šest imena odjednom). Zaključana sezona je nedirnuta: pod velom i dalje nema nijednog imena. Namjerno odstupanje od paketa, upisano u [[../04-experience/design-drafts/home-v3-izvjestaj|izvještaj § Odstupanja]]



## 2026-09-29



- **Brief: Home v3 runda 4 (Claude Design)** — imena cvijeća na kartici se preklapaju. Ime se crta 38/900 centrirano ispod svog diska i prelama na 300 px, ali su centri diskova bliži nego što su imena široka: red 1 ima 248 px između centara, red 2 samo 228. Najšira imena su „Frost Snowdrop" 295 i „Meadow Clover" 285. Mjerenjem svih 48 imena: **10 preklapanja na 7 od 8 sezona**, najgore 46 px (Coral Tide, „Tide Anemone" ↔ „Pearl Waterlily"); samo Ember Fen je čist. Brief nosi i granice prostora: dva reda imena ispod donjeg reda diskova završavaju na 826 a status red počinje na 830, tri reda nikad ne stanu, najduža pojedina riječ („Nightshade") je 211 px na 38 i 188 na 34, a donja granica teksta je 34 px. CD bira rješenje (veličina imena, razmak diskova, mjesto imena) i obrazlaže ga; [[../04-experience/design-drafts/home-v3-cd-brief|brief §15–§16]]



- **Home v3 runda 3 u igri** — paket `design_handoff_home_v3/` je stigao s dvije korekcije i prenesen je isti dan. Kartica sezone sada nosi **svih šest cvjetova** u dva reda po tri (`ROSTER6`; gornji red je trojka iz runde 2 — prvi ★1 180, potpisni ★3 220, prvi ★2 180 — donji red tri po 180 na vrhu 552). **Zaključana besplatna sezona je pod velom** `#E3D9CC` preko svakog diska, s jednim katancem 120 na sredini bloka; crtež se ne crta i nijedan cvijet se ne prepoznaje. Tap na „Unlock" diže veo disk po disk (300 ms, +40 ms po disku) — jedini trenutak kad se cvijeće te sezone prvi put vidi. Lokot gore desno (`LOCK_BADGE` 96) je ukinut, pa kartica nikad nema dva katanca. CD je razriješio obje zamke iz briefa: zaključano stanje potpuno zamjenjuje „missing" (nema isprekidanih diskova ni imena na zaključanoj kartici), a premium ostaje **bez** vela i katanca jer se kupuje — zlato kaže „nije tvoje", katanac „otključava se igrom". Veo i katanac crta zaseban čvor `RosterVeil` kao zadnje dijete kartice, jer se djeca crtaju poslije roditelja. `season_home_smoke` dopunjen za rundu 3 (šest diskova na mjeri, veo i katanac po stanju, nijedan disk ni red imena ne ulazi u strelice ni u status red, veo se diže redom); suite 56/56; [[../04-experience/design-drafts/home-v3-izvjestaj|izvještaj § Runda 3]]



- **Journal se više ne gradi iznova na svaki ulazak** — `refresh_for_meta_hub()` je pri svakom swipeu na Journal rušio i ponovo gradio **svih 48 redova** (`_clear_list()` + 6 redova po frameu × 8 frameova, svaki red gradi svoju djecu i tri proceduralna crteža). To je bilo štekanje pri ulasku. Sada se računa **potpis strukture** (redoslijed cvjetova + „N / 6 kept“ i lokot po sezoni); dok se ne promijeni, postojeći redovi se samo osvježe kroz `row.apply()`, bez ijednog novog čvora. Puna gradnja ostaje kad se lista stvarno promijeni (novi cvijet, otključana sezona). `collection_journal_smoke` je dopunjen provjerom da ponovni ulazak zadrži **iste instance** redova; suite 56/56.



- **Brief: Home v3 runda 3 (Claude Design)** — dvije korekcije na kartici sezone: **svih šest cvjetova** umjesto tri (danas `ROSTER_DISCS [260, 330, 260]`, izbor prvi ★1 / prvi ★2 / ★3, a svaka sezona ima tačno 6), i **zaključana besplatna sezona dobija sivi sloj preko cvijeća s katancem** umjesto današnjeg `LOCK_BADGE` gore desno uz samo prigušen crtež. Budžet je 600 × 1032 px između `ROSTER_TOP 230` i `STATUS_TOP 830`, kartica ostaje 1032 × 1160, cvijeće ne smije pod strelice (y 852) ni pod status red. Brief traži da CD riješi dvije zamke: sudar sa postojećim „missing“ stanjem pojedinog cvijeta i dosljednost s nekupljenim premium karticama; [[../04-experience/design-drafts/home-v3-cd-brief|brief §13–§14]]



## 2026-09-28



- **Home v3 u igri (runda 2 od CD-a)** — paket `design_handoff_home_v3/` prenesen 1:1. Biranje ima dva taba (Free / Premium) i jednu karticu 1032 × 1160, koja je minijatura livade (tri trake iste svjetline). Strelice 120 i swipe (60 px) listaju sezone; tačke su samo indikator. Play 520 × 180 radi u tri koraka: „Back" + disk vraća karticu, na sezoni u kojoj se igra otvara polje, na polju pali run. Prelaz je jedan tween (560 / 440 ms): ime, Pip i Play su po jedan objekat od kartice do polja, nijedan kadar nije prazan, a predaja na `u = 1` ima 0 piksela razlike. Pip hoda tek poslije prelaza i vraća se sa stopala gdje je odšetao. Unos je zaključan dok prelaz traje. Obrisani su dock tokena, Play 836 × 180, `DailyChestCard` na biranju i `FieldPlayButton`. Seasons / Endless dobili su crtani ‹ i dvostruki prsten. U mocku je ostala jedna greška (`OpenTransition` pokriva tabove); u igri je riješena. Novi `season_home_smoke` + 5 ažuriranih testova; 55/56 smoke OK (`ui_button_click_smoke` pada i na masteru). [[../04-experience/design-drafts/home-v3-izvjestaj|izvještaj]] · [[../04-experience/design-drafts/home-v3-cd-brief|brief]]



- **Home v3 — runda 1 od CD-a testirana, brief za rundu 2** — paket `design_handoff_home_v3/` je cijeli (29 fajlova) i dodan u repo. Test u browseru je našao dvije vrste grešaka. (1) Strelice ne primaju klik: `CardNav` ima `pointer-events:none`, pa klik padne na karticu i otvori polje. Swipe po kartici ne postoji. Tap na tab usred prelaza mijenja karticu. Pip stoji na svakoj otključanoj sezoni. (2) Prelaz: od 224. do 308. ms kartica je prazna, pa se ime i Pip vrate na drugom mjestu. Dva Play dugmeta s pomakom na kraju. Trake kartice 0.327 / 0.363 ne poklapaju livadu 0.32 / 0.68. Brief dobija §9–§12: nalaze, pravila prelaza P1–P10 (ime, Pip i Play su jedan objekat; jedne trake) i prompt za korekcije. Kadrovi su u `design-drafts/home-v3-test/`; [[../04-experience/design-drafts/home-v3-cd-brief|brief]]



## 2026-09-26



- **Brief: Home puni redizajn (Claude Design)** — dva taba Free / Premium, manje teksta, novo Play dugme, daily chest samo na polju (već u igri), prelaz u livadu smije se promijeniti. Paket `design_handoff_home_v3/`; [[../04-experience/design-drafts/home-v3-cd-brief|brief]]



- **Home: cvijet na kartici, Play u tri koraka, chest samo na polju** — roster i ikona na vratima otključavanja crtaju odrezan cvijet u istom krugu (kartica se ne pomjera). Play na tuđoj kartici (zaključana ili premium) vraća na sezonu u kojoj se igra; na njoj otvara polje; na polju pokreće run. Daily chest je sakriven na biranju sezona i ostaje Gift na polju. Play dugme ostaje 836 × 180.



- **Camp kartica sezone — ikona i ime cvijeta** — iz `design_handoff_camp_season_link/`. Kartica 276 → **318** px, sekcija ispod 1289 → **1247** (stranica i dalje 1633, razmak 20). ★3 cvijet je isti okvir kao u listi (128, crtež 108) plus puno ime iz kataloga (Harvest Pumpkin), font 42 pa 38 pa 34, bez rezanja. Coin ikona 56, traka počinje u ravnini broja. Unlock, cijena 500 + 20 i tap na Home ostaju. `camp_season_link_smoke`, `camp_layout_smoke`, `camp_section_fixed_smoke` OK; [[../04-experience/design-drafts/camp-season-link-cd-brief|brief]]



- **Camp sitnice (bez Claude Designa)** — prazan Seeds tab više ne pali run: „Open meadow ↗" otvara polje aktivne sezone, Play ostaje tamo. Trade bar se sklanja dok je aktivan tab prazan (Seeds i Flowers). Odabir chipa je na pritisak, bez tweena pomaka, a prvi red ima 12 px zraka da gornji okvir odabira ne siječe scroll ispod tabova. Brief za karticu sezone (ikona + ime cvijeta) čeka CD: [[../04-experience/design-drafts/camp-season-link-cd-brief|camp-season-link-cd-brief]]



- **Sjeme i cvijet u okviru — preneseno u igru** — iz `design_handoff_plant_frame/`. Arena: cream pojas 14 → 8 px (T1) i 18 → 11 (T2), biljka 80 / 88 odrezana na vidljivi crtež, hint 12 px (10 van čipa, 2 preko ruba) crta se iznad rima; promjer čipa ostaje 134. Journal: slot 112 → 136, art 110, bez T1/T2/T3 i bez zelenog wella, red i dalje 200 px. Camp: kartica 489 × 176 i okvir 128 ostaju, well se ne crta, biljka 104 / 108 (Trade 84 / 88, sezona 46). Run: nema kruga ni wella, sadnica 120, pipovi 22 u kruni, kolizija r 26. Odrez je `draw_cropped_plant`; Home, korpa i biranje sezone i dalje koriste `FIT_FRAC` 0.36. Novi `plant_frame_fit_smoke` drži da biljka stane u okvir, info kolona Journala ostane široka, a čip i kolizija se ne pomjere. Svjesno: sjena sjemenke je `SEED_SHADOW_OFFSET` 70, coin i dijamant ostaju na 40; [[../04-experience/design-drafts/plant-frame-cd-brief|brief]]



## 2026-09-25



- **Brief: sjeme i cvijet u okviru (Claude Design)** — jedan vizuelni jezik na četiri mjesta, bez izmjene koda. Arena: krem rub tanji, merge-hint deblji od ruba, biljka samo malo veća, promjer čipa 134 ostaje. Journal i Camp: tamnozeleni well (`#22342A`) ne ide uz karticu, biljka puni okvir, T1 sustiže T2/T3; u Journalu van natpisi T1/T2/T3 i okvir raste u visinu natpisa. Run: okvir (krem krug 120 + well 84) ide van, sadnica ostaje prepoznatljiva, pipovi rijetkosti čitljivi, kolizija r 26. Uzrok male biljke: SVG platno 256 ne puni crtež, a Journal/run još skaliraju na 36 %. Paket koji CD vrati: `design_handoff_plant_frame/`; [[../04-experience/design-drafts/plant-frame-cd-brief|brief]]



- **Home polje sezone pass 2 — preneseno u igru** — iz `design_handoff_home_field_v2/`: odnos je obrnut. Livada je bila **606 od 1633 px (37 %)**, sada je **cijela stranica**, bez okvira i radiusa, a kontrole plutaju preko nje i zauzimaju ≈ 13 %. Trake su pomjerene na `[0.32, 0.68]` (nebo 0–523, daljina 523–1110, prednja 1110–1633) pa gornja grupa stoji cijela na nebu a donji red cijeli na prednjoj traci. Gore lijevo je **gift chest** (u polju je do sada bio sakriven — nova instanca iste `HomeGiftCard`, bez runtime reparenta) i **ispod njega korpa koja dijeli isti okvir 180 × 180**: lokot „Basket" · sjeme „Choose" + prsten pažnje · portret + **„+5 %"** u mint pilulici, pa je bonus stalno na ekranu. Gore desno je **jedna plocica za nadogradnje** (znak ︽ + dvije trake nivoa + zlatna tačka kad se može kupiti) umjesto dvije kartice koje su trošile 400 px; Magnet i Loot sele u bottom sheet 922, korpa u sheet 1326 — oba krem, isti obrazac. Donji red je **`Seasons 236 × 124 · Play 432 × 140 · Endless 236 × 124`** (bilo 300 × 124 gore i 656 × 176 + 360 × 176 dolje), Play centriran na x 540 i ne pomjera se kad se Endless otključa. Kontrast je riješen jezikom naljepnica: svaka kontrola je neprozirna s rubom 3 px ink (≥ 6,14 : 1 na najgoroj sezoni), svijetli tekst nikad ne stoji na livadi, a sjena znači „pritisni me". 13 mjesta je preraspoređeno u 4 dubine (88 · 116 · 136 · kruna 168, sve 20–30 % veće), Pip hoda u pojasu 778 × 131 ispred svih cvjetova — ništa nije pod keepout zonama. Ime sezone je 56 px na nebu, tagline otpada; čip izraslih nosi ikonu cvijeta iz chrome v2. Nove skripte `field_basket_button.gd` i `field_upgrades_button.gd`, novi `FieldOverlay` i `UpgradesOverlay` u sceni; obrisani `FieldTopRow`, `BasketCard`, stalni `FieldUpgradeStack`, `meadow_frame()` i tamni jezik stranice. Novi `home_field_overlay_smoke` (rectovi, dodir ≥ 120, block_hub_swipe, keepout, oba sheeta, tačno jedan loop); ažurirani `season_meadow_smoke`, `home_basket_picker_smoke`, `season_home_smoke`; suite 55/55, GUT 33/33; [[../04-experience/design-drafts/home-field-v2-cd-brief|brief + odstupanja]] · [[../04-experience/design-drafts/home-field-v2-izvjestaj|izvještaj]]



- **Brief: Home polje sezone pass 2 (Claude Design)** — livada prestaje biti prozor i postaje **stranica**: danas od 1633 px dobija samo **606 (37 %)**, a ostalih 980 troše četiri naslagana bloka (red „Seasons + ime sezone" 124, korpa 180, dvije kartice nadogradnji 192 + 192, Play red 180), pa Pip od 190 px hoda po traci visokoj nekoliko svojih visina. Od sada sve kontrole **plutaju preko livade**: gore lijevo **gift chest** (danas je u polju sakriven, vidi se samo na biranju sezone), ispod njega **korpa istog dizajna** koja otvara izbor sjemena trenutne sezone s portretima (jedan tip ispod drugog, +5 % spawn), gore desno **jedan ulaz u Magnet i Loot Boost** umjesto dvije stalne kartice, a dolje red **`Seasons · Play · Endless`** znatno manji nego danas (Play 656 × 176, Endless 360 × 176, Seasons 300 × 124) — i u varijanti bez Endlessa, prije kraja tutoriala. Mehanika je fiksna (nivoi 0–4, magnet 40 + 48 × nivo, loot ×1.0–×2.0, cijena 2 × ★1 cvijet, 13 mjesta s pragovima 1 / 5 / 10, korpa zaključana do prvog mergea). Glavni rizik je kontrast: chrome se seli s tamne stranice `#2E4733` na osam svijetlih pastelnih livada (`#E6F2DB` … `#FFC79E`) i tri trake svjetline, pa brief traži jedno rješenje za sve i keepout zone s novom tablicom 13 mjesta. Isporuka: zip `design_handoff_home_field_v2/` (`design/`, `assets/`, `godot/home_field_v2_export.json` + `ui_home_field.gd` + `field_tree.txt`); [[../04-experience/design-drafts/home-field-v2-cd-brief|brief]]



- **Hub chrome pass 2 + ikone valuta — preneseno u igru** — iz `design_handoff_hub_chrome_v2/`: trake su **dusk plum `#2A2233`** umjesto zelene `#1A241E` (ΔE prema Camp/Arena/karuselu 22–32, bilo 7–18 — chrome sada uokviruje tamne livade umjesto da izgleda kao njihova nijansa), footer je **144 px** (bio 180) i nosi **samo ikone**, a dodir ostaje cijeli slot 216 × 141. Aktivan tab se razlikuje na četiri načina (peach ploča, ikona u boji vs krem linija, 72 vs 64 px, indikator 72 × 8), ime taba je ostalo kao `tooltip_text`. Chipovi valuta su jedan **udubljen tamni well `#1F1926`** s krem brojem — boju nosi ikona, pa zlatno-na-zlatnom više ne postoji; treći chip broji **cvijeće** (`get_garden_crystal_total()`), dijamant izlazi iz huba i ostaje samo u run HUD-u (nema potrošnju u igri). Nove ikone **coina, sjemena i cvijeta idu kroz cijelu igru** — isti fajl u headeru, Campu, Shopu, na Home kartici sezone i kao **pickup u runu**, gdje je zamijenio proceduralni krug iz `coin_visual.gd`; `icon_seed_light` i `arena/icon_crystal` su ispali s poziva. Δ od 36 px koje je footer oslobodio otišlo je stranicama (1597 → **1633**) bez ijedne promjene mjere kartice: Camp sekcija 1289 / 1585, Arena polje 1589, Home kartica sezone 1136 uz dock i Play red 36 px niže, Shop i Journal duži skrol. Nova dva smokea (`hub_chrome_icons_smoke`, `run_coin_texture_smoke`) i šest ažuriranih (`hub_chrome_smoke`, `camp_layout_smoke`, `camp_section_fixed_smoke`, `arena_redesign_smoke`, `season_home_smoke`, `meta_hub_flow_smoke`); [[../04-experience/design-drafts/hub-chrome-v2-cd-brief|brief + odstupanja]] · [[../04-experience/design-drafts/hub-chrome-v2-izvjestaj|izvještaj]]



## 2026-09-24



- **Brief: Hub chrome pass 2 + ikone valuta (Claude Design)** — druga runda chromea: iz footera van imena tabova (ostaju samo ikone), nove intuitivne ikone za svih 5 tabova kao jedna porodica (Home = kućica; Camp vs Home moraju biti razlučivi na 64 px), footer sa 180 na 132–150 px uz dodir ≥ 120, i nova **zajednička ne-zelena boja** headera i footera (danas `#1A241E` se stapa s Camp `#2E4733` i Arena `#293D2E`). Header zadržava 143 px i lanac širina, ali treći chip više ne broji dijamante nego **cvijeće** (`get_garden_crystal_total()`) — dijamant nema potrošnju u igri i ostaje samo u run HUD-u. Glavni dio su **nove ikone coina, sjemena i cvijeta za cijelu igru**, ne samo za chrome: isti fajl se koristi na 20+ mjesta od 32 px (cijena u Campu) do 96 px (pickup u runu), a coin ikona zamjenjuje i proceduralni novčić koji run danas crta sam (`coin_visual.gd`) — brief nosi punu mapu mjesta, veličina i podloga (uključujući zamku „zlatna ikona na zlatnom chipu"). Visina koju footer oslobodi ide stranicama, ne karticama: Δ se raspoređuje po `PAGE_H` konstantama (Camp, Shop, Journal, Arena, Home polje), a za Home biranje sezone (apsolutni raspored `ui_stage.gd`) CD mora reći tačno gdje. Isporuka: zip `design_handoff_hub_chrome_v2/` (`design/`, `assets/icons/` sa svih 8 SVG-ova, `godot/hub_chrome_v2_export.json` + `ui_chrome.gd` + `hub_tree.txt`); [[../04-experience/design-drafts/hub-chrome-v2-cd-brief|brief]]



- **Camp pass 2 — preneseno u igru** — iz `design_handoff_camp_v2/`: kartica sezone pala s 422 na **276 px** (bez „Next free season" i „Details ↗", Unlock je pilula 300 × 120 s jednom riječju i lokotom dok fali), a sekcija Seeds/Flowers je **prikovana 20 px ispod nje i uvijek iste visine** (1253, odnosno 1549 bez kartice) — rupa koja je rasla s 215 na 375 px više ne postoji jer je `StackGap` obrisan. Red tabova nosi samo Seeds | Flowers (bez „Merge" prečice i podnaslova „Arena fuel" / „reward"), ime lijevo i broj tipova uz desni rub. Crtež u karticama je porastao ~45 % (okvir 104 → 128, crtež 66 → 96 / 100) uz istu karticu 489 × 176; rezervisani chip je sada isto 176 (badge „Kept · N / M" stoji u redu pipsa). Trade traka je bez „★☆☆ · 1 coin each" i „hold 10 / s", dugme je 300 × 120 s jednom riječju i ikonom (lokot / hold-stop), a držanje se sada **vidi**: fill je prodani dio gomile, svaki tik pošalje novčić 44 px do coin chipa (max 3) i chip dobije prsten, dok jedan tap kratko napuni i isprazni traku. Prazno stanje je bez rečenice objašnjenja, s manjim CTA (120 dodir / 100 vizuelno). Mehanika netaknuta (tap = 1, držanje = 10/s, cijene, rezervisano cvijeće, 500 + 20). Novi `camp_section_fixed_smoke`; ažurirani `camp_layout_smoke`, `camp_season_link_smoke`, `camp_trade_select_smoke`, `camp_hold_floor_smoke`, `camp_trade_hold_smoke`, `camp_crystal_select_smoke`, `camp_smoke_util`; suite 52/52, GUT 33/33; [[../04-experience/design-drafts/camp-v2-cd-brief|brief + odstupanja]] · [[../04-experience/design-drafts/camp-v2-izvjestaj|izvještaj]]



- **Home v2: dvije izvedbe, ostaje desktop** — PR #2 („Home season select v2 stage", Cursor agent) donio je drugu izvedbu istog ekrana (`game/themes/home_season/*.tres`, `home_season_token.gd`, `home_season_styles.gd`, uz zadržan `ui_home.gd` i `home_unlock_burst.gd`). Mergean je strategijom `ours` — ostaje desktop izvedba jer je ona u igri, provjerena smokeovima i screenshotovima, a Journal, Shop i Arena su građeni na `ui_stage.gd` tokenima iz nje. Varijanta iz PR-a nije u stablu; `git log` je čuva ako ikad zatreba.



- **Brief: Camp pass 2 (Claude Design)** — druga runda čišćenja Campa: gore van „Next free season" i „Details ↗" (tap na karticu i dalje vodi na Home), Unlock ostaje samo riječ „Unlock" i prestaje biti 988 × 132 px; sekcija Seeds/Flowers se prikiva uz karticu sezone i dobija fiksnu visinu (danas pluta pa rupa u sredini ide 215–375 px); iz reda tabova van „Merge" prečica, iz tabova podnaslovi „Arena fuel" / „reward"; art sjemena i cvijeta raste unutar iste kartice 489 × 176 (danas okvir 104, crtež 66/70); iz Trade bara van „★☆☆ · 1 coin each" i „hold 10 / s", dugme manje (danas 430 × 120), isto i u praznom stanju oba taba. Mehanika ostaje fiksna (tap = 1, držanje = 10/s, cijene po rijetkosti, rezervisano cvijeće, 500 + 20), a držanje mora ostati otkrivljivo bez rečenice. Isporuka: zip `design_handoff_camp_v2/` (`design/`, `assets/`, `godot/camp_v2_export.json` + `ui_camp.gd` + `camp_tree.txt`); [[../04-experience/design-drafts/camp-v2-cd-brief|brief]]



- **Arena — prostor umjesto HUD-a** — uklonjeni `ArenaHud` red (dnevni zadatak + stash), `HintLine` traka (13 poruka), `ComboMeter` pilula i `Done` dugme; ostaje samo polje. Playfield raste sa 1133 na **1553 px** (44 px pojasa dolje ostaje NavLockPillu), gnijezdo munchera ide sa 310 na 108 px od vrha stranice, a vreća i Pip 172 px niže; spawn dobija cijelu visinu (combo keepout otpao, `GRID_DENSE_ABOVE` 24 → 32). **Mehanika je netaknuta**: dnevni zadatak, garden stash, combo + coini, pour lockovi i leftover vacuum rade kao prije. Bez Done dugmeta sesija se završava sama — nav lock stoji dok ima sjemenki na polju, prvi tap na vreću otvara sesiju (`_start_session_if_needed`, čisti pour lockove), a `_end_session_if_settled` je zatvara kad polje ostane prazno (sve spojeno pa ostatak vraćen u vreću, ili je muncher pojeo sve); „Back to Camp" u „You need more seeds" overlayu je jedini ručni izlaz. Feedback bez HUD-a: Pip poskok, T3 kristal odleti u gornji desni ugao i nestane, combo nagrada javlja „+N" pop kod coin chipa (`meta_hub_controller.show_coin_earn_pop`), odbijen tap na vreću = punch vreće umjesto teksta. Merge Hint booster (IAP) svoju poruku sada dobija u oblačiću iznad vreće (`arena_cue.gd`, zamijenio `arena_hud.gd`). Novi `arena_session_end_smoke`, prepisani `arena_redesign_smoke` i `arena_nav_lock_smoke`, očišćeni `arena_combo_smoke` / `arena_daily_smoke`; suite 51/51; [[../04-experience/design-drafts/merge-arena-cd-brief|brief § Izmjena]]



- **Shop redizajn (Claude Design)** — iz `design_handoff_shop/`: pozadina `#2E4733`, jedan skrol sa 4 sekcije (Looks · Seasons · Boosters · Support) i sticky red chipova sa scroll-spyjem. Kozmetika je grupisana po slotu i ima pregled „Now | With it“ (staza i Pip iz `UiRun` × modulate, stranica Albuma sa zlatnim ramom); kupovina za coine ide u dva tapa („Buy & wear“ → „Spend N coins?“ → „Buy for N“), kupljeno se odmah nosi, a −N leti ispod coin chipa (`meta_hub_controller.show_coin_spend_pop`). Poruke stoje na kartici (ok 2,4 s, fail do sljedećeg tapa, pending žut) umjesto jedne `StatusLabel` linije. Season kartice su u mood boji s rosterom 3 × 2 i taglineom: „Get …“, „Play it on Home ↗“ kad je kupljena, Ember Fen „COMING SOON“ bez cijene. Boosteri: zaliha, „Use one“, „Go to Arena ↗“ kad je hint aktivan, „Bag is full“ na punom bagu. Support: Remove Ads, Starter Pack sa sadržajem u 3 chipa, Restore (samo van stub moda) i fair note. Jedna IAP kupovina u isto vrijeme (pulsirajuće „Waiting for store…“, ostalo 50 %). Novi `ui_shop.gd`, `ui_shop_buttons.gd`, `shop_cosmetic_preview.gd`, `shop_cosmetic_card.gd`, `shop_purchase_status.gd`, `shop_price_tag.gd`, `shop_jump_chip.gd`; `PipDraw.draw_pip` dobio `palette_override`. Novi `shop_booster_guard_smoke`, prepisani `shop_open_smoke` i `shop_cosmetic_buy_smoke`; **popravljen `shop_nav_smoke`** koji je vješao suite (statička `GameState` referenca u `--script`); [[../04-experience/design-drafts/shop-cd-brief|brief + odstupanja]] · [[../04-experience/design-drafts/shop-izvjestaj|izvještaj]]



## 2026-09-23



- **Brief: Shop (Claude Design)** — pravila iz koda (5 kozmetika 120–250 coina po slotovima, 2 boostera €0.99, 4 season packa €2.99–€3.49, Remove Ads €3.99, Starter Pack €1.99, Restore samo van stub moda), današnji raspored i 12 problema (jedini neredizajnirani ekran, kozmetika se kupuje naslijepo, tekst 16–28 px, feedback u jednoj liniji, dijamanti bez potrošnje, Ember Fen ćorsokak). Format kao za polje sezone: sloboda, **jedan dizajn**, zip paket `design_handoff_shop/` (`design/`, `assets/`, `godot/shop_export.json` + `ui_shop.gd` + `shop_tree.txt`); [[../04-experience/design-drafts/shop-cd-brief|brief]]



- **Journal / Bloom Album (1a)** — iz `design_handoff_journal/`: krem stranica, naslov „Bloom Album" u ink, red 1032×200 (ime + ★ + caption, tri slota 112: prazan prsten / bloom well / T3 gold kvadrat, NEW pilula gore lijevo + halo). Sezonska poglavlja s „N / 6 kept" i lokotom ako sezona nije otvorena. NEW ostaje vidljiv cijelu posjetu (ranije je `mark_collection_journal_viewed` gasio bedž u istom frameu); tab badge se i dalje briše na otvaranje, a odlazak sa stranice gasi NEW. Auto-scroll na prvi NEW. Golden Album frame + plaketa kad je `journal_gold` opremljen. `journal_new_snapshot_smoke` + `collection_journal_smoke` OK; paket `design_handoff_journal/` je u repou; [[../04-experience/design-drafts/journal-cd-brief|brief + odstupanja]] · [[../04-experience/design-drafts/journal-izvjestaj|izvještaj]]



- **HOME-20: Home Season Stage v2 — prepravljeno 1:1 po dizajnu** — prvi prenos se izlivao van ekrana (Home kolona 1286 px: stari Daily gift je imao min. širinu 438 px). Sada je raspored iz `design_handoff_home_v2/design/SeasonStage.dc.html` apsolutan: kartica 1032×1100 na (24, 24), dock 1080×222 na (0, 1148), Play 836×180 + Gift 180 na (24, 1394), toast na 250. Nova `HomeSeasonCard` crta SeasonArt (pruge, placeholder labela, lokot / prsten 520, bedž, strelice 96/132) → naslov 170 → roster (3 × 236 ili 6 × 214) → akcija po stanju (Open meadow · UnlockPoster s barovima · PriceTag + Buy · Coming soon). Dock (`SeasonBrowser` + `HomeDockToken`): broj / lokot + bar / dijamant / Soon / ✓, ▶ tačka, podizanje fokusa 120 ms, shake 180 ms + crveni obrub. Swipe na kartici s pregledom susjedne, klizanje 1080 px 280 ms, rubber-band 40 px; tokeni reaguju na otpuštanje, drag ide hubu. Unlock trenutak 420 ms (prsten, barovi se prazne 200 ms, boja lock → mood), toastovi "… unlocked · now playing", "Unlocked in Camp · now playing", "… is yours · now playing", "Unlock … first". Tutorial hint (oblačić + pulsirajući prsten oko Play). Nunito variable (OFL, `game/assets/fonts/nunito/`) samo za Home biranje; header/footer ostaju nepromijenjeni hub chrome. Boje prate HTML (mix sa zaokruživanjem, WCAG luminansa; poluprozirni rubovi se računaju kao neprozirni). Pikselna razlika dizajn vs igra u sadržaju 2–3 % (anti-aliasing teksta). Svjesna odstupanja: Country Bloom roster koristi pravi art igre umjesto `ph_*` placeholdera; otključana a neaktivna sezona dobija "PREVIEW · UNLOCKED / OWNED" (u mocku nije nacrtana); cijena je store string (€2.99); prije prve runde Gift stoji bez tačke. Obrisani v1 `ui_home.gd`, `home_progress_indicator.gd`, `home_premium_header.gd`, `home_bar.gd`, `home_unlock_burst.gd` i TopRow. Usput (HOME-19 polje): redoslijed livada → korpa → nadogradnje → Play (runtime `move_child` ga je kvario), jedan ▶ na Play, čitljiv "‹ Seasons". `season_home_smoke` prepisan (tačni rectovi, ništa van stranice, stanja, swipe, unlock, kupovina, Camp dolazak, poklon, hint); 47/48 smokeova OK (`shop_nav_smoke` pada kao i prije — statička referenca na `GameState` u `--script`). greske-katalog #17–#19



## 2026-09-22



- **Fail loot coini** — `finish_run` na failu koristi `ceil(50%)` kao `_halve_seed_bag`, da 1 coin ne padne na 0 (`round(0.5)==0` na desktopu).



- **HOME-19: Home — polje sezone u Godotu** — iz `design_handoff_home_field/`: livada 1032×605 na `#2E4733` s 13 stash-gated mjesta (1/5/10) i Pip 190; Seasons 300×124 uvijek dok je polje otvoreno; korpa 1032×180 + Choose; Magnet / Loot Boost kartice 192 px; Play 656×176 / Endless 360×176; picker bottom sheet 1080×1308, red 148; čvorovi ostaju u `HomeColumn` (bez runtime reparenta — CAMP-04 zamka); `season_meadow_smoke` / `home_basket_picker_smoke` / `season_home_smoke` OK



- **Handoff: Home — polje sezone (Claude Design)** — paket u `design_handoff_home_field/`: livada kao uokvireni prozor 1032×605 na `#2E4733`, 13 mjesta (pragovi 1/5/10), jedan dizajn bez varijanti, `godot/field_export.json` + `ui_home_field.gd`; [[../04-experience/design-drafts/home-field-cd-brief|brief]]



- **Run redizajn (Claude Design, smjer A)** — iz `design_handoff_run/`: tamna livada i tri košene staze (pruge idu sa scrollom), HUD 460×156 timer chip + prsten, Pause 128 px, companion / basket / coin+seed brojači (diamond samo kad je > 0), pickupi 96/120/88 s istom kolizijom, prepreke stump+stone (ovratnik, season tint; kolizija ostaje 64×64), magnet prsten iz `get_magnet_radius()`, fail 0,46 s / finish 0,62 s, Quit = fail loot bez revivea. Novi `run_redesign_smoke`; `run_smoke` / `season_run_smoke` prate novi HUD. Mehanika (§2) netaknuta. [[../04-experience/design-drafts/run-cd-brief|brief]]



- **Brief: Run — lane runner (Claude Design)** — pravila iz koda (3 lanea, swipe 0,12 s, 60 s, coin/seed/diamond/prepreka, magnet, Basket +5 %, fail 50% / finish 100%), pun ekran (ne hub chrome), HUD danas, 10 problema, gotov prompt §9; loot ekran van scopea; handoff cilj `design_handoff_run/`; [[../04-experience/design-drafts/run-cd-brief|brief]]



- **Brief: Home — polje sezone (Claude Design)** — pravila polja iz koda (korpa +5 %, Magnet / Loot Boost 4 nivoa × 2 cvijeta, Play / Play Endless, livada i Pip), današnji raspored, 11 problema i gotov prompt. Novi format: CD dobija slobodu da unaprijedi dizajn i isporučuje **jedan dizajn** bez varijanti, uz paket spreman za Godot (`design_handoff_home_field/godot/field_export.json` u šemi Home paketa, zip u chatu); [[../04-experience/design-drafts/home-field-cd-brief|brief]]



## 2026-09-21



- **Home redizajn — biranje sezone (Claude Design, smjer 1a Season Trail)** — iz `design_handoff_home/`: dvije trake s 3 slota zamijenjene jednom vertikalnom kolonom kartica (harmonika: tačno jedna otvorena, tween visine 0,22 s) — besplatni put redom, red „Premium seasons“ (tačkice mood boja, „4 ↓“) i premium kartice ispod; kartica sezone u 5 varijanti (zatvorena · otvorena s rosterom od 6 cvjetova i „Open meadow ↗“ · kompaktni next lock · puni unlock poster · premium pregled) i 10 stanja, zaključane i coming-soon boje se računaju iz mood boje; Unlock na posteru troši odmah uz prsten i „New“ čip; dolazak iz Campa dočekuje otključanu sezonu s „New“; premium kupovina („Get {season} · cijena · one-time“ → „Purchasing…“ → kupljena i aktivna); **Play pokreće run u aktivnoj sezoni odmah** (čip s imenom sezone), polje sezone samo s kartice; TopRow = Daily gift + „N / 4 free seasons“; pozadina `#2E4733` kao Camp; na Home ništa ne blokira hub swipe. Obrisani Browser, mrtav `SeasonUnlockSheet`, unlock gate/progress (s `split` režimom), roster panel, brežuljci, `PlayThemeBadge`. Shop zadržava `SeasonPackCard`; Ember Fen = Coming soon kartica. Polje sezone zadržava raspored (daily gift je sada samo na biranju). Novi `season_home_smoke`, ažurirani `season_meadow_smoke` / `camp_season_link_smoke` (oba season smokea čuvaju pravi save); [[../04-experience/design-drafts/home-season-select-cd-brief|brief + odstupanja]] · [[../04-experience/design-drafts/home-season-select-izvjestaj|izvještaj]]



## 2026-09-16



- **CD capability test — provjera paketa** — CD paket instaliran u `game/_cd_sandbox/` + `docs/_cd_sandbox/` (ne commitati); headless provjera (glTF/OBJ ✅, SurfaceTool mesh obrnut winding, `.tscn` bez `uid` ✅) i benchmark na laptopu + emulatoru Pixel_4_API33. Glavni nalaz: pulsiranje pravih arena chipova (`_process → queue_redraw` cijelog chipa) 29 chipova = 84 fps laptop / **10 fps emulator** (statično 490 / 49), dok sjene i broj tweenova ne koštaju mjerljivo; [[../04-experience/design-drafts/cd-capability-test-izvjestaj|izvještaj]] · [[../04-experience/design-drafts/cd_response|odgovor za CD]] · greske-katalog #14, #15



- **Swipe pager clip** — svaka stranica huba crta samo unutar svog pravougaonika (`clip_contents`); brda livade iz Arene više ne prekrivaju donji desni ugao Campa (Trade bar), a brežuljci s Home ne ulaze u Journal; guard u `meta_hub_flow_smoke`



- **Camp redizajn (Claude Design, smjer 1b)** — iz `design_handoff_camp/`: hero kartica sljedeće besplatne sezone na vrhu (422 px: "Next free season", Coins + ★3 cvijet s barovima, "Details ↗" → Home, Unlock s podnaslovom šta fali); ispod jedna sekcija s tabovima **Seeds · Flowers** (broj tipova, "Arena fuel" / "reward") + prečica **Merge** → Arena, grid 2 × do 4 reda (ostatak se skrola), prazna stanja s CTA ("Play a run ↗" / "Merge in Arena ↗") i **jedan Trade bar** (odabrani tip, cijena "N coins each", "Trade / hold 10 / s", "+N" leti do coin chipa u headeru, mint "empty — switched here"); novi chip za sjeme i cvijet (cream krug / gold kvadrat + tamni well, ★☆☆, CountPill, PricePill); **novo pravilo:** ★3 cvijeće koje sljedeća sezona traži nosi `Kept · N / 20`, držanje Trade staje na granici (amber "Hold stopped · … keeps 20 of these"), tap prodaje dalje (pink "needs N more"); Unlock troši odmah uz burst na kartici, pa Home; `UiClickButton.repeat_guard`; uklonjeni `UpgradeCards`, `StatusToast`, cliff labele i stari `seed_bag_chip` / `crystal_stash_chip`; novi `camp_hold_floor_smoke`, ažurirani ostali `camp_*_smoke` (backup/restore save-a); [[../04-experience/design-drafts/camp-cd-brief|brief + odstupanja]]



## 2026-09-12



- **Merge Arena redizajn (Claude Design, smjer B)** — iz `design_handoff_merge_arena/`: raspored 120 HUD / 128 hint / polje / Done 140 (+60 px do footera, NavLockPill više ne pokriva Done); naslov ukinut; sjemenka = cream rim + tamni well (T1 krug, T2 zaobljen kvadrat s unutrašnjim prstenom, ★3 gold + isprekidan prsten), bez `T2` natpisa; rešetkasti spawn (`UiArena.spawn_slots`) — 30 sjemenki bez preklapanja na 1133 px; vreća 214×178 s brojačem i 3 tipa koja vire; Muncher 104 px sa 6 stanja razlučivih bez boje + gnijezdo; livada bujnija sa T3 (crossfade 0,6 s); StashCounter + T3 trenutak (prsten, kristal leti u brojač, punch); combo pluta u polju (+2 coina osvježi header); DailyTask pill s precrtom; overlay "You need more seeds!" samo preko "Back to Camp"; 13 kraćih poruka; T3 poruka koristi pravo ime cvijeta; nova `cta` varijanta dugmeta; novi `arena_redesign_smoke`; ažurirani `arena_daily_smoke` / `arena_feel_a_smoke` / `arena_leftover_b_smoke`; [[../04-experience/design-drafts/merge-arena-cd-brief|brief + odstupanja]]



## 2026-09-11



- **Hub chrome (Claude Design, smjer B)** — header i footer iz CD handoffa (`design_handoff_hub_chrome/`): tamna livadska traka `#1A241E` s 3 px rubom, ista na svih 5 stranica i produžena u safe area; header = Coins · Seeds · Diamonds (chip 296×100, broj 48 px kroz `UiChrome.format_count` → `12,450` / `1.2M`) + **Settings** (vraćen s Home u header — poništava Bug-022 t. 3; tap = placeholder toast do D0-P ekrana); footer 180 px, 5 `HubTab` (ikona + labela uvijek vidljiva, aktivan = peach tile + tamni ink), `ActiveIndicator` prati prst preko `SwipePager.get_scroll_page()`, Journal badge iz `count_collection_journal_news()`, nav lock = gold rub + `NavLockPill` "ROUND IN PROGRESS" + neaktivni tabovi 60 %; novi `ui_chrome.gd`, `hub_pressable.gd`, `hub_tab.gd`, `hub_icon_button.gd`, 16 SVG u `assets/ui/chrome/`; Home `FieldUpgradeStack` na mjestu starog Settingsa; novi `hub_chrome_smoke`, ažurirani `meta_hub_flow_smoke` / `arena_nav_lock_smoke` / `season_meadow_smoke`; [[../04-experience/design-drafts/hub-header-footer-cd-brief|brief + odstupanja]]



## 2026-09-08



- **CAMP-06 Camp polish (runda 4)** — hold trguje 10/s (`TRADE_HOLD_RATE`, prije 6); ime/brojčanik/cjenovnik vraćeni na vertikalni centar okvira (uklonjen `RightWrap`/`TextTopSpacer` iz runde 3 — slika ostaje ~15 px niža, svjestan izbor, okvir ostaje ~119 px); header i link-season kartica prate **svaki pojedini trade** uživo (`_refresh_live_chrome()` zove `refresh_top_bar` na hub-u i `season_link_card.refresh()` iz brzog hold-puta, ne više samo iz punog `_refresh_ui`); `camp_trade_hold_smoke` kodira 10/s i žive brojeve usred holda



- **CAMP-06 Camp polish (runda 3)** — okvir chipa niži ~150→~119 px bez diranja elemenata: prazan spacer ispod ikone zamijenjen `RightWrap`-om koji desnu stranu spušta za izmjerenu visinu zvjezdica (isto poravnanje, manje praznine), padding 6→5; link-season `SeasonLinkSpacer` skriven a `SeasonUnlockProgress` dobio EXPAND pa blok stoji u sredini između naslova i dugmeta; balans-spacer na vrhu obje kolone spušta coin i cvijet na tačan vertikalni centar polovine; slotovi se mjere (`get_combined_minimum_size`) umjesto fiksnih konstanti pa barovi i brojevi padaju red-u-red; linija ide do dugmeta, jednako odmaknuta kao od naslova (`CAMP_VLINE_INSET` 18, separacije 8/8); `camp_season_link_smoke` dobio geometrijske tvrdnje (ikone i barovi u istom redu, ikone na centru, jednaki razmaci linije)



- **CAMP-06 Camp polish** — chip: zvjezdice u fiksnom slotu + spacer ispod ikone (ikona centrirana s tekstom), ime centrirano između ikone i broja, count pill = visina/zaobljenost price pilla (`PILL_H` 60, radius 8); swipe/drag skrol preko chipova (`drag_scroll.gd`, tap tek ispod 12 px pomaka) i `vertical_scroll_mode = 3` (bez trake); sva tri dugmeta 460×64 centrirana, Trade dugmad `price` varijanta (#FFE8B8) s providnom ispunom kad nema selekcije; **Trade = 1 sjeme po tapu**, držanje 6/s uz automatski prelazak na sljedeći tip (`UiClickButton.auto_repeat`, save odgođen do otpuštanja); SeasonLink kolone dijele slotove (zvjezdice/slika/ime/broj/bar) pa su slike i barovi na istoj visini, linija 72 % visine reda



## 2026-09-06



- **CAMP-06 Camp fill** — bez Pip's Garden; Seeds/Flowers/Link ~⅓ bez vanjskog scrolla; SeasonLink simetrija + deblja kratka linija; chip ime lijevo + broj desno; debug design stash; [[../03-content/ideje-camp-fill|hub]] · [[../06-production/plan-prompts-camp-fill|freeze]]



- **CAMP-05 Camp row** — editor fixture Bloom+Frost, paid locked; chip red (ikona 80, samo popunjene ★, ime/broj desno); SeasonLink iste dimenzije kao Seeds/Flowers; [[../03-content/ideje-camp-row|hub]] · [[../06-production/plan-prompts-camp-row|freeze]]



- **CAMP-04 Camp read** — SeasonLink dva stupca coins|flower; Unlock širina = Exchange; chip poster-stack (ikona, 3-slot zvijezde, ime, broj); scroll 420; [[../03-content/_archive/ideje-camp-read|hub]] · [[../06-production/_archive/plan-prompts-camp-read|freeze]]



- **HOME-18 Poster fit** — locked 🔒+ime vraćen na sredinu (`CenterTitle` CENTER); `%UnlockGate` `anchor_top` 0.60; shared poster divider + coin 40 / flower 92; `watermelon` izbačen (Bloom 6 tipova); [[../03-content/ideje-home-poster-fit|hub]] · [[../06-production/plan-prompts-home-poster-fit|freeze]]



- **HOME-17 Unlock poster** — jedan ★3 po sezoni; shared coin+cvijet poster na Home gate i Camp SeasonLink; basket prikazuje sva sjemena (locked siva); prazan basket i claimable daily chest blink+shake; title-TOP / gate 0.26 / watermelon ★2 **superseded** HOME-18; [[../03-content/_archive/ideje-home-unlock-poster|hub]] · [[../06-production/_archive/plan-prompts-home-unlock-poster|freeze]]



## 2026-09-03



- **Playtest fixture** — debug boot stavlja **22** T1 `pumpkin` (★3) u `seed_bag` (uz 19 pumpkin cvijeća)



- **Star-3 unlock + Journal swipe + Camp link** — Journal staggered rows (nema 49-row hitch na swipe); free S2+ = 500 coins + 20 rarity-3 T3 **prethodne** sezone, `unlock_free` troši oba; Bloom roster + `watermelon`; kamp kartica = Home locked poster, Unlock gumb (gold kad može) = Home + 0.4 s + spend; Seeds/Flowers scroll **280**; debug fixture S1 + 19 pumpkin; [[../06-production/plan-prompts-star3-unlock-hub|freeze]] · [[../03-content/ideje-sezone-ekonomija|ekonomija]]



## 2026-09-02



- **CAMP-03 CAMP3-C** — kamp kartica next locked free sezone (barovi + Unlock); Unlock vodi na Home locked poster, ne `unlock_free`; [[../03-content/ideje-camp-link|hub]] · [[../06-production/plan-prompts-home-camp-field|prompti]] CAMP3-C ✅



- **CAMP-03 CAMP3-B** — Flowers chip `rarity_bg` kao Seeds; Exchange auto-select sljedeći ASC nakon deplete; crystal grid ASC; [[../03-content/ideje-camp-link|hub]] · [[../06-production/plan-prompts-home-camp-field|prompti]] CAMP3-B ✅



- **CAMP-03 CAMP3-A** — Seeds/Flowers samo naslov; GardenCliff/BagLabel/CrystalTotalLabel hidden; scrollovi 220→242; UpgradeCards ostaju hidden; [[../03-content/ideje-camp-link|hub]] · [[../06-production/plan-prompts-home-camp-field|prompti]] CAMP3-A ✅



- **HOME-16 FIELD-D** — Magnet pa Loot Boost kompaktno ispod Settings na otvorenom polju; kamp `%UpgradeCards` hidden; spend `try_upgrade_*("")` 2 T3 ostaje; [[../03-content/ideje-home-meadow-field|hub]] · [[../06-production/plan-prompts-home-camp-field|prompti]] FIELD-D ✅



- **HOME-16 FIELD-C** — hub swipe Journal/Camp dok je season field otvoren; Stage van `block_hub_swipe`; Daily/Basket/Settings/chip/PlayRow u grupi; session ostaje open na CAMP/MAIN hop; karusel Stage i dalje blokira; [[../03-content/ideje-home-meadow-field|hub]] · [[../06-production/plan-prompts-home-camp-field|prompti]] FIELD-C ✅



- **HOME-16 FIELD-B** — basket picker jedan stupac, bez `PickerScroll`; `%PickerPanel` visina wrap title + T3 redovi + footer; T3/★3/Clear+Close ostaju; [[../03-content/ideje-home-meadow-field|hub]] · [[../06-production/plan-prompts-home-camp-field|prompti]] FIELD-B ✅



- **HOME-16 FIELD-A** — claimed Daily overlay title Come back tomorrow; body `Daily chest already opened today.`; `claim_daily_chest` already-claimed isti trim; caption Back tomorrow ostaje; [[../03-content/ideje-home-meadow-field|hub]] · [[../06-production/plan-prompts-home-camp-field|prompti]] FIELD-A ✅



- **HOME-16 FIELD-P0 + CAMP-03 CAMP3-P0** — docs freeze: Daily overlay body; basket bez scrolla; hub swipe u polju; Magnet/Loot na polju; kamp Seeds/Flowers naslov +10%; Flowers = Seeds; next-lock kartica → Home; CAMP2-A superseded; [[../03-content/ideje-home-meadow-field|HOME-16]] · [[../03-content/ideje-camp-link|CAMP-03]] · [[../06-production/plan-prompts-home-camp-field|prompti]] FIELD-P0 ✅ CAMP3-P0 ✅ → A–D / A–C (nema `game/` u P0)



- **HOME-15 DOCK-D** — Home Daily caption samo Tap to open / Back tomorrow; tap ne `claim_arena_daily`; arena HUD ostaje; [[../03-content/ideje-home-meadow-dock|hub]] · [[../06-production/plan-prompts-home-meadow-dock|prompti]] DOCK-D ✅



- **HOME-15 DOCK-C** — Basket 336×104 ispod Daily; PlayRow Seasons|Play|Endless; chip ne close; `meadow_safe_rect` + Basket; [[../03-content/ideje-home-meadow-dock|hub]] · [[../06-production/plan-prompts-home-meadow-dock|prompti]] DOCK-C ✅



- **HOME-15 DOCK-B** — meadow flowers `plant_tier = 3`; isti crystal draw kao BasketVisual; count 12–14 ostaje; [[../03-content/ideje-home-meadow-dock|hub]] · [[../06-production/plan-prompts-home-meadow-dock|prompti]] DOCK-B ✅



- **HOME-15 DOCK-A** — basket picker: T3 ikona iznad imena; ★3 (`pumpkin`) selectable; Clear+Close stacked footer; [[../03-content/ideje-home-meadow-dock|hub]] · [[../06-production/plan-prompts-home-meadow-dock|prompti]] DOCK-A ✅



- **HOME-15 DOCK-P0** — docs freeze meadow dock: T3/★3 picker; Basket ispod Daily; Seasons u PlayRow; Daily bez arena streaka; [[../03-content/ideje-home-meadow-dock|hub]] · [[../06-production/plan-prompts-home-meadow-dock|prompti]] DOCK-P0 ✅ → A–D



## 2026-09-01



- **HOME-14 LIFE-D** — MeadowPip Walk/Sniff/Sleep u `meadow_safe_rect`; close/karusel hide; PipPortrait off; [[../03-content/ideje-home-meadow-life|hub]] · [[../06-production/plan-prompts-home-meadow-life|prompti]] LIFE-D ✅



- **HOME-14 LIFE-C** — 13 dekorativnih cvjetova u `meadow_safe_rect` (Daily/Settings/chip/PlayRow); clip SeasonField; smoke 12–14 + no chrome overlap; [[../03-content/ideje-home-meadow-life|hub]] · [[../06-production/plan-prompts-home-meadow-life|prompti]] LIFE-C ✅



- **HOME-14 LIFE-B** — PlayRow Basket/Play/Endless **320×96**, shrink-center; karusel samo Play iste visine; [[../03-content/ideje-home-meadow-life|hub]] · [[../06-production/plan-prompts-home-meadow-life|prompti]] LIFE-B ✅



- **HOME-14 LIFE-A** — karusel Play nikad run; locked/unowned → `snap_carousel_to_active`; playable → polje; polje Play → run; [[../03-content/ideje-home-meadow-life|hub]] · [[../06-production/plan-prompts-home-meadow-life|prompti]] LIFE-A ✅



- **HOME-14 LIFE-P0** — docs freeze meadow life: Play 3-koraka (nikad run s karusela); jednaki PlayRow; 12–14 cvjetova u chrome-safe zoni; MeadowPip hod/njuh/spavanje; [[../03-content/ideje-home-meadow-life|hub]] · [[../06-production/plan-prompts-home-meadow-life|prompti]] LIFE-P0 ✅ → A–D



- **HOME-13 CHROME-E** — `%SeasonNameChip` gore (ime sezone); tap/Back/Escape → `close_season_field`; `%SeasonsButton` UniqueName hidden; [[../03-content/ideje-home-meadow-chrome|hub]] · [[../06-production/plan-prompts-home-meadow-chrome|prompti]] CHROME-E ✅



- **HOME-13 CHROME-D** — Play Endless samo u otvorenom polju, desno od Play; `set_active_season(home_season_field_id)` pa Hard; karusel hidden; [[../03-content/ideje-home-meadow-chrome|hub]] · [[../06-production/plan-prompts-home-meadow-chrome|prompti]] CHROME-D ✅



- **HOME-13 CHROME-C** — Basket samo u otvorenom polju, lijevo od Play; picker `types_for_season` ∩ unlocked; T3 `CampPlantDraw`; `clear_loadout` van poola; [[../03-content/ideje-home-meadow-chrome|hub]] · [[../06-production/plan-prompts-home-meadow-chrome|prompti]] CHROME-C ✅



- **HOME-13 CHROME-B** — `%FieldBackdrop` full-bleed MainMenu tint iza Daily/Settings/Play; karusel tamni bg; `SeasonTheme.home_field_tint`; [[../03-content/ideje-home-meadow-chrome|hub]] · [[../06-production/plan-prompts-home-meadow-chrome|prompti]] CHROME-B ✅



- **HOME-13 CHROME-A** — `%PipPortrait` i `%MeadowPip` hidden; wander stop; UniqueName ostaje; smokes `season_home_smoke` / `season_meadow_smoke`; [[../03-content/ideje-home-meadow-chrome|hub]] · [[../06-production/plan-prompts-home-meadow-chrome|prompti]] CHROME-A ✅



- **HOME-13 CHROME-P0** — docs freeze meadow chrome: Basket/Endless samo u polju; full-bleed; Pip van; name-chip natrag; [[../03-content/ideje-home-meadow-chrome|hub]] · [[../06-production/plan-prompts-home-meadow-chrome|prompti]] P0 ✅ A–E



- **HOME-12 MEADOW-C** — jedan `MeadowPip` na SeasonField; Tween wander među cvijećem otvorene sezone; IGNORE; isti node za Frost; [[../03-content/ideje-home-meadow|hub]] · [[../06-production/plan-prompts-seed-meadow|prompti]] MEADOW-C ✅



- **HOME-12 MEADOW-B** — 6–10 dekorativnih cvjetova iz `seed_type_ids` otvorenog fielda; `apply_season` rebuild; IGNORE; [[../03-content/ideje-home-meadow|hub]] · [[../06-production/plan-prompts-seed-meadow|prompti]] MEADOW-B ✅



- **HOME-12 MEADOW-A** — jedan `SeasonField` + `apply_season`; Play/tap playable → polje; Play na polju → run; Seasons → karusel; smoke `season_meadow_smoke`; [[../03-content/ideje-home-meadow|hub]] · [[../06-production/plan-prompts-seed-meadow|prompti]] MEADOW-A ✅



- **SEED-01 SEED-C** — T1–T3 fallback draw (hash paleta; frost T2 nije clover 3-list); pour `SeedCatalog.all_type_ids()` ∩ bag; smoke `seed_draw_pour_smoke`; [[../03-content/ideje-seed-pool|hub]] · [[../06-production/plan-prompts-seed-meadow|prompti]] SEED-C ✅



- **SEED-01 SEED-B** — Bloom album `SeedCatalog.all_type_ids()` (49); Frost locked dok nije discovered; camp Trade/Exchange `get_seed_display_name`; [[../03-content/ideje-seed-pool|hub]] · [[../06-production/plan-prompts-seed-meadow|prompti]] SEED-B ✅



- **SEED-01 SEED-A** — `SeedCatalog`; `seed_type_ids` = roster merge id; Bloom CHAIN 7 ostaje; Frost run pool `frost_snowdrop` (nije clover); [[../03-content/ideje-seed-pool|hub]] · [[../06-production/plan-prompts-seed-meadow|prompti]] SEED-A ✅



- **plan-prompts-seed-meadow** — SEED-01 + HOME-12 copy-paste u jednom fajlu (1 SEED-A … 6 MEADOW-C); stari `plan-prompts-seed-pool` / `plan-prompts-home-meadow` = stub; [[../06-production/plan-prompts-seed-meadow|prompti]]



- **SEED-01 SEED-P0** — docs: jedan `type_id` namespace; `seed_type_ids` = merge tipovi sezone; journal/arena/camp; Bloom CHAIN 7 ostaje; [[../03-content/ideje-seed-pool|hub]] · [[../06-production/plan-prompts-seed-pool|prompti]] SEED-P0 ✅ → A → B → C (nema `game/` u P0)



- **HOME-12 amend** — jedno `SeasonField` + `apply_season` za **sve playable** sezone (P141 Bloom-only povučen); [[../03-content/ideje-home-meadow|hub]] · [[../06-production/plan-prompts-home-meadow|prompti]]



- **CAMP-02 CAMP2-P0** — docs: prazna rupa između Seeds i `Seeds: n/cap`; GardenCliff hidden + prazan (C21, override C7); [[../03-content/ideje-camp-cliff|hub]] · [[../06-production/plan-prompts-camp-cliff|prompti]] CAMP2-P0 ✅ → A (nema `game/` u P0)



- **HOME-12 MEADOW-P0** — docs: polje na Homeu (tap/Play → polje, Play na polju → run, gumb Seasons natrag); [[../03-content/ideje-home-meadow|hub]] · [[../06-production/plan-prompts-home-meadow|prompti]] MEADOW-P0 ✅ → A → B → C (nema `game/` u P0)



## 2026-08-30



- **CAMP-01 CAMP-B** — Sprinkler i Loot Boost atomic 2 T3 iz Flowers; caption magnet px / loot ×; `camp_donate_smoke`



- **CAMP-01 CAMP-A** — StatusToast no-op; GardenCliff bez journal/T2 grana; CrystalCliff hidden; naslovi Seeds / Flowers; RunPrep companion picker uklonjen; smoke `camp_layout_smoke`



- **CAMP-01 CAMP-P0** — docs: kamp chrome (toast, journal/crystal cliff, companion picker, Seeds/Flowers); Sprinkler i Loot Boost troše 2 T3 iz Flowers (atomic); arena donate ostaje mrtav; [[../03-content/ideje-camp|hub]] · [[../06-production/plan-prompts-camp|prompti]] P0 ✅ A ✅ B ✅ (nema `game/` u P0)



## 2026-08-29



- **ARENA-03 VAC-L** — lock samo dok `bag &lt; 4`; nakupljeni leftover ≥4 ide u tap/autopour; S32 pour nakon vacuuma na praznom polju; smoke `arena_vacuum_l_smoke`



- **ARENA-03 VAC-F** — leftover T1/T2 (i FLOW-A T2 recycle) ghostom lete u korpicu; bag punch; state odmah; smoke `arena_vacuum_fly_smoke`



- **ARENA-03 VAC-A** — vacuum vraća leftover i kad je debug bag preko 40; `t1_eq` broji bag samo ako ≥4 i unlocked; drugi vacuum nakon refill/pour i drop bez mergea; smoke `arena_vacuum_stuck_smoke`



- **ARENA-03 SORT-B** — čim `t1_eq < 4`, idle T1/T2 tog tipa u torbu kao T1 + lock pour do Done; 3 T1 asap (ne leftover-E par); smoke `arena_sort_b_smoke`



- **ARENA-03 SORT-A** — pour sav T1 po `CHAIN` ako ≥4 i nije locked; ukinut leftover-A `floor(n/4)*4` i petlja prva 2 rarity; `max_count` bez floor-4; cap 40 / refill 12 / polje 0 ne auto; smoke `arena_leftover_a_smoke` (31 daisy + 9 buttercup)



- **ARENA-03 SORT-P0** — docs: pour sav T1 po `CHAIN` (ne floor-4); skip bag &lt;4 i locked; vacuum kad t1_eq &lt; 4 (T2→2 T1, lock do Done); overlay B+C i grant D ostaju; leftover-E kod superseded; [[../03-content/ideje-arena-sort|hub]] · [[plan-prompts-arena-sort|prompti]] SORT-P0 → A → B (nema `game/` u P0)



## 2026-08-28



- **ARENA-02 LEFTOVER-D** — debug torba freeze 100 T1 jednom po procesu (clover 19, daisy 22, buttercup 13, tulip 28, sunflower 18); Arena bez min-10; smoke `arena_leftover_d_smoke`



- **ARENA-02 LEFTOVER-E-P0** — docs: mid-session neparni T1 tog tipa ide u torbu (3 clover → 1 bag + 2 polje); L1 reopen L31–L37; overlay B+C ostaje; D (100 T1) zasebno; [[../03-content/ideje-arena-leftover-field|field]] · [[plan-prompts-arena-leftover|prompti]] E-P0 → E (nema `game/` u E-P0)



- **ARENA-02 LEFTOVER-C** — overlay hide prije Camp (Done/Back + page inactive); povratak Arena taba bez popup-a; naslov **You need more seeds!** `WARM_WHITE`; smoke `arena_leftover_c_smoke`



- **ARENA-02 LEFTOVER-C-P0** — docs: overlay hide prije Camp (hub persist), čist Arena tab, naslov **You need more seeds!** svijetao u popup-u; debug 100 T1 freeze 19/22/13/28/18 jednom po procesu; L21–L30; [[../03-content/ideje-arena-leftover-grant|grant]] · [[plan-prompts-arena-leftover|prompti]] C-P0 → C → D (nema `game/` u C-P0)



- **ARENA-02 LEFTOVER-B** — stuck vreća (nema tipa ≥4) otvara overlay **You need more seeds!** + kamp T1 lista **`n/4`**; tap = Done → Camp; auto-refill ne otvara; smoke `arena_leftover_b_smoke`

- **ARENA-02 LEFTOVER-A** — pour uvijek `floor(n/4)*4` po tipu; `max_count` floor-4; `ARENA_AUTO_REFILL_AT` 10→12; auto-refill stane kad pull vrati `[]`; A15 ne trese 3 na orphan; smoke `arena_leftover_a_smoke` + `arena_flow_b_smoke` prag 12

- **ARENA-02 LEFTOVER-P0** — leftover docs: pour uvijek ÷4 po tipu (6 clover → 4 polje, 2 torba); auto-refill 10→12; stuck vreća → overlay **You need more seeds!** + kamp T1 lista **`n/4`**, tap → Camp; freeze L0–L20; [[../03-content/ideje-arena-leftover|hub]] · [[plan-prompts-arena-leftover|prompti]] P0 → A → B (nema `game/` u P0)



## 2026-08-26



- **ARENA-01 FEEL-B** — clear-field VFX kad nema legalnog para (odd leftover OK); jednom po pouru; bez coina; smoke `arena_feel_b_smoke` (grana `ARENA`)

- **ARENA-01 FEEL-A** — mali Pip na rubu playfielda (IGNORE, nije eat target); bounce na combo ≥2 / T3; `$Bg` livada tint raste s T3 u sesiji, reset na Done/Back; smoke `arena_feel_a_smoke` (grana `ARENA`)

- **ARENA-01 DAILY-A** — jedan local-day arena zadatak (merge 3× T2 / 1 T3 / combo 5); `DailyLabel` n/N; Home chest tap za streak badge bez coina/sjemena; `SAVE_VERSION` 12; smoke `arena_daily_smoke` (grana `ARENA`)

- **ARENA-01 FLOW-B** — auto-pour kad polje padne na ≤10 (do 40 ili praznog baga); pour preferira tip s točno 1 chipom na polju; Done ostaje slobodan; smoke `arena_flow_b_smoke` (grana `ARENA`)

- **ARENA-01 FLOW-A** — uklonjen Donate/Album/Basket panel u areni; leftover T2 bez para → 2× T1 u bag; T2 ostaje dok ima T2 para / pour / 2 T1 na polju; Done T2 također 2× T1; smoke `arena_flow_a_smoke` (grana `ARENA`)



## 2026-08-26



- **HOME-11 BARFIT-A** — UnlockGate `anchor_top` 0.62 (ispod 🔒+ime); frameless panel; debug floor 500 coins + 20 T3

- **HOME-11 BARFIT-P0** — docs + prompti: locked barovi ispod 🔒+ime; bez gate okvira; debug floor 500 coins + 20 T3; [[../06-production/plan-prompts-home-barfit|plan-prompts-home-barfit]] BARFIT-P0 → A

- **HOME-10 LOCKFLOW-B** — roster `anchor_right` 0.85 (raste desno, bez lijevog clipa); puna imena bez ellipsisa; wash `FRAME_ALPHA` 0.28; `apply_season` na morph midpoint

- **HOME-10 LOCKFLOW-A** — locked free poster: ime sredina, Coins/Seeds 500/20, Unlock sivi→zlatni; roster skriven dok je next-lock; Lantern+Amber locked bez TEST_LOCK

- **HOME-10 LOCKFLOW-P0** — docs + prompti: locked free = ime sredina + Coins/Seeds 500/20 + Unlock sivi→zlatni; roster skriven dok locked, pa širi desno bez ellipsisa; blaga transparentna wash (nema swipe glitcha); Lantern+Amber locked bez TEST_LOCK; [[../06-production/plan-prompts-home-lockflow|plan-prompts-home-lockflow]] LOCKFLOW-P0 → A → B



## 2026-08-25



- **ARENA-01 COMB-A** — Combo HUD od 2 (`Combo N`), prozor 1.4 s (timeout/Done/Back gase; pest eat ne); 2 coins jednom na pragu 5, dnevni cap 10 (`SAVE_VERSION` 11); pair pulse istog `type_id`+`tier`; smoke `arena_combo_smoke` (grana `ARENA`)

- **HOME-09 CARDFIT-B** — ime sezone na sredini kartice; roster/gate okvir iz mood palete (kontrast po sezoni); širi roster (~0.48 / min 320)

- **ARENA-01 prompti** — grupe G1–G5 ([[../03-content/ideje-arena-grupe|ideje-arena-grupe]]); Plan-only [[plan-prompts-arena|plan-prompts-arena]] COMB-A → FLOW-A → FLOW-B → DAILY-A → FEEL-A → FEEL-B

- **HOME-09 CARDFIT-A** — Amber skinut s TEST_LOCK; Unlock gate na next-lock free (Amber 220c/12 T3); debug skip lantern+amber po id-u; Ember ostaje paid lock

- **HOME-09 CARDFIT-P0** — docs + prompti: Amber skinut s TEST_LOCK (gate na next-lock free, npr. Amber Canopy); naslov sezone opet na sredini kartice; roster/gate pozadina po sezoni (kontrast); širi roster; Ember ostaje paid TEST_LOCK; [[../06-production/plan-prompts-home-cardfit|plan-prompts-home-cardfit]] CARDFIT-P0 → A → B



## 2026-08-20



- **HOME-08 INCARD-B** — Unlock gate u free hero-centar kartici (Lantern); Seeds + sivo→primary; Stage overlay uklonjen

- **HOME-08 INCARD-A** — roster u hero-centar kartici (`FreeRoster`/`PaidRoster`); veći T3+★+ime; Stage overlay uklonjen; Unlock gate još Stage (B)

- **HOME-08 INCARD-P0** — docs + prompti: roster i Unlock u hero-centar prozoru sezone (ne Stage overlay); veći tip; Lantern gate na kartici

- **ARENA-01 freeze** — A0–A35: Combo HUD + coins na 5+; pulse; auto-refill na 10; leftover T2→2×T1; nema bloom panela u areni; daily badge; prompti sljedeći

- **ARENA-01 docs** — Merge Arena zabavnija: hub + ciljevi/feel/bloom/pest; A0 smjer (mješavina + goals_on_top); A1–A35 otvoreno; nije D0 blocker; prompti nakon freezea

- **HOME-07 UNLOCK-A–C** — swipe dolje = select; next-lock inline Unlock; debug skip lantern; 48 T3 roster dolje-lijevo

- **HOME-07 UNLOCK-P0** — docs + prompti: swipe dolje = select; next-lock Unlock; lantern test-lock skip; 48 T3 roster

- **HOME-06 FOCUS-D** — L/R sezone: in-place pretapanje `BAND_TWEEN_SEC` (nema HBox pomaka); ista glatkoća kao free↔paid visine

- **HOME-06 FOCUS-A–C** — invert V swipe; L/R stretch pretapanje bez cuta; Browser → band+centar; outline 5px+sjena; test-lock amber/ember; ugašen PlayThemeBadge; smoke `season_home_smoke`

- **HOME-06 FOCUS-P0** — korekcija HOME-05: band-swap ostaje; L/R bez cuta; invert swipe; Browser fokus; outline; test-lock amber/ember; bez Theme badgea; prompti [[../06-production/plan-prompts-home-focus|plan-prompts-home-focus]]

- **HOME-05 GLIDE-A–C** — full-slot L/R glajd ~250ms; vertikalni swipe = band swap (tap ostaje); Play-active outline; S4 Amber Canopy + paid Starfall Glade / Ember Fen; Shop 2×2

- **HOME-04 PAID-C** — Home dual-band: visina tween ~250ms; izolirani hero swipe (`cycle_paid`); preview tap-swap; P11 sheet iz locked preview; smoke `season_home_smoke`

- **HOME-04 PAID-B** — Home dual-band: PaidBand gore / FreeBand dolje; 20/80 instant visine; `home_band` + `paid_strip_focus_id`; tap preview = swap; smoke `season_home_smoke`

- **HOME-04 PAID-A** — Shop Season packs: 2-col `SeasonPackCard` (Browser shared); owned tap no-op (nema Select); smoke `shop_open_smoke` + `season_iap_smoke`

- **HOME-04 PAID-P0** — Paid dual-band + shop packs spec: Shop 2-col Browser kartice bez Select; Home PaidBand top / FreeBand bottom 20/80; preview statičan; tap okvira = swap; P45–P59 freeze; prompti [[../06-production/plan-prompts-home-paid|plan-prompts-home-paid]]



## 2026-08-19



- **HOME-03 CHROME-C** — strip snap-slide ~220ms (`StripMotion` offsets); bounce na rubu

- **HOME-03 CHROME-B** — Browser samo tap na srednju karticu; gap no-op

- **HOME-03 CHROME-A** — Home: Pip + Play + Play Endless; Endless uvijek Hard; bez wordmarka/difficulty

- **HOME-03 CHROME-P0** — Home chrome spec: 2 gumba; Browser samo centar; Endless Hard + ista sezona; strip slide; prompti [[../06-production/plan-prompts-home-chrome|plan-prompts-home-chrome]]

- **HOME-02 HIT-A** — Season Stage hit-through: `Row`/slotovi `MOUSE_FILTER_IGNORE`; swipe+tap na karticama

- **HOME-02 HIT-P0** — Home hit targets: paneli gutaju swipe/tap; P28–P35; prompti [[../06-production/plan-prompts-home-hit-targets|plan-prompts-home-hit-targets]]

- **HOME-C** — Play `Theme:` badge kad active ≠ strip; debug unlock svih sezona za swipe test

- **HOME-B** — 3-slot free Home traka (`strip_focus_id`, save v10); uže Play/Endless Play; smoke `season_home_smoke`

- **HOME-A** — ukinut Home `Panel`; flatten `HomeColumn` (compact Pip+title, SEZ-C Stage, Play)

- **HOME-P0** — Home polish spec: ukinuti Panel; 3-slot **free** swipe traka; pitanja P16–P27; prompti [[../06-production/plan-prompts-home-polish|plan-prompts-home-polish]]

- **SEZ-E** — paid season IAP stub (`season_pack_moonlit_warren` / `coral_tide`); Shop Season packs + Browser Premium live; smoke `season_iap_smoke`

- **SEZ-D** — run spawn = SeasonDef ∩ unlocked; S2 stub pool clover/daisy/buttercup; BG + obstacle tint; smoke `season_run_smoke`

- **SEZ-C** — Home Season Stage + next-free teaser → Unlock sheet (P11); Browser free; paid placeholder; hub swipe isolation; smoke `season_home_smoke`

- **SEZ-B** — SeasonDef JSON katalog + GameState `active`/`unlocked`/`owned` + free unlock (T3 check-only) + save v9; smoke `season_unlock_smoke`

- **SEZ-P0** — SEZ-01 **IN v1.1** (nije v1 launch); P11 **Unlock sheet only**; CHECKPOINT → SEZ-B

- **SEZ-01** plan prompt paket — [[../06-production/plan-prompts-sez-01|plan-prompts-sez-01]] (P0 scope → B data → C Home → D run → E paid); freeze P1–P15 u [[../03-content/ideje-sezone-pitanja|pitanja]]



## 2026-08-18



- **SEZ-01** scratch docs — sezone/teme (Country Bloom S1, free linear + paid IAP, Home Stage): [[../03-content/ideje-sezone|ideje-sezone]] + UX / ekonomija / content / data-model / [[../03-content/ideje-sezone-pitanja|pitanja]]; OUT v1, kandidat v1.1+



## 2026-08-16



- **Bug-030** — Rarity theme bg: ★1 plava / ★2 ljubičasta / ★3 zlatna (Album redovi + Garden seed chipovi); locked sivo

- **Bug-032** — Garden/Flower UX: SeedBagScroll parity; T3 fitted flower icon; UI Crystal→Flower (API UniqueName ostaje)

- **Bug-031 UI** — Garden chip price: soft-gold pill + OUTLINE 28px broj + veći coin (čitljivost)

- **Bug-031 UI** — Garden chip price badge: desno broj + coin ikona (bez "seed = N C")

- **Bug-031** — Exchange po rarity: seed ★1/2/3 = 1/2/4 C; flower 5/10/20; chip cost captions; leftover n×rate

- **Bug-029** — T1 Album sprout unify: `CampPlantDraw.draw_fitted_plant`; bag / arena chip+peek / run pickup

- **Bug-029–032** plan prompt paket — [[../06-production/_archive/plan-prompts-bug-029-032|plan-prompts-bug-029-032]] (T1 unify, rarity theme, exchange balance, Garden/Flower UX); redoslijed **029 → 030 → 031 → 032**

- **Bug-028** — `stash_garden_crystal` diže `collection_kept_tiers` na T3 (Journal T3 nakon arena merge)

- **Bug-026** — Journal: T1/T2/T3 ikone scale-fit (bez clipa); 64px; unlock pravila ista; paket 024–027 ✅

- **Bug-025** — Garden trade: rarity ASC grid; default TL select on page show; leftover 1–2 tradeable (proporcionalni coins)

- **Bug-024** — Home BasketCard ispod DailyChest (prazna/filled korpa); uklonjen iz središnjeg Panela

- **Bug-027** — SwipePager: capture mid-tween offset + ensure align na finish/cancel (nema stuck mid-page)

- **Bug-024–027** plan prompt paket — [[../06-production/_archive/plan-prompts-bug-024-027|plan-prompts-bug-024-027]] (swipe snap, Home basket kartica, Garden trade leftover, journal T1–T3 fix)

- **Bug-020** — soft valuta `wallet_diamonds` (SAVE_VERSION 8); rare run drop ~1/300 seed-branch; hub DiamondChip + run DiamondRow; bez shop spend

- **Bug-021** — Journal: tri bloom ikone T1/T2/T3 po tipu (locked sivo, unlocked boja)

- **Bug-023** — Basket picker na Home (unlocked tipovi + Clear); Camp bez LoadoutButton/chip→loadout (trade-only)

- **Bug-022** — Home: uklonjeni Camp/Shop CTA; Settings samo na Home; DailyChest+overlay s Campa na Home; meadow dekor

- **Bug-020–023** plan prompt paket — [[../06-production/_archive/plan-prompts-bug-020-023|plan-prompts-bug-020-023]] (Home refactor, basket na Home, journal T1–T3 visuals, dijamant valuta)

- **Bug-016** — odd T2: Done/Back više ne briše bloom (keep→donate→recycle T1); Arena hint/panel copy; Camp bag = T1-only

- **Bug-018** — Garden bag tap → basket loadout + badge; LoadoutButton clear; hub-embedded sakriva Footer Merge/Play

- **Bug-019** — hub bottom nav: uklonjen CaptionLabel; niži PageIndicator; tabovi+swipe ostaju

- **Bug-017** — shop cosmetics buy: uklonjen `.bind` na signalima (dupli arg); wallet− + equip; booster connect isto

- **Bug-015** — run HUD top strip: Pip | Timer/Lv | coin+seed brojevi na vrhu; feed ispod; compact counters

- **Bug-015–019** plan prompt paket — [[../06-production/_archive/plan-prompts-bug-015-019|plan-prompts-bug-015-019]] (run HUD, T2 leftover, shop cosmetics, garden basket/footer, hub caption)

- **Bug-010–014** plan prompt paket — [[../06-production/_archive/plan-prompts-bug-010-014|plan-prompts-bug-010-014]] (arena swipe lock, seed trade select, crystal panel, ukloni Shop Almanac, header brojevi)

- **Bug-014** — hub header: `header_chip_count` (tamni ink, no clip); gušći chip bg; smoke assert brojeva

- **Bug-010** — merge arena session lock (swipe+tabs); `process_mode` pause off-page; Done/Back unlock

- **Bug-013** — uklonjen Seed Almanac (i TopProgress) iz Shop UI; Cosmetics/Boosters/IAP ostaju; unlock ostaje u GameState (lifetime)

- **Bug-012** — Crystal stash kartica odvojena od Garden seed trade; select tipa + Exchange 1→coins; scroll grid

- **Bug-011** — Garden seed trade: tap chip (count≥3) to select, then Trade; select persists after Trade while count≥3 (spam Trade without re-tap)



## 2026-08-15



- [[../06-production/CHECKPOINT|CHECKPOINT]] sync — „Gdje smo“ i putanja usklađeni s **M8 / D0** (više ne piše M6 greybox); potvrda: lokalni JSON save, bez server/baze u v1; bez velikog docs refactora

- **Bug-006** — meta hub redoslijed Shop → Journal → Home → Camp → Arena; uklonjene page dots; navigacija preko `MetaHubPages` konstanti

- **Bug-008** — camp UX: zone Daily → Garden → Upgrades → Run prep → Footer; daily chest READY/CLAIMED + reward overlay; hub mode sakriva dupli chrome

- **Bug-009** — shared hub header: coin/seed pickup ikone, pastel pill chipovi, page ResourceBar skriven kad je embedded

- **Bug-007** — shop UX: veći tekst (section 32 / rows 28); hub sakriva TopBar+ResourceBar+TopProgress; coin unlock CTA u Seed Almanac redu; veći Almanac/Cosmetics + scroll spacer

- **Garden seed bag grid** — vizualni prikaz tipova u bagu (ikona + ime + broj) u Garden kartici; `get_seed_bag_entries()`



## 2026-07-29



- **v1.1 paket (kod)** — UX-04 hub carousel (`meta_hub`, swipe L/R, Main Menu centar); MA-01b Arena Muncher pest ([[../02-design/merge-arena-pest|merge-arena-pest]]); navigacija preko `GameState.go_to_meta_page()`



## 2026-06-30



- Inicijalna struktura dokumentacije (7 slojeva)

- Hub stranice, predlošci, seed dokumenti

- Faza 1 (Vizija) — scaffold s pitanjima za popunjavanje

- Dodan master razvoj dokument [[../06-production/RADIONICA-razvoj|RADIONICA-razvoj]] (faze 0–7) + Cursor pravilo za workflow ispitanja

- Faza 1 Korak 1: popunjen [[../01-vision/pitch|pitch]] — Merge Meadow (hybrid casual merge + runner)

- Faza 1 Korak 2: popunjen [[../01-vision/koncept|koncept]] — power fantasy + cozy kamp, player promise, anti-fantasy

- Faza 1 Korak 3: popunjen [[../01-vision/ciljana-publika|ciljana-publika]] — segmenti, session length, monetizacijski profil

- Faza 1 Korak 4: popunjen [[../01-vision/design-pillars|design-pillars]] — 3 pillara s prioritetom Fair F2P

- Faza 1 Korak 5: popunjen [[../01-vision/konkurencija-i-inspiracija|konkurencija]] — Mob Control, Merge Mansion, Subway Surfers

- **Faza 1 Vizija završena** — `trenutna_faza: 2` u [[../06-production/RADIONICA-razvoj|RADIONICA-razvoj]]

- **Faza 2 Core dizajn završena** — core loop, 3 mehanike, progresija, kontrole; `trenutna_faza: 3`

- **Faza 3 Sadržaj i iskustvo završena** — svijet, UI/UX flow, art direction; `trenutna_faza: 4`

- **Faza 4 Tehničko i scope** — Godot 4 (slab laptop), platforme, IN/OUT

- **Faza 5 Gate prolaz** — DoD 7/7

- Dodan [[../06-production/CHECKPOINT|CHECKPOINT]] — operativni vodič (HP Windows + iPhone workflow)

- M5½ dokumentacija detalji: monetizacija, ekonomija, arhitektura, likovi, nivoi, QA, rizici

- `podfaza: greybox-spreman` — spremno za M6 / `game/` folder

- Android-first strategija; emulator setup u [[../05-technical/platforme|platforme]]; Cursor rule ažuriran za session bootstrap

- CHECKPOINT: sekcija "Dokumentacija vs kod" — M5½ docs gotovo; prvi kod M6 B1–B3; sljedeći docs nakon B3

- Scope guard rule (`scope-guard.mdc`); `sigurnost.md`; `verzije-nakon-launcha.md`

- CHECKPOINT B0: `b0_aktivan` flag — kad zatvoreno, sekcija se briše, rule ne troši tokene

- **Obsidian full paket:** `AGENTS.md`, `.gitignore`, `00-personal/`, `frontmatter-shema`, `obsidian-setup`, daily notes template, `ai_sažetak` na ključnim docovima



## 2026-07-02



- Godot OpenGL fix (HP AMD): `scripts/godot-open.ps1` + `godot-dev-setup.md`; agent rule + CHECKPOINT `godot_launch`



## 2026-07-03



- **B0 zatvoreno** — mood board (`ref-01`, `ref-02`), privacy `mergemeadow.support@gmail.com`, `credentials.local.md` (gitignore)

- CHECKPOINT: `b0_aktivan: false`; B1 djelomično (Android Studio, Pixel_4, test APK)

- **GitHub** — private repo `merge-meadow`, početni commit dokumentacije

- **B1+B2 greybox kod** — `game/` Godot projekt (1080×1920, gl_compatibility), lane run: 3 lanea, swipe, auto-scroll, orbovi, prepreka, 75 s timer, loot overlay, 50% na fail, Retry

- `godot-open.ps1` otvara `game/` po defaultu



- **Godot priručnik** (`docs/05-technical/godot/`) — konvencije-koda, scene-node-pravila, fizika-kolizije, signali-komunikacija, input-touch, resursi-save, greske-katalog, dev-workflow; linkano u `_index`, `AGENTS.md`

- **Playtest B2 (prvi)** — bug: `loot_overlay` deklariran kao `Control` a scena `CanvasLayer` → `_ready()` pukao, run se nije pokretao (tajmer/orbovi/spawn mrtvi, swipe radio). Zabilježeno kao `greske-katalog` #1.



### B3 playtest — bilješke (2026-07-03)



- **Vizuelno / funkcionalnost / UX:** dobro nakon fixa #1 + start dugmeta

- **Swipe:** radi; instant snap osjećaj teleporta → **tween 0.12 s** (3 lanea, ne swerve)

- **Brzina scrolla:** neutralno — bez promjene

- **Fail loot:** floor na neparnim brojevima (5→2) osjećaj nepravedno → **`round(50%)`**

- **Swerve vs 3 lanea:** odloženo — odluka nakon tween playtesta (M7 ako treba)

- **Emulator Pixel_4:** System UI freeze pri pokretanju APK — preskočiti do M7/M8; greybox test F5 u editoru dovoljan



### B3 zatvoreno (2026-07-03, drugi krug)



- **Tween 0.12 s:** OK — nema više teleport feela

- **round(50%) fail loot:** OK (5 orbova → 3)

- **godot-watch:** radi — auto-restart na spremanje koda

- **Lane odluka:** **3 fiksna lanea + tween** za greybox/M7; fluid swerve ostaje otvoreno u `lane-run.md`

- **M6 exit:** greybox feel potvrđen u editoru; emulator/APK odgođeno



## 2026-07-03 (M7)



- **M7 C1 start** — `GameState` autoload, `main_menu` → `run` → `loot_screen` → `camp` loop

- Loot: Double/Revive placeholder gumbi; kamp merge T1+T1→T2; magnet upgrade (4× T2)

- Run: uklonjen inline loot/start overlay; tutorial banner na prvom runu

- **C1 fix** — kamp 6→**9 slotova**, magnet cost 4→**2× T2** (prije nemoguć: 6 slotova → max 3 T2)

- **Magnet stvarni efekt** — `MagnetField` Area2D skuplja orbove u dometu (40 + 48/level px), vidljiv prsten; ne reagira na prepreke

- Kamp/loot tekst jasniji: "orbovi stižu kao T1 → merge → T2 → magnet"; orb guard protiv dvostrukog pickupa

- **godot-run.ps1** — jednokratno paljenje igre (agent pali JEDNOM na kraju, ne watch po izmjeni)

- **Revive bug fix** — "Revive" je samo prepisivao `last_loot` (kolizija s Double → broj orbova skakao gore/dolje "kako kad") i **nije nastavljao run**. Sad `request_revive()` vraća u run scenu i nastavlja tamo gdje si stao (zadržava skupljene orbove + preostalo vrijeme, čisti prepreke); max 1×/run; ne dira loot broj. `finish_run()` sada prima `elapsed`; dodan `_state` guard protiv dvostrukog `_end_run`.

- **Dokumentacija smjera (source of truth):** [[../02-design/spec-vertical-slice|spec-vertical-slice]] — tačno ponašanje svakog ekrana/mehanike + DoD; [[../02-design/ekonomija-brojevi|ekonomija-brojevi]] — sve balans-konstante na jednom mjestu. CHECKPOINT Sekcija C dobila **C1½ build order** (spec-driven, mali koraci). Linkano u `gdd-overview`, `_index`. Cilj: kod prati spec, ne nagađamo dok kodiramo.

- **F1 identitet u kodu** — `PipDraw` proceduralni placeholder (zeko); main menu tagline + Pip portrait; run HUD `PipBadge` (Pip + ime). Uklonjen plavi kvadratić. Sljedeće: F2 novčići + sjeme.

- **F2 dvije valute u runu** — zlatni novčići (~70% pickupa) + zeleno Clover sjeme ★ (~30%); HUD Coins/Seeds; loot ekran oboje; `wallet_coins`; revive nosi coins+seeds. Stari `orb.tscn` zamijenjen `seed_pickup` + `coin`.

- **Bugfix run raspad** — viewport 0×0 u `_ready()` → Pip u (0,0), bez laneova; `_wait_for_viewport()` + `Line2D` guideovi. Fail: **50% sjemena i 50% novčića**. Scratch: progress traka umjesto tajmera; pitanja ekonomije/kamp brojača (`ideje-gameplay-ekonomija`).



## 2026-07-05



- **Art smjer:** **flat cartoon** cijela igra — bez pixel grida. Ažurirano: art-direction, ui-i-art-alati, scope, pitch, CHECKPOINT C2.

- **C2 alati:** Krita/Figma (Pip), Kenney flat UI.

- **C1½ save** — `user://player_save.json` v1; balans pass 1 (60 s run); fail/finish loot UI; UX-01 Main menu u kampu.



## 2026-07-04



- **F3 loot inventar po tipu** — `finish_run(seeds_by_type, coins, …)`; `last_seed_bag` / `carry_seed_bag`; loot ekran `+X Coins` / `+Y Clover`; `deposit_loot_to_camp()` deponira po tipu u slotove. `RUN_DURATION` ostaje **20 s** za playtest.

- **F4 kamp vrt** — 6 gredica; … (vidi changelog 2026-07-04 kasnije)

- **Kamp ekonomija (E2)** — 9 gredica, T2 keep/donate, staklenik 2 slota ★★★, zamjena 3 sjeme→8 coins, `discovered_blooms`.

- **F5 loadout** — 1 basket slot, +5% spawn; debug 20 coins + 20 seeds u kampu.

- **F6 tutorial** — Run1 45s / Run2 60s, vođenje, loadout nakon mergea.

- **F7 playtest ✅** — DoD prošao.

- **Post-tutorial hub** — main menu **Play** + **Camp**; tutorial save.



## 2026-07-09



- **M8 D3 shop production** — `IAPManager` BillingClient hook (purchase, acknowledge, restore); shop UI + opisi proizvoda; `AdManager` interstitial hook poštuje remove ads; `iap-billing-setup.md`

- **M8 D3 dev reset** — `Reset Purchases (dev)` u stub shopu; restore klikabilan s jasnom porukom

- **M8 D4 store listing** — `store-listing-en.md`, `store-screenshots.md`, `marketing/store/`, capture skripta + screenshot save tool

- **Git solo workflow** — rule `git-solo-workflow.mdc` + AGENTS.md sekcija (master direct push, English remote)



## 2026-07-07



- **M8 D1 run leveli** — `levels_1_10.json` + `RunLevelLibrary` curve 11–100; HUD `Lv X · Ys`; save `run_level`

- **M8 D2 endless** — main menu sekcija; Easy/Normal/Hard (Lv 20/50/85, spawn ×0.9); odvojeno od kampanje

- **C4 iOS pipeline** — `export_presets.cfg` (Android Debug + iOS), GitHub Actions `ios-xcode-export.yml`, `ios-export.md`

- **C4 safe area** — `safe_area_helper.gd` na run HUD + settings gumbima

- **C3 AdManager** — rewarded stub (~1s) za Double/Revive; hook za Poing AdMob plugin

- **C3 IAPManager** — shop ekran (remove ads, starter pack); save `ads_removed` / `starter_pack_owned`

- **C2 Kenney UI ikone** — 6 PNG iz `game-icons` (settings, wallet, retry, home, revive, double) → loot + kamp + main menu

- **C2 pastel gumbi** — `ui_palette.gd`; `UiClickButton` varijante primary/accent/secondary/subtle; paneli warm white / mint

- **C2 play ikona** — Figma Make `Play Button.make` zamijenio tamni placeholder



## 2026-07-06



- **Godot asset import** — `godot-import.ps1`; `godot-run.ps1` auto-import; rule `godot-assets-import.mdc`; greske-katalog #6 (nevidljiv sprite)

- **C2 Pip sprite** — izvučen iz Figma Make `.make` exporta; `pip_idle.svg` u `game/assets/sprites/`; `PipDraw` zamijenjen `Sprite2D` (run) + texture draw (main menu, HUD badge)



## 2026-07-10



- **M8 D3–D4** — production shop/IAP hooks, 8× store screenshots, EN listing, Android emulator scripts (API 33), loot→camp click-through fix, shop dev UI hidden on export

- **D5 runbook** — [[../06-production/play-internal-test|play-internal-test]]



## 2026-07-11 (kod)



- **Seed Almanac** — linear unlock (lifetime auto + coins shortcut); spawn pool = unlocked types; Shop UI; save v3

- **D0 Blok A.1–A.2** — merge T3; Loot Boost upgrade (4 levela)

- **Kamp A+C + daily chest** — Keep, auto-plant, soft cap 40, +3 gredice; daily chest u kampu; save v4

- **Shop UX** — almanac tier 1→3, top progress bar, coin unlock fix

- **Kamp UX faza A** — resource strip, context panel, sticky Play

- **7 seed vizuala** — `seed_visual_config.gd`, camp T1/T2/T3 + run pickup po tipu

- **Mochi companion** — unlock kamp Lv 2 (Sprinkler+Boost); picker u kampu; procedural cat u runu; save `active_companion_id`



## 2026-07-11



- **Merge Arena + Daily Goals (v1.1)** — odobren dizajn [[../02-design/merge-arena-v1.1|merge-arena-v1.1]]: zamjena gredica, magnet drag, Bloom inbox, daily chest → 3 zadatka; MA-01 / DG-01 u [[../06-production/verzije-nakon-launcha|verzije-nakon-launcha]]

- **Plan objave** — [[../06-production/troskovi-launcha|troskovi-launcha]]: tablica troškova; Faza 1 polish (0 USD) → Faza 2 Android (25 USD) → Faza 3 updates → Faza 4 iOS (99 USD/god kad prikupi kapital)

- **CHECKPOINT D0** — pre-launch polish prije Play Console; D5/iOS/CPI odgođeni po fazama

- **D0 checklist** — [[../06-production/_archive/d0-prelaunch-checklist|d0-prelaunch-checklist]]: gap analiza koda vs v1 IN (~45% gotovo); Blok A–E redoslijed rada

- **Projekcija prihoda** — [[../06-production/troskovi-launcha#Projekcija: koliko do prvih ~100 USD? (pretpostavka)|troskovi-launcha]]: realistično **2–4 mj.** do ~100 USD neto nakon Android launcha



## 2026-07-12



- **Play fix** — `mochi_unlock_seen` var u `game_state.gd` (autoload parse error); `UiClickButton` child mouse_filter

- **Bloom Album (U8)** — `collection_journal.tscn`, 7-tip lista, NEW badge, 📖 u kamp top baru; save `collection_journal_pending`

- **Merge Arena MA-01** — vrećica, pour prioritet, T3 → garden stash, crystal exchange u kampu

- **Shop U6/U7** — 5 coin kozmetika (`cosmetic_catalog.gd`), 2 IAP boostera (Merge Hint, Loot Burst), shop UI paneli



## Template za nove unose



```

## YYYY-MM-DD

- Promjena i razlog

```



## Povezano



- [[../00-home|Home]]

- [[otvorena-pitanja|otvorena-pitanja]]

