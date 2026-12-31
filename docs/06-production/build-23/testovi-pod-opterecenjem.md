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

<!-- TABELA-REZULTATA -->

## Povezano

- [[06-production/_index|← Produkcija]] · [[integracija]] · [[K1-ocjena-i-tehnika]] · [[05-technical/godot/greske-katalog|greske-katalog]] #115 · [[05-technical/godot/dev-workflow|dev-workflow]]
