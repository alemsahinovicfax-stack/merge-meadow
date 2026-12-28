# Shop · Boosters i Support — specifikacija mockupa

Mockup za odobrenje. Kod u `game/` se ne dira dok vlasnik ne odobri.
Kratki pregled i pitanja: `docs/04-experience/ui-redesign/shop-boosters.md`.

## Kako otvoriti

- `index.html` direktno u Edgeu ili Chromeu (`file://` radi). Desno je panel za stanja.
- Telefon je UI kit v1 (`../kit/`, `claude/ui-kit-f5144a` 73715d1): isto zaglavlje, ista donja navigacija, isti font i boje kao ostali tabovi. Recepti iz kita v1: potvrda = mint, „Yours” = svijetlo mint, toast = tamna pilula, zastor plum .48, reklame = nebo, lavanda samo pravi novac.
- Pokret i zvuk su iz kita v1.1 (`0e91e5e`, Faza 2): `kit/motion.js` daje trajanja i krive igre (`MM.motion.T`, svaki token s izvorom u kodu igre) i Reduce motion kao `UiMotion`; `kit/audio.js` pušta zvukove igre iz `game/data/audio/sounds.json` po pravilima `AudioManager`-a. Pravilo: igra je uzor. Šta igra već ima radi isto kao u igri.
- Sadržaj je crtan u pravim pikselima igre (širina 1080) i skaliran na telefon. Brojevi u ovom dokumentu su pikseli igre.
- Snimanje: `python design/ui-redesign/shop-boosters/tools/capture.py` (PNG) i `--videos` (MP4 + GIF).
- Živi test (dijeljeni headless Edge, kit zakup, bez zvuka): `python design/ui-redesign/shop-boosters/tools/live_test.py` — tapovi, zvuk na pritisak/puštanje, prag 12 px, skrol, Support.
- Podaci igre (SVG sjemenki, cvijeća, Pip, Muncher, animacije rig-a): `tools/build_data.py` → `js/game-data.js`.

## 1. Boosters tab

### Raspored

| Element | Mjere | Napomena |
|---|---|---|
| Tenda s tabovima | visina 172, tab 120 visok, radius 60 | Seasons · Looks · Boosters · Support. Aktivni tab je breskva. |
| Naslov sekcije | 88 visok, ikona 72, tekst 46 | „Arena helpers”, „Season boosts”. Sekcija bez kartica se ne crta. |
| Kartica | 1032 široka, ivica 6, radius 52, sjena 11 | Isti šablon kao Shop v2. „Yours” kartica ima krem `#FFF6D6`. |
| Vinjeta | 980 × 300, radius 34 | Statična slika Arene (bez animacije). Pilula „▶ Preview” gore desno. |
| Oznaka na vinjeti | 72 visoka | „✓ Yours”, „Lv 2 · every 6s”, „Off”. |
| Ime + opis | 52 / 36 | Opis je jedna rečenica. |
| Dugme | 128 visoko, min 280 široko, radius 60 | Kupuje direktno (vidi stanja). |

Kartice u ovom mockupu:

- **Merge Hint** — 1,500 coina, jednom zauvijek. Vinjeta: pet sjemenki, prst drži prvu, oznaka na najbližoj.
- **Auto Merge** — nivoi 1–4 (svaka sezona svoj). Vinjeta: Pip sa značkom, Muncher jede, par leti jedan prema drugom. Ispod opisa četiri crtice nivoa. Cijena = cvijeće + coini, isto kao u Boosts sheetu na Home.
- **Loot Burst** — 1,000 coina, ponovljivo. Nema pop-up. Kartica pokazuje: medaljon s bundevom, zrakama i „+5” (art s grane `claude/ui-capture-b98683`, `art/boosters/loot_burst/<season>/icon.svg`, kopija u `art/`) → traka „11 / 40” s isprekidanim duhom „+5” → zaključan medaljon Frost Orcharda (siv ★3 cvijet te sezone). Kad +5 daje dovoljno, opis postaje zelen: „Enough to open Frost Orchard”. Kad je cilj dostignut (42 / 40), opis je „Frost Orchard is ready to open”, a dugme postaje „Open on Home” (odluka vlasnika B3 B, 2026-12-28). Shop ne otključava, sezonu otvara igrač na Home (kao u igri, `boosters.gd:62`).
- **Primjer boostera sa zalihom** (samo za skalabilnost, isključen po defaultu) — brojač „×3” na vinjeti, cijena po komadu.

### Stanja dugmeta

| Stanje | Izgled | Tap |
|---|---|---|
| Dostupno (coini) | žuto `#FFD56B`, ikona coina + cijena | prvi tap → potvrda |
| Dostupno (cvijeće + coini) | `🌻 10 │ 🪙 250` | prvi tap → potvrda |
| Potvrda | mint `#A8E6CF`, ✓ + cijena (kit v1); zlatna traka 8 px se skraćuje 3 s | drugi tap u 3 s → kupljeno; inače se vraća |
| Kupljeno (0.6 s) | „✓ Yours” (Auto Merge: „✓ Lv 2”) + prsten iz sredine | poslije 0.6 s „Yours” / sljedeći nivo; Loot Burst nema ovo stanje (kao u igri) |
| Nema dovoljno | ravno `#F1EAE0`, bez sjene, ikone blijede | trese se, coin čip pulsira, oblačić „Need 680 more coins” (ili „Need 6 more Sunflower”) |
| Imaš (Yours) | svijetlo mint `#DCF5EC`, tekst `#2E7A5E`, bez sjene, ✓ „Yours” | ništa |
| Max | kao „Yours”, ✓ „Max” | ništa |
| Zaliha (primjer) | dostupno + „×3” na vinjeti | kupi još jedan |
| Open on Home (Loot Burst, cilj dostignut) | breskva `#FFB88C`, kućica `tab_home` + „Open on Home”, kao Seasons `[data-k="play"]` | `ui_play`, prelaz na Home; ništa se ne troši. Mockup nema Home, pa pokaže tihi toast „Opening Frost Orchard on Home” (odluka B3 B) |

Kupovina iz pop-upa i sa kartice je ista funkcija, isto stanje, ista potvrda.

### Tapovi

| Gdje | Šta |
|---|---|
| Bilo gdje na kartici osim dugmeta (Merge Hint, Auto Merge) | otvara sheet s pregledom |
| Dugme na kartici | kupovina (dva tapa) |
| Loot Burst kartica | nema sheet; samo dugme kupuje |
| Tab u tendi | prebacuje stranicu |

Dugme i kartica okidaju na puštanje prsta. Van liste (tabovi, sheet) zvuk tapa ide na pritisak, kao kit ui.tapSound. U listi pomak > 12 px igre poništava tap, a povlačenje preko dugmeta skrola listu (prag 12 px, os 1,2).

## 2. Sheet s pregledom (Merge Hint, Auto Merge)

| Element | Mjere |
|---|---|
| Sheet | od dna, radius 64, ivica 6, zastor iza `rgba(42,34,51,.48)` (kit `--veil`) |
| Ručka | 140 × 14 |
| Zatvori (×) | zona 120 × 120, krug 88 |
| Zaglavlje | ikona 124, naslov 64, opis 38 |
| Arena pozornica | 984 × 880, radius 32 (na 1080×1920 se smanji do min 600, dno ostaje: Pip i sjemenke se vide) |
| Oznaka „Country Bloom · Arena” | gore lijevo; „Reduce motion” gore desno kad je uključen |
| Traka napretka petlje | 10 visoka, dno pozornice |
| Dugme | 140 visoko, puna širina |
| Sitni tekst | 34 |

Zatvaranje: ×, tap na zatamnjenje, ili povuci ručku/zaglavlje dolje > 160 px.

### Merge Hint — pozornica (petlja 10 s)

Prava Arena: livada iz igre, prave sjemenke (T1 krug, T2 zaobljeni kvadrat, T3 cvijet), prava oznaka Merge Hinta, Pip i Muncher iz rig-a igre.

| t (s) | Šta se dešava |
|---|---|
| 0–0.78 | sjemenke se usipaju iz sredine dna: 0.6 → 1, 0.42 s back out, razmak 0.04 s (kao iz vreće; bez vreće igra uzima sredinu dna) |
| 0.9 | prst pritisne tratinčicu A (talas dodira) |
| 1.0 | sjemenka se digne: ×1.12, −3°, 0.12 s; puls na svim istim; oznaka na najbližoj (B) |
| 1.4–2.2 | prevlačenje do B po blagom luku |
| 2.2 | spajanje → T2: pop 1.3 (0.104 s cubic out + 0.156 s back out), prsten 0.26 s; Pip „merge_t2”. Bez iskri (igra ih nema) |
| 2.55–2.95 | prst ide na novu T2 |
| 3.05 | drži T2; oznaka na D (druga T2) |
| 3.4–4.15 | prevlačenje do D |
| 4.15 | spajanje → T3: T3 čip odmah ode s polja; prsten 260 px (12 px), 0.4 → 1.9, alfa 0.75 → 0, 0.22 s cubic out; Pip „merge_t3”; **Muncher se zaledi 1 s** (pravilo igre) |
| 4.37–4.89 | kristal leti u gornji desni ugao (120, 90 od ugla): 0.52 s cubic in, skala → 0.45, blijedi u drugoj polovini (`mac:1866`) |
| 0–8.6 | Muncher hoda i jede druge sjemenke (110.5 px/s, jede 0.5 s: 0.62 / alfa 0.4). Novi zalogaj ne počinje ako ne bi završio prije usisavanja: tada zadrijema |
| 9.1–9.8 | preostale sjemenke se usisaju u sredinu dna: 0.38 s cubic in, razmak 0.05 s, skala → 0.34 (kao kraj sesije, `mac:1938`); Muncher blijedi 0.3 s na šavu petlje |

Ispod pozornice tri koraka: „Hold a seed” → „Closest match is marked” → „Drop to merge”. Aktivni korak je breskva i prati petlju.

### Auto Merge — pozornica (petlja max(2 × interval + 1.4 s, drugi spoj + 1.2 s))

| Faza | Trajanje | Detalj |
|---|---|---|
| Čekanje | interval (8 / 6 / 4 / 2 s) | prsten na znački pored Pipa se puni |
| Nišan | 0.25 s | prstenovi partnera na oba sjemena |
| Let | 0.32 + d/2400 s (max 0.55) | cubic in-out, S-luk 18 % udaljenosti (max 48 px), rast 1.06 |
| Vrtlog | 0.32 s | dva bijela luka r 46→104, četvrt kruga, na mint `#7FC9AC`, blijedi 1−t² |
| Spajanje | 0.26 s | isti pop kao ručno |
| Značka | 0.18 s | pop 1.12 kad let krene: cubic out 0.072 s, pa cubic in 0.108 s |
| Kraj / početak petlje | 0.9 s / 0.78 s | usisavanje i usipanje, isto kao Merge Hint |

Muncher za to vrijeme jede druge sjemenke na drugoj strani polja. To je traženi prikaz „Muncher jede, pomagalo spaja”. Iskri na spoju nema (igra ih nema).

Zvuk pregleda: **pregled je tih** (odluka vlasnika B1 A, 2026-12-28; `novi-zvukovi.md` pravilo 4). Zvuk bez igračeve radnje zbunjuje. U sheetu sviraju samo igračevi tapovi (`ui_tap`, `ui_back`, `ui_close`, kupovina).

Nivoi (4 dugmeta, 156 visoka): kupljeni su mint s ✓, sljedeći ima isprekidanu ivicu i „Next”, odabrani ima prsten. Tap na nivo → pregled te brzine u pravom intervalu (pošteno: igrač vidi tačno šta dobija). Ispod: „Preview: Lv 3, a pair every 4s · Now every 8s”.

Dugme kupuje samo sljedeći nivo. Kad nema cvijeća: oblačić „Need 6 more Sunflower”.

## 3. Support tab

Redoslijed: **Free** (Free coins) → **Store** (napomena, Remove Ads, Starter Pack) → Restore purchases.

| Element | Stanja |
|---|---|
| Free coins red (156 visok, video pločica nebo `#C2E2FA`) | `ready` „Watch a short video” + pilula „+40” · `loading` tri tačke · `none` „No video right now · Retry” · `done` „Back tomorrow”, siv · tri tačkice = preostali gledanja danas (bez odbrojavanja) |
| Napomena (kad kupovine ne rade) | „Store purchases aren’t available in your country yet. Everything in the game can still be earned by playing.” |
| Remove Ads | €3.99 · busy (tri tačke) · „✓ Ads off” · **Not available** |
| Starter Pack | €1.99 · 1,000 coina + Pip Blossom + 5 vrsta sjemenki ×10 · „✓ Claimed” · **Not available**. Bez „6d left” odbrojavanja. |
| Restore purchases | link; „Restoring…”; skriven kad kupovine ne rade |

Tapovi:

- Free coins → loading 0.8 s → reklama (u mockupu 2.2 s zamjena za AdMob) → +40 coina kao u igri (grana `b24-rewarded`): pilula mint 0.6 s (samo boja), `coin`, 6 coina leti u coin čip (ScatterBurst, `reward_tick` po komadu), broj se odbroji kad stigne zadnji. Bez toasta.
- „Not available” → `ui_denied`, tres, oblačić „Not available in your country yet” 1.6 s.
- Cijena (kad kupovine rade) → busy → `purchase_ok` + toast „Ads are off” / „Pack added” (tekstovi igre). Ostala dugmad su prigušena dok jedna kupovina traje.
- Reklama je samo dobrovoljna (Pillar 2). Free coins red se ne crta kad je rewarded isključen.

## 4. Animacije (sve) i Reduce motion

Faza 2: sve kao u igri (tokeni `kit/motion.js`). Reduce motion = `UiMotion`: trajanja ×0.55 (min 0.06 s) gdje ih igra skraćuje, bez početne skale, vrh 1, back → cubic, bez tresa, bez efekata (prstenovi), let s 1 komadom. Puna tabela s izvorima i statusom: `docs/04-experience/ui-redesign/shop-boosters.md` § „Pokret, zvuk i FPS”.

| Animacija | Trajanje | Easing | Reduce motion |
|---|---|---|---|
| Prelaz taba (klizač + stranice) | 0.20 s, nova stranica ±48 px + fade | cubic out | fade ostaje, bez pomaka |
| Pritisak taba | ×0.97, odmah | — | isto |
| Promjena stanja dugmeta | 1 → 1.06 za 0.088 s, → 1 za 0.132 s | back out | bez popa |
| Pritisak dugmeta | lice 4 px dolje, donji rub sjene ostaje (10 → 6) | odmah | isto |
| Potvrda ističe | traka 1 → 0 za 3.0 s | linear | isto |
| Kupljeno | „✓ Yours” 0.6 s; prsten r = h·0.3 → 1.6, 12 px `#FFF5D1`, 0.42 s | cubic out | bez prstena |
| Tres (nema dovoljno) | 5 × 0.064 s: −12 · 12 · −8 · 8 · 0 px | linear | bez tresa |
| Puls coin čipa | ×1.06 0.12 s back out, nazad 0.18 s; prsten 6 px `#FFD56B` 0.3 s | back out | bez rasta, prsten ostaje |
| Oblačić „Need…” | 0.9 → 1 za 0.15 s iz repa, stoji 1.6 s, nestane odmah | back out | bez rasta |
| Coin čip: potrošnja | broj skoči odmah | — | isto |
| „−1,500” ispod čipa | roze, pad 60 px + fade, 0.6 s | cubic in | isto |
| Coin čip: dobitak | odbrojavanje 0.25 + 0.1·log10 Δ s (max 0.6) | cubic out | skoči |
| Toast u Shopu (pilula s mint ✓) | fade 0.2 s, stoji 1.6 s, izlaz 0.25 s, bez pomaka, tih | linear | isto |
| Sheet otvaranje | sheet 0.32 s od +h · zastor 0.22 s | cubic out · linear | 0.176 s · 0.121 s |
| Sheet zatvaranje | sheet 0.28 s · zastor 0.28 s | cubic in · linear | 0.154 s · 0.28 s |
| Sheet vraćanje poslije povlačenja | 0.18 s | cubic out | isto |
| Pozornica Merge Hint | petlja 10 s (tabela gore) | iz igre | 3 mirne slike (drži / označeno / spojeno), smjena svake 2.4 s, bez zvuka |
| Pozornica Auto Merge | petlja (tabela gore) | iz igre | 3 mirne slike; u igri: ravna linija 0.30 s, bez vrtloga |
| Puls prstena | 0.7 s ciklus, alfa 0.55–1 | sin | stalno 1 |
| Loot Burst kupovina | traka i broj skoče; „−1,000”; toast „+5 Pumpkin” | — | isto |
| Tri tačke (čekanje) | alfa 0.3 → 1 kosinusom, ciklus 0.9 s, razmak 0.15 s | — | mirne, 65 % |
| Free coins nagrada | pilula mint 0.6 s; 6 coina leti u čip: lepeza 0.16 s, let 0.35 s sine in, luk 140 | iz igre | pilula ista; 1 coin, ravno 0.35 s |

Pillar 2: nema odbrojavanja, nema „samo danas”, nema lažne oskudice. „Back tomorrow” je tekst, ne sat.

## 5. Skalabilnost

Novi booster = jedan red u katalogu:

```
{ id, section, kind: once | levels | stock | repeat, name, sub, price, preview: hint | auto | null, icon }
```

- `section` ga stavlja pod postojeći naslov („Arena helpers”, „Season boosts”) ili novi. Prazna sekcija se ne crta.
- `kind` bira dugme: jednom (Yours), nivoi (Max), zaliha (×N na vinjeti), ponovljivo (Loot Burst).
- `preview` je scenarij pozornice. Booster bez scenarija dobija ravnu karticu bez sheeta.
- Novi scenarij = funkcija stanja od vremena t (čista funkcija), isto kao `hint` i `auto`.

## 6. Plan za Godot (poslije odobrenja)

Novi fajlovi:

| Fajl | Šta |
|---|---|
| `game/scripts/economy/booster_catalog.gd` | katalog redova (gore), jedini izvor za Shop |
| `game/scripts/ui/shop_booster_sheet.gd` | sheet: zaglavlje, pozornica, koraci/nivoi, `ShopBuyButton`; koristi `SheetSlide` |
| `game/scripts/ui/booster_preview_stage.gd` | Control s pravim `ArenaSeedChip`, `MergeHintMark`, `MuncherRig`, `UiPip`, `ArenaAutoMergeBadge`; poza = funkcija od t; `_process` samo dok je sheet otvoren; bez zvuka (B1 A); šav petlje = usisavanje + usipanje (`mac:1938`, `chip:242`) |
| `game/scripts/ui/shop_loot_card.gd` | Loot Burst kartica (portret iz `art/boosters/loot_burst/<season>/icon.svg`, traka, medaljon); bez leta, kao `ss:704` danas |

Izmjene:

| Fajl | Izmjena |
|---|---|
| `game/scripts/ui/shop_screen.gd` | sekcije iz kataloga, prazna sekcija se ne crta, otvaranje sheeta |
| `game/scripts/ui/shop_booster_card.gd` | vinjeta (jednom nacrtana u `SubViewport` → tekstura), „▶ Preview”, oznaka, crtice nivoa, tap na karticu |
| `game/scripts/ui/shop_buy_button.gd` | cijena cvijeće + coini, „Not available”, tri tačke, oblačić s tačnim manjkom |
| `game/scripts/ui/shop_support_card.gd` | „Not available”, napomena, Restore skriven kad IAP ne radi, bez odbrojavanja Starter Packa |
| `game/scripts/visual/ui_shop_v2.gd` | tokeni `NA #EFE7DC`, `MONEY_SOFT #EAD2FF` |
| `game/scripts/economy/boosters.gd` | kupovina Auto Merge nivoa iz Shopa = ista funkcija kao Boosts sheet |
| `shop_free_coins_row.gd` (grana `claude/b24-rewarded`) | tačkice umjesto teksta, `done` bez odbrojavanja |
| `game/scripts/camp/arena_seed_chip.gd`, `merge_hint_mark.gd`, `muncher_rig.gd` | bez izmjena; koriste se kao jesu |

Testovi: `touch_scroll_smoke` za tap na karticu dok se lista skrola; novi smoke za sheet (otvori, kupi u dva tapa, zatvori); test „kupovina iz Shopa i iz Boosts sheeta daje isti nivo”.

## 7. FPS (izmjereno, Faza 1 i Faza 2)

Mjereno 2026-12-27 u dijeljenom headless Edgeu (kit v1): 405×900 @ DPR 2,667, CPU 1×/4×/6×, 3 ponavljanja,
prije/poslije u parovima. Tabele, metoda i rizici za Godot: `docs/04-experience/ui-redesign/shop-boosters.md`
§ „Pokret, zvuk i FPS”. Sirovi podaci: `bench/`.

- **Problem:** mini-Arena u sheetu bila je ~970 SVG čvorova s vektorskim slikama. Laptop je svaki frejm
  softverski rasterizovao ~1,1–1,3 s posla u sekundi → 15–40 fps (zavisno od drugih sesija), zastoji do 0,5 s.
- **Ispravka bez promjene izgleda:** `js/paint.js` crta istu scenu u jedan `<canvas>` (SVG ostaje model, livada
  keširana, slike jednom pretvorene u bitmape). Isto za vinjete kartica i Pipa u Supportu. Prozirnost grupe ide
  kroz sloj, kao u SVG-u. Bitmapa se crta jeftinim filterom (`smooth=low`), jer je već skoro veličine ekrana.
  Provjera: `tools/paint_diff.py`, 40 stanja, razlika ≤ 0,1 % piksela (samo rubovi).
- **Samo transform/opacity:** let cvijeća, „−N”, traka reklame i traka pregleda više ne mijenjaju `left/top/width`
  svaki frejm. Cvijeće ima svoj sloj (`will-change`). Pip u Supportu staje van ekrana.
- **Rezultat (CPU 1×, Edge bez drugih sesija):** sheet 34–42 → 50–58 fps, p99 117–167 → 33–67 ms; raster
  ~1100–1250 → 20–40 ms/s; DOM sheeta 1204 → 272 elementa. Lista, Loot i Support 60 fps i prije i poslije.
  Na 4×/6× sheet 25–45 → 34–43 fps: sad ga koči JS crtanje canvasa (~4–6 ms/frejm), ne rasterizacija.
- **Faza 2 (pokret i zvuk iz igre, `bench/p2-ab.*`, prije = 3f43434):** brojke ostaju iste. Na 1× sve scene
  54–60 fps; na 4×/6× razlike su u šumu (u Edgeu su radile još 1–3 sesije). JS po frejmu sheeta isti ili niži
  (bez iskri i vela). DOM +9 (palac taba, podloge tabova, traka potvrde, prsten). Loot kupovina ~40 ms/s više
  rastera (toast, „−N”), i dalje 56 fps. Iskri 0 (bilo do 12).
- Alati: `tools/bench.py` (A/B, `--variant`), `tools/bench_table.py` (tabela), `tools/paint_diff.py` (izgled).
  `?paint=svg` vraća stari SVG način za poređenje.

## 8. Snimci

- `png/` — 1080×2400, svako stanje (spisak u `tools/capture.py`).
- `png/1920/` — 1080×1920 za listu, oba sheeta i Support.
- `png/opis.json` — kratak opis svakog PNG-a i videa (ime fajla → šta se vidi i šta je tapnuto), za galeriju.
- `video/merge-hint.mp4` — lista → sheet → cijela petlja → kupovina u dva tapa → zatvaranje.
- `video/auto-merge.mp4` — sheet → Lv 2 pregled → Lv 4 pregled (Muncher jede, Auto Merge spaja) → kupovina Lv 2.
- `video/loot-support.mp4` — Loot Burst kupovina (traka skoči, „−1,000”, toast) → Support → Free coins s reklamom (coini lete u čip) → „Not available”.
- Svaki video ima i mali GIF i poster. MP4 ima zvuk: zvukovi igre iz `sounds.json` u tačnim trenucima (`Sfx.log`), limiter −1.5 dBFS. Spisak zvukova svakog videa: `video/<ime>_sfx.json`.
