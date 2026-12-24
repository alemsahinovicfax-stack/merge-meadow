---
type: dizajn
status: aktivan
milestone: M8
tags: [build-22, boost, arena, auto-merge]
povezano: [plan-build-22a, scope-i-granice, design-pillars, CHECKPOINT]
ai_sažetak: "Četvrti sezonski boost „Auto Merge“ (staza `automerge`): svakih 8 / 6 / 4 / 2 s sam spoji jedan nasumičan par istih sjemenki u Areni. Pravila 1–9 su specifikacija za bug sesiju."
---

# Boost „Auto Merge“ — dizajn i specifikacija

> Vlasnikov direktan zahtjev (2026-12-22). Grana `claude/boost-auto-merge`, poseban worktree.
> **Vlasnik 2026-12-23:** ide u **build 22** („Neka ide odmah u sljedeći build sa svim ostalim, ne želim da čekam“). Prihvatio je i da auto spoj ne broji combo i cijenu nivoa 4 (5 × ★3 + 800 coina). Grana `claude/frosty-mayer-99740b` (boost + 5 ispravki iz bug-hunta) spojena je u master 2026-12-23.
> Izvještaj za vlasnika: [[boost-auto-merge-izvjestaj]]. Bug-hunt (5 grešaka, ispravljene): [[boost-auto-merge-bugovi]].

## 1. Ukratko

| | |
|---|---|
| Ime za igrača | **Auto Merge** |
| Id staze (kod, save) | `automerge` |
| Opis na kartici | „Merges a matching pair for you“ |
| Red efekta na kartici | `Timer  Off → 8s`, `Timer 8s → 6s`, … na max `Timer 2s` |
| Ikona | `game/assets/ui/arena/icon_auto_merge.svg` — dvije sjemenke u vrtlogu dvije strelice (isti ink `#2D3436`, sjeme `#F2D39B`, listići `#A8E6CF` kao `icon_seed.svg`); podloga kartice `#DCF0F0` (svijetla „povjetarac“ tirkizna, daleko od plave / ljubičaste / zlatne rariteta) |
| Gdje se kupuje | Home → polje sezone → Boosts sheet, 4. kartica (ispod Twin Seeds) |
| Po sezoni | da, kao Magnet / Loot / Twin (`season_upgrades[sid].automerge`) |
| Djeluje | samo u Areni, u sezoni koja je aktivna (`active_season_id`) |

### Interval po nivou (vlasnik)

| Nivo | 0 | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|
| Interval | isključeno | 8 s | 6 s | 4 s | 2 s |

Kod: `UiCamp.AUTO_MERGE_SEC = [0, 8, 6, 4, 2]`, `UiCamp.auto_merge_interval(level)`.

### Cijena (isti šablon kao ostale staze)

| Prelaz | Cvijet | Coini |
|---|---|---|
| 0 → 1 | 5 × prvi ★2 cvijet sezone | 100 |
| 1 → 2 | 10 × drugi ★2 cvijet | 250 |
| 2 → 3 | 2 × ★3 cvijet | 500 |
| 3 → 4 | 5 × ★3 cvijet | 800 |

`UiCamp.upgrade_flower_cost(level)`, `UiCamp.upgrade_coin_cost(level)`, `GameState.upgrade_flower_type(season_id, level)` — bez posebnog koda za novu stazu.

## 2. Kako izgleda (normalno)

Jedan „auto spoj“ traje **0,32–0,55 s** (duži let za dalji par: `0,32 + udaljenost / 2400`, najviše 0,55 s):

1. **Početak:** obje sjemenke dobiju mint prsten „par“ (isti prsten koji Magnet daje partneru dok vučeš) i mekan zvuk povjetarca `auto_merge` (sintetizovan, kategorija `soft`).
2. **Let:** obje kliznu jedna prema drugoj, prema **tački susreta** (sredina para, izbačena iz zona korpe i Pipa). Putanja je blagi luk u obliku slova S — svaka sjemenka na svoju stranu, visina luka 18 % udaljenosti, najviše 48 px — pa par izgleda kao da ga vrtlog spaja. Tokom leta sjemenka naraste do 1,06× pa se vrati (ease in-out).
3. **Spoj:** na tački susreta isti završetak kao ručni spoj — `play_merge_pop` i zvuk `merge` za T2, a za T3 isti „T3 trenutak“ (prsten, cvijet leti u ugao, `merge_t3`, vibracija, Nibbs zaleđen 1 s, Pip reaguje). Uz to mali **vrtlog** na mjestu spoja: dva luka (radijus 46 → 104 px, okret za četvrt kruga, 0,32 s) — bijeli luk na mint rubu `#7FC9AC` i blagoj ink sjeni, pa se vidi i na svijetloj travi i na tamnoj sjemenki; izblijedi kao `1 − t²` (dugo jasan, nestane na kraju).

Slike: `boost-auto-merge-slike/arena_1_prije.png` → `arena_2_u_letu.png` (+ `_izrez`) → `arena_3_spoj_izrez.png` → `arena_4_poslije.png`; mirna verzija `arena_5_u_letu_reduce_motion.png`.

### Značka u Areni

Mala okrugla značka (76 px) **na Pipovom donjem desnom uglu** (`PIP_OFFSET (-10, -44)` od ugla Pipovog pravougaonika; zona Pipa + 120 px je keepout za centar sjemenke, pa je sjemenke ne pokrivaju), samo dok je staza ≥ 1 i runda traje (slika `arena_znacka.png`):

- ikona Auto Merge u bijelom krugu s ink rubom;
- mint prsten (`#7FC9AC`, isti „mint edge“ kao Camp) oko kruga se puni kako teče tajmer (krug = jedan interval);
- prsten pun i stoji = boost čeka par;
- pri svakom auto spoju značka kratko „pukne“ (1 → 1,12 → 1, 0,18 s);
- dok je tajmer na pauzi (vodič, popup) značka je poluprozirna (alpha 0,45).

### Mirna verzija (Reduce motion)

| Dio | Normalno | Reduce motion |
|---|---|---|
| Putanja | S-luk | ravna linija |
| Rast tokom leta | 1 → 1,06 → 1 | bez rasta |
| Trajanje | 0,32–0,55 s | 0,30 s (fiksno) |
| Vrtlog na spoju | da | ne |
| Pop pri spoju | `play_merge_pop` (već poštuje Reduce motion: bez prebačaja) | isto |
| Pop značke | da | ne |
| Prsten značke | puni se | puni se (to je informacija) |
| Zvuk, vibracija | da | da (Reduce motion je za pokret, ne za zvuk) |

Kretanje sjemenki ostaje i s Reduce motion: to je stanje igre (kao sipanje i povlačenje u Areni, pravilo iz `UiMotion`).

## 3. Mehanika — specifikacija (pravila 1–9)

Ovo je ugovor za bug sesiju: svaka stavka ima test (§ 5) i ime funkcije gdje živi.

### Pravilo 1 — izbor para

Kod: `ArenaAutoMerge.pick_pair()` (`game/scripts/camp/arena_auto_merge.gd`), provjera sjemenke `merge_arena_controller.gd` `auto_merge_eligible(chip)`.

Sjemenka je **kandidat** samo ako je sve ovo tačno:

| # | Uslov | Zašto |
|---|---|---|
| a | na polju je (`_chips`), nije oslobođena ni u redu za brisanje | |
| b | tier < `MAX_MERGE_TIER` (3) | T3 se ne spaja dalje (isto pravilo kao `ArenaDomain.try_merge_chips`) |
| c | igrač je **ne drži** (`is_dragging()`) | pravilo 4 |
| d | **ne leti** već (`is_auto_flying()`) | jedan let u isto vrijeme |
| e | nije meta Nibbsa (`ArenaPest.get_target_chip()`) i ne jede je (`is_being_eaten()`) | pravilo 3 |
| f | nije u letu iz korpe (`is_pouring_in()`: crtež još leti iz korpe) | ne spajati sjemenku koja još nije „sletjela“ |
| g | nije Magnet partner sjemenke koju igrač drži (`magnet_partner`) ni meta Merge Hinta | igrač je cilja |
| h | nije **iste vrste i tiera** kao **bilo koja** sjemenka koju igrač drži (svi prsti — `_held_group_keys`, bug-hunt AM-01) | ne otimati igraču par koji upravo traži |
| i | igrač je nije dirao u zadnjih **0,6 s** (`TOUCH_GRACE_SEC`, `chip.last_touch_t` na satu Auto Mergea; P13) | upravo puštena sjemenka je još „u ruci“ |

Sve od c do i je jedno pravilo u kodu: `ArenaAutoMerge.chip_free(chip, held, now)` (zove ga kontroler i GUT test).

Par = dva kandidata **iste vrste i istog tiera** (`_can_merge_chips`). Izbor:

1. nasumično se izabere kandidat A među onima koji imaju bar jednog partnera;
2. B = **najbliži** partner od A (kratak let, prirodan izgled);
3. tačka susreta = sredina A–B, stegnuta u polje i izbačena iz zone korpe i Pipa (`_push_out_of`);
4. par se **preskače** ako je tačka susreta bliže od **170 px** Nibbsu dok je budan i gladan (`ArenaPest.is_awake_hungry()`: budi se / lovi / jede) — auto spoj ne hrani Nibbsa; tad se uzme sljedeći najbliži partner, a ako A nema nijednog, bira se drugi A. Zaleđen ili uspavan Nibbs ne blokira ništa.

Brzina: zajedničke stvari (držana sjemenka, meta Nibbsa, meta Hinta) se uzmu jednom po izboru, ne po sjemenci; partneri se sortiraju po udaljenosti i tačka susreta se računa samo dok se ne nađe dobra. Izbor para s 30 sjemenki ~0,45 ms (bilo ~1 ms), a radi se samo jednom po intervalu (ili svakih 0,2 s dok nema para).

`ARENA_MERGE_STACK` (4) se ne mijenja i ne zaobilazi: auto spoj spaja samo ono što je već na polju; vreća, „cap“ runde (200) i pravilo „4 iste za sipanje“ ostaju kako jesu.

### Pravilo 2 — tap na sjemenku koja leti

> **Build 22 P12 (vlasnik 2026-12-23):** „kada animacija krene da je ništa ne može zaustaviti, ni igrač, ni čudovište“. Let koji je krenuo se **uvijek** završi spojem ([[P12-automerge-tekst-tacke]] § 1). Staro pravilo (prst poništi let) je pravilo prije P12.

- Sjemenka koja leti i dalje **prima dodir**: na početku leta par se pomjeri iza zadnje sjemenke u stablu (`_raise_chips_for_touch`). Godot daje dodir po redoslijedu u stablu, ne po `z_index` (bug-hunt AM-02, katalog #97).
- Od P12 sjemenka u letu dodir **proguta** (`ArenaSeedChip._gui_input`). Tap ili vučenje ne radi ništa: ne uhvati se ni ona ni sjemenka ispod nje. Let ide dalje i spoji se.
- Kad par sleti, nova sjemenka je obična i može se uhvatiti.

### Pravilo 3 — Nibbs na putanji

- Sjemenka koja leti **nije jestiva**: `_get_edible_chips_for_pest()` je izbacuje, pa je Nibbs ne može izabrati za metu.
- Nibbs jede samo svoju metu, i to tek kad mu je u ustima (`ARENA_PEST_EAT_RADIUS`); let koji prođe pored njega ga ne zanima.
- Sjemenka koja je već Nibbsova meta ili je jede nikad ne počne let (pravilo 1e).
- Par čija je tačka susreta ≤ 170 px od budnog Nibbsa se ne bira (pravilo 1, korak 4).
- Kad spoj sleti, nova sjemenka (T2) je obična sjemenka: Nibbs je smije loviti kao i svaku drugu. T3 ga zaledi 1 s kao i ručni T3.
- Rubni slučaj (poznat, bezopasan): ako su u nekom trenutku **jedine** jestive sjemenke one dvije koje lete, Nibbs nema metu i ode spavati na svoje mjesto, kao kad je polje prazno. To se dešava samo na skoro praznom polju; probudi se kao inače poslije sljedećeg sipanja.

### Pravilo 4 — povlačenje: mehanika nikad ne otima sjeme iz prsta

- Sjemenka koju igrač drži nikad ne postane kandidat (1c), ni njena grupa (1h), ni njen Magnet partner / Merge Hint meta (1g).
- Sjemenka u letu se ne može uhvatiti (pravilo 2, P12), pa mehanika nikad nema sjemenku koja je i u prstu i u letu.
- P12: počne li igrač vući **bilo koju** drugu sjemenku, i iste vrste i tiera kao par u letu, let ide dalje i spoji se. Ranije se tada let poništavao (`held_group`), a pri brzoj igri se to ponavljalo u krug. Ta grupa se samo ne bira za **novi** let dok je igrač drži (1h). Držana sjemenka ne nudi par u letu kao metu (puls „spoji me“ ga preskače).
- Sjemenka koja leti ne smije biti Magnet partner ni meta „snap“ spajanja tuđe sjemenke (`_find_snap_partner`, `_find_closest_magnet_partner` je preskaču).
- Razmicanje sjemenki (`_resolve_overlaps_any`, `_repel_chips_from_bag`) i „vacuum“ pravila (`_resolve_t3_starved_types`, `_resolve_stranded_t2`) ne diraju sjemenku koja leti — let se završi pa tek onda važe.
- Razmicanje (`_resolve_overlaps_any`) ne dira ni sjemenku **u prstu**: slijetanje ili prekid leta tik uz nju je ne gura ispod prsta; razmakne se kad je igrač pusti (bug-hunt AM-03 / AM-04, katalog #98). Bljesak „Field cleared“ ne skalira sjemenku u prstu ni u letu (AM-05).
- Poslije slijetanja vacuum pravila važe isto kao poslije ručnog spoja (npr. vrsta koja više ne može do ★3 ode u vreću). To je namjerno: auto spoj ne smije ostaviti polje u stanju koje ručni spoj ne bi ostavio.

#### Pravilo 4b — nišan prije leta (Build 22 P13)

> **Vlasnik 2026-12-24:** „da auto merge ne može iz ruke igrača uzeti sjeme da bi ga spojilo u areni nego da uzme neko drugo“ ([[P13-pip-automerge-reflektor]] § B).

Problem: pritisak prsta odmah počne vučenje, pa držana sjemenka nikad nije bila kandidat. Ali par je kretao **odmah** po izboru: ako je prst stigao koji milisekund poslije starta, P12 je dodir progutao i sjemenka je „otišla iz ruke“.

- Izabran par prvo **nišani 0,25 s** (`AIM_SEC`): mint prsten oko obje sjemenke (isti kao Magnet partner), sjemenke miruju i **mogu se uhvatiti**.
- Uhvati li igrač jednu od njih ili sjemenku iste grupe, par se **odbaci** (`last_drop_reason = "grab"`) i odmah se bira drugi par bez te grupe. Nema drugog para → tajmer stoji pun i čeka.
- Isto kad sjemenka nestane ili postane nedostupna (Nibbs, Hint, sipanje): par se odbaci i bira se drugi.
- Pauza za vrijeme nišana pusti par (ništa se nije pomaklo); poslije pauze bira se iznova.
- Tek poslije nišana let krene, i onda se **uvijek** završi (pravilo 2 / P12 ostaje).
- Upravo puštena sjemenka se ne bira 0,6 s (uslov 1i).

### Pravilo 5 — tajmer

Tajmer (`ArenaAutoMerge._t`) teče samo kad je **sve** ovo tačno (`ArenaAutoMerge.pause_reason()` vraća `""`):

| Uslov | Razlog pauze (`pause_reason`) |
|---|---|
| staza aktivne sezone ≥ 1 | `off` |
| runda traje (`_session_open`) i na polju ima sjemenki | `no_round` |
| stranica Arene je aktivna i vidljiva (`set_arena_page_active(true)`, `is_visible_in_tree`) | `hidden` |
| aplikacija nije u pozadini (`NOTIFICATION_APPLICATION_PAUSED` … `RESUMED`; na telefonu i `FOCUS_OUT` … `FOCUS_IN`) | `background` |
| tutorijal: prvi spoj je urađen (`has_first_merge`), oblačić tutorijala Arene ne traži spoj, nijedna lekcija vodiča nije na ekranu (`Guide.is_running()`) | `tutorial` |
| nijedan popup nije otvoren: modal Arene („You need more seeds“ / vrata), bilo koji `PopupModal` (grupa `popup_modal`), Settings | `popup` |

- Korak tajmera je najviše 0,25 s po frejmu — poslije povratka iz pozadine nema „preskočenih“ spojeva.
- Runda kreće s tajmerom 0; prvi auto spoj je tačno jedan interval poslije prvog sipanja runde (nivo 4: 2 s, nivo 1: 8 s).
- Tajmer teče i dok par leti (interval se mjeri od početka leta do početka sljedećeg). Let je uvijek kraći od najkraćeg intervala (0,55 s < 2 s), pa se letovi nikad ne preklapaju.
- **Nema para:** tajmer stane na punom („spreman“), značka pokaže pun prsten, a provjera se ponavlja svakih 0,2 s. Čim se pojavi par (sipanje, spoj, sjemenka sleti iz korpe, igrač pusti sjemenku), spoji se odmah. Boost se nikad ne „potroši u prazno“.

### Pravilo 6 — save usred leta

- Za vrijeme leta stanje igre se **ne mijenja**: obje sjemenke su i dalje u `_chip_data` sa starim tipom i tierom (samo pozicija se osvježava). Save u bilo kom trenutku leta vidi dvije obične sjemenke.
- Spoj je **jedan poziv** pri slijetanju (`_apply_merge` → `GameState.try_merge_arena_chips`): tier, Journal, ★3 u stash, dnevni zadatak i `save_player_save_soon` se dese u istom frejmu.
- **P12:** let koji je krenuo se završi spojem i kad:
  - aplikacija ode u pozadinu: let leti dalje, a ako petlja igre stoji, sleti čim se igrač vrati. Novi let ne kreće;
  - stranica Arene postane neaktivna: par **sleti odmah** (`ArenaAutoMerge.finish_now("hidden")`);
  - igrač ode u Camp („Back to Camp“): par prvo sleti (`finish_now("camp")`), pa sjemenke polja idu u vreću;
  - nivo padne na 0 ili se promijeni sezona: let sleti, pa boost miruje;
  - igrač dira, vuče ili spaja bilo šta (pravila 2 i 4).
- Let se **poništi** (sjemenke ostanu, ništa se ne spoji) samo kad:
  - jedna od dvije sjemenke nestane s polja. To je odbrana i ne bi se smjelo desiti: Nibbs, vacuum i igrač ne mogu dirati sjemenku u letu;
  - kontroler izlazi iz stabla (ekran se gasi). Sjemenke polja ionako nisu u saveu.
- Poznato od ranije (nije uvela ova funkcija): sjemenke na polju nisu u saveu; ako Android ubije aplikaciju usred runde, sjemenke na polju se gube. Zapisano kao prijedlog u izvještaju.

### Pravilo 7 — ostali sistemi

| Sistem | Auto spoj | Odluka |
|---|---|---|
| Rezultat spoja (tier, T3 u stash, prazan T2 u vreću) | isto kao ručni | ista funkcija `_apply_merge` |
| **Journal** (T2 otključava kartu, T3 ★3) | broji se | igrač je to „napravio“ boostom koji je kupio |
| **Journal ★3 nagrada** (build 22 P6, `claim_journal_t3`: 30 / 60 / 120 coina tapom na kristal) | auto ★3 otključa nagradu isto kao ručni | nagrada je **jednom po vrsti** (`journal_t3_claimed`), pa boost ne može farmati coine; igrač je i dalje mora sam pokupiti tapom |
| Kraj runde „N blooms made“ | broji se | |
| Arena dnevni zadatak `merge_t2` / `make_t3` | broji se | zadatak je o ishodu (napravi T2 / T3), a boost je zarađen igrom |
| Arena dnevni zadatak `combo_5` i **combo** (×N, combo coini) | **ne** broji se i **ne prekida** combo | combo je vještina (brzina ruke); auto spoj svake 2 s bi inače besplatno punio combo coine (30 / dan) |
| **Merge Hint** | meta Hinta se ne bira; Hint ne pokazuje sjemenku koja leti | igrač ima prednost |
| **Magnet** (`ARENA_MAGNET_RADIUS`) | partner Magneta se ne bira; Magnet ne vuče sjemenku koja leti | igrač ima prednost |
| Nibbs zaleđen na T3, Pip reaguje na T3 | da | isti T3 trenutak |
| Prvi spoj / tutorijal (`has_first_merge`, `notify_merge_completed`) | auto spoj ne radi prije prvog ručnog spoja | prvi spoj je uvijek igračev |
| Statistika aktivnosti RET-01 (`activity.note_merge`) | **ne** broji se | mjeri igračevu aktivnost, ne boost |
| Aptabase analitika | nema novog događaja | lijevak `first_merge` ostaje igračev; prijedlog za analitiku v2: `boost_buy {track, level}` i dnevni zbir auto spojeva |
| Zvuk | `auto_merge` (početak leta) + `merge` / `merge_t3` | `merge` bez koraka comboa (ton se ne penje) |

### Pravilo 8 — Camp („Kept for Boosts“) i ekonomija

- `UPGRADE_TRACKS` dobija `automerge`, pa ga automatski vide `upgrade_boost_needs`, `upgrade_boost_reserve` i `FlowerExtraDomain` (rezerva u Campu, katanac, zaustavljanje Trade, upozorenje „Auto Merge needs N more of these“). Tekst za više boostova i dalje kaže „Boosts“ (`UiCamp.reserve_who`).
- Sve tvrdo kodirane liste `["magnet", "loot", "twin"]` (napomena „Kept“ u sheetu, tačka na dugmetu Boosts, vodič „boost spreman“, `upgrade_uses_kept_flowers`) čitaju `GameState.UPGRADE_TRACKS`.
- **Uticaj na ekonomiju** (po sezoni, sve 4 staze do max):

| | 3 staze (prije) | 4 staze | razlika |
|---|---|---|---|
| prvi ★2 cvijet | 15 | 20 | +5 |
| drugi ★2 cvijet | 30 | 40 | +10 |
| ★3 cvijet | 21 | 28 | +7 |
| coini | 4 950 | 6 600 | +1 650 |

  Rezerva u Campu je i dalje samo za **sljedeći** nivo svake staze (najviše 5 + 10 + 5 = 20 cvjetova jedne vrste po sezoni), pa četvrta staza poveća rezervu najviše za jednu cijenu nivoa. Boost ne daje coine ni sjeme — samo štedi vrijeme u Areni — pa ne mijenja dotok coina; vrijednost je udobnost.
- **Pillar 2 (Fair F2P):** boost se plaća samo cvijećem i coinima zarađenim igrom (nema reklame ni pravog novca), ručno spajanje ostaje potpuno besplatno i jednako brzo. OK.

### Pravilo 9 — stari saveovi

- Save bez ključa `automerge` u `season_upgrades` se čita kao nivo 0 (`_parse_season_upgrades`: `clampi(int(row.get("automerge", 0)), 0, UP_LEVELS)`).
- `_upgrade_row` i `_export_season_upgrades` uvijek pišu sve 4 staze, pa sljedeći save već ima ključ.
- Broj verzije savea se **ne** mijenja (nije potrebna migracija: default 0 je tačno stanje).
- GUT testovi (`test_auto_merge.gd`): `test_old_save_without_key_reads_level_zero` (red sezone bez ključa), `test_full_old_save_loads_with_auto_merge_off` (cijeli stari save kroz `load`), `test_bad_values_clamp` (−3 / 99 / tekst → 0…4).

## 4. Kod — gdje šta živi

| Fajl | Šta |
|---|---|
| `scripts/camp/arena_auto_merge.gd` | `ArenaAutoMerge` (Node, dijete kontrolera — prima `NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT`): tajmer, pauze, izbor para, let, `finish_now` (P12: par sleti odmah), poništenje (samo „lost“ / „exit“); brojači runde `merges_this_round`, `cancels_this_round`, `last_cancel_reason`, `flights_this_round`, `finished_now_this_round` (za testove) |
| `scripts/camp/arena_auto_merge_badge.gd` | značka na Pipovom donjem desnom uglu (prsten tajmera); statični dio je jedna tekstura pečena iz SVG teksta (`_bake_base`) |
| `scripts/camp/arena_auto_merge_fx.gd` | vrtlog na mjestu spoja (jedan čvor, ponovo se koristi); `stop()`, `play_count` za testove |
| `scripts/camp/merge_arena_controller.gd` | kuke: `_process`, `_on_chip_drag_started`, isključenja (Nibbs, Magnet, snap, Hint, razmicanje, vacuum), zajednički `_apply_merge` za ručni i auto spoj |
| `scripts/camp/arena_seed_chip.gd` | `is_auto_flying`, `is_pouring_in`, prsten „par“ tokom leta; P12: dodir na sjemenku u letu se proguta |
| `scripts/camp/arena_pest.gd` | `get_target_chip`, `get_center_point`, `is_awake_hungry()` (budi se / lovi / jede — samo tad Nibbs blokira tačku susreta; zaleđen ili uspavan ne) |
| `scripts/autoload/game_state.gd` | staza `automerge`, save, `try_upgrade_automerge`, `get_auto_merge_level`, `try_merge_arena_chips(…, count_activity)` |
| `scripts/visual/ui_camp.gd` | ime, intervali |
| `scripts/ui/popup/upgrade_card.gd`, `scripts/ui/main_menu.gd`, `scripts/ui/field_upgrades_button.gd` | kartica, efekat, kupovina, 4. red tačkica na dugmetu Boosts |
| `scripts/visual/ui_home_field.gd`, `scripts/visual/ui_popups.gd` | visina Boosts sheeta `SHEET_UPGRADES_H` 1200 → **1486** (4. kartica 264 px + razmak 22); na 16:9 i 20:9 Close ostaje ispod 4. kartice (`sheet_16x9_*`, `sheet_20x9_*`) |
| `scripts/ui/guide/guide_hub.gd` | vodič „boost spreman“ čita `upgrade_tracks()` |
| `scripts/ui/popup/popup_modal.gd` | grupa `popup_modal` (pauza tajmera) |
| `assets/ui/arena/icon_auto_merge.svg` | ikona |
| `data/audio/sounds.json`, `assets/audio/sfx/auto_merge.wav`, `scripts/audio/sfx_gen.py` | zvuk |

## 5. Testovi

| Test | Šta provjerava |
|---|---|
| `test/unit/test_auto_merge.gd` (GUT, 11 testova) | intervali po nivou i stezanje; 4. staza u redu kartica; nova staza kreće od 0; kupovina sva 4 nivoa po istim cijenama kao ostale staze; nivoi po sezoni; stari save bez ključa → 0; loše vrijednosti; save tam-amo; cijeli stari save; Camp čuva cvijeće za Auto Merge (rezerva 4 × 5, na max 3 × 5); auto spoj ne postavlja `activity.first_merge_sec` |
| `test/unit/test_flower_extra.gd` (GUT, izmijenjen) | brojevi rezerve za 4 staze (tulip 25 → 20 čuva / 5 višak) + novi assert da Auto Merge L0 i dalje čuva 5 |
| `scripts/dev/arena_auto_merge_smoke.gd` | nivoi 1–4 (prvi spoj tačno poslije intervala, let 0,32–0,55 s, oba člana „leti“, Journal, tajmer kreće ispočetka), nivo 0; isključenja 1a–1h + ★3; Nibbs (razmak 170 px, nikad ne cilja ni ne pojede sjemenku u letu ni kad ga teleportujemo na nju); nema para → čeka pa spoji; pauze (P12: skrivena stranica → par sleti odmah, pozadina → let leti dalje, tajmer stoji, `_chip_data` dosljedan); save usred leta + T3 atomski (i Journal ★3 nagrada iz P6: nema je usred leta, poslije slijetanja je ima, pokupi se samo jednom); P12: pravi dodir na sjemenku u letu ne uhvati ništa, uhvaćena ista grupa ne poništi let, držana grupa ne poleti iznova; sjemenka nestane; povratak u Camp → par sleti odmah; combo i RET-01 nedirnuti; Reduce motion (0,30 s, bez luka i rasta, bez vrtloga) i FX uključen |
| `scripts/dev/arena_auto_merge_touch_smoke.gd` | pravi `InputEventScreenTouch` / `ScreenDrag` kroz viewport (P12): prst i vučenje po sjemenki u letu ne uhvate ništa i par sleti; kratak tap na sjemenku u letu isto; drži drugu grupu → par tratinčica se ipak spoji; tap na prazno polje ne dira let; **§ 5 brza igra** (nivo 4, 16 s, ručni spojevi iste grupe i tapovi po letu: svaki let koji krene spoji se tačno jednom, 0 poništenja) |
| `scripts/dev/arena_auto_merge_bughunt_smoke.gd` (bug-hunt) | 22 slučaja s pravim dodirom kao na telefonu: vlasnikova 3 primjera, utrke s ručnim spojem, više prstiju (AM-01), dodir na preklop (AM-02), sjemenka u prstu se ne gura ni ne smanjuje (AM-03 – 05), spori frejmovi i pozadina, stanja polja, ★3 / Journal / dnevni, save usred leta, sezona i nivo usred leta, Reduce motion, cijela runda (cap 200, bez gubitka) — [[boost-auto-merge-bugovi]] |
| `scripts/dev/arena_auto_merge_hub_smoke.gd` (bug-hunt) | pravi `meta_hub.tscn` i pravo vrijeme: tajmer, pauza stabla, popup i Settings, lekcija vodiča, skrivena stranica (P12: sleti odmah), pozadina (P12: let ide dalje), Hint i Magnet, „Back to Camp“ usred leta (P12: par sleti pa polje ide u vreću), promjena scene usred leta |
| `test/unit/test_auto_merge_flight.gd` (GUT, 5, P12) | let sleti uz svaki razlog pauze (hidden, background, tutorial, popup, off, no_round), nijedan novi dok traje pauza; `finish_now` sleti odmah; dodir i miš na sjemenku u letu ne hvataju; jedino poništenje je nestala sjemenka |
| `test/unit/test_auto_merge_hand.gd` (GUT, 6, P13) | pravilo 4b: držana sjemenka i njena grupa se nikad ne biraju; nema drugog para → čeka dok ruka nije slobodna; hvatanje sjemenke koja nišani ili njene grupe odbaci par i bira drugi; let koji je krenuo i dalje uvijek sleti; pauza za vrijeme nišana pusti par |
| `arena_auto_merge_touch_smoke` § 6 (P13) | pravi prst na sjemenku koja nišani: ostane u ruci, ne pomakne se, leti drugi par; jedina grupa u ruci → čeka; upravo puštena se ne bira, poslije 0,6 s opet može |
| `test/unit/test_auto_merge_bughunt.gd` (GUT, 6, bug-hunt) | Camp „Kept for Boosts“ za 4. stazu, zbir rezerve, `upgrade_shortfall`, kupovina 3 → 4, tačka „boost spreman“, stari i novi redovi |
| `scripts/dev/arena_auto_merge_bench.gd` | A/B po frejmu (isključeno / L4 / L4 stres / L4 stres + Reduce motion, 3 kruga naizmjenično), CPU raščlamba (frejm bez boosta / frejm leta / frejm slijetanja), draw pozivi značke |
| `scripts/dev/arena_auto_merge_capture.gd` | slike: Arena prije / značka / u letu / spoj / poslije / Reduce motion; Boosts sheet i kartica na nivoima 0–4 (20:9 i 16:9); dugme Boosts s 4 reda |

**Postojeći smokeovi prilagođeni 4. stazi** (svaki ima komentar zašto): `upgrade_sheet_v2_smoke` (4 kartice, Close ispod Auto Merge kartice, Auto Merge Lv0 / Max); `camp_boost_reserve_smoke`, `boost_missing_to_camp_smoke`, `camp_sell_sections_smoke` stave `automerge = 4` (max, ne čuva ništa), pa i dalje provjeravaju tačno Magnet / Loot / Twin tekstove kao prije.

## 6. FPS cijena

Mjereno `arena_auto_merge_bench.gd` na HP laptopu (AMD Radeon integrisana, OpenGL3), prozor van ekrana 360×640, bez zvuka (`--audio-driver Dummy`). Polje: 30 sjemenki (4 vrste u parovima), runda otvorena, Nibbs drži u rupi u svim mjerenjima (★3 ga inače zaledi pa probudi, a lov je isti s boostom i bez — ne smije se upisati kao cijena boosta). Svako stanje 6 s, 3 kruga naizmjenično (laptop nije miran).

```
"$GODOT" --audio-driver Dummy --rendering-driver opengl3 --position -12000,-12000 --resolution 360x640 --path game -s res://scripts/dev/arena_auto_merge_bench.gd
```

### 6a. Rezultati (2026-12-22, konačno, poslije optimizacija iz § 6b)

**Cijeli frejm** (prosjek 3 kruga):

| Stanje | ms / frejm (prosjek) | najgori frejm | draw pozivi | spojeva |
|---|---|---|---|---|
| Boost isključen | 4,30 | 10,3 | 111 | 0 |
| **Nivo 4 (svake 2 s) — stvarna igra** | **4,55** | 11,8 | 117 | 6 |
| Nivo 4 stres (let za letom, ~2 spoja / s) | 5,13 | 27,1 ¹ | 121 | 36 |
| Nivo 4 stres, Reduce motion | 5,43 | 14,2 | 107 | 57 ² |

¹ Jedan skok u 1. krugu; u 2. i 3. krugu najgori frejm 14,9 / 14,1 ms. „Isključen“ je u istom mjerenju skakao do 10,3 ms. Ne ponavlja se → šum laptopa.
² Reduce motion let je kraći (0,30 s fiksno), pa za isto vrijeme ima više spojeva (57 vs 36); po spoju je jeftiniji (bez vrtloga, luka i rasta, 107 draw poziva umjesto 121).

**CPU po vrsti frejma** (ručni `_process(1/60)`, 40 letova, bez čekanja GPU-a):

| Frejm | normalno | Reduce motion |
|---|---|---|
| Arena bez boosta | 90 µs | 85 µs |
| frejm u kojem par leti | 174 µs | 131 µs |
| frejm slijetanja (spoj) | 1,80 ms | 1,34 ms |

Frejm slijetanja je isti posao kao ručni spoj (`_apply_merge`: GameState, Journal, `save_player_save_soon`, vacuum pravila, pop) + vrtlog + zvuk — dešava se jednom po intervalu. Na mirnoj mašini (ranije mjerenje, prije optimizacija) bilo je 58 / 96 / 1 108 µs; apsolutni brojevi skaču s opterećenjem laptopa, odnos ostaje.

**Draw pozivi:** značka 5 (bilo 15), dok par leti još prsten „par“ na dvije sjemenke, na spoju vrtlog (jedan `_draw` s 3 luka po kraku).

**Zaključak:** na nivou 4 boost košta ~0,25 ms po frejmu u prosjeku (od 16,7 ms za 60 FPS), unutar razlike između krugova istog stanja (4,09–4,43 ms bez boosta). Ni stres (4× češći spojevi nego stvarni nivo 4) ne prelazi 5,5 ms prosjek. Nema plana za dalje smanjenje. **Nije mjereno na telefonu** (emulator i telefon nisu korišteni dok vlasnik radi) — prijedlog za bug sesiju: jedan prolaz s FPS overlayom na telefonu, nivo 4, puno polje.

### 6b. Optimizacije poslije prvog mjerenja

| Šta | Prije | Poslije |
|---|---|---|
| Značka: statični dio (krug, staza, 2 ink ruba) pečen jednom u teksturu iz SVG teksta (`_bake_base`, 2×), luk napretka crta samo vidljivi pojas 30–35 px | 15 draw poziva | 5 |
| `pause_reason()` se računao dvaput po frejmu (tajmer + značka); značka sad čita `last_pause_reason()` | 2× | 1× |
| Lista kandidata: držana sjemenka, meta Nibbsa i meta Hinta se uzmu jednom, ne za svaku sjemenku | ~0,55 ms | ~0,22 ms |
| Izbor partnera: sortiraj po udaljenosti, tačku susreta (stezanje, keepout) računaj samo dok se ne nađe dobra | `pick_pair` ~1,0 ms | ~0,45 ms |

## 7. Odbačene opcije

- **Ime „Merge Breeze“ / „Busy Bee“:** ljepše, ali igrač mora pročitati opis da zna šta radi; „Auto Merge“ je poznat izraz u merge igrama. Povjetarac je ostao u animaciji i ikoni.
- **Tajmer se resetuje kad nema para:** boost bi se „trošio u prazno“ na skoro praznom polju — odbačeno, tajmer čeka.
- **Auto spoj ne radi dok igrač drži bilo šta:** na nivou 4 se skoro nikad ne bi desio aktivnom igraču — odbačeno; isključuje se samo grupa koju igrač drži.
- **Najbliži par umjesto nasumičnog:** vlasnik je tražio nasumičan; nasumičan je A, a B je najbliži A-u (kratak let).
- **Auto spoj broji combo:** besplatni combo coini svake 2 s — odbačeno (ekonomija).
- **Pomjeranje samo crteža (kao sipanje):** dodir bi pogađao prazno mjesto gdje je sjemenka bila — odbačeno; pomjera se cijela sjemenka.

## Povezano

- [[plan-build-22a]] · [[scope-i-granice]] · [[../../01-vision/design-pillars|design-pillars]]
- [[../../05-technical/godot/_index|Godot priručnik]]
