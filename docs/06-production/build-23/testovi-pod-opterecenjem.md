---
type: produkcija
status: aktivan
milestone: M8
tags: [build-23, testovi, smoke, release-check, opterecenje]
povezano: [integracija, K1-ocjena-i-tehnika, greske-katalog, dev-workflow]
ai_sažetak: "Build 23, grana b23-test-hardening (2026-12-25): smoke testovi koji čekaju fiksno vrijeme pa provjeravaju prepravljeni da čekaju stanje — journal_claim i muncher_rig (pali u integraciji) + sistematski pregled svih 151 smokea, tabela rizika, visoki prepravljeni; release-check ne smije pasti zbog opterećenja laptopa."
---

# Build 23 — testovi koji ne padaju pod opterećenjem

> Grana `claude/b23-test-hardening` (iz `claude/build23-integration`, 2026-12-25). Nastavak [[K1-ocjena-i-tehnika]] (d) i (d2) i [[integracija]] § 6 tačka 3. Pravilo: [[greske-katalog]] #115.

## Zašto

[[integracija]] je u punom `smoke-all` pod teretom vidjela još dva testa koji čekaju fiksno vrijeme: `journal_claim` (ljuljanje kristala) i `muncher_rig` (prozor pucanja leda od 0,25 s). Uz njih je trebalo proći **sve** smokeove i naći ostala „sačekaj N s pa provjeri" mjesta prije kapije builda 23.

**Kako kapija pušta smokeove** (`scripts/release-check.ps1`, korak 2): prvi prolaz je `smoke-all` s **kopijom pravog savea** i 4 radnika (4 Godota zajedno = jak teret). Testovi koji tu padnu se ponove **na čistom saveu s jednim radnikom**. Build pada samo ako test padne oba puta. Dakle, test mora proći u drugom prolazu i kad druge sesije vrte Godot.

## Glavna lekcija: tri dijela igre idu SPORIJE od pravog vremena

Većina animacija ide po pravom `delta` (tween od 0,45 s završi ~0,45 s kasnije i na sporom frejmu). Ovi dijelovi ograničavaju korak po frejmu, pa na frejmu od 200 ms traju više puta duže:

| Dio | Gdje | Korak po frejmu najviše |
|---|---|---|
| SheetSlide (Upgrades, korpa, svi donji paneli) | `game/scripts/ui/sheet_slide.gd:68` | 1/30 s |
| Odbrojavanje nastavka runa | `game/scripts/run/run_controller.gd:537` | 0,1 s |
| Auto Merge tajmeri | `game/scripts/camp/arena_auto_merge.gd:238` | 0,25 s |

Uz to raste i sve što se učitava u pozadini (stranice huba, run scena, Muncher atlas na WorkerThreadPool, zvukovi — jedan po frejmu, redovi Journala po budžetu frejma).

**Detalj enginea:** u jednom frejmu SceneTree tajmeri idu **prije** tweenova. Zato „čekaj 0,45 s pa provjeri da je tween od 0,28 s završio" pada kad jedan spor frejm (≥ 0,17 s) pređe oba praga: tajmer okine, a tween u tom frejmu još nije koraknuo.

## Obrasci (kako čekati stanje)

1. **Stanje koje okidač postavi sinhrono** (kupovina, claim, dodir na dugme) → provjera odmah poslije okidača, bez `await` između. Tap = pritisak i puštanje u istom frejmu (`_tap_now`).
2. **„Završilo je"** → `await SmokeWait.until(<stanje>, <velik rok>)`, pa ista provjera kao prije (pravi bug i dalje pada, samo poslije roka).
3. **Stanje „usred" animacije / prozor** → uzorak svaki frejm od okidača u rječnik (viđeno / vrh), ili **sat vodi test**: vlasnikov `_process` ugašen, test sam zove `tick(1/60)` ili `_process(dt)` (`muncher_rig`, `arena_session_end`), ili tween se odvrti ručno (`Tween.custom_step`, ljuljanje kristala u `journal_claim`).
4. **Hub** → `SmokeWait.hub_page(MetaHubPages.MAIN)`, ne `_wait(2.5)` + `get_node`.
5. **Panel koji klizi** → `SmokeWait.until(not SheetSlide.is_running_on(panel))` prije tapa ili provjere položaja.
6. Ručne `Time.get_ticks_msec()` petlje od 3–8 s → `SmokeWait.until` s rokom 15–60 s i provjerom poslije.

## Pregled svih smokeova

Četiri pregleda (samo čitanje koda) su prošla 151 `*_smoke.gd`: run / vodič / zvuk, home / polje, hub / Settings / Shop, kamp / arena + ostali. Klase rizika:

- **visok** — poslije fiksnog čekanja provjera traži stanje *usred* animacije, ili čeka nešto što pod teretom traje duže (učitavanje, SheetSlide, odbrojavanje, Auto Merge), ili je razlika „čekanje − trajanje" < ~0,3 s;
- **srednji** — razlika 0,3–1 s; mjerenje brzine / broja frejmova prema fiksnom vremenu;
- **nizak** — negativne provjere („ništa se ne desi za 1 s"), čekanje bez provjere poslije, velike rezerve, stanje koje je sinhrono.

Rezultat: oko 60 visokih mjesta u 37 fajlova, ~40 srednjih, ostalo (~600 čekanja) nisko. Visoki su svi prepravljeni; srednji gdje je bilo jeftino i u istom fajlu.

### Tabela rizika i šta je urađeno

Grana `claude/b23-test-hardening-v3` (zadnja baza integracija `d370cae`; rezultati po pokretanju u [[06-production/wip/b23-test-hardening|b23-test-hardening]]). „Integracija" = smoke je u međuvremenu ojačala druga grana (#128, #145), pa je ostavljen kako jeste.

| Smoke | Rizik | Šta je pucalo pod teretom | Sad čeka |
|---|---|---|---|
| `journal_claim` | visok | ljuljanje kristala gledano 2,7 s pravog vremena | tween ljuljanja koraka test (`custom_step`) — u integraciji od `1c97f9b` |
| `muncher_rig` | visok | prozor odmrzavanja 0,25 s | test vozi Nibbsov sat (`tick(1/60)`) — u integraciji od `1c97f9b` |
| `run_lane_swipe` | visok | tap držan 2+ frejma postane držanje | tap u istom frejmu |
| `run_pickups` | visok | prozori leta i rasipanja 0,08–0,4 s | sat PickupFx-a vozi test; komadi se broje u frejmu puštanja |
| `run_revive_resume` | visok | scena 8 s; odbrojavanje (korak 0,1 s) 4 s; razmak na cilju 60 px | stanje; ubrzanje od početka rampe; granica razmaka raste s izmjerenim frejmom (najmanje 60 px) |
| `run_progress_stones` | visok | pop / finale / fade šine gledani poslije čekanja | tweenovi šine se koračaju ručno |
| `run_bush_v2` | srednji | „pending" poslije fiksnog čekanja | `pending == 0` |
| `levels_endless` | visok | najava 1,18 s poslije 12 frejmova; pilula 1,1 s; tres 0,45 s; skok 1,6 s | najava, pilula, tres po stanju; skok po `hop_finished` |
| `tutorial_flow` | visok | najava poslije 12 frejmova | najava traje |
| `level_path_swipe` | srednji | Camp → Home kroz 2 frejma | isti frejm |
| `audio` | visok | duck 0,08 / 0,48 s (tajmer prije tweena) | duck tween koraka test; učitavanje po napretku (integracija #128) |
| `home_layout` | visok | 400 frejmova; „skok > 600 px" na sporom frejmu | rok 15 s; odstupanje od putanje prelaza (`card_rect_at`) |
| `hub_coin_count` | visok | vrh popa i brojač poslije 0,1 s | `custom_step` popa i brojača |
| `scatter_burst` | visok | 0,12 s i trajanja leta | `custom_step`; svi komadi stigli |
| `meadow_trophy` | visok | pop koji počne i završi između frejmova | stanje se bilježi svaki frejm (`_fx_tween`) |
| `field_grey` | visok | tap 2 frejma; 0,4 s | tap u istom frejmu; cvijet postoji / efekat stao |
| `field_pip_walk` | srednji | ulaz u hub; Pip aktor | `hub_page`, Pip postoji |
| `daily_chest_look` | srednji | 1,0 s poslije tapa | kovčeg otvoren danas |
| `season_inventory` | srednji | ulaz u hub | `hub_page` (i čišćenje dev prekidača na ranom izlazu) |
| `daily_goals` | srednji | rokovi 3–4 s; header 1,3 s | rokovi 8 s; header po broju; stari hub izašao |
| `reduce_motion` | srednji | hub 3,0 s | `hub_page` (audit jednokratnih animacija iz integracije ostaje) |
| `field_pip_tap`, `daily_gift`, `ember_fen` | visok | tap 2 frejma, rokovi u pravom vremenu | integracija (`ae40b64`, `763eec9`) |
| `arena_session_end` | visok | pogled Pipa „najviše 10× u s" na frejmu ≥ 0,1 s | Arenin sat vozi test (`_process(dt)`) |
| `arena_redesign` | srednji | let ostatka 1 s | nema `VacuumFly` |
| `arena_v2_fields` | srednji | svjetlo 0,3 s; combo; Nibbsov rig | stanje; rig do 60 s |
| `arena_pour_light` | visok | jedan snimak na 0,5 s usred leta | uzorak svaki frejm od sipanja |
| `arena_auto_merge_hub` | visok | 4,5 s pravog vremena (Auto Merge korak 0,25 s) | let počeo (rok 20 s) |
| `basket_picker_v2` | srednji | sheet 0,5 s | `SheetSlide` stao |
| `camp_sell_sections` | srednji | zatvaranje Sell all | `is_sell_all_open` |
| `arena_first_merge` | srednji | Muncher atlas; klip lova | rig do 60 s; klip `m_hunt_` / `m_eat_` |
| `arena_tab_news` | visok | tačka taba 3 s pravog vremena | integracija (#145, `until_game`) |
| `upgrade_sheet_v2` | visok | sheet 0,5 s; „Done" 0,4 s; let cvjetića u pravim ms (+400); U3b: tap na karticu dok sheet klizi, lice „Lv N" (bljesak 0,4 s) | `SheetSlide` stao; tap u istom frejmu; let u vremenu igre; pop tačke u trenutku slijetanja (signal); U3b: sheet stao, natpis odmah poslije tapa |
| `home_basket_picker` | visok | 0,45 s vs tween 0,28 s | korpa skrivena |
| `settings_screen`, `hub_chrome`, `activity_stats`, `settings_slider_touch` | srednji | Settings 0,6–0,8 s | Settings stao / zatvoren |
| `coin_offers` | visok | toast, pilula „Need…", „burst" poslije 3–4 frejma | stanje (kupljeno, tekst postavljen); Shop probe iz talasa 2 ostaju |
| `premium_pip` | visok | „busy" 2 frejma vs stub 0,9 s; toast | „busy" viđen bilo kad do kupovine; toast po stanju (U2: `WEARING_STATE`) |
| `companion_picker` → `wardrobe_shop_link` | visok | Shop skrol 1,2 s; lekcija 4 s | Mochi izlazi iz igre (`claude/remove-mochi`): provjera g6 (Blossom → Shop) je prešla u `wardrobe_shop_link_smoke` već s ovim čekanjem (skrol do kartice, rok 30 s); `companion_picker` se briše, pa ga ova grana ne mijenja |
| `wardrobe` | visok | 1,2 / 0,45 / 1,0 s | `is_open` / `is_closing`, stranica Shopa |
| `text_clip_audit` | srednji | audit sheeta poslije 0,6 s (`SheetSlide` još putuje) | audit kad sheet stane |
| `rarity_colors_home` | visok | 1,5 s + 8 s; `open_page` prije sadržaja albuma ne radi ništa | stranica Journala, sadržaj albuma, izgrađena stranica sezone |

Nisko (bez izmjene): negativne provjere („ništa se ne desi za 1 s"), čekanje bez provjere poslije, stanje koje je sinhrono, i ~600 drugih čekanja s velikom rezervom.

<!-- REZULTATI -->

## Povezano

- [[06-production/_index|← Produkcija]] · [[integracija]] · [[K1-ocjena-i-tehnika]] · [[05-technical/godot/greske-katalog|greske-katalog]] #115 · [[05-technical/godot/dev-workflow|dev-workflow]]
