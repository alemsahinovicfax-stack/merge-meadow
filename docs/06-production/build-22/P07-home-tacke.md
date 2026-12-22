---
type: produkcija
status: zatvoreno
milestone: M8
tags: [build-22, home, tacke, basket, notify]
povezano: [plan-build-22a, P10-10b-camp, P08-hud]
ai_sažetak: "Build 22 P7 (izmjene 9–12): jedna tačka za cijelu igru (NotifyDot: crvena Ø 36, rub 4, gore desno +10, diše, peach pojas preko elementa, mirna uz Reduce motion) na 10 mjesta umjesto 4 boje i 3 veličine; nova tačka na Basketu kad picker nudi vrjednije sjeme koje igrač još nije vidio (save basket_seen); poruka zaključanog Endlessa i ostale poruke polja crtaju se iznad Pipa; Stats ostaje skriveno."
---

# P7 — Tačke ujednačene · tačka na Basketu · poruka iznad Pipa · Stats

## Cilj

| # | Izmjena | Vlasnik |
|---|---|---|
| 9 | Stats (5 tapova na verziju) | procjena u jednoj rečenici |
| 10 | Home: poruka zaključanog Endlessa je iza Pipa | „poruka iznad Pipa" |
| 11 | Basket: tačka kad postoji vrjednije sjeme | |
| 12 | Sve tačke iste + tabela | „sve iste (veličina, boja, shimmer, Reduce motion)" |

## 12 — jedna tačka: `NotifyDot`

Nova komponenta je `game/scripts/ui/notify_dot.gd`. Tab Flowers iz builda 21 (`CampTabNotify`) je sada njena tanka podklasa, a njen izgled je postao uzor za sve.

| Svojstvo | Vrijednost |
|---|---|
| Boja | crvena `#E8504A`, rub 4 px tinte `#2D3436` |
| Veličina | Ø 36 px |
| Mjesto | gore desno: desni rub tačke = desni rub elementa + 10, gornji = gornji − 10 (centar 8 px ispod vrha, 8 px lijevo od ruba) |
| Pokret | „diše" 1 → 1,12 → 1 svakih 1,6 s; peach pojas pređe preko elementa za 0,6 s svake 3 s (odrezan na zaobljen rub elementa) |
| Reduce motion | tačka stoji, bez pojasa; prekidač iz Settingsa djeluje odmah (grupa `notify_dot`) |
| Cijena | jedan `ColorRect` sa `canvas_item` shaderom (TIME), bez `_process` |
| Velik element | kartica sezone (1032 × 1160): samo tačka, bez pojasa — pojas preko cijele kartice bi bio i preglasan i skup |

### Tabela svih tačaka

| # | Gdje | Znači | Build 21 | Build 22 |
|---|---|---|---|---|
| 1 | Footer — tab Camp | novi višak cvijeća | crvena 30, mirna, centar kao Journal pilula | **NotifyDot** + pojas preko tile-a |
| 2 | Camp — tab Flowers | novi višak cvijeća | crvena 36, diše + pojas (uzor) | NotifyDot (ista) |
| 3 | Kartica sezone (biranje sezone) | nagrada Level Patha čeka | roza 48, mirna, prepust 12 | **NotifyDot bez pojasa** |
| 4 | Play na polju | nagrada Level Patha čeka | roza 48 | **NotifyDot** + pojas preko Play |
| 5 | Upgrades pločica | nadogradnja se može kupiti | peach 48, gore **lijevo** | **NotifyDot gore desno** |
| 6 | Gift pločica | dnevni poklon spreman | roza 48, rub boje pozadine | **NotifyDot** |
| 7 | Looks pločica | nova stavka u Ormaru | mint 48, gore **lijevo** | **NotifyDot gore desno** |
| 8 | Ormar — tab slota | nova stavka u slotu | mint 36, vrh odrezan (ScrollContainer) | **NotifyDot**; traka tabova ima 14 px zraka gore i desno |
| 9 | Ormar — pilula Mochi | Mochi otključan, neviđen | mint 30 | **NotifyDot** |
| 10 | **Basket pločica (novo)** | vrjednije sjeme, neviđeno | — | **NotifyDot** (izmjena 11) |
| 11 | Footer — tab Journal | broj novih cvjetova / claimova | roza pilula 44 s brojem, rub 3 tamno ljubičast | ostaje **brojač**, ali crven s rubom 4 tinte i krem brojem; isto sidro kao tačka (desni rub +10, centar 8 px ispod vrha) |

**Nisu tačke (ostaju kakve jesu):**

- natpis „NEW" na redu u Journalu i oznaka „New" na kartici u Ormaru su tekstualne oznake na samom predmetu;
- prsten pažnje oko prazne korpe;
- skok sanduka na Level Pathu.

## 11 — tačka na Basketu

- **Kada gori:** u korpi je sjeme, a picker na tom polju nudi vrstu **većeg rariteta** koju igrač još **nije vidio u Basketu**. Ponuda pickera je ista kao prije: vrste sezone koje je igrač uhvatio i otključao (`GameState.get_basket_candidates`, sada jedno mjesto i za picker i za tačku).
- **Kada se gasi:** otvaranjem pickera. Tada su sve ponuđene vrste viđene (`mark_basket_seen`). Tačka se ponovo pali tek za novo, vrjednije sjeme.
- **Prazna korpa nema tačku**, jer već ima svoj prsten pažnje. Ni korpa s najvećim raritetom nema tačku.
- **Save:** `basket_seen` (type_id → true). Ključ je opcion; stari save bez njega jednom pokaže tačku ako vrjednije sjeme postoji, što je namjerno: igrač tako sazna za njega. `SAVE_VERSION` se ne mijenja.
- **Zašto „viđeno", a ne „bolje postoji":** inače bi tačka gorjela zauvijek kod igrača koji namjerno nosi slabije sjeme (npr. za zadatak).

## 10 — poruka iznad Pipa

- **Uzrok:** `FieldOverlay` je z 6, a Pip na polju z 20 + dijelovi rig-a do +12 (efektivno ≤ 32). Poruka „Beat Level 15 to unlock Endless" (y 1310) bila je ispod njegove glave.
- **Popravka:** `main_menu.FIELD_MSG_Z = 34` za sve poruke polja (toast zaključanog Endlessa, oblačić „Endless unlocked!", toast Ormara). Efektivno 40: iznad Pipa (32), ispod sheetova Basket / Upgrades (45).
- **Test:** `notify_dots_smoke` mjeri efektivni z poruke i svih dijelova Pipa.

## 9 — Stats

- Procjena u jednoj rečenici: *igraču ne treba i slučajno se ne otvori (5 tapova za 3 s), a nama je jedini prozor u stanje reklama na telefonu.*
- Odluka: ostaje skriveno u buildu 22, bez izmjene. Briše se, ili ostaje samo „Copy ads info", kad prave reklame budu potvrđene u produkciji → [[plan-build-22]].

## FPS (laptop, AMD iGPU, OpenGL, polje 1080 × 1920, bez vsynca)

`notify_dots_capture.gd` sa `MM_PART=bench`: A / B / C naizmjenično, na polju sa svim tačkama koje Home ima.

7 tačaka na ekranu (Gift, Upgrades, Looks, Basket, Play, footer Camp i Journal / pilula), 6 krugova.

| Slučaj | medijan | prosjek | p95 |
|---|---|---|---|
| A — tačke ugašene | 4,41 ms | 5,18 ms | 9,59 ms |
| B — tačke upaljene (disanje + pojas) | 4,32 ms | 5,22 ms | 9,75 ms |
| C — upaljene, Reduce motion | 4,36 ms | 5,26 ms | 9,90 ms |

- B − A: −0,09 ms medijan, +0,04 ms prosjek, dakle u šumu. Shader na malim pločicama ne dodaje mjerljiv trošak, jer igra ionako crta svaki frejm.
- Stare tačke (b21) su bile statični styleboxovi, po trošku isto što i A.

## Testovi

- Novi `notify_dots_smoke`:
  - Gift, Upgrades, Looks, Basket, footer, tab slota i pilula Mochi nose NotifyDot: crvena, Ø 36, rub 4, desni rub +10, vrh −10, diše, bez `_process`; tačke desne kolone ne izlaze van ekrana;
  - Journal brojač u boji tačke i na istom sidru;
  - Basket: Tulip (r2) uz Clover = tačka; picker = viđeno; Pumpkin (r3) = opet; Pumpkin u korpi ili prazna korpa = nema;
  - Reduce motion kroz `UiSettings.apply` smiri sve i vrati;
  - poruka zaključanog Endlessa iznad Pipa i ispod sheetova.
- Ažurirani:
  - `fix_tel5_smoke`: centar tačke na uglu Play, preko `dot_center_global`;
  - `hub_chrome_smoke`: vrh pilule iz `BADGE_OFFSET`.
- `camp_sell_sections_smoke` (tab Flowers, footer, Reduce motion) radi bez izmjene.

## Slike (`P07-slike/`, lokalno)

- `sheet_tacke.png`: Home sa svim tačkama (pojas usred prolaza, vrh udaha, Reduce motion), poruka iznad Pipa, kartica sezone, Camp, Ormar.

## Povezano

- [[plan-build-22a]] · [[P10-10b-camp]] (tab Flowers, build 21) · [[_index|← Produkcija]]
