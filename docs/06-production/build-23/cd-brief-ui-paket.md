---
type: dizajn
status: draft
milestone: M8
tags: [dizajn, ui, shop, home, journal, level-path, claude-design, build-24, j2, e3, d9, f2, h5, h7]
povezano:
  - dizajn-sljedeci-talas
  - plan-build-22
  - camp-sell-cd-brief
  - ads-only-cd-brief
ai_sažetak: "Claude Design brief za male UI komade builda 24: red „Free coins“ u Shopu i dugme „×2 coins“ na sanduku Level Patha (J2), oznake sjemenke sedmice na Homeu, u korpi, Journalu i Areni (E3), tačka i mint kvačice kad je sezona spremna (D9 + F2), sheet detalja cvijeta u Journalu sa zalijepljenim zaglavljem i taglinom sezone (H5 + H7). Sve iz postojećih komponenti, bez novog ekrana."
---

# UI paket za build 24 — Claude Design brief

> Dio [[dizajn-sljedeci-talas]] § 8.3, § 8.4, § 8.6 i § 8.8. Brief mora biti na `master` grani (push) prije slanja CD-u, jer CD čita repo po tačnoj putanji.

## 0. Kako koristiti ovaj fajl

| Ko | Šta čita | Zašto |
|---|---|---|
| **Claude Design** | cijeli fajl + fajlovi iz § 6 | četiri mala komada, šta je fiksno, isporuka |
| **Vlasnik** | § 1, § 3.1 (reklame) i § 8 | odobrenje J2 mjesta, prompt |
| **Agent (build 24)** | § 3, § 7 | mapa „CD sloj → Godot“ |

## 1. Zašto

Četiri stavke iz top 10 builda 24 trebaju mali vizuelni dio. Nijedna ne traži novi ekran; sve idu u postojeće komponente (Shop v2, Level Path popup, Home v3 polje i kartica, Journal, Camp kartica sezone).

| Komad | Stavka | Šta igrač dobija |
|---|---|---|
| A | J2 nova rewarded mjesta | opciono +40 coina za kratki video u Shopu (3 dnevno) i „×2 coins“ na sanduku Level Patha |
| B | E3 sjemenka sedmice | po sezoni jedna rijetka vrsta pada češće ove sedmice; prvi T3 neke od njih donosi 150 coina, jednom sedmično |
| C | D9 + F2 sezona spremna | tačka kad se sljedeća sezona može otključati; kvačica na svakom ispunjenom uslovu |
| D | H5 + H7 detalj cvijeta | tap na cvijet u Journalu otvori detalj s rečenicom o cvijetu; tagline sezone u zaglavlju |

## 2. Pravila koja ostaju FIKSNA

| Pravilo | Vrijednost |
|---|---|
| Pillar 2 | reklama uvijek opciona, na prirodnoj pauzi, s dnevnim limitom; **bez** odbrojavanja, „limited“, popusta, paketa coina; tačka obavijesti **nikad** ne vodi na reklamu |
| Komponente | `UiPalette`, `UiHomeV3` paneli (krem / mint), `UiCoinPrice`, `NotifyDot`, `NeedCoinsBubble`, naljepnice (`Sticker`), postojeća popup dugmad (glavno + sekundarno) |
| Rijetkost | samo boja (+ znak iz `cd-brief-rijetkost-oblik.md` ako se odobri); bez zvjezdica ★ |
| Tekst | EN, kratko; mjere fonta kao u postojećim handoffima (`design_handoff_home_v3`, `design_handoff_shop_v2`, `design_handoff_journal`) |
| Artboard | 1080 × 1920, plus 1080 × 2400 za sve što stoji pri dnu ekrana |
| Dodir | dugme u skrol listi okida na puštanje; minimalna meta dodira 120 × 120 px |

## 3. Šta je novo

### 3.1 Komad A — rewarded mjesta (J2)

**A1 · Red „Free coins“ u Shopu**
- Mjesto: na vrhu taba **Looks**, iznad prve sekcije (prijedlog; CD može predložiti mjesto odmah ispod tende, zajedničko za tabove Seasons, Looks i Boosters).
- Visina ~140 px, širina kao kartice (984). Lijevo ikona videa, sredina `Free coins` (naslov) i `Watch a short video` (podnaslov), desno pilula `+40` s ikonom coina i ispod nje `2 / 3 today`.
- Stanja:
  - *spremno* — red aktivan (krem panel, dugme izgleda kao postojeće „Watch“ na plijenu);
  - *učitava / nema reklame* — `No ad now · Retry` (isti obrazac kao na ekranu plijena, build 21);
  - *iskorišteno danas* — siv red, `Come back tomorrow`, bez odbrojavanja;
  - *nagrada* — coini odlete do coin čipa u headeru (postojeći let), pilula kratko mint.
- Bez tačke obavijesti i bez animacije koja privlači pažnju.

**A2 · „×2 coins“ na sanduku Level Patha**
- Popup sanduka (`level_path_reward_popup.gd`): glavno dugme **Claim** ostaje gdje je i ostaje glavno.
- Ispod njega sekundarno dugme `×2 coins ▶` (ikona videa), manje i mirnije od Claim.
- Poslije reklame: broj coina na sanduku se precrta i zamijeni duplim (isti obrazac kao `×2` na plijenu), cvijeće ostaje isto, pa ide postojeći let u header.
- Reklama ne stigne / prekinuta: sekundarno dugme pokaže `No ad now`, Claim radi kao danas.

### 3.2 Komad B — sjemenka sedmice (E3)

- **Home polje:** mala naljepnica uz dugme korpe (Basket): ikona sjemena (iz atlasa sjemena) + `This week`. Tap → postojeći oblačić s tekstom `Seed of the week: Barn Tulip. It drops more often this week. Merge one to T3 for 150 coins.` Poslije nagrade (u bilo kojoj sezoni): mint kvačica na naljepnici u svim sezonama; oblačić `Weekly bloom done! New seeds next week.`
- **Korpa (izbor sjemena):** pločica te vrste ima mali bedž `Week` u uglu (ne u gornjem lijevom, gdje ide znak rijetkosti).
- **Journal:** red te vrste ima bedž `This week` (isti stil kao bedž u korpi).
- **Arena:** pri prvom T3 sjemenke sedmice u sedmici (bilo koja sezona, jednom sedmično) naljepnica `Weekly bloom! +150` i let coina u header.
- **Run:** pickup te vrste ima statičan zlatni odsjaj (iz atlasa; bez novog efekta po frejmu).
- Nigdje „ends in“, sati ni dani do kraja.

### 3.3 Komad C — sezona spremna (D9 + F2)

- **Kvačica:** mint kvačica ~28 px u ispunjenom čipu uslova na Home kartici sezone (čipovi coina i ★3 već postanu mint, `home_v3_card_content.gd`), i na kraju pune trake uslova na Camp kartici (`season_link_card.gd`).
- **Tačka:** postojeća `NotifyDot` na tabu Home i u gornjem desnom uglu kartice sezone, dok igrač ne otvori karticu.
- **Poruka jednom po sezoni:** postojeći toast `Frost Orchard is ready to unlock!`.
- Plaćene teme (za 10 000 coina) ne dobijaju tačku.

### 3.4 Komad D — detalj cvijeta i tagline (H5 + H7)

- **Zaglavlje sezone u Journalu** (danas `SEASON_HEADER_H` 60) ostaje zalijepljeno na vrhu liste dok se skrola kroz tu sezonu; ispod imena sezone jedan red taglina (npr. iz `seasons.json`), manji i mirniji od imena.
- **Sheet „Flower details“** (tap na sliku cvijeta, ne na kristal koji čeka claim):
  - velika slika najvišeg tiera koji igrač ima (T3 ako ga ima), ispod tri male T1 / T2 / T3 (neotkriveni = silueta, kao danas u Journalu);
  - ime, rijetkost (boja okvira + znak ako se odobri), ime sezone;
  - `Grown: 12` i `Found in Frost Orchard runs`;
  - jedna rečenica o cvijetu (≤ 70 znakova, kurziv nije potreban), npr. `Rings like a tiny bell when the wind passes.`;
  - Close gore desno; swipe dolje zatvara.
- **Home polje:** tagline ispod imena sezone (komponenta `HomeFieldTitle` postoji, nije u sceni) — CD predlaže tačno mjesto da se ne sudari s pločicama korpe i boostova.

## 4. MORA / SMIJE / NE

**MORA:**
- svaki komad iz postojećih komponenti i boja; nijedan postojeći raspored ne mijenja mjere;
- A1 i A2 izgledaju **mirnije** od glavne radnje na ekranu (kartice, Claim);
- svaka nova riječ stane na 1080 × 1920 i 1080 × 2400 bez rezanja;
- detalj cvijeta radi i za cvijet koji igrač još nije uzgojio (silueta, `???` umjesto rečenice).

**SMIJE:** predložiti drugo mjesto za red „Free coins“ (§ 3.1); predložiti ime za „Seed of the week“ (npr. `Bloom of the week`); predložiti mali crtež za tagline (vinjeta).

**NE:** odbrojavanje ili datum isteka; tačka ili puls na reklamnom redu; zvjezdice ★; novi ekran ili novi tab; animacija koja stalno traje (osim postojećih).

## 5. Tehnička ograničenja

Godot 4.7, GL Compatibility, slab Android. Sve se crta kodom ili iz postojećih atlasa (sjeme, cvijeće, ikone); ikone video i kvačice već postoje (`game/assets/ui/chrome/icon_video.svg`, `game/assets/ui/chrome/check_confirm.svg`, `game/assets/ui/chrome/check_ink.svg`); nova ikona samo ako treba, u istom stilu. Bez shadera. Nova animacija ≤ +0,3 ms po frejmu (mjeri se poslije), s Reduce motion varijantom (samo promjena stanja, bez kretanja).

## 6. Fajlovi za čitanje (puna putanja u repou, grana `master`)

- `docs/06-production/build-23/cd-brief-ui-paket.md` — ovaj brief
- `docs/06-production/build-23/dizajn-sljedeci-talas.md` § 8.3, § 8.4, § 8.6, § 8.8 — mini-specovi
- `docs/04-experience/design-drafts/ads-only-cd-brief.md` (pravila coin cijena i „Need N more coins“)
- Shop: `game/scripts/ui/shop_screen.gd`, `game/scripts/ui/shop_cosmetic_card.gd`, `game/scripts/visual/ui_shop_v2.gd`, `design_handoff_shop_v2/design/ShopScreen.dc.html`, `design_handoff_shop_v2/design/Shop Specs.dc.html`, `design_handoff_ads_only/design/ShopTabs.dc.html`, `design_handoff_ads_only/design/ShopCoins.dc.html`
- Level Path: `game/scripts/ui/level_path_reward_popup.gd`, `design_handoff_leveli_endless/design/ChestReady.dc.html`, `design_handoff_leveli_endless/design/Specs.dc.html`
- Plijen (obrazac „×2“ i „No ad now“): `game/scripts/ui/loot_screen.gd`
- Home: `game/scripts/ui/home_v3_card_content.gd`, `game/scripts/ui/home_news.gd`, `game/scripts/ui/notify_dot.gd`, `game/scripts/ui/field_basket_button.gd`, `design_handoff_home_v3/design/HomeScreen.dc.html`, `design_handoff_home_v3/design/FieldScreen.dc.html`, `design_handoff_home_v3/design/Home Specs.dc.html`
- Camp: `game/scripts/camp/season_link_card.gd`, `design_handoff_camp_season_link/design/SeasonLink.dc.html`, `design_handoff_camp_season_link/design/SeasonLink Specs.dc.html`
- Journal: `game/scripts/ui/collection_journal.gd`, `game/scripts/ui/collection_journal_row.gd`, `game/scripts/visual/ui_journal.gd`, `design_handoff_journal/design/JournalScreen.dc.html`, `design_handoff_journal/design/BloomRow.dc.html`, `design_handoff_journal/README.md`
- Ikone: `game/assets/ui/chrome/icon_video.svg`, `game/assets/ui/chrome/check_confirm.svg`, `game/scripts/ui/popup/popup_button.gd`
- Popupi i sheetovi: `design_handoff_popups/design/Popup Specs.dc.html`, `design_handoff_popups/design/PopupsScreen.dc.html`, `design_handoff_popups/design/SeedBasket.dc.html`
- Podaci: `game/data/seasons/seasons.json` (taglinovi)

## 7. Isporuka

Zip `design_handoff_ui_pack_24/`:

- `design/FreeCoins.dc.html` — red u Shopu u 4 stanja; popup sanduka s „×2 coins“ (prije, poslije, „No ad now“).
- `design/WeeklySeed.dc.html` — naljepnica na Homeu (prije i poslije nagrade), oblačić, bedž u korpi i Journalu, naljepnica u Areni.
- `design/SeasonReady.dc.html` — Home kartica s kvačicama i tačkom, tab Home s tačkom, Camp kartica s kvačicom.
- `design/FlowerDetail.dc.html` — Journal sa zalijepljenim zaglavljem i taglinom; sheet detalja (otkriven, djelimično otkriven, neotkriven); tagline na Home polju.
- Svaki ekran u 1080 × 1920 i 1080 × 2400.
- `assets/icons/*.svg` — samo nove ikone, ako postojeće iz `game/assets/ui/chrome/` ne odgovaraju.
- `godot/ui_pack_24_export.json` — mjere, boje, stanja, `strings_en`, `decisions`.
- `README.md` — § Odlučeno, § Šta se ne vraća, ideje van zadatka.

## 8. Prompt za CD (copy-paste)

```
Radimo male UI komade za build 24 igre Merge Meadow (Godot 4.7, mobilni, 1080x1920 baza).
Procitaj brief: docs/06-production/build-23/cd-brief-ui-paket.md (repo master),
pa sve fajlove iz njegove §6 (pune putanje).
Zadatak: (A) red "Free coins" u Shopu i dugme "x2 coins" na sanduku Level Patha,
(B) oznake sjemenke sedmice (Home, korpa, Journal, Arena), (C) tacka i mint kvacice
kad je sezona spremna, (D) sheet detalja cvijeta u Journalu i tagline sezone.
Sve iz postojecih komponenti. Reklama uvijek opciona i mirnija od glavne radnje;
bez odbrojavanja, popusta, zvjezdica i novih ekrana.
Isporuka: zip design_handoff_ui_pack_24/ tacno po §7 (4 ploce, 1080x2400 varijante,
JSON s mjerama, strings_en i decisions, README).
```

## Povezano

- [[dizajn-sljedeci-talas]] · [[plan-build-22]] (J2, E3, D9, F2, H5, H7) · [[ads-only-cd-brief]]
- [[_index|← Produkcija]]
