# Shop · Boosters i Support — specifikacija mockupa

Mockup za odobrenje. Kod u `game/` se ne dira dok vlasnik ne odobri.
Kratki pregled i pitanja: `docs/04-experience/ui-redesign/shop-boosters.md`.

## Kako otvoriti

- `index.html` direktno u Edgeu ili Chromeu (`file://` radi). Desno je panel za stanja.
- Telefon je UI kit v1 (`../kit/`, `claude/ui-kit-f5144a` 73715d1): isto zaglavlje, ista donja navigacija, isti font i boje kao ostali tabovi. Recepti iz kita v1: potvrda = mint, „Yours” = svijetlo mint, toast = tamna pilula, zastor plum .48, reklame = nebo, lavanda samo pravi novac.
- Pokret i zvuk su iz kita v1.1 (`0e91e5e`, Faza 2): `kit/motion.js` daje trajanja i krive igre (`MM.motion.T`, svaki token s izvorom u kodu igre) i Reduce motion kao `UiMotion`; `kit/audio.js` pušta zvukove igre iz `game/data/audio/sounds.json` po pravilima `AudioManager`-a. Pravilo: igra je uzor. Šta igra već ima radi isto kao u igri.
- Sadržaj je crtan u pravim pikselima igre (širina 1080) i skaliran na telefon. Brojevi u ovom dokumentu su pikseli igre.
- Snimanje: `python design/ui-redesign/shop-boosters/tools/capture.py` (PNG) i `--videos` (MP4 + GIF).
- Živi test (dijeljeni headless Edge, kit zakup, bez zvuka): `python design/ui-redesign/shop-boosters/tools/live_test.py` — tapovi, zvuk na pritisak/puštanje, prag 12 px, skrol, Support. Krug 7 (`g_r7_*`) tapka pravim prstom (`Input.dispatchTouchEvent`): sva 4 sheeta iz Shopa i s Home, nivoi, kupovina na oba mjesta, 3 slučaja za Camp, dupli tap, otkazivanje, Reduce motion. Jedna grupa: `live_test.py r7_home`.
- Ekrani u mockupu (krug 7): Shop, Home (pločica Boosts + sheet) i Camp. Journal i Arena su prazni (samo napomena). Donja navigacija radi: tap mijenja stranicu kao `SwipePager.go_to_page` (0.28 s, cubic out).
- Podaci igre (SVG sjemenki, cvijeća, Pip, Muncher, animacije rig-a): `tools/build_data.py` → `js/game-data.js`.

## 1. Boosters tab

### Raspored

| Element | Mjere | Napomena |
|---|---|---|
| Tenda s tabovima | visina 172, tab 120 visok, radius 60 | Seasons · Looks · Boosters · Support. Aktivni tab je breskva. |
| Naslov sekcije | 88 visok, ikona 72, tekst 46 | „Arena helpers”, „Run boosts”, „Season boosts”. Sekcija bez kartica se ne crta. |
| Kartica | 1032 široka, ivica 6, radius 52, sjena 11 | Isti šablon kao Shop v2. „Yours” kartica ima krem `#FFF6D6`. |
| Vinjeta | 980 × 300, radius 34 | Statična slika Arene ili staze (bez animacije, jedan frejm scene). Pilula „▶ Preview” gore desno. |
| Oznaka na vinjeti | 72 visoka | „✓ Yours”, „Lv 2 · every 6s”, „Off”. |
| Ime + opis | 52 / 36 | Opis je jedna rečenica. |
| Dugme | 128 visoko, min 280 široko, radius 60 | Kupuje direktno (vidi stanja). |

Kartice u ovom mockupu:

- **Merge Hint** — 1,500 coina, jednom zauvijek. Vinjeta: pet sjemenki, prst drži prvu, oznaka na najbližoj.
- **Auto Merge** — nivoi 1–4 (svaka sezona svoj). Vinjeta: Pip sa značkom, Muncher jede, par leti jedan prema drugom. Ispod opisa četiri crtice nivoa. Cijena = cvijeće + coini, isto kao u Boosts sheetu na Home.
- **Magnet** (krug 7) — nivoi 1–4 po sezoni. Vinjeta: staza, Pip u trku, prsten dometa, coin leti Pipu. Oznaka „Lv 1 · reach 95”.
- **Loot Boost** (krug 7) — nivoi 1–4. Vinjeta: kraj trke, mala ladica nagrada i zlatna pilula „Loot Boost ×1.5”.
- **Twin Seeds** (krug 7) — nivoi 1–4. Vinjeta: Pip upravo uhvatio par (dvije sadnice, „x2”).
- Cijena sva četiri nivo-boosta (Magnet, Loot Boost, Twin Seeds, Auto Merge) je ista tabela kao Boosts sheet na Home: Lv 1 = 5 Barn Tulip + 100, Lv 2 = 10 Sunfence + 250, Lv 3 = 2 Harvest Pumpkin + 500, Lv 4 = 5 Harvest Pumpkin + 800 (Country Bloom). Kupljen nivo je isti na oba mjesta.
  - Izvor u igri (grana `claude/next-build-integration-88396f`), ne prepisivati brojeve: količina `UiCamp.upgrade_flower_cost(level)`, coini `UiCamp.upgrade_coin_cost(level)`, cvijet `GameState.upgrade_flower_type(season, level)` (nivo 0 → prvi ★2, 1 → drugi ★2, 2–3 → ★3 sezone), stanje `UiCamp.upgrade_state(...)`, manjak `GameState.upgrade_shortfall(track)`.
  - Sezona je `GameState.upgrade_sheet_season_id()`: na Homeu otvoreno polje, inače aktivna sezona. Naslov pregleda i pilula Boosts sheeta pokazuju tu sezonu.
- **Loot Burst** — 1,000 coina, ponovljivo. Nema pop-up. Kartica pokazuje: medaljon s bundevom, zrakama i „+5” (art s grane `claude/ui-capture-b98683`, `art/boosters/loot_burst/<season>/icon.svg`, kopija u `art/`) → traka „11 / 40” s isprekidanim duhom „+5” → zaključan medaljon Frost Orcharda (siv ★3 cvijet te sezone). Kad +5 daje dovoljno, opis postaje zelen: „Enough to open Frost Orchard”. Kad je cilj dostignut (42 / 40), opis je „Frost Orchard is ready to open”, a dugme postaje „Open on Home” (odluka vlasnika B3 B, 2026-12-28). Shop ne otključava, sezonu otvara igrač na Home (kao u igri, `boosters.gd:62`).
- **Primjer boostera sa zalihom** (samo za skalabilnost, isključen po defaultu) — brojač „×3” na vinjeti, cijena po komadu.

### Stanja dugmeta

| Stanje | Izgled | Tap |
|---|---|---|
| Dostupno (coini) | žuto `#FFD56B`, ikona coina + cijena | prvi tap → potvrda |
| Dostupno (cvijeće + coini) | `🌻 10 │ 🪙 250` | prvi tap → potvrda |
| Potvrda | mint `#A8E6CF`, ✓ + cijena (kit v1); zlatna traka 8 px se skraćuje 3 s | drugi tap u 3 s → kupljeno; inače se vraća |
| Kupljeno (0.6 s) | „✓ Yours” (Auto Merge: „✓ Lv 2”) + prsten iz sredine | poslije 0.6 s „Yours” / sljedeći nivo; Loot Burst nema ovo stanje (kao u igri) |
| Nema dovoljno | ravno `#F1EAE0`, bez sjene, ikone blijede | Merge Hint / Loot Burst: trese se, coin čip pulsira, oblačić „Need 680 more coins”. **Nivo-boost (krug 7): trese se, pa prelaz u Camp** (§ 2c), nikad u Shop |
| Imaš (Yours) | svijetlo mint `#DCF5EC`, tekst `#2E7A5E`, bez sjene, ✓ „Yours” | ništa |
| Max | kao „Yours”, ✓ „Max” | ništa |
| Zaliha (primjer) | dostupno + „×3” na vinjeti | kupi još jedan |
| Open on Home (Loot Burst, cilj dostignut) | breskva `#FFB88C`, kućica `tab_home` + „Open on Home”, kao Seasons `[data-k="play"]` | `ui_play`, prelaz na Home; ništa se ne troši. Mockup nema Home, pa pokaže tihi toast „Opening Frost Orchard on Home” (odluka B3 B) |

Kupovina iz pop-upa i sa kartice je ista funkcija, isto stanje, ista potvrda.

### Tapovi

| Gdje | Šta |
|---|---|
| Bilo gdje na kartici osim dugmeta (Merge Hint, Auto Merge, Magnet, Loot Boost, Twin Seeds) | otvara sheet s pregledom |
| Dugme na kartici | kupovina (dva tapa) |
| Loot Burst kartica | nema sheet; samo dugme kupuje |
| Tab u tendi | prebacuje stranicu |

Dugme i kartica okidaju na puštanje prsta. Van liste (tabovi, sheet) zvuk tapa ide na pritisak, kao kit ui.tapSound. U listi pomak > 12 px igre poništava tap, a povlačenje preko dugmeta skrola listu (prag 12 px, os 1,2).

## 2. Sheet s pregledom (Merge Hint, Auto Merge, Magnet, Twin Seeds, Loot Boost)

| Element | Mjere |
|---|---|
| Sheet | od dna, radius 64, ivica 6, zastor iza `rgba(42,34,51,.48)` (kit `--veil`) |
| Ručka | 140 × 14 |
| Zatvori (×) | zona 120 × 120, krug 88 |
| Zaglavlje | ikona 124, naslov 64, opis 38 |
| Arena / staza pozornica | 984 × 880, radius 32 (na 1080×1920 se smanji do min 600, dno ostaje: Pip i sjemenke se vide) |
| Oznaka „Country Bloom · Arena” / „· Run” | gore lijevo; „Reduce motion” gore desno (na stazi dolje desno, gore je HUD trke) |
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

Nivoi (4 dugmeta, 156 visoka): kupljeni su mint s ✓, sljedeći ima isprekidanu ivicu i „Next”, odabrani ima prsten. Tap na nivo → pregled te brzine u pravom intervalu (pošteno: igrač vidi tačno šta dobija). Ispod: „Preview: Lv 3, a pair every 4s · Now every 8s”. Isto za Magnet („Preview: Lv 4, reach 260 · Now reach 95”), Twin Seeds („16% of seeds drop as a pair”) i Loot Boost („loot ×1.5 at run end”).

Dugme kupuje samo sljedeći nivo. Kad fali cvijeća ili coina: tres, pa prelaz u Camp (§ 2c).

Isti sheet (isti kod, `openSheet`) otvara i tap na karticu u Boosts sheetu na Home (§ 2b). Tada se otvara preko Boosts sheeta; zatvaranje vraća na Boosts.

### Staza (krug 7) — Magnet, Twin Seeds, Loot Boost

Jedna scena trke, crtana kao u igri (`lane_background.gd`, `ui_run.gd`, `player.gd`, `run_controller.gd`, grana `claude/next-build-integration-88396f`). Kod: `js/run.js` (`RunStage`).

| Dio | Iz igre |
|---|---|
| Staza | 3 trake (x 270 / 540 / 810, široke 200), tamna zemlja `#2F4A33`, trake `#44663F`, ograde, mahovina ×0.35; skrol 456 px/s |
| Pip | rig „top” pogled, `run_gallop` + `lane_left/right` (0.22 s) + reakcija na hvatanje; y = 0.82 visine |
| Pickupi | coin (bob, okret), sjeme sa sjenom i oreolom po rijetkosti; let do Pipa: lerp(0.12, 0.2, d/232) s, quad in, luk 0.22·d |
| Magnet prsten | tačkice, alfa .32, okret 18°/s, puls 1.04 kad vuče; poluprečnik = domet |
| HUD | 2 chipa 180 × 128 (coini, sjeme) gore desno; komadi lete u chip 0.35 s, broj skoči |
| Kraj trke (Loot) | ladica nagrada + zlatna pilula „Loot Boost ×1.5” (`loot_screen.gd`, `reward_tray.gd`) |

Brojevi (tačno iz koda; u Godotu se čitaju iz ovih funkcija, ne prepisuju): domet `GameState.get_magnet_radius_for_level(lv)`, šansa `UiCamp.twin_chance(lv)`, množilac `GameState.get_loot_multiplier_for_level(lv)`, interval Auto Mergea `UiCamp.auto_merge_interval(lv)`, raspodjela plijena `GameState.scale_loot_coins` / `scale_loot_seeds`.

| Boost | Lv 0 | Lv 1 | Lv 2 | Lv 3 | Lv 4 |
|---|---|---|---|---|---|
| Magnet domet (40 + 55·lv) | 40 | 95 | 150 | 205 | 260 |
| Twin Seeds šansa | 0 % | 8 % | 16 % | 24 % | 32 % |
| Loot Boost množilac | ×1.0 | ×1.25 | ×1.5 | ×1.75 | ×2.0 |

Scenariji (petlja, pa ponovo):

- **Magnet** (8.6 s): coini u srednjoj traci, Pip skrene desno (2.2 s) pa nazad (4.4 s). Coini koje ostavi iza sebe dolaze sami ako su u dometu. Na Lv 4 domet hvata i kolonu u susjednoj traci. Izmjereno u kodu (Lv 1 / 2 / 3 / 4): trag A 2 / 2 / 3 / 5 coina, trag B 1 / 2 / 2 / 4, susjedna kolona 0 / 0 / 0 / 3; ukupno 5 / 6 / 7 / 14 coina (Lv 0: 4).
- **Twin Seeds** (11.5 s): 25 sjemenki u srednjoj traci. Parova je tačno round(šansa × 25): 2 / 4 / 6 / 8 (izmjereno), raspoređeni ravnomjerno. Par = dvije sadnice ±24, pečat „x2”, chip +2. Brojač „N pairs in M seeds”.
- **Loot Boost** (10.6 s): 12 coina i 4 sjemenke; na 6.35 s trka stane, ekran se zatamni, ladica pokaže pojačan broj i ispod „from 12”. Coini = round(n × množilac), sjeme po metodi najvećeg ostatka (prenijeto iz `game_state.gd`). Izmjereno: 12 coina → 15 / 18 / 21 / 24; 4 sjemenke → 5 / 6 / 7 / 8.
- **Odluka 16:** pregled jednog boosta drži sve ostale boostove trke na Lv 0, bez obzira na nivoe igrača (Magnet domet 40, Twin 0 %, Loot ×1.0). Svi igrači vide iste brojeve, kao u tabeli.
- Reduce motion: mirne slike, bez pokreta i bez zvuka, smjena svake 2.4 s (bez pretapanja). Trenuci petlje (s): Magnet 2.27 / 4.47 / 6.0 / 7.3; Twin: prvo hvatanje, prvi par, polovina niza, kraj niza; Loot 2.0 / 4.0 / 7.6 (ladica). Isto kao Merge Hint i Auto Merge (U3a), pa je ponašanje jedno za svih 5 pozornica.
  - Godot: `Timer` 2.4 s, `_process` isključen, jedno crtanje po smjeni (pravilo 10 iz `fps-budzet-godot.md` § 9). U mockupu je to izmjereno: JS 0,19 ms po frejmu, isto kao prazna stranica.
  - `plan-ugradnje.md` § 6.6b kaže „petlja stoji i pokazuje krajnje stanje nivoa”. Plan na istom mjestu kaže da tačan sadržaj daje krug 7, pa važi ovo: mirne slike koje se smjenjuju. One ne pokreću ništa, a igrač s Reduce motion i dalje vidi kako boost radi.

### Tekstovi (engleski, tačno kao u igri)

| Mjesto | Auto Merge | Magnet | Twin Seeds | Loot Boost |
|---|---|---|---|---|
| Opis u zaglavlju sheeta | Merges a matching pair for you, in the Arena | Pulls nearby pickups to Pip, in runs | A seed can drop as a pair, in runs | More coins & seeds at the end of every run |
| Oznaka na vinjeti kartice | `Lv 2 · every 6s` / `Off` | `Lv 1 · reach 95` / `Off` | `Lv 1 · 8% pairs` / `Off` | `Lv 1 · loot ×1.25` / `Off` |
| Mali red na čipu nivoa | `every 8s` | `reach 95` | `8%` | `×1.25` |
| Red ispod nivoa | `Preview: Lv 3, a pair every 4s · Now every 8s` | `Preview: Lv 4, reach 260 · Now reach 95` | `Preview: Lv 2, 16% of seeds drop as a pair · Now 8%` | `Preview: Lv 1, loot ×1.25 at run end · Now off` |

- Na Lv 0 „Now” je `off`, osim Magneta: `Now reach 40` (osnovni domet radi i bez boosta).
- Red ispod dugmeta: `Upgrade to Lv 2: reach 150.` + jedna rečenica:
  - pregled otvoren iz Shopa: `Same price as in Boosts on Home.`
  - pregled otvoren s Homea: `Same price as in the Shop.`
  - kupovina se može platiti, a troši ★3 cvijeće ispod onoga što čuva sljedeća sezona: `Uses flowers saved for Frost Orchard.` (odluka 17). To je isti uslov kao `GameState.upgrade_uses_kept_flowers`, samo za jedan trak: cvijet nivoa je ★3, rezerva `upgrade_flower_reserve(type) > 0`, a `stash[type] − upgrade_flower_cost(level) < rezerva`. Tekst je `UiHomeField.S_UPGRADE_USES_KEPT`. Kupovina iz pregleda zaobilazi Boosts sheet, pa bi se upozorenje inače izgubilo.
  - max nivo: `Top level. Each season has its own Magnet level.`
  - Red je sitni tekst 34, centriran, širine sheeta. Može preći u dva reda (`png/magnet-kept.png`), pa labela u Godotu treba `autowrap`, a ispod dugmeta mjesto za 2 reda.
- Brojač na stazi: Twin `2 pairs in 25 seeds`; Loot ladica `This run: 12 coins, 4 seeds · with ×1.25: 15 and 5`, pilula `Loot Boost ×1.25`, ispod broja `from 12`.
- Sheet se otvara s odabranim sljedećim nivoom (`Next`); na max nivou je odabran Lv 4. Tap na čip nivoa: `ui_tap`, pregled kreće ispočetka na tom nivou.

## 2b. Home › Boosts (krug 7)

| Element | Mjere | Iz igre |
|---|---|---|
| Pločica „Boosts” | 180 × 180 na (876, 24), krem, ivica 3, radius 32, sjena 8 | `field_upgrades_button.gd`: glif 74 (dvije strelice), 4 reda po 4 tačke = nivoi 4 boosta, crvena tačka kad se nešto može kupiti (diše 1 → 1.12, 1.6 s; Reduce motion: miruje) |
| Sheet | visina 1486, krem, gornji radius 36 | `main_menu.gd:1560-1648`: pilula sezone, red „Uses flowers saved for Frost Orchard” kad kupovina troši ★3 cvijeće za sljedeću sezonu, 4 kartice, dugme Close 132 |
| Kartica | 1032 × 264 | `upgrade_card.gd`: ikona 120, ime 50, opis 30, 4 tačke + „Lv 1 / 4”, red „Reach 95 → 150” |
| Dugme cijene | 300 × 132 (+ red „Need …” 36) | `upgrade_price_button.gd`: disk cvijeta + „×10” + coini; kad fali: sivo, manjak roze, ispod „Need 3 ◉ · 200 ◎” |

Tapovi:

| Gdje | Šta |
|---|---|
| Pločica | `ui_tap` na pritisak, `ui_open` kad se sheet otvori |
| Kartica (bilo gdje osim cijene) | **novo:** isti preview sheet kao u Shopu (`ui_tap`, `ui_open`) |
| Cijena (dosta) | jedan tap, kao danas u igri: `upgrade`, kartica bljesne mint `#E9F8F0` s ivicom 4 i „Done” 0.4 s; coin chip skoči bez „−N” (igra „−N” pokazuje samo iz Shopa, `shop_screen.gd:770`) |
| Cijena (fali) | `ui_denied` + tres, pa Camp (§ 2c) |
| Close | `ui_tap` na pritisak (PopupButton), `ui_close` kad se zatvara |

**Odluka 15 (2026-12-29, po preporuci):** cijena na Home kartici kupuje **jednim** tapom (igra danas), a dugme u preview sheetu (iz Shopa i s Homea) **s dva** (potvrda, isto `ShopBuyButton` kao u Shopu). Razlozi su u `shop-boosters.md`, pitanje 15.

| Kupovina nivoa | Tapova | Zvuk | „−N” ispod coin chipa | Poslije |
|---|---|---|---|---|
| Cijena na Home kartici | 1 | `upgrade` + haptika 25 | ne (igra danas) | kartica bljesne, „Done” 0.4 s |
| Dugme u pregledu (iz Shopa ili s Homea) | 2 (traka 3 s) | `upgrade` + haptika 25 (P13) | da | „✓ Lv 2” 0.6 s, prsten, pregled prelazi na sljedeći nivo |
| Dugme na Shop kartici | 2 | `upgrade` + haptika 25 | da | kao pregled |

Sva tri mjesta zovu istu funkciju igre (`GameState.try_upgrade_magnet` / `try_upgrade_multiplier` / `try_upgrade_twin` / `try_upgrade_automerge`), pa je nivo isti svuda.

Preview sheet otvoren s Homea potpuno pokriva Boosts sheet (vidi `png/home-preview.png`). Zato Boosts sheet ispod njega može biti `visible = false` (pravilo 5) bez promjene izgleda. Zatvaranje pregleda ga vraća.

### Krug 8 (2026-12-31) — Home lista jezikom Shopa

Vlasnik je tražio da lista Boosts na Homeu izgleda kao Shop kartica traka i pop-up. Stari izgled `upgrade_card.gd` (ikona, opis, tačke) više ne ostaje. Mockup: `png/krug8/` (k8-home, k8-home-max, k8-home-short, k8-home-bought, k8-home-preview, k8-home-opening, k8-home-route, `1920/k8-home.png`).

| Element | Mjere (Godot) | Šta je novo |
|---|---|---|
| Sheet | visina 1486 (ista), boja stranice `#FBEDD7`, rub tinte 6, gornji radius 64, ručka 140 × 14 | kao `ShopSheet` |
| Zaglavlje | mint pločica 124 s dvostrukom strelicom, „Boosts” 64, „Levels for **Country Bloom**” 38, krug „×” 112 desno | „×” zamjenjuje dugme Close na dnu (isti čvor `%UpgradesCloseButton`) |
| Napomena | pilula `#EEF3E4`, 56 visoka, u razmaku 64 iznad kartica | ista rečenica „Uses flowers saved for …”, kartice se ne pomjeraju |
| Kartica | 1032 × 288, bijela, rub 4, radius 36, tvrda sjena (Shop `card_style`); na Lv 4 krem „yours” | |
| Vinjeta | 332 × 240, isječak Shop vinjete (ista pečena slika, isti keš), okvir radius 24, oznaka „Lv 2” / „Off”, ▶ | dok se peče: ikona boosta na boji pozornice |
| Red imena | ime 52 + 4 crtice 40 × 20 (mint = kupljeno) | crtica novog nivoa čeka let cvjetića (#17) |
| Efekat | „Reach 150 → [205]” (mint pilula), na max „Reach 260 Top level” | |
| Fali | isprekidan roze chip „2 / 5” s cvijetom i / ili „300 / 500” s coinom (Camp ghost) | red „Need …” ispod dugmeta je nestao |
| Cijena | puna širina kolone, lice Shop dugmeta (`BoostBuyButton.draw_face`): zlatno, disk cvijeta + broj │ coin + cijena; fali = ravno; max „✓ Max”; kupljeno „✓ Lv N” + prsten | i dalje **jedan** tap (odluka 15) |

Tap na karticu van cijene i dalje otvara pregled; manjak i dalje ide u Camp (§ 2c).

## 2c. Fali cvijet ili coini → Camp (krug 7, FIX-TEL-9d)

Isto iz Shopa (kartica ili sheet) i s Home (kartica ili preview sheet). Kod igre: `main_menu.gd:816-867`, `meta_hub_controller.gd:1072-1201`, `camp_controller.gd:1098-1290`, `ui_camp.gd:986-1033`, test `boost_missing_to_camp_smoke.gd`.

| t (s) | Šta |
|---|---|
| 0 | tap: `ui_denied`, dugme se trese 0.32 s |
| 0.46 | stranice klize u Camp (`ui_swipe`, 0.28 s cubic out). Reduce motion: poslije 0.3 s, bez tresa |
| +0.35 | sheet nestane odjednom (bez zvuka) |
| kad Camp stane + 1 frejm | isticanje: prsten `#EF5D7A` debljine 7 trepne 3× (0.16 s, dolje do 0.15), chip se trese, oblačić iskoči 0.85 → 1 za 0.18 s. Reduce motion: prsten stoji, bez tresa |
| +3.2 | isticanje nestane samo (fade 0.2 s); svaki tap ga skine odmah (tap i dalje radi svoje); izlazak iz Campa ga skine bez fadea |

Tri slučaja:

| Slučaj | Camp |
|---|---|
| Cvijet postoji, ali nema dovoljno | Flowers, chip cvijeta izabran, prsten, oblačić „Need 3 more Barn Tulip”; u traci za prodaju „Twin Seeds needs 3 more of these” (traka pripada izabranom chipu, kao `camp_trade_bar.gd:207-215`, pa ostaje i kad prsten nestane) |
| Cvijeta nema | Flowers, siva prazna kartica „Not in your Camp · 0 / 5”, oblačić „Need 5 Barn Tulip” + „Catch its seeds in runs” (ili „Merge its seeds in the Arena” kad igrač ima sjeme tog cvijeta) |
| Fale samo coini | Seeds, prsten oko coin chipa u zaglavlju, oblačić „Need 200 more coins” + „Trade spare seeds for coins” |

Dva tapa zaredom = jedan prelaz. Zatvoriš sheet dok se dugme trese → prelaza nema. **Nikad u Shop** (Pillar 2): Camp pokazuje kako se do cvijeta dolazi igrom.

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
| Pozornica staze (Magnet, Twin, Loot, krug 7) | petlja 8.6 / 11.5 / 10.6 s (§ 2) | iz igre | 4 / 4 / 3 mirne slike, smjena 2.4 s, bez zvuka |
| Prelaz stranice (donja navigacija) | 0.28 s | cubic out | ×0.55 |
| Home › Boosts sheet | otvaranje 0.32 s (počne 2 frejma kasnije) · zastor 0.22 s; zatvaranje 0.28 s | cubic out · linear · cubic in | `UiMotion` |
| Home kartica kupljena | mint `#E9F8F0`, ivica 4, „Done” 0.4 s | — | isto |
| Crvena tačka na pločici Boosts | 1 → 1.12, ciklus 1.6 s | kosinus | miruje |
| Fali → Camp | tres 0.32 s, čekanje 0.46 s, klizanje 0.28 s, sheet nestane +0.35 s | linear · cubic out | čekanje 0.3 s, bez tresa |
| Prsten u Campu | 3 treptaja (0.16 s dolje do 0.15, 0.16 s gore), stoji do 3.2 s, fade 0.2 s | linear | stoji od početka |
| Oblačić u Campu (CoachBubble) | 0.85 → 1 + fade, 0.18 s | back out | bez rasta |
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

Imena fajlova i vlasništvo po paketima daje `docs/04-experience/ui-redesign/plan-ugradnje.md` § 5 (grana `claude/redesign-port-plan-cdd1d0`). Kad se ime ovdje razlikuje, važi plan. Merge Hint, Loot Burst i Support su paket **U3a**, a 4 traka (Auto Merge, Magnet, Twin Seeds, Loot Boost) paket **U3b** (§ 6b niže).

Novi fajlovi:

| Fajl | Šta |
|---|---|
| `game/scripts/economy/booster_catalog.gd` | katalog redova (gore), jedini izvor za Shop |
| `game/scripts/ui/shop_booster_sheet.gd` | sheet: zaglavlje, pozornica, koraci/nivoi, `ShopBuyButton`; koristi `SheetSlide` |
| `game/scripts/ui/booster_preview_stage.gd` | Control s pravim `ArenaSeedChip`, `MergeHintMark`, `MuncherRig`, `UiPip`, `ArenaAutoMergeBadge`; poza = funkcija od t; `_process` samo dok je sheet otvoren; bez zvuka (B1 A); šav petlje = usisavanje + usipanje (`mac:1938`, `chip:242`) |
| `game/scripts/ui/shop_loot_card.gd` | Loot Burst kartica (portret iz `art/boosters/loot_burst/<season>/icon.svg`, traka, medaljon); bez leta, kao `ss:704` danas |
| `game/scripts/ui/run_preview_stage.gd` (krug 7; u planu U3b: `ui/boosts/boost_stage_run.gd` + `boost_stage_magnet.gd` / `boost_stage_twin.gd` / `boost_stage_loot.gd`) | staza za Magnet / Twin Seeds / Loot Boost: statični dio `lane_background.gd` jednom u teksturu, skrol kao u trci, `UiPip` „top” rig (jedan animirani Pip), pickupi kao `coin_visual.gd` / `seed_visual.gd` bez fizike, kraj trke = `reward_tray.gd` s pilulom iz `loot_screen.gd`; poza = funkcija od t; bez zvuka; `_process` samo dok je sheet otvoren |

Izmjene:

| Fajl | Izmjena |
|---|---|
| `game/scripts/ui/shop_screen.gd` | sekcije iz kataloga, prazna sekcija se ne crta, otvaranje sheeta |
| `game/scripts/ui/shop_booster_card.gd` | vinjeta (jednom nacrtana u `SubViewport` → tekstura), „▶ Preview”, oznaka, crtice nivoa, tap na karticu |
| `game/scripts/ui/shop_buy_button.gd` | cijena cvijeće + coini, „Not available”, tri tačke, oblačić s tačnim manjkom |
| `game/scripts/ui/shop_support_card.gd` | „Not available”, napomena, Restore skriven kad IAP ne radi, bez odbrojavanja Starter Packa |
| `game/scripts/visual/ui_shop_v2.gd` | tokeni `NA #EFE7DC`, `MONEY_SOFT #EAD2FF` |
| kupovina nivoa (U3b) | Shop kartica, pregled i Home kartica zovu iste funkcije: `GameState.try_upgrade_automerge` / `try_upgrade_magnet` / `try_upgrade_multiplier` (Loot Boost) / `try_upgrade_twin`. `game_state.gd` i `boosters.gd` se ne mijenjaju |
| `game/scripts/ui/main_menu.gd` (krug 7) | tap na `UpgradeCard` van dugmeta cijene otvara isti sheet s pregledom (`boost_track_sheet.gd`, preko Boosts sheeta, `from = home`); dugme cijene ostaje jedan tap; Boosts sheet je ispod pregleda `visible = false` |
| `game/scripts/ui/popup/upgrade_card.gd` (krug 7) | signal `preview_requested` na tap van dugmeta cijene; pritisak kartice ne smije uzeti tap dugmeta |
| `game/scripts/ui/shop_screen.gd` (krug 7) | manjak na nivo-boostu → isti tok kao `main_menu.gd:_route_missing_to_camp` (tres, 0.46 s, `go_to_page(CAMP)`, isticanje), umjesto oblačića; zajednička funkcija je `ui/boosts/boost_missing_route.gd` (plan § 6.6b), iz `main_menu._route_missing_to_camp` |
| `field_upgrades_button.gd`, `upgrade_price_button.gd`, `camp_controller.gd`, `camp_ghost_chip.gd`, `camp_missing_fx.gd`, `coach_bubble.gd` | bez izmjena: pločica, cijena i isticanje u Campu (FIX-TEL-9d) već rade; mockup ih samo prikazuje |
| `shop_free_coins_row.gd` (grana `claude/b24-rewarded`) | tačkice umjesto teksta, `done` bez odbrojavanja |
| `game/scripts/camp/arena_seed_chip.gd`, `merge_hint_mark.gd`, `muncher_rig.gd` | bez izmjena; koriste se kao jesu |

Testovi: `touch_scroll_smoke` za tap na karticu dok se lista skrola; novi smoke za sheet (otvori, kupi u dva tapa, zatvori); test „kupovina iz Shopa i iz Boosts sheeta daje isti nivo”. Krug 7: `boost_missing_to_camp_smoke.gd` dobija slučajeve iz Shopa (kartica i sheet) i iz preview sheeta na Home (cvijet postoji / nema ga / fale coini, dupli tap, otkazivanje, nikad Shop); novi smoke „preview staze je tih” (0 zvukova za cijelu petlju).

### 6b. Paket U3b (krug 7, odobren 2026-12-29) — šta uzeti odavde

| Dio | Fajl u U3b (plan § 5.2) | Ovdje |
|---|---|---|
| Sheet s pregledom za 4 traka: zaglavlje, pozornica 984 × 880, nivoi 1–4, red „Preview …”, dugme, red ispod dugmeta | `ui/boosts/boost_track_sheet.gd` na `ShopSheet` (U0a) | § 2 (tabela sheeta, Tekstovi) |
| Mini Arena za Auto Merge | `boost_stage_automerge.gd` | § 2 Auto Merge |
| Staza (zajednička) i scenariji Magnet / Twin / Loot | `boost_stage_run.gd`, `boost_stage_magnet.gd`, `boost_stage_twin.gd`, `boost_stage_loot.gd` | § 2 Staza (dijelovi, brojevi, scenariji, mirne slike) |
| Kartice u Shopu | `boost_track_section.gd` | § 1 |
| Home kartica: tap van cijene → pregled; cijena = 1 tap | `upgrade_card.gd`, `main_menu.gd` (samo Boosts sheet) | § 2b |
| Fali cvijet ili coini → Camp | `boost_missing_route.gd` | § 2c |
| Tokeni (boje, mjere) | `visual/ui_boosts.gd` | § 1, 2, 2b, 4 |

- **Raspored u Shopu:** Auto Merge je u sekciji „Arena helpers”, uz Merge Hint (U3a). Magnet, Loot Boost i Twin Seeds su u sekciji „Run boosts”. Plan § 6.6b govori o jednoj sekciji „Boosts” s 4 kartice. Važi raspored iz mockupa: `boost_track_section.gd` daje karticu za svaki trak i sekciju „Run boosts”, a U3a stavi karticu Auto Mergea u „Arena helpers”. Na Homeu su sve 4 kartice u Boosts sheetu, redom Magnet, Loot Boost, Twin Seeds, Auto Merge (`UPGRADE_KINDS`).
- **Brojevi i cijene** se čitaju iz funkcija igre (§ 1, § 2), ne prepisuju. Testovi neka porede pregled s tim funkcijama: Magnet Lv 1–4 = 5 / 6 / 7 / 14 coina, Twin = 2 / 4 / 6 / 8 parova od 25, Loot = 15 / 18 / 21 / 24 coina od 12.
- **Tri slučaja Campa** (§ 2c): cvijet postoji / cvijeta nema (siva kartica, „Catch its seeds in runs” ili „Merge its seeds in the Arena”) / fale samo coini (Seeds, prsten oko coin chipa). Uvijek Camp, nikad Shop. Oblačić „Need N more coins” iz Shopa se za ova 4 traka ne koristi. Dva tapa = jedan prelaz; zatvoren sheet tokom tresa = nema prelaza. Traka „X needs N more of these” pripada izabranom chipu (`camp_trade_bar.gd:207-215`).
- **Zvuk:** pregled je tih (B1 A). Kupljen nivo s bilo kojeg mjesta: `upgrade` + haptika 25 (P13). Manjak: `ui_denied` + tres, pa `ui_swipe` (prelaz stranice). Tap na karticu: `ui_tap` + `ui_open`. Tap na čip nivoa: `ui_tap`.
- **Reduce motion** (§ 2 Staza, § 4): mirne slike svake 2.4 s, `Timer`, bez `_process`; Home: crvena tačka na pločici miruje; Camp: prsten stoji, bez tresa, čekanje 0.3 s umjesto 0.46 s; sheet i stranice po `UiMotion`.
- **FPS** (`fps-budzet-godot.md` § 9 i § 7 niže):
  - Pozornica i okvir sheeta se pripremaju unaprijed, u komadima ≤ 2,5 ms po frejmu (pravila 6, 12, 14), dok je otvoren Boosters tab ili Boosts sheet na Homeu. Tap samo pokaže pripremljeno.
  - Statični dio staze je jedna pečena tekstura (pravilo 7). Skroluje se pomakom (shader ili `region`), ne pomjeranjem čvorova. Pickupi i komadi koji lete u HUD dolaze iz bazena (pravilo 9). Pip je jedan animirani rig.
  - `_process` radi samo dok je sheet otvoren. Ekran ispod sheeta je sakriven (pravilo 5).
  - Vinjete na karticama su jedan frejm scene (statična tekstura), bez petlje.
  - Mockup: sheet sa stazom je 53–59 fps na laptopu (Auto Merge 60). Staza je ~25–40 % skuplja od mini Arene, jer se cijela površina skroluje. Cilj na telefonu je kao svugdje: GPU ≤ 5,5 ms, main + render ≤ 6 ms.
- **Testovi koji odgovaraju živom testu mockupa** (`tools/live_test.py`, grupe `r7_*`, pravi dodir): tap na karticu otvara pregled (Shop i Home), tih pregled, nivoi, kupovina u dva tapa, isti nivo na oba mjesta, 3 slučaja Campa, dupli tap, otkazivanje, izlazak iz Campa gasi isticanje, red „Same price …” / „Uses flowers saved …”.

## 7. FPS (izmjereno, Faza 1, Faza 2 i krug 7)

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
- **Krug 7 (2026-12-29, `bench/k7.*`, `bench/k7-rm.*`):** CPU 1× i 4×, 2 ponavljanja, bez drugih sesija u Edgeu.

  | Scena | 1×: frejm avg / p95 | JS po frejmu | ms/s naš proces (main + raster) | 4×: avg / p95 |
  |---|---|---|---|---|
  | lista s Run boosts (3 mirne vinjete) | 16,7 / 16,8 | 0,01 | 122 (88 + 0) | 16,7 / 16,7 |
  | sheet Auto Merge (poređenje) | 16,8 / 16,8 | 2,5 | 733 (654 + 20) | 33,1 / 66,7 |
  | sheet Magnet Lv 4 | 19,0 / 25,1 | 4,4 | 1031 (924 + 44) | 35,9 / 58,4 |
  | sheet Twin Seeds Lv 4 | 17,0 / 16,8 | 3,9 | 908 (777 + 64) | 33,7 / 58,4 |
  | sheet Loot Boost Lv 4 | 17,6 / 16,8 | 3,7 | 812 (702 + 49) | 26,6 / 50,0 |
  | Reduce motion, staza | 16,9 / 16,8 | 0,19 | 201 (147 + 14) | 17,7 / 16,8 |
  | Reduce motion, Merge Hint | 16,8 / 16,7 | 0,11 | 183 (138 + 8) | 17,9 / 16,8 |
  | Home › Boosts (otvaranje) | 21,6 / 16,8 | 0,2 | 516 (39 + 460) | 17,4 / 16,8 |
  | fali cvijet → Camp | 16,9 / 16,7 | 0,1 | 265 (55 + 185) | 17,5 / 16,8 |

  - Staza je ~25–40 % skuplja od Auto Merge pozornice u prototipu: cijela površina se pomjera svaki frejm (skrol), a canvas je 2624 × 2347 px. Na 1× je 50–59 fps.
  - **Reduce motion je prije crtao mirnu sliku u svakom frejmu** (staza 948 ms/s, JS 5,1 ms). Pravilo 10 iz `fps-budzet-godot.md` § 9 kaže da RM mora stvarno stati. Sad se slika crta samo kad se promijeni (svake 2,4 s): 201 ms/s, JS 0,19 ms. Ispravka važi i za Merge Hint i Auto Merge.
  - § 9 budžeta: 1 animiran Pip (staza), 0 čestica ambijenta, petlja jedna (scena), vinjete na karticama mirne (jedan frejm), lista ispod sheeta miruje, Home ispod Boosts sheeta miruje (crvena tačka ne diše dok je sheet otvoren).
  - Home › Boosts: prvo ponavljanje ima nekoliko frejmova do 117 ms (Edge prvi put rasterizuje livadu Homea), drugo je 60 fps i 215 ms/s. Tabela je medijan oba.
  - Za Godot: staza u pregledu je isti `LaneBackground` kao u pravoj trci, samo manja (984 × 880 umjesto cijelog ekrana). Trka u igri je već u budžetu, pa pregled ne donosi novu vrstu troška. Statični dio u teksturu, skrol kroz pomak (shader / `region`), pickupi iz bazena.
- Alati: `tools/bench.py` (A/B, `--variant`), `tools/bench_table.py` (tabela), `tools/paint_diff.py` (izgled).
  `?paint=svg` vraća stari SVG način za poređenje.

## 8. Snimci

- `png/` — 1080×2400, svako stanje (spisak u `tools/capture.py`).
- `png/1920/` — 1080×1920 za listu, oba sheeta, Support, a od kruga 7 i Run boosts, Magnet Lv 4, Loot ladicu, Home, Home › Boosts i Camp.
- `png/opis.json` — kratak opis svakog PNG-a i videa (ime fajla → šta se vidi i šta je tapnuto), za galeriju.
- `video/merge-hint.mp4` — lista → sheet → cijela petlja → kupovina u dva tapa → zatvaranje.
- `video/auto-merge.mp4` — sheet → Lv 2 pregled → Lv 4 pregled (Muncher jede, Auto Merge spaja) → kupovina Lv 2.
- `video/loot-support.mp4` — Loot Burst kupovina (traka skoči, „−1,000”, toast) → Support → Free coins s reklamom (coini lete u čip) → „Not available”.
- `video/magnet.mp4` (krug 7) — Run boosts → Magnet Lv 2 pregled → Lv 4 (domet hvata i susjednu traku) → kupovina Lv 2 u dva tapa → zatvaranje.
- `video/twin.mp4` (krug 7) — Home → pločica Boosts → tap na karticu Twin Seeds otvara isti pregled → Lv 1, pa Lv 4 → kupovina Lv 1 → nazad na Boosts (kartica pokazuje Lv 1, Loot Boostu sad fali Barn Tulip).
- `video/loot.mp4` (krug 7) — Loot Boost Lv 1 (×1.25): trka, kraj, ladica „15 from 12” → Lv 4 (×2.0: 24) → zatvaranje.
- `video/missing-camp.mp4` (krug 7) — fali cvijet s Home (Twin Seeds, Barn Tulip 2 / 5) → tres → Camp s prstenom i oblačićem → isticanje nestane samo → Shop › Loot Boost Lv 3, fale coini → Camp · Seeds, prsten oko coin chipa.
- `png/_kontakt-krug7.png` — sva stanja kruga 7 na jednoj slici.
- `png/magnet-kept.png` (poslije odobrenja) — red „Uses flowers saved for Frost Orchard.” ispod dugmeta (odluka 17). `png/home-preview*.png` i `video/twin.mp4` pokazuju „Same price as in the Shop.” (pregled otvoren s Homea).
- Svaki video ima i mali GIF i poster. MP4 ima zvuk: zvukovi igre iz `sounds.json` u tačnim trenucima (`Sfx.log`), limiter −1.5 dBFS. Spisak zvukova svakog videa: `video/<ime>_sfx.json`.
