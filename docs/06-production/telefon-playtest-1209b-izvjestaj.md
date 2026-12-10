---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, izvjestaj, playtest, run, polje, raritet]
povezano:
  - plan-fix-tel-8
  - telefon-playtest-1209-izvjestaj
  - CHECKPOINT
ai_sažetak: "Izvještaj FIX-TEL-8 (2026-12-09): rasipanje nagrade u runu i na polju, bug sivila, sjeme uz berbu (60 %, max 6/dan), drveni dnevni sanduk, raritet samo bojom bez zvjezdica, redizajn boostova i korpe; build 18 i šta provjeriti na telefonu."
---

# FIX-TEL-8 — izvještaj (2026-12-09)

> Plan: [[plan-fix-tel-8|FIX-TEL-8]] · prethodni krug: [[telefon-playtest-1209-izvjestaj|1209]] · slike: `fix-tel-8-slike/` (prije / poslije za svaki dio)

## 1. Šta je urađeno

### Rasipanje nagrade (run i polje)
- Novi zajednički efekat `ScatterBurst`: komadi se raspu lepezom pored izvora, kratko zastanu pa lukom odlete u brojač; brojač raste kad stigne zadnji komad. Reduce motion: jedan komad, ravno.
- **Run:** običan novčić, sjeme (twin = 2 komada) i grm idu istom animacijom. Samo ilustracija — `icon_coin` i crtež tog sjemena; krem pilula „+1" je uklonjena, krem disk oko sjemena također (i u grmu prije nego što ga pokupiš). Serija novčića daje do 5 komada.
- **Poruka „+2 Clover"** ispod brojača sjemena: samo mali crtež + tekst s obrubom, bez kruga i diska.
- **Polje (Home):** berba rasipa novčiće iz glave cvijeta do brojača novčića, a sjeme (ako padne) leti do brojača sjemena.
- Bench: bez novih čvorova po pickupu (bazen 24 komada); trošak grma +0,2 / +0,6 ms umjesto +1,4 / +3,2 ms.

### Bug: ubrani cvijet ne posivi odmah (#83)
- Uzrok: Pip dotrči da onjuši ubrani cvijet, a njuškanje je prekidalo animaciju berbe **prije** nego što je cvijet postao sivi T1. Drugi skriveni bug: tap je sakrivao promjenu iz Arene (novi cvijet se nije pojavio do izlaska s Homea).
- Ispravka: stanje cvijeta se postavlja odmah, animacija ga samo prikazuje; njuškanje i rast ne prekidaju berbu. Test `field_grey_smoke` je na starom kodu pao u 5 / 5 scenarija, sada prolazi.

### Sjeme uz berbu
- **60 %** šansa da uz novčiće padne 1 sjeme te vrste, najviše **6 dnevno** (bez reklama i kupovine — Pillar 2 OK).
- Sim: prvi pokušaj (10 / dan) ubrzavao je tempo do 11 % kod igrača s malo minuta dnevno, pa je strop spušten na 6. Najveći pomak sada −8 % (casual · boost do Lantern Festivala); average / skilled ~±2 %. Kroz cijelo putovanje ~110–630 sjemena naspram ~11 000 iz runova.

### Dnevni sanduk
- Pločica „Gift" na polju je sada **pravi drveni sanduk** sa zlatnim okovima u sva tri stanja: spreman (sjaj, iskrice), uzet (otvoren, prazan, prigušen), zaključan (katanac). Isti sanduk u popupu „Back in Nh". Stara lavanda kutija je bila skoro ista kao novo „spremno" stanje iz prošlog kruga — zato se nije vidjela razlika.

### Raritet samo bojom
- Korijen zabune: **★** je značila i raritet (★☆☆) i tier („★3 cvijet", „Two ★2 make a ★3"), a **zlatna** je bila i raritet 3 i tier 3 (Flowers tab, kristalni slot, korpa).
- Novo pravilo svuda: raritet = boja podloge/okvira/diska — **plava (1), ljubičasta (2), zlatna (3)**, jedan izvor (`UiPalette`). Tier = ilustracija + natpis „T2 / T3"; tier se nikad ne boji. Zvjezdica nema nigdje.
- Pokriveno: Camp (Seeds / Flowers čipovi, trejd, Season link, plaćene pločice), **Arena** (rub čipa po raritetu; zlatni hint prsten → krem s tamnim obrubom), Shop (Merge Hint, paketi sezona, Loot Burst), „Not enough seeds", album (kristalni slot neutralan + oznaka „T3"), kartice sezona na Homeu, loot ekran, Level Path, vodič, run (halo i prstenovi pickupa).
- Arena bench: bez regresije (idle 4,6–6,0 ms).

### Boostovi i Basket seed (redizajn)
- **Boostovi:** svaka kartica ima ikonu (magnet, vreća, dvije sjemenke), opis jednim redom, nivo kao 4 tačke + „Lv 2 / 4", efekat „sada → poslije" s novom vrijednošću istaknutom; dugme cijene: cvijet u disku boje svog rariteta, „×N" i coini; peach kad može, sivo kad ne može, „Need …" ispod.
- **Basket seed:** podnaslov s pravim pravilom („A seed in the basket gives +5% seed chance in … runs"), kartica po vrsti s cvijetom na podlozi boje rariteta i „N in bag"; izabrano = debeli rub + kvačica.

## 2. Korpa: izabrana vrsta pada češće (8f, tvoja odluka)

- Do sada: bilo koje sjeme u korpi = isti +5 % šanse da pickup bude sjeme; **koja** vrsta, nije mijenjalo ništa.
- Sada: izabrana vrsta pada **×2** češće u runu i u grmu te sezone (i dalje po svojoj rijetkosti — zlatno ostaje najrjeđe), a +5 % ostaje. Loot Burst van runa ignoriše korpu.
- Pločica korpe na polju piše **„×2“**; podnaslov: *„The basket seed drops 2× as often in … runs, and every seed is +5% more likely.“*
- Sim, najgori slučaj (igrač stalno drži zlatni tip sezone, koji otključava sljedeću sezonu):

| Mjera | bez razlike vrste (prije) | ×2 (sada) |
|---|---|---|
| Frost Orchard otključan (average · boost) | 163 min | 139 min (−14,7 %) |
| Frost Orchard otključan (skilled · boost) | 116 min | 96 min (−17,2 %) |
| Kraj besplatnog sadržaja, average 10 / 15 / 25 / 40 min dnevno | 61,1 / 41,9 / 25,6 / 16,8 dana | 57,1 / 39,1 / 25,1 / 16,0 |
| Kraj besplatnog sadržaja, skilled | 44,4 / 31,2 / 19,5 / 12,6 dana | 42,9 / 29,4 / 18,6 / 11,8 |

- Probao sam i ×1,5 — skoro isti pomak (otključavanje sezone traži broj T3 cvijeća od zlatnog tipa, pa i manji bonus pređe prag približno jednako brzo), a osjeća se slabije. Zato **×2**. Ako želiš sporiji tempo, broj je jedna konstanta (`LOADOUT_TYPE_WEIGHT`).

![korpa](fix-tel-8-slike/8f_20x9_korpa.png) ![polje](fix-tel-8-slike/8f_20x9_polje.png)

## 3. Testovi i build

`release-check.ps1` → **RELEASE OK**, verzija 1.0.1, **code 18**, 17,2 min. GUT 149 / 149; smoke 100 / 108 s tvojim saveom, preostalih 8 (Camp testovi kao u prošlim krugovima, `home_layout_smoke`, `season_home_smoke`) prolazi na čistom saveu; testovi iz exportovanog paketa OK. AAB: `game/export/android/merge_meadow.aab`, 69,5 MB.

Novi testovi: `scatter_burst_smoke`, `field_grey_smoke`, `rarity_colors_camp_smoke`, `rarity_colors_home_smoke`, `upgrade_sheet_v2_smoke`, `basket_picker_v2_smoke` (+ prošireni `run_pickups_smoke`, `run_hud_v2_smoke`, `field_harvest_smoke`, `daily_chest_look_smoke`).

Usput popravljeno: `home_layout_smoke` je povremeno padao pri gašenju (hub je u pozadini još učitavao scenu runa) — test sada sačeka `BackgroundLoad`. Izolovani runner briše `dev_flags.cfg` → debug „test korpa" (#84).

## 4. Šta provjeriti na telefonu

1. Run: pokupi novčić, seriju novčića, sjeme, twin i grm — komadi se raspu pored Pipa i odlete u brojač; nigdje bijele pilule ni diska.
2. Poruka „+1 Ime" ispod brojača sjemena: čitljiva na svijetloj i tamnoj sezoni.
3. Home polje: uberi više cvjetova brzo, i dok Pip šeta oko njih — svaki odmah posivi. Idi u Arenu, spoji do T3, vrati se i uberi novi cvijet.
4. Berba: novčići se raspu do brojača; često padne i sjeme koje leti do brojača sjemena; poslije 6 sjemena dnevno samo novčići.
5. Pločica Gift: drveni sanduk (spreman / uzet / zaključan), i popup „Back in Nh".
6. Raritet: Camp, Arena, album, Home kartice, Shop — plava / ljubičasta / zlatna isto svuda, nijedna zvjezdica; Flowers tab više nije žut.
7. Boostovi i Basket seed: novi izgled, kupovina radi, tap prstom.
8. Korpa: izaberi jednu vrstu, odigraj 2–3 runa — te vrste treba biti primjetno više nego ostalih iste boje.
