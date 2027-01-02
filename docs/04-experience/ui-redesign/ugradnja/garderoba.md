---
type: tehnicko
status: aktivan
milestone: M8
tags: [ui-redesign, ugradnja, garderoba, wardrobe, trail, fps, testovi]
povezano:
  - garderoba-plan
  - garderoba
  - u2-looks
  - u0a-shop-shell
  - fps-budzet-godot
  - greske-katalog
ai_sažetak: "Garderoba (Ormar) redizajn, varijanta A, ugrađena 1. 1. 2027 na grani claude/wardrobe-redesign (spojeni U2 Looks, izbacivanje Mochija i Trail v2): ShopSheet do vrha stranice, meni kategorija LooksRail bez filtera, velika bina (Pip / staza / stranica Albuma / Trail koji smjenjuje uključene ukrase), samo tvoje stvari u 3 kolone, tap = obuci odmah, Trail redovi s prekidačem (pravi Trail v2 API, isti kao Looks; izbačeni ukrasi se ne vide), bez Close, bez All off, bez ulaza iz Campa; slike bine Looksa i Ormara u poslu visokog prioriteta (PriorityLoad, #517: bina 0,35 s umjesto 3,2 s); testovi, pravi dodir, Reduce motion i A/B FPS."
---

# Garderoba (Ormar) — izvještaj ugradnje

Roditelj: [[04-experience/ui-redesign/_index|UI redizajn]] · dizajn: [[04-experience/ui-redesign/garderoba|garderoba]] ·
plan koda: [[garderoba-plan]] · isti dijelovi kao [[u2-looks]] · sheet: [[u0a-shop-shell]].

Grana `claude/wardrobe-redesign`. U nju su spojeni:

- `claude/u2-looks-finish` @ `78a7434` (`f77d8ea`), pa @ `a9e79f6` (`51750fa`, popravke reviewa N-63 do N-68);
- `claude/remove-mochi` @ `0e9cecc` (`c698f77`);
- `claude/trail-decor-v2` @ `fcadea8` (`6cf438e`, Trail v2: više ukrasa, sezonski ukrasi, povrat izbačenih).
  Jedini konflikt je bio u katalogu, a zadržana su oba dijela;
- integracija sljedećeg builda @ `d370cae` (`ed192fd`: U2 s Trail v2 prekidačem u Looksu, run tap po defaultu, review N-46 do N-48), da spajanje u build bude bez iznenađenja. Konflikt je opet bio samo u katalogu.

Commitovi su u § Commitovi. Nije pushano.

## Odluke koordinatora (vlasnik je dao punu autonomiju)

1. **Varijanta A.**
2. **Nema dugmeta Close / Done.** Zatvaraju X, povlačenje nadolje, tap na veo i Back, jer se izbor snima odmah.
3. **Nema „All off" u Trailu.**
4. **Nema ulaza iz Campa.** Ulazi su pločica „Looks" na polju sezone (Home) i link „Wardrobe" iz Shop › Looks.

## Šta je urađeno

| Dio | Fajl | Šta radi |
|---|---|---|
| Okvir | `scripts/ui/wardrobe_sheet.gd` | `ShopSheet` (U0a) počinje 24 px ispod vrha stranice Homea. Visina dolazi iz stranice, pa je sheet viši na visokim telefonima (nikad 1633). Zaglavlje „Wardrobe" + X, ispod „Looks only — no effect on play". Javni API je ostao (`open`, `close`, `is_open`, `pick`, `select_slot`, `close_finished`, `shop_requested`, `OPEN_GROUP`…), pa `back_nav`, `season_stage` i `guide_hub` rade bez izmjene. |
| Meni kategorija | `looks_rail.gd` (U2) | Ista traka pilula kao Shop › Looks, bez Filtera (`show_filter = false`). Roza tačka znači NEW. Pilula Trail nosi broj uključenih ukrasa (`set_count`, mjesto se drži unaprijed, pa se pilule ne pomjeraju). |
| Bina | `wardrobe_sheet.gd` | **Pip:** `LookStagePip` (U2), skin ulazi s lijeva ili desna prema redu kartica. **Meadow:** staza runa (`ItemPreview`) u boji sezone, natpis s krugom nijanse i „Hold to compare" (dok se drži, staza je bez nijanse). **Album:** nova `WardrobeAlbumStage`, stranica Journala sa zaista nađenim cvijećem i brojem „found / total". **Trail:** uključeni ukrasi se smjenjuju svake 2,4 s, nasumičnim redom kao vreća u runu, nikad isti dvaput zaredom. Čip gore lijevo kaže „✓ Wearing", „3 on" ili „No decor on". |
| Mreža | `wardrobe/wardrobe_card.gd` | 3 kolone, kartica 328 × 466. Izlog je `ShopLookWindow` (U2), pa su slike iste kao u Shopu, ime ima najviše 2 reda, dugme je „Wear" ili „✓ Wearing". U mreži su **samo tvoje stvari** + osnovna (Classic Pip, Season colors, Plain Album). Nema zaključanih kartica. |
| „+N more in the Shop" | `wardrobe/wardrobe_more_card.gd` | Jedna kartica na kraju mreže (široka kad imaš samo osnovnu, red kod Traila). Vodi u Shop › Looks na istu kategoriju. |
| Tap = obuci | `wardrobe_sheet.gd` | `apply_wardrobe` sa svim slotovima, kao Looks, i save „uskoro" (F3). Poruka se pojavi u Ormaru. Pauza ili izlaz snimaju odmah (Q-13). Izgled obučen u Shopu dok je Ormar otvoren pojavi se i u Ormaru (Q-04). Na zatvaranju: „viđeno" za NEW i skok Pipa na polju (ApplyMoment), bez druge poruke. |
| Trail | `wardrobe/wardrobe_trail_row.gd`, `wardrobe/wardrobe_trail.gd` | Red po ukrasu: sličica, ime, stanje („On · shows in runs" / „On · Frost Orchard runs" / „Off") i prekidač kao u Settingsu. Tap bilo gdje na red ga prebaci. Uključen ukras odmah izađe na binu i odigra svoj pokret. |
| Trail API (Trail v2) | `wardrobe/wardrobe_trail.gd` | Poslije spajanja `trail-decor-v2` šav je zamijenjen pravim API-jem: `GameState.set_trail_enabled` / `get_enabled_trail_ids` / `is_trail_enabled` / `trail_season_of`, bez `has_method` i bez lažnog API-ja. Isti prekidač koristi Shop › Looks. Ormar sluša samo `cosmetics_changed`, jer `trail_enabled_changed` uvijek ide odmah poslije njega, pa bi drugi slušalac samo udvostručio osvježavanje. `pick()` za druge slotove šalje `apply_wardrobe` i s trenutnim `trail` (zadnji uključeni). `apply_wardrobe` preskače slot koji je već takav, pa uključeni ukrasi ostaju (GUT). |
| Izbačeni i sezonski ukrasi | `wardrobe/wardrobe_rules.gd` | Mushroom Rings i Bunting Flags su u `cosmetics.json` → `retired`: nisu u listi slota, a učitavanje ih vrati u coine. Ormar ih ne vidi ni kad ih stari save još ima (GUT), pa nema reda „no longer sold, still yours" iz mockupa. Sezonski ukrasi (8 novih) imaju red sa „On · *sezona* runs". „+N more in the Shop" broji i zaključane sezonske, jer ih Shop › Looks pokazuje s „Unlock … first.". |
| Pravila | `wardrobe/wardrobe_rules.gd` | Prva kategorija (link iz Looksa → NEW → Pip), šta ide u mrežu, broj u Shopu, visina bine, tekstovi. Odvojeno od `UiWardrobe` (samo konstante, bez autoloada), da smokeovi smiju imenovati `UiWardrobe` (#250). |
| Ulazi | `main_menu.gd`, `shop_page_looks.gd` | Link „Wardrobe" iz Looksa otvara Ormar na kategoriji Looksa. `open_wardrobe_from_shop` čeka da polje stane (ranije fiksno 4 frejma). |
| Pip na bini | `shop/look_stage_pip.gd` (U2) | Novi način `contain`, uključen samo u Ormaru. Bina Ormara je široka i niska (16:9 ≈ 1032 × 425), a slika bine je skoro kvadratna, pa su Pip, oblaci i pahulje izlazili iznad bine preko menija. Sada Pip stane cijeli: slika se spusti, a Pip se smanji najviše ~7 % na 16:9. Dijelovi iznad vrha se ne crtaju, a pad kreće od vrha bine (#502). Ispod bine je traka u boji panela, iznad nje naslov sekcije i mreža. Priprema skina staje kad čvor izađe iz stabla (#501). |
| Brzina tapa | `shop_screen.gd`, `visual/ui_pip.gd` | Tap oblači odmah, pa svi slušaoci `cosmetics_changed` rade u frejmu tapa. Skriveni Shop više ne osvježava sve (50–65 ms), nego tek kad se uđe. Skriveni Pip rigovi (Level Path, Camp, Arena) grade novi skin tek kad se pokažu. Vidljivi (Pip na polju ispod Ormara) čekaju atlas s niti, umjesto da ga prave u frejmu tapa: to je bilo 200–300 ms pri prvom oblačenju skina (#503). |
| Poruka | `wardrobe_sheet.gd` | Nova poruka zamijeni staru, jer bi druga složena pala iza donje trake (#504). |
| Obrisano | `item_card.gd`, `wardrobe_pressable.gd`, `test_wardrobe_tabs.gd` | Stari Ormar. Iz `UiWardrobe` je izbačeno 54 mrtva simbola (tabovi, stare mjere, stari tekstovi). |

### Odstupanja od plana i mockupa

- **Donja traka ostaje vidljiva.** Ormar je sheet na stranici Homea, kao Shop sheetovi. Kad igrač ode na drugi tab, Ormar se tiho zatvori (Q-04 ponašanje od ranije), a izbor je već snimljen. Plan je tražio modal preko cijelog ekrana. Ovako Ormar radi isto kao svi ostali sheetovi.
- **Nema reda „Kept" ni natpisa „no longer sold, still yours" u Trailu.** Trail v2 Mushroom Rings i Bunting Flags vraća u coine i briše iz vlasništva, pa Ormar pokazuje samo ono što imaš. Plan i opis mockupa su označeni; slike `a04b` / `a05` pokazuju stari katalog.
- **Bina Traila je posebna bina, ne mini-run.** Uključeni ukrasi se smjenjuju na stazi iz Shopa, što liči na run (nasumično, jedan po jedan). Pravi mini-run s Pipom nije dio ovog koraka.
- **Mjere:** pilula 117 (LooksRail iz U2, ne 107). Bina je najmanje 420. Na 16:9 je ~425 px, da ispod stane 1,5 red kartica (plan § 5). Na 20:9 je ~877 px (stara je bila 300).
- **Meadow na tamnoj sezoni:** bina pokazuje pravu boju runa (boja sezone × nijansa), kako kaže spec. Na Amber Canopy je Lavender zato skoro smeđa. Kartice (pečene slike iz U2) pokazuju nijansu na njenoj „kućnoj" sezoni. „Hold to compare" pokaže razliku. Ako vlasnik želi jaču nijansu na bini, to je odluka o izgledu runa, ne o Ormaru.
- **Album na 16:9:** stranica se umanji cijela (pločica, broj i ćelije zajedno), da se natpis ne preklapa (#504).

## Bina čeka učitavanje (nađeno u matrici na konačnom kodu)

Matrica poslije spajanja integracije (`matrix5`) je na svih 6 omjera pokazala **praznu Pip binu** za plaćeni
skin (Frost Pip), ~2,9 s poslije otvaranja. Classic Pip je bio tu. Na `6efafcb` je ista slika imala Pipa, a
kod bine se od tada nije mijenjao.

Sonda `scripts/dev/wardrobe_stage_ready_probe.gd` ispisuje po frejmu šta bina čeka:

- Atlas Pipa je spreman odmah (posao visokog prioriteta, #147).
- Slike bine (`stages/frost/sky|back|front.png`) i ~16 dijelova (pahulje) idu kroz `BackgroundLoad`, tj.
  `load_threaded_request`. To su poslovi niskog prioriteta, a na 4 jezgre njih radi **jedan** thread.
- Na tom threadu se još učitavaju `run_scene.tscn` i `loot_screen.tscn`: prewarm huba (FIX-TEL-6c) kreće
  kad su sve stranice gotove, a to je baš vrijeme kad igrač otvara polje i Ormar. Slike bine stignu tek kad
  run scena završi: **bina spremna za ~3,4 s** (tri mjerenja: 3 389, 3 339, 3 427 ms).
- Isto važi za pop-up Looksa: isti `LookStagePip`.

Popravka (`12d4101`, katalog #517): novi `scripts/visual/priority_load.gd`. Slike bine i dijelova idu u
**jedan posao visokog prioriteta** (`WorkerThreadPool`, isti lijek kao atlas Pipa), a ostatak pripreme je
isti (`_run_prep`, `_take` u `shop/look_stage_pip.gd`, ~20 redova).

### Mjerenje: bina, pop-up Looksa, prewarm i prvi run

Mjereno na `12d4101` (poslovi još nisu išli jedan po jedan). Sonda (`MM_PROBE_MODE=wardrobe|looks`) ide naizmjenično s popravkom i bez nje. Za „bez" se fajl bine vraća
iz gita, pa se poslije provjeri po hashu. Obučen je Frost Pip, prozor van ekrana 506 × 900. Bina se otvara
dok se run i loot scena još učitavaju, zatvara se 2 s poslije otvaranja, a Play ide 0,5 s poslije
zatvaranja. Laptop je bio pun (drugi Godoti, 60–85 % CPU), pa su brojevi medijani 4 kruga:

| Mjera (ms od otvaranja) | Ormar, s popravkom | Ormar, bez | Looks, s popravkom | Looks, bez |
|---|---|---|---|---|
| Bina spremna | **352** (310–391) | **3 172** (2 893–3 470) | **393** (323–410) | 491 (328–684) |
| Run scena učitana | 2 620 | 2 421 | 3 050 | 3 055 |

- **Ormar:** bina je spremna za ~0,35 s, a bila je ~3,2 s.
- **Pop-up Looksa** se otvara jednako brzo kao i prije popravke, malo brže i ujednačenije. Bez popravke je bio
  brz jer stranica Looks traži slike bine ranije, pa su u redu bile ispred prewarma. Ormar to nije radio.
- **Posao visokog prioriteta nikad ne čeka prewarm.** U svih 12 mjerenja s popravkom (8 u Ormaru, 4 u
  Looksu) bina je spremna za 0,31–0,41 s, a run scena se tada još učitava (gotova je 2,4–3,2 s poslije
  otvaranja).

**Usporava li prewarm?** Malo, u Ormaru. Da se Play desi u istom trenutku na obje strane, sonda ima i
`MM_PROBE_FIXED_CLOSE=1` (zatvori na 2 s i kad bina nije spremna, Play na 2,5 s). Rezultat, Ormar, 4 + 4 kruga:

| Mjera (medijan) | S popravkom | Bez popravke |
|---|---|---|
| Bina spremna | 0,34 s | nije spremna ni za 2 s |
| Run scena učitana (od otvaranja) | 2,85 s | 2,20 s |
| Play → run spreman | **0,85 s** | **0,50 s** |
| Run scena zadržana prije Playa | 0 / 4 | 3 / 4 |

- Uzrok: priprema bine se sada radi **za vrijeme** prewarma, a ne poslije njega. To su slike na drugom
  threadu, pa na glavnom threadu atlas dijelova, pečenje i Pip. Bez popravke se isti posao radi poslije run
  scene, a bina je do tada prazna.
- Kada prvi run kasni: samo kad igrač pritisne Play **u prve ~3 s poslije otvaranja Ormara** na hladnom hubu.
  Tada run kreće ~0,35 s kasnije (0,85 s umjesto 0,5 s), jednom. Poslije toga je run scena zadržana i nema
  razlike (u seriji gdje se čeka bina, Play je na ~3,6 s i run kreće za 0,29–0,53 s).
- Pop-up Looksa ne mijenja prewarm (run scena 3,05 s u oba slučaja, Play → run 0,90 / 0,92 s).
- Mjereno na 4 jezgre pod punim opterećenjem. Telefon s 8 jezgara ima više mjesta za oba posla.
- Ocjena: prazna bina 3 s pri svakom ranom otvaranju je gora od jednokratnih +0,35 s na prvom runu u tom
  uskom prozoru. Ako koordinator želi i to, prewarm huba (`meta_hub_controller`, nije moj paket) bi mogao
  pričekati da se bina spremi kad je Ormar otvoren. Nisam to radio.

### Headless GUT i niti (#518)

Pun GUT i ponovljeni testovi Ormara povremeno su padali s „Parameter "t" is null" (`texture_2d_initialize`
u dummy rendereru): 3 puta u ~14 pokretanja s popravkom, 0 od ~15 na starom kodu.

- Prvi trag („tekstura oslobođena prije nego je RenderingServer napravi", pa `force_sync`) je bio pogrešan.
  Prošao je par krugova slučajno. Red komandi ide po redu, pa oslobađanje ne može preteći pravljenje.
- Sonda `scripts/dev/priority_load_race_probe.gd`: 40 krugova učitavanja slika svih bina dok glavni thread
  pravi i oslobađa teksture.

| Način | Headless (dummy) | Pravi renderer (opengl3, prozor) |
|---|---|---|
| Dva PriorityLoad posla odjednom | 12 grešaka; sa mutexom 1 / 1 / 2 | 0 / 0 |
| Jedan posao | 2; pa 0 / 2 / 1 | 0 / 0 |
| BackgroundLoad (stari put) | 1; pa 3 / 0 / 0 | 0 / 0 |

- Dakle: headless renderer ne podnosi teksture iz više niti odjednom, i to je staro (i BackgroundLoad).
  Na pravom rendereru nema greške. PriorityLoad je grešku činio češćom jer kreće odmah, baš dok glavni
  thread gradi Ormar, a dva posla odjednom (zatvori pa otvori) još više.
- Popravka: poslovi idu jedan po jedan (mutex; usput najviše jedna dodatna nit uz prewarm), a **headless
  ide starim putem**, kroz red BackgroundLoada (`PriorityLoad.use_threads`, isti obrazac kao
  `GameState.save_async_enabled`). Uređaj i prozor imaju posao visokog prioriteta. `force_sync` i
  držanje rezultata su izbačeni.
- Test `test_priority_load.gd` (6) uključuje niti kao na uređaju: slike stižu, putanja koje nema se
  preskoči, `load()` iste putanje vraća isti resurs, pušten posao se sačeka kasnije, dva posla odjednom
  oba završe. Zadnji test provjerava i headless put.
- Headless smokeovi i benchevi zato i dalje mjere stari put. Vrijeme bine mjeri sonda u prozoru.

### Koji put učitavanja bine radi gdje

| Gdje | Renderer | Slike bine |
|---|---|---|
| Telefon (Android) | GL Compatibility, `opengl3` (`project.godot`: `rendering_method.mobile`, `driver.android`) | `PriorityLoad`: posao visokog prioriteta u niti, jedan po jedan (od 1.1 red na glavnom threadu i `cancel()`, #527) |
| Prozor na računaru (matrica, sonde, smokeovi u prozoru) | isti, `opengl3` | isto kao telefon |
| Headless (GUT, `smoke-all`, GUT u `release-check`, headless benchevi) | dummy | odmah, na glavnom threadu, bez niti (#530); prije toga red `BackgroundLoad`, kao prije `12d4101` |

- Prekidač je `PriorityLoad.use_threads = DisplayServer.get_name() != "headless"`. `force_sync` više ne
  postoji ni na jednom putu (`8354726`).
- **Zašto je „t is null" samo headless:**
  - Greška dolazi iz `servers/rendering/dummy/storage/texture_storage.h:85`, a to je spremište tekstura
    dummy renderera. Telefon i prozor ne koriste taj kod.
  - Sonda `priority_load_race_probe.gd` daje grešku headless u sva tri načina, i sa starim
    `BackgroundLoad`. S pravim rendererom (`opengl3`, prozor) nema greške ni u jednom načinu (tabela iznad).
  - **Potvrđeno iz izvora Godota 4.7** (review, krug 10): dummy drži teksture u `RID_PtrOwner<DummyTexture>`
    bez thread-safe zaštite, a RID pravi na niti koja učitava. GLES3 ima thread-safe `RID_Owner<Texture, true>`
    i prije svakog poziva s glavnog threada izvrši komande na čekanju (`flush_if_pending`). Rad bez
    `force_sync` je zato siguran na GL Compat.
- **Put s niti se i dalje provjerava:**
  - GUT `test_priority_load` pali `use_threads` (7 testova, i headless).
  - U prozoru (`opengl3`, van ekrana, `--audio-driver Dummy`), na `b2a643c`, po 3 puta:
    `looks_wardrobe_stage_parts_smoke`, `wardrobe_smoke` i `wardrobe_touch_smoke`. Rezultat je **9 / 9 OK**,
    bez „t is null" i bez prazne bine. Novi smoke ispisuje „display Windows · stage art PriorityLoad
    thread job", a dijelova je 14 → 14 → LowRam 14 / 14, kao headless.
  - Matrica i sonde bine uvijek rade u prozoru.
- U svakom pokretanju u prozoru Godot na izlazu ispiše „2 resources still in use at exit". To je staro:
  isto je u matrici 5 (prije popravke bine, 2 resursa) i u sondi bez popravke (4 resursa). Nije od ovog
  posla, a nisam ga tražio dalje.

## Review krug 9 i faza 2 integracije: N-73, N-74

**N-73 (#523), `PriorityLoad`:**
- Problem: `start()` na početku sačeka sve gotove poslove, i one koje vlasnik drži a još nije provjerio.
  Njegov `is_done()` je zatim pitao pool za već sačekan ID. To ispisuje „Invalid Task ID" i zauvijek vraća
  false, pa je bina tog skina ostajala prazna.
- Ispravka: `is_done()` prvo provjeri da li je posao još u `_running`. Ako nije, sačekan je i rezultati su
  u `_out`.
- Test: `test_a_job_joined_by_another_start_is_still_done`.
- Napomena iz reviewa: rezultati otkazane pripreme su ostajali do sljedećeg `start()`. Sada ih bina pusti
  pri zatvaranju (`park`) i izlasku iz stabla (ulazak u run): `PriorityLoad.release_finished()`.

**N-74 (#524), `LookStagePip`:**
- Problem: pop-up Looksa i Ormar dijele statički keš atlasa dijelova, a „spreman skin" ima svaka bina
  svoj. `park()` ili LRU jedne bine izbaci skin druge, i ta ostane bez oblaka, latica i pahulja. Pod
  LowRamMode se to dešava i istoj bini s istim skinom.
- Ispravka: svaka bina drži svoj atlas spremnog skina (`_ready_cache`). Pod LowRamMode ga `park()` pusti,
  pa `prepare()` skin sprema iznova. `_layout()` i `is_prepared()` traže atlas.
- Provjera:
  - GUT `test_look_stage_shared_cache.gd`: druga bina zatvori, pa promjena veličine; LowRamMode, isti skin
    opet.
  - Smoke `looks_wardrobe_stage_parts_smoke`, pravi tok: Shop › Looks pop-up Frost → Ormar (Blossom) →
    pop-up Frost, pa isto uz LowRamMode.

**Usput:** `fps_spike_probe.gd` je zvao obrisane `_visible_slot_ids` / `_rebuild_tabs` Ormara. Sada ide
kroz meni kategorija (`_category_ids`, `select_slot`), i kompajlira se (`--check-only`).

**Stari kod pada, novi prolazi** (`8354726` ima istu logiku za N-73 / N-74 kao `12d4101`):

| Provjera | Stari kod | `b2a643c` |
|---|---|---|
| `test_priority_load` (7) | 6 / 7: „the held job still says done", „Method/function failed" | 7 / 7 |
| `test_look_stage_shared_cache` (3) | 1 / 3: dijelovi 14 → 0, LowRam `is_prepared` ostao true | 3 / 3 |
| `looks_wardrobe_stage_parts_smoke` | FAIL: pop-up 14 dijelova → poslije Ormara 0 → LowRam 0 / 0 | OK: 14 → 14 → LowRam 14 / 14 |

**Uslov za predaju** (koordinator): cijeli GUT najmanje 6 puta zaredom bez „t is null". Na `b2a643c` je
**972 / 972 šest puta zaredom**, a nijednom nema „Parameter "t" is null", „Invalid Task ID" ni SCRIPT ERROR.

## Review krug 10: N-75, N-76, #529, #530 (ulazi u 1.1)

Grana `claude/wardrobe-n75-n76` od `9109b96`. Koordinator je prvo planirao 1.1.1, a onda je granu uvrstio u
1.1: #529 je vidljiv bag koji je u 1.1 (› pa ‹ nazad pokaže tuđu pozadinu i Pipa), a #530 skida flake
„t is null" koji bi mogao oboriti kapiju. Brojevi u katalogu: #527–#531 (#525 i #526 su zauzeti na
integraciji).

**N-75 (#527), `PriorityLoad`, performanse na telefonu:**
- Problem: napuštene pripreme se nisu otkazivale. Svaki `start()` je odmah dobio nit poola, a niti su
  čekale jedna drugu na mutexu (koji nije FIFO). Poslije brzih ‹ › zadnji skin je mogao čekati sve ranije,
  „pip atlas" je čekao slobodnu nit (pa ga `UiPip` poslije 1,2 s rasterizuje na glavnom threadu), a async
  snimanje i prewarm su čekali.
- Ispravka:
  - red na glavnom threadu umjesto mutexa (kao `UiPip._job_queue`), pa je u poolu najviše jedan posao;
  - `cancel()`: posao u redu se nikad ne pokrene, a posao koji radi završi, ali se rezultati puste čim se
    sačeka;
  - bina otkaže svoj posao na svakoj novoj pripremi i na izlasku iz stabla (`_stop_prep`);
  - dok ima posla, pumpa radi svaki frejm (kao `UiPip._reap_abandoned`), pa gotov posao ne čeka sljedeći
    `start()`. To zamjenjuje `release_finished()` iz N-73.

**N-76 (#528), `LookStagePip`, LowRamMode:**
- Problem: `park()` je praznio samo rječnike. Atlas su držale četiri `PartMotion` mreže, a slike bine
  `_sky` / `_back` / `_front`. Obje bine žive cijeli hub, pa je ušteda bila nula (od U2). Uz to je
  `b2a643c` pri svakom otvaranju istog skina gradio novi atlas dok je stari još bio u mrežama.
- Ispravka: pod LowRamMode zatvorena bina pusti sve (`_release_art`): slike, teksture i mreže `PartMotion`,
  svoj atlas, pripremu u toku, a Pipa sakrije. To se radi kad se bina sakrije, na kraju animacije zatvaranja,
  jer je za vrijeme klizanja još na ekranu. Ponovno otvaranje sprema skin iznova, bez starog atlasa pored
  novog. Bez LowRamMode bina drži svoj skin kao i prije.

**#529 (nađeno uz N-75, postoji od U2):** › pa odmah ‹ nazad na spreman skin. `prepare()` je za spreman
skin izašao i pustio pripremu susjeda da teče, a ona je na kraju upisala svoje slike, obukla Pipa u svoj
skin i postavila `_ready_key`. Sada povratak zaustavi pripremu u toku (`f8afef8`). U sondi Ormara na starom
kodu bag se vidi kao `right_art=false`: zadnji Wear se vratio na Frost, a bina je ostala s tuđim skinom.
Kasni prozor iste stvari je #531 (N-77, niže).

**#530, headless „t is null":** na ovom kodu je cijeli GUT prvo bio 5 od 6. `test_wardrobe_tap_wear` je pao
u `pack_atlas`, jer su se slike napuštene pripreme još učitavale kroz BackgroundLoad u niti. Od `8354726` je
to 1 od 14 punih GUT-ova. Headless sada učitava odmah, na glavnom threadu (nijedna nit ne pravi teksture
bine). Telefon i prozor su nepromijenjeni.

**Stari kod pada, novi prolazi** (stari = `9109b96`):

| Provjera | Stari kod | Novi kod |
|---|---|---|
| `test_priority_load` (9) | 7 / 9: 8 poslova u poolu, otkazani daju slike, gotov posao nesačekan bez novog `start()` | 9 / 9 |
| `test_look_stage_release` + `test_look_stage_shared_cache` + `test_look_stages` (13; sada 14) | 11 / 13: LowRam zatvorena bina drži slike i atlas (4 teksture žive), › ‹ ostavi blossom umjesto frosta. Prva ispravka `f8afef8`: 13 / 14 (kasni povratak) | 14 / 14, tri puta |
| `looks_wardrobe_stage_parts_smoke` | FAIL: pod LowRam obje zatvorene bine drže slike | OK: ne drže ništa, dijelovi 14 → 14 → LowRam 14 / 14 |

**A/B u prozoru** (sonda `scripts/dev/stage_quick_steps_probe.gd`, `opengl3`, van ekrana, stari i novi kod
naizmjenično):
- Tok: pop-up Looksa (ili Ormar), Frost spreman, pa 8 brzih tapova, ‹ pa 7 × ›. Lista ima 8 skinova, pa bi
  8 × › vratilo na već spreman Frost. U Ormaru je to 8 brzih Wear na kartice skinova.
- Mjeri se od zadnjeg tapa do bine sa zadnjim skinom, plus atlasi Pipa rađeni na glavnom threadu i broj
  poslova bine koji su dobili nit.

| Razmak tapova | Looks: stari → novi (ms) | Ormar: stari → novi (ms) |
|---|---|---|
| 120 ms (2 kruga) | 138, 155 → 232, 189 | 173, 373 → 223, 351 |
| 30 ms (3 kruga) | 142, 221, 111 (i jednom 2690) → 210, 159, 192 | 158, 141, 130, 117 → 179, 131, 114 |
| 0 ms, svih 8 u istom frejmu (3 kruga) | **339, 330, 349 → 130, 145, 154** | **224, 225, 222 → 142, 135, 149** |

- Na 120 i 30 ms na laptopu nema razlike. Posao bine završi prije sljedećeg tapa (novi kod: 7 od 7 poslova
  dobije nit, nijedan ne čeka u redu), pa se niti nikad ne gomilaju. Jedno staro mjerenje od 2,69 s je bilo
  prvo pokretanje odmah po otvaranju kapije, na opterećenoj mašini, pa ga ne računam.
- Kad se tapovi preklapaju s poslovima (0 ms; na telefonu je posao 5–8 puta sporiji, pa je to bliže njemu),
  zadnji skin je **2,3 puta brži u Looksu** (~340 → ~145 ms) i **1,6 puta u Ormaru** (~224 → ~142 ms). U Looksu
  nit dobiju samo 2 posla (prvi, koji je već radio, i zadnji), a u Ormaru 4, jer Wear ide kroz više frejmova.
  Najgori frejm je isti na starom i novom kodu.
- Atlas Pipa je na zadnjem tapu već gotov (napravile su ga kartice Shopa i Ormara), a na glavnom threadu
  nije rađen nijedan (`main_raster = 0`).
- Stari kod je u Ormaru jednom završio s pogrešnom binom (`right_art=false`), kad se zadnji tap vratio na
  Frost. To je #529.
- Na telefonu je posao 5–8 puta sporiji, pa se tapovi preklapaju s poslovima. Tu se vidi ono što mjeri GUT:
  stari kod pusti 8 poslova u pool, a novi 1 i otkaže ostale.

**Smokeovi i GUT:**
- U prozoru (put s niti), po 3 puta: `looks_wardrobe_stage_parts_smoke`, `wardrobe_smoke`,
  `wardrobe_touch_smoke`, **9 / 9 OK**, bez „t is null". Pod LowRam obje zatvorene bine ne drže ništa
  („holds art false").
- Headless (prije #530): 14 / 14 smokeova Ormara i Looksa, Reduce motion 3 / 3.
- Cijeli GUT prije #530: 977 / 977 pet puta, jednom 976 (#530).

**Kod kruga 10** (`f8afef8` + `6a115bd`):
- testovi bine 14 / 14 tri puta, loader 9 / 9;
- u prozoru `looks_wardrobe_stage_parts_smoke`, `wardrobe_smoke`, `wardrobe_touch_smoke` OK; put je
  „PriorityLoad thread job", a pod LowRam obje zatvorene bine ne drže ništa;
- headless 14 / 14 smokeova Ormara i Looksa („main thread, no thread job"), Reduce motion 3 / 3;
- GUT Ormara 40 / 40 dva puta;
- **cijeli GUT 978 / 978 šest puta zaredom**, bez „t is null", „Invalid Task ID" i SCRIPT ERROR.

**Usput, nije dio ovog posla:** jednom je u cijelom GUT-u pao `test_journal_page_orphans` ›
`test_built_page_still_gets_its_scene` s „t is null". To je ista headless utrka (#518), ali u Journalu:
`JournalPage` učitava slike scene kroz BackgroundLoad u niti, a test dvaput zove `begin()` pa `finish()`.
Bina tu ne učestvuje. Na kodu kruga 10 je 6 od 6 čisto. Prijedlog za Journal: isti lijek kao #530 (headless
bez niti za slike scene). Za kapiju 1.1: ova grana skida utrku bine (#530), a ova u Journalu ostaje, pa GUT u
`release-check` i dalje može rijetko pasti na „t is null" u `test_journal_page_orphans`. Tada treba ponoviti
kapiju.

## Review krug 11: N-77 (#531)

Review (krug 11, na `f8afef8`) je potvrdio da su N-75 i N-76 zatvoreni i da je otkazivanje sigurno, i našao
N-77. To je isti kasni prozor koji je GUT već uhvatio poslije kruga 10 (`6a115bd`).

**Problem:** priprema susjeda B upiše `_rows`, `_sky` / `_back` / `_front` i obuče Pipa (`_ensure_actor` →
`set_skin(B)`), pa 2–3 frejma gradi poglede Pipa, a tek onda postavi `_ready_key = B`. Kad igrač u tom
prozoru tapne ‹ na A, `prepare(A)` vidi spreman A, zaustavi pripremu i izađe, a `_apply_ready(A)` stavi
dijelove od A preko slika i Pipa od B. Tako i ostane. Test iz kruga 10 je išao nazad poslije 1 frejma, pa
ovo nije vidio.

**Ispravka:**
- `6a115bd`: spremna bina pamti svoje slike i redove (`_ready_art`), a povratak ih vrati zajedno sa skinom Pipa;
- krug 11: vraća se na **svakom** povratku na spreman skin, a ne samo dok priprema teče. Tako ni priprema
  prekinuta drugim putem (bina izađe iz stabla usred pripreme) ne ostavi tuđe slike. Kad je na bini već
  spreman skin, `_restore_ready()` ne radi ništa.

Reviewov prijedlog je bio `_display_key` i nova priprema iz keša. Ovo je isti ishod bez nove pripreme: slike
spremnog skina su već u memoriji, pa se samo vrate.

**Testovi** (stari kod mora pasti):

| Test | `f8afef8` | `6a115bd` | Novi |
|---|---|---|---|
| `test_back_to_the_ready_skin_after_the_neighbour_dressed_the_pip` (nazad tek kad je `actor.skin == b`) | pada | prolazi | prolazi |
| `test_the_ready_skin_comes_back_after_a_prep_stopped_by_leaving_the_tree` | pada | pada | prolazi |
| `test_look_stage_release` ukupno (5) | 3 / 5 | 4 / 5 | 5 / 5 |

Svi testovi bine na novom kodu: 15 / 15.

**A/B sa 8 tapova u prozoru, krug 11** (`9109b96` → novi kod, ista sonda):

| Razmak tapova | Looks: stari → novi (ms) | Ormar: stari → novi (ms) |
|---|---|---|
| 0 ms, svih 8 u istom frejmu (2 kruga) | 469, 364 → 135, 144 | 281, 225 → 173, 384 |
| 30 ms (1 krug) | 177 → 276 | 130 → 130 |

- Zajedno s krugom 10 (5 krugova na 0 ms) medijan za Looks je ~350 → ~144 ms, a za Ormar ~225 → ~149 ms.
  Jedno mjerenje u Ormaru (384 ms) ima frejm od 350 ms, pa je to zastoj mašine, a ne bina.
- Na 30 ms (4 kruga ukupno) Looks ima 111–221 ms na starom i 159–276 ms na novom kodu. Razlika nije sigurna
  (raspon je veći od nje), ali novi kod ima jednu moguću cijenu: kad zadnji posao čeka posao koji već radi,
  novi posao krene tek na sljedećem frejmu (pumpa), a stari je mutex pustio odmah. To je najviše jedan
  frejm. Na telefonu, gdje se tapovi preklapaju s poslovima, to je mnogo manje od uštede. Ako zatreba,
  sljedeći korak je otkazivanje i između slika (posao u niti provjeri `Semaphore.try_wait()` prije svake
  slike), pa otkazan posao koji radi završi ranije.
- Atlas Pipa nijednom nije rađen na glavnom threadu (`main_raster = 0`), a bina je uvijek sa zadnjim skinom
  (`right_art = true`).

**Smokeovi i GUT na kodu kruga 11:**
- testovi bine 15 / 15;
- u prozoru (`opengl3`, van ekrana, put s niti) `looks_wardrobe_stage_parts_smoke`, `wardrobe_smoke`,
  `wardrobe_touch_smoke` po 3 puta: **9 / 9 OK**, bez „t is null";
- GUT Ormara 40 / 40 dva puta;
- **cijeli GUT 979 / 979 tri puta zaredom** (koordinator: 3 puta zbog RAM-a), bez „t is null", „Invalid Task ID"
  i SCRIPT ERROR. Cijeli GUT je išao paralelno sa smokeovima u prozoru (dva Godota, svaki sa svojim APPDATA).


## Reduce motion

- Sheet: trajanja idu kroz `UiMotion.dur` (ShopSheet, ~55 %). Povratak poslije kratkog povlačenja je odmah.
- Bina: stvari se mijenjaju bez pretapanja. Trail bina **ne smjenjuje ukrase sama**: stoji prvi uključeni, a redovi pokazuju sve. Prekidač skoči bez klizanja.
- Pokret ukrasa na tap ostaje, jer je to odgovor na radnju (isto pravilo kao `ItemPreview.play_decor`). Pritisak kartice (0,97 / 0,08 s) je isti kao svuda (UiMotion O7).

## Testovi

**GUT:** cijeli paket je **962 / 962** na konačnom kodu (poslije spajanja integracije `d370cae`, svjež import, bez SCRIPT ERROR). Prije spajanja integracije: 930 / 930 (Trail v2 uvezan), a prije Trail v2: 899 / 899. Četiri fajla Ormara imaju 40 testova. Novi testovi:

- `test_wardrobe_layout.gd` (12):
  - prva kategorija;
  - samo tvoje + osnovna, Trail bez osnovne;
  - broj u Shopu = ono što nemaš;
  - izbačeni ukrasi (Trail v2 `retired`) nisu u listi;
  - 3 kolone popune 1032;
  - izlog ima omjer pečene slike;
  - bina i ≥ 1,5 red na 1633 / 1840 / 2113 / 2400;
  - tekstovi;
  - meni stane bez Filtera;
  - Pip stane u nisku binu (425 / 560), a na visokoj je iste veličine kao u Looksu; pop-up Looksa je nepromijenjen.
- `test_wardrobe_tap_wear.gd` (14):
  - tap obuče odmah, a save je „uskoro";
  - zatvaranje ništa ne mijenja;
  - nema zaključanih kartica, samo link;
  - Classic skida izgled;
  - isti tap ne mijenja ništa;
  - promjena izvana (Q-04);
  - pauza snima (Q-13);
  - kategorija s linka;
  - NEW ostaje do zatvaranja;
  - raspored na 16:9 i 20:9;
  - ostaje samo zadnja poruka;
  - skriven Pip gradi novi skin tek kad se pokaže, a vidljiv ne gradi atlas u frejmu tapa.
- `test_wardrobe_trail_toggle.gd` (9), na pravom GameStateu (Trail v2):
  - red po tvom ukrasu;
  - više uključenih, a broj je isti na pilulici, bini i u zaglavlju; save „uskoro";
  - bina miješa bez ponavljanja;
  - tuđi ukras se ne uključuje;
  - promjena izvana (isti `set_trail_enabled` kao Looks);
  - tap na drugu kategoriju ne gasi uključene ukrase;
  - sezonski ukras (pravi, Frost Orchard) kaže gdje se vidi;
  - izbačeni ukras nema red ni kad ga stari save ima;
  - Reduce motion: bina miruje i pokazuje zadnji uključeni ukras.
- `test_wardrobe_close_save.gd` ostaje (F3: save na tap je „uskoro", a pauza i izlaz snimaju odmah).

**Mutacijska proba Trail prekidača** (koordinator, 2. 1. 2027): tri kvara, svaki sam, pa cijeli GUT na
scratch saveu. Fajl je poslije svakog kvara vraćen i provjeren po hashu.

| Kvar | Gdje | Padnu testovi |
|---|---|---|
| Prekidač ne može ugasiti ukras (`set_trail_enabled(id, true)`) | `wardrobe_trail.gd` | 2: `several_on_at_once…`, `reduce_motion_keeps_the_stage_still` |
| Ormar vidi samo jedan uključen ukras (kao prije Trail v2) | `wardrobe_trail.gd` | 4: + `stage_mixes…`, `wearing_another_look_keeps_every_decor_on` |
| Redovi ne prate stanje (`row.set_on(false)`) | `wardrobe_sheet.gd` | 3: `several_on_at_once…`, `change_from_elsewhere_shows_up`, `seasonal_decor_says_where_it_shows` |
| Bez kvara | — | 0 (962 / 962) |

**Smokeovi** (jedan po jedan, APPDATA kopija, `--audio-driver Dummy`, SCRIPT ERROR se računa kao pad).

- **Konačni kod** (grana poslije `ed192fd`, krug „g", 2. 1. 2027), 16 / 17 OK:
  - Ormar: `wardrobe_smoke`, `wardrobe_touch_smoke`, `wardrobe_shop_link_smoke`, `looks_wardrobe_q04_smoke`;
  - Trail v2: `looks_trail_switch_smoke`, `run_trail_decor_smoke`, `trail_refund_notice_smoke`;
  - Looks / Shop / Pip: `looks_review_fixes_smoke`, `shop_looks_v3_smoke`, `look_sheet_smoke`, `premium_pip_smoke`;
  - ostalo: `meta_hub_flow_smoke`, `notify_dots_smoke`, `iap_off_smoke`, `qa_fixes_smoke`;
  - **`looks_no_dead_tap_smoke` pada** („X did not close the pop-up", samo miš, samo korak „tap na prozor kartice"). To nije Ormar: pada i na U2 grani `ea1dd5e` i na integraciji `d370cae` (nalaz integracije u zajedničkim bilješkama, `looks-no-dead-tap-x-pad.md`). Smoke poslije tapa čeka fiksno 0,45 s, a pop-up Looksa pod opterećenjem (16–29 FPS, `SheetSlide` korak najviše 1/30 s) još klizi nagore, pa klik promaši X i pogodi binu. Na mirnom laptopu prolazi (krug „d", prije spajanja integracije, bio je OK). Popravka pripada U0a / U2 (čekati `is_fully_open`), ne Ormaru.
- Poslije popravki bine i tapa:
  - `wardrobe_smoke`, `wardrobe_touch_smoke`;
  - `look_sheet_smoke`, `shop_looks_v3_smoke`;
  - `premium_pip_smoke`, `pip_rig_smoke`;
  - `run_basket_back_smoke`, `hub_prewarm_smoke`.
- Krug prije toga:
  - `wardrobe_shop_link_smoke`, `qa_fixes_smoke`;
  - `looks_wardrobe_q04_smoke`, `looks_no_dead_tap_smoke`;
  - `reduce_motion_smoke`, `back_button_smoke`;
  - `iap_off_smoke`, `notify_dots_smoke`, `text_clip_audit_smoke`.

**Nizak telefon (16:9):** headless smokeovi rade na osnovnoj veličini projekta, 1080 × 1920, a to je baš 16:9, najniži telefon. Zato su `wardrobe_smoke`, `wardrobe_touch_smoke` (pravi prst) i `wardrobe_shop_link_smoke` iz kruga „g" provjera konačnog koda na 16:9: sheet od vrha stranice, meni stane, bina ~425, ≥ 1,5 red, tap, skrol, Trail red, zatvaranje. GUT `test_short_stage_keeps_pip_inside` i `test_wardrobe_tap_wear` (raspored 16:9 i 20:9) provjeravaju isto bez prozora.

**Poslije popravke bine** (2. 1. 2027):

- Konačni kod `b2a643c` (N-73, N-74):
  - GUT **972 / 972 šest puta zaredom**, bez „t is null" i „Invalid Task ID".
  - Smokeovi, krug „m", **14 / 14 OK**: novi `looks_wardrobe_stage_parts_smoke` i svih 13 iz kruga „k".
  - Reduce motion krug `rm5`: 3 / 3 OK.
  - Matrica `matrix9`, 6 omjera: 0 problema rasporeda. Na slikama je Frost Pip na bini s pahuljama, a na
    Trail bini sezonski Scarecrow.
  - Sonda u prozoru (zatvaranje na 2 s): bina Ormara 325 / 353 ms, pop-up Looksa 297 / 232 ms.
- `8354726` (PriorityLoad jedan po jedan, headless kroz BackgroundLoad):
  - GUT **968 / 968 dva puta**, Ormar 40 / 40 četiri puta, loader 6 / 6 dva puta. Nijednom SCRIPT ERROR ni
    „Parameter "t" is null" (#518).
  - Smokeovi, krug „k", **13 / 13 OK**: `wardrobe_smoke`, `wardrobe_touch_smoke`, `wardrobe_shop_link_smoke`,
    `looks_wardrobe_q04_smoke`, `look_sheet_smoke`, `shop_looks_v3_smoke`, `looks_trail_switch_smoke`,
    `looks_review_fixes_smoke`, `premium_pip_smoke`, `low_ram_atlas_smoke`, `hub_prewarm_smoke`,
    `back_button_smoke` i `looks_no_dead_tap_smoke`.
  - Sonda u prozoru: bina Ormara spremna za 230 / 255 ms, pop-up Looksa za 290 / 232 ms.
- Na `12d4101` (prva verzija, posao s niti i u headless modu):
  - Smokeovi, krugovi „h" i „i": 13 / 13, pa 13 / 13.
  - **Reduce motion** krug (Reduce motion uključen u scratch saveu): `wardrobe_smoke`, `wardrobe_touch_smoke`,
    `reduce_motion_smoke`: 3 / 3 OK, dva puta (`rm2`, `rm3`). Isti krug je prošao i prije popravke bine.
  - Matrica `matrix6` i `matrix7`, 6 omjera: 0 problema rasporeda. Pip je na bini na svim omjerima: na 16:9
    je cijeli, s oblačićem „Tap Pip!" sa strane. Trail bina pokazuje sezonski Scarecrow, a red kaže
    „On · Country Bloom runs".
  - GUT je tu povremeno padao (#518), zato `8354726`.
- Serija prewarma s popravkom i bez nje nije ponovljena na konačnom kodu. Ponovljena sonda (4 mjerenja)
  daje bine za 0,23–0,35 s, a run scenu gotovu 1,8–3,1 s poslije otvaranja, isti raspon kao ranije.

**Matrica ekrana** (`scripts/dev/wardrobe_matrix_capture.gd`, prozor van ekrana): 6 omjera (16:9, 19,5:9, 20:9, 21:9, tablet 16:10 i 4:3), po 6 slika (Pip, Pip skrolan, Meadow, Album, Trail, novi igrač). Svaka slika ima provjeru rasporeda (sheet 24 ispod vrha, mreža završava na stranici, ≥ 1,5 red): 0 problema u svakom krugu. Provjera rasporeda ne vidi šta je na bini: praznu Pip binu (§ Bina čeka učitavanje) je našao tek pregled slika.

Prvi krug matrice je našao 4 greške koje brojevi nisu vidjeli, i sve su ispravljene:
- Pip i snijeg iznad bine na 16:9 i 20:9 (#502);
- Album na 16:9 (#504);
- druga poruka iza donje trake (#504);
- „Tap Pip!" na ivici bine.

- `wardrobe_smoke` je prepisan:
  - mjere: sheet od vrha stranice, X, meni stane, bina, 1,5 red;
  - svaka kategorija: samo tvoje, jedna osnovna, najviše jedan link, nijedna cijena;
  - tap = obuci i Pip na polju u Blossomu;
  - X, veo, povlačenje i Back;
  - poruka u Ormaru i nijedna druga na polju;
  - Meadow „Hold to compare";
  - Album okvir;
  - Trail red s prekidačem;
  - 9 kategorija iz demo kataloga i demoN 1 / 5 / 30.
- Novi `wardrobe_touch_smoke`, pravi prst (`TouchDrive.phone`: dodir kroz `Input`, kao Android, s emuliranim mišem):
  - pločica Looks;
  - skrol preko kartice ne oblači;
  - tap obuče;
  - swipe ne mijenja stranicu huba;
  - pilula Meadow i Hold to compare;
  - Trail red uključi i isključi;
  - povlačenje zaglavlja i tap na veo zatvaraju.
- `wardrobe_shop_link_smoke`: „+N more" vodi u Shop › Looks na istu kategoriju (Pip i Meadow), a „Wardrobe" iz Looksa vraća na nju.
- Prilagođeni su `premium_pip_smoke`, `iap_off_smoke`, `notify_dots_smoke` i `qa_fixes_smoke` (Q-09 je sada meni kategorija). Snimci i sonde koji su zvali stari API su također prilagođeni: `fps_spike_probe`, `wardrobe_capture`, `notify_dots_capture`, `hidden_work_probe` i `ui_redesign_capture`.

## FPS A/B

`scripts/dev/wardrobe_ab_bench.gd` pokreće iste korake na starom (`c698f77`, kopija u scratch folderu) i novom Ormaru, samo kroz API koji imaju oba. Rezultat je headless, dakle CPU, u ms.

Prvi krugovi (laptop je dijelio RAM s Dockerom):

| Mjera (ms, prosjek 4 ponavljanja) | Stari Ormar | Novi, prije popravke tapa | Novi, `6efafcb` |
|---|---|---|---|
| Otvaranje (poziv) | 17,0 / 6,5 | 19,4 / 17,0 | 46,6 / 11,4 |
| Zatvaranje (poziv) | 93 / 53 | 1,0 / 0,9 | 1,1 / 4,2 |
| Promjena kategorije | 23,4 / 18,1 | 37,1 / 24,7 | 26,2 / 18,6 |
| Tap na karticu (poziv) | 15 / 7 | 136 / 141 | 30,1 / 21,2 |
| Tap, prvi frejm | 7 / 5,4 | 27 / 24 | 7,7 / 4,2 |
| Mirovanje, frejm | 8,5 / 7,3 | 8,1 / 7,8 | 9,5 / 6,9 |
| Skrol, frejm | 7,2 / 6,8 | 7,1 / 7,4 | 7,4 / 6,7 |

Dva kruga po stupcu. Na primjer, otvaranje 46,6 u prvom krugu ima jedno ponavljanje od 99 ms, a u drugom je 11,4.

**Konačni kod, stari i novi naizmjenično** (krugovi 9 i 10 oko 04:20, krug 11 na `12d4101` oko 05:38,
2. 1. 2027). U krugovima 9 i 10 laptop je bio pun: mirovanje polja prije Ormara je 29 / 11 ms kod starog i
14 / 12 ms kod novog (inače ~7,6). U krugu 11 je bio mirniji (10 / 7). Zato se porede krugovi istog vremena,
ne s tabelom iznad:

| Mjera (ms, prosjek 4 ponavljanja) | Stari Ormar (9 / 10 / 11) | Novi, konačni kod (9 / 10 / 11) |
|---|---|---|
| Otvaranje (poziv) | 85,9 / 13,0 / 7,4 | 30,0 / 34,9 / 15,8 |
| Zatvaranje (poziv) | 169,6 / 110,0 / 73,9 | 1,2 / 1,3 / 4,1 |
| Promjena kategorije | 26,1 / 24,3 / 20,4 | 29,5 / 28,1 / 24,0 |
| Tap na karticu (poziv) | 31,9 / 14,4 / 7,2 | 51,6 / 78,4 / 24,7 |
| Tap, prvi frejm | 7,4 / 7,6 / 5,4 | 13,4 / 13,5 / 12,0 |
| **Tap + zatvaranje** | **201 / 124 / 81** | **53 / 80 / 29** |
| Mirovanje, frejm | 14,1 / 10,0 / 7,1 | 8,0 / 10,4 / 7,6 |
| Skrol, frejm | 12,0 / 10,5 / 6,8 | 8,7 / 11,7 / 8,1 |

Krugovi 5–8 (konačni kod prije popravke bine, isti pun laptop) daju tap 34–93 ms. Tap pod ovim opterećenjem
jako skače, pa je mjeren i finije:

- Sonda tapa, naizmjenično s popravkom bine i bez nje (fajl bine vraćen iz gita, pa provjeren po hashu),
  po 3 kruga: `_refresh_stage` medijan **11,5 ms s popravkom / 11,9 ms bez**. Cijeli tap: medijan
  **26 ms / 54 ms**. Popravka bine dakle ne košta tap. Jedan raniji krug od ~17 ms je bio šum.
- Najsporiji slušalac `cosmetics_changed` je i dalje Pip na polju (5–8 ms), kao poslije #503.

Šta brojevi znače:

- Stari Ormar je na tap samo birao, a oblačio je na zatvaranju (53–170 ms). Novi oblači na tap, a zatvaranje
  je ~1 ms. Zato se poredi zbir tap + zatvaranje.
- Sonda `scripts/dev/wardrobe_tap_probe.gd` mjeri svakog slušaoca `cosmetics_changed` posebno. Ona je
  našla odakle je tap prije popravke bio 136 ms: skriveni Shop je osvježavao sve (50–65 ms), skriveni Pip
  rigovi 3–6 ms svaki, a vidljiv Pip na polju ispod Ormara je pri prvom oblačenju skina pravio atlas u
  frejmu tapa (200–300 ms). Poslije popravke (#503) je najsporiji slušalac ~6 ms.
- Mirovanje i skrol su isti ili bolji nego kod starog: nova bina je veća, ali miruje kad se ne dira, a
  kartice su pečene slike iz U2.

## Za katalog

Dodano u `greske-katalog.md` (#495–#504):

- #495 `bind()` dodaje argumente **poslije** argumenata signala;
- #496 PopupToast u testu: tekst pilule je providan prvi frejm;
- #497 UiWardrobe → GameState ruši `-s` smokeove (ponovo #250): pravila sa stanjem su u `WardrobeRules`;
- #498 ShopSheet panel je 64 px viši od `sheet_h` (namjerno, zaobljenje ispod ekrana);
- #499 `FieldWardrobeButton` sluša samo miš: prst u smokeu ide kroz `TouchDrive.phone`;
- #500 link „Wardrobe" iz Looksa preko huba nije slao kategoriju;
- #501 LookStagePip priprema poslije izlaska iz stabla daje `get_tree()` null;
- #502 bina iz Looksa u širokom i niskom okviru izlazi iznad sebe;
- #503 „obuci na tap" plaća sve slušaoce u frejmu tapa;
- #504 fiksni pikseli u okviru promjenljive visine (Album, poruke).

Poslije reviewa i matrice na konačnom kodu (#517–#520 i #523–#524, brojevi od koordinatora):

- #517 slike bine čekaju u redu pozadinskog učitavanja iza prewarma run scene (prazna Pip bina ~3,4 s);
- #518 headless (dummy) renderer: teksture iz više niti odjednom daju „Parameter "t" is null";
- #519 provjera rasporeda u matrici ne vidi šta je na bini;
- #520 test preko lažnog API-ja prolazi i kad se pravi prekidač pokvari (mutacijska proba);
- #523 `is_done()` pita pool za posao koji je drugi `start()` već sačekao (N-73);
- #524 dvije bine dijele statički keš atlasa, a „spreman" ima svaka svoj (N-74).

Review krug 10 i 11 (ulazi u 1.1; #525 i #526 su na integraciji):

- #527 napuštene pripreme bine drže niti poola i red (N-75);
- #528 LowRamMode: zatvorena bina pušta samo rječnike, a teksture ostaju (N-76);
- #529 › pa odmah ‹ nazad na spreman skin: priprema susjeda prepiše binu;
- #530 headless kroz red BackgroundLoada i dalje daje „t is null" (1 od 14 punih GUT-ova);
- #531 › pa ‹ nazad kad je susjed već obukao Pipa: bina ostane s tuđom pozadinom i Pipom (N-77).

## Commitovi

Sve je na grani `claude/wardrobe-redesign`, nije pushano:

1. `afaa16b` — redizajn (varijanta A): sheet, meni, bina, tap = obuci, Trail šav, GUT.
2. `ccbb1b0` — smokeovi, pravi dodir, A/B bench i matrica ekrana.
3. `6efafcb` — popravke iz matrice i sonde tapa: `contain` na bini, Album, jedna poruka, cijena tapa (Shop, skriveni i vidljivi Pip).
4. `dd4cc6d` — izvještaj, `garderoba-plan` zatvoren, katalog #495–#504.
5. `51750fa` — spojen U2 @ `a9e79f6`; `6cf438e` — spojen Trail v2 @ `fcadea8`.
6. `5de836b` — pravi Trail API umjesto šava, testovi na pravom GameStateu, izbačeni i sezonski ukrasi.
7. `ed192fd` — spojena integracija @ `d370cae`.
8. `57e9bbf` — izvještaj s rezultatima na konačnom kodu (GUT 962 / 962, smokeovi 16 / 17, `looks_no_dead_tap` je U2 / U0a), plan i dizajn doc usklađeni s Trail v2.
9. `12d4101` — bina Looksa i Ormara: slike u poslu visokog prioriteta (`PriorityLoad`), test `test_priority_load` (#517).
10. `8354726` — PriorityLoad jedan po jedan, headless kroz BackgroundLoad (headless GUT pad, #518); sonde `wardrobe_stage_ready_probe.gd` i `priority_load_race_probe.gd`.
11. `3d8172e` — izvještaj: nalaz bine, mjerenje prewarma i prvog runa, #518, mutacijska proba, smokeovi, matrica i A/B; katalog #517–#520.
12. `b2a643c` — N-73 (`is_done` za već sačekan posao, `release_finished`) i N-74 (bina drži svoj atlas dijelova), testovi i smoke `looks_wardrobe_stage_parts_smoke`, `fps_spike_probe` na novom API-ju.
13. `47550ae` — izvještaj: N-73 / N-74, GUT 6 / 6, smokeovi 14 / 14, matrica; katalog #523 / #524.
14. `9109b96` — koji put radi gdje (telefon / prozor / headless) i zašto je „t is null" samo headless; smokeovi bine 3 × u prozoru; smoke ispisuje put.

Grana `claude/wardrobe-n75-n76` (ulazi u 1.1, od `9109b96`); `f8afef8` i `166c2ee` je pushao koordinator:

15. `f8afef8` — N-75 (red na glavnom threadu, `cancel()`, pumpa svaki frejm), N-76 (LowRam zatvorena bina pušta sve), #529, #530 (headless bez niti); testovi, smoke pod LowRam, sonda `stage_quick_steps_probe`.
16. `166c2ee` — izvještaj i katalog (tada #525–#528, sada #527–#530).
17. `6a115bd` — povratak na spreman skin vraća slike i Pipa (kasni slučaj, kasnije N-77 / #531), test kasnog povratka.
18. `fe384c5` — izvještaj: konačne provjere kruga 10, A/B u istom frejmu.
19. Krug 11: N-77 (#531) vraćanje na svakom povratku, test izlaska iz stabla, brojevi #527–#531 u kodu i testovima.
20. Ovaj izvještaj i katalog #527–#531.
