# Merge Meadow · UI kit (v1.3 — zajednički dodir: lista, sheet, toast, pritisak; v1.2 pokret i zvuk iz igre)

Zajednički kit za mockupe redizajna (Shop: sezone, izgledi, boosteri; Journal; ostalo).
Sve se crta iz **pravih podataka igre**: Pip i Muncher iz rig JSON-a i SVG dijelova, cvijeće iz
SVG-ova sezona, boje iz `seasons_kit.json` + `art/palettes.json`, font Nunito iz igre.

- Pravila izgleda (zašto i kako): `docs/04-experience/ui-redesign/vizuelni-jezik.md`
- Pokret i zvuk (igra je uzor; tabela s fajl:linijom, mapa zvukova, novi zvukovi):
  `docs/04-experience/ui-redesign/pokret-i-zvuk.md`
- Primjeri svih komponenti: `demo.html` (stanja niže), Pip/cvijeće: `index.html`,
  pokret + zvuk: `motion-demo.html` (`?log=1` pokaže svaki zvuk na ekranu)
- Galerija svih rendera (sve grane koje su spojene): `gallery.html`

## Pravila koja kit čuva (ne zaobilazi ih u mockupima)

| Pravilo | Kako kit to radi |
|---|---|
| **Pillar 2 — Fair F2P** | Nema odbrojavanja, tajmera, „samo danas", lažnih popusta. Potvrda kupovine se tiho vraća poslije 3 s, bez brojača na ekranu. „Need N more coins" samo kaže koliko fali — ne nudi IAP. |
| **Dodir ≥ 48 dp** | `--touch: 48px`; dugmad 52 / 48 (`is-sm`), tabovi 48–50, X na sheetu 48. 1 CSS px = 1 dp. |
| **Bez fiksne visine** | Ekran je flex kolona: hub → stranica (`flex:1`) → nav. Ništa se ne mjeri od 1920/2400. Toast se postavlja iznad izmjerene nav trake. Testiraj `-r all`. |
| **Tekst ≥ 13 px** | `--fs-small: 13px` je minimum u igri (izuzetak su samo referentne stranice kita). |
| **Reduce motion** | `?rm=1` ili sistemska postavka → tačno `UiMotion`: trajanja × 0,55 (min 60 ms), bez prebačaja i drhtaja, bez prstena/praska, petlje stoje, nagrada = 1 komad; Pip drži pozu. |
| **Igra je uzor (pokret i zvuk)** | Trajanja i krivulje samo iz `motion.css` (`--m-*`, `--mt-*`) / `MM.motion.T`; zvuk samo `Sfx.play(id)` s id-em iz igre (`pokret-i-zvuk.md` § 4.2). Bez vlastitih ms, `cubic-bezier` i `new Audio`. |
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
<script src="../kit/gen/audio_data.js"></script>   <!-- sounds.json igre + podaci WAV-ova -->
<script src="../kit/kit.js"></script>
<script src="../kit/motion.js"></script>           <!-- Godot easing, UiMotion, MM.tween, MM.anim -->
<script src="../kit/audio.js"></script>            <!-- Sfx.play po pravilima AudioManagera -->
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
    card.action.tap(0.4); card.action.tap(1.3);   // za video: dva tapa kao prst (zvuk + pokret iz igre)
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
python design/ui-redesign/kit/render.py demo.html -s buy-confirm --seq 3.2          # frejmovi + MP4 (sa zvukom) + GIF + poster
python design/ui-redesign/kit/render.py motion-demo.html -s tour --seq 11 --q log=1  # tura svih interakcija sa zvukom
python design/ui-redesign/kit/render.py motion-demo.html -s journal --seq 5.5 --q log=1             # novi zvukovi Journala
python design/ui-redesign/kit/render.py motion-demo.html -s seasons-amb --seq 4.6 --q "amb=1&log=1"  # ambijent (samo uz amb=1)
python design/ui-redesign/kit/render.py demo.html -s buy-confirm --seq 3.2 --no-audio   # MP4 bez audio trake
python design/ui-redesign/kit/bench.py demo.html -s cards -s sheet --cpu 4 --json out/bench.json  # FPS uživo
python design/ui-redesign/kit/render.py ../shop-looks/looks.html -s list --q "season=ember_fen&skin=frost"
python design/ui-redesign/kit/render.py --jobs jobs.json --close          # više poslova, pa ugasi Edge
python design/ui-redesign/kit/cdp.py --close                              # ugasi pozadinski Edge
python design/ui-redesign/kit/cdp.py --status
```

- Izlaz: `<folder stranice>/out/<ime-stranice>/<stanje>[_16x9][_rm][_t1.2].png`.
  `--seq N`: `<stanje>.mp4` (h264), `<stanje>.gif` (≤ 15 fps, 360 px), `<stanje>_poster.png`
  (zadnji kadar = gotovo stanje). Frejmovi su u `out/**/frames/` (gitignore).
- **Zvuk u MP4:** svaki `Sfx.play` u prozoru snimka (iz `Sfx.log`) ide u audio traku: pravi WAV iz
  `game/assets/audio/sfx/`, `db` iz kataloga, pitch, tačno vrijeme, ukradeni glas odsječen; ambijent
  (`?amb=1`) kao petlja s pretapanjem i duckom; zbir → limiter −1,5 dBFS → AAC 160 kb/s. Uz MP4 ide `<stanje>_sfx.json`. Render nikad ne svira na
  zvučnike (`Sfx` je u renderu nijem, traka se pravi iz loga). Provjera:
  `ffprobe -v error -show_entries stream=codec_type out/…/x.mp4` mora pokazati `audio`.
- **bench.py:** otvara stanje **uživo** (bez `t=`), usporava CPU (`--cpu 4` ≈ telefon srednje
  klase), mjeri `--secs` s: fps, p95 kadra, spori kadrovi (> 33 ms), JS i layout+style ms po
  sekundi, broj DOM čvorova. `--rm` za Reduce motion.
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
| `render=1` | bez stola i okvira telefona (render.py ga dodaje); zvuk nijem, samo log |
| `list=1` | samo učitaj, ne pokreći stanje (render.py `-s ALL`) |
| `mute=1` / `sound=0` | uživo bez zvuka (log i dalje radi) |
| `log=1` | `motion-demo.html`: zvukovi se ispisuju na ekranu (id, dB, polutonovi lanca; `· novo` = pending, `→ x` = rezerva, `⟲` = ambijent) |
| `amb=1` | varijanta s ambijentom (`Sfx.ambient`); bez njega ambijent ne svira, kao u igri |

## Fajlovi

| Fajl | Šta je |
|---|---|
| `tokens.css` | boje, sezone (`[data-season]`), rijetkost, tipografija, razmaci, radijusi, sjene; uvozi `motion.css` |
| `motion.css` | tokeni pokreta iz igre: `--m-*` trajanja/px/skale, `--mt-*` krivulje (Penner = Godot), `.mm-rm` = `UiMotion` |
| `motion.js` | `MM.ease` (Godot TRANS × EASE), `MM.motion` (`UiMotion`, tokeni `T` s izvorom), `MM.tween`, `MM.anim.*` (pop, shake, bump, modal, sheet, toast, tab, stranica, čipovi nagrade, rasipanje nagrade, „−N") |
| `audio.js` | `Sfx.play(id, {step, pitch, volume_db, at})` — klon `AudioManager` (cooldown, grupe, lanci, glasovi, varijante, duck); `Sfx.log`; novi zvukovi iz kataloga, rezerva kad fajla nema (`Sfx.plan`), alias `look_try` → `wear`; `Sfx.ambient` / `ambientStop` samo uz `?amb=1` |
| `bench.py` | FPS / rad po kadru uživo preko CDP-a |
| `phone.css` / `phone.js` | telefon 1080×H, hub zaglavlje (coini, sjemenke, cvijeće, postavke), donja nav |
| `components.css` / `components.js` | `MM.ui.*`: kartica, red, disk, dugmad, kupovina, cijena, oznake, tabovi, lista, sheet, pop-up, toast, coini koji lete, scena sezone, ukrasi |
| `pip.js` | `MM.Pip` / `MM.Muncher`: rig iz igre, animacije, skinovi, hod, tap reakcije |
| `flowers.js` | `MM.Flower`: cvijet po sezoni i tieru, rast i njihanje kao na Home polju |
| `particles.js` | `MM.Particles`: 10 preseta ambijenta + prasak (coini, iskre, latice) |
| `kit.js` | vrijeme, stanja, boot, učitavanje, ikone, recolor, `MM.timeline`, `MM.seek` |
| `render.py` / `cdp.py` | render u PNG/MP4/GIF preko jednog headless Edgea |
| `gallery.py` / `gallery.html` | galerija rendera |
| `build_data.py` | `gen/*.js` iz `game/data` + `game/assets` (pokreni kad se promijeni rig, skin, katalog ili SVG) |
| `demo.html` / `index.html` / `motion-demo.html` | primjeri (stanja niže) |
| `selftest.html` / `selftest.py` | test kita: svako stanje primjera se učita bez greške + K2–K6 pravim dodirom (miš, prst, Esc) u headless Edgeu |
| `fonts/` | Nunito Variable (OFL) iz igre |

### Stanja primjera

- `demo.html`: `overview` (sva dugmad, cijene, oznake, diskovi, rijetkost, redovi) · `cards`
  (tabovi + lista sa sekcijama) · `list-scroll` (sticky zaglavlje sekcije) · `buy-direct` ·
  `buy-confirm` · `buy-short` · `sheet` (`&close=1.4` zatvara) · `pop` · `particles` · `seasons` ·
  `tokens` · `stage` (Pip hoda, Muncher spava, tap reakcije)
- `motion-demo.html`: `tour` (sve ispod u 11 s, za MP4 sa zvukom) · `buy` · `short` · `reward` ·
  `modal` · `sheet` · `tabs` · `toast` · `pip` · `curves` (Godot krive i CSS tokeni jedno preko drugog) ·
  `journal` (novi zvukovi: okret stranice, skok na poglavlje, Collect 3) · `seasons-amb` (`&amb=1`: ambijent
  liste sezona, gasi se na Looks)
- `index.html`: `phone` · `pip-skins` (9 skinova) · `pip-actions` (idle, mahanje, skok, tap, hod) ·
  `flowers` (`&season=` roster t1–t3, t3 raste)
- `selftest.html` (za `selftest.py`, može i rukom): `ts` (lista s TouchScrollerom) · `ts-native` ·
  `sheet` (`drag`, `back`) · `sheet-panel` · `sheet-plain` · `tabs` (stari i `press:"label"`) · `toast` (`above`)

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
ph.coinChip.countTo(6261, { at }); ph.coinChip.bump({ at }); ph.coinChip.pulse({ at })
ph.setTab("journal", { sfx: "ui_tab", at })   // nav tab: trenutno; sfx "ui_tab" (tap) ili "ui_swipe" (swipe)
```

Tabovi nav trake: `shop`, `journal`, `home`, `camp`, `arena`.

### Komponente (`MM.ui`, `components.js`)

| Poziv | Opcije |
|---|---|
| `ui.button({label, icon, variant, size, wide, onClick, sfx})` | `sfx`: id zvuka (default `ui_tap`, `""` = tiho kad zvuk daje radnja); variant: `primary` (peach) · `coin` (zlatno) · `confirm` (mint) · `money` (lavanda, pravi novac) · `subtle` · `short` · `owned` · `wearing`; `size:"sm"` = 48 |
| `ui.price(n, {short, sm})` | coin + broj; `short` = crvenkasto kad nema dovoljno |
| `ui.tag(kind, text, {at, skin})` | `new` · `special` · `owned` · `wearing` (glava Pipa u skinu) · `free` · `locked` |
| `ui.badge(n)` · `ui.rarityMark(r, size)` | brojčić; oblik rijetkosti 1–3 |
| `ui.disc({flower, tier, rarity, d, mark, empty})` | okrugli disk s cvijetom (album, nagrade) |
| `ui.card({title, sub, media, mediaH, corners, lead, action, rarity, yours, locked})` | `media`: element ili `fn(mediaEl)`; `corners: {tl, tr, bl, br}` elementi; `yours` = krem „tvoje" |
| `ui.row({title, sub, icon, iconEl, action, rarity, locked})` | kompaktni red (boosteri, liste) |
| `ui.buy({price, coins, mode, state, phone, skin, wearable, confirmBar, at, onBought, onWear})` | `mode`: `confirm` (default = coini, kao Shop) · `direct` (pravi novac / IAP); `state`: `idle` `confirm` `busy` `bought` `owned` `wear` `wearing` `short` `shake`; **`wrap.tap(at)`** = dodir prstom (cijeli tok igre sa zvukom); `wrap.setState(s, at)` samo izgled |
| `ui.tabs({items:[{id,label,icon,badge}], active, plain, press, onChange(id, dir, at)})` | tenda (mint/krem pruge, valoviti rub); palac klizi 0,2 s; `bar.tap(id, at)` (sa `ui_tab`); `bar.set(id)`; sadržaj: `MM.anim.tabSwitch(staro, novo, dir, {at})`; **`press:"label"`** = kao igra, pritisak skupi samo labelu (K6) |
| `ui.list({sections:[{title, icon, count, ribbon, season, items}], scroll, touch})` | skrol lista, sticky zaglavlja sekcija; **`touch:true`** = TouchScroller igre (K2) |
| `ui.touchScroll(scrollEl)` | TouchScroller (K2) na bilo kojoj `.mm-scroll`; vraća `{stop, fling(v0, at), swipeTo(y, at), pos(t), last, lastUp}` |
| `ui.sectionHead({title, icon, count, ribbon})` | zaglavlje sekcije sa ukrasnom linijom |
| `ui.sheet(phone, {title, body(fn), at, closeAt, closeBy, onClose, drag, back})` | donji panel (`ui_open`; X = `ui_back` + `ui_close`); vraća `{veil, panel, body, close(at, how)}`; **`drag:true`** povlačenje za ručicu i zaglavlje, **`drag:"panel"`** bilo gdje (K3) → `api.drag(dy, at)`; **`back:true`** Esc zatvara (K3) |
| `ui.pop(phone, {...})` | pop-up u sredini, isto (modal 0,22 / 0,16); `back:true` radi i ovdje |
| `ui.back(at)` | Esc / Android back: zatvori gornji otvoreni sheet / pop-up ako ima `back:true` (samo `ui_close`); `true` ako je zatvorio |
| `ui.toast(phone, text, {icon, at, shop, above, bottom})` | PopupToast: 0,18 ulaz, do 1,6 s, `ui_toast`; `shop:true` = tihi Shop toast (samo alpha); **`above: el`** 14 px iznad elementa, **`bottom: px`** od dna (K4); default iznad nav trake |
| klasa `.mm-press-card` | pritisak kartice Ormara: 0,97 i nazad kroz 0,08 s linear (K5, `--m-press-card`, `T.cardPress`) |
| `ui.reward(phone, fromEl, {n, at, to, chip, icon, seed, onDone})` | ScatterBurst: lepeza → let u čip, `reward_tick` po komadu (lanac), čip odskoči, broj broji |
| `ui.spendPop(phone, n, {at})` | „−N" ispod coin čipa (0,6 s CUBIC IN), broj skače — kao potrošnja u igri |
| `ui.coinFly(phone, fromEl, {n, at, spend})` | stari poziv (v1): zarada → `ui.reward`, `spend` → `ui.spendPop` |
| `ui.scene(el, seasonId, {art, flowers, particles, hills})` | pozadina sezone: nebo, sunce/mjesec, brda, cvijeće iz rostera, čestice; `art:true` koristi `../art/season_cards/<id>/card.svg` ako postoji |
| `ui.orn("sprig" \| "rule", {w, h})` | grančica u bojama sezone; tanka linija |

Tok kupovine (`ui.buy`):

```
confirm: idle ─tap (ui_tap)→ confirm „Buy · 2,500" + traka 3 s ─tap (tiho)→ coins_spend + „−N" +
         „✓ Yours" s prstenom 0,6 s → owned / wear (bez busy i bez toasta, kao Shop)
         bez drugog tapa 3 s → tiho nazad na idle. Traka je otkazni tajmer drugog tapa u igri,
         ne odbrojavanje ponude (Pillar 2); `confirmBar:false` je skriva
direct:  (pravi novac / IAP — u v1 isključen) idle ─tap (ui_tap)→ busy tačke → purchase_ok → bought → owned
short:   ui_denied + drhtaj 0,32 s + „Need 859 more coins" 1,6 s + coin čip pulsira (bez IAP ponude)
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
f.grow({ at: 0.3 });   // 0 → 1 za 0.42 s BACK OUT (vrh ≈ 1.10), kao play_grow u igri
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

## Dodir (v1.3) — K2–K6 iz poređenja mockupa

Poređenje četiri mockupa (`_konzistentnost.md`, grana `claude/mock-shop-seasons-d6f2bf`, c42613d)
našlo je pet stvari koje svaki mockup pravi za sebe. Kit ih sada ima **kao opciju**: mockup koji
je ne uključi radi tačno kao do v1.2 (`selftest.py` to provjerava, A/B kadrova je identičan).

| # | Šta | Kako uključiti | Kao igra |
|---|---|---|---|
| K2 | TouchScroller | `ui.list({touch:true})` ili `ui.touchScroll(sc)` | prag 12 px igre, os 1,2, lista prati prst 1:1, bez gume (`overscroll-behavior: none`), `cancel_press`, inercija v·e^(−4,5 t) 240…6000 px/s igre, prst stajao > 0,08 s → bez inercije, tap okida na puštanje, skrol je tih (`touch_scroller.gd`, port Seasons `bindList`) |
| K3 | sheet: povlačenje i Esc | `ui.sheet(ph, {drag:true, back:true})` | > 160 px igre (`T.sheet.closePx`) zatvara samo uz `ui_close`; inače nazad 0,18 s CUBIC OUT (`T.sheet.snap`), uz RM odmah; Esc zatvara gornji sheet samo uz `ui_close` (`flower_detail_sheet.gd:410–447`, `main_menu.gd:1604`) |
| K4 | položaj toasta | `ui.toast(ph, t, {above: el})` / `{bottom: px}` | Looks: toast iznad bine sheeta |
| K5 | pritisak kartice | klasa `.mm-press-card` | 0,97 i nazad 0,08 s linear, isto uz RM (`wardrobe_pressable.gd:92`, `T_PRESS`) |
| K6 | pritisak taba | `ui.tabs({press:"label"})` | skupi se samo labela, pilula ostaje (`shop_tab_bar.gd:146`) |

Svjesne razlike od igre, ostaju kako jesu dok vlasnik ne odluči (`pokret-i-zvuk.md` § 5.1):

- **K1** Dugme van liste okida na **click** (puštanje); igra na dodir (`hub_pressable.gd:92–94`).
  Zvuk je i u kitu na dodir. Pitanje vlasniku: `pitanja-zvuk-pokret-fps.md` (D1).
- **K7** `MM.anim.tabSwitch` uz Reduce motion gasi pomak novog sadržaja (48 px igre → 0, `shake()`);
  igra `T_TAB` ne pušta kroz UiMotion, pa ga ima. Pravilo kita: RM ide po `UiMotion` (§ 3).

Provjera: `python design/ui-redesign/kit/selftest.py` (sve) ili `--only k2` (grupa); headless, bez prozora.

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

## Pokret i zvuk (`motion.css`, `motion.js`, `audio.js`)

```js
// CSS: samo tokeni — .x { animation: mm-fade-in var(--m-modal-in) var(--mt-back-out) both; }
MM.anim.pop(el, { at });  MM.anim.shake(el, { at });  MM.anim.claim(row, { at, peak: 1.05 });
MM.anim.tabSwitch(oldPane, newPane, +1, { at });  MM.anim.rewardChips(chips, { at, sfx: true });
MM.tween({ at }).prop(el, "scale", 1, 1.06, MM.motion.T.pop.up, "BACK", "OUT");
Sfx.play("ui_tap");  Sfx.play("reward_tick", { at });
Sfx.play("journal_page", { at })     // novi zvuk redizajna („pending" u sounds.json) — svira svoj WAV
Sfx.play("bloom_step", { step: 1 })  // bina: T2 = step 1, T3 = step 2 (T1, ručni tap i Reduce motion tihi)
Sfx.play("wear")                     // proba izgleda na Pipu = wear punom jačinom (look_try je samo alias)
Sfx.ambient("amb_shop_seasons", { at });  Sfx.ambientStop("amb_shop_seasons", { at })  // samo uz ?amb=1
Sfx.on((e) => console.log(e.id, e.gain));  Sfx.log  // [{t_ms, id, file, gain, rate, cut_ms, planned, alias, pending, alt, loop, stop_ms, duck}]
```

- `MM.motion.T.<ime>` nosi vrijednosti i `src` (fajl:linija u igri); ista imena su `--m-<ime>` u CSS-u.
- Uživo zvuk svira tek poslije prvog dodira (browser to traži); `?mute=1` gasi. U renderu (`render=1`)
  je uvijek nijem — samo log, iz kojeg `render.py` pravi traku.
- Ne izmišljaj zvuk: interakcija bez para u igri ide na listu „novi" u `pokret-i-zvuk.md` § 4.3 i u
  `PLANNED` u `audio.js` (id, rezerva, dB, opis) — sesija „redesign-sfx" pravi pravi fajl.
- **Novi zvukovi redizajna — lista je zatvorena** (`journal_page`, `journal_season`, `collect_all`,
  `bloom_step`, ambijent `amb_shop_seasons`); u `game/data/audio/sounds.json` su sa `"pending": "ui-redesign"`
  i fajlovima u `game/assets/audio/`. Mockup grana koja nema te fajlove svira rezervu (`ui_swipe`,
  `field_open`, `gift`; `bloom_step` je tada tih) i uživo i u renderu;
  za pravi zvuk preuzmi i fajlove (komanda u bilješci `ui-kit-pokret-zvuk.md`).
- **Ambijenta** u igri nema, pa je u mockupu ugašen po defaultu: `Sfx.ambient` ne radi ništa bez
  `?amb=1`. S njim: petlja na Music busu (db −21,6 + bus −3,88 ≈ 0,053 linearno), pretapanje 0,5 s,
  duck od `collect_all` / `unlock` / `purchase_ok` …; uživo tek poslije prvog dodira, u renderu nijem.
