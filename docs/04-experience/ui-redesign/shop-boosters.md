---
type: iskustvo
status: aktivan
milestone: —
tags: [ui-redesign, shop, boosteri, support, mockup]
povezano: [_index, pristupacnost, design-pillars, boost-auto-merge]
ai_sažetak: Mockup novih Shop tabova Boosters i Support (pop-up s Arenom za Merge Hint i Auto Merge, pop-up sa stazom za Magnet / Twin Seeds / Loot Boost, isti pop-up iz Home › Boosts, fali cvijet → Camp, Loot Burst kartica, Support kad kupovine ne rade) — odobren za ugradnju (U3a; krug 7 = U3b, 2026-12-29), kod igre se ovdje ne dira.
---

# Shop · Boosters i Support (mockup)

Roditelj: [[04-experience/_index|Iskustvo]] · Pravila: [[01-vision/design-pillars|design-pillars]] (Pillar 2), [[04-experience/pristupacnost|pristupacnost]]

Mockup je u `design/ui-redesign/shop-boosters/`:

- `index.html` — klikabilni prototip (otvori u Edgeu). Desno panel sa stanjima.
- `png/` — svako stanje 1080×2400; `png/1920/` — isto na 1080×1920.
- `video/` — `merge-hint`, `auto-merge`, `loot-support`, a od kruga 7 i `magnet`, `twin`, `loot`, `missing-camp` (MP4 sa zvukom + GIF + spisak zvukova `*_sfx.json`).
- `spec.md` — svaki element, stanje, tap, animacija, Reduce motion, plan za Godot, FPS.

## Šta je novo

- **Tap na karticu = pregled.** Merge Hint i Auto Merge otvaraju sheet s pravom Arenom: livada, sjemenke, Pip i Muncher iz igre.
- **Merge Hint pregled:** prst drži sjemenku, najbliža dobije oznaku, prevuče, spoji u T2, pa u T3. Muncher za to vrijeme jede druge sjemenke i zaledi se na T3 (kao u igri). Ispod tri koraka.
- **Auto Merge pregled:** par leti jedan prema drugom i spoji se, a Muncher jede na drugoj strani polja. Tap na nivo pokaže pravu brzinu tog nivoa.
- **Dugme kupuje direktno** sa kartice i iz sheeta. Ista potvrda u dva tapa kao u igri (zlatna traka od 3 s). Kad nema dovoljno coina za Merge Hint ili Loot Burst: oblačić s tačnim manjkom. Kad nivo-boostu fali cvijeća ili coina: tres, pa Camp (krug 7, niže).
- **Krug 7 — Magnet, Twin Seeds, Loot Boost** (vlasnik, 2026-12-28): isti šablon kao Auto Merge. Kartica u novoj sekciji „Run boosts” s vinjetom staze; sheet s pravom stazom iz igre (Pip u trku, pickupi, HUD trke), 4 nivoa, red „Preview: Lv N … · Now …” i dugme koje kupuje samo sljedeći nivo. Brojevi su iz koda: domet 95 / 150 / 205 / 260, parovi 8 / 16 / 24 / 32 %, loot ×1.25 / ×1.5 / ×1.75 / ×2.0. Pregled je tih (B1 A).
- **Krug 7 — Home › Boosts:** pločica gore desno (4 reda tačaka = nivoi) otvara sheet s 4 kartice kao u igri. Tap na karticu otvara **isti** pregled kao u Shopu; tap na cijenu kupuje kao danas. Kupljen nivo je isti na oba mjesta.
- **Krug 7 — fali cvijet → Camp** (FIX-TEL-9d, iz Shopa i s Home): dugme se trese, stranice kliznu u Camp. Cvijet postoji: izabran chip, crveni prsten, „Need 3 more Barn Tulip”. Cvijeta nema: siva kartica „0 / 5” i „Catch its seeds in runs” (ili „Merge its seeds in the Arena”). Fale samo coini: Camp · Seeds i prsten oko coin chipa. Nikad u Shop (Pillar 2).
- **Loot Burst bez pop-upa.** Kartica pokazuje šta dobiješ (+5 ★3, medaljon iz novog arta) i koliko te dijeli od sljedeće sezone. Kupovina radi kao danas u igri: traka skoči, „−1,000”, toast „+5 Pumpkin”. Shop ne otvara sezonu; kad je cilj dostignut, dugme postaje „Open on Home” i vodi na Home (odluka B3 B).
- **Pokret i zvuk kao u igri** (Faza 2): pritisak 4 px, sheet klizi 0,32 s bez opruge, iskre izbačene, zvukovi iz `sounds.json` u istim trenucima kao u igri.
- **Support kad kupovine ne rade:** mirna napomena i „Not available”. Restore se ne prikazuje.
- **Free coins** (rewarded, grana `claude/b24-rewarded`) na vrhu Supporta. Tačkice umjesto odbrojavanja.
- **Skalabilno:** novi booster je jedan red u katalogu. Prazna sekcija se ne crta.
- **Reduce motion:** pregled je 3 mirne slike umjesto petlje; bez tresenja, leta i skaliranja.

## Odluke (moje preporuke)

1. **Auto Merge je i u Shopu.** Kartica + pregled + kupovina sljedećeg nivoa. Cijena i funkcija iste kao u Boosts sheetu na Home. Boosts sheet ostaje.
2. **Starter Pack bez prozora od 7 dana.** Nema „6d left”. To je odbrojavanje i FOMO (Pillar 2).
3. **Support tab se prikazuje i kad kupovine ne rade**, sa „Not available” i napomenom. Razlog: traka od 4 taba ostaje stabilna, igrač zna šta postoji, a napomena kaže da se sve može zaraditi igrom. Skriveno bi izgledalo kao greška kad kupovine prorade.
4. **Kartice su mirne, animacija je samo u sheetu.** Lista ne troši FPS.

Odluke vlasnika (2026-12-28, prihvaćene preporuke iz `pitanja-zvuk-pokret-fps.md`):

- **O1 · Support tab i kad kupovine ne rade** (pitanje 3): da. Mockup je to već imao. Seasons i Looks dodaju 4. tab.
- **B1 A · Pregled je tih** (pitanje 6): zvukovi Arene u petlji izbačeni. Sviraju samo igračevi tapovi.
- **B2 A · Muncher na šavu petlje izblijedi** (pitanje 7): ostaje kako jeste.
- **B3 B · Loot Burst na cilju ima dugme „Open on Home”** (pitanje 9): breskva, kućica, `ui_play`, kao Seasons S1.

## Pitanja za vlasnika

1. Auto Merge u Shopu: može li se kupiti i ovdje, ili samo pregled s linkom na Boosts sheet? (Preporuka: kupovina i ovdje.) **Odlučeno: kupovina i ovdje** (`plan-ugradnje.md` § 3).
2. Starter Pack: brišemo prozor od 7 dana? (Preporuka: da.) **Odlučeno: da** (`plan-ugradnje.md` § 3).
3. Support kad kupovine ne rade: prikazati sa „Not available” ili sakriti cijeli tab? (Preporuka: prikazati.) **Odlučeno 2026-12-28: prikazati (O1).**
4. „Example booster” sa zalihom (×3) je samo pokazni primjer skalabilnosti. Ostaje van igre? **Odlučeno: ostaje van igre** (`plan-ugradnje.md` § 3).
5. Loot Burst kad su sve besplatne sezone otvorene: kartica i sekcija nestanu (kao sada). U redu? **Odlučeno: da** (`plan-ugradnje.md` § 3).

Pitanja iz Faze 2 (pokret i zvuk, 2026-12-27):

6. **Zvuk u pregledu.** Prototip pušta zvukove Arene samo u prva dva kruga petlje (odluka 2026-12-27). `novi-zvukovi.md` pravilo 4 kaže da su demo petlje tihe (B19, B22). Koje važi? Ako važi „prva dva kruga”, treba ažurirati `novi-zvukovi.md`. **Odlučeno 2026-12-28: tiho (B1 A).**
7. **Muncher na šavu petlje** blijedi 0,3 s. Arena nema petlju, pa igra ovo ne pokazuje. U redu, ili da Muncher odšeta s polja? **Odlučeno 2026-12-28: izblijedi (B2 A).**
8. **Loot Burst bez leta.** Igra danas nema let (`ss:704–715`): traka skoči, „−1,000”, toast „+5 Pumpkin”. Treba li ipak kratak let (npr. ScatterBurst cvijeća u traku) da se jasnije vidi šta je kupljeno? **Odlučeno: bez leta (P10)** (`plan-ugradnje.md` § 3).
9. **Loot Burst kad je cilj dostignut.** Shop ne otključava, sezonu otvara igrač na Home. Prijedlog teksta: „Open Frost Orchard on Home”. Treba li dugme ili link na Home? I `novi-zvukovi.md` B14 („Loot Burst otključa sezonu → `unlock`”) onda ne važi za Shop. **Odlučeno 2026-12-28: dugme „Open on Home” (B3 B).**
10. **Merge Hint kupljen:** bez toasta, kao coin kupovina izgleda u igri (`ss:540`): „✓ Yours” + prsten, pa „Yours”. `novi-zvukovi.md` B9/B24 traži toast sa `ui_toast`, a toast u Shopu je u igri tih. U redu ovako? **Odlučeno: bez toasta (P11)** (`plan-ugradnje.md` § 3).
11. **Kriva sheeta.** U zadatku je pisalo QUINT EASE_OUT. Kod igre (`sheet_slide.gd:70`) računa `1 − (1 − u)³`, to je CUBIC OUT. Prototip prati kod igre. **Odlučeno: CUBIC (P12)** (`plan-ugradnje.md` § 3).
12. **Auto Merge nivo iz Shopa** svira `upgrade` kao Boosts sheet na Home (`mm:871`), ne `coins_spend`. U redu? **Odlučeno: `upgrade`, i za sva 4 traka (P13)** (`plan-ugradnje.md` § 3).

Iz poređenja 4 mockupa (`design/ui-redesign/_konzistentnost.md`, krug 6, 2026-12-28):

13. **Pritisak za čip nivoa i karticu s pregledom.** Igra te elemente nema. Danas se ne pomjeraju na pritisak. Prijedlog: lice 4 px kao HubPressable. **Odlučeno: pritisak kartice 0,08 s kao u Ormaru (O7)** (`plan-ugradnje.md` § 3).
14. **Esc / Android back za sheet.** Prototip ga nema. Prijedlog: samo zatvori sheet (`ui_close`, bez `ui_back`), kao Journal. Bolje da dođe iz kita (`ui.sheet`, stavka K3). **Odlučeno: K3 — povlačenje > 160 px i Esc zatvaraju sheet, iz kita** (`plan-ugradnje.md` § 3).

Iz kruga 7 (2026-12-29):

Odluke za 15–17 su donesene po preporuci (2026-12-29). Vlasnik je rekao da otvorena pitanja idu po preporuci; prenio koordinator.

15. **Jedan ili dva tapa.** Cijena na Home kartici kupuje jednim tapom (igra danas, `upgrade` + „Done”). Dugme u pregledu (Shop i Home) traži potvrdu u dva tapa, kao Shop. **Odlučeno: ostaje ovako.** Zašto:
    - Home kartica je kupovina koju igrači već znaju iz igre. Red na kartici već kaže šta se dobija („Reach 95 → 150”), pa je igrač odlučio kad tapne cijenu.
    - Pregled je mjesto gdje se gleda pa kupuje. Igrač tapka nivoe 1–4 odmah iznad dugmeta, pa ga druga potvrda čuva od slučajne kupovine.
    - Dugme u pregledu je isto Shop dugme (`ShopBuyButton`). Ponaša se isto bez obzira odakle je pregled otvoren. Sve kupovine u Shopu idu u dva tapa (Merge Hint, Loot Burst).
    - Kupovina u pregledu pokaže „−N” ispod coin chipa (kao Shop), a Home kartica ne pokazuje (kao igra danas).
16. **Magnet i Loot u pregledu Twin Seeds / Loot Boosta** stoje na Lv 0, da se vidi samo taj boost. **Odlučeno: da.** Pregled jednog boosta drži sve ostale boostove trke na Lv 0, bez obzira na nivoe igrača. Zašto: igrač poredi nivoe 1–4 jednog boosta. Sa uključenim Magnetom igrača Loot pregled ne bi krenuo od „from 12”, pa se množilac ne bi jasno vidio. Ovako svi igrači vide iste brojeve, a oni odgovaraju tabeli u `spec.md` § 2.
17. **„Uses flowers saved for Frost Orchard”.** **Odlučeno: pravilo igre ostaje kakvo jeste.** Nadogradnja smije potrošiti sve ★3 cvijeće, a ekran javlja kad kupovina zadire u ono što čuva sljedeća sezona (`game_state.gd:3156` `upgrade_uses_kept_flowers`, tekst `ui_home_field.gd:120`). Mockup pravilo samo približno prikazuje i nije izvor. **Dopuna:** isti red se pokazuje i u pregledu, umjesto rečenice „Same price as …”. Kupovina iz pregleda zaobilazi Boosts sheet na Homeu, pa bi se upozorenje inače izgubilo (Pillar 2: igrač zna šta troši).

## Pokret, zvuk i FPS

Faza 1 (2026-12-27) je popisala svaku animaciju i zvuk prototipa i uporedila ih s kodom igre.
Faza 2 (2026-12-27) ih je uskladila preko kita v1.1 (`0e91e5e`: `kit/motion.js`, `kit/audio.js`).
Pravilo: **igra je uzor**.

- Šta igra već ima radi isto kao u igri.
- Šta je vlasnik tražio, a igra nema, ostaje, ali s tokenima igre i u budžetu: prst i Muncher u pregledu Merge Hinta, šablon kartice, Loot Burst bez pop-upa.
- Ukrasi koje igra nema i vlasnik ih nije tražio su izbačeni: iskre, bljesak, opruga, let cvijeća, veo.

Skraćenice za fajlove igre (`game/scripts/`): `sbb` = `ui/shop_buy_button.gd`, `ss` = `ui/shop_screen.gd`,
`v2` = `visual/ui_shop_v2.gd`, `mac` = `camp/merge_arena_controller.gd`, `chip` = `camp/arena_seed_chip.gd`,
`pest` = `camp/arena_pest.gd`, `mm` = `ui/main_menu.gd`, `ucp` = `ui/ui_coin_price.gd`.

### Inventar animacija i status

Vremena su u sekundama, pomaci u px igre (širina 1080). Kolona „Status” kaže je li red usklađen s igrom, a ako nije, zašto.

**Lista (Boosters) i dugmad**

| Element · okidač | Igra (uzor) | Prototip, Faza 2 | Status | Reduce motion |
|---|---|---|---|---|
| Pritisak dugmeta | lice 4 px dolje, odmah; donji rub sjene ostaje (`sbb:185`) | isto (sjena 10 → 6); radnja na puštanje; van liste (tabovi, sheet) zvuk na pritisak (kit `ui.tapSound`), u listi i zvuk na puštanje; prag 12 px igre | usklađeno | isto (igra isto) |
| Pritisak taba | labela ×0,97, odmah (`shop_tab_bar.gd:144`) | isto | usklađeno | isto |
| Promjena stanja dugmeta | ×1,06 za 0,088 s, nazad 0,132 s, BACK OUT (`sbb:195`) | isto | usklađeno | bez popa (`peak` = 1) |
| Potvrda u dva tapa | traka 8 px, 12 px iznad dna, 1 → 0 linearno za 3,0 s (`sbb:76`) | isto; boja mint (kit v1) | usklađeno (pokret); boju je odlučio kit | traka ostaje |
| Kupljeno: Merge Hint, Auto Merge nivo | „✓ Yours” 0,6 s + prsten `#FFF5D1` r = h·0,3 → 1,6, 12 px, 0,42 s CUBIC OUT (`sbb:94`, `ucp:160`) | isto; Auto Merge piše „✓ Lv N” | usklađeno | bez prstena (`fx()` = false) |
| Nema dovoljno | tres −12/12/−8/8/0 po 0,064 s; coin čip ×1,06 + prsten 6 px `#FFD56B`; oblačić 0,9 → 1 za 0,15 s BACK OUT iz repa, 1,6 s, nestane odmah | isto (čip: kit `pulse()`); rep oblačića prati dugme | usklađeno | bez tresa i rasta; prsten čipa ostaje |
| Potrošnja coina | broj skoči odmah; roze „−N” pada 60 px, 0,6 s CUBIC IN (`float_pop.gd:111`) | isto | usklađeno | isto (igra isto) |
| Toast u Shopu | pilula s mint ✓; alfa 0,2 s, stoji 1,6 s, izlaz 0,25 s, bez pomaka, tih (`ss:979`) | isto | usklađeno | isto (igra ne zove `UiMotion`) |
| Tabovi | klizač i stranice 0,2 s CUBIC OUT, nova stranica ±48 px (`ss:340`, `shop_tab_bar.gd:64`) | isto; klizač je novi element, izgled kad stoji je isti | usklađeno | fade ostaje, bez pomaka (kit `tabSwitch`; igra tu ne zove `UiMotion`) |
| Sheet · otvaranje | od +h, 0,32 s CUBIC OUT; zastor 0,22 s linearno; oba kroz `UiMotion.dur` (`sheet_slide.gd:70`, `mm:1571`) | isto; opruga izbačena | usklađeno | 0,176 s / 0,121 s |
| Sheet · zatvaranje | od trenutne pozicije dolje 0,28 s CUBIC IN (kroz `dur`); zastor 0,28 s linearno (`mm:1583`) | isto | usklađeno | 0,154 s; zastor 0,28 s |
| Sheet · povlačenje | > 160 px zatvara; inače nazad 0,18 s CUBIC OUT (`mm:1603`) | isto | usklađeno | isto |
| Loot Burst · kupovina | bez leta i bez pop-upa: `coins_spend`, „−N”, traka i broj skoče, toast „+5 Pumpkin” (`ss:704–715`) | isto; let 5 cvjetova izbačen | usklađeno | isto |
| Loot Burst · cilj dostignut | Shop ne otključava; kartica ostaje na istoj sezoni dok je igrač ne otvori na Home (`boosters.gd:62`, `season_stage.gd` `_unlock`) | traka puna „42 / 40”, opis „Frost Orchard is ready to open”, dugme „Open on Home” (`ui_play`, tihi toast); otključavanje i prelaz na Lantern Meadow izbačeni | usklađeno; dugme po odluci B3 B | isto |
| Zauzeto (tri tačke) | samo alfa 0,3 → 1 kosinusom, ciklus 0,9 s, svaka kasni 0,15 s (`sbb:271`) | isto; skakanje 8 px izbačeno | usklađeno | mirne, alfa 0,65 |
| Vinjete na karticama | statične (`shop_booster_card.gd:133`) | statične | usklađeno | isto |

**Pregled Merge Hint (sheet, petlja 10 s)**

| Element · okidač | Igra (uzor) | Prototip, Faza 2 | Status | Reduce motion |
|---|---|---|---|---|
| Prst (demo) | ne postoji u Areni | ulaz 0,55 s, pritisak, valić | nije u igri: vlasnik je tražio prst | 3 mirne slike |
| Podizanje sjemenke | ×1,12, −3°, 0,12 s CUBIC OUT (`chip:20`) | isto | usklađeno | mirna slika |
| Puls para | 0,7 s, alfa 0,55–1 (`chip:24`) | isto | usklađeno | stalno 1 |
| Oznaka (4 ugla) | ulaz 0,18 s back-out od 1,35; izlaz 0,12 s → 1,2 (`merge_hint_mark.gd:56`) | isto | usklađeno | mirna slika |
| Spajanje T2 | pop ×1,3 (0,104 + 0,156 s), prsten 0,26 s, bez čestica (`chip:270`) | isto; 8 iskri izbačeno | usklađeno | mirna slika |
| T3 | T3 čip odmah ode; prsten 260 px, 12 px, 0,4 → 1,9, alfa 0,75 → 0, 0,22 s CUBIC OUT; kristal čeka 0,22 s, pa leti 0,52 s CUBIC IN do (širina − 120, 90), skala → 0,45, blijedi u drugoj polovini (`mac:1847–1880`) | isto; bljesak, 12 iskri i bočni luk izbačeni | usklađeno | bez prstena, kristal leti odmah (igra isto); mirna slika je trenutak spoja |
| Muncher | hoda 110,5 px/s, jede 0,5 s, zaleđen 1 s na T3 (`game_state.gd:34`, `pest`) | isto; novi zalogaj ne počinje ako ne bi završio prije usisavanja, tada zadrijema | usklađeno | izraz bez pokreta |
| Pip reakcije | `merge_t2` / `merge_t3` iz riga igre (`UiPip`) | isto | usklađeno | `arena_idle` mirno |
| Šav petlje | Arena nema petlju. Kraj sesije: sjemenke se usisaju u vreću, 0,38 s CUBIC IN, razmak 0,05 s, skala → 0,34 (`mac:1938`). Početak: usipaju se, 0,6 → 1, 0,42 s BACK OUT, razmak 0,04 s (`chip:242`) | veo izbačen; 0,9 s prije kraja usisavanje, na početku usipanje, oboje iz sredine dna (igra uzima sredinu dna kad vreće nema, `mac:1934`) | usklađeno (pokreti igre); Muncher na šavu blijedi 0,3 s, toga u igri nema (pitanje 7) | — |
| Traka petlje | ne postoji | traka napretka na dnu pozornice | nije u igri: dio pregleda koji je vlasnik tražio; pokazuje gdje je petlja | stoji |

**Pregled Auto Merge (sheet)**

| Element | Igra (uzor) | Prototip, Faza 2 | Status | Reduce motion |
|---|---|---|---|---|
| Interval, nišan, let | 8/6/4/2 s; nišan 0,25 s; let 0,32 + d/2400 (≤ 0,55) CUBIC IN_OUT, S-luk 18 % (≤ 48), rast 1,06 (`arena_auto_merge.gd:35`) | isto (sine → cubic in-out) | usklađeno | ravno 0,30 s, bez rasta (igra isto); mirne slike |
| Vrtlog na spoju | 0,32 s, r 46 → 104, 2 luka, četvrt okreta (`arena_auto_merge_fx.gd:8`) | isto | usklađeno | bez vrtloga |
| Iskre na spoju | nema | izbačene (bilo 6) | usklađeno | — |
| Značka | pop 1,12 kad let krene: CUBIC OUT 0,072 s, pa CUBIC IN 0,108 s (`mac:2361`, `arena_auto_merge_badge.gd:76`) | isto (bio je sinus na slijetanju) | usklađeno | bez popa |
| Dužina petlje | — | max(2 × interval + 1,4 s, drugi spoj + 1,2 s); Lv 4: 5,4 → 5,9 s, da stane usisavanje | usklađeno (pokreti igre) | — |

**Support**

| Element · okidač | Igra (uzor) | Prototip, Faza 2 | Status | Reduce motion |
|---|---|---|---|---|
| Free coins · tap | grana `b24-rewarded` (`ss:283`): tačke; pilula mint 0,6 s, samo boja; `coin`; ScatterBurst u coin čip (≤ 6 komada, lepeza 0,16 s, let 0,35 s SINE IN, luk 140, `reward_tick` po komadu, čip odskoči); odbrojavanje 0,25 + 0,1·log10 Δ s kad stigne zadnji; bez toasta | isto (kit `MM.anim.scatter`, `countTo`); skaliranje pilule i toast „+40 coins” izbačeni | usklađeno | pilula ista; 1 coin, ravno 0,35 s; broj skoči |
| Remove Ads / Starter Pack · tap | tačke dok trgovina odgovara; uspjeh `purchase_ok` + toast „Ads are off” / „Pack added” (`ss:709–711`) | isto; Starter Pack odbroji +1,000 | usklađeno | tačke mirne |
| „Not available” · tap | u igri tab nije vidljiv kad IAP ne radi (`v2:145`) | `ui_denied`, tres, oblačić | po odluci 3 (tab ostaje); ponaša se kao „nema dovoljno” | bez tresa |
| Restore purchases | toast „Purchases restored” (`ss:740`) | isto, tih | usklađeno | isto |
| Pip Blossom (Starter Pack) | `UiPip` idle; RM `idle_loops()` = false | isto; staje van ekrana | usklađeno | mirna prva slika |
| Reklama | AdMob video | traka 2,2 s, zamjena u mockupu | nije u igri: samo mockup | isto |
| Krug dodira u videu | — | pokazuje gdje je prst tapnuo | samo za video, nije dio UI-ja | isto |

Budžet (`vizuelni-jezik.md` § 9) je ispunjen: čestica više nema, najviše 2 petlje po ekranu
(sheet: pregled; Support: Pip + tačke), bez blura. Svaka animacija ima Reduce motion verziju kroz `MM.motion` (= `UiMotion`).

### Mapa zvukova

Svi zvukovi su iz `game/data/audio/sounds.json` i sviraju kroz `kit/audio.js` po pravilima `AudioManager`-a
(cooldown, glasovi, lanac). **Novi zvuk nije potreban.** Haptika je u zagradi; preglednik je nema.

| Trenutak | Zvuk (haptika) | Izvor u igri | Status |
|---|---|---|---|
| Prvi tap na dugme s cijenom | `ui_tap` | `sbb` `_tap_sound()`, `hub_pressable.gd:119` | usklađeno |
| Drugi tap (potvrda) | tap je tih; `coins_spend` (25 ms) | `audio_manager.gd:106`, `ss:550` | usklađeno |
| Auto Merge nivo kupljen | `upgrade` (25 ms) umjesto `coins_spend` | Boosts sheet, `mm:871` (isti čin) | usklađeno (pitanje 12) |
| Nema dovoljno · „Not available” | `ui_denied` | `sbb:169` | usklađeno |
| Tap na karticu s pregledom | `ui_tap`, pa `ui_open` | `hub_pressable.gd:119`, `mm:1573` | usklađeno |
| Sheet zatvaranje (×, zastor, povlačenje) | × `ui_back`, pa `ui_close`; zastor i povlačenje samo `ui_close` | `mm:1590`, × `wardrobe_sheet.gd:932` (kit `ui.sheet`) | usklađeno |
| Tab | `ui_tab` | `shop_tab_bar.gd:137` | usklađeno |
| Nivo u Auto Merge sheetu | `ui_tap` | `hub_pressable.gd:119` | usklađeno |
| Toast u Shopu | tih | `ss:979` (`_Toast` nema zvuk) | usklađeno |
| Loot Burst kupljen | `coins_spend`; toast tih | `ss:704–715` | usklađeno; `crystal_fly` i `unlock` iz Faze 1 izbačeni (nema leta ni otključavanja) |
| Free coins | `ui_tap`; `coin`; `reward_tick` po komadu (lanac) | grana `b24-rewarded`, `ss:292`, `scatter_burst.gd` | usklađeno |
| Remove Ads / Starter Pack | `ui_tap`; `purchase_ok` (35 ms) | `audio_manager.gd:112` | usklađeno |
| Restore purchases | `ui_tap`; toast tih | `ss:740` | usklađeno |
| Loot Burst „Open on Home” | `ui_play`; toast tih | `shop_buy_button.gd` `_tap_sound()`, kao Seasons | odluka B3 B |
| Pregled: početak petlje | tiho (u Areni `pour`, pa `seed_land`) | `mac:997`, `chip:267` | tiho, B1 A |
| Pregled: podizanje sjemenke | tiho (u Areni `seed_pick`) | `mac:766` | tiho, B1 A |
| Pregled: T2 | tiho (u Areni `merge`) | `mac:1808` | tiho, B1 A |
| Pregled: T3 | tiho (u Areni `merge_t3`, pa `crystal_fly`) | `mac:1802`, `mac:1892` | tiho, B1 A |
| Pregled: oznaka se pojavi | tiho | `merge_hint_mark.gd` nema zvuk | usklađeno |
| Pregled: Auto Merge | tiho (u Areni `auto_merge`, pa `merge`) | `mac:2360`, `mac:1805` | tiho, B1 A |
| Pregled: Muncher | tiho (u Areni `muncher_chomp` ×2, `muncher_freeze`, `muncher_thaw`, `muncher_yawn`) | `pest:272`, `pest:281`, `pest:508`, `pest:206`, `pest:511` | usklađeno |
| Pregled: kraj petlje | tiho (u Areni `vacuum` po sjemenki) | `mac:1955` | tiho, B1 A |

Pravila:

- **Pregled je tih** (odluka vlasnika B1 A, 2026-12-28; `novi-zvukovi.md` pravilo 4). Zvuk bez igračeve radnje zbunjuje. U sheetu sviraju samo igračevi tapovi.
- Reduce motion ne mijenja zvuk igre. Ali pregled je u RM niz mirnih slika: tu nema pokreta, pa nema ni zvuka.
- Iz `audio-direction.md`: greške su meke; muzika se stišava samo za T3, kupovinu i otključavanje; glasnoću drže busovi, ne kod.
- Videi (`video/*.mp4`) imaju zvuk iz `Sfx.log`, limiter −1,5 dBFS. Spisak zvukova je u `video/*_sfx.json`.

### FPS, Faza 1: SVG → canvas

Mjereno 2026-12-27 u dijeljenom headless Edgeu (UI kit v1): ekran 405×900 pri DPR 2,667. CPU je usporen 1×, 4× i 6× (4× i 6× glume slabiji telefon). Svaka scena je pokrenuta 3 puta, „prije” i „poslije” jedna za drugom. U tabeli je medijan.

- **fps** = 1000 / prosječan razmak između frejmova. **p95 / p99** = najduži frejmovi u ms, to oko vidi kao trzaj.
- **Pod** (prazna stranica) pokazuje koliko trza sam usporeni Edge. Na 4× i 6× ni prazna stranica nema 60 fps, pa su brojke na 4×/6× samo za poređenje.
- Sheet, Loot i Support su mjereni zadnji put (`bench/ab-final.*`), dok nijedna druga sesija nije koristila Edge. Lista i skrol su iz ranijeg mjerenja (`bench/ab-before-after.*`, 1–3 druge sesije u isto vrijeme). Isti „prije” je tada bio sporiji (sheet ~15 fps), pa je razlika između dva mjerenja šum, a ne kod.

| Scena | CPU | prije: fps · p95 · p99 ms | poslije: fps · p95 · p99 ms | JS/frejm prije → poslije | DOM prije → poslije |
|---|---|---|---|---|---|
| prazna stranica (pod) | 1× | 58 · 17 · 33 | isto | 0.0 → 0.0 ms | 4 → 4 |
| prazna stranica (pod) | 4× | 31 · 167 · 333 | isto | 0.0 → 0.0 ms | 4 → 4 |
| prazna stranica (pod) | 6× | 24 · 233 · 450 | isto | 0.0 → 0.0 ms | 4 → 4 |
| lista | 1× | 60 · 17 · 17 | 60 · 17 · 17 | 0.0 → 0.0 ms | 779 → 239 |
| lista | 4× | 28 · 167 · 400 | 36 · 33 · 333 | 0.0 → 0.0 ms | 779 → 239 |
| lista | 6× | 30 · 150 · 283 | 27 · 183 · 283 | 0.1 → 0.0 ms | 779 → 239 |
| lista, skrol | 1× | 60 · 17 · 17 | 59 · 17 · 17 | 0.2 → 0.2 ms | 965 → 253 |
| lista, skrol | 4× | 34 · 33 · 367 | 28 · 217 · 383 | 0.1 → 0.2 ms | 965 → 253 |
| lista, skrol | 6× | 26 · 150 · 350 | 27 · 167 · 467 | 0.2 → 0.2 ms | 965 → 253 |
| sheet Merge Hint | 1× | 34 · 117 · 150 | 53 · 33 · 50 | 1.6 → 4.1 ms | 1204 → 272 |
| sheet Merge Hint | 4× | 25 · 167 · 233 | 34 · 117 · 167 | 2.4 → 6.3 ms | 1204 → 272 |
| sheet Merge Hint | 6× | 32 · 100 · 150 | 35 · 83 · 133 | 2.2 → 6.3 ms | 1204 → 272 |
| sheet Auto Merge (Lv 4) | 1× | 42 · 67 · 117 | 50 · 33 · 67 | 1.5 → 3.8 ms | 1221 → 282 |
| sheet Auto Merge (Lv 4) | 4× | 38 · 83 · 150 | 40 · 50 · 150 | 2.8 → 5.0 ms | 1221 → 282 |
| sheet Auto Merge (Lv 4) | 6× | 30 · 117 · 200 | 36 · 67 · 133 | 2.6 → 5.0 ms | 1221 → 282 |
| sheet, Reduce motion | 1× | 37 · 83 · 167 | 58 · 17 · 33 | 1.1 → 2.9 ms | 1205 → 273 |
| sheet, Reduce motion | 4× | 41 · 67 · 100 | 43 · 50 · 100 | 2.4 → 4.5 ms | 1205 → 273 |
| sheet, Reduce motion | 6× | 45 · 50 · 117 | 39 · 67 · 117 | 2.3 → 5.5 ms | 1205 → 273 |
| Loot Burst let | 1× | 59 · 17 · 17 | 57 · 17 · 50 | 0.2 → 0.2 ms | 783 → 243 |
| Loot Burst let | 4× | 57 · 17 · 33 | 57 · 33 · 33 | 0.4 → 0.4 ms | 783 → 243 |
| Loot Burst let | 6× | 57 · 17 · 33 | 53 · 33 · 50 | 0.5 → 0.3 ms | 783 → 243 |
| Support + Free coins | 1× | 57 · 17 · 50 | 58 · 17 · 17 | 0.7 → 1.1 ms | 783 → 243 |
| Support + Free coins | 4× | 52 · 33 · 50 | 50 · 50 · 67 | 1.1 → 2.3 ms | 783 → 243 |
| Support + Free coins | 6× | 50 · 50 · 83 | 43 · 67 · 117 | 1.6 → 3.3 ms | 783 → 243 |

| Scena (CPU 1×) | prije: ukupno (glavna nit · raster) | poslije: ukupno (glavna nit · raster) | tragova |
|---|---|---|---|
| prazna stranica (pod) | 45 (36 · 0) ms/s | isto | 6 |
| lista | 65 (42 · 9) ms/s | 152 (103 · 0) ms/s | 5 |
| lista, skrol | 149 (80 · 11) ms/s | 345 (216 · 6) ms/s | 4 |
| sheet Merge Hint | 1344 (169 · 1138) ms/s | 919 (827 · 20) ms/s | 6 |
| sheet Auto Merge (Lv 4) | 1405 (220 · 1121) ms/s | 929 (812 · 41) ms/s | 6 |
| sheet, Reduce motion | 1301 (193 · 1098) ms/s | 883 (795 · 24) ms/s | 6 |
| Loot Burst let | 380 (101 · 227) ms/s | 469 (168 · 207) ms/s | 6 |
| Support + Free coins | 463 (155 · 282) ms/s | 400 (229 · 78) ms/s | 6 |

Druga tabela je iz Chrome tracea: koliko ms rada u sekundi troši naš proces na glavnoj niti (JS, stil, crtanje u canvas) i na raster nitima (pretvaranje u piksele). Sekunda ima 1000 ms po niti.

**Šta je promijenjeno** (izgled isti: `tools/paint_diff.py`, 40 stanja, najviše 0,092 % piksela razlike, samo rubovi):

1. **Canvas umjesto SVG-a** (`js/paint.js`). Mini-Arena u sheetu, vinjete na karticama i Pip u Supportu crtaju se u jedan `<canvas>`. SVG ostaje model scene, ali nije u stranici. Livada se crta jednom i kešira. Vektorske slike se jednom pretvore u bitmapu. Prozirnost grupe ide kroz pomoćni sloj, kao u SVG-u. DOM: lista 779 → 239, sheet 1204 → 272 elementa. Raster u sheetu: ~1100–1250 → 20–40 ms/s.
2. **Jeftin filter pri crtanju bitmape** (`smooth=low`). Bitmapa je već 1–2× veličine na ekranu, pa „high” filter nije davao vidljivu razliku. A/B (`bench/smooth-ab.json`): sheet na 1× ~33 → ~47 fps.
3. **Samo transform/opacity u animacijama.** Let cvijeća, „−N”, traka reklame i traka pregleda više ne mijenjaju `left/top/width` svaki frejm. Cvijeće u letu ima svoj sloj (`will-change`).
4. **Pip u Supportu staje kad nije vidljiv** (drugi tab, van ekrana, Reduce motion).

**Rezultat:**

- Sheet na 1×: 34–42 → 50–58 fps, p99 117–167 → 33–67 ms. Ukupan rad 1300–1400 → 880–930 ms/s.
- Na 4×/6× sheet dobija manje (25–45 → 34–43 fps). Raster je skoro nula, ali sad glavna nit crta canvas, ~4–6 ms po frejmu. To je cijena JS crtanja u pregledniku. Godot crta pregled na GPU-u, pa ovo ne prenosi (rizik 1 i 2).
- Lista, Loot i Support: 60 fps na 1× i prije i poslije. Promjene na 4×/6× su u šumu poda.
- Lista troši nešto više glavne niti (42 → 103 ms/s). Uzrok su canvas slojevi vinjeta, iako stoje. I dalje je 60 fps.
- Budžet iz `vizuelni-jezik.md` § 9 je ispunjen: najviše 12 iskri (limit 24), najviše 2 petlje po ekranu, bez blura u petlji.

Ponoviti: `python design/ui-redesign/shop-boosters/tools/bench.py --variant "before=<stari index.html>" --variant "after="`, pa `tools/bench_table.py bench/<tag>.json`. `?paint=svg` vraća stari SVG način.

### FPS, Faza 2: pokret i zvuk iz igre

Mjereno 2026-12-27 uveče, isti način kao Faza 1. „Prije” = Faza 1 (`3f43434`), „poslije” = Faza 2. Sirovo: `bench/p2-ab.json`, `bench/p2-ab.log`.

- Ovaj put su u Edgeu radile još 1–3 sesije (renderi videa). Zato je pod na 4×/6× drugačiji nego u Fazi 1. Poredi se samo prije/poslije iz iste tabele.
- „Loot Burst kupovina”: prije je bio let 5 cvjetova, poslije traka skoči, „−1,000” i toast, kao u igri.

| Scena | CPU | prije: fps · p95 · p99 ms | poslije: fps · p95 · p99 ms | JS/frejm prije → poslije | DOM prije → poslije |
|---|---|---|---|---|---|
| prazna stranica (pod) | 1× | 59 · 17 · 33 | isto | 0.0 → 0.0 ms | 4 → 4 |
| prazna stranica (pod) | 4× | 45 · 67 · 117 | isto | 0.0 → 0.0 ms | 4 → 4 |
| prazna stranica (pod) | 6× | 37 · 100 · 133 | isto | 0.0 → 0.0 ms | 4 → 4 |
| lista | 1× | 60 · 17 · 17 | 60 · 17 · 17 | 0.0 → 0.0 ms | 239 → 248 |
| lista | 4× | 32 · 100 · 183 | 36 · 67 · 133 | 0.0 → 0.0 ms | 239 → 248 |
| lista | 6× | 33 · 100 · 150 | 37 · 100 · 117 | 0.0 → 0.0 ms | 239 → 248 |
| lista, skrol | 1× | 59 · 17 · 17 | 59 · 17 · 33 | 0.1 → 0.1 ms | 253 → 262 |
| lista, skrol | 4× | 36 · 100 · 167 | 34 · 67 · 183 | 0.1 → 0.1 ms | 253 → 262 |
| lista, skrol | 6× | 33 · 117 · 183 | 36 · 100 · 167 | 0.1 → 0.2 ms | 253 → 262 |
| sheet Merge Hint | 1× | 52 · 33 · 83 | 55 · 33 · 50 | 3.5 → 3.3 ms | 272 → 281 |
| sheet Merge Hint | 4× | 34 · 117 · 167 | 34 · 117 · 167 | 6.4 → 5.5 ms | 272 → 281 |
| sheet Merge Hint | 6× | 34 · 83 · 167 | 32 · 100 · 233 | 6.6 → 7.1 ms | 272 → 281 |
| sheet Auto Merge (Lv 4) | 1× | 56 · 33 · 50 | 54 · 33 · 50 | 2.9 → 2.9 ms | 282 → 291 |
| sheet Auto Merge (Lv 4) | 4× | 37 · 100 · 150 | 40 · 67 · 133 | 5.1 → 4.3 ms | 282 → 291 |
| sheet Auto Merge (Lv 4) | 6× | 32 · 83 · 183 | 36 · 100 · 183 | 5.9 → 5.8 ms | 282 → 291 |
| sheet, Reduce motion | 1× | 58 · 17 · 50 | 57 · 17 · 33 | 2.8 → 2.3 ms | 273 → 282 |
| sheet, Reduce motion | 4× | 38 · 116 · 200 | 37 · 83 · 167 | 5.0 → 4.1 ms | 273 → 282 |
| sheet, Reduce motion | 6× | 32 · 83 · 167 | 34 · 83 · 167 | 7.0 → 4.5 ms | 273 → 282 |
| Loot Burst kupovina | 1× | 57 · 17 · 50 | 56 · 17 · 67 | 0.2 → 0.1 ms | 243 → 248 |
| Loot Burst kupovina | 4× | 32 · 117 · 167 | 38 · 83 · 150 | 0.3 → 0.3 ms | 243 → 248 |
| Loot Burst kupovina | 6× | 44 · 50 · 200 | 40 · 100 · 133 | 0.5 → 0.3 ms | 243 → 248 |
| Support + Free coins | 1× | 59 · 17 · 17 | 58 · 17 · 33 | 1.2 → 1.2 ms | 243 → 248 |
| Support + Free coins | 4× | 40 · 67 · 150 | 39 · 67 · 150 | 2.0 → 2.0 ms | 243 → 248 |
| Support + Free coins | 6× | 38 · 83 · 133 | 37 · 83 · 133 | 2.6 → 2.7 ms | 243 → 248 |

| Scena (CPU 1×) | prije: ukupno (glavna nit · raster) | poslije: ukupno (glavna nit · raster) | tragova |
|---|---|---|---|
| prazna stranica (pod) | 27 (21 · 0) ms/s | isto | 6 |
| lista | 99 (59 · 0) ms/s | 104 (61 · 0) ms/s | 6 |
| lista, skrol | 190 (125 · 5) ms/s | 165 (102 · 8) ms/s | 6 |
| sheet Merge Hint | 773 (700 · 15) ms/s | 735 (657 · 21) ms/s | 5 |
| sheet Auto Merge (Lv 4) | 839 (735 · 44) ms/s | 874 (707 · 44) ms/s | 6 |
| sheet, Reduce motion | 782 (712 · 19) ms/s | 744 (683 · 10) ms/s | 6 |
| Loot Burst kupovina | 305 (126 · 136) ms/s | 410 (96 · 173) ms/s | 6 |
| Support + Free coins | 347 (226 · 59) ms/s | 337 (204 · 78) ms/s | 6 |

**Rezultat:** Faza 2 drži brojke Faze 1.

- Na 1× su sve scene 54–60 fps i prije i poslije. Razlike na 4×/6× su manje od šuma poda.
- JS po frejmu u sheetu je isti ili niži (iskre i veo su izbačeni; kit tween i zvučni log ne koštaju vidljivo).
- DOM +9 elemenata: palac taba, 4 podloge tabova, traka potvrde, prsten „Kupljeno”.
- Loot kupovina ima ~40 ms/s više rastera (toast i „−N” se crtaju u pikselima). I dalje 56 fps; u Godotu su to dva `Label`/`Panel` čvora.
- Budžet iz `vizuelni-jezik.md` § 9: 0 iskri (bilo do 12), najviše 2 petlje po ekranu, bez blura.
- Zvuk se ovdje ne mjeri: bench radi sa `render=1`, pa je `Sfx` nijem (samo log).

### FPS, krug 7: staza, Home i Camp

Mjereno 2026-12-29 (`bench/k7.*`, `bench/k7-rm.*`), CPU 1× i 4×, 2 ponavljanja. Brojke su ms/s našeg procesa (main · raster).

| Scena | 1×: fps (avg) | JS po frejmu | ms/s |
|---|---|---|---|
| lista s „Run boosts” (3 mirne vinjete) | 60 | 0,01 ms | 122 (88 · 0) |
| sheet Auto Merge (poređenje) | 60 | 2,5 ms | 733 (654 · 20) |
| sheet Magnet Lv 4 | 53 | 4,4 ms | 1031 (924 · 44) |
| sheet Twin Seeds Lv 4 | 59 | 3,9 ms | 908 (777 · 64) |
| sheet Loot Boost Lv 4 | 57 | 3,7 ms | 812 (702 · 49) |
| Reduce motion, staza | 59 | 0,19 ms | 201 (147 · 14) |
| Home › Boosts, otvaranje | 46 | 0,2 ms | 516 (39 · 460) |
| fali cvijet → Camp | 59 | 0,1 ms | 265 (55 · 185) |

- Staza je ~25–40 % skuplja od pozornice Auto Mergea, jer se cijela površina skroluje svaki frejm. U Godotu je to isti `LaneBackground` kao u trci, samo manji, pa nova vrsta troška ne nastaje (rizik 10).
- **Ispravka u ovom krugu:** Reduce motion je u sheetu crtao mirnu sliku svaki frejm (staza 948 ms/s, JS 5,1 ms). Sad se slika crta samo kad se promijeni, svake 2,4 s: 201 ms/s, JS 0,19 ms. Ovo traži pravilo 10 iz `fps-budzet-godot.md` § 9. Ispravka važi i za Merge Hint i Auto Merge.
- Home › Boosts i Camp troše raster samo dok sheet ili stranica klizi (0,28–0,32 s). Prosjek 46 fps na Homeu je od prvog ponavljanja: Edge je tada prvi put rasterizovao livadu Homea (nekoliko frejmova do 117 ms). U drugom ponavljanju je 60 fps i 215 ms/s. U Godotu je livada već pečena (`fps-budzet-godot.md` § 9 pravilo 6).
- § 9 budžeta: 1 animiran Pip, 0 čestica, jedna petlja po ekranu, vinjete mirne, ekran ispod sheeta miruje (crvena tačka na pločici ne diše dok je sheet otvoren).

### Rizici za Godot

Šta prototip ne može riješiti, a Godot mora paziti:

1. **Nikad SVG u runtimeu.** U prototipu je SVG pregled koštao ~1,2 s rasterizacije u sekundi. U igri je svaki dio tekstura uvezena u pravoj veličini (`vizuelni-jezik.md` § 9).
2. **SubViewport za pregled je dodatni prolaz** (984×880 px svaki frejm na `gl_compatibility`). Bolje crtati direktno u sheetu (Control sa `clip_contents`). Ako ipak SubViewport: `UPDATE_WHEN_VISIBLE`, veličina kao na ekranu, mjeriti na slabom telefonu.
3. **Vinjete na karticama su statične.** Jednom u teksturu (SubViewport `UPDATE_ONCE`) ili statični čvorovi bez `_process`. Lista nema petlji.
4. **Prozirnost grupe.** Kad sjemenka blijedi (Muncher jede, T3 odlazi), SVG je blijedio kao jedna slika. U Godotu `modulate` roditelja množi svako dijete, pa se slojevi providno preklope. Igra to izbjegava jer čip crta sebe u jednom `_draw` (`arena_chip_draw.gd`). Koristiti isti `ArenaSeedChip`, ne slagati čip od više čvorova. `CanvasGroup` samo ako baš mora (dodatni prolaz).
5. **Prvi frejm sheeta.** Klizanje sheeta (0,32 s, kao `sheet_slide.gd`) i prvo crtanje pregleda padaju u isti frejm. Teksture cvijeća, Pipa i Munchera predučitati kad se Shop otvori.
6. **Dva riga u sheetu** (Pip + Muncher) i do 12 sjemenki. Arena u igri crta više, pa je to u redu. Pip u Supportu ne smije animirati dok je sheet otvoren (§ 9: 1 animiran Pip po ekranu). Ovdje su na različitim tabovima, pa se ne sudaraju.
7. **Pregled je tih** (B1 A). `BoosterPreviewStage` ne pušta zvukove Arene, pa ne treba ni brojač krugova ni cooldown.
8. **Brojke nisu telefon.** Edge je ovdje rasterizovao softverski, na laptopu, dok su druge sesije radile. Tabela pokazuje odnos prije/poslije, ne fps na telefonu. Pravo mjerenje dolazi poslije implementacije: Godot headless bench sheeta (`--audio-driver Dummy`, 60 s).
9. **Traka Loot Bursta** skoči na novu vrijednost, kao u igri (refresh kartice). U Godotu je to `ProgressBar`/NinePatch, jeftino.
10. **Staza u pregledu (krug 7).** Statični dio staze (zemlja, trake, ograde) jednom u teksturu; skroluje se samo pokretni dio (mahovina, pruge, stubovi), kao `lane_background.gd`. Jedan animirani Pip. Pickupi iz malog bazena, bez fizike (poza = funkcija od t). Ladica nagrada je obični `reward_tray.gd`.
11. **Dva sheeta jedan preko drugog** (pregled preko Boosts sheeta na Home). Ekran ispod se ne crta dok je sheet otvoren (§ 9), a Boosts sheet je miran (nema petlji), pa je to jedan prolaz više, ne animacija više.

## Status

- Mockup gotov. U `game/` ništa nije mijenjano. Ugradnja ide po `plan-ugradnje.md`: Merge Hint, Loot Burst i Support u paketu U3a, 4 traka (Auto Merge, Magnet, Twin Seeds, Loot Boost) u paketu U3b.
- Faza 1 (inventar, mapa zvukova, canvas za FPS) i Faza 2 (pokret i zvuk usklađeni s igrom, kit v1.1) su gotove 2026-12-27.
- PNG-ovi i 3 videa (sa zvukom) su snimljeni poslije Faze 2.
- Krug 6 (2026-12-28, usklađivanje s ostalim mockupima): kit `54677d6`. Van liste zvuk tapa ide na pritisak, a radnja na puštanje; × svira `ui_back`. U listi je prag tapa 12 px igre, a skrol ima prag 12 px i osu 1,2. Red Free coins ima pritisak. Živi test: `tools/live_test.py` (41 provjera). Stanja su piksel-ista. Merge Hint i Auto Merge videi su ponovo snimljeni zbog zvuka.
- Odluke vlasnika (2026-12-28): O1 da, B1 A (pregled tih), B2 A, B3 B (dugme „Open on Home”). Novo stanje `boosters-loot-home`; od slika se mijenja samo `boosters-loot-goal` (prije/poslije: `png/_kontakt-odluke.png`). Sva 3 videa su ponovo snimljena: u pregledu sviraju samo tapovi. Živi test: 47 provjera.
- Pitanja 1–17 su odlučena: 1–14 u `plan-ugradnje.md` § 3 (vlasnik i preporuke), 15–17 po preporuci 2026-12-29 (gore).
- Krug 7 (2026-12-29, vlasnik): Magnet, Twin Seeds i Loot Boost po šablonu Auto Mergea (`js/run.js`, staza iz igre); Home sa pločicom Boosts i sheetom s 4 kartice; tap na karticu otvara isti pregled; fali cvijet ili coini → Camp iz Shopa i s Home (3 slučaja). Ekrani u mockupu: Shop, Home, Camp. Živi test pravim prstom (`Input.dispatchTouchEvent`): 102 provjere, sve prolaze. 83 slike (72 + 11 u `png/1920/`), kontakt-list `png/_kontakt-krug7.png`, 4 nova videa sa zvukom (`magnet`, `twin`, `loot`, `missing-camp`), stari videi ponovo snimljeni (novi brojevi u zaglavlju). FPS: sheetovi 53–60 fps na 1×, Reduce motion sad stvarno miruje. Detalji: `spec.md` § 2, 2b, 2c, 6, 7, 8.
- **Krug 7 je odobren za ugradnju (2026-12-29, paket U3b).** Vlasnik je izričito tražio ovaj šablon za sva 4 boosta, isti pregled s Homea i prelaz u Camp kad fali cvijet ili coini. Poslije odobrenja (isti dan): tekst ispod dugmeta u pregledu zavisi odakle je otvoren („Same price as in the Shop.” s Homea), a kad kupovina troši cvijeće koje čuva sljedeća sezona, tu piše „Uses flowers saved for Frost Orchard.” (odluka 17). Nova slika `png/magnet-kept.png`; Twin video i dvije Home slike ponovo snimljeni. Živi test: 105 provjera, sve prolaze (dupli tap i otkazivanje se ponove ako laptop zakasni s tapom).
- Za ugradnju: `spec.md` § 6 (fajlovi po paketima U3a / U3b, funkcije igre, Reduce motion, FPS pravila).
