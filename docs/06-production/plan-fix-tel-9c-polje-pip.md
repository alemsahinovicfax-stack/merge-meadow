---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, home, polje, ekonomija, bug, pip, perspektiva]
povezano:
  - plan-fix-tel-9
  - plan-fix-tel-8b-polje-berba
  - plan-fix-tel-7c-cvijece-polje
  - ekonomija-brojevi
ai_sažetak: "FIX-TEL-9c: „cvijeće ne pušta ništa" = dnevni stropovi berbe (60 coina / 6 sjemena — poslije ~4 runa u danu svaka berba daje 0, oblačić samo jednom); novo: bez stropova, coini uvijek kad cvijet izraste, sjeme 60 % najviše jednom dnevno po mjestu; Pip hoda do tapnutog cvijeta po x i y kroz prolaze između redova, manji prema nazad (skala iz veličina cvijeća po dubini) i iza / ispred cvijeća po dubini."
---

# FIX-TEL-9c — Home polje: bug berbe, bez stropova, Pip hoda do cvijeta (perspektiva)

> Roditelj: [[plan-fix-tel-9|FIX-TEL-9]] · prethodni: [[plan-fix-tel-8b-polje-berba|8b]], [[plan-fix-tel-7c-cvijece-polje|7c]] · 2026-12-10
> Zahtjev vlasnika je eksplicitan → scope odluka (red u `scope-i-granice.md` piše glavni agent). Pillar 2: berba je besplatna, bez reklama i kupovine — OK.

## 1. Bug: „cvijeće sada ne pušta ništa"

**Uzrok (reprodukovan):** dnevni stropovi iz 7c / 8b — `FieldHarvestDomain.DAILY_COIN_CAP = 60` i `DAILY_SEED_CAP = 6`.

- Puno polje (13 mjesta) = 6·2 + 4·3 + 3·5 = **39 coina** po berbi svega; ubrano mjesto je opet spremno poslije **2 runa** (ili 4 h). Igrač koji igra run za runom i bere svaki put udari strop coina već u **drugom** krugu, a strop sjemena (6) u **prvom** (60 % × 13 berbi ≈ 8).
- Poslije toga `field_pick` vraća `coins = 0` i ne baca sjeme → `SeasonField._tap_flower` ne zove `show_harvest_from` (nema rasipanja, nema „+") — cvijet se samo nakloni i posivi. Oblačić „Field coins full today" se pokaže **jednom dnevno** (`take_cap_note`), par sekundi; svaki sljedeći tap tog dana je potpuno nijem.
- Reprodukcija (privremeni `dev/field_drop_repro.gd`, stari kod, polje Country Bloom puno, bere se sve, pa 2 runa, 6 krugova = ~10 runova u danu):

| Krug (runova prije) | Berbi | Coina | Sjemena | Berbi bez ičega |
|---|---|---|---|---|
| 1 (0) | 13 | 39 | 6 | 0 |
| 2 (2) | 13 | 21 | 0 | 5 |
| 3–6 (4–10) | 13 svaki | 0 | 0 | **13 svaki** |
| **Dan** | 78 | 60 | 6 | **57 (73 %)** |

- Provjereno i isključeno: dan / vremenska zona (`_today_key` = lokalni datum, `field_now` = unix — ispravno), stanje rasta (`stage` izveden iz runova i sata, `prune` briše samo spremna mjesta), puna korpa (`seed_bag_domain.add` je bez limita od 2026-10-16 → `bag_full` se nikad ne desi), signali / hub (`show_harvest_from` → `ScatterBurst` uvijek javi zadnji komad, `_harvest_air` se ne može zaglaviti — `clear()` hub nikad ne zove), neslaganje cvijet ↔ domen (oba čitaju isti `field_spot_stage`).
- Pravi save s laptopa (`%APPDATA%\Godot\app_userdata\Merge Meadow\player_save.json`, samo čitano) je verzija 12 bez ključa `field_harvest` — prijava je s telefona, pa je reprodukcija na sintetičkom danu (iste brojke kao igra).

## 2. Nova pravila berbe

Riječi vlasnika: „ne želim limite; svaki cvijet 60 % da pusti sjeme, ali samo jednom dnevno; coine uvijek kad je ispunio runove ili vrijeme."

| | Prije (8b) | Sada (9c) |
|---|---|---|
| Coini | 2 / 3 / 5 po rijetkosti, **strop 60 / dan** | 2 / 3 / 5, **bez stropa** — svaki put kad je cvijet izrastao |
| Rast | 1 korak = 1 run ili 2 h; spreman poslije 2 koraka | isto |
| Sjeme | 60 % po berbi, **strop 6 / dan** (ukupno) | 60 % po berbi, **svako mjesto najviše 1 sjeme dnevno** (po sezoni i mjestu) |
| Oblačići | „Field coins full today" (1× dnevno), „Basket full" (1× dnevno) | samo „Basket full" (korpa je bez limita, ostaje kao zaštita) |

- **Tumačenje „jednom dnevno":** svaka berba baca 60 %; kad mjesto danas pusti sjeme, više ne baca do sutra (lokalni datum). Mjesto koje nije palo i dalje baca na sljedećoj berbi istog dana. (Alternativa „samo prva berba dana baca" daje manje sjemena — vidi § 6, otvoreno pitanje.)
- **Domen** (`economy/field_harvest.gd`): brišu se `DAILY_COIN_CAP`, `DAILY_SEED_CAP`, `coins_day / coins_today / cap_note_day / seeds_day / seeds_today`, `coins_left_today`, `take_cap_note`, `seeds_left_today`, `note_seeds`. Novo: `seed_days = {season: {spot: "YYYY-MM-DD"}}`, `can_drop_seed(season, spot, today)`, `roll_seed(season, spot, today)`, `note_seed(season, spot, today)`; `pick(season, spot, rarity, now)` vraća coine ili −1. `seed_roll` (injektabilno bacanje) ostaje.
- **Save:** ključ `field_harvest` dobija `seed_days`; stari ključevi (`day`, `coins`, `cap_note`, `seeds_day`, `seeds`) se pri učitavanju ignorišu (ništa se ne gubi — to su bili samo brojači stropa). Stari zapisi `seed_days` od prethodnih dana se brišu (`prune`), save ostaje mali.
- **GameState:** `field_pick` vraća isto `{coins, seed_type, seeds, bag_full}`; `field_take_cap_note()` se briše; `field_take_bag_note()` ostaje.
- **Polje:** `S_CAP_NOTE` i grana za strop se brišu iz `SeasonField._tap_flower`.
- **Vodič `home_pick`:** tekst nije spominjao strop; tačnije je „cvjeta ponovo poslije 2 runa" (bilo „poslije runa", a treba 2 koraka).

## 3. Pip hoda do cvijeta — po x i y, s perspektivom

Danas: Pip živi u pojasu ispred svih cvjetova (`PIP_BASE_ZONE`, stopala y 1306–1437 od 1633), cilj „do cvijeta" = x cvijeta stegnut u taj pojas → ide samo lijevo-desno, uvijek iste veličine (190) i uvijek iznad cvijeća (z 20).

### 3.1 Model dubine (iz rasporeda polja, ne iz konstanti)

- Mjesta su u % rect livade: baza = (x %, dno − y %), veličina `side` px (88 / 116 / 136 / 168). Redovi po dubini: zadnji (y 54–55 %, 88 px), drugi (40–42 %, 116), treći + prednji (26–30 %, 136 i rijetki 168).
- Veličina cvijeća po dubini je praktično linearna u y ekrana (perspektiva tla s horizontom blizu vrha): najmanji kvadrati kroz mjesta koja imaju najmanju veličinu svog reda (rijetki „heroj" 168 je veći zbog rijetkosti, ne dubine) → `size(y) = a·y + b`. Na 1080 × 1633: a ≈ 0,116, b ≈ 1,9 (horizont y ≈ −16).
- **Skala Pipa** = `size(stopala_y) / size(vrh pojasa)`, stegnuta [0,45, 1]. U svom pojasu Pip ostaje 1,0 (190 px, kao do sada — ništa se ne mijenja za šetnju, prelaz kartica ↔ polje ni Ormar); prema nazad se smanjuje u istom omjeru kao cvijeće: zadnji red ≈ 0,57 (≈ 109 px), drugi ≈ 0,75, treći ≈ 0,89.
- Sve se računa iz stvarne veličine polja (visoki / niski telefoni: y mjesta su %, veličine px) — nijedna konstanta 1633 / 1920 za „dno".

### 3.2 Gdje Pip stane

- **Mjesto do cvijeta:** bočno od cvijeta, na dubini cvijeta (stopala = baza + 8 px × skala, malo ispred njega, pa ga crta ispred tog cvijeta), razmak = pola cvijeta + pola Pipovog tijela na toj dubini. Strana bliža Pipu; ako je ta strana van polja ili udara susjedni cvijet istog reda → druga strana; ako su obje zauzete → malo ispred cvijeta.

### 3.3 Put (bez prolaska kroz cvijeće)

- Redovi = grupe mjesta po y (razmak > 5 % visine = novi red). Između redova su **prolazi**.
- Iz reda se izađe u prolaz prema cilju: nazad samo kad je ta kolona slobodna (nijedan cvijet reda), inače korak naprijed; u red se ulazi iz prolaza na strani odakle Pip dolazi (isto pravilo), uspravno do mjesta. Isti red → korak naprijed, prolazom, pa unutra.
- Svaki red između se prelazi kroz **slobodan razmak** (intervali cvijeća tog reda prošireni za pola Pipa na toj dubini; bira se tačka razmaka najbliža pravoj liniji).
- Iz pojasa (gdje je Pip kod kuće) put prvo ide uspravno do prolaza ispred prednjeg reda — pojas je sužen da Pip ne uđe pod pločicu Looks, pa ni ulazak u polje ne ide preko nje.
- Uglovi se zaobljuju (kvadratni Bézier, ~28 px) → nema trzaja smjera.

### 3.4 Brzina, crtanje, ponašanje

- Hod po putu konstantnom „svjetskom" brzinom: na ekranu brzina × skala (nazad sporije, kao da je dalje). Tap na cvijet: 280 px/s (svijet), trajanje 0,35–2,8 s; nasumično njuškanje 150 px/s (≤ 4,5 s); šetnja po pojasu kao do sada (95 px/s). Kretanje / kočenje u prvih i zadnjih 15 % vremena meko (brzina raste po 1 − cos, bez trzaja — kao stari SINE in-out), između stalna brzina.
- **Dubina crtanja:** cvijeće i zemlja se dodaju sortirani nazad → naprijed (po bazi); Pip među cvijećem ima z 0 i stoji u stablu tačno ispred prvog mjesta koje je bliže od njegovih stopala (cvijeće ispred njega ga prekriva, iza njega ne). Kad je ispred svih (pojas) → z 20 kao do sada (iznad ambijenta). `move_child` samo kad se rang promijeni.
- Novi tap usred hoda preusmjeri Pipa s trenutne tačke. Poslije njuškanja FSM bira dalje (šetnja nazad u pojas / njuškanje drugog cvijeta / spavanje na mjestu).
- **Reduce motion:** nema šetnje u mirovanju (kao 6b). Tap na cvijet je odgovor na radnju igrača → Pip i dalje ode do cvijeta (hop je „damp" u animations.json), bez naklona i čestica cvijeta, pa **stoji** kod cvijeta (ne vraća se sam). Vidi § 6.
- **Prelazi:** polje → kartica i polje → Level Path kreću od Pipovih stopala; sada i od njegove veličine (`SeasonField.pip_scale()`), da Pip u zadnjem redu ne „iskoči" na 190 px.

## 4. Fajlovi

`economy/field_harvest.gd`, `autoload/game_state.gd` (samo `field_*`), `ui/season_field.gd`, `ui/season_field_pip.gd`, `ui/season_stage.gd` (samo dvije linije početne veličine Pipa u prelazima), `ui/guide/guide_hub.gd` (tekst `home_pick`), `dev/economy_sim.gd` (model berbe), testovi `dev/field_harvest_smoke.gd`, novi `dev/field_pip_walk_smoke.gd`, `dev/field_grey_smoke.gd` (mora ostati zelen).

## 5. Test plan

- `field_harvest_smoke`: domen bez stropova (30 berbi u danu → sve daju coine), svako mjesto najviše 1 sjeme dnevno (bacanje injektovano), sutra opet, migracija starog savea (7c i 8b ključevi), save → load `seed_days`, prune starih dana; polje: tap daje coine i poslije 20+ berbi u danu (regresija buga), bez oblačića stropa.
- `field_grey_smoke` (katalog #83) — zelen bez izmjena logike.
- Novi `field_pip_walk_smoke` (ispisuje `field_pip_walk_smoke OK`): tap na cvijet zadnjeg reda → Pip ide (put kroz razmake, nijedna tačka puta ne siječe cvijet istog reda), cilj y i skala idu prema cvijetu, skala u zadnjem redu < prednji red < 1 i odgovara omjeru veličina cvijeća; z / redoslijed: cvijet ispred Pipa se crta preko njega, cvijet iza ispod; pojas = skala 1 i z 20; visoki ekran (polje 1080 × 2000) — isti omjeri; Reduce motion — tap i dalje dovede Pipa, bez povratka.
- Ostali: `season_meadow_smoke`, `season_home_smoke`, `home_field_overlay_smoke`, `wardrobe_smoke`, `reduce_motion_smoke`, `guide_smoke`, `level_path_smoke`.
- Slike: `docs/06-production/fix-tel-9-slike/9c_*.png` (Pip u zadnjem redu vs prednji).

## 6. Rezultati

### 6.1 Urađeno

- **Domen / save / GameState / polje / vodič** tačno kako piše u § 2. Stari 7c / 8b save se učita bez greške (ključevi stropa se ignorišu i ne pišu se nazad), berba odmah plaća i baca sjeme.
- **Pip:** sve iz § 3. Na 1080 × 1633: redovi 3, skala zadnji 0,576 · drugi 0,746 · treći 0,899; omjer Pip / cvijet je isti u zadnjem redu i na vrhu pojasa (1,24) — „u pravim proporcijama". Na visokom polju (1080 × 2000 i prozor 1080 × 2113) iste skale. Prelaz polje → kartica iz zadnjeg reda kreće od 109 px (ne skače na 190).
- Privremeni `dev/field_drop_repro.gd` obrisan.

### 6.2 Ekonomija — simulacija prije / poslije

`economy_sim.gd` (20 putovanja, deterministički): **prije** = kod sa stropovima (uklj. `LOADOUT_SPAWN_BONUS 0.10` glavnog agenta), **poslije** = 9c (igrač ubere 50 % mogućeg: po runu ½ izraslih mjesta / 2 runa + ½ preko noći; sjeme po mjestu dnevno 1 − 0,4^berbi). Provjera izolacije: `MM_SIM_FIELD_RULES=caps` na novom kodu daje **identične** brojke kao „prije" → razlika je samo pravilo berbe.

Tok po putovanju (berba coin / sjeme berbe / coini iz runova):

| Profil | prije | poslije |
|---|---|---|
| casual (rush · boost · looks) | 4,8–5,1 k / 640–677 / 41–53 k | **26,3–26,5 k** / 1 461–1 685 / 49–59 k |
| average | 1,1–2,6 k / 145–345 | 4,9–7,6 k / 405–623 |
| skilled | 0,8–1,0 k / 103–133 | 2,2–2,9 k / 215–320 |

Najveći pomaci (B, dan = 25 min, medijan dana):

| Profil · politika | Milestone | prije | poslije | Δ |
|---|---|---|---|---|
| casual · rush | Lantern otključan | 12,0 | 8,0 | −33 % |
| casual · rush | Amber otključan | 26,2 | 17,0 | −35 % |
| casual · rush | svi izgledi za coine | 48,8 | 30,2 | −38 % |
| casual · rush | sve nadogradnje max | 66,3 | 49,3 | −26 % |
| casual · boost | Amber otključan | 36,6 | 28,7 | −22 % |
| casual · looks | svi izgledi za coine | 19,0 | 14,0 | −26 % |
| average · rush | Amber otključan | 13,3 | 11,7 | −12 % |
| average · rush | Amber L20 pređen | 18,5 | 15,4 | −17 % |
| average · boost | sve nadogradnje max | 23,1 | 21,8 | −6 % |
| skilled · boost | Amber otključan | 13,7 | 13,1 | −4 % |

C (kraj besplatnog sadržaja, boost): average 57,2 / 38,6 / 24,4 / 15,4 → **55,1 / 38,0 / 23,2 / 14,9** dana (10 / 15 / 25 / 40 min dnevno, −1…−5 %); skilled 42,1 / 29,7 / 18,2 / 11,8 → 41,5 / 29,0 / 17,9 / 11,4. Casual i dalje stoji na zidu L15–20 (C2 nepromijenjen — zid su leveli, ne coini).

Čitanje: kraj sadržaja određuju leveli, pa se ukupno trajanje skoro ne mijenja; ubrzava se sve što se kupuje coinima (sezone kod „rush", izgledi, nadogradnje), najviše kod casuala — kratki runovi = više koraka rasta = više berbi (berba postaje ~⅓ njegovih coina iz runova).

**Gornja granica** — igrač bere baš svaki put (`MM_SIM_FIELD_SHARE=1.0`): berba casual 53,0 k coina po putovanju (≈ run coini 56,6 k), average 9,1–12,3 k, skilled 4,3 k. casual · rush: Lantern 6,1 d, Amber 12,9 d (prije 26,2), izgledi 23,0 d (prije 48,8); average · boost: Amber 16,4, nadogradnje max 20,5; C average 51,3 / 36,6 / 22,4 / 14,0 dana, skilled 40,0 / 27,9 / 17,3 / 10,8. (casual · rush „nadogradnje max" 57,0 d je sporije nego na 50 % jer rush brže otvara sezone pa kasnije kupuje nadogradnje — efekat politike, ne berbe.)

Izvještaji simulacije (scratch, nisu u repou): `sim_before.md`, `sim_after.md`, `sim_caps.md`, `sim_share1.md`.

### 6.3 Testovi (izolovani APPDATA, headless)

| Test | Rezultat |
|---|---|
| `field_harvest_smoke` | OK — domen: 30 berbi u danu sve plaćaju (5 coina), mjesto najviše 1 sjeme dnevno (po sezoni, sutra opet, mjesto koje nije palo baca dalje), 13 mjesta × 3 kruga = 13 sjemena, „Basket full" 1× dnevno, `seed_days` save → load, prune starih dana, migracija 7c i 8b savea, pokvaren zapis → prazno; **polje pravim tapom: 3 kruga punog polja = 33 berbe, 99 coina, svako mjesto 1 sjeme**, brojač coina stigne, nema oblačića stropa |
| `field_grey_smoke` | OK |
| `field_pip_walk_smoke` (novi) | OK — model (3 reda, skale, omjer, fit kroz 88 / 116 / 136 px < 6 %), pravi tap na zadnji red: put ne siječe cvijet iste dubine, y i skala idu samo prema cvijetu, skala prati dubinu svaki frejm, stane pored cvijeta; redoslijed crtanja (iza ispod, ispred preko, z 0 / 20); prednji red veći od zadnjeg; srednji red; nazad u pojas = 1 i z 20; zatvaranje polja iz zadnjeg reda; visok telefon bez chromea; Reduce motion |
| `season_meadow`, `home_field_overlay`, `wardrobe`, `reduce_motion`, `level_path`, `fixes_1016`, `scatter_burst`, `home_layout`, `home_back_button`, `rarity_colors_home`, `phone_playtest` | OK |
| `season_home_smoke` | OK (4 / 4 samostalno). Jednom pao pod teškim paralelnim opterećenjem (3 Godota + 2 simulacije): provjera mjeri Pipa 3 frejma poslije otvaranja polja dok on već kreće u šetnju (TOL 1,5 px). Prva verzija hoda (linearno ubrzanje) je pomjerala Pipa brže od starog SINE → kretanje sada meko (1 − cos), na startu sporije od starog. |
| `guide_smoke` | OK — dopunjen: poslije `home_field` očekuje `home_pick` (lekcija iz 7c; test je od 12-08 i padao je od 7c — 9b ga je prijavio) |

### 6.4 Slike

`fix-tel-9-slike/9c_pip_band.png` (kod kuće, 190 px), `9c_pip_walk.png` (u hodu, iza suncokreta), `9c_pip_back.png` (zadnji red, ~109 px), `9c_pip_front.png` (treći red, ~172 px) — prozor 1080 × 2113 (visok telefon); `9c_pip_back_short.png`, `9c_pip_front_short.png` — 16:9 (1080 × 1633).

## 7. Otvoreno (odluka vlasnika)

1. **Ekonomija:** berba bez stropa ubrzava sve što se kupuje coinima — casual „rush" do −35 % dana (Amber, izgledi; do −53 % ako bere baš svaki put), average −5…−17 %, skilled −4 %; kraj sadržaja −1…−5 % (do −10 % na 100 %). Ako je previše: (a) coini 1 / 2 / 3 umjesto 2 / 3 / 5 (≈ −45 % berbe), (b) spreman poslije 3 runa umjesto 2 (−33 % berbi), (c) ostaviti — zid su leveli.
2. **Sjeme „jednom dnevno":** urađeno = svaka berba baca 60 %, mjesto koje je danas palo ne baca do sutra (očekivano ~0,84 sjemena po mjestu dnevno za 2 berbe). Alternativa „samo prva berba dana baca" = tačno 60 % po mjestu dnevno.
3. **Reduce motion:** tap i dalje pošalje Pipa do cvijeta (radnja igrača, hop prigušen), bez naklona / čestica, i Pip ostane tamo. Alternativa: s Reduce motion Pip uopšte ne hoda.
4. **Pip ostaje u polju** poslije njuškanja dok FSM ne izabere šetnju (šetnja ga vrati u pojas) ili spavanje (spava pored cvijeta). Ako vlasnik želi da se uvijek vrati kući — mala izmjena.
