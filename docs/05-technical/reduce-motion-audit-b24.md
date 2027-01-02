---
type: tehnicko
status: aktivan
milestone: M8
tags: [reduce-motion, pristupacnost, animacije, audit, build-24]
povezano:
  - plan-fix-tel-6b-reduce-motion
  - greske-katalog
  - _index
ai_sažetak: "Audit b24 (2026-12-27): 86 skripti s animacijama pregledano protiv UiMotion pravila; 15 rupa (prsten kupovine u Shopu i na Home kartici, „−N” koji pada, prasak u Campu, Sell all, 5 prelaza koji nisu kraćali, najava levela, skok pregleda i skok Pipa na Level Pathu) popravljeno kroz postojeće UiMotion funkcije; bez Reduce motiona frame dump identičan prije/poslije; reduce_motion_smoke provjerava 13 jednokratnih animacija (A/B: na starom kodu pada svih 12 koje su bile pokvarene)."
---

# Reduce motion — audit build 24

> Roditelj: [[05-technical/_index|Tehničko]] · pravila: [[06-production/plan-fix-tel-6b-reduce-motion|plan-fix-tel-6b-reduce-motion]] (FIX-TEL-6b) · kod: `game/scripts/visual/ui_motion.gd`
> Grana: `claude/reduce-motion-gaps-4ee6ea` (sa `claude/build24-integration` @ a483b75). Katalog: [[05-technical/godot/greske-katalog|greske-katalog]] #150.

## Zašto

Vlasnik igra s uključenim Reduce motion. Poslije FIX-TEL-6b (2026-12-08) dodane su nove animacije (build 22–24: kupovina u Shopu V2, Home kartica, Camp otključavanje, najava levela, Level Path skok…) koje ne pitaju `UiMotion`. Mockup sesija za Shop Seasons je prijavila četiri kandidata: prsten kupovine, puls coin čipa, „−N” ispod čipa i prasak u Campu. Ovaj audit je provjerio njih i sve ostalo.

**Zašto ih stari test nije uhvatio:** `reduce_motion_smoke` je gledao samo **mirovanje** (90 frejmova bez dodira). Jednokratne animacije (na kupovinu, prelaz, skok) se u mirovanju ne vide.

## Pravila (sažetak, puna tabela u planu 6b)

| Pravilo | UiMotion |
|---|---|
| bez odskoka i prebačaja — direktno na kraj ili kratak fade | `peak()`, `from_scale()`, `trans()` |
| bez tresenja i trzaja | `shake()` |
| bez konfeta, iskri, zraka i prstenova koji se šire | `fx()` |
| petlje u mirovanju stoje | `idle_loops()` |
| prelazi ~55 % vremena | `dur()` |
| let = jedan komad | `count()` |
| igra ostaje (traka runa, čipovi u Areni, sipanje), stvarni napredak ostaje | — |

## Kako je rađen

1. Skripta prolazi kroz `game/scripts/` (bez `dev/`) i za svaki fajl broji tweenove, `_process` animacije, back/elastic easing, čestice i pitanja `UiMotion` / `reduce_motion`: 86 fajlova s animacijama.
2. Svaki fajl s animacijom koja ne ide kroz `UiMotion` pročitan ručno. Ako je zaštita kod pozivaoca, a ne u samoj funkciji (npr. `UiHomeField` attention), provjeren je i pozivalac.
3. Popravke su napravljene istim stilom kao FIX-TEL-6b, samo kroz postojeće funkcije `UiMotion`. Nije dodana nijedna nova funkcija ni pravilo.
4. Ponašanje je provjereno na tri načina: frame dump, slike i smoke (§ Provjera).

## 1. Četiri poznata kandidata

| Kandidat | `fajl:linija` | Šta igrač vidi bez RM | Nalaz | Sada s RM |
|---|---|---|---|---|
| Prsten kupovine (Shop) | `ui/shop_buy_button.gd:95-108` | „✓ Yours” + prsten koji se širi 0,3 → 1,6 visine dugmeta za 0,42 s | **rupa** — prsten nije pitao `fx()` | „✓ Yours” isto vrijeme (`T_BUYING`), bez prstena |
| Puls coin čipa | `meta/meta_hub_controller.gd:870-910` | čip „bump” (1 → 1,06 → 1) + obrub koji izblijedi 0,3 s | **već u redu** — skala ide kroz `peak()` / `trans()`; obrub `CoinPulseRing` se ne širi, samo blijedi (znak „nema coina”) | čip stoji, obrub izblijedi (dump: skala 1,000 u svih 24 frejma) |
| „−N” ispod čipa | `ui/popup/float_pop.gd:111-121` | „−500” padne 60 px i izblijedi | **rupa** — pad nije pitao `UiMotion` | stoji ispod brojača i izblijedi isto vrijeme |
| Prasak u Campu | `camp/season_link_card.gd:670-686` | pri otključavanju sezone prsten koji se širi (`T_UNLOCK_BURST`), pauza, Home | **rupa** — dva ista bloka (klik i IAP), nijedan nije pitao `fx()` | bez prstena; ista pauza i isti put do Homea; dva bloka spojena u `_play_unlock_burst` |

Napomena za puls coin čipa: mockup sesija je obrub pročitala kao prsten koji se širi. To nije. Obrub je stalna veličina i samo blijedi, a pravilo 6b dozvoljava statičan znak tamo gdje nosi informaciju (ovdje „nemaš dovoljno coina”).

## 2. Popravljeno (sve rupe)

| # | `fajl:linija` (novi kod) | Šta igrač vidi bez RM | S RM prije | S RM sada | UiMotion |
|---|---|---|---|---|---|
| 1 | `ui/shop_buy_button.gd:95-108` | prsten kupovine u Shopu | prsten se širi | samo „✓ Yours” | `fx()` |
| 2 | `ui/home_v3_card_content.gd:389-403` | isti prsten na Home kartici sezone (kupovina iz Homea) | prsten se širi | samo „✓ Yours” | `fx()` |
| 3 | `ui/popup/float_pop.gd:111-121` | „−N” ispod coin čipa (Shop, Camp, Home) | pada 60 px | stoji, izblijedi | `on()` |
| 4 | `camp/season_link_card.gd:670-686` | prasak pri otključavanju sezone u Campu (coins i IAP put) | prsten se širi | bez prstena | `fx()` |
| 5 | `camp/camp_controller.gd:1416-1420` | Sell all: do 5 novčića leti u čip | 5 novčića | 1 novčić (jedan komad) | `count()` |
| 6 | `camp/camp_controller.gd:285-302` | prelaz Seeds ↔ Flowers (klizanje + fade 0,16 s) | puno trajanje | ~55 % | `dur()` |
| 7 | `ui/shop_screen.gd:339-372` | prelaz taba u Shopu (klizanje 36 px + fade 0,2 s) | puno trajanje | ~55 % | `dur()` |
| 8 | `ui/shop_tab_bar.gd:73` | podloga aktivnog taba u Shopu (0,2 s) | puno trajanje | ~55 % | `dur()` |
| 9 | `ui/wardrobe_sheet.gd:136-158` | zatvaranje Ormara (0,28 s; otvaranje je već išlo kroz `SheetSlide` → `dur`) | puno trajanje | ~55 %, kao otvaranje | `dur()` |
| 10 | `ui/popup/popup_modal.gd:114-158` | ulaz / izlaz modala (0,22 / 0,16 s) | skala je već bila 1, ali puno trajanje | ~55 % (kao `UiPopups.tween_modal_in/out`) | `dur()`, `from_scale()` |
| 11 | `ui/popup/run_banner.gd:39-55` | baner u runu (ulaz 0,22 s) | puno trajanje | ~55 % | `dur()` |
| 12 | `ui/popup/popup_toast.gd:95-96` | pomak toasta kad stigne novi | puno trajanje | ~55 % (kao ulaz toasta) | `dur()` |
| 13 | `run/run_level_intro.gd:19-21, 89-102` | najava levela: ploča „pop” s prebačajem (0,9 → 1,01 → 1), pilula klizi 24 px, čip levela trzne (1,08) | sve troje | ploča i pilula se samo pojave (fade), čip stoji; **let u čip ostaje** (jedan komad, nosi informaciju gdje je level) | `on()` (pri `play()`) |
| 14 | `ui/item_preview.gd:101-112` | „hop” lika u pregledu izgleda (Ormar, Shop Looks) za lik koji nije Pip | lik skoči | lik stoji (Pip rig ima svoju RM verziju klipa) | `on()` |
| 15 | `ui/level_path_view.gd:49-51, 744-751` | skok Pipa na Level Pathu: luk visok 74 px | Pip skače lukom | Pip izblijedi (0,12 s), stoji na novom kamenu i pojavi se (0,18 s); pop kamena i sanduk isto kao prije | `on()` — kao `run_progress_rail.gd:710` (presedan iz 6b) |

## 3. Već u redu (nije dirano)

| Oblast | `fajl:linija` | Kako poštuje RM |
|---|---|---|
| Hub | `meta/meta_hub_controller.gd:781, 810, 870-910` | coin bump i count-up uz `fx()`; puls čipa kroz `peak()`/`trans()` |
| Stranice huba | `ui/swipe_pager.gd:163`, `ui/season_stage.gd:807, 929, 1034, 1389, 1412` | `dur()` |
| Sheetovi, popupi | `ui/sheet_slide.gd:37-38`, `visual/ui_popups.gd:266-285` | `dur()`, `from_scale()`, `trans()` |
| Arena | `camp/merge_arena_controller.gd:312-315, 388, 559-561, 927, 1849`, `camp/arena_seed_chip.gd:184-292`, `camp/arena_seed_bag.gd:88, 174`, `camp/merge_hint_mark.gd:59-77` | combo prstenovi, luk i T3 prsten uz `fx()`; oznaka ×N mirna; pest baner kroz `trans()`; čipovi i sipanje su igra |
| Camp | `camp/camp_stash_chip.gd:130, 431-434`, `camp/camp_trade_bar.gd:347`, `camp/camp_missing_fx.gd:56, 86`, `camp/coin_stream_fx.gd:119` | `from_scale()`, `fx()`, bump čipa kroz `shake()` |
| Run | `run/run_controller.gd:921-952, 1675-1679`, `run/run_bush_fx.gd:140-165`, `run/run_finish_gate.gd:95-136`, `run/run_progress_rail.gd:485, 562, 710, 877, 964`, `run/run_bonus_fx.gd:203-285`, `run/run_gust_fx.gd:43`, `run/reward_bush.gd:96` | prolijevanje, tresenje i prasak cilja uz `fx()`/`shake()`; traka runa ima RM verziju skoka (fade) |
| Polje sezone | `ui/season_field.gd:177, 191, 844, 1438, 1513, 1639`, `visual/season_ambient.gd:18` (`_still`) | Pip na polju i ambijent stoje (`idle_loops()`) |
| Journal, nagrade | `ui/journal_claim_fx.gd:183-335`, `ui/collection_journal.gd:217, 789, 809`, `ui/collection_journal_row.gd:384-388`, `ui/daily_goals_panel.gd:288-292`, `ui/level_path_reward_popup.gd:115, 177-178`, `ui/loot_screen.gd:391-451` | konfete i iskre uz `fx()`, let nagrade kroz `count()` |
| Home | `ui/main_menu.gd:942, 978, 1592`, `ui/meadow_trophy_badge.gd:165-178`, `ui/need_coins_bubble.gd:81-84`, `ui/pip_gift_bubble.gd:91, 125`, `ui/home_gift_card.gd:131`, `ui/home_stage_hint.gd:23, 66`, `ui/field_basket_button.gd:118, 232`, `visual/ui_home_field.gd:226, 360-374` | petlje pažnje stoje (`idle_loops()` kod pozivaoca), pop kroz `peak()` |
| Ostalo | `ui/guide/guide_overlay.gd:169, 575, 608`, `ui/endless_button_face.gd:91, 105`, `ui/flower_detail_sheet.gd:148, 168, 441`, `ui/settings_screen.gd:561-1070`, `visual/scatter_burst.gd:78-161` | `UiMotion` ili `reduce_motion` direktno (sheet se odmah postavi) |
| Pip, Muncher | `UiPip` (`animations.json` → `reduce_motion` klipovi) | RM verzije klipova; Muncher je igra |

**Ostaje namjerno, jer nije ukras:**
- pritisak na dugme (`camp_button`, `wardrobe_pressable`, Settings) je odgovor na dodir;
- pickupi u runu (coin bob, sjaj i iskre sjemena), `lane_background`, tween trake i Muncher su igra;
- traka runa, čipovi u Areni i sipanje su igra;
- bez animacije su `audio_manager` (zvuk), `app_update`, `in_app_review`, `touch_scroller` i `ui_click_button`.

## 4. Otvorena pitanja za vlasnika

Svako pitanje ima i trenutno stanje, tj. šta igra radi dok se ne odluči.

1. **Rast novog cvijeta na polju** (`ui/season_field_flower.gd:336-346`): skala 0 → 1 za 0,42 s. S RM ide bez prebačaja (`trans()`), ali i dalje raste. Treba li umjesto toga samo fade? *Fajl je na FPS grani (`claude/game-fps-opt-b656cb`), pa ga ovaj audit nije dirao.* Trenutno: raste bez prebačaja.
2. **Tačke „učitavam”** (`ui/popup/popup_button.gd:96-106`, Shop `money.busy`) se s RM animiraju, a Journal „Loading” stoji. Pravilo 6b kaže da je stvarni napredak dozvoljen. Uskladiti, i u kom smjeru? Trenutno: ostaje kako je.
3. **„✓ Yours” 0,6 s i pauza prije Homea** pri otključavanju u Campu ostaju iste dužine i s RM, jer je to informacija, a ne pokret. Skratiti? Trenutno: iste.
4. **Bljesak pada u runu** (`run/run_controller.gd`, `fail_flash`): kratak crveni bljesak cijelog ekrana. To nije pokret, ali je nagao. Prigušiti ga s RM? Trenutno: ostaje.
5. **Iskre na rijetkim sjemenkama u runu**: tretirane su kao igra, jer pokazuju šta vrijedi pokupiti. Potvrditi.
6. **Zastavica na Level Pathu** (podizanje) i **otkrivanje vela** (fade) ostaju i s RM. Podizanje zastavice je kratko. Potvrditi.
7. **Level Path `_scroll_to`** (`ui/level_path_view.gd:621`): kamera klizi do Pipa punim trajanjem. To je pomak pogleda, a ne ukras. Da li i to skratiti kroz `dur()`? Trenutno: puno trajanje.

## 5. Naknadno (drugi krug, 2026-12-28)

- **Mrtav kod obrisan** iz `visual/ui_wardrobe.gd`: `tween_open`, `tween_close`, `tween_field_hop` (skok bez RM zaštite) i `tween_ring` (prsten koji se širi), plus 7 konstanti koje su koristile samo te funkcije (`T_APPLY_DELAY`, `T_FIELD_HOP`, `FIELD_HOP_SCALE`, `FIELD_HOP_Y`, `T_RING`, `RING_R`, `RING_W`). Prije brisanja je provjereno da ih niko ne poziva. Grep imena i stringova u `scripts/`, `scenes/`, `data/` i `test/` nije našao nijedan poziv, ni preko `call`/`callv`, ni kao string, ni kao signal. Pogodaka ima samo u `design_handoff_*` paketima, a oni nisu dio igre. `T_OPEN`, `T_CLOSE` i `SHEET_H` ostaju, jer ih koriste druge skripte.
- **GUT test koji je zavisio od savea je popravljen:** `test_merge_prompt_only_when_arena_gate_open` sam postavlja aktivnu sezonu (katalog #151).

## Provjera

### Frame dump prije / poslije

Alat: `game/scripts/dev/reduce_motion_frames.gd`. Svaku popravljenu animaciju okine pod `--fixed-fps 60` (tween napreduje isto u svakom pokretanju) i ispiše vrijednosti po frejmu (`RMF|slučaj|frejm|vrijednosti`). Slučajeva je 17, ukupno 579 linija.

```powershell
# APPDATA = scratch kopija (pravi save se ne dira); MM_RM=0/1; MM_OUT=fajl; MM_SHOTS=folder (samo s prozorom van ekrana)
Godot_v4.7-stable_win64_console.exe --headless --rendering-driver opengl3 --audio-driver Dummy --path game --fixed-fps 60 -s res://scripts/dev/reduce_motion_frames.gd
```

- **Bez RM: 0 razlika** između ispisa prije i poslije izmjene (579 / 579 linija). Ponašanje se nije promijenilo. Dva pokretanja istog koda takođe daju 0 razlika, pa je alat determinističan.
- **S RM, prije → poslije:**

| Slučaj | Prije (RM) | Poslije (RM) |
|---|---|---|
| buy_ring, home_ring | `ring_k` 0,11 → 1,0 | −1 cijelo vrijeme (nema prstena), „Yours” traje isto |
| spend_pop / hub_spend_pop | y 268 → 280+ (pada) | y 268,000 cijelo vrijeme, alfa 1 → 0,8 → … |
| modal_in / run_banner | gotovo u f13 | gotovo u f7 |
| modal_out | f9 | f5 |
| toast_push | f10 | f5 |
| level_intro | skala 0,938 → 1,010 → 1; pilula y 178 → 202 | skala 1,000 i pilula y 202 do leta; let (−300; 24) × 0,36 isti |
| preview_hop | `_hop_k` do 0,77 | 0 |
| path_hop | Pip ide lukom od kamena 3 do kamena 4 | alfa 1 → 0, Pip je na kamenu 4, alfa → 1; nema međupozicija |
| wardrobe_close | f16 | f9 |
| camp_tab / shop_tab | f8 / f11 | f4 / f6 |
| camp_sell_all | 5 lansiranja | 1 |
| camp_burst | `_burst` 0,11 → 1,0 | −1 (nema prstena); sezona se otključa isto |
| coin_pulse | skala 1,0 (već u redu) | isto |

### Slike

Prozor je bio van ekrana (−12000, −12000), a slike su 593 × 1055. Napravljene su za 12 ključnih frejmova, i bez RM i s RM, prije i poslije izmjene.
- Bez RM su slike prije i poslije **identične piksel po piksel**. Jedini izuzetak je Sell all, jer je lansiranje novčića nasumično (`randf_range` u `_fly_sell_all_coins`); broj lansiranja u dumpu je isti.
- S RM se na slikama vidi isto što i u dumpu: nema prstena kod „Yours”, pilula najave ne klizi, lik u pregledu stoji, Pip je na kamenu 4 bez luka, a slabog prstena oko Camp kartice više nema.
- Home kartica s kupovinom se na trenutnom Home rasporedu ne vidi na slici; pokriva je samo dump.
- Uporedne slike (prije RM-off | prije RM | poslije RM-off | poslije RM) su u zajedničkom folderu sesija, `reduce-motion-audit-b24/`. `reduce_motion_frames.gd` sa `MM_SHOTS` ih pravi ponovo.

### Smoke

`reduce_motion_smoke` je dopunjen funkcijom `_one_shots`, koja s RM okida 13 jednokratnih animacija. Baner u runu, pomak toasta i podloga Shop taba ostaju samo u frame dumpu:
- prsten kupovine u Shopu;
- „−N” stoji, a izblijedi;
- puls čipa bez skale, a statični obrub postoji;
- Home prsten i „Yours”;
- najava levela: bez popa, klizanja i trzaja, a let postoji;
- hop u pregledu;
- modal ~55 %;
- skok Pipa bez luka, s fadeom na kamen 4;
- Ormar ~55 %;
- Camp tab ~55 %;
- Sell all = 1;
- Shop tab ~55 %;
- prasak u Campu, a sezona se ipak otključa.

Mjerenje ne zavisi od brzine frejmova. Provjere „ne pomjera se” gledaju prozor stvarnog vremena. Provjere „~55 %” (`_expect_short`) mjere vrijeme igre do stanja (zbir delta, isto što dobija tween), s rokom i jednim frejmom tolerancije, kako traži pravilo [[05-technical/godot/greske-katalog|#115]]. Nema obrasca „sačekaj N s pa provjeri”. `_goto` prvo otključa navigaciju: Arena je drži zaključanom dok runda traje, a stranica van ekrana ima `PROCESS_MODE_DISABLED`, pa bi bez toga provjera prošla naprazno (katalog #150).

- **A/B:** na starom kodu (14 fajlova vraćeno na a483b75) smoke pada na svih 12 animacija koje su bile pokvarene. Puls čipa je bio u redu, pa ostaje kao zaštita od regresije. Na novom kodu prolazi, i sa `smoke-all.ps1 -FrameDelayMs 80`.
- Srodni smokeovi i GUT: § Rezultati ispod.

### Rezultati

Pokretano 2026-12-27, s jednim radnikom i APPDATA na scratch kopiji. Pravi save nije diran.

- `reduce_motion_smoke` prolazi, i sa `-FrameDelayMs 80` (210 s).
- **Srodni smokeovi: 24 / 24 OK** (`smoke-all.ps1 -Workers 1`, 20,6 min):
  - Camp: `camp_season_link`, `camp_section_fixed`, `camp_sell_sections`, `season_unlock`;
  - Shop i kupovina: `coin_offers`, `shop`, `shop_nav`, `shop_open`, `shop_cosmetic_buy`, `shop_looks_v2`;
  - Ormar: `companion_picker`, `wardrobe`;
  - Level Path i run: `level_path`, `level_path_swipe`, `levels_endless`, `run_hud_v2`, `run_pickups`;
  - Home i hub: `season_home`, `season_sync`, `meta_hub_flow`, `touch_scroll`;
  - ostalo: `fix_tel6`, `new_seed_toast`, `reduce_motion`.
- **GUT na čistom saveu: 555 / 555.** To je ista postavka kao kapija `release-check`.
- **GUT s kopijom vlasnikovog savea: 554 / 555.** Pada `test_game_state_tutorial.gd:79` `test_merge_prompt_only_when_arena_gate_open`, jer kapija Arene zavisi od stanja savea. Isto pada i na baznom kodu (a483b75), pa nije posljedica ove izmjene.
- **Drugi krug (2026-12-28):** test je popravljen (#151), a mrtav kod u `ui_wardrobe.gd` obrisan. Cijeli GUT je **555 / 555 i na kopiji vlasnikovog savea i na čistom saveu** (9890 asserta). Testovi koji koriste vrata Arene i vreću aktivne sezone su provjereni i statički: `test_season_inventory` sam postavlja sezonu, a `test_daily_goals` radi relativno u odnosu na aktivnu sezonu (vreća nema limit), pa ne zavisi od savea.

## Povezano

- [[06-production/plan-fix-tel-6b-reduce-motion|plan-fix-tel-6b-reduce-motion]] — pravila i prvi prolaz (2026-12-08)
- [[05-technical/godot/greske-katalog|greske-katalog]] #150
- [[05-technical/_index|Tehničko]]
