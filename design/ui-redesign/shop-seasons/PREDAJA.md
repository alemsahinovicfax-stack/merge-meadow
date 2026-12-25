# Shop · Seasons mockup — predaja (nije gotovo)

> 2026-12-25. Sesija je stala na limitu. Gotov je samo podatkovni dio. Prototip, PNG-ovi, video i spec još ne postoje.

## Šta je gotovo

- `tools/build_data.py` → `data.js` (8 sezona + Rainpetal Hollow kao „soon"; paleta, recepti field/shop/camp, ambijent, spotovi, roster, boje cvijeća) i `vendor/kit_render.js` (renderer iz `design_handoff_seasons/design/seasons_kit.js` kao obična skripta, `window.SK`: `buildScene`, `ambientLayers`, `ambientAt`, `SHAPES` …). Prije upotrebe: `Object.assign(SK.SHAPES, MM_DATA.shapes)`.
- `tools/flower_colors.py` → `tools/flower_colors.json`: boje cvijeta po površini piksela (Edge headless). Glow Wisteria i Golden Oak Bloom uzimaju boju iz fill-ova (površina hvata koru).
- Pokretanje iz korijena repoa: `python design/ui-redesign/shop-seasons/tools/flower_colors.py`, pa `python design/ui-redesign/shop-seasons/tools/build_data.py`.

## Odluke do sada

- **Scena kartice:** isječak pravog Home polja (`field` recept na 1024 × 1550, prozor visine kartice, pomak oko y 330). Radi za svih 8 sezona i izgleda kao Home. `shop`/`camp` recepti postoje samo za neke sezone (Country Bloom nema nijedan). Pomak po sezoni treba provjeriti okom.
- **Visina kartice:** (visina liste − 28 − 28 − 2 × 20) / 3. Lista počinje na 312 (header 140 + tende 172), footer 144. Na 2400 je kartica 616, na 1920 je 456. Skrol se lijepi po kartici, uvijek su vidljive tri cijele kartice.
- **Chrome (iz snimka):** header `#2A2233` (0–140), pilule `#1F1926`, zupčanik `#3F3746`, tende mint `#A8E6CF` / krem, stranica `#FBEDD7`, footer `#2A2233`, aktivni tab `#FFB88C`.
- **Stanja dugmeta** (kao danas, `ui_coin_price.gd`): buy zlatno `#FFD56B` · short `#F1EAE0` (rub ink 35 %) · confirm ink fill, zlatan tekst, ikonica check, traka 3 s · buying mint s prstenom 0,6 s · owned/play peach „Open on Home".
- **Besplatne sezone** (`seasons.gd`): traže prethodnu besplatnu + coine + ★3 cvijeće prethodne sezone; otključavanje troši oboje i odmah aktivira sezonu. Stanja: chain („Unlock X first"), progress (dvije trake), ready (dugme Unlock, dva tapa).
- **Redoslijed liste** (prijedlog, pitanje za vlasnika): računa se pri ulasku u Shop, ne mijenja se usred posjete. Prvo premium koje nije tvoje, pa sljedeća besplatna, pa zaključani lanac, pa tvoje (aktivna prva), pa „Coming soon".
- **Rijetkost:** Common `#3F86D1` tačka · Rare `#8A56D6` romb · Epic `#E0A21C` kristal (build 24).
- **Pip:** `design_handoff_pip/design/pip_art.js`, `pip_runtime.js`, `pip_anim.js` rade samostalno. `Pip.create(el, {view, size:190, still:true})` pa ručno `inst.tick(dt)` (deterministično za snimke). Tap: `tap_giggle → tap_hop → tap_huff → tap_flop`. Hodanje: `hop` u pogledu `side`. Kod cvijeta: `sniff` ili `admire`. Klipovi sezone su u `PipBehaviors.field.season.by_season`.
- **Snimanje:** Node 24 (ima WebSocket) + Edge headless s `--remote-debugging-port`, svaki kadar `__advance(1/30)` + `Page.captureScreenshot`, pa ffmpeg (`ffmpeg` 9 je instaliran). Python nema playwright ni websocket.

## Šta ostaje

1. `index.html` + `app.js` + `style.css`: telefon u dizajn-pikselima 1080 × H, skaliran CSS-om; `?shot=1&h=1920&scn=…`. Animacije kartica po sezoni (talasi, padalice, faze mjeseca, žar, fenjeri, inje i pahulje, lišće, latice, kiša za Rainpetal). Pop-up se širi iz kartice (clip-path), polje sa spotovima koje raste t1 → t3, Pip, ladica s cvijećem i tierovima, pozadina se boji po izabranom cvijetu, kupovina.
2. PNG-ovi (oko 30, 1080 × 2400, lista i na 1920), optimizovani ispod 40 MB.
3. Video ≤ 20 s (< 5 MB) + mali GIF.
4. `spec.md` i `docs/04-experience/ui-redesign/shop-seasons.md`.
