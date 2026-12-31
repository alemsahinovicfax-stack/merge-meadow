---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, sljedeci-build, integracija, merge, testovi, build-24]
povezano:
  - CHECKPOINT
  - stanje-sesija
  - build-24/integracija
  - build-24/pregled-koda-oblak
  - greske-katalog
  - fps-optimizacija-b24
  - optimizacija-memorija-start-paket
ai_sažetak: "Integraciona grana sljedećeg builda (claude/next-build-integration-88396f, lokalna, nije pushana): talas 0 plana ugradnje redizajna (build 23 pregled, grane builda 24, memorija + D4, FPS + F3, Reduce motion, zvuk, kit, mockupi, art, perf, review) spojen cijeli (red 1 do testiranog commita; redovi 2 i 3 kad su sesije završile); 13 popravki iz pregleda builda 24, svaka sa testom; N-06 mapa kataloga, N-11; rezultati testova i šta ostaje za telefon."
---

# Sljedeći build — integraciona grana (bez redizajna)

> **Grana:** `claude/next-build-integration-88396f` (worktree `.claude/worktrees/next-build-integration-88396f`). Napravljena od `claude/build24-integration` (`a483b75`) 2026-12-28. **Lokalna, nije pushana, master nije diran.** Version code / name nisu dirani, `release-check.ps1` nije pokrenut, AAB nije pravljen. Redizajn Shopa i Journala ide na ovu granu kasnije, iz drugih sesija: ova grana je njegov **talas 0** ([[04-experience/ui-redesign/plan-ugradnje|plan ugradnje]] § 4, redovi 1–14).
>
> Odluka vlasnika 2026-12-28: sve (build 23 + 24, optimizacije, odobreni redizajn) ide u **jedan** sljedeći build. Vlasnik ga testira na telefonu, šalje popravke, pa ide public. Ova grana je taj build bez redizajna.

## Ukratko

- Prvi dio: **10 grana** (master, pregled builda 23, memorija + D4, FPS dva puta, F3 Ormar, Reduce motion, zvuk Z3/Z4, novi zvukovi). Sukobi samo u katalogu, `docs/05-technical/_index.md` i `sfx_gen.py`.
- **Talas 0** (§ 1b): još 15 spajanja — hardening testova (do testiranog commita), run (#14 korpa, #17 let cvijeta, #18 Endless Calm / Brisk), Arena (C7 nagib sjemenki, K11 mod za ljevake), Journal / Pip drži plijen, kozmetika paket 3, rewarded J2 (isključeno), kit, 4 mockupa, art, slike, perf, review. Sukobi u kodu: `item_preview.gd` (paket 3 ↔ D4) i šest fajlova rewardeda ↔ Second wind / sezona spremna. **Sve funkcije su zadržane.** Redovi 2 i 3 su spojeni kad su sesije završile; sukobi `ui_pip.gd` (čuvani pogledi ↔ korpa na leđima) i `upgrade_price_button.gd` (K10 ↔ #17).
- **N-06:** mapa kataloga u § 3a. **N-11:** `field_pip_life_smoke` je padao zbog Pipovog dnevnog poklona (isti uzrok kao #145), ispravljeno u FPS grani (`ae40b64`); ovdje prolazi.
- Dva sudara koje git nije pokazao kao sukob: brojevi u katalogu (build 23 #130–#134 → **#230–#234**) i `daily_gift_smoke` (jedna grana je obrisala `_wait`, druga je dodala pozive) — katalog **#235**, **#236**.
- **13 popravki iz pregleda builda 24** ([[06-production/build-24/pregled-koda-oblak|pregled]]): #2–#13. #1 je već bio popravljen (#127), samo provjeren. Svaka popravka ima test i svoj commit. Na starom kodu testovi padaju (A/B ispod).
- **Poslije talasa 0** (§ 1c): talas 1 redizajna (U0b, U5, U0a), kapija izdanja, FPS krugovi 6–8, popravke reviewa (N-12–N-28, #304) i QA (Q-01–Q-14). Dva sudara koja git nije pokazao: **#240** (Q-02 isključi `quit_on_go_back`, od kog zavisi N-20 — podsjetnici na izlazu Backom) i **#241** (dva kruga `smoke-all` u istoj sekundi dijele APPDATA); oba popravljena, s testom i A/B. Statički pregled poslije spajanja našao je treći: **#242** (Back na sheetu Shopa ne javlja `BackNav`u), takođe popravljen.
- **Talas 2** (§ 1d): U4-a Journal (`137bc20`), U3a Boosters + Support (`84df84b`) i U3b Boosts (`9147fd6`) spojeni. U3a i U3b su se ovdje prvi put sreli: dva tiha sudara, **#243** (Back na pregledu traka zatvarao i Boosts sheet) i **#244** (U3b smokeovi nisu nalazili prave Shop kartice za 3 traka), popravljena u `2b95383` s A/B. Zatim U4-b (`226b602`), **#245** (`104b580`, atlas Starter Packa na Homeu uz LowRamMode, od O1 iz U3a) i U1 Seasons (`8037bd2`). Na kraju prilagodljiva težina (`2be1d5d`: Second wind od 2 pada, zadnja stepenica garantuje prolaz). Zatim `f9f42cd` (Back na pop-upu sezone u `back_button_smoke`), U4-c (`def4fc8`), **#246** (`92d03af`, rok `journal_book_smoke`), U5 N-43 (`7b31a40`), review docs (`b073532`) i b25 spec (`f9635c4`). Na kraju popravke reviewa za Journal (`46e598e`: N-55, N-56, N-57, N-53), U3b (`142bb5b`), U1 (`bd2049a`), U3a (`2d757fa`) i U0b (`ff0b5d7`).
- Testovi: pun GUT i pun `smoke-all -CleanSave -Workers 1` na kraju (§ 5).
- **Za vlasnika, na telefonu:** dvije odluke dizajna (#6 oznaka „This week“ u uglu reda, #8 providna naljepnica) i #10 (podsjetnici poslije izlaza na Back) — § 4.

## 1. Spajanje

Svaka grana spojena s `git merge --no-ff`, redom iz plana koordinatora. Hash grane = vrh koji je spojen.

| # | Grana | Vrh | Merge | Sukobi | Kako riješeno |
|---|---|---|---|---|---|
| 1 | `master` (kapija builda 22, dokumenti sesija) | `627b2d3` | `e7ae42c` | — | samo dokumenti |
| 2 | `claude/b23-review-fixes` (5 popravki pregleda builda 23) | `3d428b0` | `91f702f` | katalog | oba dijela zadržana; unosi grane **#130–#134 → #230–#234** u katalogu i u svim referencama (kod, testovi, `pregled-koda.md`, `wip/b23-review-fixes.md`) — #235 |
| 3 | `claude/opt-mem-decisions` (memorija, start, paket + D4 mali RAM) | `b5a2ae8` | `879e586` | katalog | oba dijela |
| 4 | `claude/game-fps-opt-b656cb` (FPS krugovi 1–5) | `dc47aac` | `1c48c75` | katalog, `05-technical/_index.md` | oba dijela |
| 5 | `claude/fps-f3-wardrobe-save` (F3: Ormar sprema izgled pri zatvaranju; vlasnik odobrio) | `f3ec60e` | `7f17d3c` | — | — |
| — | popravka integracije | — | `763eec9` | — | `daily_gift_smoke`: FPS grana je obrisala `_wait()` (#145), pregled builda 23 je dodao četiri poziva → skripta se nije parsirala. Sada čeka stanje kroz `SmokeWait` — #236 |
| 6 | `claude/reduce-motion-gaps-4ee6ea` (Reduce motion rupe, skriveni rad) | `0c1d8a0` | `9896b0a` | katalog, `05-technical/_index.md` | oba dijela |
| 7 | `claude/audio-z3-z4` (audit zvuka, Z3 = A, Z4 = C) | `cce8efa` | `3a32c74` | katalog, `05-technical/_index.md` | oba dijela |
| 8 | `claude/redesign-sfx-dc426e` (novi zvukovi redizajna u katalogu, `pending: ui-redesign`) | `0a903cf` | `323639c` | katalog, `scripts/audio/sfx_gen.py` | katalog: oba; `sfx_gen.py`: unija ključeva (`pitch, cooldown_ms, max, group, chain, duck, stack_db, pending`); `sounds.json` spojen sam, ispravan JSON |
| 9 | `claude/opt-mem-decisions` (2 nova commita: dokument 1440 px, N-04 `run_bench.ps1` vraća okruženje) | `3d436c4` | `b07ef8b` | — | — |
| 10 | `claude/game-fps-opt-b656cb` (3 nova commita: N-09 `finish_theme`, N-10 `ArenaChipBake`, dokument) | `4275809` | `4a2d87c` | katalog | oba; #201 i #202 su jedinstveni |

**Napomena za push:** koordinator je javio da su svi vrhovi pushani (i `3d436c4`, `4275809`).

## 1b. Talas 0 plana ugradnje redizajna

Spisak je [[04-experience/ui-redesign/plan-ugradnje|plan-ugradnje]] § 4, redovi 1–14, plus grana reviewa. Pravilo koordinatora za redove 1–6: cijela grana ako je nedovršeni dio iza zastavice, isključen ili bezopasan, inače do zadnjeg gotovog commita.

| Red | Grana | Spojeno | Merge | Sukobi i odluka |
|---|---|---|---|---|
| 1 | `claude/b23-test-hardening` | **do `1c97f9b`** (vrh `ba86eb2`) | `6d8adb7` | bez sukoba. `1c97f9b` (`journal_claim`, `muncher_rig` čekaju stanje) je testiran. WIP `ba86eb2` prepravlja još 43 smokea, od toga 32 nikad pokrenuta ni kompajlirana. **Preskočen** (2026-12-29, koordinator: „samo ako ga provjeriš testovima"): probno spajanje (`git merge-tree`) daje 8 sukoba u smokeovima koje su već mijenjale spojene grane (`arena_redesign`, `arena_tab_news`, `audio`, `daily_gift`, `ember_fen`, `field_pip_tap`, `reduce_motion`, `upgrade_sheet_v2`), a talas 1 redizajna (od `6b9a851`) i sam dira smokeove. Provjera bi bila razrješavanje WIP-a + 43 smokea uz watchdog (~3 smokea na 9 min dok radi talas 1) → Otvoreno |
| 2 | `claude/b24-run` | cijela `bbd5bc2` (pushana) | `512f54d` | #14, #17, #18 gotovi i testirani (`build-24/run.md` § 8–11). Sukobi, sve zadržano: `ui_pip.gd` — čuvani pogledi (FPS: novi rječnici, `_sync_hidden`, pauzirani dijelovi) + korpa na leđima; čuvan pogled u `_take_view` skida korpu, a `_put_view` je kači kao `_build_view`, pa vraćen pogled nikad nema dvije. `upgrade_price_button.gd` — K10 znak rijetkosti + `x` iz zajedničkog `_price_layout` (#17 iz njega uzima tačke leta; ista vrijednost kao stari `x += DISC + GAP`). `scope-i-granice` — red run iz grane (samo dodaje drugi talas). Katalog #250, #251 jedinstveni |
| 3 | `claude/b24-arena-c9892b` | cijela `fb461f0` (lokalni vrh; sesija ih je zatvorila 2026-12-29) | `bdec5b9` | C7 prošao FPS uslov (+0,23 ms prema susjednim blokovima, prag +0,3), K11 primijenjen i testiran. Changelog: red integracije (#123, prenumerisan u build 24 integraciji) umjesto starog #119 iz grane, pa novi unosi C7 i K11. Katalog #170, #171 jedinstveni. `run_controller.gd` i `game_state.gd` spojeni bez sukoba s granom run; zrcaljena traka (K11) nosi Pipa s korpom (#14) samo kao sliku, bez teksta |
| 4 | `claude/b24-journal-season-a60a0c` | `f21b450`, pa cijela `771434e` | `571c0f8`, `9ccd8c1` | #15 Pip drži najbolji plijen; #16 motivi plaćenih tema (medaljon na Home / Camp kartici, Journalu, naslovu ekrana). Katalog #160, #161 jedinstveni. Sukobi u `771434e`, oba zadržana: `loot_screen.gd` (preloadi: glyph trim i Endless ciljevi + motivi), changelog (run drugi talas + motivi). `collection_journal.gd` (popravke pregleda b24) spojen bez sukoba. **G4 prednost na integraciji** (`6b9a851`): `field_pip_holds_loot_smoke` korak 5b s pravim G4 iz `GameState` (poklon danas nije uzet → nalaz čeka; `claim_pip_gift()` → Pip drži nalaz; nov poklon usred držanja ga prekine). A/B: s `_pip_gift_pending()` bez `GameState` padaju tačno tri provjere pravog G4 |
| 5 | `claude/b24-cosmetics-3` | cijela `d1ff52e` | `1b12e1d` | kod, testovi i docs gotovi; fale samo slike. `item_preview.gd`: memorija (D4) je u čekanje atlasa dodala provjeru malog RAM-a (`_may_request_atlas`), paket 3 je istu petlju izvukao u `_until_near_scroll_view()` za ukrase staze → atlas skina čeka i D4 provjeru, ukrasi staze čekaju samo vidljivi dio (kao u paketu 3) |
| 6 | `claude/b24-rewarded` | cijela `5be36bb` | `8f7aa61` | oba mjesta isključena (`data/ads/rewarded_spots.json`); WIP je status + model ekonomije. Sukobi, sve zadržano: `game_state.gd` (`rewarded_spots` uz `weekly_seed` i `season_ready`: polje, init, save, load), `level_path_reward_popup.gd` (K1 trenutak za ocjenu + J2 „×2 coins"), `shop_screen.gd` (`_sync_new_looks` + reset ponude Free coins), komentari analitike, `test_retention_forecast.py` (red zbira ima i `sw`/`swr`/`swp` i `q_`/`x_`/`w_`/`o_`; 40 / 40), scope, changelog |
| 7–10 | FPS + F3, Reduce motion, zvuk, novi zvukovi | vidi § 1 | | |
| 11 | `claude/ui-kit-f5144a` | `258369c` | `a47fc0a` | bez sukoba (samo `design/`, docs) |
| 12 | `claude/mock-shop-seasons-d6f2bf` | `c42613d` | `8fdafba` | bez sukoba |
| 12 | `claude/mock-shop-looks-5266e5` | `89b5f49` | `aa4e2f1` | bez sukoba |
| 12 | `claude/mock-shop-boosters-cf6204` | `15e7cdb`, pa krug 7 `f8b9476` (lokalni vrh) | `cd5c0c3`, `3ff9ccd` | bez sukoba; krug 7 = Magnet, Twin, Loot u sheetu (odluka U3), Home Boosts, cvijet koji fali → Camp. Samo `design/` i docs, kod igre nije diran |
| 12 | `claude/mock-journal-b1da3d` | `9aff0d4` | `9f2f69a` | bez sukoba |
| 13 | `claude/ui-art-0421fe` | `8d7027e` | `173faa4` | bez sukoba (art u `design/ui-redesign/`) |
| 13 | `claude/ui-capture-b98683` | `49bb679` | `51b4e2e` | bez sukoba (slike stila, dev `ui_redesign_capture.gd`) |
| 14 | `claude/redesign-godot-perf-15636b` | `c57b1d2`, pa `054dad2` | `c7aeef9`, `15f2def` | katalog (#204–#206 jedinstveni). Uz bench i „Android Phone Perf" preset: N-03 i N-08 (mjerni APK ne šalje analitiku). `054dad2`: bench čeka watchdog, ponavlja i ima pre-roll za prvo crtanje; `fps-budzet-godot.md` (krug 5c). Samo alati i docs (`redesign_bench_runner.gd` ne koriste ni smokeovi ni GUT) |
| — | `claude/redesign-port-plan-cdd1d0` | `1631445` | `40c7588` | samo docs: `plan-ugradnje.md` (podjela U3a / U3b, trake Boosts), scope (redizajn i Boosts u sljedećem buildu, Golden Album zadnji). Changelog: dva unosa na istom mjestu, oba zadržana |
| — | `claude/review-bug-sec-e13111` | `160495a` | `ef6a92a` | bez sukoba. N-02 (kapija provjerava MeadowNotify), N-05 (env se vraća). `release-gate-test.ps1` 23 / 23, `android-presets-test.ps1` OK. Pa `f975b97` (`e6c0bb3`): faza 1b, samo docs — nalazi N-12–N-22 idu sesiji za popravke reviewa; **N-15** (`arena_pour_light_smoke` poslije C7) je već ispravljen ovdje u `27d202b` |

Popravke testova na integraciji (`10fb9bf`): `season_ready_smoke` `_all_off()` sada gasi i Pipov dnevni poklon i dnevne zadatke, kao `home_tab_news_smoke`; `field_pip_holds_loot_smoke` (red 4) označi današnji poklon uzetim — dok Pip drži poklon, nalaz čeka (G4 ima prednost; korak 5 poklon i dalje forsira preko `pip_gift_check`). Poslije redova 2 i 3 (`27d202b`): `arena_pour_light_smoke` čita crtež sjemenke s `Tilt/Art` (C7: Node2D u centru sjemenke, crtež u mirovanju na `-size / 2`), `run_basket_back_smoke` ispisuje `ime OK`. Na čistom saveu (`-CleanSave`) tačka Home je gorjela zbog `goals` i `pip_gift`, ne zbog sezone. Uzrok postoji i na bazi (smoke i `home_news.gd` nisu mijenjani), isti obrazac kao #145.

Katalog grešaka poslije svih spajanja: **192 unosa, nijedan broj dvaput** (`grep -o '^## #[0-9]*' … | sort | uniq -d` je prazno).

## 1c. Poslije talasa 0: docs i talas 1 redizajna

Koordinator je talas 1 pokrenuo od `6b9a851` (sav talas 0 je u njemu). Gotovi paketi i docs grane se spajaju ovdje, redom U0b → U5 → U0a (plan § 7); popravke reviewa i QA čim stignu.

| Grana | Vrh | Merge | Šta |
|---|---|---|---|
| `claude/redesign-godot-perf-15636b` | `054dad2` | `15f2def` | bench čeka watchdog; `fps-budzet-godot.md` (u § 1b, red 14) |
| `claude/redesign-port-plan-cdd1d0` | `1631445`, `d7e8af0` | `40c7588`, `eaf3f10` | podjela U3a / U3b, trake Boosts; ugovor kartica U3a / U3b, N-17 i N-25 u planu |
| `claude/review-bug-sec-e13111` | `f975b97`, `059a081` | `e6c0bb3`, `763055c` | faze 1b, 1c, 1d (samo docs) |
| `claude/mock-shop-boosters-cf6204` | `5424b2d` | `cad7ba5` | krug 7 odobren za U3b, pitanja 15–17 odlučena |
| `claude/qa-critic-0aba3f` | `c1e6f6a` | `2a73a90` | `qa-kriticar.md` i slike u `docs/` (~1,8 MB, van `game/`, ne ide u AAB) |
| **`claude/redesign-u5-32e2d8`** (U5 art) | `a0d551e` | `3751573` | 157 zajedničkih slika s `.import` fajlovima (`game/assets/ui/redesign/common`), alat za pečenje (`redesign_bake.gd`, `redesign-bake.ps1`), `test_redesign_bake`, `redesign_common_art_smoke`; grana: GUT 703 / 703, art 13,7 MB AAB-a (budžet 25). 6 `.uid` fajlova koje je uvoz u U5 worktreeju napravio za tuđe skripte nisu u grani i nisu dodani |
| `claude/release-gate` | `cb053b8` | `e926b6d` | N-07, N-30–N-33: istorija verzija i granica veličine AAB-a (`release-history.json`, `release-limits.json`), zvukovi na čekanju, spisak za telefon; preset „Android Release APK" dobija `custom_features="test_apk"`, pa njegova analitika ide kao `isDebug` (N-33), AAB preset nije diran. `release-gate-test.ps1` GATE TEST OK (67), `android-presets-test.ps1` OK (oba bez Godota) |
| `claude/game-fps-opt-b656cb` | `c3a67eb` (FPS krugovi 6–7) | `8471a60` | brže otvaranje polja, `home_open_close` p99 i swipe sezone: pogled hoda Pipa se gradi dok je polje zatvoreno (`UiPip.prebuild_view`), livada susjednih kartica unaprijed, skriven Boosts sheet se preskače. Katalog #203 (193 unosa, bez duplikata). `prebuild_view` mijenja poglede tamo i nazad; s korpom (#14) čuvan pogled skida korpu, prikazani je dobija, pa korpa ostaje samo na prikazanom. **Za U3b:** novi Boosts sheet zadržava pravilo — skriven sheet se ne osvježava (`upgrade_sheet_v2_smoke` § 5 to provjerava) |
| `claude/review-bug-sec-e13111` | `4078e2a` | `767a712` | faza 1e: rani review talasa 1 (U5 Art, U0a Shop školjka), samo docs |
| `claude/release-gate` | `ae972fc` | `1e0fc30` | N-36: kapija čuvara izdvojena u `scripts/godot-gate.ps1` (nečitljivo stanje ili rezervacija = čekaj), koristi je `redesign-bench.ps1`; vodič za upload. `release-gate-test.ps1` 67 / 67, `godot-gate-test.ps1` 15 / 15 (oba bez Godota) |
| **`claude/redesign-u0b-b4b6cb`** (U0b zajedničko) | `9c24c11` | `9b86f71` | rail scroller, release akcije, motion tokeni, `PartMotion`, kuke huba. **Sukob** u `scripts/redesign-bench.ps1`: zadržana strana integracije (kapija kroz `godot-gate.ps1` i retry petlja) + U0b parametar `-Script` s preimenovanjem `$script` → `$runScript` u **oba** poziva `Invoke-BenchGodot` (prvi i retry) — PowerShell ne razlikuje `$Script` i `$script`, pa bi retry sa starim imenom pustio vrijednost `-Script` umjesto izabranog bencha. Skripta se parsira bez grešaka |
| `claude/redesign-u5-32e2d8` | `db79c49` | `a0e5531` | popravke alata za pečenje N-34–N-36 |
| **`claude/redesign-u0a-8a5e3f`** (U0a Shop školjka) | `1192995` | `2bd8bff` | `shop_screen` podijeljen na školjku, stranice tabova i zajednički tok kupovine; #302 zastoj huba od učitavanja stranica; liste drže mjesto ispod otvorenog sheeta; N-37–N-39. **Talas 1 (U0b, U5, U0a) je cijeli spojen** |
| `claude/review-bug-sec-e13111` | `d4164ef` | `cc2ef59` | faza 1e: review U0b i provjere popravki U5, U0a, kapije; N-40–N-43 (docs) |
| `claude/qa-critic-0aba3f` | `42e3ea6` | `feee393` | rezultati QA kruga na čistom saveu (docs) |
| **`claude/review-fixes-c6927f`** | `7a66a10` | `401cccd` | N-12–N-28 i #304: GUT nikad ne piše pravi save (`test/save_guard.gd` kao pre-run hook GUT-a, `gut-run.ps1` sam pravi privremeni APPDATA, `release-check.ps1` briše svoj GUT folder), IAP testovi čiste tokene; N-28 uključuje Second wind prije javnog izdanja. Katalog #304, #400–#410 |
| _integracija_ | — | `461e9bf` | `Get-GodotExecutable` (`scripts/godot-lib.ps1`) s jednim kandidatom vraćao „C": `Where-Object` bez `@(...)` vrati string. Popravljeno `@(...)` oko pipelinea; novi `scripts/godot-lib-test.ps1` (4 provjere, bez Godota), A/B: stari kod pada tačno na dvije provjere s jednim kandidatom |
| **`claude/qa-fixes`** | `4021af9` (od `2a73a90`) | `62a961b` | Q-01 keš glifova, Q-02 Android Back na svakom ekranu (`BackNav`, `quit_on_go_back=false`), Q-04 / Q-13 Ormar, Q-05 pauza na gubitak fokusa, Q-06 / Q-07 prozori runa, Q-09 tabovi Ormara, Q-12 Gift na novi dan, Q-14 sjeme. **Sukob** u katalogu: obje strane (#304, #400–#410 i #420–#422) |
| _integracija_ | — | `cb5dda9` | **#240:** Q-02 isključuje `quit_on_go_back` i gasi igru kroz `get_tree().quit()`, pa N-20 put u `reminders.gd` (zakaži na Back dok je plugin živ) više ne radi, a na Androidu se plugin odjavi prije `_exit_tree`. Git nije javio sukob, a testovi obje grane su prolazili (N-20 test sam uključi `quit_on_go_back`). `BackNav.quit_game()` sada zove `Reminders.leave()` prije `quit()`; GUT `test_reminders.test_back_nav_quit_schedules_before_quit` |
| `claude/game-fps-opt-b656cb` | `d61da47` (FPS krug 8) | `d023ceb` | hladan start: Home i susjedi se učitavaju u threadu iz `SceneRouter._init`, sivi shader polja se grije u prvom frejmu pod splashom; ugašeno pod `-s` skriptama i testovima (`MM_BOOT_PREFETCH`). **Sukob** u `scene_router.gd`, ručno: deklaracije obje strane; `_ready` pravi `BackNav` pa odgađa zagrijavanje; nove funkcije obje grane idu poslije `_ready` (lijepljenje redom bi stavilo poziv zagrijavanja iza `return` u `is_back_handled()`) |
| _integracija_ | — | `c22bd40` | **#241:** `smoke-all.ps1` je folder kruga zvao samo po sekundi, pa su dva kruga (druga sesija) u istoj sekundi dijelila `appdata_0`; `season_sync_smoke` je čitao save dok ga je drugi krug pisao. `New-SmokeRunRoot` (`godot-lib.ps1`) dodaje PID; `godot-lib-test.ps1` 7 / 7, A/B: staro ime pada na 2 |
| _integracija_ | — | `32884c0` | **#240, jednom:** poslije `BackNav.quit_game()` stižu i `APPLICATION_PAUSED`, `WM_CLOSE_REQUEST` i `_exit_tree`; čuvar `_left` u `Reminders.leave()` ih propusti bez novog zakazivanja. GUT `test_reminders.test_back_nav_quit_schedules_once`; A/B: bez čuvara 4 brisanja umjesto 1 (pada i `test_one_exit_schedules_once`), s njim 799 / 799 |
| _integracija_ | — | `b9cfbbc` | **#242** (statički pregled QA / review / FPS 8 poslije spajanja): `ShopSheet` (U0a) se zatvara na Android Back, ali to ne javlja `BackNav`u (Q-02), pa bi isti Back sa Shopa prebacio i na Home, a na Homeu (Boosts sheet, U3b) upalio toast za izlaz. `ShopSheet` sada zove `SceneRouter.note_back_handled()`, a `BackNav.page_idle()` gleda grupu `shop_sheet_open`. GUT `test_back_nav_shop_sheet` (3) + korak 3b u `back_button_smoke`; A/B u oba |

Sukobi: changelog kod `1631445` (dva unosa, oba zadržana), `redesign-bench.ps1` kod U0b, katalog kod QA popravki i `scene_router.gd` kod FPS kruga 8; ostali bez sukoba. Nijedan merge commit ne nosi EOL šum `.import` fajlova (provjereno po commitu).

## 1d. Talas 2 redizajna

Paketi talasa 2 stižu redom (koordinator); svaki se spaja s punim GUT-om i smokeovima koje dira (`-CleanSave -Workers 1`). Pun `smoke-all -CleanSave` s rezervacijom ide kad je talas 2 spojen.

| Grana | Vrh | Merge | Šta |
|---|---|---|---|
| `claude/redesign-u4-journal` | `9e20c3c` (U4-a, od `2bd8bff`) | `137bc20` | Journal: školjka, knjiga, Seasons, Blooms, shader okreta stranice ([[04-experience/ui-redesign/ugradnja/u4-journal|izvještaj]]). Obrisan `album_window_smoke`; izmijenjeni tuđi `perf_suite_bench`, `premium_motif_smoke`, `rarity_colors_home_smoke`, `rarity_marks_smoke`, `weekly_seed_smoke`. Jedan sukob, `journal_detail_smoke.gd`: provjere review N-22 (zalijepljeno zaglavlje nad ★3 koja čeka, #11b T2 s očišćenim kešom `FlowerAssets`) su se srele s prepisanim smokeom; U4 ih već nosi na novim karticama (`_bar_over_pill`, T2 kartice T1), pa je uzeta njegova verzija. Lokalni `b06ba0f` paketa (spojio je `32884c0` u svoju granu) je isto tako riješio |
| `claude/redesign-u3a-boosters` | `7b440d1` (U3a, od `2bd8bff`) | `84df84b` | Shop › Boosters (Merge Hint sheet, Loot Burst) i Support bez IAP-a ([[04-experience/ui-redesign/ugradnja/u3a-boosters-support|izvještaj]]); okrenuta 2 asserta O1 u `test_iap_switch` / `test_coin_offers` (odobreno). Bez sukoba. `ShopBoosterSheet` nasljeđuje `ShopSheet`, pa Back već javlja `BackNav`u (#242) |
| `claude/redesign-u3b-boosts` | `5617fb0` (U3b, od `2bd8bff`) | `9147fd6` | 4 pregleda traka (`BoostTrackSheet`), Shop kartica traka, Home lista u jeziku Shopa ([[04-experience/ui-redesign/ugradnja/u3b-boosts|izvještaj]]). Bez sukoba; `main_menu.gd` se sam spojio s Q-02 / Q-04 (`on_meta_page_left` zatvara Boosts sheet, a s njim i pregled) |
| _integracija_ | — | `2b95383` | U3a i U3b su se ovdje prvi put sreli: **#243** Back na pregledu traka iznad Boosts sheeta (Home) zatvarao je i Boosts sheet — roditelj dobije Back prije djeteta; **#244** U3b smokeovi traže Shop karticu po traku, U3a je pamti po id-u reda, pa su za 3 od 4 traka tiho pravili svoju. Popravke: `main_menu._close_sheet_on_back` prvo zatvori pregled; `shop_page_boosters.get_card` prima i trak. Novi `shop_boost_tracks_smoke` (ugovor U3a / U3b bez rezerve) i korak u `back_button_smoke`; A/B u oba |
| `claude/redesign-u4-journal` | `7431850` (U4-b, na `b06ba0f`) | `226b602` | novi detalj cvijeta, Collect N jednim saveom (`GameState.claim_journal_t3_batch`), stari Journal obrisan. Unakrsni merge (grana nosi `b06ba0f` = `32884c0` u U4-a): `journal_detail_smoke.gd` u sukobu s virtuelnom bazom, uzeta verzija U4-b (nosi N-22 i #11b). `claim_journal_t3_batch` = ista pravila kao `claim_journal_t3`; novi detalj javlja Back `BackNav`u i drži grupu `flower_detail_open` |
| _integracija_ | — | `104b580` | **#245:** od U3a (O1) Support se gradi i bez kupovina dok je igrač na Homeu, pa je kartica Starter Packa tražila atlas skina Blossom mimo D4 pravila (LowRamMode: atlas tek kad je Shop blizu). Uhvatio `low_ram_atlas_smoke` u krugu poslije U4-b. `_add_pip` čeka `ItemPreview.near_hub_page`; A/B |
| `claude/redesign-u1-seasons` | `6c88a93` (U1, od `2bd8bff`) | `8037bd2` | Shop › Seasons lista i pop-up sezone (`SeasonSheet` na `ShopSheet`), umjetnost kartica, pregled polja ([[04-experience/ui-redesign/ugradnja/u1-seasons|izvještaj]]). Bez sukoba: `shop_screen.gd` drži `get_booster_card -> Control` (U3a) i `get_season_card -> SeasonShopCard` (U1); Ember provjera u `shop_open_smoke` ostaje; obrisani `season_pack_card.gd` niko drugi ne koristi |
| `claude/adaptive-difficulty` | `5140ffd` (od `ba65ddf`) | `2be1d5d` | Second wind od 2 pada zaredom u stepenicama 25 / 45 / 70 / 95 %, zadnja garantuje prolaz (`second_wind_steps` u `levels.json`, katalog #411, #412); GUT kapija pada (exit 5) kad se test skripta preskoči (#413, `f33fced`). Bez sukoba: jedina izmjena `game_state.gd` na ovoj strani od `ba65ddf` je `claim_journal_t3_batch` (U4-b), van bloka Second winda; svi pozivi `with_second_wind` daju stepenicu, `run_controller` i dalje čita `is_second_wind_run()`, analitika `second_wind` broji stepenice. Katalog poslije spajanja: 218 naslova, bez duplikata |
| _integracija_ | — | `f9f42cd` | `back_button_smoke` korak 3c (review uz N-44): pravi `WM_GO_BACK_REQUEST` na pop-upu sezone (U1 `SeasonSheet`, otvoren tapom na karticu u hubu) zatvara samo pop-up, hub ostaje na Shopu. `SeasonSheet` nema svoj Back kod (dobija #242 kroz `ShopSheet`), a U1-ov smoke šalje samo `ui_cancel`. A/B: bez #242 korak 3c pada |
| `claude/hub-warm-tap` | `dd85bf6` (U4-c, na U4-b `7431850`) | `def4fc8` | detalj cvijeta ne čeka sliku tiera (T3 pa zamjena u istom frejmu), Album unaprijed traži T1–T2, `FlowerAssets` keš `has_file` pod mutexom + `peek_texture` / `is_loading`. Bez sukoba; U3b cvjetne slike traži samo kroz `FlowerAssets` (`boost_stage_automerge`: `prefetch` / `get_texture`), pa dijele isti `_pending`; ostala U3b pozadinska učitavanja su atlas pickupa i skripte. Detalj zadržava `note_back_handled` i `flower_detail_open` |
| _integracija_ | — | `92d03af` | **#246:** `journal_book_smoke` je čekao pripremu Journala u hubu 10 s; u punom hubu 5,7–9,9 s (sonda), pa je pao jednom u krugu U4-c. A/B: tri fajla igre iz U4-c na stanju prije spajanja 8,1–8,3 s — paket nije uzrok. Rok 20 s + ispis izmjerenog vremena |
| `claude/redesign-u5-n43` | `5393476` (U5, od `2bd8bff`) | `7b31a40` | alat za pečenje dira samo svoj izlazni folder (N-43); grana nosi i #241 (isti kod kao ovdje) i `@(@(...))` oko kandidata za Godot u `godot-lib.ps1` (`godot-lib-test.ps1` 7 / 7). Bez sukoba |
| `claude/review-bug-sec-e13111` | `665bca5` | `b073532` | samo `review-bug-security.md`: faza 1f (N-44 / N-45 = ovdje #242 / #243) i talas 2 (N-49–N-62; važni N-49, N-55, N-56 popravljaju vlasnici paketa na svojim granama) |
| `claude/design-b25-01be43` | `be1dfd3` | `f9635c4` | build 25 spec formacija prepreka (docs + Python: `b25_formations_check.py`, nacrt JSON, izvještaj simulacije, `b24_economy_sim.py`); igra netaknuta |
| `claude/fix-u4-review` | `8e05b99` (na U4-c `dd85bf6` + `2be1d5d`) | `46e598e` | popravke reviewa za Journal: N-55 (hero i portret pri prvom otvaranju detalja), N-56 (swipe koji se vrati ili zatvaranje Settingsa ne vraća knjigu na ulaznu stranicu), N-57 („Not found yet“ se zatvara s detaljem, prvi Back drugdje se ne guta), N-53 dio Journala (napušteni zahtjevi slika scene se preuzmu); katalog #448, #449, #455, #456 u `u4-journal.md`. Bez sukoba; detalj drži `note_back_handled` i `flower_detail_open`, sakupljač i `BackgroundLoad._drain` oba provjere status prije `load_threaded_get` |
| `claude/fix-u3b-review` | `882209e` (od `2be1d5d`) | `142bb5b` | N-49 (brzi tapovi poslije kupovine nivoa traka kupe i sljedeći bez vidljive potvrde), N-50, N-53 (dio U3b), N-54; novi `boost_fast_tap_smoke` (pravi dodir, A/B) i `boost_preview_cost_bench`. Bez sukoba; Back traka (#243) i traženje kartice po traku (#244) netaknuti |
| `claude/fix-u1-review` | `0b18571` (od `2be1d5d`) | `bd2049a` | N-53 (dio U1) i N-58–N-62 u pop-upu sezone; novi `season_sheet_review_smoke`, dodatak `touch_scroll_seasons`. Bez sukoba; novi `SeasonSheet._notification` hvata samo `PREDELETE` (N-53), Back i dalje kroz `ShopSheet` (korak 3c) |
| `claude/fix-u3a-review` | `e3a55ae` (od `2be1d5d`) | `2d757fa` | N-51 (iskren tekst bez kupovina: „Not available yet“), N-52 (jedan vlasnik reda Free coins, `builds_free_coins_row(tab)`); novi `test_free_coins_owner`. Bez sukoba; #245 u `shop_support_card.gd` ostaje (grana mijenja samo komentar) |
| `claude/redesign-u0b-fixes` | `d2c664c` (od `def4fc8`) | `ff0b5d7` | N-40 (jedno osvježavanje Shopa po ulasku), N-41, N-42 (`HubExitMarker`: trenutna stranica dobije `hub_page_left` dok je još u stablu), #362 (brojač novčića čeka novčiće u letu); novi `hub_coin_hold_smoke`. Swipe koji se vrati više ne osvježava stranicu — uz N-56 (Journal osvježava na mjestu kad ga pozovu) oba drže. `hub_prewarm_smoke` čeka probnu stranicu do 12 s: poslije spajanja U3b i U1 popravki stari rok od 4 s je ovdje padao svaki put (sonda: trenutna stranica Journal još gradi susjednu stranicu, a hub joj ispravno daje prednost) |

Tiho (git ne vidi), provjereno poslije U4-a: Journal nema svoj Back (samo detalj cvijeta, koji javlja `BackNav`u); `on_meta_page_left` iz Q-04 i dalje postoji u novom `collection_journal.gd`; FPS 8 i dalje u threadu pri startu učitava `collection_journal.tscn` (sada teži) — proba hladnog starta prolazi.

## 2. Popravke iz pregleda builda 24

Izvor: `git show origin/cloud/b24-review:docs/06-production/build-24/pregled-koda-oblak.md`. Redoslijed commitova: Journal, sjemenka sedmice, run, Arena, podsjetnici.

| # | Šta je bilo | Popravka | Test | Commit |
|---|---|---|---|---|
| 1 | tagline sezone preko vijenca pune livade | već popravljeno u build 24 integraciji (#127) | `meadow_trophy_smoke` prolazi | — |
| 2 | tap na zalijepljeno zaglavlje Journala otvori red skrolovan ispod njega (detalj ili kristal koji se ne vidi) | pozadina zaglavlja `MOUSE_FILTER_STOP`. Skrol radi jer `TouchScroller` i swipe huba čitaju dodir u `_input` | `journal_detail_smoke` 7b: pravi `InputEventScreenTouch` na zaglavlje iznad nađenog reda → ništa se ne otvori, coini isti; povlačenje od zaglavlja i dalje skroluje (≥ 100 px) | `de623f5` |
| 7 | pozadina zaglavlja ne prati papir albuma (krem traka na Night Sky lavandi) | `_apply_frame` boji i `_sticky_bg` | `journal_detail_smoke` 7c: Night Sky → boja papira; vrati okvir → ista kao stranica | `d219cc8` |
| 11b | prvo otvaranje detalja cvijeta viđenog samo na T1 učita T2 sinhrono u `_draw` | red takvog cvijeta zatraži T2 u pozadinskom threadu (`FlowerAssets.prefetch`) | `journal_detail_smoke`: red T1 cvijeta druge sezone zatraži `<id>_t2` | `73f2e2a` |
| 13 | detalj cvijeta klizi preko trake tabova dok se otvara / zatvara / vuče | overlay detalja `clip_contents = true` | `journal_detail_smoke`: overlay reže i ne prelazi dno stranice | `c8a8885` |
| 11a | tagline mijenja temu fonta i mjeri tekst svaki frejm prelaza polja | boja i raspored taglinea samo kad se promijeni sezona; svaki frejm samo providnost | `journal_detail_smoke` 8: 10 frejmova prelaza → 0 promjena teme | `f16910a` |
| 6 | „This week“ u redu imena (~168 px) skrati skoro svako ★2 / ★3 ime („Harvest Pu…“) | oznaka ide u **gornji desni ugao reda**, iste visine kao NEW lijevo; ime ima cijeli red | `weekly_seed_smoke` 5: ime sjemenke sedmice nije skraćeno, oznaka je na uglu reda | `e3dd1d2` |
| 3 | sjemenka sedmice skoči na drugu vrstu kad nov igrač usred sedmice otključa ★2 / ★3 vrstu | prvi izbor sedmice se pamti po sezoni (`weekly_seed.picks_week` / `picks` u saveu; stari save učita prazno) dok je vrsta kandidat; nova sedmica bira iz pune liste — #238 | GUT `test_unlock_mid_week_keeps_the_seed` (+ save/load test proširen) | `c93b5eb` |
| 5 | Pauza → Quit se broji kao pad: raste niz za Second wind, BAL-01 podaci (`f<L>`, `swr`, `first_fail`) broje izlaze | `finish_run(…, quit)`: plijen je i dalje plijen pada, ali niz padova se ne mijenja; analitika na quit preskoči `f<L>`, `swr`, `swp`, `first_fail` (`gb` se broji) | GUT `test_quit_does_not_count_as_a_fail`, `test_quit_is_not_a_fail`; `run_redesign_smoke`: pravi Quit ne mijenja niz | `325e969` |
| 4 | najava zlatnog grma i naljepnice (z 45) preko menija pauze i banera kraja, i u snimku plijena | pauza i `_end_run` ih sklone; poslije pauze najava se vrati dok je grm još iznad | `run_golden_bush_smoke` 6b + kraj runa. Usput: `run_golden_bush_smoke` i `run_near_miss_smoke` sada ispisuju `<ime> OK` (smoke-all ih je vodio kao „no OK line“) — #237 | `9c8c147` |
| 8 | naljepnica iznad Pipa može pokriti sljedeću prepreku u stazi zadnjih ~0,3 s | dok je naljepnica na ekranu, run je svaki frejm poredi s tijelima prepreka; preko prepreke je **30 % providna** (`self_modulate`), poslije opet puna. Mjesto ostaje iznad Pipa | `run_golden_bush_smoke` 6c: prepreka iza naljepnice → providna; prepreka prošla → puna | `a068d9b` |
| 12 | Second wind bi svaki frejm pravio kopiju configa levela (`get_run_duration()` u `_process`) | trajanje runa se pročita jednom na startu (`_run_duration`; Endless = INF) | `level_assist_smoke`: zapamćeno trajanje = `get_run_duration()` i s uključenim prekidačima | `d50caea` |
| 9 | sjemenka spašena od Nibbsa, puštena odmah, ostane podignuta i nagnuta | skala i nagib idu samo kroz `_pose_tween`; `_fx_tween` vodi samo providnost — #239 | GUT `test_quick_tap_rescue_lands_flat` | `9c00f07` |
| 10 | izlaz Back dugmetom s početnog ekrana možda ne zakaže podsjetnike | autoload zakaže i u `_exit_tree` (Back unutar igre i dalje ništa ne zakazuje) | GUT `test_quit_by_back_schedules_on_exit_tree` | `597d7eb` |

**A/B (test na starom kodu pada):** #2 i #7 (`journal_detail_smoke`: „a tap on the sticky header must not open the row hidden under it“, „sticky header background should follow the album paper“), #4 (`run_golden_bush_smoke`: „pause should hide the herald and stickers (herald true, 8 parts)“), #9 (skala 1,12 i nagib −3° umjesto 1,0 / 0°), #6 („the name … is not shortened (272 of 368 px)“). #8, #10, #11a, #11b, #12 i #13 testiraju novu funkciju ili svojstvo koje stari kod nema.

**Napomena za redizajn:** plan ugradnje redizajna (`claude/redesign-port-plan-cdd1d0`, `plan-ugradnje.md`) briše `collection_journal_row.gd` i već navodi popravke #2, #6, #7, #11b i #13. Kad redizajn Journala dođe na ovu granu, te popravke se moraju prenijeti u novi kod (testovi u `journal_detail_smoke` i `weekly_seed_smoke` to hvataju).

## 3a. N-06 — mapa brojeva u katalogu

Pregled builda 23 je uzeo #130–#134, a iste brojeve su imale grane memorije (#128–#131, #133), FPS-a (#132) i zvuka (#134). Prenumerisani su unosi **builda 23**, u katalogu i u svim referencama (kod, testovi, `pregled-koda.md`, `wip/b23-review-fixes.md`); red **Datum** svakog unosa navodi bivši broj.

| Bivši (b23) | Sada | Unos |
|---|---|---|
| #130 | **#230** | stari save: sanduk otvoren prije ažuriranja pokaže „svih 7 dana uzeto" |
| #131 | **#231** | poslije ponoći tap na Gift kaže „Tomorrow" |
| #132 | **#232** | Android Back dok je otvoren prozor na polju zatvori polje |
| #133 | **#233** | „Welcome back!" prebriše otvoren prozor poklona |
| #134 | **#234** | vijenac ostane nevidljiv kad se u toku ulaza otvori druga sezona |

#130, #131, #133 su ostali memoriji, #132 FPS-u, #134 zvuku (`startup_memory_bench.gd` „katalog #133" pokazuje na memorijski unos — tačno). Ostale grane talasa 0 donijele su #160, #161, #170, #171, #201, #202, #204–#206, #250, #251 — jedinstveni. Poslije svih spajanja katalog ima **192 unosa, nijedan broj dvaput**. Rezervisani blokovi za redizajn: [[04-experience/ui-redesign/plan-ugradnje|plan-ugradnje]] § 2.1 (#300–#379); K11 (red 3) je svoj „#150" iz patcha primio kao **#170** još na svojoj grani.

## 3b. Novi unosi u katalogu

| # | Šta |
|---|---|
| #235 | paralelne grane uzmu iste brojeve: build 23 #130–#134 → #230–#234; poslije spajanja `uniq -d` |
| #236 | spajanje bez sukoba, a smoke se ne parsira: jedna grana briše pomoćnu funkciju, druga je počne zvati |
| #237 | `ime: OK` vs `ime OK`: smoke koji prolazi se u smoke-all vodi kao pao |
| #238 | sjemenka sedmice iz liste koja raste usred sedmice |
| #239 | dva tweena na istom svojstvu: pobijedi onaj koji zadnji završi |
| #240 | dvije grane bez sukoba, a popravka jedne tiho prestane raditi: N-20 zavisi od `quit_on_go_back`, Q-02 ga isključi |
| #241 | dva kruga `smoke-all` u istoj sekundi dijele folder i APPDATA: test čita save koji drugi upravo piše |
| #242 | Back na novom sheetu, a BackNav ga ne vidi: Q-02 je pisan prije U0a, sheet zatvori sebe, BackNav ode dalje |
| #243 | Back na sheetu koji je dijete drugog sheeta: roditelj dobije Back prvi i zatvori oba (Q-02 uz U3b) |
| #244 | dva paketa, dva ključa: jedan traži karticu po traku, drugi je pamti po id-u reda; smoke tiho pravi svoju |
| #245 | odobrena izmjena jednog paketa (O1) probudi stari kod koji ne zna za pravilo memorije (D4) |
| #246 | rok smokea izmjeren na grani paketa, a u punom hubu je priprema duža: smoke na granici |

## 4. Za vlasnika — provjeriti na telefonu

1. **#6 „This week“ u uglu reda** (odluka dizajna). Pregled je predložio red ispod imena ili kraću oznaku „Week“. Izabran je ugao reda (kao NEW na lijevoj strani), jer red ostaje iste visine i ime je cijelo. Pogledati Journal sa sjemenkom sedmice.
2. **#8 providna naljepnica** (odluka dizajna). Pregled je predložio pomjeranje ili providnost. Izabrana je providnost (30 %) samo dok je naljepnica preko prepreke: mjesto „iznad Pipa“ iz specifikacije ostaje. Pogledati run sa zlatnim grmom i prepreku odmah iza njega.
3. **#10 podsjetnici poslije Back.** Uključiti podsjetnike, izaći Back dugmetom s Homea, pa `adb shell dumpsys jobscheduler | grep mergemeadow` (ili sutra stigne poruka).
4. **#2** tap i povlačenje po zalijepljenom zaglavlju Journala (prstom): ne otvara red ispod, skrol radi.
5. **#5** Pauza → Quit nekoliko puta na istom levelu: Second wind se ne nudi zbog izlazaka.
6. **Redovi 2 i 3:** provjere na telefonu su u [[06-production/build-24/run|run]] (§ 8–11; #18 modal: dodirnuti traku tabova dok je otvoren) i [[06-production/build-24/mod-za-ljevake|mod-za-ljevake]]. Na integraciji uz to: Left-handed uključen + run s izabranim sjemenom (Pip s korpom na zrcaljenoj traci desno).

## 5. Testovi

**Pravilo testova od 2026-12-29 (koordinator):** pun `smoke-all -CleanSave` samo na kontrolnim tačkama — kad je cijeli talas 1 spojen (U0b, U5, U0a) i kad su spojene popravke reviewa i QA; za te krugove koordinator pravi tihi prozor (pauzira Godote ostalih sesija). Između kontrolnih tačaka: poslije svakog spajanja GUT + smokeovi koje paket dira (njegov izvještaj ih nabraja) + mješoviti Shop i hub smokeovi.

**Izmjena 2026-12-31 (koordinator, poslije pauze vlasnika):** kontrolna tačka talasa 1 je preskočena; jedan pun `smoke-all -CleanSave` s rezervacijom (`reserve.txt` = `next-build-int`) ide kad se spoji talas 2. Do tada: normalna kapija, poslije svakog spajanja GUT i smokeovi koje paket dira. Kapija se provjerava svakih 15 s, kao `scripts/godot-gate.ps1`.

Svi smokeovi i GUT idu sa `APPDATA` na scratch kopiju (pravi save vlasnika nije diran), headless, `--audio-driver Dummy`, jedan Godot proces. Od 2026-12-28 23:30 svaki Godot kreće tek kad `C:\Users\Alem\mm-watchdog\state.json` kaže `"ok_godot": true` (pravilo koordinatora, laptop s 2 jezgre); smokeovi zato idu jedan po jedan kroz `smoke-all.ps1 -Workers 1 -CleanSave -Filter ^ime$`.

| Faza | GUT | Smokeovi |
|---|---|---|
| master + build 23 | 558 / 558 | — |
| + memorija | 580 / 580 | 18 / 18 ciljanih; 4 / 4 s `MM_LOW_RAM` |
| + FPS + F3 | 603 / 603 | 35 / 36 (`daily_gift_smoke` se nije parsirao → `763eec9`, poslije 2 / 2, i 1 / 1 s `-FrameDelayMs 80`) |
| + Reduce motion | 603 / 603 | 31 / 31 ciljanih |
| + zvuk Z3/Z4 | 613 / 613 | `audio_smoke`, `hub_coin_count_smoke` 2 / 2 |
| + novi zvukovi | 613 / 613 (10459 provjera) | 12 / 14 ciljanih (dva pada su bila A/B „prije“ za #4 i format ispisa, #237) |
| popravke b24 | ciljani GUT 80 / 80 (`test_weekly_seed`, `test_level_difficulty`, `test_analytics_v2`, `test_pest_rescue`, `test_reminders`) | 15 / 15 ciljanih (Journal, run, Arena, Home, sezona) |
| pun krug prije talasa 0 (`4a2d87c`) | 624 / 624 (65 skripti, 10514 provjera) | 160 / 166 OK; prekinut restartom aplikacije. Pali `season_ready` (tačka Home gori zbog `goals` i `pip_gift` na čistom saveu → `10fb9bf`) i `shop_looks_v2` („Frost preview has no Pip“; poslije spajanja paketa 3 prolazi); `upgrades_per_season` prekinut, `wardrobe` i `weekly_seed` nisu stigli (u ciljanom krugu talasa 0 sva tri OK) |
| talas 0 (`ef6a92a` + import) | **662 / 662** (69 skripti, 10938 provjera) | ciljani 21 / 22 (pao novi `field_pip_holds_loot` — Pipov poklon, isti obrazac kao #145 → `10fb9bf`, poslije OK); `field_pip_life` 4 / 4 na integraciji (N-11) |
| talas 0 bez redova 2 i 3: pun krug (`95330e1`) | — | **169 / 169** (`-CleanSave -Workers 1`, smoke po smoke kroz watchdog) |
| talas 0 do reda 3 (`bdec5b9` + import) | 689 / 689 (73 skripte, 11138 provjera) | **171 / 173** (`-CleanSave -Workers 1`, smoke po smoke kroz watchdog). Pala 2, oba testovi → `27d202b`, ponovo 2 / 2 OK: `arena_pour_light` je tražio crtež sjemenke na staroj putanji (C7 ga stavlja pod `Tilt`), `run_basket_back` je prolazio ali ispisivao `ime: OK` (#237). |
| talas 0 cijeli (`6b9a851`: + motivi #16, G4 korak + import) | **695 / 695** (74 skripte, 11213 provjera) | djelimično: 68 OK (46 redom, pa 22 od smokeova koje dira #16), 1 pad pri izlasku (`home_back_button` ispiše OK, pa Godot padne pri gašenju, 0xC0000005). Krug je zaustavljen kad je stigao U5: watchdog je bio ok ~27 % vremena (talas 1 drži 3–6 Godota). Ostatak ide na vrhu talasa 1 (red ispod); kod igre se od `6b9a851` do `3751573` ne mijenja (samo dev alati, test i nekorišteni aseti U5), pa ovih 68 važi i tamo |
| talas 1: U5 (`3751573` + import; uz docs grane iz § 1c) | **703 / 703** (75 skripti, 11246 provjera) | **28 / 28** (odluka koordinatora (b), 2026-12-29): 22 preostala koja dira #16, 4 koja dira U5 (`redesign_common_art` nov, `svg_source`, `low_ram_atlas`, `hub_chrome_icons`) i ostali mješoviti Shop / hub (`hub_chrome`, `hub_coin_count`). Sa 22 iz kruga na `6b9a851` **svih 45 smokeova koje dira #16 je OK**; ukupno 97 različitih smokeova OK na ovom kodu. `home_back_button`: jednom pad pri izlasku poslije ispisanog OK (0xC0000005), pa **3 / 3 OK** — ne ponavlja se (fajl ionako mijenja popravka Q-02). GUT na `498a5d5` nije puštan posebno: od `498a5d5` do `3751573` u `game/` su samo dodani fajlovi (aseti U5, alat, test, smoke), pa 703 / 703 sadrži nepromijenjenih 695 testova sa `498a5d5` |
| kapija + FPS 6–7 (`767a712` + import) | **709 / 709** (75 skripti, 11277 provjera) | **43 / 43** (`-CleanSave -Workers 1`, watchdog): smokeovi koje diraju kapija i FPS 6–7 (analitika, Home, sezone, polje, Pip, Boosts, `upgrade_sheet_v2`, `fixes_1016`) + mješoviti Shop / hub |
| talas 1 cijeli (`2bd8bff` + import) | **744 / 744** | kontrolna tačka (pun krug u tihom prozoru) prekinuta: laptop je zaspao u 07:40 poslije 83 / 83 OK, a poslije pauze vlasnika koordinator ju je preskočio (pun krug kad se spoji talas 2) |
| popravke reviewa (`461e9bf` + import) | **785 / 785** (`save_guard` pušta scratch APPDATA) | **24 / 24**: 11 iz `review-popravke.md` + Shop / hub; `release-gate-test` 67 / 67, `godot-gate-test` 15 / 15, `godot-lib-test` 4 / 4 |
| QA popravke + #240 (`cb5dda9` + import) | **794 / 794** (83 skripte); A/B #240: bez `leave()` 793 / 794 (pada tačno novi test, obje provjere), s popravkom 794 / 794 | uz FPS 8 (red ispod) |
| **FPS krug 8** (`d023ceb` + import) | **798 / 798** (84 skripte, 11809 provjera); proba hladnog starta (`cold_start_probe`, `MM_BOOT_PREFETCH=1`, pravi prozor van ekrana, čist save): cijeli tok, 18 koraka, bez grešaka, exit 0 | **43 / 43** (`-CleanSave -Workers 1`): Back, Ormar, Settings, podsjetnici, run, Arena, Home, sezone, hub; `season_sync` je u krugu pao zbog #241 (tuđi krug u istom folderu), sam 3 / 3 OK |
| #240 jednom (`32884c0`) | **799 / 799**; A/B: bez čuvara `_left` 797 / 799 (padaju `test_back_nav_quit_schedules_once` i `test_one_exit_schedules_once`) | — |
| #242 (`b9cfbbc` + import) | **802 / 802** (85 skripti, 11822 provjere); A/B: stari `shop_sheet.gd` + `back_nav.gd` 799 / 802 (padaju tačno 3 nova testa) | **6 / 6** (`-CleanSave -Workers 1`): `back_button` (novi korak 3b; A/B: stari kod pada na 3b), `shop_shell`, `daily_goals`, `journal_detail`, `run_pause_sound`, `run_head_contact` |
| **U4-a Journal** (`137bc20` + import) | **802 / 802** (85 skripti, 11822 provjere); proba hladnog starta (`MM_BOOT_PREFETCH=1`, prozor van ekrana, čist save): cijeli tok do `end`, exit 0, bez grešaka; `perf_suite_bench` `MM_ONLY=journal` (headless) radi na novom Journalu | **34 / 34** (`-CleanSave -Workers 1`): Journal (`collection_journal`, `journal_book`, `journal_claim`, `journal_detail`, `journal_new_snapshot`, `journal_run_seed`, `touch_scroll_journal`), hub (`meta_hub`, `meta_hub_flow`, `hub_chrome`, `hub_chrome_icons`, `hub_coin_count`, `hub_prewarm`, `swipe_snap`, `home_tab_news`, `arena_tab_news`, `arena_auto_merge_hub`, `back_button`), motif / rarity (`premium_motif`, `rarity_colors_home`, `rarity_colors_camp`, `rarity_marks`), `weekly_seed` i ostali koji otvaraju Journal (`camp_sell_sections`, `ember_fen`, `fix_tel5`, `guide`, `level_path_swipe`, `low_ram_atlas`, `plant_frame_fit`, `reduce_motion`, `text_clip_audit`, `touch_rail`, `touch_scroll`). Krug paketa iz 02:20 (sudar #241) nije uzet u obzir |
| **U3a Boosters + Support** (`84df84b` + import) | **822 / 822** (88 skripti) | **24 / 24** (`-CleanSave -Workers 1`): Shop (`shop`, `shop_open`, `shop_nav`, `shop_shell`, `shop_looks_v2`, `shop_cosmetic_buy`, `shop_booster_guard`, `shop_booster_sheet`, `shop_support`, `shop_support_free_coins`), `coin_offers`, `iap_off`, `season_iap`, `boost_price`, `boost_missing_to_camp`, hub (6), `back_button`, `touch_scroll`, `touch_scroll_boosters` |
| **U3b Boosts + #243 / #244** (`2b95383` + import) | **830 / 830** (89 skripti, 12040 provjera) | **44 / 44** (`-CleanSave -Workers 1`): sve iz reda iznad + `boost_*` (`boost_same_level`, `boost_track_sheet`, `_arena`, `_run`), `upgrade_sheet_v2`, `upgrades_per_season`, `camp_boost_reserve`, `loot_boost_twin`, `home_back_button`, `touch_scroll_boosts`, `touch_scroll_journal`, novi `shop_boost_tracks`, i smokeovi koji otvaraju Boosts sheet (`camp_donate`, `camp_layout`, `fixes_1016`, `home_field_overlay`, `rarity_marks`, `season_meadow`, `text_clip_audit`, `reduce_motion`). A/B #243 / #244: bez popravki `back_button` i `shop_boost_tracks` padaju (Boosts sheet zatvoren s pregledom; 3 traka bez kartice), s njima OK |
| **U4-b Journal + #245** (`226b602` / `104b580` + import) | **833 / 833** (90 skripti, 0 preskočenih — provjera iz #413); import je završio pa pao na izlazu iz editora (0xC0000005), posao urađen | **50 / 51**: Journal (uklj. novi `journal_collect`), hub, Shop, `arena_auto_merge*` (detalj cvijeta), motif / rarity, `weekly_seed` …; jedini pad `low_ram_atlas` = #245 (A/B: bez popravke pada na oba Home koraka, s njom OK; Support smokeovi 7 / 7, GUT 833 / 833) |
| **U1 Seasons** (`8037bd2` + import) | **840 / 840 (91 skripta, 0 preskočenih)** | **85 / 85**: Seasons (`season_sheet`, `season_shop_list`, `touch_scroll_seasons`, `shop_open` s Ember provjerom), sve što otvara polje sezone (U1 mijenja `season_field`, `season_stage`, `season_backdrop`), Shop, `low_ram_atlas` |
| **Prilagodljiva težina** (`2be1d5d` + obavezan import, #413) | **842 / 842 (91 skripta, 0 preskočenih, 12465 provjera)** | **29 / 29**: `level_assist` (stepenice), `levels25`, `levels_endless`, `economy_balance`, `tutorial_flow`, `endless_*`, svi `run_*` (uvod levela s pilulom vjetra), `level_path*`, `season_run`, `field_run_gate`, `loot_ad_retry`, `reduce_motion`, `meta_hub_flow`, `text_clip_audit`; Python `test_b24_level_calib` + `test_retention_forecast` 49 / 49 |
| **Back na pop-upu sezone** (`f9f42cd`) | — | A/B `back_button` (bez #242 korak 3c pada; s njim `back_button`, `season_sheet`, `season_shop_list` 3 / 3) |
| **U4-c Journal + #246** (`def4fc8` / `92d03af` + import) | **846 / 846** (92 skripte, 0 preskočenih; novi `test_flower_assets_cache`) | **43 / 44**: Journal, Boosts (`arena_auto_merge*`, `boost_*`, `shop_boost_tracks`, `touch_scroll_*`), `season_sheet`, hub, Shop, `low_ram_atlas`; jedini pad `journal_book` = #246 (sam ponovo OK; sonda + A/B; s rokom 20 s Journal smokeovi 3 / 3, priprema 9,1 s) |
| **U5 N-43** (`7b31a40` + import) | **849 / 849** (92 skripte, 0 preskočenih) | **5 / 5** (`redesign_common_art`, `run_redesign`, `arena_redesign`, `shop_open`, `hub_chrome`); `godot-lib-test.ps1` 7 / 7 |
| **Review docs + b25 spec** (`b073532`, `f9635c4`) | — (bez koda igre) | Python 49 / 49, `b25_formations_check` OK sa spojenim `levels.json` |
| **Journal review popravke** (`46e598e` + import) | **852 / 852** (93 skripte, 0 preskočenih; novi `test_journal_page_orphans`) | **35 / 35**: novi `journal_visit` (N-55 / N-56 / N-57), svi Journal smokeovi, `back_button`, `daily_goals`, Settings (`settings_screen`, `settings_cover`), hub, `swipe_snap`, `low_ram_atlas`, `season_sheet`; priprema Journala u `journal_book` 6,7 s |
| **U3b review** (`142bb5b` + import) | **852 / 852** (93 skripte, 0 preskočenih) | **26 / 26**: svi `boost_*` (novi `boost_fast_tap`), `arena_auto_merge*`, `shop_boost_tracks`, `shop_booster_*`, `touch_scroll_boost*`, `upgrade_sheet_v2`, `back_button`, Shop, hub |
| **U1 review** (`bd2049a` + import) | **854 / 854** (93 skripte, 0 preskočenih) | **37 / 39**: sve sezone (novi `season_sheet_review`, `touch_scroll_seasons`), polja, Shop, hub; `field_ready_cue` je jednom pao **na izlazu** iz Godota poslije „OK“ (0xC0000005), pa 4 / 4 OK; `hub_prewarm` pada 3 / 3 — rok testa (vidi red `u0b-fixes`), ne igra |
| **U3a review** (`2d757fa` + import) | **858 / 858** (94 skripte, 0 preskočenih; novi `test_free_coins_owner`) | **18 / 19**: Support / Free coins / `iap_off` / Shop / `season_iap` / `low_ram_atlas`; `shop_booster_sheet` pada na mjerenju (komad „section:arena“ 16–21 ms, granica smokea 8 ms) samo kad je laptop pun (CPU 99 %, tri agentska Godota) — mirno 3,8–3,9 ms, ponovo 2 / 3 OK; grana taj komad ne dira, granica ostaje |
| **U0b popravke** (`ff0b5d7` + import) | **862 / 862** (95 skripti, 0 preskočenih) | **20 / 20**: novi `hub_coin_hold`, `hub_prewarm` (rok 12 s), `touch_rail`, hub, `swipe_snap`, `back_button`, `journal_visit` / `collect` / `claim`, Shop, Settings, `touch_scroll*`, `level_path_swipe` |

## 6. Otvoreno

- **#304** (GUT IAP testovi ostave tokene u saveu) — popravljeno u popravkama reviewa (`401cccd`); ovdje se nije vidjelo jer svaki GUT ide s `-Clean` scratch savea.
- **#240, provjera na telefonu:** dva Backa na Homeu ugase igru; sutradan treba stići Pipov podsjetnik (uz uključene podsjetnike i dozvolu).
- **#242, za talas 2:** svaki novi sheet ili prozor koji se zatvara na Back javlja `SceneRouter.note_back_handled()` i ima grupu koju `BackNav.page_idle()` gleda (`ShopSheet` to sada ima). Boosts sheet na Homeu (U3b) mora se zatvoriti i u `main_menu.on_meta_page_left()` (Q-04), kao Ormar. Na telefonu: Shop → otvori sheet → Back zatvori samo sheet.
- **Poslije U4-a (za UZ, iz izvještaja paketa):** `premium_motif_capture.gd` i `ui_redesign_capture.gd` (dio Journal) pucaju na novom Journalu (stari kostur liste); `weekly_seed_capture.gd` radi samo kad je kartica na ulaznoj stranici. Zvukovi `journal_page`, `journal_season`, `collect_all` imaju `"pending": "ui-redesign"`. Na telefonu: swipe na Journal odmah poslije pokretanja (hladna priprema ~6,7 s u pozadini). U4-b stiže na istu granu.
- **Poslije U3a / U3b:** ugovor kartica radi (Shop › Boosters crta 4 U3b kartice traka kroz `make_shop_card`, `shop_boost_tracks_smoke`). Rezerva u U3b smokeovima (prave svoju karticu kad je nema na stranici) i dalje postoji — s #244 se više ne koristi, ali ne pada sama; UZ može je pretvoriti u grešku. Free coins red ide u Support tek kad ga U2 izbaci iz Looksa (U3a). Na telefonu: Home → Boosts → tap na karticu → Back zatvori samo pregled.
- **`fixes_1016_smoke` zavisi od savea** (javila FPS sesija, 2026-12-29): pada na kopiji vlasnikovog savea (i na kodu prije FPS izmjene 24), s `-CleanSave` prolazi — isti obrazac kao #91. Nije blokada: `smoke-all -CleanSave` ga vodi kao OK; popravka je da smoke sam postavi stanje koje traži.
- **Van talasa 0 (nije spojeno):** `claude/b23-test-hardening` WIP `ba86eb2` — preskočen (§ 1b red 1: 8 sukoba, 32 nikad pokrenuta smokea). Prijedlog: grana se u svojoj sesiji prebaci na vrh integracije, razriješi 8 sukoba i pusti svoja 43 smokea (normalno i `-FrameDelayMs 80`, A/B), pa preda testiran vrh; vrh Boostersa `f8b9476` (krug 7) je lokalan, nije pushan.
- **Odluke vlasnika (2026-12-28) za redizajn:** budžet paketa za art do +25 MB AAB-a; bez događaja `look_view`; Boosters sheet dobija Magnet, Twin i Loot (U3).
- **N1–N3 iz pregleda builda 24 nisu rađene** (napomene, ne greške): CSV zaglavlje telemetrije u starom fajlu (samo debug), komentar „nikad ID“ uz `look_buy`, `flower_notes.json` u testovima iz paketa; version code je još 22 (podiže se pri pravljenju builda, ne ovdje).
- **N-11** (`field_pip_life_smoke` pada i na bazi): uzrok je Pipov dnevni poklon koji smoke nije gasio — padao je u dane kad u kopiranom saveu vlasnika poklon nije bio uzet (#145). Ispravljeno u FPS grani (`ae40b64`, spojeno); na integraciji 4 / 4. Na bazi `a483b75` nije ponovo pokretan — tamo je smoke stara verzija bez te ispravke.
- **Ormar ima isti obrazac kao #13** (katalog #86): sheet može kliziti preko trake. Nije mijenjano — nije bilo u pregledu.
- **Redizajn** Shopa i Journala dolazi na ovu granu iz drugih sesija (§ 2, napomena).
- Prije uploada: verzija, `release-check.ps1` → `RELEASE OK`, red u [[06-production/play-uploads|play-uploads]].

## Povezano

- [[06-production/_index|Produkcija]] · [[06-production/CHECKPOINT|CHECKPOINT]] · [[06-production/stanje-sesija|stanje-sesija]]
- [[06-production/build-24/integracija|Build 24 integracija]] (osnova ove grane)
- [[05-technical/godot/greske-katalog|greske-katalog]] #230–#239
