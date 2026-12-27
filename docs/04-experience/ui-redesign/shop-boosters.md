---
type: iskustvo
status: draft
milestone: —
tags: [ui-redesign, shop, boosteri, support, mockup]
povezano: [_index, pristupacnost, design-pillars, boost-auto-merge]
ai_sažetak: Mockup novih Shop tabova Boosters i Support (pop-up s Arenom za Merge Hint i Auto Merge, nova Loot Burst kartica, Support kad kupovine ne rade) — čeka odobrenje vlasnika, kod se ne dira.
---

# Shop · Boosters i Support (mockup)

Roditelj: [[04-experience/_index|Iskustvo]] · Pravila: [[01-vision/design-pillars|design-pillars]] (Pillar 2), [[04-experience/pristupacnost|pristupacnost]]

Mockup je u `design/ui-redesign/shop-boosters/`:

- `index.html` — klikabilni prototip (otvori u Edgeu). Desno panel sa stanjima.
- `png/` — svako stanje 1080×2400; `png/1920/` — isto na 1080×1920.
- `video/` — `merge_hint`, `auto_merge`, `loot_support` (MP4 + GIF).
- `spec.md` — svaki element, stanje, tap, animacija, Reduce motion, plan za Godot, FPS.

## Šta je novo

- **Tap na karticu = pregled.** Merge Hint i Auto Merge otvaraju sheet s pravom Arenom: livada, sjemenke, Pip i Muncher iz igre.
- **Merge Hint pregled:** prst drži sjemenku, najbliža dobije oznaku, prevuče, spoji u T2, pa u T3. Muncher za to vrijeme jede druge sjemenke i zaledi se na T3 (kao u igri). Ispod tri koraka.
- **Auto Merge pregled:** par leti jedan prema drugom i spoji se, a Muncher jede na drugoj strani polja. Tap na nivo pokaže pravu brzinu tog nivoa.
- **Dugme kupuje direktno** sa kartice i iz sheeta. Ista potvrda u dva tapa. Kad nema dovoljno: oblačić s tačnim manjkom („Need 6 more Sunflower”).
- **Loot Burst bez pop-upa.** Kartica pokazuje šta dobiješ (+5 ★3, medaljon iz novog arta) i koliko te dijeli od sljedeće sezone. Kupovina: 5 cvjetova uleti u traku. Kad se sezona otvori, kartica prelazi na sljedeću.
- **Support kad kupovine ne rade:** mirna napomena i „Not available”. Restore se ne prikazuje.
- **Free coins** (rewarded, grana `claude/b24-rewarded`) na vrhu Supporta. Tačkice umjesto odbrojavanja.
- **Skalabilno:** novi booster je jedan red u katalogu. Prazna sekcija se ne crta.
- **Reduce motion:** pregled je 3 mirne slike umjesto petlje; bez tresenja, leta i skaliranja.

## Odluke (moje preporuke)

1. **Auto Merge je i u Shopu.** Kartica + pregled + kupovina sljedećeg nivoa. Cijena i funkcija iste kao u Boosts sheetu na Home. Boosts sheet ostaje.
2. **Starter Pack bez prozora od 7 dana.** Nema „6d left”. To je odbrojavanje i FOMO (Pillar 2).
3. **Support tab se prikazuje i kad kupovine ne rade**, sa „Not available” i napomenom. Razlog: traka od 4 taba ostaje stabilna, igrač zna šta postoji, a napomena kaže da se sve može zaraditi igrom. Skriveno bi izgledalo kao greška kad kupovine prorade.
4. **Kartice su mirne, animacija je samo u sheetu.** Lista ne troši FPS.

## Pitanja za vlasnika

1. Auto Merge u Shopu: može li se kupiti i ovdje, ili samo pregled s linkom na Boosts sheet? (Preporuka: kupovina i ovdje.)
2. Starter Pack: brišemo prozor od 7 dana? (Preporuka: da.)
3. Support kad kupovine ne rade: prikazati sa „Not available” ili sakriti cijeli tab? (Preporuka: prikazati.)
4. „Example booster” sa zalihom (×3) je samo pokazni primjer skalabilnosti. Ostaje van igre?
5. Loot Burst kad su sve besplatne sezone otvorene: kartica i sekcija nestanu (kao sada). U redu?

## Pokret, zvuk i FPS

Faza 1 (2026-12-27). Igra je uzor: svaka animacija i zvuk prototipa poređeni su s kodom igre.
Razlike se ispravljaju u Fazi 2, kad stignu `kit/motion.js` i `kit/audio.js`. Do tada prototip ostaje kakav jeste.

Skraćenice za fajlove igre (`game/scripts/`): `sbb` = `ui/shop_buy_button.gd`, `ss` = `ui/shop_screen.gd`,
`v2` = `visual/ui_shop_v2.gd`, `mac` = `camp/merge_arena_controller.gd`, `chip` = `camp/arena_seed_chip.gd`,
`pest` = `camp/arena_pest.gd`, `mm` = `ui/main_menu.gd`.

### Inventar animacija i poređenje s igrom

Vremena su u sekundama, pomaci u px igre (širina 1080).

**Lista (Boosters) i dugmad**

| Element · okidač | Prototip | Igra | Razlika (Faza 2) | RM prototip |
|---|---|---|---|---|
| Pritisak dugmeta/kartice · dodir | `.pressed`: dolje 7 px, sjena 10→3, odmah; okida na puštanje | lice dolje 4 px, sjena 8→4, odmah (`sbb:185`) | 7 → 4 px, sjena 8→4 | isto |
| Promjena stanja dugmeta | pop ×1,06, 0,22 s, sinus | ×1,06 za 0,088 s back-out, pa →1 za 0,132 s back-out (`sbb:195`) | kriva: dvije back-out faze | bez popa (igra: vrh 1, cubic) |
| Potvrda u dva tapa | mint #A8E6CF (kit v1) + kvačica, vraća se za 3 s | tinta #2D3436, zlatan tekst, kvačica, zlatna traka 8 px se skraćuje linearno 3,0 s (`sbb:76`) | boja po odluci kita; dodati traku od 3 s (nije FOMO, pokazuje koliko potvrda važi) | isto |
| Nema dovoljno · tap | tres 0,32 s, 16·sin(5πp)·(1−p); čip ×1,08 0,36 s; oblačić: ulaz 0,16 s (pomak 10 px + fade), drži 1,6 s | tres −12/12/−8/8/0 u 5 koraka po 0,064 s (`sbb:147`); čip ×1,06 0,12 s back-out → 0,18 s + prsten 6 px #FFD56B 0,3 s (`meta_hub_controller.gd:870`); oblačić 0,9→1 za 0,15 s back-out, 1,6 s, nestaje odmah (`need_coins_bubble.gd`) | amplituda 16 → 12, koraci; čip 1,08 → 1,06 + prsten; oblačić skala umjesto pomaka | bez tresa i pulsa (igra: bez tresa, prsten ostaje) |
| Kupovina novčićima | brojač 0,5 s cubic-out; „−N” pada 46 px, 0,7 s; toast | broj na smanjenju **skoči** (`meta_hub_controller.gd:810`); ružičasti „−N” pada 60 px, 0,6 s cubic-in (`float_pop.gd:111`); „✓ Yours” + prsten #FFF5D1 0,3→1,6×, 0,42 s (`sbb:94`) | brojač skače; „−N” 60 px / 0,6 s / ružičast; dodati prsten uspjeha | brojač skače |
| Toast | ulaz 0,18 s (fade + 24 px), drži 1,6 s, izlaz 0,18 s | Shop `_Toast`: fade 0,2 s, 1,6 s, izlaz 0,25 s, linearno (`ss:989`) | bez pomaka; izlaz 0,25 s | ulaz odmah, izlaz 0,18 s |
| Tabovi · tap | stranice: fade + pomak 48 px, 0,2 s cubic-out | isto + klizač 0,2 s i tap 0,97 (`shop_tab_bar.gd:72`, `ss:361`) | isto; RM: igra ne zove `UiMotion` (rupa u igri) | odmah → Faza 2: `UiMotion.dur` = 0,11 s fade |
| Sheet · tap na karticu | zastor 0,2 s; opruga 0,42 s (`spring 0.78/16`, **prebačaj**); zatvaranje 0,2 s cubic-in; povlačenje > 160 px zatvara, inače 0,22 s back-out | `SheetSlide` 0,32 s cubic-out, bez prebačaja, zastor 0,22 s; zatvaranje 0,28 s cubic-in (`sheet_slide.gd`, `mm:1571`) | opruga → 0,32 s cubic-out; zatvaranje 0,28 s | fade 0,12 s (igra: ×0,55 = 0,176 / 0,154 s) |
| Loot Burst · kupovina | 5 cvjetova, razmak 0,07 s, let 0,55 s cubic-in-out, luk 120 px, skala 1→0,55; traka 0,6 s od 0,45 s; toast na 1,1 s; otključavanje +0,4 s | Loot Burst danas **nema leta**: toast „+5 …”, traka bez tweena (`ss:712`). Najbliže u igri: cvijeće Level Patha, Bézier 0,36 s, razmak 0,05, kraj 0,7, čip ×1,12 0,12 s (`level_path_reward_popup.gd:6`) | let 0,36 s / razmak 0,05 / kraj 0,7 + skok čipa na dolasku | traka skoči, bez leta (igra: 1 komad, bez skoka) |
| Vinjete na karticama | statične (crtaju se jednom) | statičan puls u kartici (`shop_booster_card.gd:133`) | — | isto |

**Pregled Merge Hint (sheet, petlja 10 s)**

| Element · okidač | Prototip | Igra | Razlika (Faza 2) | RM prototip |
|---|---|---|---|---|
| Prst (demo) | ulaz 0,55 s cubic-out, pritisak 0,9 za 0,1 s, valić r 30→86, 0,4 s | prst ne postoji u Areni | samo za pregled | 3 mirne slike, svaka 2,4 s |
| Podizanje sjemenke | ×1,12, −3°, 0,12 s cubic-out | isto (`chip:20`) | — | odmah ×1,12 (igra: isto, ne mijenja) |
| Puls para | 0,7 s, alfa 0,55–1 | isto (`chip:24`) | — | stalno 1 (igra isto) |
| Oznaka (4 ugla) | ulaz 0,18 s back-out od 1,35; izlaz 0,12 s →1,2 | isto (`merge_hint_mark.gd:56`) | RM: igra zadrži fade 0,18 s, prototip skoči | skala 1, bez fadea |
| Spajanje T2 | ×1,3 0,104 s + back-out 0,156 s; prsten 0,26 s; **8 iskri** 0,5 s | pop i prsten isti (`chip:270`); **0 čestica** | ukloniti iskre | bez popa i iskri |
| T3 | 0,4→1,25→1 (0,14 + 0,26 s); bljesak r 70→170, 0,6 s; **12 iskri**; let u ugao 0,6 s cubic-in do 0,45, fade zadnjih 0,12 s | prsten 260 px, 12 px, skala 0,4→1,9, alfa 0,75→0 za 0,22 s; let 0,52 s cubic-in do 0,45, fade u drugoj polovini (`mac:62`, `mac:1845`) | bljesak → prsten igre; bez iskri; let 0,52 s | bez bljeska i leta (igra: bez prstena, let odmah) |
| Muncher | hoda 110,5 px/s, jede 0,5 s (0,62 / alfa 0,4), zaledi se 1 s na T3 | isto (`game_state.gd:34`, `pest`) | — | izraz bez pokreta |
| Pip reakcije | animacije `merge_t2` / `merge_t3` iz riga igre | iste (`UiPip`) | — | `arena_idle` mirno |
| Kraj petlje | veo 0,35 s / 0,3 s preko polja | sjemenke se usipaju: 0,6→1, 0,42 s back-out, razmak 0,04 s (`chip:242`) | veo → usipanje kao u igri | — |

**Pregled Auto Merge (sheet, petlja 2 × interval + 1,4 s)**

| Element | Prototip | Igra | Razlika | RM |
|---|---|---|---|---|
| Interval, nišan, let | 8/6/4/2 s; nišan 0,25 s; let 0,32 + d/2400 (≤ 0,55) sine-in-out, S-luk 18 % (≤ 48), rast 1,06 | isto, kriva je cubic in-out (`arena_auto_merge.gd:35`) | sine → cubic in-out | ravno 0,30 s, bez rasta (isto kao igra) |
| Vrtlog na spoju | 0,32 s, r 46→104, 2 luka, četvrt okreta | isto (`arena_auto_merge_fx.gd:8`) | — | bez vrtloga (isto) |
| Iskre na spoju | **6 iskri** 0,45 s | nema | ukloniti | — |
| Značka | prsten u 96 koraka, pop 1,12 za 0,18 s (sinus) | isto, pop cubic out pa in (`arena_auto_merge_badge.gd:13`) | kriva popa | bez popa |

**Support**

| Element · okidač | Prototip | Igra | Razlika (Faza 2) | RM prototip |
|---|---|---|---|---|
| Free coins · tap | tačke 0,8 s (ciklus 0,9 s) → reklama 2,2 s → +40: pilula ×1,1 0,3 s + mint 0,6 s, brojač 0,5 s, toast | grana `b24-rewarded`: tačke 0,9 s; mint #A8E6CF 0,6 s **samo boja** (i u RM); novčići lete `ScatterBurst` (≤ 6 komada, 0,35 s sine-in, luk 140); brojač 0,25 + 0,1·log10(Δ) ≤ 0,6 s (`scatter_burst.gd`, `coin_count_up.gd`) | bez skaliranja pilule; dodati let novčića; brojač 0,41 s za +40 | samo boja |
| Remove Ads / Starter Pack · tap | tačke 1,6 s → owned + toast | tačke 0,9 s; uspjeh = `purchase_ok` | — | tačke mirne (0,6) |
| „Not available” · tap | oblačić kao „Need” | igra skriva tab kad IAP ne radi (`v2:145`) | po odluci 3 (tab ostaje) | kao „Need” |
| Pip Blossom (Starter Pack) | `idle` petlja riga, staje van ekrana | `UiPip` idle; RM `idle_loops()` = false | — | mirna prva slika |

Budžet (`vizuelni-jezik.md` § 9) je ispunjen: najviše 12 iskri odjednom (≤ 24), najviše 2 petlje po ekranu
(sheet: pregled; Support: Pip + tačke). Bez blura.

**Reduce motion — pravilo igre** (`visual/ui_motion.gd`): prelazi ×0,55 (min 0,06 s), bez početne skale,
vrh 1, back/elastic/spring → cubic, bez tresa, bez efekata (iskre, prstenovi), bez petlji ukrasa, letovi s 1 komadom.
Pokret igre ostaje. Prototip u RM pokazuje pregled kao 3 mirne slike. To je u duhu `idle_loops()` = false,
ali Faza 2 ga treba uskladiti sa `UiMotion` gdje god prototip sada skače umjesto da skrati.

### Mapa zvukova

Svi id-ovi postoje u `game/data/audio/sounds.json`. **Novi zvuk nije potreban.**

| Trenutak | Zvuk (haptika) | Kao u igri |
|---|---|---|
| Tap na karticu / dugme (prvi tap) | `ui_tap` | `hub_pressable.gd:119` |
| Sheet se otvori / zatvori | `ui_open` / `ui_close` | Boosts sheet, `mm:1573`, `mm:1590` |
| Tab | `ui_tab` | `shop_tab_bar.gd:137` |
| Potvrda kupovine (drugi tap) | tap tih; `coins_spend` (25 ms) | `audio_manager.gd:106` |
| Auto Merge nivo kupljen | `upgrade` (25 ms) | isti čin kao u Boosts sheetu, `mm:871` |
| Nema dovoljno | `ui_denied` | `sbb:169` |
| Toast u Shopu | tiho | Shop `_Toast` nema zvuk |
| Loot Burst: cvijet stigne u traku | `crystal_fly` (cooldown 200 ms → čuju se 2–3 od 5) | cvijeće u Level Pathu |
| Sezona otključana | `unlock` (40 ms) | `season_stage.gd:1077` |
| Free coins: nagrada | `coin`, pa `reward_tick` po novčiću | grana `b24-rewarded` |
| Remove Ads / Starter Pack uspjeh / greška | `purchase_ok` (35 ms) / `purchase_fail` | `audio_manager.gd:112` |
| „Not available” · tap | `ui_denied` | prijedlog (u igri tab ne postoji) |
| Restore gotov | tiho (toast) | — |
| Pregled: podizanje / spuštanje | `seed_pick` / — | `mac:766` |
| Pregled: T2 / T3 | `merge` / `merge_t3` (40 ms), pa `crystal_fly` | `mac:1802`, `mac:1808`, `mac:1892` |
| Pregled: oznaka se pojavi | tiho | igra nema zvuk |
| Pregled: Auto Merge let / spoj | `auto_merge` / `merge` | `mac:2360`, `mac:1804` |
| Pregled: Muncher jede / zaledi se / odmrzne | `muncher_chomp` ×2 / `muncher_freeze` / `muncher_thaw` | `pest:272`, `pest:508`, `pest:206` |

Pravila iz `audio-direction.md`: greške su meke; muzika se stišava samo za T3, kupovinu i otključavanje;
glasnoću drže busovi, ne kod. Reduce motion ne mijenja zvuk.
Prijedlog: u pregledu zvuk svira samo prva dva kruga petlje, pa tiho. Petlja od 10 s inače ponavlja iste zvukove dok je sheet otvoren.

### FPS prije i poslije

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

### Rizici za Godot

Šta prototip ne može riješiti, a Godot mora paziti:

1. **Nikad SVG u runtimeu.** U prototipu je SVG pregled koštao ~1,2 s rasterizacije u sekundi. U igri je svaki dio tekstura uvezena u pravoj veličini (`vizuelni-jezik.md` § 9).
2. **SubViewport za pregled je dodatni prolaz** (984×880 px svaki frejm na `gl_compatibility`). Bolje crtati direktno u sheetu (Control sa `clip_contents`). Ako ipak SubViewport: `UPDATE_WHEN_VISIBLE`, veličina kao na ekranu, mjeriti na slabom telefonu.
3. **Vinjete na karticama su statične.** Jednom u teksturu (SubViewport `UPDATE_ONCE`) ili statični čvorovi bez `_process`. Lista nema petlji.
4. **Prozirnost grupe.** Kad sjemenka blijedi (Muncher jede, T3 odlazi), SVG je blijedio kao jedna slika. U Godotu `modulate` roditelja množi svako dijete, pa se slojevi providno preklope. Igra to izbjegava jer čip crta sebe u jednom `_draw` (`arena_chip_draw.gd`). Koristiti isti `ArenaSeedChip`, ne slagati čip od više čvorova. `CanvasGroup` samo ako baš mora (dodatni prolaz).
5. **Prvi frejm sheeta.** Opruga/klizanje sheeta i prvo crtanje pregleda padaju u isti frejm. Teksture cvijeća, Pipa i Munchera predučitati kad se Shop otvori.
6. **Dva riga u sheetu** (Pip + Muncher) i do 12 sjemenki. Arena u igri crta više, pa je to u redu. Pip u Supportu ne smije animirati dok je sheet otvoren (§ 9: 1 animiran Pip po ekranu). Ovdje su na različitim tabovima, pa se ne sudaraju.
7. **Zvuk u petlji pregleda** ponavlja `merge` / `merge_t3` / `muncher_chomp` svakih 10 s. Cooldowni iz `sounds.json` sprječavaju gomilanje. Preporuka: zvuk samo prva 2 kruga.
8. **Brojke nisu telefon.** Edge je ovdje rasterizovao softverski, na laptopu, dok su druge sesije radile. Tabela pokazuje odnos prije/poslije, ne fps na telefonu. Pravo mjerenje dolazi poslije implementacije: Godot headless bench sheeta (`--audio-driver Dummy`, 60 s).
9. **Traka Loot Bursta** mijenja širinu 0,6 s (layout). U Godotu je to `ProgressBar`/NinePatch, jeftino.

## Status

- Mockup gotov, čeka odobrenje. U `game/` ništa nije mijenjano.
- Poslije odobrenja: plan po fajlovima je u `spec.md` § 6.
