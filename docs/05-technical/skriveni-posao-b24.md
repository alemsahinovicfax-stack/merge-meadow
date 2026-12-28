---
type: tehnicko
status: aktivan
milestone: M8
tags: [tehnicko, performanse, fps, animacije, audit, build-24]
povezano:
  - fps-optimizacija-b24
  - reduce-motion-audit-b24
  - performanse
  - greske-katalog
  - _index
ai_sažetak: "Audit b24 krug 3 (2026-12-28): posao koji se vrti, a ne vidi se. Settings preko huba ispod sebe je vrtio i crtao cijelo polje: popravljeno (main 1,7 → 0,3 ms, GPU 9,0 → 2,3 ms po frejmu, slika ista piksel po piksel). StageHint je vrtio _process cijelu igru iako je skriven: popravljeno. Skriveni Pip rigovi i oblačić s poklonom su u FPS fajlovima, pa su samo zapisani. Curenja tweenova nema."
---

# Skriveni posao — audit build 24, krug 3 (2026-12-28)

Cilj: naći animacije, tweenove, čestice, shadere s `TIME` i `_process` / `_physics_process` koji rade dok se njihov ekran ne vidi, i curenje tweenova. Popravlja se samo ono gdje se slika na vidljivom ekranu ne mijenja. Grana `claude/reduce-motion-gaps-4ee6ea`. Roditelj: [[05-technical/_index|Tehničko]] · prethodni krugovi: [[05-technical/reduce-motion-audit-b24|reduce-motion-audit-b24]] · FPS grana: [[05-technical/fps-optimizacija-b24|fps-optimizacija-b24]] · lekcije: [[05-technical/godot/greske-katalog|greske-katalog]] #152, #153.

## Sažetak

| # | Nalaz | Fajl | Trošak prije → poslije (main = glavni thread, GPU = SubViewport 1080 × 1920) | Status |
|---|---|---|---|---|
| 1 | **Settings preko otvorenog polja**: neprozirni ekran preko cijelog huba, a ispod radi i crta se cijelo polje (njihanje cvijeća, ambijent, Pip, oblačić, kartica poklona, prsten korpe: 16 aktivnih čvorova) | `ui/settings_screen.gd` | A/B 3 kruga: main **1,82 / 1,54 / 1,71 → 0,30 / 0,28 / 0,33 ms**, GPU **9,06 / 8,87 / 9,02 → 2,38 / 2,34 / 2,32 ms** | popravljeno (#153) |
| 2 | **Settings preko Home karata** (isti uzrok) | `ui/settings_screen.gd` | main 0,47 / 0,53 / 0,47 → 0,29 / 0,29 / 0,34 ms, GPU 7,64 / 7,54 / 7,55 → 2,26 / 2,27 / 2,31 ms | popravljeno (#153) |
| 3 | **StageHint** (prsten oko Play, prva sesija) vrti `_process` cijelu igru iako je skriven | `ui/home_stage_hint.gd` | u šumu (Home 0,460 / 0,490 / 0,458 → 0,446 / 0,437 / 0,480 ms); svaki frejm jedan `_process` i jedno odgođeno crtanje | popravljeno (#152) |
| 4 | **Oblačić s poklonom** vrti `_process` dok je polje zatvoreno (sličan uzrok kao 3: sinhronizacija na `ENTER_TREE`, a Godot uključi `_process` tek na `READY`) | `ui/pip_gift_bubble.gd` (FPS) | dio od ~0,25 ms na Homeu (vidi 5) | zapisano → FPS sesija |
| 5 | **Pip rig (`UiPip`) u skrivenom sloju vrti AnimationPlayer**: PathPip (skriven LevelPath), TravelPip (skriven dok je polje otvoreno), Pip livade (zatvoreno polje), pregled u Ormaru poslije prvog otvaranja (+ `IdleDetail` tajmeri kartica) | `visual/ui_pip.gd` (FPS) | otvoreno polje (2 skrivena riga + StageHint): 0,006 ms; Home (Pip livade + oblačić + 2 riga + StageHint): 0,25 ms | zapisano → FPS sesija |
| 6 | **Ormar preko polja**: ispod sheeta radi dio polja (Pip, oblačić, 3 cvijeta) | `ui/wardrobe_sheet.gd` / `ui/season_field.gd` | 0,23 ms main + 0,17 ms GPU (na stablu s FPS izmjenama) | zapisano — djelimično pokriveno, mali dobitak |
| 7 | Journal: wobble petlja (`journal_claim_fx`) i u redovima van skrol liste | `ui/journal_claim_fx.gd` | tween između titraja samo čeka, `_wobble_at` izlazi kad red nije na ekranu: zanemarivo | već riješeno u kodu |
| 8 | Beskonačne petlje (`set_loops()`): 5 u igri | `merge_arena_controller`, `ui_home_field`, `run_bonus_fx`, `ui_run`, `journal_claim_fx` | ugase se kad ne trebaju ili stoje sa stranicom koja je van ekrana (`PROCESS_MODE_DISABLED`) | u redu |
| 9 | Curenje tweenova | — | broj tweenova stabilan u svih 10 stanja; `create_tween` nije ni u jednom `_process` | u redu |
| 10 | Stranice huba van ekrana, igra u pozadini | `meta_hub_controller`, Godot | stranice van ekrana su već `PROCESS_MODE_DISABLED`; na Androidu Godot ne vrti glavnu petlju dok je aplikacija pauzirana, a `AudioManager` pauzira zvuk | u redu |

Šum mjerenja je ~0,25 ms glavnog threada. Ispod toga su brojke orijentacione: nalazi 3–6 su svaki za sebe mali, a 1 i 2 su jasni i u svakom krugu.

## Kako je mjereno

- **Alat:** `game/scripts/dev/hidden_work_probe.gd` (novi). U 10 stanja huba (Arena, Camp, Journal na sredini liste, Shop · Looks na sredini, Home karte, otvoreno polje, Level Path, Ormar preko polja, Settings preko polja i preko Homea) nabroji svaki čvor koji radi (`_process`, `_physics_process`, AnimationPlayer, čestice, Timer, ponovno crtanje), a ne vidi se:
  - `hidden`: nije vidljiv u stablu;
  - `offscreen`: van ekrana;
  - `clipped`: van skrol liste;
  - `covered`: ispod neprozirnog prekrivača.

  Broji i tweenove koji stvarno napreduju (vrijeme raste), beskonačne petlje i rast broja tweenova kroz ~1 s. `MM_TWEEN_ATTR=1` pripisuje beskonačne petlje čvoru: gasi podstablo po podstablo, kao `fps_attrib_bench`.
- **Trošak** (`MM_MEASURE=1`): u istom procesu naizmjenično sa i bez tog posla (process DISABLED, za `covered` i bez crtanja), medijan blokova po 120 frejmova. Mjera „main" je ista kao u FPS grani: ms od početka frejma do `RenderingServer.frame_pre_draw`. GPU je `viewport_get_measured_render_time_gpu` SubViewporta.
- **Polazno stanje je stablo s FPS izmjenama**, da se ne broji dvaput ono što je FPS grana već popravila. 8 fajlova sa `claude/game-fps-opt-b656cb` je privremeno kopirano u radno stablo (bez commita, poslije vraćeno sa `git checkout`). Bez njih bi Ormar preko polja pokazao 1,96 ms, jer se tu cvijeće još crta svaki frejm, a to FPS grana već rješava.
- **A/B popravki** (`MM_MAIN=1`, skripta naizmjenično stavlja stari i novi fajl): 3 kruga (stari → novi, novi → stari, stari → novi), 5 blokova po 120 frejmova po stanju.
- **Uslovi:** HP laptop, AMD iGPU, GL Compatibility; Godot van ekrana (`--position -12000,-12000`), `--audio-driver Dummy`, `APPDATA` na kopiji vlasnikovog savea, Reduce motion isključen (kao igrač bez RM). Istovremeno su radile još ~3 sesije.

## Popravke

### 1. Settings preko huba (`settings_screen.gd`, #153)

- **Uzrok:** Settings je pun ekran s neprozirnom pozadinom (`PAGE_BG`, alfa 1), dijete huba, z 200. Ispod njega je hub radio sve što radi i bez njega, i sve je crtao: na otvorenom polju 16 aktivnih čvorova i ~6,7 ms GPU-a za sliku koju niko ne vidi.
- **Izmjena:** kad je ekran **potpuno** gore (kraj ulaznog tweena: `position.y == 0`, `modulate.a == 1`, isto i za Reduce motion fade), braća ispod njega u hubu stoje:
  - **koja:** samo CanvasItem čvorovi koji su prije Settingsa u stablu, vidljivi, bez `top_level` i s nižim z (sada su to `Background`, `RootVBox` i `HarvestBurst`);
  - **ne vrte se:** `process_mode = DISABLED`, pa tweenovi, AnimationPlayeri, tajmeri i `_process` ostaju na istoj fazi;
  - **ne crtaju se:** samo u RenderingServeru (`canvas_item_set_visible`), pa se `visible` i `VISIBILITY_CHANGED` ne mijenjaju i nijedna logika „skriven / prikazan" se ne okida.

  `close()` sve vrati **prije** izlaznog slidea, a i izlazak iz stabla. Polje se zato nastavi tačno gdje je stalo. Ne dira se: CanvasLayer (vodič, layer 95, iznad Settingsa), sve što je dodano poslije Settingsa (iznad njega) i zvuk sound-only Settingsa u runu. Sav zvuk ide kroz autoload `AudioManager`, pa pauza stranica ne utiče na zvuk.
- **Brojevi:** tabela gore, nalazi 1 i 2.
- **Slika:** `hidden_work_probe` uslika SubViewport dok je Settings gore, pokriveno ↔ otkriveno ↔ pokriveno, u istom frejmu stanja: **0 / 255, 0 piksela razlike** (preko polja i preko Homea). Najveći apsolutni z ispod je 120 (Settings 200), pa ništa ispod ne crta preko njega. Pri zatvaranju se `process_mode` svih braće vraća (`RESTORE … ok`).
- **Test:** `settings_cover_smoke` (novi), sa i bez Reduce motiona:
  - dok Settings ulazi, ispod sve radi;
  - kad je gore, probni čvor u `RootVBox` ne broji frejmove i njegov tween ne napreduje ni za 0,5 s;
  - `close()` odmah vrati stanje;
  - tween nastavi od iste faze: skok je tačno zbir delta frejmova poslije `close()`, bez 0,5 s provedenih pod ekranom.

  RM prolaz ide prvi, jer se Reduce motion u igri mijenja samo dok je Settings otvoren. RM ulaz (fade na mjestu) nikad ne dolazi poslije punog izlaza, koji ostavi ekran na y 1920.

  **Snaga testa:** smoke pada na oba mutanta:
  - `_cover_below` broji braću, ali ih ne pauzira → 8 grešaka (ticker 35 / 12 frejmova, tween +0,50 / +0,44 s, skok faze);
  - stari StageHint → „hidden StageHint still runs _process".

  Prolazi i sa `-FrameDelayMs 80` (spori frejmovi).

### 2. StageHint (`home_stage_hint.gd`, #152)

- **Uzrok:** hint je u sceni `visible = false` i gasi `_process` u `_init`, a pali ga samo `NOTIFICATION_VISIBILITY_CHANGED`. Godot sam uključi `_process` prije `_ready` (skripta ga ima), a vidljivost se kod igrača koji je prošao tutorijal nikad ne promijeni, pa se notifikacija ne pošalje. Hint se zato vrtio svaki frejm cijelu igru, na svakoj stranici huba. Crtanje nije bilo skupo, jer skriven čvor ne crta, ali poziv `_process` i odgođeni `queue_redraw` su išli svaki frejm.
- **Izmjena:** ista provjera (`_sync_process`: vidljiv u stablu i bez Reduce motiona) i u `_ready`. Ponašanje vidljivog hinta je isto.
- **Test:** `settings_cover_smoke`: skriven ne vrti, vidljiv vrti, ponovo skriven staje.

### 3. `reduce_motion_smoke`: tolerancija vremena (moj smoke iz kruga 1)

- **Simptom:** pod punim CPU-om je pao na „wardrobe close should take ~55 % of 0.28 s … (took 0.202 s)", bez izmjene u Ormaru.
- **Uzrok:** tween završi u frejmu k (poslije signala `process_frame`), a smoke to vidi tek u frejmu k+1. Tolerancija je za delta(k) imala fiksnih 0,02 s, a pod opterećenjem frejm traje 40+ ms (isti obrazac kao #115).
- **Izmjena:** provjera je sada `t − delta(k+1) − delta(k) > trajanje + 0,02`. To je tačna granica, pa neskraćen prelaz i dalje pada, kao i prije pri normalnim frejmovima. Prolazi i sa `-FrameDelayMs 80`.

## Zapisano, nije mijenjano (FPS fajlovi ili promjena izgleda)

1. **`pip_gift_bubble.gd` (FPS):** `_notification` sinhronizuje `_process` na `NOTIFICATION_ENTER_TREE`, a to stiže **prije** `NOTIFICATION_READY`, gdje Godot sam uključi `_process`. `_process` oblačića ne provjerava vidljivost, pa se vrti dok je Pip livade skriven (zatvoreno polje): proba ga vidi u stanju Home karte. Popravka u jednom redu je dodati `NOTIFICATION_READY` u uslov (`what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_READY`). `home_gift_card.gd` ima isti `_notification`, ali njegov `_process` prvo provjeri `_sways()` i sam se ugasi, pa nije pogođen.
2. **`ui_pip.gd` (FPS): skriven rig vrti AnimationPlayer** (body / overlay / skin_layer) i `IdleDetail` tajmer. Mjesto popravke je UiPip: na `VISIBILITY_CHANGED` (i `READY`) staviti AnimationPlayere i tajmer u `process_mode = DISABLED` dok `is_visible_in_tree()` nije tačno, i vratiti ih kad jeste. Tako petlja nastavi s iste faze.
   - **Pažnja:** jednokratni klip koji je u toku kad se rig sakrije (npr. `stage_hop` u Ormaru, skok Pipa na Level Pathu) bi se nastavio pri sljedećem prikazu, a sada se završi nevidljivo. Zato ga prije pauze treba dovesti do kraja (seek na kraj), ili pauzirati samo loop klipove.
   - Trošak je mali: 2 skrivena riga na otvorenom polju su 0,006 ms. Zato ovo nije hitno.
   - Iz vlasnika riga (LevelPath, TravelPip, Pip livade, Ormar) to nije rađeno, jer bi pauza cijelog podstabla odgodila i jednokratne animacije: npr. pop-in oblačića bi se pustio tek kad se polje otvori, a to bi igrač sada vidio.
3. **Ormar preko polja (0,23 ms + 0,17 ms GPU):** sheet pokriva samo donji dio polja, a gornji se vidi. Pauza dijela polja ispod sheeta bi tražila praćenje šta je tačno pokriveno (Pip šeta). Ne isplati se za ovaj dobitak.

## Šta je pregledano, a u redu je

- **Statički:** svih 45 skripti igre (bez `dev/`) s `_process` / `_physics_process`, petljama (`set_loops`) ili `TIME` u shaderu. Sedam skripti gasi `_process` u `_init`, a nemaju `_ready` (`run_endless_chip`, `run_endless_fx`, `run_finish_gate`, `run_gust_fx`, `run_level_intro`, `endless_button_face`, `journal_claim_fx`). Sve se same ugase prvog frejma, uz komentar „Godot sam uključi _process kad čvor uđe u stablo". Isti problem imaju samo StageHint (popravljeno) i `pip_gift_bubble.gd` iz tačke 1.
- **Shaderi s `TIME`** (`notify_dot`, `journal_claim_fx`, `season_field_flower`, `ui_camp`, `run_progress_rail`): skriven ili odsječen CanvasItem se ne crta, pa ni shader ne radi. Ispod Settingsa se sada ne crtaju ni oni.
- **Arena, Camp, Journal, Shop:** nema skrivenog posla, osim jednog `IdleDetail` tajmera kartice van skrol liste u Shopu (zanemarivo).

## Povezano

- [[05-technical/_index|← Tehničko]]
- [[05-technical/fps-optimizacija-b24|fps-optimizacija-b24]] — mjera „main", alati `fps_attrib_bench` / `perf_suite_bench`
- [[05-technical/reduce-motion-audit-b24|reduce-motion-audit-b24]] — krugovi 1 i 2
- [[05-technical/godot/greske-katalog|greske-katalog]] — #152, #153
