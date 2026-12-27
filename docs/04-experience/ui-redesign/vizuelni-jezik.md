---
type: iskustvo
status: draft
milestone: M8
tags: [ui, redizajn, vizuelni-jezik, kit, tokeni]
povezano:
  - pokret-i-zvuk
  - vizuelni-snimak-stila
  - inventar-shop-journal
  - art-direction
  - pristupacnost
  - ui-i-art-alati
ai_sažetak: "Vizuelni jezik UI redizajna (Shop, Journal, pa ostalo): principi, paleta i sezone, tipografija, oblik, ikone, ukrasi pozadine, animacija i Reduce motion, budžet performansi i kako se svaki token prenosi u Godot; izvor istine u kodu je design/ui-redesign/kit/tokens.css."
---

# Vizuelni jezik — UI redizajn

Roditelj: [[04-experience/_index|Iskustvo]] · hub redizajna: [[04-experience/ui-redesign/_index|UI redizajn]].
Polazno stanje: [[vizuelni-snimak-stila]] (šta igra danas crta, § 8 duh i nedosljednosti),
[[inventar-shop-journal]] (svaki element Shopa i Journala). Stil igre: [[art-direction]].

**Izvor istine:** `design/ui-redesign/kit/tokens.css` (+ `components.css`, `phone.css`).
Ovaj dokument kaže *zašto* i *kako se prenosi u Godot*; brojevi žive u kitu. Kit, primjeri i
render: `design/ui-redesign/kit/README.md`. Mockupi se prave samo od kita.

**Jedinica:** 1 CSS px u kitu = 1 dp. Telefon je 405 CSS px širok = 1080 px igre, pa je
**px igre = dp × 2,667** (dugme 52 dp → 139 px, radius 14 → 37, tekst 13 → 35).

## 1. Principi

1. **Isti svijet, bogatije obučen.** Krem papir, pastel, ink kontura, Nunito 900, Pip i cvijeće
   iz igre ostaju. Novo je *dekoracija*: scena sezone iza kartica, tenda iznad tabova, šav na
   kartici, grančice, traka sekcije, mekani odsjaj na dugmadi. Ništa ne izgleda kao drugi žanr.
2. **Naljepnice na pozornici.** Sezona je pozornica (nebo, brda, cvijeće, čestice); kontrole su
   ravne naljepnice s ink rubom i jednom tvrdom sjenom koje plutaju preko nje.
3. **Jedan recept po ulozi.** Jedna „New", jedan aktivni tab, jedna visina dugmeta, jedan toast,
   jedno značenje po boji (§ 3.3 ispravlja 17 nedosljednosti iz snimka).
4. **Fair F2P je vidljiv (Pillar 2).** Nema odbrojavanja, tajmera, „samo danas", lažno precrtanih
   cijena, crvenih uzbuna za kupovinu. Kupovina za coine traži jedan ili dva mirna tapa; kad fali
   coina, kažemo koliko — bez ponude za pravi novac.
5. **Mirno kretanje.** Kratki ulazi, jedna petlja po ekranu, ništa ne skače bez razloga. Reduce
   motion se poštuje potpuno (§ 8).
6. **Čitljivo na malom ekranu.** Tekst ≥ 13 dp (35 px), dodir ≥ 48 dp (128 px). Kontrast: ink na
   kremi 12:1, na papiru 11:1; najsvjetliji tekst (`--ink-soft`) ≥ 4,7:1; ink na svih 8 livada
   ≥ 6,1:1 (snimak stila). Tekst preko scene sezone uvijek na pločici ili u `--s-ink`.
7. **Visina je promjenljiva.** Ekran je kolona zaglavlje → stranica (`flex:1`) → nav; ništa se ne
   računa od 1920 ili 2400. Svaki mockup se renderuje na 20:9 i 16:9.
8. **Jeftino za slabe telefone.** Ravne boje, tvrde sjene, SVG/teksture umjesto shadera gdje može,
   ≤ 24 čestice (§ 9).

## 2. Ton i dekoracija (šta je novo)

| Element | Opis | Gdje |
|---|---|---|
| **Scena sezone** | nebo u 4 tona sezone, sunce (dan) ili mjesec (4 noćne sezone), dva brda, tlo, cvijeće iz rostera u uglovima, čestice sezone | medij kartice sezone/izgleda, zaglavlje sheeta, Home/Journal pozadine |
| **Art kartica sezone** | gotova ilustracija sa grane `claude/ui-art-0421fe` (`art/season_cards/<id>/card.svg`) — kad postoji, zamjenjuje kitov crtež | Shop → Seasons, Home teme |
| **Tenda** | mint/krem pruge 22 dp + valovit rub (čipka) ispod; tabovi stranice sjede na njoj | Shop, Journal (tabovi stranice) |
| **Čipka chromea** | dusk plum traka zaglavlja i nav-a ima valovit rub (6 dp krugovi) prema stranici | hub zaglavlje, donja nav |
| **Šav** | isprekidana linija 1,5 dp ink @14 % 4 dp unutar ruba kartice | sve kartice |
| **Odsjaj bombone** | `inset 0 2 0 bijela @55 %` na vrhu dugmeta i aktivnog taba | dugmad, aktivni tab |
| **Grančica / linija** | mala grančica (stabljika, 3 lista, cvijet u bojama sezone) i tanka linija u boji lista | zaglavlje sekcije, prazna stanja, naslovi sheeta |
| **Traka (ribbon)** | traka u akcentu sezone sa urezanim krajevima | posebne sekcije (sezona, događaj bez roka) |
| **Papir** | `--paper` stranica; `--paper-2` za udubljenja i trake | Shop, Journal |

Pravilo mjere: na jednom ekranu najviše **dva** ukrasna sloja iznad papira (npr. tenda + scene u
karticama). Ukras nikad ne nosi informaciju koju nema i tekst/ikona.

## 3. Paleta

### 3.1 Osnova (iz igre, `UiPalette` / `UiShopV2` / `UiChrome`)

| Token | Hex | Uloga |
|---|---|---|
| `--ink` | `#2D3436` | rub naljepnice, tekst na svijetlom |
| `--ink-deep` | `#1A1A14` | tekst na dugmadi i naslovi sezone |
| `--ink-sub` / `--ink-soft` | `#555C5E` / `#656A6B` | drugi / treći nivo teksta (≥ 4,7:1 na papiru) |
| `--cream` | `#FFF8F0` | kartice, Journal, Settings |
| `--paper` / `--paper-2` | `#FBEDD7` / `#F6E2C4` | stranica Shopa i Journala / trake |
| `--mint` | `#A8E6CF` | gotovo, tvoje, potvrda |
| `--peach` | `#FFB88C` | primarno, igraj, aktivni tab, „Wear" |
| `--gold` | `#FFD56B` | **samo coini i cijene** |
| `--lavender` | `#D4A5FF` | **samo pravi novac** (IAP, Support) |
| `--sky` | `#C2E2FA` | reklame (rewarded) i Endless |
| `--pink` / `--pink-deep` | `#FFCCD5` / `#F2899F` | „New", greška/fail |
| `--chrome` | `#2A2233` | dusk plum zaglavlje i nav |

### 3.2 Rijetkost — boja **i** oblik

| | Pozadina | Duboka | Oblik |
|---|---|---|---|
| r1 Common | `#B8D4F0` | `#3F86D1` | krug |
| r2 Rare | `#DCC2FB` | `#8A56D6` | romb |
| r3 Epic | `#FFDB80` | `#E0A21C` | šestougao s fasetom |

Tier (t1–t3) se **nikad ne boji** (`--tier-bg` krem + siva ivica) — tier je veličina/oblik cvijeta.

### 3.3 Odluke iz snimka stila (§ 8.2)

| # | Nedosljednost | Odluka u kitu |
|---|---|---|
| 1 | isti hex pod 12 imena, `#FFF6D6` = 3 imena | jedan token po ulozi (`--yours`, `--cream`…); u Godotu jedan `UiTokens` (§ 10.1) |
| 2 | dvije zlatne (`#FFD56B` coin, `#E8C44A` UI) + r3 | `--gold` = coini; `--r3-*` = rijetkost 3; `#E8C44A` se gasi → `--gold-edge #E3B23C` samo kao rub |
| 3 | `INK` = `#1A1A14` u Home polju, `#2D3436` drugdje | `--ink` = rub i tekst; `--ink-deep` = tekst na dugmadi/sezoni — dva imena, dvije uloge |
| 4 | fallback font + embolden u headeru, Campu, Areni | Nunito svuda, tabularne cifre (`font-variant-numeric: tabular-nums`) |
| 5 | tekst ispod 34 px | minimum `--fs-small` 13 dp = 35 px |
| 6 | sjene s blurom | sve tvrde (`0 y 0`), boja `#1A1A14` @22–28 %; jedina meka je sheet (podiže se iznad svega) |
| 7 | dvije filozofije ruba | ink rub `--bw` 2,5 dp na svemu što se dodiruje ili je kartica; redovi Journala i Campa ga dobijaju |
| 8 | 5 recepata aktivnog taba | tab stranice: peach + ink rub + odsjaj + tvrda sjena; nav tab: peach jastuk + peach-edge sjena + crtica iznad |
| 9 | 5 visina dugmeta, 6 pritisaka | 52 dp (primarno) i 48 dp (`is-sm`), pilula; pritisak = lice 3 dp dolje + sjena 4 → 1, 80 ms |
| 10 | „New" na 3 načina | svuda roza pilula sa zvjezdicom (`--new-bg`/`--new-ink`); tačka na tabu = ista roza `#F2899F` |
| 11 | toast varijante, 1,4/1,6/2,6 s | ink pilula, 1,6 s, iznad nav trake, svuda |
| 12 | stare rarity boje u pregledu Albuma | samo § 3.2 |
| 13 | lavanda = novac + reklama + Endless | lavanda samo pravi novac; reklama i Endless `--sky` |
| 14 | pozadine stranica bez sistema | Shop/Journal `--paper`; Settings `--cream`; Home/Arena/Camp po sezoni (`--s-page`, `--s-mood`) |
| 15 | ikone iz 3 izvora | svi novi crteži u stilu § 5; Kenney/Figma PNG se zamjenjuju postepeno |
| 16–17 | mrtvi stilovi, dvostruka sjena `ShopBuyButton` | brišu se pri prenosu Shopa (spisak u snimku) |

### 3.4 Sezone

Svaka sezona je skup varijabli pod `[data-season="<id>"]` (izvor: `game/data/seasons/seasons_kit.json`
+ `design/ui-redesign/art/palettes.json`):

| Varijabla | Značenje |
|---|---|
| `--s-sky-1..4` | nebo odozgo prema horizontu |
| `--s-page` / `--s-mood` | stranica u boji sezone / livada Home polja |
| `--s-ground`, `--s-ground-2` | brda i tlo scene |
| `--s-accent`, `--s-accent-ink` | traka sekcije, akcent; tekst na njemu |
| `--s-glow` | sunce/mjesec, sjaj čestica |
| `--s-petal`, `--s-petal-2`, `--s-leaf`, `--s-center` | potpis sezone: cvijet rijetkosti 3 i 2, list, sredina (grančice, oznake) |
| `--s-ink`, `--s-dark` | tekst preko scene; 1 = noćna sezona (svijetli tekst) |

Noćne sezone (Lantern Meadow, Moonlit Warren, Starfall Glade, Ember Fen) imaju tamno nebo i
mjesec; kontrole ostaju svijetle naljepnice, tekst direktno na sceni je svijetao.

## 4. Tipografija

Jedan font: **Nunito** (variable 200–1000, `fonts/` u kitu = font igre). Brojevi tabularni.

| Uloga | dp | px igre | Debljina |
|---|---|---|---|
| Hero (ime sezone, naslov stranice) | 34 | 90 | 900 |
| H1 (naslov sheeta/pop-upa) | 26 | 70 | 900 |
| H2 (ime kartice) | 20 | 52 | 900 |
| Broj (chip, cijena) | 18 | 48 | 900 |
| Body (opis) | 15 | 40 | 650 |
| Small (podnaslov, oznaka) — **minimum** | 13 | 35 | 700–800 |

Velika slova samo za kratke naslove sekcija (13 dp, razmak 0,06 em). Tekst nikad preko prozirne
podloge bez pločice.

## 5. Oblik i ikonografija

- **Rub:** ink 2,5 dp (≈ 7 px igre, danas 3–4 px) — namjerno deblji „sticker" rub, čitljiv i na
  malim ekranima. Tanki 1,5 dp za oznake i diskove.
- **Radijusi:** 6 / 10 / 14 / 20 / 28 dp i pilula. Kartica 28, red 20, dugme i oznaka pilula.
- **Sjene:** jedna tvrda nadolje — kartica `0 6 0`, dugme `0 4 0`, `#1A1A14` @22–28 %. Pritisnuto
  `0 1 0`. Bez blura (osim sheeta), bez glowa na kontrolama, bez gradijenata na kontrolama
  (gradijent je dozvoljen samo na pozornici: nebo, papir pod sticky zaglavljem).
- **Ikone:** naljepnice u viewBoxu 128, ink kontura 7, pastelna ispuna, krem odsjaj; na tamnoj
  traci `_light` linijske varijante. Postojeće ikone iz `assets/ui/*` se koriste kakve jesu
  (kit ih čita direktno). Pip glava (`assets/pip/hud/`) je ikona za „Wearing" i izglede.
- **Rijetkost** uvijek s oblikom (§ 3.2), i u disku i u oznaci.

## 6. Komponente (kratko)

Sve su u `components.css/js`, primjeri u `kit/demo.html`.

- **Kartica:** bijela (ili `--yours` krem kad je tvoja), ink rub, šav, medij gore (scena + Pip ili
  cvijet), tijelo: naslov + podnaslov + akcija desno. Oznake u uglovima medija.
- **Red:** kompaktna kartica (boosteri, liste); ikona u ink krugu lijevo.
- **Dugme za kupovinu:** zlatno s cijenom. Tok: `idle → (tap) busy 0,5 s → bought (pop) → owned/wear`;
  s potvrdom: prvi tap pokaže mint „Buy · 2,500 ✓", drugi kupi. **Potvrda se tiho vraća poslije
  3 s — bez brojača, trake ili pulsiranja.** Kad fali coina: kratki drhtaj + „Need N more coins".
  Coini lete iz chipa u dugme, broj se odbrojava (vidi se šta je potrošeno).
- **Oznake:** New (roza), Special (lavanda/sky), Owned (mint + kvačica), Wearing (peach + Pip glava),
  Free, Locked (siva + lokot).
- **Tabovi stranice:** na tendi; 48 dp; aktivni peach. **Nav:** 5 tabova po 50 dp, aktivni jastuk.
- **Lista:** sekcije sa sticky zaglavljem (ikona, naslov, linija, broj „2 of 9").
- **Sheet:** odozdo, ručka, naslov 26, X 48 dp, zastor plum @48 %. **Pop-up:** u sredini, za odluke.
- **Toast:** ink pilula 1,6 s iznad nav trake.

## 7. Raspored

- Kolona: hub zaglavlje (fiksna visina sadržaja) → stranica `flex:1` (skrol) → nav.
  Godot: `VBoxContainer` sa stranicom `size_flags_vertical = EXPAND_FILL`; ništa od `1920`/`1633`.
- Rub stranice 12 dp (32 px), razmak kartica 12 dp, unutar kartice 8–14 dp (4-pt mreža).
- Safe area: igra je immersive — default 0; izrez kamere se dodaje na zaglavlje (kit `cutout=1`).
- Dodir ≥ 48 dp; i kad crtež izgleda manji (X, oznaka), dodirna zona je 48.
- Provjera: svaki mockup na 20:9 (2400) i 16:9 (1920); u igri `scripts/screen-matrix.ps1`.

## 8. Animacija

**Igra je uzor.** Puna tabela (svaka interakcija, fajl:linija u igri, Godot poziv), Reduce motion i
mapa zvukova: [[pokret-i-zvuk]]. U kitu: `motion.css` (`--m-*`, `--mt-*`) i `motion.js`
(`MM.motion.T`, `MM.anim.*`). Najčešće:

| Šta | Trajanje | Krivulja (CSS token) | Godot Tween |
|---|---|---|---|
| Pritisak dugmeta / taba | trenutno (lice 4 px igre; tab 0,96–0,97) | — | zamjena stila u `_draw` (`ui_coin_price.gd:120`) |
| Pop promjene stanja (potvrda, Yours) | 0,088 + 0,132, 1 → 1,06 → 1 | `--mt-back-out` | `TRANS_BACK, EASE_OUT` (`shop_buy_button.gd:195`) |
| Shop tab (palac + sadržaj ±48 px) | 0,2 | `--mt-cubic-out` | `TRANS_CUBIC, EASE_OUT` (`shop_screen.gd:340`) |
| Hub stranica (swipe) | 0,28 | `--mt-cubic-out` | `SwipePager.SNAP_DURATION` |
| Sheet ulaz / izlaz | 0,32 / 0,28 (veo 0,22) | `--mt-cubic-out` / `--mt-cubic-in` | `SheetSlide.run` / `main_menu.gd:1583` |
| Pop-up ulaz / izlaz | 0,22 (0,9 → 1) / 0,16 (→ 0,96) | `--mt-back-out` / `--mt-cubic-in` | `PopupModal` |
| Toast | ulaz 0,18 (+24 px), vidljiv do 1,6, izlaz 0,16 | `--mt-cubic-out` | `UiPopups.tween_toast_in` |
| Drhtaj (fali coina) | 5 × 0,064, ±12 / ±8 px | linear | `shop_buy_button.gd:147` |
| Traka potvrde (otkaz drugog tapa) | 3,0 | linear | `T_CONFIRM_TIMEOUT` |
| Nagrada leti u čip | lepeza 0,16 → let 0,35, ≤ 6 komada, razmak 0,045 | `--mt-quad-out` / `--mt-sine-in` | `ScatterBurst.play` |
| Potrošnja „−N" | 0,6, broj skače | `--mt-cubic-in` | `FloatPop.spend_at` |
| Čipovi nagrade u modalu | 0,24, stagger 0,09, 0,6 → 1 | `--mt-back-out` | `UiPopups.tween_reward_reveal` |
| Rast cvijeta | 0,42, 0 → 1 (vrh ≈ 1,10) | `--mt-back-out` | `season_field_flower.gd:345` |
| Njihanje cvijeta | ±3°, period 3–5 s, pivot u dnu | sine | `UiSeasons.SWAY_*` |
| Petlje (busy tačke, Pip idle) | 0,9 / iz rig podataka | kosinus (samo alpha) | `shop_buy_button.gd:271` |

`TRANS_BACK EASE_OUT` u Godotu ima prebačaj ≈ 10 % (Penner, s = 1,70158) — CSS `--mt-back-out` je
ista kriva; stari kit `(0.34,1.56,0.64,1)` je imao skoro dvostruko jači odskok. Tween bez `set_trans`
je linearan.

**Pravila:** najviše jedna petlja koja privlači pažnju po ekranu (`UiSeasons.LOOPS_MAX` 2 uključuje
ambijent); ulaz se ne ponavlja na skrol; ništa ne pulsira da bi gurnulo kupovinu.

**Reduce motion** (tačno `UiMotion`, `ui_motion.gd:17–72`): trajanja × 0,55 (min 60 ms); ulaz bez
popa (početna skala i vrh = 1); BACK / ELASTIC / BOUNCE / SPRING → CUBIC; bez drhtaja i pomaka;
bez prstena, iskri i konfeta (brojač skače); petlje stoje (Pip drži pozu, čestice stoje na pola
prozirnosti); nagrada leti kao jedan komad. U kitu `?rm=1`. Mjesta gdje igra ovo ne poštuje su
popisana u [[pokret-i-zvuk]] § 3 — mockup ide po pravilu, ne po izuzetku.

## 9. Budžet performansi (slabiji telefoni)

Igra radi na `gl_compatibility` (OpenGL ES 3) i mora držati 60 fps na Shopu/Journalu na telefonu
srednje klase.

| Stavka | Budžet |
|---|---|
| Čestice ambijenta | ≤ 24 po ekranu (`UiSeasons.AMBIENT_MAX`), crtane u `_draw` kao funkcija vremena |
| Petlje | ≤ 2 po ekranu (`LOOPS_MAX`), uključujući ambijent |
| Pip rigovi | 1 animiran po ekranu; u listi izgleda ostali su statični (prvi kadar petlje) ili animiraju samo vidljivi |
| Scene sezone u listi | statične teksture (bake art kartice u PNG/ctex pri importu), čestice samo u zaglavlju/sheetu |
| Sjene | tvrde (`shadow_size 1` + offset) — bez blura; jedini blur je sheet |
| Shaderi | najviše jedan jednostavan 2D shader po ekranu (npr. čipka/tenda), ništa po kartici |
| SVG | ikona ≤ 12 KB, scena kartice ≤ 60 KB; import kao tekstura odgovarajuće veličine, ne runtime SVG |
| Overdraw | bez preklapanja velikih prozirnih slojeva; zastor sheeta jedan `ColorRect` |
| Skrol | stavke van ekrana ne animiraju (`visible_on_screen` / clip) |
| Pokret | samo pozicija / skala / rotacija / alpha (`Control` transform, `modulate`) — nikad animirana veličina ili raspored kontejnera; jedan tween po svojstvu, stari se ubije (`_kill_fx`) |
| Nagrada | ≤ 6 komada po prasku, ≤ 24 živa (`ScatterBurst.MAX_PER_BURST` / `MAX_LIVE`); RM 1 komad |
| Petlje UI | busy tačke, tačka „novo", prsten „tapni" — crtane u `_draw` kao funkcija vremena, bez tweena po kadru; pod RM stoje |
| Zvuk | ≤ 12 glasova (pool), isti zvuk ≤ 2 (`max`), cooldown po grupi; lanci umjesto više zvukova u istom trenutku; bez zvuka na skrol |
| Sprite čestice | bitmapa (import teksture), nikad SVG koji se rasterizuje po kadru — u kitu je to bio najveći trošak (§ 9.1) |

Svaki CD/mockup paket: mjeri FPS animacija prije ulaska u igru (benchmark kao za ranije CD pakete).

### 9.1 Izmjereno u kitu

`bench.py --seek` (rad stranice po kadru kroz `MM.seek`, CPU usporen 4×, 60 kadrova/s): tura svih
interakcija iz [[pokret-i-zvuk]] košta Ø 2,9 ms po kadru (p95 7,9 ms), i s Reduce motion isto. Sprite
čestice crtane iz SVG-a i Pip rig koji svaki kadar piše iste atribute bili su najskuplji dijelovi; poslije
keširanja (bitmapa jednom, upis samo kad se vrijednost promijeni) lista kartica pala je s 8,4 na 3,9 ms,
sheet s 19,5 na 11,6 ms, čestice s 10,3 na 2,5 ms. Puna tabela: [[pokret-i-zvuk]] § 6. Živi FPS u
headless Edgeu na ovom laptopu nije pouzdan (rAF staje kad druga sesija renderuje) — služi samo za grubo
poređenje; pravi FPS se mjeri u Godotu na telefonu.

## 10. Prenos u Godot

### 10.1 Tokeni

Jedan `class_name UiTokens` (ili proširen `UiPalette`) sa konstantama iz `tokens.css` u px igre
(× 2,667), zamjenjuje kopije u `UiShopV2`, `UiChrome`, `UiJournal`, `UiHomeField`. Sezone se i dalje
čitaju iz `seasons_kit.json` (`UiSeasons.palette()`); nove sezonske boje (`petal`, `leaf`, `center`)
idu u isti JSON.

### 10.2 CSS → Godot

| Kit (CSS) | Godot |
|---|---|
| kartica: bijela, rub 2,5, radius 28, sjena `0 6 0` | `StyleBoxFlat`: `bg_color`, `border_width_all 7`, `border_color INK`, `corner_radius_all 75`, `shadow_size 1`, `shadow_offset (0,16)`, `shadow_color #1A1A14 @22 %`, `anti_aliasing true` |
| šav (dashed) | StyleBox ga nema: `NinePatchRect` s teksturom šava preko kartice, ili `_draw()` s `draw_dashed_line` u zaobljenom pravougaoniku (jednom, keširano) |
| dugme 52 dp pilula, odsjaj, pritisak | `StyleBoxFlat` `corner_radius 70`, visina 139; odsjaj = drugi `StyleBoxFlat` (samo gornji `border_width_top 5` bijela @55 %) ili tekstura; pritisak: `position.y += 8`, `shadow_offset.y 11 → 3`, 80 ms |
| tenda + čipka | `TextureRect` s ponavljajućom teksturom (`texture_repeat`) ili jedan mali `CanvasItem` shader (pruge + krugovi) — ne po tabu |
| čipka chromea | ponavljajuća tekstura 32×16 px ispod zaglavlja/iznad nav-a |
| sticky zaglavlje sekcije | zaglavlje izvan `ScrollContainer`-a koje se mijenja po skrolu, ili `ScrollContainer` + ručno pozicioniranje (`get_v_scroll`) |
| sheet ulaz/izlaz | `Tween` na `position.y` + zastor `modulate.a`; trajanja iz § 8 kroz `UiMotion.dur()` |
| čestice | **ne `GPUParticles2D`** (Compatibility renderer, slabi GPU, teže za Reduce motion). Isti pristup kao kit i `UiSeasons.ambient_at()`: `_draw()` deterministički iz vremena, ≤ 24 komada; `CPUParticles2D` samo za kratke jednokratne praskove ako zatreba |
| Pip / Muncher | već isti rig: `UiPip` + `AnimationPlayer` iz `game/data/pip/*.json` — kit samo čita iste podatke |
| cvijeće rast/njihanje | postojeći `UiSeasons.GROW` i sway — isti brojevi |
| scena sezone | art kartica kao uvezena tekstura (SVG → PNG pri importu, ne runtime); kit crtež je rezerva |
| `cubic-bezier` krivulje | Tween parovi iz tabele § 8 |
| `:active` / hover | `pressed` stanje + `UiMotion` pritisak; hovera na telefonu nema |
| tekst ≥ 13 dp | `theme_override_font_sizes` ≥ 35; Nunito `FontVariation` sa težinom 900/800/650 |

### 10.3 Redoslijed prenosa (prijedlog)

1. `UiTokens` + brisanje mrtvih stilova (§ 3.3 #16–17).
2. Dugme, oznake, kartica, red (Shop Looks prvo — najviše vrijednosti, mockupi gotovi prvi).
3. Tenda + tabovi, lista sa sekcijama, sheet/pop-up/toast.
4. Scena sezone i art kartice (Seasons tab, Home teme).
5. Journal.
6. Mjerenje FPS-a na telefonu poslije svakog koraka; Reduce motion test.

## 11. Otvoreno

- Art kartice sezona (`claude/ui-art-0421fe`) treba spojiti da mockupi pokažu pravu ilustraciju
  umjesto kitovog crteža.
- Ikone iz Kenney/Figma izvora: spisak za ponovno crtanje (snimak § 8.2 #15).
- Je li deblji rub (7 px umjesto 3–4) dobar na pravom telefonu — provjeriti na prvom mockupu u igri.
