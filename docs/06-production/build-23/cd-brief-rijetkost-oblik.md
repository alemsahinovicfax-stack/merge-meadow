---
type: dizajn
status: draft
milestone: M8
tags: [dizajn, ui, pristupacnost, rijetkost, claude-design, build-24, k10]
povezano:
  - dizajn-sljedeci-talas
  - plan-build-22
  - analiza-poslije-builda-21
  - pristupacnost
ai_sažetak: "Claude Design brief za K10 (build 24, čeka odluku vlasnika): uz boju rijetkosti (plava / ljubičasta / zlatna) mali znak oblika u uglu okvira — tačka, romb, kristal — da se rijetkost vidi u sivoj slici i daltonistima; plava i ljubičasta pozadina danas imaju isti kontrast (1,04 : 1)."
---

# Rijetkost i oblikom, ne samo bojom (K10) — Claude Design brief

> Dio [[dizajn-sljedeci-talas]] § 8.10. **Čeka odluku vlasnika** (pitanje Q9 u § 0.2 glavnog dokumenta). Brief mora biti na `master` grani (push) prije nego ga vlasnik pošalje CD-u, jer CD čita repo po putanji.

## 0. Kako koristiti ovaj fajl

| Ko | Šta čita | Zašto |
|---|---|---|
| **Claude Design** | cijeli fajl + fajlovi iz § 6 | šta je novo, šta je fiksno, isporuka |
| **Vlasnik** | § 1 i § 8 | odluka i prompt za copy-paste |
| **Agent (build 24)** | § 3, § 7 | pravila i mapa „CD sloj → Godot“ |

## 1. Zašto

Od FIX-TEL-8 (2026-12-09) se rijetkost vidi **samo bojom**: Common plava, Rare ljubičasta, Epic zlatna. Zvjezdice su namjerno izbačene (odluka vlasnika) i **ne vraćaju se**.

Problem je izmjeren:

| Boja | Hex | Relativna svjetlina |
|---|---|---|
| pozadina Common | `#B8D4F0` | 0,636 |
| pozadina Rare | `#DCC2FB` | 0,608 |
| pozadina Epic | `#FFDB80` | 0,735 |
| rub Common / Rare / Epic | `#7FA8D4` / `#A983D8` / `#D9A73A` | 0,373 / 0,296 / 0,427 |

- Plava i ljubičasta pozadina imaju kontrast **1,04 : 1**: u sivoj slici su ista boja.
- Plavo i ljubičasto se miješaju i kod najčešćih oblika daltonizma (protanopija, deuteranopija; ~8 % muškaraca).
- `docs/04-experience/pristupacnost.md` i raniji CD briefovi traže da se rijetkost vidi i u sivoj slici.

Cilj: **mali znak oblika** uz boju. Boja ostaje glavni signal; oblik je drugi kanal.

## 2. Pravila koja ostaju FIKSNA

| Pravilo | Vrijednost |
|---|---|
| Boje rijetkosti | `UiPalette` `RARITY_BG_*`, `RARITY_EDGE_*`, `RARITY_DEEP_*` (§ 1), bez izmjene |
| Bez zvjezdica | nijedan znak ne smije ličiti na ★ (5 krakova) ni na broj zvjezdica |
| Tier (T1 / T2 / T3) | ostaje neutralan (`TIER_FRAME_*`), ne dobija znak |
| Raspored ekrana | nijedan ekran ne mijenja mjere ni redoslijed; znak ide u postojeći okvir |
| Tekst | EN; ime rijetkosti (Common / Rare / Epic) ostaje gdje već postoji |

## 3. Šta je novo

### 3.1 Znak rijetkosti (prijedlog, CD bira konačan crtež)

| Rijetkost | Znak | Ideja |
|---|---|---|
| Common | **tačka** (krug) | sjemenka |
| Rare | **romb** (kvadrat na vrhu) | list / pupoljak |
| Epic | **kristal** (šesterougao s jednom fasetom) | kristalni cvijet iz igre |

- Veličina: 30 px (čipovi i redovi), 24 px (male pločice), 40 px (popupi nagrade).
- Boja: ispuna `RARITY_DEEP_*`, obrub 3 px `#FFF8F0` (krem), da se vidi na pozadini iste boje.
- Mjesto: gornji lijevi ugao okvira, uvučeno 10 px (desni ugao drže tačke obavijesti `NotifyDot` i bedž „Kept“).
- U sivoj slici tri znaka se razlikuju samo oblikom: to je kriterij.

### 3.2 Gdje se crta

| Mjesto | Fajl danas | Veličina znaka |
|---|---|---|
| Camp čipovi (Seeds, Flowers) | `game/scripts/visual/ui_camp.gd`, `game/scripts/camp/camp_controller.gd` | 30 |
| Journal redovi | `game/scripts/visual/ui_journal.gd` | 30 |
| Shop portret cvijeta | `game/scripts/ui/shop_flower_portrait.gd` | 30 |
| Popupi: čip nagrade, „Need seed“ pločica, cijena boosta | `game/scripts/visual/ui_popups.gd`, `game/scripts/ui/popup/need_seed_tile.gd`, `game/scripts/ui/popup/upgrade_price_button.gd` | 40 / 24 |
| Korpa (pločice izbora) | `game/scripts/ui/field_basket_button.gd` | 24 |
| Level Path nagrade | `game/scripts/ui/level_path_view.gd` | 30 |
| Home kartica | `game/scripts/ui/home_v3_card_content.gd` | 24 |
| **Ne crta se:** Arena čipovi, run (pickupi, grm) | `game/scripts/visual/ui_arena.gd`, `game/scripts/run/pickup_art.gd` | — |

Arena i run su izostavljeni namjerno: u Areni je do 200 sjemenki odjednom, a u runu sve leti. Ako CD ima prijedlog za Arenu (npr. znak samo na sjemenki u prstu), neka ga da kao opciju.

### 3.3 Prekidač (prijedlog, odluka vlasnika)

Settings → Gameplay: **„Rarity shapes“** — po defaultu **uključen**. Podnaslov: `Shows a shape next to each rarity color.`

## 4. MORA / SMIJE / NE

**MORA:** tri znaka različita u sivoj slici (provjera: slika ekrana kroz filter „grayscale“ i „deuteranopia“); znak ≥ 24 px; ne pokriva art cvijeta ni tekst; isto mjesto u svim komponentama.

**SMIJE:** predložiti drugi set oblika (npr. uzorak ruba: pun / isprekidan / dvostruk), ako je jasniji; predložiti da Epic znak ima jedan statičan odsjaj.

**NE:** zvjezdice; brojevi 1 / 2 / 3; animacija znaka; nova boja rijetkosti; promjena tier okvira.

## 5. Tehnička ograničenja

Godot 4.7, GL Compatibility, slab Android. Znak se crta kodom (`draw_colored_polygon` / `draw_circle`) iz jedne statične funkcije, npr. `UiPalette.draw_rarity_mark(ci, center, rarity, size)`. Bez tekstura i shadera. Artboard 1080 × 1920 (+ 1080 × 2400).

## 6. Fajlovi za čitanje (puna putanja u repou, grana `master`)

- `docs/06-production/build-23/cd-brief-rijetkost-oblik.md` — ovaj brief
- `docs/06-production/build-23/dizajn-sljedeci-talas.md` § 8.10 — mini-spec
- `docs/04-experience/pristupacnost.md`
- `game/scripts/visual/ui_palette.gd` (redovi 25–110: boje i stilovi rijetkosti)
- `game/scripts/visual/ui_camp.gd`, `game/scripts/visual/ui_journal.gd`, `game/scripts/visual/ui_popups.gd`
- `game/scripts/ui/shop_flower_portrait.gd`, `game/scripts/ui/popup/need_seed_tile.gd`, `game/scripts/ui/field_basket_button.gd`, `game/scripts/ui/level_path_view.gd`
- `design_handoff_camp_v3/design/CampScreen.dc.html`, `design_handoff_journal/README.md`, `design_handoff_popups/design/Popup Specs.dc.html`

## 7. Isporuka

Zip `design_handoff_rarity_marks/`:

- `design/RarityMarks.dc.html` — tri znaka u 3 veličine, na sve tri pozadine i na krem; ista tabla u sivoj slici i kroz deuteranopia filter.
- `design/Placements.dc.html` — svako mjesto iz § 3.2 (Camp Flowers, Journal red, Shop portret, popup nagrade, korpa, Level Path, Home kartica), 1080 × 1920 i 1080 × 2400.
- `design/Settings.dc.html` — red „Rarity shapes“ (uključen / isključen).
- `godot/rarity_marks_export.json` — tačke poligona (normalizovane na 1,0), veličine po mjestu, uvlačenje, boje, `strings_en`, `decisions`.
- `README.md` — § Odlučeno, § Šta se ne vraća, ideje van zadatka.

## 8. Prompt za CD (copy-paste)

```
Radimo pristupačnost rijetkosti za Merge Meadow (Godot 4.7, mobilni, 1080×1920 baza).
Pročitaj brief: docs/06-production/build-23/cd-brief-rijetkost-oblik.md (repo master),
pa sve fajlove iz njegove §6 (pune putanje).
Zadatak: uz postojeću boju rijetkosti (plava / ljubičasta / zlatna) dodaj mali znak oblika
u gornji lijevi ugao okvira (prijedlog: tačka / romb / kristal), tako da se tri rijetkosti
razlikuju u sivoj slici. Bez zvjezdica i brojeva. Raspored ekrana se ne mijenja.
Isporuka: zip design_handoff_rarity_marks/ tačno po §7 (sva mjesta, 1080×2400 varijante,
grayscale i deuteranopia ploče, JSON s poligonima, strings_en i decisions, README).
```

## Povezano

- [[dizajn-sljedeci-talas]] · [[plan-build-22]] (K10) · [[analiza-poslije-builda-21]] § 7 (otkriće 6)
- [[_index|← Produkcija]]
