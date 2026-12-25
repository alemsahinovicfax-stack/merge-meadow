# Merge Meadow · UI kit (v0)

Zajednički kit za mockupe redizajna (Shop: sezone, izgledi, boosteri; Journal).
Pravila izgleda: `docs/04-experience/ui-redesign/vizuelni-jezik.md` (dolazi u v1).

## Brzi start

```html
<link rel="stylesheet" href="../kit/tokens.css">
<link rel="stylesheet" href="../kit/phone.css">
<link rel="stylesheet" href="../kit/components.css">
<script src="../kit/gen/pip_data.js"></script>     <!-- Pip + Muncher (rig, animacije, SVG dijelovi) -->
<script src="../kit/gen/ui_data.js"></script>      <!-- sezone, kozmetika, ikone -->
<script src="../kit/gen/flower_data.js"></script>  <!-- cvijeće t1–t3 -->
<script src="../kit/kit.js"></script>
<script src="../kit/phone.js"></script>
<script src="../kit/pip.js"></script>
<script>
  MM.state("lista", () => {
    const ph = MM.phone.mount({ tab: "shop", coins: 8641 });
    new MM.Pip({ parent: ph.page, size: 180, skin: "blossom", interactive: true });
  });
  MM.boot("lista");
</script>
```

Pregled u pregledniku: lokalni server iz `design/ui-redesign/`
(`python -m http.server 8765 --bind 127.0.0.1`, pa `http://127.0.0.1:8765/kit/index.html?state=pip-skins`).
Direktno `file://` radi u Edgeu/Chromeu.

## Render u PNG / video

```
python design/ui-redesign/kit/render.py moja.html -s lista              # 1080×2400 PNG
python design/ui-redesign/kit/render.py moja.html -s lista -r 16x9      # 1080×1920
python design/ui-redesign/kit/render.py moja.html -s lista --seq 3      # frejmovi + MP4 + GIF
python design/ui-redesign/kit/cdp.py --close                            # ugasi pozadinski Edge
```

URL parametri: `state`, `t` (zamrzni vrijeme), `rm=1` (Reduce motion), `ratio`, `season`, `skin`, `chrome=0`, `cutout=1`.

## Podaci iz igre

`python design/ui-redesign/kit/build_data.py` ponovo generiše `gen/*.js` iz `game/data` i
`game/assets` (pokreni kad se promijeni rig, skin, katalog ili SVG). Font Nunito je u `fonts/`.
