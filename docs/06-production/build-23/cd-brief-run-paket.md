---
type: dizajn
status: draft
milestone: M8
tags: [dizajn, run, grm, juice, claude-design, build-24, b1, b2, b10, b11, h6]
povezano:
  - dizajn-sljedeci-talas
  - run-hud-v2-cd-brief
  - run-pickups-cd-brief
  - plan-fix-tel-9a-grm
ai_sažetak: "Claude Design brief za run paket builda 24: Zlatni grm (B1, jedan po levelu, sigurno najrjeđe otključano sjeme sezone), kombo grmova (B2, ×1,5 coina za grmove zaredom), sjaj tijesnog izbjegavanja s brigom na licu Pipa na traci (B10 + H6) i puls čipa sjemena kad korpa pogodi 3× zaredom (B11). Pravila igre se ne mijenjaju osim nagrade grma."
---

# Run paket — Zlatni grm, kombo grmova, tijesno izbjegavanje, niz korpe — Claude Design brief

> Dio [[dizajn-sljedeci-talas]] § 8.1 i § 8.7. Brief mora biti na `master` grani (push) prije slanja CD-u.

## 0. Kako koristiti ovaj fajl

| Ko | Šta čita | Zašto |
|---|---|---|
| **Claude Design** | cijeli fajl + fajlovi iz § 6 | šta se crta, šta je fiksno, isporuka |
| **Vlasnik** | § 1 i § 8 | zašto i prompt za copy-paste |
| **Agent (build 24)** | § 3, § 7 | mapa „CD sloj → Godot“ |

## 1. Zašto

Run je srce igre (Pillar 1: „svaki run se isplati“). Danas run ima jedan „vau“ trenutak: grm s nagradom (svakih 8–12 s, 60 % coini 3–5, 40 % 1–2 sjemena). Ovaj paket dodaje:
- **Zlatni grm (B1):** jedan rijedak trenutak po levelu koji se pamti i snima;
- **kombo grmova (B2):** nagrada za vještinu kad pokupiš grmove zaredom;
- **tijesno izbjegavanje (B10 + H6):** osjećaj „za dlaku!“, bez nagrade;
- **niz korpe (B11):** vidi se da korpa (+20 % za izabrano sjeme) zaista radi.

## 2. Pravila koja ostaju FIKSNA

| Pravilo | Vrijednost |
|---|---|
| Grm | stoji na šavu između dvije staze (120 × 140, viri 25 px u svaku), pokupi se kad Pip pređe šav; nikad nije prepreka; magnet ga ne vuče; na ekranu najviše jedan grm |
| Izgled grma | po sezoni iz `scripts/art/run_bush_gen.py` (8 sezona × 3 oblika, prednji / zadnji sloj + list); nagrada se crta u grmu (coini 1–5 ili 1–2 cvijeta te vrste) |
| HUD | build 22 smjer D: naljepnice u headeru (level mint, coini zlatni, sjeme zelenkasto, pauza roza), traka s kamenovima i malim Pipom u skinu |
| Rasipanje | `ScatterBurst` — komadi se raspu pored Pipa i odlete u brojač |
| Reduce motion | bez čestica i titranja; poruke ostaju, mirne |
| FPS | svaka nova animacija ≤ +0,3 ms (medijan) na laptopu s AMD iGPU; ništa se ne crta po frejmu kad miruje |

## 3. Šta je novo

### 3.1 Zlatni grm (B1)

- **Jedan po levelu**, na 25–50 % levela (sigurno, ako run doživi taj dio); Endless: prvi na 45 s, pa svakih 60 s. Ne u prvom runu tutorijala. Brojke iz simulacije, `dizajn-sljedeci-talas.md` § 11.3.
- Pojavi se između 40 % i 70 % trajanja levela, na nasumičnom šavu, na mjestu običnog grma.
- Nagrada: **1 sjeme najrjeđe otključane vrste sezone** (★3 ako je u spawn poolu, inače ★2) + **5 coina**. Twin i magnet ne važe (kao za obični grm). Loot Boost važi na kraju runa (kao za sve).
- Izgled: zlatno lišće (ili zlatni rub preko sezonskog lišća — CD bira), meki sjaj iza grma (statičan ili jedan spor shader puls), cvijet nagrade viri kao kod običnog grma.
- Najava: 1,0 s prije ulaska u ekran, mala zlatna iskra na vrhu staze iznad šava (igrač stigne promijeniti stazu).
- Skupljanje: veći „pop“, zlatne iskrice, naljepnica **„Golden bush!“** iznad Pipa 0,9 s, zvuk `gift` (postojeći) umjesto običnog grma.
- Propušten zlatni grm: ništa se ne gubi, samo prođe.

### 3.2 Kombo grmova (B2)

- Niz = grmovi pokupljeni **zaredom** (nijedan grm nije prošao nepokupljen između). Zlatni grm se broji.
- 2. grm u nizu i svaki dalje: coini iz grma ×1,5 (zaokruži nagore). Sjeme iz grma se ne množi (niz se samo nastavlja). Naljepnica broji niz (×2, ×3), a nije množitelj coina; § 11.4.
- Pokazivanje: naljepnica **„Bush ×2“** / **„Bush ×3“** iznad Pipa 0,8 s; u grmu koji dolazi broj coina je već pomnožen (crtež = nagrada, pravilo iz FIX-TEL-9a).
- Propušten grm prekida niz: kratka siva naljepnica „Combo lost“ se **ne** prikazuje (bez kazne u tekstu); niz se tiho vrati na 0.

### 3.3 Tijesno izbjegavanje (B10) + briga na licu (H6)

- Uslov: Pip je promijenio stazu, a prepreka u stazi koju je napustio dođe do visine Pipa najviše **0,30 s** poslije početka promjene.
- Efekat: mali krug iskrica (`fx_frames.sparkle`) oko Pipa 0,4 s + naljepnica **„Close!“** 0,6 s; Pip na traci napretka 0,8 s ima izraz `brow__worried` + kap znoja (`fx_frames.sweat`).
- Najviše jednom u 2 s. Bez nagrade (da se ne isplati namjerno igrati riskantno).

### 3.4 Niz korpe (B11)

- Kad igrač pokupi **sjeme iz korpe 3 puta zaredom** (između nema drugog sjemena; coini i grmovi ne prekidaju), čip sjemena u headeru pulsira (1 → 1,12 → 1, 0,35 s), mint odsjaj i naljepnica **„Basket ×3!“** 0,8 s. Niz se zatim vraća na 0.
- Bez nagrade; samo pokazuje da korpa radi.

### 3.5 Opciono: korpa na Pipovim leđima (B8, stavka 12.4 glavnog dokumenta)

- Ako stigne u ovaj paket: mala pletena korpa (dodatak `ov_basket`) na Pipovim leđima u pogledu `top` (run) i `front` (mali Pip na traci), sa sličicom izabranog sjemena 24 px. Bez korpe se ne crta.
- U klasičnim bojama, isti format kao postojeći dodaci (`game/assets/pip/overlays/ov_sprig.svg`); kod Sir Pipa ide preko plašta.

## 4. MORA / SMIJE / NE

**MORA:** zlatni grm čitljiv u svih 8 sezona (i noćnim: Moonlit, Starfall, Ember); naljepnice u stilu headera (debeo tamni rub, tvrda sjena); tekst ≥ 34 px; ništa ne pokriva Pipa ni prepreku ispred njega; Reduce motion varijanta za svako stanje.

**SMIJE:** izabrati kako zlatni grm izgleda (zlatno lišće ili zlatni rub); predložiti zvuk; predložiti drugo mjesto naljepnica (npr. uz čip coina u headeru); predložiti boju sjaja tijesnog izbjegavanja.

**NE:** brojač kombinacije koji stalno stoji na ekranu; crveni tekst ili tekst kazne; nova valuta; zlatni grm koji traži reklamu; čestice koje lete po cijelom ekranu.

## 5. Tehnička ograničenja

Godot 4.7, GL Compatibility, slab Android. Grm = jedan keširan crtež (`reward_bush.gd`), idle = jedan Tween loop. Zlatna varijanta se može generisati istom skriptom (`scripts/art/run_bush_gen.py`, nova paleta) ili kao preklop. Sjaj = jedan shader ili statična tekstura. Naljepnice = postojeći stil iz `game/scripts/visual/ui_run.gd`. Artboard 1080 × 1920 (+ 1080 × 2400).

## 6. Fajlovi za čitanje (puna putanja u repou, grana `master`)

- `docs/06-production/build-23/cd-brief-run-paket.md` — ovaj brief
- `docs/06-production/build-23/dizajn-sljedeci-talas.md` § 8.1, § 8.7 i § 12.4 — mini-spec
- `game/assets/pip/overlays/ov_sprig.svg`, `game/data/pip/skins.json` (format dodatka za § 3.5)
- `docs/06-production/plan-fix-tel-9a-grm.md` (grm pokazuje nagradu)
- `scripts/art/run_bush_gen.py` (generator grmova, palete po sezoni)
- `game/scripts/run/reward_bush.gd`, `game/scripts/run/run_bush_fx.gd`, `game/scripts/run/pickup_fx.gd`, `game/data/run/pickup_fx.json`
- `game/scripts/visual/ui_run.gd` (grm: redovi 161–167, 266–275; header i naljepnice)
- `game/scripts/run/run_progress_rail.gd` (mali Pip na kamenovima)
- `game/data/pip/rig.json` (`fx_frames`: `sparkle`, `sweat`; izrazi), `game/assets/pip/parts/brow__worried.svg`
- `design_handoff_run_hud_v2/design/RunScreen.dc.html`, `design_handoff_run_hud_v2/design/RunHud Specs.dc.html`
- `design_handoff_run_pickups/design/RunPickups.dc.html`, `design_handoff_run_pickups/design/Specs.dc.html`, `design_handoff_run_pickups/README.md`
- `docs/06-production/build-22/P08-hud.md` (naljepnice i traka, smjer D)

## 7. Isporuka

Zip `design_handoff_run_pack/`:

- `design/GoldenBush.dc.html` — zlatni grm u 8 sezona × 3 oblika; najava (iskra); skupljanje (početak / sredina / kraj); Reduce motion.
- `design/BushCombo.dc.html` — niz 1 → 2 → 3 (grm s pomnoženim coinima u crtežu, naljepnice ×2 / ×3).
- `design/NearMiss.dc.html` — prepreka prolazi uz Pipa, iskrice, „Close!“, Pip na traci s brigom; Reduce motion.
- `design/BasketStreak.dc.html` — puls čipa sjemena i „Basket ×3!“; opciono korpa na leđima (§ 3.5) na Classic Pipu i Sir Pipu.
- `design/Specs.dc.html` — mjere, boje, tajming svega.
- `assets/bush_golden_*.svg` (ili paleta za generator), `assets/stickers/*.svg` ako trebaju.
- `godot/run_pack_export.json` — tokeni, tajming, `strings_en`, `decisions`.
- `README.md` — § Odlučeno, § Šta se ne vraća, ideje van zadatka.

## 8. Prompt za CD (copy-paste)

```
Radimo run paket za Merge Meadow (Godot 4.7, mobilni, 1080×1920 baza).
Pročitaj brief: docs/06-production/build-23/cd-brief-run-paket.md (repo master),
pa sve fajlove iz njegove §6 (pune putanje). Polazi od design_handoff_run_hud_v2/ i design_handoff_run_pickups/.
Zadatak: Zlatni grm (jedan po levelu, 8 sezona), kombo grmova (naljepnice ×2/×3),
tijesno izbjegavanje ("Close!" + briga na licu malog Pipa na traci) i puls čipa sjemena
kad korpa pogodi 3× zaredom. Pravila runa i raspored HUD-a se ne mijenjaju.
Isporuka: zip design_handoff_run_pack/ tačno po §7 (sva stanja, Reduce motion,
1080×2400 varijante, JSON s tokenima, strings_en i decisions, README).
```

## Povezano

- [[dizajn-sljedeci-talas]] · [[plan-build-22]] (B1, B2, B10, B11, H6) · [[run-hud-v2-cd-brief]] · [[run-pickups-cd-brief]]
- [[_index|← Produkcija]]
