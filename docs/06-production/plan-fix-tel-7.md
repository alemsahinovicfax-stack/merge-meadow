---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, home, ux, ekonomija, polje]
povezano:
  - plan-fix-tel-7a-home-prostor
  - plan-fix-tel-7b-back-dugme
  - plan-fix-tel-7c-cvijece-polje
  - plan-fix-tel-7d-daily-chest
  - plan-fix-tel-6
  - CHECKPOINT
ai_sažetak: "FIX-TEL-7 glavni plan (2026-12-09): Home redizajn u četiri pod-plana — prazan prostor ispod kartica sezona na visokim telefonima, jasnije dugme umjesto „★3 + Back", interaktivno cvijeće na polju (analiza 13 mjesta po sezoni + berba vezana za runove, ne za sat), novi izgled dnevnog sanduka. Paralelno: 7a+7b i 7d podagenti, 7c glavna sesija."
---

# FIX-TEL-7 — Home redizajn (glavni plan)

> Roditelj: [[06-production/_index|06-production]] · Prethodni krug: [[plan-fix-tel-6|plan-fix-tel-6]] · 2026-12-09
> Zahtjev vlasnika: „ponovo napravi plan za kreiranje više planova, možeš raditi u više sesija i podagenata u isto vrijeme … ne štedi vrijeme i tokene." Slike stanja prije: `home_v4_capture.gd`.

## Prijave i šta je nađeno

| # | Prijava | Nalaz | Pod-plan |
|---|---------|-------|----------|
| 1 | Na Homeu (Journey / Themes) ispod kartica do Play puno praznog prostora | Kartica sezone ima fiksnu visinu 1160 px (`UiHomeV3.CARD_RECT`), a Play i tačkice se na visokom telefonu spuštaju za razliku visine. Na 20:9 to je ~480 px praznog | [[plan-fix-tel-7a-home-prostor\|7a]] |
| 2 | Dugme „disk s ★3 cvijetom + ‹ Back" nije intuitivno | Na tuđoj sezoni Play prelazi u mod „back": vraća karusel na aktivnu sezonu, a disk pokazuje ★3 aktivne sezone. Novi igrač ne zna šta je disk ni gdje „Back" vodi | [[plan-fix-tel-7b-back-dugme\|7b]] |
| 3 | Cvijeće na polju treba biti interaktivno (testeri ga tapkaju) | Polje svake sezone: 13 mjesta, ujednačeno u svih 8 sezona (2 mjesta × 5 vrsta + 3 za ★3 vrstu), prag 1 — mjesto izraste čim je vrsta jednom uzgojena do ★3. Tap ne radi ništa | [[plan-fix-tel-7c-cvijece-polje\|7c]] |
| 4 | Daily chest — samo novi izgled sanduka | Kartica „Gift" crta lavandin kvadrat s krem trakama (`home_gift_card.gd`) — ne liči na sanduk | [[plan-fix-tel-7d-daily-chest\|7d]] |

## Ko radi šta (paralelno)

Izmjene prošla dva kruga (build 15, 16) nisu commitane, pa nova sesija u vlastitom worktreeu ne bi imala taj kod. Zato paralelni rad ide preko **podagenata u istom checkoutu**, na fajlovima koji se ne preklapaju:

| Radnik | Pod-plan | Fajlovi (samo oni) |
|--------|----------|--------------------|
| Podagent A | 7a + 7b | `season_stage.gd`, `home_v3_*.gd`, `ui_home_v3.gd`, `ui_stage.gd` (po potrebi) |
| Podagent B | 7d | `home_gift_card.gd`, nova SVG art u `assets/home/`, generator u `scripts/art/` |
| Glavna sesija | 7c, integracija, testovi, kapija, docs | `season_field*.gd`, novi domen berbe, `game_state.gd`, `ui_home_field.gd`, testovi, `docs/` |

Pravila za podagente: bez `docs/`, bez `release-check`, bez `smoke-all`; vlastiti APPDATA slot za testove; `godot-import.ps1` samo kad dodaju novi asset ili `class_name` i to jave.

## Gotovo kad

- Svaki pod-plan ima test i slike prije / poslije (16:9 i 20:9, s izrezom kamere).
- Puni `smoke-all`, GUT, `release-check.ps1` → `RELEASE OK`, version code 17.
- Izvještaj `telefon-playtest-1209-izvjestaj.md`; `scope-i-granice.md`, `changelog.md`, CHECKPOINT.
