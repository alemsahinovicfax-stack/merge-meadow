---
type: tehnicko
status: aktivan
milestone: M6
tags: [tehnicko, godot, workflow, testiranje]
povezano:
  - _index
  - godot-dev-setup
  - ../../06-production/testiranje
ai_sažetak: "Dev petlja: headless smoke-test PRIJE editora, F5 lokalno, export APK, Definition of Done, git po featureu."
---

# Dev workflow

Cilj: uhvatiti greške **prije** nego što ručno otvoriš editor/emulator. (Bug #1 iz [[greske-katalog|greske-katalog]] bi bio uhvaćen headless testom.)

## Petlja po featureu

```
1. Pročitaj relevantni doc (konvencije / scene / fizika ...)
2. Napiši kod
3. Headless smoke-test  ← hvata greške u _ready()/parse
4. F5 u editoru (miš = touch)
5. Kad feel treba provjeru → export APK na emulator
6. Označi Definition of Done
7. git commit (po featureu)
```

## 1. Godot se pokreće iz Cursor terminala

Vidi `.cursor/rules/godot-launch.mdc` i [[godot-dev-setup|godot-dev-setup]]:

```powershell
.\scripts\godot-run.ps1           # pokreni IGRU jednom (play prozor)
.\scripts\godot-run.ps1 -Editor   # otvori editor jednom
.\scripts\godot-open.ps1          # editor (alias, jednokratno)
.\scripts\godot-watch.ps1         # SAMO ručni rad: auto-restart na svaku izmjenu
```

Skripta dodaje `--rendering-driver opengl3` (HP AMD) i otvara `game/`. **Ne** dvostruki klik na exe.

**Pravilo paljenja:**

- **Agent** pali Godot **jednom, na kraju** rada preko `godot-run.ps1`. Tokom editiranja koristi headless smoke-test, ne GUI.
- **`godot-watch.ps1`** je za tvoj ručni rad kad ti sitno mijenjaš kod i želiš da se igra sama restarta. **Ne** pokrećeš ga dok agent radi — inače Godot bljeska na svaku izmjenu. Zaustavi s **Ctrl+C**.

## 2. Headless smoke-test (prije editora)

Provjeri da se projekt i scena učitaju bez grešaka, bez GUI-a:

```powershell
# učitaj projekt kratko i izađi (validira parse + _ready)
& "$env:USERPROFILE\Desktop\Godot_v4.7-stable_win64.exe" --headless --rendering-driver opengl3 --path "game" --quit-after 3
```

- Bilo koja greška u `_ready()` / parse skripte ispisuje se u konzolu ovdje.
- `--quit-after N` = odradi N frame-ova pa izađi.
- Ako konzola pokaže `SCRIPT ERROR` → popravi prije nego što otvoriš editor.

**D0-F smoke suite** (`game/scripts/dev/`): pokreći kroz `.\scripts\smoke-all.ps1 -Workers 1 -Filter <ime>` (svaki smoke dobije svoju kopiju APPDATA).

**Pravi save je zaštićen (review N-47, [[greske-katalog|greske-katalog]] #415):** skripta iz `res://scripts/dev/` pokrenuta s pravim APPDATA (`%APPDATA%\Godot\app_userdata\Merge Meadow`) ne piše ništa u `user://` i ugasi se sa izlazom **3** i porukom `MM SMOKE REFUSED`. Ručno pokretanje zato ide sa scratch APPDATA:

```powershell
$g = "$env:USERPROFILE\Desktop\Godot_v4.7-stable_win64.exe"; $real = $env:APPDATA; $env:APPDATA = "$env:TEMP\mm_manual"
try { & $g --headless --rendering-driver opengl3 --audio-driver Dummy --path game --script "res://scripts/dev/<ime>.gd" } finally { $env:APPDATA = $real }
```

Alat koji namjerno mijenja pravi save (npr. `grant_test_seeds_and_flowers.gd`) ide sa `MM_ALLOW_REAL_SAVE=1`. GUT ima istu zaštitu od #304 (`test/save_guard.gd`, isto pravilo u `scripts/autoload/real_save_guard.gd`).

Matrica: [[../../06-production/_archive/d0-functional-audit|d0-functional-audit]] (arhiva).

**Save u testu:** smoke test dijeli `user://player_save.json` s igrom. Zato uzima backup u `_initialize()` (`CampSmokeUtil.backup_save()`) i izlazi samo kroz `_quit(code)`, koji vraća save prije `quit()`. Vidi [[greske-katalog|greske-katalog]] #25.

**Čekaj stanje, ne vrijeme (build 23):** u smokeu nema „sačekaj 0,8 s pa provjeri" — na opterećenom laptopu frejm traje 80–200 ms i takav test pada bez greške u igri. Koristi `const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")`: `await SmokeWait.until(func() -> bool: return <stanje>, rok)`, `peak_until` (brojač animacije), `hub_page(i)` (hub spreman). Novi smoke s animacijom pusti i pod opterećenjem: `.\scripts\smoke-all.ps1 -CleanSave -Workers 1 -FrameDelayMs 80 -Filter <ime>`. Vidi [[greske-katalog|greske-katalog]] #115.

**Desktop prozor (portrait kao telefon):** `project.godot` → `stretch/aspect=keep` + početni prozor 540×960. Viewport ostaje 1080×1920; široki monitor = crne trake lijevo/desno, ne širenje scene.

## 2b. Import novih asseta (PNG/SVG)

Kad dodaš fajl u `game/assets/` (ručno ili iz Figme):

```powershell
.\scripts\godot-import.ps1
```

`godot-run.ps1` i `godot-open.ps1` pozivaju import **automatski** prije play/editora.

- Commitaj **`*.import`** uz asset (npr. `pip_hud_classic.svg.import`) — inače `load()` = null na drugom računalu. (Stari `pip_idle.svg` i `PipAssets` / `PipDraw` su obrisani u build 22 P13; Pip je samo `UiPip` rig + `UiPip.hud_texture` za glavu.)
- Vidi [[greske-katalog#6|greske-katalog #6]] (nevidljiv sprite).

## 3. F5 u editoru

- ~~Emulacija touch mišem je uključena (`emulate_touch_from_mouse`)~~ *Ažurirano 2026-12-25:* emulacija je isključena (`GameState._ready()` postavlja `Input.emulate_touch_from_mouse = false`, greška #5); `player.gd` prima miš kao „prst" (`MOUSE_POINTER = -1`), pa swipe mišem radi i bez nje — vidi [[input-touch|input-touch]].
- **Uvijek drži otvoren Output + Debugger panel** — 90% bugova se tamo prijavi.

## 4. Export APK (kad testiraš feel)

Ne treba za svaku promjenu — samo kad provjeravaš osjećaj na uređaju:

1. Project → Install Android Build Template (jednom po projektu)
2. Project → Export → Android → Export Project (Debug)
3. Pokreni na Pixel_4 emulatoru
4. Detalji: [[../platforme|platforme]]

## 5. Definition of Done (po featureu)

Feature je "gotov" kad:

- [ ] Statički tipiran, prati [[konvencije-koda|konvencije-koda]]
- [ ] Headless smoke-test bez `SCRIPT ERROR`
- [ ] F5 — feature radi kako je opisano
- [ ] Nema novih grešaka/warninga u Output panelu
- [ ] Odgovarajući CHECKPOINT checkbox označen
- [ ] (ako feel-relevantno) provjereno na emulatoru

## 6. Git po featureu

- Jedan feature/popravka = jedan commit (vidi `changelog.md`).
- Poruka: kratko *što* i *zašto* (npr. "fix: loot_overlay tip CanvasLayer — run se nije pokretao").
- Commit tek kad smoke-test prođe.
- Ne commitaj `game/.godot/`, `.import/`, `export/` (već u `.gitignore`).

## Brza referenca komandi

| Radnja | Komanda |
|--------|---------|
| **Pokreni igru jednom** | `.\scripts\godot-run.ps1` |
| Otvori editor jednom | `.\scripts\godot-run.ps1 -Editor` ili `.\scripts\godot-open.ps1` |
| Watch (ručni rad, auto-restart) | `.\scripts\godot-watch.ps1` |
| Headless smoke | `... --headless --path "game" --quit-after 3` |
| Ugasi Godot | `taskkill /IM Godot_v4.7-stable_win64.exe /F` |

## Povezano

- [[godot-dev-setup|godot-dev-setup]] — OpenGL launch
- [[greske-katalog|greske-katalog]] — što tražiti kad pukne
- [[../../06-production/testiranje|testiranje]] — QA faze
- [[_index|← Godot priručnik]]
