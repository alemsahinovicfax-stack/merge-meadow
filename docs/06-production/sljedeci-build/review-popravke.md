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
ai_sažetak: "Faza 2 bug i security reviewa (2026-12-29): popravljeni nalazi N-12 do N-22 (osim N-17, koji ide paketu U4), svaki sa testom koji bez popravke pada; grana claude/review-fixes-c6927f od integracije 6b9a851, lokalna, nije pushana."
---

# Sljedeći build — popravke nalaza iz reviewa (faza 2)

> **2026-12-29.** Grana `claude/review-fixes-c6927f` (worktree `.claude/worktrees/review-fixes-c6927f`), napravljena od vrha integracije `6b9a851`. **Lokalna, nije pushana, master nije diran.** Nalazi su u [[06-production/sljedeci-build/review-bug-security|review-bug-security]] § 2b. Ono što je tamo u § 4b („u redu") nije dirano.
>
> Za svaki nalaz: prvo test koji pada bez popravke, pa popravka, pa test prolazi. A/B znači: stara verzija koda (ili provjere) → test pada; popravka nazad → test prolazi. Godot je uvijek pokretan headless (`--audio-driver Dummy`), sa scratch APPDATA i čistim saveom, jedan proces i samo kad je watchdog dao `ok_godot: true`. Pravi save vlasnika nije diran.

## Ukratko

- **Popravljeno:** N-12, N-13, N-14 i N-21 (zajedno), N-16, N-18, N-19, N-20, N-22. **N-15** je već bio popravljen u integraciji (`27d202b`), ovdje je samo provjeren A/B probom.
- **N-17** nije diran (`collection_journal_row.gd` mijenja paket U4); napomena za U4 je u § 3.
- Fajlovi paketa U0a, U0b i U5 nisu dirani. Jedan zadatak ide paketu U0a (§ 3).
- Katalog grešaka: **#400–#407**.
- **GUT:** 716/716 na `d2aa691` (prije ove grane 695 testova; dodano 21).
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
- **N-13 na telefonu:**
  - Tapnuti Double dok reklama nije spremna, pa odmah Camp → nikakva reklama ne smije iskočiti.
  - Samo s test ID-jevima AdMoba, nikad ne klikati prave reklame.

## 4. Završne provjere

- GUT, cijeli suite: **716/716** (`d2aa691`, čist scratch save).
- `scripts/smoke-all.ps1 -CleanSave -Workers 1`: **174/174 OK** za 56,6 min (`d2aa691`, jedan radnik, čist save, watchdog OK na startu).
- Pojedinačni smokeovi s popravkama: `left_handed_smoke`, `run_trail_decor_smoke`, `field_pip_holds_loot_smoke`, `low_ram_atlas_smoke`, `journal_detail_smoke`, `arena_pour_light_smoke` — svi OK.
- `.import` fajlovi koje je import u ovom worktreeju promijenio samo u kraju reda su vraćeni. U commitima ih nema.

## Povezano

- [[06-production/sljedeci-build/review-bug-security|review-bug-security]] — nalazi (faza 1)
- [[06-production/sljedeci-build/integracija|integracija]] — integraciona grana
- [[05-technical/godot/greske-katalog|greske-katalog]] — #400–#407
- [[06-production/CHECKPOINT|CHECKPOINT]]
