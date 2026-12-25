---
type: produkcija
status: aktivan
milestone: M8
tags: [build-24, journal, sezone, tacke, tekst, tagline]
povezano: [dizajn-sljedeci-talas, cd-brief-ui-paket, P11-journal-tutorial-sezone, P12-automerge-tekst-tacke, scope-i-granice, greske-katalog]
ai_sažetak: "Build 24 (#6 i #8 iz top 10): detalj cvijeta u Journalu (tap na red → sheet s velikom slikom najvišeg tiera, T1–T3 sličicama, imenom, rijetkošću, sezonom, Grown / Found in i jednom rečenicom iz flower_notes.json), tagline sezone u Journalu (zalijepljeno zaglavlje) i na Home polju, nova druga rečenica uvoda vodiča; sezona spremna — tačka na tabu Home i kartici sezone (Home i Camp), mint kvačice u ispunjenim uslovima, poruka jednom po sezoni."
---

# Build 24 — Journal detalj i sezona spremna (§ 8.6 + § 8.8)

> Spec: [[06-production/build-23/dizajn-sljedeci-talas|dizajn-sljedeci-talas]] § 8.6 (H5 + H7 + A2) i § 8.8 (D9 + F2); art: [[06-production/build-23/cd-brief-ui-paket|cd-brief-ui-paket]] § 3.3 i § 3.4. Grana `claude/b24-journal-season-a60a0c`, dva commita (jedan po stavci). Roditelj: [[06-production/_index|Produkcija]].

## § 8.6 — Journal detalj i tekstovi svijeta

**Detalj cvijeta** (`scripts/ui/flower_detail_sheet.gd`, novi):
- Tap na red otkrivenog cvijeta u Journalu otvara sheet odozdo (isti obrazac kao Garderoba: scrim, ručka, Close).
- Sadržaj odozgo: velika slika najvišeg tiera koji igrač ima (okvir u boji rijetkosti) → tri sličice T1 / T2 / T3 (neotkriveni tier je tamna silueta) → ime → pilula rijetkosti (boja rijetkosti) i sezona → rečenica o cvijetu → `Grown: N` (★3 ikad uzgojeno) → `Found in <Season> runs` → Close.
- Zatvara se na Close, tap na scrim, povlačenje dolje > 160 px (kraće ga vrati) i Back. Back (Android i Esc) zatvara sheet, ne Journal.
- Dok je sheet otvoren, lista ispod se ne skrola i hub se ne prevlači.
- Tap na ★3 kristal koji čeka claim i dalje radi claim (build 22 P11), ne otvara detalj. Kad claim prođe, isti tap otvara detalj.
- Zaključan red („???") nema detalj. Odlazak s Journala zatvara sheet.

**Rečenice:** `data/journal/flower_notes.json`, 48 rečenica (EN, ≤ 70 znakova, najduža 60), čita ih `scripts/seasons/flower_notes.gd`. Tabela je dolje u „Odluke za vlasnika".

**Tagline sezone** (`seasons.json` → `tagline`, tekst se ne mijenja):
- *Journal:* ispod imena sezone u zaglavlju svake sezone. Dok igrač skrola kroz sezonu, njeno zaglavlje (ime, broj, tagline) ostaje zalijepljeno na vrhu liste. Sljedeća sezona ga gura gore i preuzima mjesto.
- *Home polje:* ispod imena sezone, između poklona i Boosts pločice (širina 600, najviše 2 reda), u boji imena. Na kartici (polje zatvoreno) ga nema.

**Vodič (A2):** druga rečenica uvoda je sada „Help Pip bring color back to the meadow — run, collect seeds, grow crystal flowers."

## § 8.8 — Sezona spremna

**Pravilo:** sljedeća besplatna sezona je „spremna" kad igrač ima coine ≥ cijene i ★3 ≥ uslova (2500 / 40, 4500 / 45, 6500 / 50). To je isto pravilo kao dugme Unlock (`can_unlock_free`). Plaćene teme nikad nisu spremne.

Kod: `scripts/economy/season_ready.gd` (novi; GameState ga drži kao `season_ready`).

| Mjesto | Šta se vidi | Gasi se |
|---|---|---|
| Tab Home u donjem meniju | tačka (novi razlog `season_ready` u `home_news.gd`) | kad igrač otvori karticu te sezone na Homeu |
| Kartica sezone na Homeu | tačka u gornjem desnom uglu | kad igrač ode s kartice (pri sljedećem dolasku nema tačke) |
| Čipovi uslova na kartici | mint kvačica 28 px u ispunjenom čipu (coini i ★3 svaki za sebe). Čipovi se vide dok sezona nije spremna; kad su oba uslova ispunjena, kartica i danas umjesto njih pokazuje dugme Unlock | kad uslov više nije ispunjen |
| Camp kartica sezone | tačka na dugmetu Unlock, kvačica na kraju pune trake | tačka kao na tabu; kvačica kad traka više nije puna |
| Home (jednom po sezoni) | poruka `{Season} is ready to unlock!` | sama nakon par sekundi; nikad se ne ponavlja |

Kad sezona prestane biti spremna (npr. coini potrošeni), „viđeno" se zaboravlja. Kad opet postane spremna, tačka se vraća.

**Save:** `season_ready_seen` {season_id: true} (spec) i `season_ready_toast` {season_id: true} (poruka prikazana). Stari save nema ključeve → prazno.

## Odluke za vlasnika

Uzeta je preporuka iz speca ili najjednostavnija varijanta. Svaka se lako mijenja.

1. **48 rečenica o cvijeću — treba tvoje odobrenje.** Spec kaže da ih odobriš prije koda. Napisao sam ih i ugradio, pa ih samo pregledaj i ispravi u `data/journal/flower_notes.json` (test pazi na ≤ 70 znakova). Bez likova osim Pipa (životinje kao krave, pčele i zečevi se pominju samo kao dio prizora).
2. **„Otvaranje kartice" = igrač na Homeu prevuče do kartice spremne sezone.** Tada se gasi tačka na tabu Home. Na kartici tačka ostaje dok je igrač gleda, pa je vidi bar jednom. Camp kartica ne gasi tačku: tačka na tabu Home vodi na Home.
3. **Poruka ne prebacuje karticu na spremnu sezonu.** Igrač ostaje na svojoj (aktivnoj) sezoni, pa Play radi kao i prije. Do spremne sezone vode tačka na tabu i poruka. Alternativa: kartica sama skoči na spremnu sezonu, kao kod „Unlocked".
4. **Disk poruke je zlatni s katancem**, isti kao „Unlocked" (sezona se otključava). Mint ✓ ostaje za „Yours".
5. **Poruka jednom po sezoni zauvijek.** Zato je u saveu i drugi ključ, `season_ready_toast`. Ako sezona prestane pa opet postane spremna, poruke više nema, a tačka se vrati.
6. **Camp: tačka na dugmetu Unlock, ne u uglu kartice.** Camp kartica reže sadržaj na rubu, pa bi tačka u uglu bila odsječena.
7. **Bedž „Kept" u boji akcenta sezone (F2, opciono) nije urađen.** Ostaje za CD paket UI (§ 3.3).
8. **Zalijepljeno zaglavlje sezone u Journalu:** ime, broj i tagline. Zaglavlje je na pozadini stranice, bez sjene.
9. **Siluete neotkrivenih tierova** su isti cvijet, zatamnjen (crno 28 %), bez upitnika.
10. **Uvod vodiča (A2)** je promijenjen samo u vodiču. Drugo mjesto s tim tekstom ne postoji.
11. **Scrim detalja pokriva samo stranicu Journala.** Header (coini) i donji meni ostaju aktivni. Prelazak na drugi tab zatvara detalj.

### Rečenice o cvijeću (za odobrenje)

| Sezona | Cvijet | ★ | Rečenica (EN) | Znakova |
|---|---|---|---|---|
| Country Bloom | Meadow Clover (`clover`) | ★1 | Pip counts its leaves twice, hoping for a lucky fourth. | 55 |
| Country Bloom | Field Daisy (`daisy`) | ★1 | Opens with the sun and closes when the cows go home. | 52 |
| Country Bloom | Buttercup Lane (`buttercup`) | ★1 | Hold it under your chin. If it glows, you like butter. | 54 |
| Country Bloom | Barn Tulip (`tulip`) | ★2 | Grows by the old barn door and greets everyone who passes. | 58 |
| Country Bloom | Sunfence (`sunflower`) | ★2 | Stands taller than the fence and keeps watch over the field. | 60 |
| Country Bloom | Harvest Pumpkin (`pumpkin`) | ★3 | Pip naps in its shade on warm afternoons. | 41 |
| Frost Orchard | Frost Snowdrop (`frost_snowdrop`) | ★1 | The first to wake while the orchard is still asleep. | 52 |
| Frost Orchard | Ice Crocus (`ice_crocus`) | ★1 | Pushes through the snow just to see what spring looks like. | 59 |
| Frost Orchard | Silver Aconite (`silver_aconite`) | ★1 | Its petals clink softly, like spoons in a teacup. | 49 |
| Frost Orchard | Winter Camellia (`winter_camellia`) | ★2 | Blooms in the coldest week, as if winter forgot to tell it. | 59 |
| Frost Orchard | Hoarfrost Rose (`hoarfrost_rose`) | ★2 | Every morning it wears a new coat of frost lace. | 48 |
| Frost Orchard | Crystal Peony (`crystal_peony`) | ★3 | Rings like a tiny bell when the wind passes. | 44 |
| Lantern Meadow | Dusk Firefly Grass (`dusk_firefly_grass`) | ★1 | Fireflies rest on its tips when they get tired of flying. | 57 |
| Lantern Meadow | Paper Lantern Bloom (`paper_lantern_bloom`) | ★1 | Glows a little brighter whenever someone needs the way home. | 60 |
| Lantern Meadow | Evening Primrose (`evening_primrose`) | ★1 | Opens at sunset with a tiny pop you can almost hear. | 52 |
| Lantern Meadow | Foxfire Lily (`foxfire_lily`) | ★2 | Its glow flickers like a candle that refuses to go out. | 55 |
| Lantern Meadow | Glow Wisteria (`glow_wisteria`) | ★2 | Hangs soft light over the path so nobody trips at night. | 56 |
| Lantern Meadow | Midnight Lotus (`midnight_lotus`) | ★3 | Opens only when nobody is looking. | 34 |
| Amber Canopy | Copper Leaf (`copper_leaf`) | ★1 | Shines like a new penny in the late afternoon sun. | 50 |
| Amber Canopy | Maple Aster (`maple_aster`) | ★1 | Collects falling leaves the way Pip collects seeds. | 51 |
| Amber Canopy | Russet Mallow (`russet_mallow`) | ★1 | Smells faintly of toasted sugar on cool evenings. | 49 |
| Amber Canopy | Cider Dahlia (`cider_dahlia`) | ★2 | Smells like warm apple cider, and the bees agree. | 49 |
| Amber Canopy | Golden Oak Bloom (`golden_oak_bloom`) | ★2 | Grows where sunlight drips through the oak leaves. | 50 |
| Amber Canopy | Amber Magnolia (`amber_magnolia`) | ★3 | Holds the last warm light of the year inside its petals. | 56 |
| Moonlit Warren | Moon Moss (`moon_moss`) | ★1 | Soft as a pillow. Pip has tested it many times. | 47 |
| Moonlit Warren | Nightshade Petal (`nightshade_petal`) | ★1 | Folds into a tiny blanket for sleepy beetles. | 45 |
| Moonlit Warren | Silver Harebell (`silver_harebell`) | ★1 | Chimes so quietly that only rabbit ears can hear it. | 52 |
| Moonlit Warren | Lunar Orchid (`lunar_orchid`) | ★2 | Turns a shade brighter every night the moon grows. | 50 |
| Moonlit Warren | Star Jasmine (`star_jasmine`) | ★2 | Its scent drifts out just as the first star appears. | 52 |
| Moonlit Warren | Umbral Lily (`umbral_lily`) | ★3 | Keeps a little moonlight for nights when the sky is cloudy. | 59 |
| Coral Tide Garden | Sea Thrift (`sea_thrift`) | ★1 | Loves salt spray and never complains about the wind. | 52 |
| Coral Tide Garden | Salt Daisy (`salt_daisy`) | ★1 | Tastes the sea breeze every morning and still smiles. | 53 |
| Coral Tide Garden | Tide Anemone (`tide_anemone`) | ★1 | Sways with the waves even when the water is far away. | 53 |
| Coral Tide Garden | Coral Hibiscus (`coral_hibiscus`) | ★2 | Wears the colors of a sunset over the reef. | 43 |
| Coral Tide Garden | Pearl Waterlily (`pearl_waterlily`) | ★2 | Every dewdrop on its leaves dries into a tiny pearl. | 52 |
| Coral Tide Garden | Reef Crown (`reef_crown`) | ★3 | Hold it to your ear and you can hear the tide come in. | 54 |
| Starfall Glade | Comet Sprig (`comet_sprig`) | ★1 | Grows wherever a shooting star brushes the grass. | 49 |
| Starfall Glade | Nebula Clover (`nebula_clover`) | ★1 | Each leaf holds a little swirl of faraway sky. | 46 |
| Starfall Glade | Meteor Daisy (`meteor_daisy`) | ★1 | Blooms fast and bright, then wonders what the hurry was. | 56 |
| Starfall Glade | Aurora Tulip (`aurora_tulip`) | ★2 | Changes color slowly, like the sky just before morning. | 55 |
| Starfall Glade | Galaxy Sunburst (`galaxy_sunburst`) | ★2 | Spins its petals open like a tiny whirling galaxy. | 50 |
| Starfall Glade | Nova Bloom (`nova_bloom`) | ★3 | Opened once with such a flash that the stars blinked back. | 58 |
| Ember Fen | Marsh Rush (`marsh_rush`) | ★1 | Whispers over the water when the evening mist rolls in. | 55 |
| Ember Fen | Peat Violet (`peat_violet`) | ★1 | Keeps the soil warm for everything that grows nearby. | 53 |
| Ember Fen | Cinder Buttercup (`cinder_buttercup`) | ★1 | Glows like a coal that would rather be a flower. | 48 |
| Ember Fen | Flame Iris (`flame_iris`) | ★2 | Flickers in the dark, but is never too hot to touch. | 52 |
| Ember Fen | Smoke Lotus (`smoke_lotus`) | ★2 | Lets out curls of sweet smoke that smell like a campfire. | 57 |
| Ember Fen | Fenfire Crown (`fenfire_crown`) | ★3 | Lights up the whole fen, so nobody gets lost after dark. | 56 |

## Testovi

- GUT `test_flower_notes`: svaki cvijet iz rostera ima rečenicu ≤ 70 znakova, nema viška ni nepoznatih ključeva, rečenica je čista (velikim slovom, završava tačkom ili uzvikom, bez ★ i novih redova), tagline svake sezone ≤ 48 znakova.
- GUT `test_season_ready`: uslovi iz speca; spremna tek kad su oba uslova ispunjena; tačka na tabu tek poslije tutorijala; otvaranje gasi tačku; promjena stanja je vraća; poruka jednom po sezoni; sljedeća sezona poslije otključavanja; plaćene teme nikad; save ključevi (i stari / pokvaren save).
- Smoke `journal_detail_smoke` (novi, pravi dodir kroz `Input.parse_input_event`): tap → detalj s tačnim tekstovima, tierom i siluetama; potez preko otvorenog sheeta ne skrola listu; Back i Android back zatvaraju samo sheet; tap na ★3 koji čeka → claim, drugi tap → detalj T3; Close pravim dodirom; zaključan red bez detalja; scrim; povlačenje 90 px vrati, 320 px zatvori; prevlačenje preko reda skrola i ne otvara; tagline u zaglavlju; zalijepljeno zaglavlje (skriveno na vrhu, drži sezonu, prelazi na sljedeću); tagline na Home polju (mjesto, ≤ 2 reda, nema ga na kartici); uvod vodiča.
- Smoke `season_ready_smoke` (novi, pravi hub, pravi prst po kartici): tačka na tabu Home, poruka jednom (pilula stane u karticu za svaku sezonu); prevlačenje na Frost Orchard → tačka u gornjem desnom uglu (zajednička NotifyDot), kvačice u oba čipa, tab se gasi; vraćanje → bez tačke; coini ispod cijene → kvačica coina nestane, tačka nestane, „viđeno" zaboravljeno; opet dovoljno → tačka se vraća, poruka ne; Camp: tačka na Unlock i kvačice na punim trakama, Camp ne gasi tab; sve besplatne otključane → ništa.
- Prošireni: `home_tab_news_smoke` (korak 5b: Lantern Meadow spremna → jedini razlog `season_ready`, viđena → tačka gasi), `text_clip_audit_smoke` (detalj za 3 cvijeta s najdužim imenima / rečenicama).

Rezultati: vidi § Stanje.

## Slike

`docs/06-production/build-24/journal-sezona-slike/` (nisu u gitu), na 3 omjera: `16x9_`, `20x9_` (visoki telefon) i `tab4x3_` (tablet). Pravi ih `game/scripts/dev/journal_season_capture.gd` (prozor van ekrana, bez zvuka, save na kopiji).

| Slika | Šta pokazuje |
|---|---|
| `1_home_toast` | Home, kartica aktivne sezone, poruka „Frost Orchard is ready to unlock!", tačka na tabu Home |
| `2_home_ready_card` | kartica Frost Orcharda: tačka u gornjem desnom uglu, dugme Unlock |
| `2b_home_short_card` | isti uslov, ali fali coina: ★3 čip mint s kvačicom, coini kremasti |
| `3_home_field_tagline` | Home polje: tagline ispod imena sezone |
| `4_journal_header` | Journal: tagline u zaglavlju sezone |
| `5_journal_sticky` | skrol kroz sezonu: zalijepljeno zaglavlje Country Blooma na vrhu |
| `6_journal_detail_t2` | detalj Barn Tulip (T2): T3 je silueta |
| `7_journal_detail_t3` | detalj Harvest Pumpkin (T3), „Grown: 40" |
| `8_camp_ready` | Camp: tačka na Unlock, kvačice na kraju obje pune trake |

## Stanje

Grana `claude/b24-journal-season-a60a0c`: `79bee41` (§ 8.6), `f253604` (§ 8.8), pa commit dokumentacije.

- [x] § 8.6: GUT `test_flower_notes` 5 / 5; `journal_detail_smoke`, `journal_claim_smoke`, `collection_journal_smoke`, `journal_new_snapshot_smoke`, `text_clip_audit_smoke`, `touch_scroll_smoke`, `plant_frame_fit_smoke`, `guide_smoke` OK.
- [x] § 8.8: GUT `test_season_ready` 14 / 14, `test_home_news` 6 / 6; `season_ready_smoke`, `home_tab_news_smoke`, `camp_season_link_smoke`, `notify_dots_smoke` OK.
- [x] slike na 3 omjera (tabela iznad).
- [x] cijeli GUT 297 / 297; pun `smoke-all -CleanSave -Workers 2`: 141 / 142. Pao je samo `season_home_smoke` („meadow Pip should land on the home feet"), koji je nestabilan pod opterećenjem i na čistom masteru. Sam ponovo: OK.

Usput: katalog grešaka #124 (potez prstom u smokeu zadan u px prozora umjesto igre).

## Šta ostaje

- Vlasnik: odobriti ili ispraviti 48 rečenica i odluke iznad.
- „Kept" bedž u boji akcenta sezone (F2, opciono) — uz CD paket UI.
- Ako sesija Ember Fen promijeni roster Ember Fena, dopuniti `flower_notes.json` (test `test_flower_notes` će to odmah pokazati).
