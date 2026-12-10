---
type: produkcija
status: zatvoreno
milestone: M8
tags: [plan, home, art, daily-gift]
povezano:
  - plan-fix-tel-7
ai_sažetak: "FIX-TEL-7d: novi izgled dnevnog sanduka na kartici Gift — pravi sanduk (SVG u stilu igre) u tri stanja: spreman (zatvoren, mašna, iskrica), uzet (otvoren, prazan, prigušen), zaključan (tutorijal, katanac). Samo izgled; nagrada i tok ostaju."
---

# 7d — novi izgled dnevnog sanduka

> Roditelj: [[plan-fix-tel-7|plan-fix-tel-7]]

## Stanje

`HomeGiftCard` (180 × 180, krem kartica) crta lavandin kvadrat 84 s dvije krem trake i natpis „Gift"; roza tačka dok poklon čeka. Ne liči na sanduk i ista je slika u sva tri stanja.

## Odluka (samo izgled, vlasnik: „redizajn izgleda chesta samo")

1. **SVG sanduk u stilu igre** (ink obrub #2D3436 4 px, ravne boje, svijetli odsjaj kao sanduci Level Patha), generisan skriptom u `scripts/art/` (ponovljivo), u `assets/home/`:
   - `daily_chest_ready.svg` — zatvoren, lavanda tijelo, zlatni okov, krem mašna preko poklopca, mala iskrica;
   - `daily_chest_open.svg` — otvoren, prazan, prigušene boje (uzet danas);
   - `daily_chest_locked.svg` — zatvoren s malim katancem (dok traje tutorijal).
2. **Kartica** crta sanduk ~108 px umjesto kvadrata 84; natpis „Gift" ostaje (ili „Daily" ako stane bolje — ne mijenjati bez razloga); roza tačka ostaje.
3. **Spreman sanduk** se blago njiše (jedan tween, ±4°, 2,4 s) — s Reduce motion stoji (`UiMotion.idle_loops()`).
4. Fallback: ako tekstura nije učitana, stari crtež.
5. Uvoz: `godot-import.ps1`, commitati `*.import` (pravilo C2+).

## Test

- `daily_chest_look_smoke`: tri stanja biraju tri teksture; teksture postoje u exportu (`ResourceLoader.exists`); Reduce motion → rotacija 0 cijelo vrijeme; tap i dalje otvara poklon.
- Slike kartice u tri stanja + polje.
