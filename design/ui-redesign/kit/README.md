# Merge Meadow · UI kit (v1)

Zajednički kit za mockupe redizajna (Shop: sezone, izgledi, boosteri; Journal; ostalo).
Sve se crta iz **pravih podataka igre**: Pip i Muncher iz rig JSON-a i SVG dijelova, cvijeće iz
SVG-ova sezona, boje iz `seasons_kit.json` + `art/palettes.json`, font Nunito iz igre.

- Pravila izgleda (zašto i kako): `docs/04-experience/ui-redesign/vizuelni-jezik.md`
- Primjeri svih komponenti: `demo.html` (stanja niže), Pip/cvijeće: `index.html`
- Galerija svih rendera (sve grane koje su spojene): `gallery.html`

## Pravila koja kit čuva (ne zaobilazi ih u mockupima)

| Pravilo | Kako kit to radi |
|---|---|
| **Pillar 2 — Fair F2P** | Nema odbrojavanja, tajmera, „samo danas", lažnih popusta. Potvrda kupovine se tiho vraća poslije 3 s, bez brojača na ekranu. „Need N more coins" samo kaže koliko fali — ne nudi IAP. |
| **Dodir ≥ 48 dp** | `--touch: 48px`; dugmad 52 / 48 (`is-sm`), tabovi 48–50, X na sheetu 48. 1 CSS px = 1 dp. |
| **Bez fiksne visine** | Ekran je flex kolona: hub → stranica (`flex:1`) → nav. Ništa se ne mjeri od 1920/2400. Toast se postavlja iznad izmjerene nav trake. Testiraj `-r all`. |
| **Tekst ≥ 13 px** | `--fs-small: 13px` je minimum u igri (izuzetak su samo referentne stranice kita). |
| **Reduce motion** | `?rm=1` ili sistemska postavka → petlje stoje, ulazi su kratki fade, nema praska čestica; Pip drži pozu. |
| **Rijetkost = boja + oblik** | krug (r1 plava) · romb (r2 ljubičasta) · šestougao s fasetom (r3 zlatna). Tier se nikad ne boji. |

## Brzi start

```html
<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<link rel="stylesheet" href="../kit/tokens.css">
<link rel="stylesheet" href="../kit/phone.css">
<link rel="stylesheet" href="../kit/components.css">
</head><body>
<script src="../kit/gen/pip_data.js"></script>     <!-- Pip + Muncher (rig, animacije, SVG dijelovi) -->
<script src="../kit/gen/ui_data.js"></script>      <!-- sezone, kozmetika, ikone -->
<script src="../kit/gen/flower_data.js"></script>  <!-- cvijeće t1–t3 -->
<script src="../kit/kit.js"></script>
<script src="../kit/phone.js"></script>
<script src="../kit/pip.js"></script>
<script src="../kit/flowers.js"></script>
<script src="../kit/particles.js"></script>
<script src="../kit/components.js"></script>
<script>
  const ui = MM.ui;
  MM.state("looks", () => {
    const ph = MM.phone.mount({ tab: "shop", coins: 8641, season: "country_bloom" });
    const tabs = ui.tabs({ items: [{ id: "seasons", label: "Seasons" }, { id: "looks", label: "Looks" }, { id: "boosters", label: "Boosters" }], active: "looks" });
    ph.page.appendChild(tabs);
    const card = ui.card({
      title: "Pip Blossom", mediaH: 150,
      media: (m) => { ui.scene(m, "country_bloom"); new MM.Pip({ parent: m, size: 130, skin: "blossom", view: "three_q" }); },
      corners: { tl: ui.tag("new") },
      action: ui.buy({ price: 2500, mode: "confirm", phone: ph, skin: "blossom", wearable: true }),
    });
    ph.page.appendChild(ui.list({ sections: [{ title: "Pip", icon: "ui/chrome/icon_flower", count: "2 of 9", items: [card] }] }));
  });
  MM.boot("looks");
</script>
</body></html>
```

Mockupi idu u svoj folder pored kita (`design/ui-redesign/shop-looks/looks.html` …) i uključuju kit
relativno (`../kit/...`). Svaki ekran/varijanta je jedno **stanje** (`MM.state`), da ga render.py može
snimiti po imenu.

### Pregled uživo

`file://` radi direktno u Edgeu/Chromeu (dupli klik na HTML; `?state=cards` u adresi).
Ako preglednik ne učita lokalne skripte (npr. ugrađeni pregled u aplikaciji), posluži folder:

```
cd design/ui-redesign
python -m http.server 8765 --bind 127.0.0.1
# http://127.0.0.1:8765/kit/demo.html?state=buy-confirm
```

## Render u PNG / video

```
python design/ui-redesign/kit/render.py demo.html -s cards                # PNG 1080×2400 (20:9)
python design/ui-redesign/kit/render.py demo.html -s cards -r 16x9        # PNG 1080×1920
python design/ui-redesign/kit/render.py demo.html -s cards -r all         # 20:9 + 16:9
python design/ui-redesign/kit/render.py demo.html -s cards --rm --t 1.2   # Reduce motion, kadar u 1.2 s
python design/ui-redesign/kit/render.py demo.html -s ALL                  # sva stanja stranice
python design/ui-redesign/kit/render.py demo.html -s buy-confirm --seq 3.2          # frejmovi + MP4 + GIF + poster
python design/ui-redesign/kit/render.py ../shop-looks/looks.html -s list --q "season=ember_fen&skin=frost"
python design/ui-redesign/kit/render.py --jobs jobs.json --close          # više poslova, pa ugasi Edge
python design/ui-redesign/kit/cdp.py --close                              # ugasi pozadinski Edge
python design/ui-redesign/kit/cdp.py --status
```

- Izlaz: `<folder stranice>/out/<ime-stranice>/<stanje>[_16x9][_rm][_t1.2].png`.
  `--seq N`: `<stanje>.mp4` (h264), `<stanje>.gif` (≤ 15 fps, 360 px), `<stanje>_poster.png`
  (zadnji kadar = gotovo stanje). Frejmovi su u `out/**/frames/` (gitignore).
- Omjeri: `20x9` (2400, default), `16x9` (1920), `21x9`, `19.5x9`, `18x9`, `all` = 20x9 + 16x9.
- Kako radi: `cdp.py` drži **jedan** headless Edge (prvi start ~35 s, poslije odmah), viewport
  405×H CSS px na DSF 2.667 = 1080 px širine. Stranica se učita jednom, pa `MM.seek(t)` po kadru.
- **Dijeljeni Edge:** sve sesije koriste isti (`%TEMP%\mm_ui_kit_edge.json`). Svaki render otvara
  tab u **svom prozoru** (tab u zajedničkom prozoru bi postao skriven i stao), drži zakup dok radi,
  a `--close` / `cdp.py --close` gasi Edge tek kad ga niko drugi ne koristi (`--force` odmah).
- **RAM:** na kraju rada uvijek `--close` (ili `cdp.py --close`); ne pokreći više render procesa
  iz iste sesije paralelno.
- Poslije svakog rendera osvježi se galerija (`gallery_data.js`).
- Treba: Python 3.10+, Pillow, Microsoft Edge, ffmpeg u PATH-u (bez ffmpeg-a samo frejmovi).

### jobs.json

```json
[{"page": "demo.html", "state": "cards", "ratio": "20x9", "t": 1.2},
 {"page": "demo.html", "state": "buy-direct", "seq": 2.4, "fps": 24},
 {"page": "index.html", "state": "flowers", "q": "season=ember_fen", "t": 1.0, "out": "out/index/flowers_ember_fen.png"}]
```

Polja: `page`, `state`, `ratio`, `t`, `q`, `rm`, `seq`, `fps`, `t0`, `gif_w`, `out`.

## Galerija

`gallery.html` pokazuje sve PNG/MP4/GIF iz `design/ui-redesign/**/out/`, grupisano po oblasti
(prvi folder: `kit`, `shop-seasons`, `shop-looks`, `shop-boosters`, `journal`, …) i stranici.
Filteri: oblast, traži, omjer, samo video, bez Reduce motion, najnovije prvo. Klik = puni prikaz
(← → Esc). Filter je u adresi (`gallery.html#area=shop-looks`) pa se link može poslati.

`gallery_data.js` piše `python design/ui-redesign/kit/gallery.py` (render.py ga zove sam).
Fajl je generisan i gitignorisan: poslije spajanja grana pokreni `gallery.py` jednom.

## URL parametri

| Param | Značenje |
|---|---|
| `state` | stanje stranice (`MM.state` ime) |
| `t` | zamrzni vrijeme na t sekundi (render; sve je funkcija vremena) |
| `rm=1` | Reduce motion |
| `ratio` | `20x9` · `16x9` · `21x9` · `19.5x9` · `18x9` |
| `cutout=1` | izrez kamere (safe area 26 / 14); igra je immersive pa je default 0 |
| `season` | sezona (`country_bloom`, `frost_orchard`, `lantern_meadow`, `amber_canopy`, `moonlit_warren`, `coral_tide`, `starfall_glade`, `ember_fen`) |
| `skin` | Pip skin (`classic`, `blossom`, `frost`, …; vidi `MM.Pip.skins()`) |
| `chrome=0` | bez hub zaglavlja i nav trake |
| `render=1` | bez stola i okvira telefona (render.py ga dodaje) |
| `list=1` | samo učitaj, ne pokreći stanje (render.py `-s ALL`) |

## Fajlovi

| Fajl | Šta je |
|---|---|
| `tokens.css` | boje, sezone (`[data-season]`), rijetkost, tipografija, razmaci, radijusi, sjene, trajanja |
| `phone.css` / `phone.js` | telefon 1080×H, hub zaglavlje (coini, sjemenke, cvijeće, postavke), donja nav |
| `components.css` / `components.js` | `MM.ui.*`: kartica, red, disk, dugmad, kupovina, cijena, oznake, tabovi, lista, sheet, pop-up, toast, coini koji lete, scena sezone, ukrasi |
| `pip.js` | `MM.Pip` / `MM.Muncher`: rig iz igre, animacije, skinovi, hod, tap reakcije |
| `flowers.js` | `MM.Flower`: cvijet po sezoni i tieru, rast i njihanje kao na Home polju |
| `particles.js` | `MM.Particles`: 10 preseta ambijenta + prasak (coini, iskre, latice) |
| `kit.js` | vrijeme, stanja, boot, učitavanje, ikone, recolor, `MM.timeline`, `MM.seek` |
| `render.py` / `cdp.py` | render u PNG/MP4/GIF preko jednog headless Edgea |
| `gallery.py` / `gallery.html` | galerija rendera |
| `build_data.py` | `gen/*.js` iz `game/data` + `game/assets` (pokreni kad se promijeni rig, skin, katalog ili SVG) |
| `demo.html` / `index.html` | primjeri (stanja niže) |
| `fonts/` | Nunito Variable (OFL) iz igre |

### Stanja primjera

- `demo.html`: `overview` (sva dugmad, cijene, oznake, diskovi, rijetkost, redovi) · `cards`
  (tabovi + lista sa sekcijama) · `list-scroll` (sticky zaglavlje sekcije) · `buy-direct` ·
  `buy-confirm` · `buy-short` · `sheet` (`&close=1.4` zatvara) · `pop` · `particles` · `seasons` ·
  `tokens` · `stage` (Pip hoda, Muncher spava, tap reakcije)
- `index.html`: `phone` · `pip-skins` (9 skinova) · `pip-actions` (idle, mahanje, skok, tap, hod) ·
  `flowers` (`&season=` roster t1–t3, t3 raste)

## API

### Vrijeme, stanja, render (`kit.js`)

- `MM.state(name, fn)` registruje stanje; `MM.boot(default)` pokrene `?state=` ili default.
- `MM.now()` — vrijeme u s; zamrznuto na `?t=`. **Sve animacije su funkcija `MM.now()`** (Pip,
  cvijeće, čestice, coini) pa je svaki kadar ponovljiv. CSS animacije zamrzava `MM.freezeCss`.
- `MM.onFrame(fn(now))` → odjava; `MM.timeline([[t, fn], ...])` — događaj se izvrši jednom kad
  vrijeme pređe t (radi i uživo i u renderu, i kad se seek skače unazad-naprijed).
- `MM.seek(t)` (render.py ga zove po kadru), `MM.wait(promise)` — boot čeka i to prije „ready".
- Pomoćnici: `MM.el(tag, cls, parent, html)`, `MM.svgEl`, `MM.icon("ui/chrome/icon_coin")`,
  `MM.iconUrl`, `MM.recolor(svg, {"#hex": "#hex"})`, `MM.svgText(resPath)`, `MM.fmt(8641)` → `8,641`,
  `MM.rng(seed)`, `MM.godotEase(x, c)`, `MM.param/num`, `MM.reduceMotion`, `MM.frozen`.

### `at` — kada počinje animacija komponente

Komponente s ulazom (`tag`, `sheet`, `pop`, `toast`, `buy`, `coinFly`, `Particles.burst`) primaju
`at` u sekundama. Bez `at`, u statičnom renderu, komponenta je odmah **smirena** (nema prvog kadra
ulaza); uživo se ulaz pušta na klik. Za video: postavi `at` (ili `MM.timeline`) pa snimi `--seq`.

Vlastiti CSS u mockupu: `MM.freezeCss(t)` postavlja svim CSS animacijama `currentTime = t`, mjereno
od **početka dokumenta**. Element koji nastaje kasnije (npr. u `MM.timeline` na 0,5 s) mora imati
`animation-delay: var(--at)` i `--at: 0.5s` (kao komponente kita), inače mu se animacija vidi već
odmotana. Druga opcija: animiraj iz JS-a na `MM.onFrame(now)`.

### Telefon (`phone.js`)

```js
const ph = MM.phone.mount({ tab: "shop", coins: 8641, seeds: 70, flowers: 12, badges: { journal: 2 },
                           season: "country_bloom", ratio: "20x9", cutout: false, chrome: true });
ph.page    // flex:1 stranica između zaglavlja i nav trake (ovdje ide sadržaj)
ph.layer   // sloj za sheet / pop-up / toast / coine
ph.setCoins(6141, { pop: true }); ph.coinChip; ph.nav; ph.header; ph.season
```

Tabovi nav trake: `shop`, `journal`, `home`, `camp`, `arena`.

### Komponente (`MM.ui`, `components.js`)

| Poziv | Opcije |
|---|---|
| `ui.button({label, icon, variant, size, wide, onClick})` | variant: `primary` (peach) · `coin` (zlatno) · `confirm` (mint) · `money` (lavanda, pravi novac) · `subtle` · `short` · `owned` · `wearing`; `size:"sm"` = 48 |
| `ui.price(n, {short, sm})` | coin + broj; `short` = crvenkasto kad nema dovoljno |
| `ui.tag(kind, text, {at, skin})` | `new` · `special` · `owned` · `wearing` (glava Pipa u skinu) · `free` · `locked` |
| `ui.badge(n)` · `ui.rarityMark(r, size)` | brojčić; oblik rijetkosti 1–3 |
| `ui.disc({flower, tier, rarity, d, mark, empty})` | okrugli disk s cvijetom (album, nagrade) |
| `ui.card({title, sub, media, mediaH, corners, lead, action, rarity, yours, locked})` | `media`: element ili `fn(mediaEl)`; `corners: {tl, tr, bl, br}` elementi; `yours` = krem „tvoje" |
| `ui.row({title, sub, icon, iconEl, action, rarity, locked})` | kompaktni red (boosteri, liste) |
| `ui.buy({price, coins, mode, state, phone, skin, wearable, at, toast})` | `mode`: `direct` · `confirm`; `state`: `idle` `confirm` `busy` `bought` `owned` `wear` `wearing` `short` `shake`; `wrap.setState(s, at)` |
| `ui.tabs({items:[{id,label,icon,badge}], active, plain, onChange})` | tenda (mint/krem pruge, valoviti rub); `plain` bez tende; `bar.set(id)` |
| `ui.list({sections:[{title, icon, count, ribbon, season, items}], scroll})` | skrol lista, sticky zaglavlja sekcija |
| `ui.sectionHead({title, icon, count, ribbon})` | zaglavlje sekcije sa ukrasnom linijom |
| `ui.sheet(phone, {title, body(fn), at, closeAt})` | donji panel; vraća `{veil, panel, body, close(at)}` |
| `ui.pop(phone, {...})` | pop-up u sredini, isto |
| `ui.toast(phone, text, {icon, at})` | 1.6 s, iznad nav trake |
| `ui.coinFly(phone, fromEl, {n, at, spend})` | coini lete u chip (zarada) ili iz chipa u dugme (`spend`), broj se odbrojava |
| `ui.scene(el, seasonId, {art, flowers, particles, hills})` | pozadina sezone: nebo, sunce/mjesec, brda, cvijeće iz rostera, čestice; `art:true` koristi `../art/season_cards/<id>/card.svg` ako postoji |
| `ui.orn("sprig" \| "rule", {w, h})` | grančica u bojama sezone; tanka linija |

Tok kupovine (`ui.buy`):

```
direct:  idle ─tap→ busy 0.5 s → bought (pop) + coini + toast → owned / wear
confirm: idle ─tap→ confirm „Buy · 2,500 ✓" ─tap→ busy → bought → owned / wear
         bez drugog tapa 3 s → tiho nazad na idle (nema brojača — Pillar 2)
short:   drhtaj 0.32 s + „Need 859 more coins" (bez IAP ponude)
```

### Pip i Muncher (`pip.js`)

```js
const pip = new MM.Pip({ parent, size: 150, skin: "blossom", view: "front" | "three_q" | "side" | "back" | "top",
                         loop: "idle", interactive: true, position: "absolute" });
pip.setLoop("idle"); pip.play("greet", { at: 0.4 });   // greet = mahanje, binky = skok, admire, tap_*
pip.expression("happy"); pip.setSkin("frost"); pip.tapReact();
pip.walk({ x0: 60, x1: 340, speed: 70, turnPause: 0.6 });   // bočno, hop petlja
MM.Pip.skins(); MM.Pip.anims(); MM.Pip.headIcon("blossom")   // glava za HUD / oznake
const m = new MM.Muncher({ parent, size: 120, loop: "m_sleep_spot" });  m.walk({...})
```

Rig, z-redoslijed, easing i skin pravila su isti kao `UiPip` u igri (podaci iz
`game/data/pip/*.json`, `game/data/muncher/*.json`). Reduce motion: samo zamjene kadrova, petlje stoje.

### Cvijeće (`flowers.js`)

```js
const f = new MM.Flower({ parent, id: "tulip", tier: 3, size: 64, sway: true, index: 2 });
f.grow({ at: 0.3 });   // 0 → 1.12 → 1 za 0.42 s (UiSeasons.GROW)
f.setTier(2); MM.Flower.url("tulip", 3); MM.Flower.list("ember_fen"); MM.Flower.season("coral_tide")
```

### Čestice (`particles.js`)

```js
new MM.Particles({ parent: sceneEl, preset: "petals", n: 18, seed: 3, alpha: 1 });
MM.Particles.presets   // petals, leaves, snow, sparkle, fireflies, waves, meteors, moon, embers, lanterns
MM.Particles.forSeason("frost_orchard")  // → "snow"
MM.Particles.burst({ parent, x, y, at, kind: "sparkle" | "petals" | "coins", n: 12 });
```

Najviše 24 čestice po sloju; sve je funkcija vremena (determinističko). Reduce motion: čestice
stoje na pola prozirnosti, nema meteora ni praska.

## Sezone i art kartice

Boje sezone su CSS varijable pod `[data-season="..."]` (`--s-sky-1..4`, `--s-ground`, `--s-accent`,
`--s-glow`, `--s-petal`, `--s-leaf`, …), usklađene s `design/ui-redesign/art/palettes.json`
(grana `claude/ui-art-0421fe`). Kad je ta grana spojena, `ui.scene(..., {art: true})` pokazuje
pravu art karticu iz `../art/season_cards/<id>/card.svg`; bez nje kit nacrta svoju scenu iz istih
boja, pa mockup radi i prije spajanja.

## Podaci iz igre

`python design/ui-redesign/kit/build_data.py` ponovo generiše `gen/pip_data.js`,
`gen/flower_data.js` i `gen/ui_data.js` iz `game/data` i `game/assets` (čisti SVG metapodatke,
~1.6 MB ukupno). Font Nunito je u `fonts/`.
