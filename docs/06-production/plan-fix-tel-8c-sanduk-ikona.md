---
type: produkcija
status: zatvoreno
milestone: M8
tags: [produkcija, plan, home, daily-chest, art]
povezano:
  - plan-fix-tel-8
  - plan-fix-tel-7d-daily-chest
ai_sažetak: "FIX-TEL-8c: pločica „Gift“ na polju (koja se klikće) i dalje liči na staru lavanda kutiju — novi crtež pravog sanduka, jasno drugačiji od starog, ista porodica u kartici i u popupu poslije klika."
---

# FIX-TEL-8c — Ikona dnevnog sanduka (pločica koja se klikće)

> Roditelj: [[plan-fix-tel-8|FIX-TEL-8]] · prethodni: [[plan-fix-tel-7d-daily-chest|7d]] · 2026-12-09

## Prijava

„Nisi mi dodao update izgleda na ikoni koja se klikće za daily chest, već samo kada se već klikne.“

## Nalaz

7d je zamijenio crtež u `HomeGiftCard` (`assets/home/daily_chest_{ready,open,locked}.svg`), ali stanje **spreman** je lavanda poklon-kutija s mašnom (`fix-tel-7-slike/sanduk_stanja.png`) — skoro isto kao stari fallback (lavanda kvadrat s krem trakama). Igrač vidi pločicu u stanju „spreman“ i ne primijeti razliku; tek „uzet“ (otvoren sanduk) izgleda novo. Dakle: izgled pločice koja se klikće nije dovoljno promijenjen, i tri stanja nisu ista porodica (kutija vs sanduk).

## Rješenje

1. Novi crtež **pravog sanduka** (drveni/zlatni okovi, zaobljen poklopac, cozy stil igre — debeli ink obrub #2D3436, ravne boje kao ostatak UI-ja) za sva tri stanja: **spreman** (zatvoren, sjaj/iskrice, roze tačka ostaje), **uzet** (otvoren, prazan, prigušen), **zaključan** (katanac). Generator `scripts/art/daily_chest_gen.py` → isti fajlovi (nove putanje nisu potrebne → `.import` ostaje, ali pokreni `godot-import.ps1` jer se sadržaj mijenja).
2. Pločica čita kao „sanduk“ i na 180 px i na telefonu (kontrast prema krem kartici; ne lavanda na lavandi).
3. Popup poslije klika (`main_menu.gd` `show_gift_claimed`): ako crta svoj sanduk / poklon glif, neka koristi istu teksturu — **ali main_menu.gd je fajl 8e**; ako treba izmjena tamo, javi glavnoj sesiji tačne linije umjesto da je praviš.
4. Provjera na pravom paketu: `phone-like-run` ili `daily_chest_capture.gd` iz exporta — slika sva tri stanja + polje.

## Fajlovi

`ui/home_gift_card.gd`, `assets/home/daily_chest_*.svg` (+ `.import`), `scripts/art/daily_chest_gen.py`, `dev/daily_chest_look_smoke.gd`, `dev/daily_chest_capture.gd`.

## Gotovo kad

`daily_chest_look_smoke` zelen; slike prije / poslije u `fix-tel-8-slike/` (pločica na polju, tri stanja).
