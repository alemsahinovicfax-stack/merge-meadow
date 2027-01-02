# Pečenje umjetnosti redizajna (SVG → PNG → uvoz)

Alat paketa **U5 · Art** (plan ugradnje § 6.3). Svaki paket peče svoju grupu iz svog manifesta:
`common.json` (U5), `seasons.json` (U1), `looks.json` (U2), `boosters.json` (U3a), `boosts.json` (U3b),
`journal.json` (U4). Igra ne crta SVG: sve što se vidi u Shopu i Journalu je pečeni PNG s `.import`.

```powershell
.\scripts\redesign-bake.ps1 -Manifest design/ui-redesign/bake/journal.json   # peče + uvoz + provjera
.\scripts\redesign-bake.ps1 -Manifest design/ui-redesign/bake/journal.json -List   # samo spisak slika
.\scripts\redesign-bake.ps1 -Manifest design/ui-redesign/bake/journal.json -Prune  # i obriše slike izbačene iz manifesta
# probno pečenje i mjerenje (ništa ne ide u igru):
.\scripts\redesign-bake.ps1 -Manifest design/ui-redesign/bake/_probe/looks.json -Out C:\tmp\probe -Measure -Report C:\tmp\probe\looks.json
```

- `scripts/redesign-bake.ps1` čeka čuvara laptopa (`ok_godot`), pokrene Godot `--headless --audio-driver Dummy`
  (APPDATA je prazan privremeni folder), upiše parametre uvoza po slici u `.import`, pokrene `--import` i provjeri
  da svaki `.import` ima tražene parametre i uvezen fajl. Zadnji red: `REDESIGN BAKE OK …` / `REDESIGN BAKE FAIL …`.
- Svjež worktree: prije prvog uvoza kopiraj `game/addons/admob/android/bin` i `ios/bin` iz glavnog checkouta.
  Poslije zadnjeg uvoza `-RevertEolNoise` vrati `.import` fajlove promijenjene samo u kraju reda.
- `game/scripts/dev/redesign_bake.gd` (headless, `-s`): crtanje (ThorVG), slaganje slojeva, isjecanje, poravnanje,
  `_bake.json`, mjerenje (`--measure`).
- Čuvar: Godot kreće samo uz izričito `"ok_godot": true`. Nečitljiv, prazan ili upravo zamijenjen `state.json` znači
  „čekaj" (review N-36); dok traje rezervacija (`reserved_for`) ostali čekaju. Bez foldera čuvara (drugi računar)
  skripta ispiše jedan red i ne čeka.
- Nepoznat predložak `import` (npr. `"loseless"`) ili nepoznat parametar u rječniku obori pečenje (N-34).
- **Puno pečenje** (bez `-Only`) napravi `_bake.json` iznova. PNG u `out` koji manifest više ne daje (preimenovan ili
  izbačen art) obori pečenje s listom slika; `-Prune` ih obriše zajedno s `.import`, uvezenim fajlovima i praznim
  folderima (N-35). Djelimično pečenje (`-Only`) dopuni stari `_bake.json` i zastarjele slike ne traži.
  Ako je ijedna slika pala, `_bake.json` se ne piše i ništa se ne briše.
- **Jedan manifest = jedan `out` folder; folderi ne idu jedan u drugi** (N-43). `out` svakog paketa je njegov
  folder pored ostalih (`game/assets/ui/redesign/<grupa>`), nikad `game/assets/ui/redesign` sam ni folder unutar
  tuđeg. Pečenje pada prije crtanja (ništa se ne peče ni briše) kad je `out`:
  - isti kao, unutar ili iznad `out`-a drugog manifesta iz `design/ui-redesign/bake/` ili iz istog poziva;
  - folder u kojem je `_bake.json` drugog manifesta, ili ima `_bake.json` u podfolderu ili iznad sebe.

  Zastarjele slike se traže samo u folderima kojih je manifest vlasnik: podfolder sa svojim `_bake.json` se
  preskače, a `-Prune` tamo ne briše ništa ni kad bi provjera bila zaobiđena.

## Manifest

```json
{
  "group": "journal",
  "about": "jedna rečenica: šta je grupa i za koji ekran",
  "art": "design/ui-redesign/art",
  "out": "game/assets/ui/redesign/journal",
  "align": 4,
  "import": "astc",
  "vars": {"season": ["country_bloom", "frost_orchard"], "frame": ["base", "pressed", "night"]},
  "items": [
    {"tag": "tabs", "glob": "journal/book/tabs/*_*.svg", "out": "tabs/{name}.png", "import": "lossless", "align": 1},
    {"tag": "scene.back", "for": "season", "src": ["season_cards/{season}/layers/sky.svg", "season_cards/{season}/layers/far.svg"],
     "crop": [2, 0, 1076, 720], "height": 680, "anchor": "bottom", "cut": ["cloud-\\d+[^\"]*"], "out": "scene/{season}/back.png"},
    {"tag": "scene.front", "for": "season", "src": "season_cards/{season}/layers/rim.svg", "crop": [2, 0, 1076, 720],
     "height": 680, "trim": true, "out": "scene/{season}/front.png"},
    {"tag": "scene.parts", "for": "season", "src": "season_cards/{season}/layers/sky.svg", "extract": "cloud-\\d+[^\"]*",
     "crop": [2, 0, 1076, 720], "height": 680, "out": "scene/{season}/parts/{id}.png"}
  ]
}
```

| Ključ | Gdje | Značenje |
|---|---|---|
| `group` | manifest | ime grupe (i ime podfoldera uz `-Out`) |
| `art` | manifest | korijen izvora, od korijena repoa (zadano `design/ui-redesign/art`) |
| `out` | manifest | folder izlaza od korijena repoa; uvozi se samo ako je u `game/`. `"-"` = probni manifest (samo uz `-Out`) |
| `align` | manifest / stavka | stranice slike su višekratnik ovog broja. **4 za VRAM formate** (ASTC sliku koja nije višekratnik 4 skalira i zamuti; S3TC / BPTC / ETC2 je dopune). Za `lossless` je 1 dovoljno (9-slice ostaje tačan) |
| `import` | manifest / stavka | predložak uvoza: `astc` (VRAM Compressed + High Quality: ASTC 4×4 na telefonu, BPTC na desktopu), `etc2` (VRAM Compressed: ETC2 / S3TC; trake na gradijentu), `lossless` (WebP bez gubitaka, u VRAM-u RGBA8), `lossy` (WebP 0,7), `basis` (Basis Universal), ili rječnik parametara `.import` (`{"base": "astc", "compress/high_quality": false}`). Svi bez mipmapa |
| `vars` | manifest / stavka | liste vrijednosti za `{ime}` u putanjama |
| `for` | stavka | ime varijable ili lista imena: stavka se ponovi za svaku kombinaciju |
| `src` | stavka | SVG ili lista SVG-ova (od `art`), crtaju se u istom kadru i slažu redom (prvi je dno) u **jednu** sliku |
| `glob` | stavka | umjesto `src`: svaki fajl koji odgovara obrascu je svoja slika (`*` bilo šta; folderi koji počinju s `_` se preskaču). Daje `{name}` (ime bez `.svg`) i `{dir}` (folder od `art`) |
| `out` | stavka | putanja slike od `out` manifesta, s `{var}`, `{name}`, `{dir}`, `{id}` |
| `crop` | stavka | `[x, y, w, h]` u jedinicama viewBoxa (zadano cijeli viewBox) |
| `scale` / `width` / `height` | stavka | px po jedinici viewBoxa, ili širina / visina kadra u px (skala iz kadra). Zadano 1 (viewBox UI arta je već u px igre) |
| `anchor` | manifest / stavka | gdje ide višak poravnanja: `top-left` (zadano, desno i dole), `bottom` (gore), `right`, `center`… Dio van umjetnine je proziran |
| `trim` | stavka | isijeci na vidljivi dio (alfa > 0), pa poravnaj; pomak ide u `_bake.json` |
| `mask` | stavka | lista `[x, y, w, h]` (jedinice viewBoxa) koje postaju prozirne — dio koji je uvijek pokriven (npr. iza kadra snimka runa): VRAM isti, AAB manji |
| `cut` | stavka | regexi id-jeva koji se izbace prije crtanja (dijelovi koji se miču crtaju se kao posebni sprite-ovi) |
| `extract` | stavka | regex id-a: svaki takav element (s precima i `<defs>`) postaje svoja isječena slika, `{id}` u `out` |
| `tag` | stavka | oznaka za tabelu mjerenja i `_bake.json` |

`_bake.json` u `out` folderu (piše ga alat, commituje se uz PNG-ove): za svaku sliku `size`, `offset` (gornji lijevi ugao
slike u kadru, px), `canvas` (kadar prije poravnanja / isjecanja), `scale`, `import`, `params`, `tag`. Isječen sloj se
postavi na `offset`; dijelovi (`extract`) isto. Čita se kao JSON (`FileAccess` na `.json` je u redu; PNG-ove se
učitava samo kroz `load()` / `ResourceLoader`, nikad `FileAccess`).

Pravila za sve grupe (FPS budžet § 9, pravilo 7): pečenje u **veličini prikaza**, 1–2 sloja (iza / ispred; sloj ispred
isječen), stranice višekratnik 4, u memoriji samo dok je ekran otvoren i najviše trenutna + sljedeća sezona.
Format po grupi i budžet veličine: `docs/04-experience/ui-redesign/ugradnja/u5-art.md` § Veličina.

## Probni manifesti (`_probe/`)

Samo za mjerenje (U5): sve grupe talasa 2 u obliku koji plan / spec predviđaju (A) i u predloženom obliku (B, C).
`out` im je `"-"`, pa se peku samo uz `-Out <privremeni folder>`. Paketi talasa 2 mogu ih kopirati kao početak svog
manifesta (pa podesiti `out`, `import`, `align`).

Skripte (Python 3, čitaju izvještaj `-Report`):

- `size_table.py <izvještaj> [--md]` — MB po dijelu i formatu (AAB / VRAM);
- `budget.py <izvještaj>` — preporučeni format po dijelu → AAB po paketu i VRAM otvorenog ekrana;
- `thorvg_check.py` — Godot (ThorVG) ↔ pretraživač (prva sličica iz `_sheet` PNG-a grupe), uz `thorvg.json`.
