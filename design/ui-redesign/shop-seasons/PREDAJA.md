# Shop · Seasons mockup — stanje

> 2026-12-27: **faza 2 gotova** (pokret i zvuk po igri), čeka odobrenje vlasnika. Spec: `spec.md`.
> Kratko za vlasnika, tabela „usklađeno" po redovima i pitanja: `docs/04-experience/ui-redesign/shop-seasons.md`.

## Kako ponovo napraviti

Iz korijena repoa (treba UI kit v1.2 u `design/ui-redesign/kit/` s grane `claude/ui-kit-f5144a`, zvukove s
`claude/redesign-sfx-dc426e` i ui-art `design/ui-redesign/art/` s grane `claude/ui-art-0421fe` — art samo za `build_data.py`):

```
python design/ui-redesign/kit/build_data.py --only audio           # kit gen/audio_data.js (poslije novog zvuka)
python design/ui-redesign/shop-seasons/tools/build_data.py          # data.js + art_data.js + flower_bg_data.js
python design/ui-redesign/shop-seasons/tools/capture.py --png --video --frames <temp folder>
python design/ui-redesign/shop-seasons/tools/capture.py --audio     # samo zvučna traka na postojeće MP4
python design/ui-redesign/kit/cdp.py --close
```

Video dobija zvuk preko kit `render.add_audio`: zamrznuta stranica na kraju videa da `Sfx.log`, ffmpeg miješa WAV-ove.
`capture.py` provjeri ffprobe audio traku i vrh ≤ −1 dBFS (inače prekine). Ništa ne ide na zvučnike
(Edge `--mute-audio`, render je nijem, zvuk se samo zapisuje).

## Važno za rad na stranici

- Sve je funkcija `MM.now()`; akcije idu kroz `at(T, fn)`. Zamrznut kadar (`?t=`) odvrti liniju vremena
  u koracima 1/24 s (inače bi Pip i lista „preskočili" između skriptovanih događaja).
- Svaki sloj kartice je svoj `<svg>`. `will-change` je namjerno isključen: u headless Edgeu (softversko
  crtanje) kompozitni slojevi usporavaju 10×.
  Ali svaki sloj umjetnosti mora biti svoj kompozitni sloj: `.ss-art { transform: translateZ(0) }`.
  Faza 1 je to dobijala usput (paralaksa `translate3d`); kad je faza 2 ugasila paralaksu, lista je pala 25–45 %
  (čestice kartice u fokusu su preslikavale velike SVG pozadine). Provjera: `bench.py --css`.
- Video se snima na 720 širine (DSF 1,78) — oko 1 s po kadru; 1080 je 2–5 s i znao je zastati.
- `art_data.js` nosi svu ui-art umjetnost kartica, `flower_bg_data.js` pozadine cvijeta (art/flower_bg, 74b7e8a);
  stranica ne čita `design/ui-redesign/art/`.
- Kit (v1.2, b58d5a1): `capture.py` drži zakup Edgea (`cdp.acquire/release`), pa tuđi `--close` ne gasi Edge usred rendera.
- **Faza 2 — igra je uzor:** tokeni iz `MM.motion.T` (`TOK`), trajanja kroz `MOT.dur`, efekti kroz `MOT.fx()`
  (Reduce motion kao `UiMotion`). Zvuk: `sfx(id, at, opts)` → `Sfx.play`; u renderu i s `?mute=1` se samo zapisuje.
  Lista = `TouchScroller` (`TS` konstante, `startFling`, `bindList`); `window.__ssList` je za testove
  (`lastFling`, `lastUp`, `pos`, `step`). Varijante: `?snap=1`, `?amb=1`, `?parallax=1`.
- Sintetički pointer događaji (test) nemaju aktivan pointer: `setPointerCapture` je u `try`.
- `dragstart` je ugašen i slike imaju `-webkit-user-drag: none` — inače prevlačenje slike pojede sljedeće klikove.
- **Budžet ekrana (§ 9):** na listi se kreće samo kartica u fokusu (`L.focus`, sat `c.ct` ide samo dok je u fokusu);
  ostale stoje u kadru gdje su stale. `budgetCard()` drži ≤ 24 stvari u pokretu po kartici. Dok pop-up pokriva
  ekran (`SH.full`), lista je `visibility: hidden` i ne računa se. Bina je mirna (samo pretapanje 0,22 s).
- `setSt` / `setAt` pišu stil i atribut samo kad se vrijednost promijeni — koristi ih u svemu što se zove po frejmu.
- Cvijeće u pop-upu: `homeFit()` = veličina kao Home (`FlowerCropTable` + `TIER_SCALE` + sjena); isječak ide
  kroz `object-view-box` (`?novb=1` = stari način, za poređenje).

## FPS mjerenje

```
python design/ui-redesign/shop-seasons/tools/bench.py --ab out/before/index.html --out-a bench/ab_before.json --out bench/after.json
python design/ui-redesign/shop-seasons/tools/bench.py --compare bench/ab_before.json bench/after.json
```

`out/before/` = zamrznuta kopija stranice prije optimizacije (gitignore) = commit 6344dd1 + bench stanja.
`bench/before.json` = prvo mjerenje (samo stara stranica); `bench/ab_before.json` + `bench/after.json` = faza 1, naizmjenično.
Faza 2: `out/p1/` = stranica iz 05e9609 sa starim kitom v1 (gitignore); `bench/ab2_before_05e9609.json` +
`bench/ab2_after.json` = A/B faza 1 → faza 2.
`--ab` vrti staru i novu stranicu naizmjenično (isti run), jer druge sesije dijele mašinu.
`--css` / `--css-a` = dijagnostički CSS. `window.__ssBudget()` u stranici: stvari u pokretu po kartici, pop-up, vrijeme gradnje.

## Živa provjera (faza 2)

Skripta u scratchpadu sesije (`live2.py`): CDP miš i točkić, bez zamrzavanja, `?mute=1`. Provjerava inerciju
(počne, stane, bez lijepljenja), držan potez bez inercije, dodir zaustavlja inerciju, pritisak / `cancel_press`,
potvrdu i traku, „✓ Yours" + „−N" + skok coina, zvukove (`ui_tap` → tih drugi tap → `coins_spend`; `ui_denied`;
`field_open` + `bloom_step` ×2; `ui_tab` bez `bloom_step`; `ui_back` + `field_close`), mjehur i puls čipa,
pop-up isječak, Pip hod i tap, Esc. 2026-12-27: 40/40 OK.

## Živa provjera (krug 5)

`live_k5.py` (scratchpad, isti način kao `live2.py`) provjerava novo iz kruga 5:
- tabove: `ui_tab` prije puštanja, labela 0,97, palac `--pos`, napomena vidljiva, lista skrivena, sadržaj sa strane;
- tap na aktivni tab; promjena taba otkaže potvrdu kupovine;
- jedan toast;
- čip, tier i X: zvuk na dodir, radnja na puštanje, bez duplog zvuka;
- RM: tab bez pomaka.

2026-12-28: 29/29 OK. `live2.py` i `smoke2.py` (13 stanja) bez regresije.

Pazi: stranica taba mora dobiti `visibility: inherit`, ne `""`. Prazno vrati CSS `hidden`, pa stranica ostane nevidljiva.
