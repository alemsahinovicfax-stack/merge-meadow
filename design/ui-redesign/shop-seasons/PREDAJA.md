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
- **Budžet ekrana (§ 9):** na listi se kreće samo kartica u fokusu (`L.focus`, sat `c.ct` ide samo dok je u fokusu);
  ostale stoje u kadru gdje su stale. `budgetCard()` drži ≤ 24 stvari u pokretu po kartici. Dok pop-up pokriva
  ekran (`SH.full`), lista je `visibility: hidden` i ne računa se. Bina se poslije izbora smiri za 1,1 s (nije petlja).
- `setSt` / `setAt` pišu stil i atribut samo kad se vrijednost promijeni — koristi ih u svemu što se zove po frejmu.
- Cvijeće u pop-upu: `homeFit()` = veličina kao Home (`FlowerCropTable` + `TIER_SCALE` + sjena); isječak ide
  kroz `object-view-box` (`?novb=1` = stari način, za poređenje).

## FPS mjerenje

```
python design/ui-redesign/shop-seasons/tools/bench.py --ab out/before/index.html --out-a bench/ab_before.json --out bench/after.json
python design/ui-redesign/shop-seasons/tools/bench.py --compare bench/ab_before.json bench/after.json
```

`out/before/` = zamrznuta kopija stranice prije optimizacije (gitignore) = commit 6344dd1 + bench stanja.
`bench/before.json` = prvo mjerenje (samo stara stranica); `bench/ab_before.json` + `bench/after.json` = konačno, naizmjenično.
`--ab` vrti staru i novu stranicu naizmjenično (isti run), jer druge sesije dijele mašinu.
`--css` / `--css-a` = dijagnostički CSS. `window.__ssBudget()` u stranici: stvari u pokretu po kartici, pop-up, vrijeme gradnje.

