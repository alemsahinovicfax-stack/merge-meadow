# Shop · Boosters i Support — specifikacija mockupa

Mockup za odobrenje. Kod u `game/` se ne dira dok vlasnik ne odobri.
Kratki pregled i pitanja: `docs/04-experience/ui-redesign/shop-boosters.md`.

## Kako otvoriti

- `index.html` direktno u Edgeu ili Chromeu (`file://` radi). Desno je panel za stanja.
- Telefon je UI kit v1 (`../kit/`, `claude/ui-kit-f5144a` 73715d1): isto zaglavlje, ista donja navigacija, isti font i boje kao ostali tabovi. Recepti iz kita v1: potvrda = mint, „Yours” = svijetlo mint, toast = tamna pilula, zastor plum .48, reklame = nebo, lavanda samo pravi novac.
- Sadržaj je crtan u pravim pikselima igre (širina 1080) i skaliran na telefon. Brojevi u ovom dokumentu su pikseli igre.
- Snimanje: `python design/ui-redesign/shop-boosters/tools/capture.py` (PNG) i `--videos` (MP4 + GIF).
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
- **Loot Burst** — 1,000 coina, ponovljivo. Nema pop-up. Kartica pokazuje: medaljon s bundevom, zrakama i „+5” (art s grane `claude/ui-capture-b98683`, `art/boosters/loot_burst/<season>/icon.svg`, kopija u `art/`) → traka „11 / 40” s isprekidanim duhom „+5” → zaključan medaljon Frost Orcharda (siv ★3 cvijet te sezone). Kad +5 otvara sezonu, opis postaje zelen: „Unlocks Frost Orchard”.
- **Primjer boostera sa zalihom** (samo za skalabilnost, isključen po defaultu) — brojač „×3” na vinjeti, cijena po komadu.

### Stanja dugmeta

| Stanje | Izgled | Tap |
|---|---|---|
| Dostupno (coini) | žuto `#FFD56B`, ikona coina + cijena | prvi tap → potvrda |
| Dostupno (cvijeće + coini) | `🌻 10 │ 🪙 250` | prvi tap → potvrda |
| Potvrda | mint `#A8E6CF`, ✓ + cijena (kit v1) | drugi tap u 3 s → kupljeno; inače se vraća |
| Nema dovoljno | ravno `#F1EAE0`, bez sjene, ikone blijede | trese se, coin čip pulsira, oblačić „Need 680 more coins” (ili „Need 6 more Sunflower”) |
| Imaš (Yours) | svijetlo mint `#DCF5EC`, tekst `#2E7A5E`, bez sjene, ✓ „Yours” | ništa |
| Max | kao „Yours”, ✓ „Max” | ništa |
| Zaliha (primjer) | dostupno + „×3” na vinjeti | kupi još jedan |

Kupovina iz pop-upa i sa kartice je ista funkcija, isto stanje, ista potvrda.

### Tapovi

| Gdje | Šta |
|---|---|
| Bilo gdje na kartici osim dugmeta (Merge Hint, Auto Merge) | otvara sheet s pregledom |
| Dugme na kartici | kupovina (dva tapa) |
| Loot Burst kartica | nema sheet; samo dugme kupuje |
| Tab u tendi | prebacuje stranicu |

Dugme i kartica okidaju na puštanje prsta. Pomak > 8 px poništava tap (lista se skrola).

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
| 0–0.35 | sjemenke se pojave (veo se skloni) |
| 0.9 | prst pritisne tratinčicu A (talas dodira) |
| 1.0 | sjemenka se digne: ×1.12, −3°, 0.12 s; puls na svim istim; oznaka na najbližoj (B) |
| 1.4–2.2 | prevlačenje do B po blagom luku |
| 2.2 | spajanje → T2: pop 1.3 (0.104 s cubic out + 0.156 s back out), bljesak, 8 iskri; Pip „merge_t2” |
| 2.55–2.95 | prst ide na novu T2 |
| 3.05 | drži T2; oznaka na D (druga T2) |
| 3.4–4.15 | prevlačenje do D |
| 4.15 | spajanje → T3: 0.4→1.25→1, krug svjetla 70→170 px za 0.6 s, 12 iskri; Pip „merge_t3”; **Muncher se zaledi 1 s** (pravilo igre) |
| 4.95–5.55 | T3 leti u gornji desni ugao |
| 0–10 | Muncher sve vrijeme hoda i jede druge sjemenke (110.5 px/s, jede 0.5 s: 0.62 / alfa 0.4) |
| 9.65–10 | veo, petlja kreće ispočetka |

Ispod pozornice tri koraka: „Hold a seed” → „Closest match is marked” → „Drop to merge”. Aktivni korak je breskva i prati petlju.

### Auto Merge — pozornica (petlja 2 × interval + 1.4 s)

| Faza | Trajanje | Detalj |
|---|---|---|
| Čekanje | interval (8 / 6 / 4 / 2 s) | prsten na znački pored Pipa se puni |
| Nišan | 0.25 s | prstenovi partnera na oba sjemena |
| Let | 0.32 + d/2400 s (max 0.55) | S-luk 18 % udaljenosti (max 48 px), rast 1.06 |
| Vrtlog | 0.32 s | dva bijela luka r 46→104, četvrt kruga, na mint `#7FC9AC`, blijedi 1−t² |
| Spajanje | 0.26 s | isti pop kao ručno |
| Značka | 0.18 s | pop 1.12 |

Muncher za to vrijeme jede druge sjemenke na drugoj strani polja. To je traženi prikaz „Muncher jede, pomagalo spaja”.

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

- Free coins → loading 0.8 s → reklama (u mockupu 2.2 s zamjena za AdMob) → +40 coina, pilula mint ✓, toast „+40 coins”.
- „Not available” → oblačić „Not available in your country yet” 1.6 s. Ništa drugo.
- Cijena (kad kupovine rade) → busy → owned + toast. Ostala dugmad su prigušena dok jedna kupovina traje.
- Reklama je samo dobrovoljna (Pillar 2). Free coins red se ne crta kad je rewarded isključen.

## 4. Animacije (sve) i Reduce motion

| Animacija | Trajanje | Easing | Reduce motion |
|---|---|---|---|
| Prelaz taba | 0.20 s, pomak 48 px + fade | cubic out | odmah |
| Promjena stanja dugmeta | 0.22 s, 1 → 1.06 → 1 | sin | bez skaliranja |
| Pritisak dugmeta | spusti 7 px, sjena 10→3 | — | isto (nije pokret ekrana) |
| Potvrda ističe | 3.0 s | — | isto |
| Tresenje (nema dovoljno) | 0.32 s, 16 px, 2.5 titraja, gasne | linear | bez tresenja |
| Puls coin čipa | 0.36 s, ×1.08 | sin | bez |
| Oblačić „Need…” | ulaz 0.16 s (10 px), stoji 1.6 s | cubic out | bez pomaka |
| Brojač coina | 0.50 s | cubic out | odmah |
| „−1,500” ispod čipa | 0.70 s, pad 46 px, fade zadnjih 40 % | cubic out | bez |
| Toast (tamna pilula 117 visoka, iznad nav trake) | ulaz 0.18 s (24 px), stoji 1.6 s, izlaz 0.18 s | cubic out | bez pomaka |
| Sheet otvaranje | zastor 0.20 s · sheet 0.42 s | linear · opruga (z 0.78, ω 16) | fade 0.12 s |
| Sheet zatvaranje | 0.20 s | cubic in | fade 0.12 s |
| Sheet vraćanje poslije povlačenja | 0.22 s | back out | — |
| Pozornica Merge Hint | petlja 10 s (tabela gore) | iz igre | 3 mirne slike (drži / označeno / spojeno), smjena svake 2.4 s, bez pokreta |
| Pozornica Auto Merge | petlja 2I + 1.4 s | iz igre | 3 mirne slike; u igri: ravna linija 0.30 s, bez vrtloga |
| Puls prstena | 0.7 s ciklus, alfa 0.55–1 | sin | stalno 1 |
| Loot Burst: 5 cvjetova lete | 0.55 s svaki, razmak 0.07 s, luk 120 px, 1 → 0.55 | cubic in-out | bez leta |
| Loot Burst: traka se puni | 0.60 s, kreće na 0.45 s | cubic out | odmah |
| Loot Burst: otključavanje | toast „Frost Orchard unlocked!” 0.4 s poslije „+5 Pumpkin”; kartica prelazi na sljedeću sezonu | — | isto, bez pokreta |
| Tri tačke (čekanje) | 0.9 s ciklus, razmak 0.18 s, skok 8 px | sin | mirne tačke, 60 % |
| Free coins nagrada | pilula mint ✓ + 0.30 s ×1.1, nazad za 0.6 s | sin | bez skaliranja |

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
| `game/scripts/ui/booster_preview_stage.gd` | Control s pravim `ArenaSeedChip`, `MergeHintMark`, `MuncherRig`, `UiPip`, `ArenaAutoMergeBadge`; poza = funkcija od t; `_process` samo dok je sheet otvoren |
| `game/scripts/ui/shop_loot_card.gd` | Loot Burst kartica (portret iz `art/boosters/loot_burst/<season>/icon.svg`, traka, medaljon, let 5 cvjetova) |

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

## 7. FPS (izmjereno, Faza 1)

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
- Alati: `tools/bench.py` (A/B, `--variant`), `tools/bench_table.py` (tabela), `tools/paint_diff.py` (izgled).
  `?paint=svg` vraća stari SVG način za poređenje.

## 8. Snimci

- `png/` — 1080×2400, svako stanje (spisak u `tools/capture.py`).
- `png/1920/` — 1080×1920 za listu, oba sheeta i Support.
- `png/opis.json` — kratak opis svakog PNG-a i videa (ime fajla → šta se vidi i šta je tapnuto), za galeriju.
- `video/merge_hint.mp4` — lista → sheet → cijela petlja → kupovina u dva tapa → zatvaranje.
- `video/auto_merge.mp4` — sheet → Lv 2 pregled → Lv 4 pregled (Muncher jede, Auto Merge spaja) → kupovina Lv 2.
- `video/loot_support.mp4` — Loot Burst kupovina (let cvjetova, traka) → Support → Free coins s reklamom → „Not available”.
- Svaki video ima i mali GIF i poster.
