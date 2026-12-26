# Shop · Seasons mockup — stanje

> 2026-12-26: **gotovo**, čeka odobrenje vlasnika. Spec: `spec.md`. Kratko za vlasnika:
> `docs/04-experience/ui-redesign/shop-seasons.md`.

## Kako ponovo napraviti

Iz korijena repoa (treba UI kit u `design/ui-redesign/kit/` s grane `claude/ui-kit-f5144a` i ui-art
`design/ui-redesign/art/` s grane `claude/ui-art-0421fe` — art samo za `build_data.py`):

```
python design/ui-redesign/shop-seasons/tools/build_data.py          # data.js + art_data.js + flower_bg_data.js
python design/ui-redesign/shop-seasons/tools/capture.py --png --video --frames <temp folder>
python design/ui-redesign/kit/cdp.py --close
```

## Važno za rad na stranici

- Sve je funkcija `MM.now()`; akcije idu kroz `at(T, fn)`. Zamrznut kadar (`?t=`) odvrti liniju vremena
  u koracima 1/24 s (inače bi Pip i lista „preskočili" između skriptovanih događaja).
- Svaki sloj kartice je svoj `<svg>`. `will-change` je namjerno isključen: u headless Edgeu (softversko
  crtanje) kompozitni slojevi usporavaju 10×.
- Video se snima na 720 širine (DSF 1,78) — oko 1 s po kadru; 1080 je 2–5 s i znao je zastati.
- `art_data.js` nosi svu ui-art umjetnost kartica, `flower_bg_data.js` pozadine cvijeta (art/flower_bg, 74b7e8a);
  stranica ne čita `design/ui-redesign/art/`.
- Kit v1 (73715d1): `capture.py` drži zakup Edgea (`cdp.acquire/release`), pa tuđi `--close` ne gasi Edge usred rendera.
