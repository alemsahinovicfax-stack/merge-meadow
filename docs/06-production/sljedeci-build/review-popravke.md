---
type: produkcija
status: aktivan
milestone: M8
tags: [sljedeci-build, pregled-koda, popravke, testovi]
povezano:
  - review-bug-security
  - integracija
  - greske-katalog
  - CHECKPOINT
ai_sažetak: "Faza 2 bug i security reviewa (2026-12-29): popravljeni nalazi N-12 do N-22 (osim N-17, koji ide paketu U4) i iz faze 1c N-23, N-24, N-27 i N-28 (N-25 i N-26 zapisani za druge), svaki sa testom koji bez popravke pada; grana claude/review-fixes-c6927f od integracije 6b9a851, lokalna, nije pushana."
---

# Sljedeći build — popravke nalaza iz reviewa (faza 2)

> **2026-12-29.** Grana `claude/review-fixes-c6927f` (worktree `.claude/worktrees/review-fixes-c6927f`), napravljena od vrha integracije `6b9a851`. **Lokalna, nije pushana, master nije diran.** Nalazi su u [[06-production/sljedeci-build/review-bug-security|review-bug-security]] § 2b. Ono što je tamo u § 4b („u redu") nije dirano.
>
> **Dopuna istog dana (faza 1c, § 2c, commit reviewa `1691364`):** N-23, N-24, N-27 i N-28 su popravljeni na istoj grani; N-25 i N-26 su samo zapisani za druge (§ 3).
>
> Za svaki nalaz: prvo test koji pada bez popravke, pa popravka, pa test prolazi. A/B znači: stara verzija koda (ili provjere) → test pada; popravka nazad → test prolazi. Godot je uvijek pokretan headless (`--audio-driver Dummy`), sa scratch APPDATA i čistim saveom, jedan proces i samo kad je watchdog dao `ok_godot: true`. Pravi save vlasnika nije diran.

## Ukratko

- **Popravljeno:** N-12, N-13, N-14 i N-21 (zajedno), N-16, N-18, N-19, N-20, N-22. **N-15** je već bio popravljen u integraciji (`27d202b`), ovdje je samo provjeren A/B probom.
- **N-17** nije diran (`collection_journal_row.gd` mijenja paket U4); napomena za U4 je u § 3.
- Fajlovi paketa U0a, U0b i U5 nisu dirani. Jedan zadatak ide paketu U0a (§ 3).
- **Dopuna (faza 1c):** popravljeni **N-24** (sjeme runa preživi gašenje igre na ekranu plijena), **N-23** (jedan dan igre za sve dnevne nagrade), **N-27** (kupovina Looksa za coine odbija Sir Pipa za 0 C) i **N-28** (Second wind uključen). **N-25** i **N-26** su zapisani za druge (§ 3).
- **Dopuna (#304, test i sigurnost savea):** IAP testovi više ne ostavljaju tokene u saveu, a GUT ne može pisati pravi save (hook, baza testova, `gut-run.ps1` sa svojim scratch APPDATA). Dva kruga zaredom na istom APPDATA: 736/736 i 736/736.
- Katalog grešaka: **#304** i **#400–#410**.
- **GUT:** 716/716 na `d2aa691` (prije ove grane 695 testova; dodano 21). Poslije dopune **731/731** na `7be7e33` (dodano još 15).
- **smoke-all -CleanSave -Workers 1:** 174/174 OK (56,6 min, `d2aa691`).

## 1. Tabela: nalaz → commit → test → A/B

| N-ID | Commit | Test | A/B dokaz |
|---|---|---|---|
| **N-12** Brisk ispuni cilj „Endless 2 min" | `7defe27` | GUT `test_endless_brisk`: 3 nova testa (dnevni cilj po odigranom vremenu, jednokratni ciljevi po odigranom vremenu, stari rekord i dalje plaća) | bez popravke 695/698, padaju sva 3 nova; s popravkom 698/698 |
| **N-13** reklama koja se učitava iskoči na drugom ekranu | `0b311f3` | GUT `test_ad_placements` (4 nova: Double na Loot ekranu, ×2 sanduka kad stranica ode, ×2 se plati čim se reklama zatvori, Free coins kad vlasnik ode) i `test_ad_manager` (2 nova: reklama na ekranu se ne prekida, stub reklama se otkaže). Lažni backend s odgođenim učitavanjem, bez pravih reklama | bez popravke 698/704, padaju svih 6 novih (kasna reklama `shows=1`, AdManager ostane busy, ×2 se ne upiše prije holda); s popravkom 704/704 |
| **N-14 + N-21** mod za ljevake: traka preko ukrasa staze, poruka plijena preko cvijeta cilja | `155c43b` | `left_handed_smoke` (3 omjera: poruka i ukras ne smiju sjeći traku, ukras je na ekranu); GUT `test_trail_decor_spawn` (2 nova), `test_left_handed` (poruka ne siječe traku) | `left_handed_smoke` bez popravke: exit 1, tačno 6 padova (3 omjera × poruka i ukras, samo mod za ljevake); s popravkom OK. GUT s popravkom 706/706. Slike prije i poslije: § 2 |
| **N-15** `arena_pour_light_smoke` traži `Art` umjesto `Tilt/Art` | `27d202b` (integracija, ne ova grana) | `arena_pour_light_smoke` | stara provjera (`27d202b^`, privremeni fajl, obrisan): pada („a landed chip must show its art at rest"); sadašnja: OK |
| **N-16** vraćen datum ponovo daje dnevne limite | `f3cae02` | GUT `test_clock_moved_back`, 7 testova: Free coins, dnevni ciljevi, Pipov poklon G4, sanduk i niz G2, Arena combo coini i dnevni badge, sjeme s mjesta na polju, pokvaren datum u saveu nikad ne zaključa | bez popravke pada 6 od 7 (zaštitni test „pokvaren datum" prolazi i prije, kako treba); s popravkom 716/716 |
| **N-17** bedž „This week" preko zaglavlja | — | — | nije dirano, ide paketu U4 (§ 3) |
| **N-18** poslije Ormara Pip „drži" praznih šapa | `67d666b` | `field_pip_holds_loot_smoke` korak 3b: poslije apply klipa se stanje polja i šape slažu, a ostatak nalaza Pip opet drži | bez popravke: FAIL („apply: field state 7 but paws hold ''"); s popravkom OK |
| **N-19** ukras staze u pregledu ne poštuje `LowRamMode` | `6516fdd` | `low_ram_atlas_smoke` 1c (Home, kartica u vidljivom dijelu Looksa: ukras nije učitan) i 3b (Shop: ukras se učita) | bez popravke: FAIL na 1c („the trail decor preview loaded its art while the Shop is two pages away"); s popravkom OK |
| **N-20** podsjetnik se ne zakaže kad je plugin već ugašen | `c40e423` | GUT `test_reminders`, 3 nova testa: Back koji gasi igru zakaže prije gašenja plugina (lažni plugin se oslobodi prije izlaska iz stabla), Back u igri bez quit ne zakazuje, jedan izlaz zakazuje jednom | bez popravke padaju 2 od 3 (treći je zaštita i prolazi i prije); s popravkom 716/716 |
| **N-22** dvije provjere ne mogu pasti | `d2aa691` | `journal_detail_smoke` 7b-2 (kristal ★3 koji čeka claim pod zalijepljenim zaglavljem) i #11b (keš T2 obrisan prije huba) | sa skinutim popravkama oblaka (`StickyBg` na `MOUSE_FILTER_IGNORE`, bez `FlowerAssets.prefetch`): obje provjere padaju („wallet 220 -> 340", „should prefetch its T2 art"); s popravkama OK |

GUT A/B za N-16 i N-20 je pušten zajedno: bez obje popravke 708/716, padaju tačno 8 novih testova (6 + 2).

### Dopuna: faza 1c (N-23 do N-28)

| N-ID | Commit | Test | A/B dokaz |
|---|---|---|---|
| **N-24** sjeme runa nestane kad se igra ugasi na ekranu plijena (važno, od F3) | `479ac74` | GUT `test_run_loot_survives_kill` (5): sjeme s ekrana plijena, ×2 poslije reklame, gašenje usred nastavka poslije Revivea (coini i sjeme s pada se vrate), Camp pa gašenje ne plati dvaput, kraj nastavljenog runa poravna povrat. „Ponovo pokrenuta igra" je nova instanca `game_state.gd` koja čita save s diska. Smoke `loot_kill_resume_smoke`: pravi ekran plijena, Double i Revive kroz dugmad (stub reklama) | bez popravke (`ecd2350`): GUT pada 4 od 5 (peti, Camp pa gašenje, čuva od dvostruke isplate i prolazi i prije); smoke FAIL na A („bag 0, want 4"), B („bag 4, want 10") i C („wallet 528, want 538", „bag 10, want 12"). S popravkom 5/5 i smoke OK (A +4, B +3 ×2, C +10 C nazad i +2 sjemena) |
| **N-23** dnevne nagrade bez zaštite od pomjeranja sata | `55c5657` | GUT `test_game_day` (7, lažni sat `debug_today`): 10 promjena datuma = 1 sanduk, 1 Pipov poklon, isti ciljevi, strop Arene; sedmica unazad i nazad = 1 bloom; let na zapad (poklon nije izgubljen, ali je poklon najvećeg dana); najveći dan preživi restart i stari save | kod prije N-16 (`155c43b`) + lažni sat: pada **svih 7** (10 dodatnih sanduka i 10 Pipovih poklona na 10 promjena datuma, novi ciljevi, strop Arene +5 po promjeni, bloom +600 C). Kod s N-16 (`ecd2350`) + lažni sat: padaju **3** (bloom +600 C, let na zapad, restart i stari save). S popravkom 7/7 |
| **N-25** „Cosmetic only — no extra loot" na temama | — | — | samo zapisano: tekst prepravlja paket U1 (§ 3) |
| **N-26** Starter Pack s odbrojavanjem 7 dana | — | — | samo zapisano: uspavano dok su kupovine isključene (§ 3) |
| **N-27** `buy_with_coins` daje Sir Pipa za 0 C (uspavano) | `5009a2e` | GUT `test_coin_offers` (+2): Sir Pip kroz Looks se odbija i novčanik ostaje isti (i kroz `GameState.buy_cosmetic_with_coins`); kupljen kroz IAPManager se samo obuče; stvar iz Shopa se i dalje kupuje | bez popravke: „Purchased Sir Pip!" za 0 C, test pada; s popravkom 2/2 |
| **N-28** zid na L20 / L25 (pomoći isključene) | `7be7e33` | GUT `test_level_difficulty`: `test_switches_in_the_data` (kriva isključena, Second wind uključen) i `test_shipped_second_wind_is_free_and_needs_no_ad`. Smoke `level_assist_smoke` (prava run scena: kako ide u igru ×0,9 i pilula Second wind, pa isključeno, pa oboje). Python `test_b24_level_calib.py` | bez prekidača (`ecd2350`): padaju oba GUT testa (cut 0,0 umjesto 0,1), smoke FAIL („shipped: obstacle scale 1.0000, want 0.9000"), Python test pada. S prekidačem sve OK (Python 6/6) |

Cijeli GUT na kodu `ecd2350` (+ lažni sat, bez popravki dopune): **721/731**, padaju tačno 10 novih testova (N-24: 4, N-23: 3, N-27: 1, N-28: 2). Na kodu prije N-16: 714/731 (6 testova N-16, 7 N-23, 4 N-24).

### Dopuna: #304 (test, sigurnost savea; prijavio U0a)

| Nalaz | Commit | Test | A/B dokaz |
|---|---|---|---|
| **#304** GUT IAP testovi ostave `tok-lb` / `tok-burst` u saveu; drugi krug na istom APPDATA pada | `b2ce143` | Dva puna kruga zaredom kroz `gut-run.ps1` na istom scratch APPDATA. GUT `test_save_guard` (5): pravi folder / scratch / sličan naziv / Linux / nepoznato; ovaj krug je na scratchu; baza ne preskače bez razloga. Uživo: lažni `USERPROFILE` čini da scratch folder izgleda kao pravi | stari kod: 731/731, pa **729/731** (padaju tačno ta dva testa), u saveu ostaju oba tokena; u folderu koji izgleda kao pravi pusti svih 21 IAP test i piše u njega (nastaje `.bak`). S popravkom: **736/736 i 736/736**, tokena nema; na saveu koji već nosi oba tokena IAP 21/21; u „pravom” folderu hook prekine krug (`gut-run` exit 3), bez hooka baza preskoči 3 skripte, save ostaje bajt za bajt isti |

## 2. Šta je urađeno, po nalazu

### N-12 · Brisk i ciljevi Endlessa

- `finish_run` jednom računa „odigrano” (`elapsed - run_start_clock()`) i daje ga polju, dnevnim ciljevima i ciljevima Endlessa.
- Najduže odigrano po sezoni je novi ključ savea `season_endless_played`. Sezona bez tog reda uzima stari rekord: prije Briska je sat bio isto što i odigrano.
- Odluka koordinatora je ispoštovana: jednokratni cilj 5:00 (400 coina) Brisk igrač dobija tek poslije 5:00 stvarne igre.
- **Napomena:** u Brisku poruka „Goal 5:00!" dolazi kad HUD sat pokazuje **7:00**, jer sat kreće od 2:00. Ako to treba drugačije u UI-ju (npr. sat od 0:00 ili tekst „5 min played"), to je odluka dizajna.
- Katalog #400.

### N-13 · Reklama koja se učitava

- **Izabrana varijanta: reklama se ne prikazuje kad je ekran otišao** (otkazuje se). Varijanta „prikaži je pa plati iz autoloada” je odbijena iz tri razloga:
  1. nagrada zavisi od stanja ekrana koji je otišao (plijen runa, sanduk na stranici);
  2. reklama u trenutku koji igrač nije izabrao krši Pillar 2;
  3. krši i AdMob pravilo za rewarded (korisnik bira da gleda).
- `AdManager.request_rewarded(placement, requester)` pamti vlasnika (WeakRef) i otkaže učitavanje kad vlasnik izađe iz stabla. Kad reklama stigne, ne prikazuje se ako je vlasnik otišao ili je zaustavljen.
- `SceneRouter.change_to` otkaže svako učitavanje.
- Reklama koja je već na ekranu se nikad ne prekida.
- ×2 na sanduku se upisuje čim se reklama zatvori, a animacija ide poslije.
- Otkazivanje nije `ad_fail` u analitici.
- Pravila AdMoba su ispoštovana: nijedna prava reklama nije pokrenuta. Testovi koriste samo lažni backend.
- Katalog #401.

### N-14 i N-21 · Mod za ljevake

- Ukras staze (u runu i u pregledu Shop / Ormar) u modu za ljevake stoji uz lijevi rub (`RunTrailDecor.center_x`). Crtež se ne zrcali, mijenja se samo mjesto.
- Desni rub poruke plijena je desni rub staza (x 910, `UiRun.feed_rect`), ispod Coin čipa.
- Katalog #402.
- Slike, prije i poslije (360×640, oba moda):
  - run: `review-popravke-slike/prije_n14_n21_run_desno.png`, `…_run_lijevo.png`, `poslije_n14_n21_run_desno.png`, `poslije_n14_n21_run_lijevo.png`;
  - pregled u Shopu: `prije_n14_pregled_desno.png`, `prije_n14_pregled_lijevo.png`, `poslije_n14_pregled_desno.png`, `poslije_n14_pregled_lijevo.png`.
- Na slikama „prije” u modu za ljevake ukras stoji pod trakom, a „+2 Clover" preko vrha trake. Na slikama „poslije” je ukras lijevo, poruka se završava na x 910, a traka je slobodna. Desni mod je isti prije i poslije.

### N-15 · `arena_pour_light_smoke`

- Popravljeno je ranije, u integraciji (`27d202b`): provjera čita `Tilt/Art` i poredi s položajem mirovanja `-size / 2`.
- Ovdje je samo urađen A/B (§ 1).

### N-16 · Vraćanje datuma

- Novo zajedničko pravilo `ActivityLog.is_new_day(last, today)`: novi dan je samo dan **poslije** zadnjeg. Prazan ili pokvaren datum u saveu ostaje na starom pravilu, pa nikad ne zaključa poklon.
- Pravilo vrijedi za:
  - Free coins (J2);
  - dnevne ciljeve (bez novog izvlačenja i bez isplate);
  - Pipov poklon (G4);
  - dnevni sanduk i niz (G2: ni sanduk, ni korak niza);
  - Arena combo coine (dnevni strop);
  - Arena dnevni zadatak i badge (niz se ne povećava dva puta);
  - sjeme s mjesta na polju.
- G3 (povratak) je ovo pravilo imao i ranije.
- **Posljedica koju treba znati:**
  - Igrač koji putuje na zapad preko granice datuma (datum ide dan unazad) čeka da kalendar opet pređe zadnji dan. Tako je i kod G3.
  - Ako je sat telefona ikad bio postavljen u budućnost pa vraćen, dnevne stvari čekaju taj datum.
  - Pravi Android uzima vrijeme s mreže, pa je to rijetko. Sigurnija varijanta je izabrana namjerno: nema farmanja.
- Katalog #403.

### N-18 · Pip poslije Ormara

- Pip poslije apply klipa vrati sjeme u šape i drži nalaz do kraja (nalaz ostaje igraču). Druga ponuđena varijanta (`_end_find`) bi nalaz bacila bez oblačića.
- Ako se klip ne pusti, sjeme se vraća odmah.
- Tap, kraj držanja ili zatvoreno polje i dalje završavaju držanje kao prije.
- Katalog #404.

### N-19 · Ukras staze i `LowRamMode`

- `ItemPreview._until_may_request()` čeka isto pravilo kao atlas skina: blizu skrola, a uz `LowRamMode` i na trenutnoj ili susjednoj stranici huba.
- Katalog #405.

### N-20 · Podsjetnik na Back

- `Reminders` zakazuje na `NOTIFICATION_WM_GO_BACK_REQUEST` kad je `quit_on_go_back` uključen, dok je plugin `MeadowNotify` još živ.
- `_exit_tree` ostaje rezerva.
- Zastavica `_left` sprječava da Back, pauza i gašenje zakažu isti plan tri puta. `back()` (povratak u igru) je briše.
- Plugin ionako radi `enqueueUniqueWork(REPLACE)`, pa dupli plan ne bi dao duple notifikacije, ali bi trošio vrijeme pri gašenju.
- Katalog #406.

### N-22 · Provjere koje ne mogu pasti

- 7b-2: ispod zalijepljenog zaglavlja je kristal ★3 koji čeka claim. Tap na zaglavlje ne smije promijeniti novčanik, a claim mora i dalje čekati. Poslije koraka se stanje claima vraća.
- #11b: T2 provjeravanog cvijeta se briše iz statičnog keša `FlowerAssets` prije huba.
- Katalog #407.

### N-24 · Sjeme runa i gašenje igre

- **Prije:** `finish_run` je coine runa upisao u novčanik i snimio, a sjeme je čekalo u memoriji (`last_seed_bag`) dok igrač ne tapne Camp ili Retry. Isto su čekali i udvostručeno sjeme i coini koje Revive skine.
- **Sad:** save nosi dva nova ključa:
  - `pending_loot`: sjeme runa koje još nije u korpi. Snima ga `finish_run`, a ×2 ga snimi odmah poslije reklame;
  - `pending_revive_coins`: koliko je Revive skinuo, dok nastavljeni run ne plati.
- **Na startu** `recover_pending_loot()` stavi sjeme u korpu, vrati coine Revivea i snimi prazno stanje. Igrač ima isto što bi imao da je tapnuo Camp.
- **Dvostruka isplata:** polaganje u korpu (Camp, Retry, start) briše `pending_loot`, pa sljedeći Camp ili restart nema šta platiti. Kraj nastavljenog runa briše povrat Revivea, jer taj run plati sve.
- Pip na Home polju poslije takvog starta drži najbolji nalaz (kao poslije Campa).
- Izabrana je varijanta „snimi plijen koji čeka” umjesto „odmah u korpu”. Ekran plijena, ×2 i Revive ostaju isti; ne mijenja se ni redoslijed polaganja ni Pipov nalaz.
- Katalog #408.

### N-23 · Jedan dan igre

- **Šta je N-16 već zatvorio:** sanduk, Pipov poklon, ciljeve, Free coins, strop Arene i sjeme berbe. Svaki od njih poredi „samo naprijed” sa svojim zadnjim danom. A/B to potvrđuje: na kodu s N-16 ta četiri testa prolaze i bez N-23.
- **Šta je ostalo otvoreno:**
  - weekly bloom je poredio samo „ista sedmica”, pa je sedmica unazad i nazad davala 150 C svaki put;
  - svaki sistem je imao svoj „danas”.
- **Sad:** jedno pravilo `GameState.game_day()` = najveći lokalni dan koji je igra vidjela (`max_seen_day`, u saveu). Stari save ga izvede iz najkasnijeg dana dnevnih nagrada.
  - Kroz njega idu sanduk, Pipov poklon i G3, dnevni ciljevi, Arena (strop, zadatak, badge), Free coins, sjeme berbe i sedmica sjemenke.
  - Analitika i ActivityLog i dalje broje stvarni datum.
- **Vremenske zone:** kad se dan vrati, nagrada najvećeg dana koja još nije uzeta i dalje stoji, a ostale čekaju da kalendar pređe taj dan. Ništa se ne gubi.
  - Primjer: let na zapad poslije sanduka. Pipov poklon se može uzeti odmah. Kad kalendar opet stigne do istog dana, drugog nema.
- **Skok unaprijed** radi kao i prije, jer se bez servera ne razlikuje od pravog vremena. Poslije njega dnevne nagrade čekaju pravi datum.
- Test sat: `GameState.debug_today` (samo testovi, kao `WeeklySeedDomain.debug_date`).
- Katalog #409.

### N-27 · Sir Pip i kupovina za coine

- `Cosmetics.buy_with_coins` odbije stvar koja nije iz Shopa (`source != shop`) ili nema cijenu (`coin_cost <= 0`): „Not for sale here.” Već kupljena stvar se i dalje samo obuče.
- Sir Pip se i dalje kupuje kroz IAPManager (3000 C), kao do sada. Taj put nije mijenjan.
- Katalog #410.

### N-28 · Second wind uključen

- `levels.json` → `"assist"`: `second_wind: true`. `gentle_curve` ostaje `false`, a ostale pomoći za levele isključene.
- Odluka je koordinatorova, po vlasnikovoj dozvoli, i upisana je u `tezina-levela.md` (odluka 5) i `scope-i-granice.md`. Kako memorija projekta traži za direktan zahtjev, scope je samo ažuriran, bez ⚠️ SCOPE bloka.
- **Provjereno da nije plaćen i da ne traži reklamu:**
  - cut zavisi samo od broja padova zaredom (`second_wind_cut_for_next_run` → `fail_streak_of`);
  - test: tri obična pada (bez Revivea, bez reklame), pa sljedeći pokušaj ima 0,9 prepreka, isto i kad su reklame uklonjene, a novčanik se ne mijenja;
  - nijedno mjesto rewarded reklame ni ponuda u Shopu ga ne prodaje.
- Endless i ponavljanje pređenog levela i dalje nemaju pomoć. Prolaz briše niz.
- Analitika (`sw` / `swr` / `swp`, događaj `second_wind` s `on: true`) sad mjeri stvarno djelovanje. Po § 6 u `tezina-levela.md` gleda se poslije 14 dana.
- Kataloga nema: ovo je odluka o balansu, ne greška.

### #304 · GUT i pravi save

- **Uzrok (izmjeren):** IAP testovi su skripte 46–47 od 77, a na svježem APPDATA tada još nema savea. Baza testova bez savea samo obriše fajlove, a `load_player_save()` bez fajla ne vrati memoriju. Tokeni ostanu u `GameState.granted_purchase_tokens` i upiše ih kasniji save (najkasnije odloženi save na izlasku). Test pušten sam ne curi, ni sa saveom ni bez njega.
- **Testovi:** `test_iap_billing_flow` i `test_iap_grant` u `before_each` sačuvaju i isprazne listu tokena, a u `after_each` je vrate. Zato ne zavise ni od savea s kojim krug počne.
- **Zaštita** (`game/test/save_guard.gd`): pravi folder je sve ispod `%USERPROFILE%\AppData\Roaming`; bez `USERPROFILE` sve ispod `HOME`, a kad se ne zna ništa, folder se tretira kao pravi.
  - pre-run hook iz `.gutconfig.json` prekine CLI krug prije prvog testa;
  - `game_state_test_base.gd` → `should_skip_script()` preskoči GameState testove i u GUT panelu editora, koji `.gutconfig.json` ne čita;
  - `GameState._ready` je save već pročitao prije huka, isto kao pri pokretanju igre.
- **`scripts/gut-run.ps1`:**
  - kad je APPDATA pravi, sam napravi svjež privremeni folder i poslije ga obriše;
  - kad pozivalac da svoj folder (kapija, smoke), koristi se taj;
  - GUT poslije prekida izlazi sa 0, pa skripta prekinut krug javi sama (exit 3), a krug bez ijednog testa exit 4;
  - uvijek `--audio-driver Dummy`.
- **`release-check.ps1`:** obriše svoj GUT folder (`%TEMP%\mm_release_gut_appdata`) prije kruga. Folder je ostajao između krugova; danas u njemu nema savea, ali drugi krug je mogao krenuti od savea prvog.
- Katalog #304 (broj iz U0a rezerve #300–309; UZ ga pri prepisivanju U0a nacrta preskače).

## 3. Zadaci za druge pakete i napomene

- **U0a (`shop_screen.gd`), iz N-13:**
  - Free coins treba zvati `AdManager.request_rewarded(CONFIG.PLACEMENT_FREE_COINS, self)` i `rewarded_failed(…, "cancelled")` tretirati kao povratak dugmeta u stanje „ready” (kao `loot_screen.gd`).
  - Do tada Free coins otkazuje samo promjena scene (`SceneRouter.change_to`). Prelazak na drugi tab huba ne otkazuje.
  - Danas to ne smeta, jer je J2 isključen.
- **U4 (redizajn Journala), iz N-17:**
  - Bedž „This week" (`collection_journal_row.gd:183`, `z_index = 2` u `ListScroll` sa z 1, apsolutno 3) se crta preko zalijepljenog zaglavlja sezone (z 2). Isto radi i bedž NEW (`:252`).
  - U4 ne smije ponoviti isti bug: nijedan bedž ili pilula u redu ne smije imati apsolutni z iznad zalijepljenog zaglavlja (ili zaglavlje dobija z 3).
  - Provjera: red sedmice pod zaglavljem, a apsolutni z bedža ≤ z zaglavlja (proširenje koraka 7 u `journal_detail_smoke`).
- **N-20, provjera na telefonu (emulator ili pravi uređaj):**
  1. Uključiti podsjetnike (Settings), završiti tutorijal, pa Back na Homeu (igra se ugasi).
  2. `adb shell dumpsys jobscheduler | grep -i mergemeadow` → treba vidjeti 2 posla WorkManagera. Uz `adb logcat | grep -i mm_reminder`, poslovi su `mm_reminder_<id>` s tagom `mm_reminder`.
  3. Ponovo otvoriti igru → poslovi nestaju (`cancel_all`).
  4. Ako poslova nema poslije Backa: Back na tom uređaju ne šalje `WM_GO_BACK_REQUEST` prije gašenja. Javiti, pa zakazivati ranije (npr. pri svakom ulasku na Home).
- **`quit_on_go_back`** i dalje nije postavljen u `project.godot` (podrazumijevano `true`). To je otvoreno od pregleda builda 23 i ovdje nije mijenjano. Ako se ikad isključi i igra se gasi ručno (`get_tree().quit()`), prije `quit()` treba pozvati `Reminders.leave()`.
- **U1 (novi Shop), iz N-25:**
  - Opis sve četiri teme (Moonlit Warren, Coral Tide, Starfall Glade, Ember Fen; `monetization_config.gd:166-196`) kaže „Cosmetic only — no extra loot or magnet power.” To nije tačno: tema je cijela sezona (svoje sjeme, 25 levela, red nadogradnji) i vraća oko 5 780 C nagrada.
  - Prijedlog teksta: „New season: own seeds, path and rewards. No extra power in runs.”
  - Ako vlasnik želi da tema zaista bude samo izgled, onda treba ukloniti nagrade puta u temama. To je odluka vlasnika.
  - Ovdje nije dirano.
- **Prije uključivanja kupovina (IAP), iz N-26:**
  - Starter Pack ima rok od 7 dana od prve instalacije: `STARTER_PACK_DAYS` i „7 days only.” (`monetization_config.gd:139`), `starter_pack_seconds_left` (`game_state.gd`), „%dd left” (`visual/ui_shop_v2.gd`, paket U0b/U1) i veo „Expired” (`shop_support_card.gd`).
  - To je odbrojavanje koje Pillar 2 ne dozvoljava. Ukloniti rok, ili ga svjesno upisati u `design-pillars.md` kao izuzetak.
  - Danas je uspavano: bez IAP-a se kartica ne gradi.
- **N-24, provjera na telefonu (emulator):** završiti run, na ekranu plijena prevući igru iz liste aplikacija, pa je ponovo otvoriti. Sjeme mora biti u korpi, a Pip na Home polju drži nalaz. Isto poslije Double (samo test reklama AdMoba).
- **N-23, svjesno ostavljeno:** skok sata unaprijed (3+ dana) i dalje daje poklon za povratak (G3), a svaki skok mora ići dalje u budućnost. Bez serverskog vremena se to ne može zatvoriti. Review to prihvata („skok unaprijed i dalje radi”).
- **Nalaz usput, nije diran (`scripts/godot-lib.ps1`, `Get-GodotExecutable`):** kad od kandidata za exe postoji samo jedan, `$candidates` je string i `$candidates[0]` vrati prvo slovo („C”). Na ovom laptopu postoje dva kandidata (Desktop exe i folder u Downloads), pa se ne vidi. Viđeno samo u testu s lažnim profilom. Popravka: `$candidates = @(... | Where-Object ...)`.
- **N-13 na telefonu:**
  - Tapnuti Double dok reklama nije spremna, pa odmah Camp → nikakva reklama ne smije iskočiti.
  - Samo s test ID-jevima AdMoba, nikad ne klikati prave reklame.

## 4. Završne provjere

- GUT, cijeli suite: **716/716** (`d2aa691`, čist scratch save).
- `scripts/smoke-all.ps1 -CleanSave -Workers 1`: **174/174 OK** za 56,6 min (`d2aa691`, jedan radnik, čist save, watchdog OK na startu).
- Pojedinačni smokeovi s popravkama: `left_handed_smoke`, `run_trail_decor_smoke`, `field_pip_holds_loot_smoke`, `low_ram_atlas_smoke`, `journal_detail_smoke`, `arena_pour_light_smoke` — svi OK.
- `.import` fajlovi koje je import u ovom worktreeju promijenio samo u kraju reda su vraćeni. U commitima ih nema.

**Dopuna (faza 1c), na `7be7e33`:**

- GUT, cijeli suite: **731/731** (čist scratch save).
- `scripts/smoke-all.ps1 -CleanSave -Workers 1`: **175/175 OK** za 55,3 min (novi `loot_kill_resume_smoke` je u broju; watchdog OK na startu).
- Pojedinačno s popravkama: `loot_kill_resume_smoke`, `level_assist_smoke`, `loot_logic_smoke`, `loot_camp_nav_smoke`, `run_revive_resume_smoke` — svi OK. Python `test_b24_level_calib.py` 6/6.
- A/B je pušten s kopijama fajlova (bez git stasha), a fajlovi s popravkama su poslije vraćeni i provjereni (`cmp`).
- `smoke-all` nije promijenio nijedan `.import` fajl.

**Dopuna (#304), na `b2ce143`:**

- Dva puna GUT kruga zaredom kroz `scripts/gut-run.ps1` na istom scratch APPDATA: **736/736** i **736/736**, exit 0, u saveu nema tokena.
- `gut-run.ps1` sa APPDATA = (lažni) Roaming: svoj privremeni folder, 736/736, folder obrisan, a „pravi” folder netaknut.
- `gut-run.ps1` u folderu ispod (lažnog) Roaminga: hook prekine krug, exit 3, save nepromijenjen.
- `gut-run.ps1` i `release-check.ps1` se parsiraju bez greške. `release-check` nije pušten (pravi AAB).
- Smokeovi ne koriste GUT, pa `smoke-all` nije ponovo pušten.

## Povezano

- [[06-production/sljedeci-build/review-bug-security|review-bug-security]] — nalazi (faza 1)
- [[06-production/sljedeci-build/integracija|integracija]] — integraciona grana
- [[05-technical/godot/greske-katalog|greske-katalog]] — #304, #400–#410
- [[06-production/build-24/tezina-levela|tezina-levela]] — Second wind (N-28)
- [[06-production/CHECKPOINT|CHECKPOINT]]
