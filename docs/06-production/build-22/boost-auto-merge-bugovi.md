---
type: produkcija
status: aktivan
milestone: M8
tags: [build-22, boost, arena, auto-merge, bugovi, testovi]
povezano: [boost-auto-merge, boost-auto-merge-izvjestaj, greske-katalog, scope-i-granice]
ai_sažetak: "Bug-hunt boosta Auto Merge: 5 pronađenih i ispravljenih grešaka (AM-01…AM-05), 40+ scenarija koji su prošli, testovi koji ih drže i šta ostaje otvoreno. Grana claude/frosty-mayer-99740b."
---

# Auto Merge — bug-hunt (tabela)

> Grana **`claude/frosty-mayer-99740b`** (worktree `bold-pike-49f02c`), na `12ab2de` + 4 commita boosta (cherry-pick `c4ac6e6..claude/boost-auto-merge`). Grana `claude/boost-auto-merge` nije dirana. Nije spojeno u master.
> Specifikacija: [[boost-auto-merge]] · izvještaj autora: [[boost-auto-merge-izvjestaj]] · katalog: [[greske-katalog]] #97, #98.

**Ukratko:** 5 grešaka nađeno i ispravljeno, sve u `merge_arena_controller.gd`. Za svaku je prvo napisan test koji pada, pa ispravka, pa test zelen. Testovi ostaju u repou.

## Testovi (novi)

| Test | Šta je | Kako se pušta |
|---|---|---|
| `scripts/dev/arena_auto_merge_bughunt_smoke.gd` | 22 slučaja na samostalnoj Areni, ručni `_process`, pravi `InputEventMouseButton` + `InputEventScreenTouch` / `ScreenDrag` redom kao na telefonu (miš emulacija prije dodira, #60), drugi i treći prst samo dodir | headless, `--script`, kao svaki smoke (smoke-all ga nađe sam) |
| `scripts/dev/arena_auto_merge_hub_smoke.gd` | 8 slučajeva na pravom `meta_hub.tscn` (Arena stranica u SwipePageru), pravi `_process` i pravo vrijeme | isto |
| `test/unit/test_auto_merge_bughunt.gd` | 6 GUT testova: Camp „Kept for Boosts", nedostaje, kupovina, tačka „boost spreman", stari redovi | GUT |

## Greške (nađene i ispravljene)

| ID | Scenarij | Očekivano | Stvarno (prije ispravke) | Uzrok | Ispravka | Test |
|---|---|---|---|---|---|---|
| **AM-01** | Dva prsta: prvi drži tratinčicu, drugi drži djetelinu T1; na polju je još par djetelina | Mehanika ne dira grupu nijednog prsta (pravilo 1h, vlasnikov primjer 3) | Par djetelina (grupa drugog prsta) je odletio i spojio se ispred prsta | `auto_merge_candidates()` je isključivao samo **prvu** držanu sjemenku (`_get_dragging_chip()`) | `_held_group_keys()` skupi grupe `vrsta:tier` **svih** sjemenki u prstima; `_auto_merge_chip_ok` gleda taj skup | bughunt `multitouch` (+ treći prst uhvati sjemenku u letu) |
| **AM-02** | Sjemenka u letu prelazi preko druge sjemenke; igrač je dodirne baš tu (vlasnikov primjer 1) | Prst uhvati sjemenku koju vidi na vrhu (onu u letu), let staje | Prst je uhvatio sjemenku **ispod** leta; let je nastavio i spojio se | Godot daje dodir kontroli po redoslijedu u stablu, ne po `z_index`. Sjemenka u letu je nacrtana gore (z 9), ali je u stablu bila ranije | `_raise_chips_for_touch()`: na početku leta par se pomjeri iza zadnje sjemenke u stablu (ostali čvorovi polja — modal, toast, vodič — ostaju iznad) | bughunt `touch_on_overlap` |
| **AM-03** | Igrač drži sjemenku mirno; auto spoj sleti tik uz nju | Sjemenka ostaje pod prstom | Rezultat spoja ju je gurnuo **38,8 px** od prsta | `_resolve_overlaps_any()` je razmicao i sjemenku u prstu | Razmicanje preskače sjemenku u prstu (ni kao „moved" ni kao „other"); razmakne se kad je igrač pusti | bughunt `land_next_to_finger` |
| **AM-04** | Igrač uhvati sjemenku usred leta tik uz drugu sjemenku | Sjemenka ostaje pod prstom | Prekid leta je razmaknuo uhvaćenu sjemenku **24,2 px** od prsta | Isto: `auto_merge_cancelled()` zove `_resolve_overlaps_any()` za oba člana para, i za onog u prstu | Ista ispravka kao AM-03 | bughunt `cancel_next_to_finger` |
| **AM-05** | Igrač drži sjemenku bez para; auto spoj potroši zadnji par → „Field cleared" | Sjemenka u prstu ostaje „podignuta" (1,12) | Bljesak ju je vratio na 1,00, kratko narastao do 1,12 i ostavio na **1,00** dok je još u prstu | `_play_clear_field_vfx()` skalira sve sjemenke (`scale = 1` → 1,12 → 1). Bez boosta se to ne desi (igrač ne može spojiti zadnji par i držati treću sjemenku jednim prstom) | Bljesak preskače sjemenke u prstu i u letu | bughunt `clear_fx_while_holding` |

Ozbiljnost: AM-01 i AM-02 krše vlasnikova pravila (primjeri 1 i 3) — glavne. AM-03 / AM-04: sjemenka „pobjegne" ispod prsta (igrač je pusti na pogrešno mjesto). AM-05: samo izgled.

## Scenariji koji su prošli (bez greške)

| Scenarij | Očekivano | Stvarno | Test |
|---|---|---|---|
| **Vlasnik 1:** tap na sjemenku u letu | let staje odmah (prije sljedećeg frejma, razlog `grab`), sjemenka ne skoči, partner ostane gdje je bio, nema spoja ni combo; novi pokušaj za ~1 s sleti, `_chip_data` dosljedan | ✓ | bughunt `tap_flying` |
| Vlasnik 1: uhvati sjemenku u letu i odvuci je na partnera | ručni spoj (jedan T2), combo +1, brojač auto spojeva 0 | ✓ | bughunt `grab_flying_to_partner` |
| Vlasnik 1: uhvati **partnera** sjemenke u letu | let staje za oba | ✓ | bughunt `grab_partner` |
| Pritisak na sjemenku iste grupe u istom frejmu kad tajmer okine / usred leta | ta grupa ne leti / let staje | ✓ | bughunt `same_group_press` |
| Igrač pusti sjemenku na partnera u istom frejmu kad auto par slijeće | 2 spoja, bez duplih, bez gubitka | ✓ | bughunt `drop_and_land` |
| **Vlasnik 3:** držanje 8 s na nivou 4 (4 intervala) | grupa u prstu nikad ne leti, ostale grupe se spajaju | ✓ | bughunt `hold_never_stolen` |
| **Vlasnik 2:** Nibbs stoji na sjemenci u letu i bira metu svaki frejm | Nibbs nikad ne cilja ni ne jede sjemenku u letu, par sleti; Nibbs jede sjemenku tik uz putanju → let ide dalje | ✓ | bughunt `nibbs_path` (razmak 170 px: autorov `arena_auto_merge_smoke`) |
| Vlasnik 2: par u letu je jedina hrana, Nibbs lovi tik uz njega | Nibbs ga ne cilja, par sleti | ✓ | bughunt `nibbs_only_pair` |
| Spori frejmovi: 12 × 5 s | najviše 1 spoj po frejmu; 12 frejmova se broji kao 3 s (korak tajmera stegnut na 0,25 s) → 1 spoj, bez sustizanja | ✓ | bughunt `long_frames` |
| Pozadina sa dugim povratkom (2 × 3600 s frejm poslije RESUMED) | ≤ 1 spoj, bez „rafala" | ✓ | bughunt `long_frames` |
| Prazno polje / jedna sjemenka / bez para / samo ★3 par / T1 + T2 iste vrste | prazno: `no_round`, značka skrivena; ostalo: ništa ne leti, tajmer čeka pun; par se pojavi → leti za ≤ 0,25 s | ✓ | bughunt `field_states` |
| T3 spoj: stash +1, Journal ★3, claim | ★3 tek poslije slijetanja, claim plati jednom, drugi ★3 nema drugu nagradu | ✓ | bughunt `t3_rules` |
| Dnevni zadatak `make_t3` / `combo_5`, RET-01 | `make_t3` broji, combo ne broji (odluka autora), RET-01 nedirnut | ✓ | bughunt `t3_rules` |
| ARENA_MERGE_STACK, MAX_MERGE_TIER | max-tier par nikad ne leti | ✓ | bughunt `field_states`, autorov `arena_auto_merge_smoke` |
| Save usred leta, pa učitavanje | nema dupliranja ni gubitka; T3 atomski (+1 stash tačno jednom) | ✓ | bughunt `save_mid_flight` |
| Promjena sezone usred leta (nova sezona nivo 0) | let se prekine (razlog `off`), oba se vrate | ✓ | bughunt `season_switch` |
| Promjena sezone (nova sezona nivo 2) | let sleti, novi interval 6 s | ✓ | bughunt `season_switch` |
| Nivo 4 → 0 usred leta / kupovina 1 → 2 usred leta | prekid / let sleti, interval 6 s | ✓ | bughunt `level_change` |
| Stari save bez 4. staze | nivo 0, bez greške | ✓ | bughunt `level_change`, GUT `test_old_rows_mixed_with_new_rows` |
| Reduce motion | ravna linija, bez rasta (scale 1), 16–19 frejmova | ✓ | bughunt `reduce_motion` |
| Cijela runda, cap 200, nivo 4 | runda se zatvori; `vreća + 4·Δstash == 220`; `poured == 200`; polje ≤ 30 | ✓ | bughunt `full_round` |
| Pravi hub: tajmer u pravom `_process`, sipanje iz vreće | let u ≤ 4,5 s, razlog pauze prazan | ✓ | hub `live` |
| Pauza stabla (`paused = true`) | let stoji, pa sleti | ✓ | hub `tree_paused` |
| Popup („Need more seeds"), Settings preko huba | pauza `popup`, poslije zatvaranja nastavi | ✓ | hub `popup` |
| Lekcija vodiča (`GuideOverlay`) | pauza `tutorial` dok traje | ✓ | hub `guide` |
| Arena stranica skrivena (swipe na drugu stranicu) | pauza `hidden`, let se prekine | ✓ | hub `page_hidden` |
| Pozadina (`NOTIFICATION_APPLICATION_PAUSED` / `RESUMED`) | let se prekine, poslije povratka bez rafala | ✓ | hub `background` |
| Merge Hint i Magnet | meta Hinta, partner Magneta i grupa u prstu nikad ne lete; ostali se spajaju | ✓ | hub `hint_magnet` |
| Promjena scene usred leta | bez `SCRIPT ERROR` / grešaka u logu | ✓ | hub `scene_change` |
| Camp „Kept for Boosts" s 4. stazom (nivoi 2, 3, max) | ★3 rezerva tačna | ✓ | GUT `test_star3_reserve_for_auto_merge_levels_3_and_4` |
| Rezerva = zbir 4 staze | tačno | ✓ | GUT `test_reserve_adds_up_over_all_four_tracks` |
| `upgrade_shortfall("automerge")` | cvijet i coini | ✓ | GUT `test_shortfall_names_the_auto_merge_flower_and_coins` |
| Kupovina 3 → 4 | tačno toliko potroši, nivo sačuvan | ✓ | GUT `test_buy_spends_exactly_the_price_and_saves_the_level` |
| Tačka „boost spreman" kad se može kupiti samo Auto Merge | upali se | ✓ | GUT `test_boost_ready_when_only_auto_merge_can_be_bought` |

## Otvoreno (nije ispravljeno) i zašto

| Stavka | Zašto nije ispravljeno |
|---|---|
| Sjemenke na polju se ne čuvaju u saveu: ako Android ubije igru usred runde, sjemenke na polju (i par u letu) nestanu | Postojalo prije boosta, nije greška Auto Mergea (boost to ne pogoršava: T3 je atomski, stash se ne gubi). Treba posebna stavka: čuvanje polja Arene |
| Pravi Android `FOCUS_OUT` / zaključan ekran | Na laptopu se šalje samo `NOTIFICATION_APPLICATION_PAUSED` / `RESUMED` (to radi). Pravi telefon nije korišten — provjeriti ručno (vidi dolje) |
| Analytics događaj za auto spoj | Odluka autora: nema ga. Nije greška (combo se takođe namjerno ne broji) |
| FPS na telefonu | Mjereno samo na laptopu (§ FPS niže); telefon i emulator nisu korišteni dok vlasnik radi |

## Rezultati testova (konačno, s ispravkama)

- GUT: **213 / 213** (207 prije + 6 novih), 1 884 asserta.
- `smoke-all.ps1 -CleanSave -Workers 3`: **133 / 135**. Pala su `field_ready_cue_smoke` (CPU livade 300 µs naspram 93 µs) i `season_home_smoke` (Pip na Home ekranu). Oba nisu Arena i oba prolaze kad se puste sama (isto kao [[greske-katalog]] #95: test s mjerenjem vremena pod opterećenjem).
- Svi Arena / Auto Merge smokeovi (autorovi `arena_auto_merge_smoke`, `arena_auto_merge_touch_smoke`, `upgrade_sheet_v2_smoke` i oba nova) prolaze.

## FPS (poslije ispravki)

Autorov `arena_auto_merge_bench.gd` (laptop, OpenGL3, prozor van ekrana 360×640, `--audio-driver Dummy`, 30 sjemenki, Nibbs spava). **A** = `merge_arena_controller.gd` prije ispravki, **B** = s ispravkama. Redom A, B, A, B; svaki prolaz 3 kruga po 6 s. Brojevi su prosjek 2 prolaza.

| Stanje | A (ms / frejm) | B (ms / frejm) | B − A |
|---|---|---|---|
| Boost isključen | 2,94 | 2,91 | −0,04 |
| Nivo 4 (svake 2 s) | 3,15 | 3,03 | −0,12 |
| Nivo 4 stres (let za letom) | 3,60 | 3,58 | −0,02 |
| Nivo 4 stres, Reduce motion | 3,66 ¹ | 3,34 | −0,32 ¹ |
| **Cijena boosta na nivou 4 (L4 − isključen)** | **+0,20** | **+0,12** | |

| CPU po vrsti frejma (ručni `_process`, 40 letova) | A | B |
|---|---|---|
| frejm u kojem par leti | 135 µs | 137 µs |
| frejm slijetanja (spoj) | 1 409 µs | 1 496 µs ² |

¹ A u 3. prolazu ima jedan skok od 39,9 ms (laptop), pa je prosjek A ovdje lošiji; to nije posljedica ispravki.
² Razlika (+90 µs) je manja od razlike između dva prolaza istog koda (A: 1 557 / 1 261 µs, B: 1 681 / 1 311 µs). Ispravke dodaju po letu jedan `move_child` i jedan prolaz kroz ≤ 30 sjemenki pri izboru para; to je ispod onoga što bench može izmjeriti.

**Zaključak:** ispravke nisu ništa usporile — sve razlike su u šumu laptopa (prosjek se mijenja ±0,3 ms između prolaza istog koda). Nivo 4 i dalje košta ~0,1–0,2 ms po frejmu od 16,7 ms. Telefon nije mjeren.

## Šta probati na telefonu

1. **Dva prsta:** jedan prst drži djetelinu, drugi drži tratinčicu, čekaj 6–8 s na nivou 4 — nijedan par tih grupa ne smije odletjeti.
2. **Tap na sjemenku u letu dok prelazi preko druge** — mora se uhvatiti ona koja leti (gornja), ne ona ispod.
3. **Drži sjemenku mirno tik uz par koji slijeće** — ne smije se pomaknuti ispod prsta.
4. **Drži zadnju sjemenku bez para dok auto spoji zadnji par** — „Field cleared" bljesne, sjemenka u prstu ostaje velika.
5. **Nivo 4, puno polje (30), FPS overlay** — bez trzanja kod slijetanja.
6. **Pozadina pa povratak poslije par minuta** — najviše jedan spoj odmah, bez rafala.
7. **Nibbs:** pusti ga da lovi dok boost radi — nikad ne pojede sjemenku u letu.

## Povezano

- [[boost-auto-merge]] — specifikacija (pravila 1–9)
- [[boost-auto-merge-izvjestaj]] — izvještaj autora
- [[greske-katalog]] — #97 (dodir po stablu, ne po z_index), #98 (razmicanje gura sjemenku u prstu)
- [[06-production/_index|Produkcija]]
