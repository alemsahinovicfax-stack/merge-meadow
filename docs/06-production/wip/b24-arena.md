---
type: produkcija
status: draft
milestone: M8
tags: [build-24, wip, arena, pristupacnost]
povezano: [sjemenke-se-gledaju, mod-za-ljevake, dizajn-sljedeci-talas, scope-i-granice, CHECKPOINT]
ai_sažetak: "WIP grane claude/b24-arena-c9892b (2026-12-25): #20 C7 nagib sjemenki je u kodu, GUT 308/308 i smoke OK, ali FPS uslov (≤ +0,3 ms s 200 sjemenki) nije potvrđen (+0,59 ms na zauzetoj mašini, prvi pokušaj +1,83). #19 K11 mod za ljevake je napisan, ali nije primijenjen ni testiran (patch u wip/b24-arena/k11)."
---

# WIP · b24-arena: #20 sjemenke se nagnu + #19 mod za ljevake

> Sačuvano 2026-12-25 na zahtjev vlasnika („ništa da se ne izgubi“). Rad se nastavlja kasnije.
> Grana `claude/b24-arena-c9892b`, worktree `.claude/worktrees/b24-arena-c9892b`. U master spaja glavna sesija kad vlasnik kaže. Master nije diran.
> Roditelj: [[06-production/_index|produkcija]] · pod-planovi: [[06-production/build-24/sjemenke-se-gledaju|sjemenke-se-gledaju]], [[06-production/build-24/mod-za-ljevake|mod-za-ljevake]].

Prije ovog WIP commita na grani su već gotovi i testirani: § 8.9 Arena (Q11, C2, C4, C8), E3 Sjemenka sedmice, K10 Rijetkost oblikom i merge dizajn-grane (`9956356`).

## 1. #20 C7 „Iste sjemenke se pogledaju“: u kodu, testovi prolaze, FPS nije potvrđen

**Urađeno i testirano** (konačan kod, 2026-12-25):

- Kod: `game/scripts/camp/arena_seed_lean.gd` (novi `ArenaSeedLean`); `arena_seed_chip.gd` (`set_lean` / `get_lean`, rotira samo crtež); `merge_arena_controller.gd` (begin / tick / end / reset).
- GUT **308 / 308** (uklj. 6 novih iz `test/unit/test_arena_seed_lean.gd`).
- `scripts/dev/arena_seed_lean_smoke.gd` **OK**, pravim dodirom. Provjereno:
  - tačno 8 najbližih;
  - prst prebačen u drugi ugao;
  - puštanje;
  - Reduce motion;
  - Auto Merge let dok igrač drži treću sjemenku.
- Slike `arena_seed_lean_capture.gd`: OK, na `c7_2` i `c7_3` naginje se 8 sjemenki. Slike su u `build-24/arena-slike/` i ne commitaju se.

**FPS (uslov § 12.10: A/B s 200 sjemenki, ≤ +0,3 ms):**

| Pokušaj | 200 sjemenki, nagib on / off | Δ |
|---|---|---|
| prvi (jedan prolaz kroz polje svakih 0,15 s) | 23,13 / 21,30 ms | **+1,83 ms** |
| optimizovan (kandidati pri hvatanju, izbor tek kad se prst pomjeri ≥ 12 px) | 22,55 / 21,97 ms | **+0,59 ms** (medijan razlika po rundama +0,25) |

- Draw calls su isti (849), pa je trošak samo CPU.
- Mašina je bila zauzeta (3–5 drugih Godot procesa). Šum je ~1 ms: ko ide prvi u rundi plaća ~0,8 ms.
- **Uslov nije ni potvrđen ni oboren.** Detalji su u pod-planu, § 5.

**Netestirano:**
- CPU red bencha za optimizovanu verziju: bench je izašao s kodom −1 poslije 6. runde s 200 sjemenki, bez poruke o grešci.
- `text_clip_audit_smoke` za C7 nije pušten (C7 nema teksta).

## 2. #19 K11 Mod za ljevake: napisan, NIJE primijenjen ni testiran

Sav kod je u `docs/06-production/wip/b24-arena/k11/`, izvan `game/`, da grana ostane zelena:

| Fajl | Šta je |
|---|---|
| `k11_files.patch` | `git apply` iz korijena repoa. Mijenja: `game_state.gd` (`left_handed`), `ui_settings.gd` (tekst, default, grupa `left_handed_layout`), `settings_screen.gd` (red), `ui_run.gd` (`pause_rect` / `hud_rect` / `rail_position` / `rail_scale`), `run_controller.gd`, `arena_auto_merge_badge.gd`, `guide.gd` (`rect_of` → `.abs()`), `ui_arena.gd` (komentar). `git apply --check` prošao na grani 2026-12-25 |
| `k11_controller.patch` | 2 reda u `merge_arena_controller.gd`: `UiArena.pip_position(...)` i `place_by_pip(..., GameState.left_handed)`. `--check` prošao |
| `k11_patch2.py` | Pokreće se poslije patcheva, iz korijena repoa. Dodaje: `UiArena.pip_position`; grupu i `on_left_handed_changed` u Areni i runu; naslov „Sound“ desno od X kad je X lijevo |
| `test_left_handed.gd` | Ide u `game/test/unit/`. GUT, 6 testova |
| `left_handed_smoke.gd` | Ide u `game/scripts/dev/`. 3 omjera × oba moda, pravi dodir: run, Arena, Settings |
| `left_handed_capture.gd` | Ide u `game/scripts/dev/`. Pravi slike `k11_*` |
| `katalog_150.md` | Unos #150 za `greske-katalog.md`: `Guide.rect_of` zrcaljenog čvora daje negativnu širinu |

Pod-plan i odluke: [[06-production/build-24/mod-za-ljevake|mod-za-ljevake]]. Testovi navedeni u njegovom § 3 su napisani, ali nijedan još nije pušten.

## 3. Šta ostaje, redom

1. **C7 FPS na mirnoj mašini.** Bench se pušta sam (bez drugih Godot procesa), s `MM_ROUNDS=10`. Treba i CPU red za optimizovanu verziju.
   - Δ ≤ +0,3 ms → u `sjemenke-se-gledaju.md` stavi `status: zatvoreno` i upiši brojke u § 5; skini WIP iz changeloga i scope reda.
   - Δ > +0,3 ms → stavka se zatvara bez ulaska (§ 12.10): skini C7 iz `merge_arena_controller.gd` i `arena_seed_chip.gd`, ili prvo probaj jeftiniji izbor, npr. samo 4 sjemenke ili izbor jednom pri hvatanju.
2. **K11 primijeni:**
   ```powershell
   git apply docs/06-production/wip/b24-arena/k11/k11_files.patch
   ```
   ```powershell
   git apply docs/06-production/wip/b24-arena/k11/k11_controller.patch
   ```
   ```powershell
   python docs/06-production/wip/b24-arena/k11/k11_patch2.py
   ```
   - Ako `git apply` padne zbog CRLF, probaj `--ignore-whitespace`.
   - Zatim kopiraj `test_left_handed.gd` u `game/test/unit/`, a `left_handed_smoke.gd` i `left_handed_capture.gd` u `game/scripts/dev/`.
3. **Import** (novi skripti dobiju `.uid`): `--headless --import`. Poslije toga vrati `.import` LF šum, `project.godot` i `default_bus_layout.tres`:
   ```
   git status --porcelain | grep '^ M .*\.import$' | cut -c4- > list
   git restore --pathspec-from-file=list
   git restore game/project.godot game/default_bus_layout.tres
   ```
4. **K11 testovi:**
   - GUT;
   - `left_handed_smoke`;
   - `text_clip_audit_smoke`;
   - srodni smokeovi: `run_hud_v2`, `run_pause_sound`, `arena_auto_merge*`, `settings*`, `guide*` / `arena_first_merge`, `home_layout`.

   Zatim `left_handed_capture` (slike u `build-24/arena-slike/`) i pregled slika okom.
5. **K11 dokumenti:**
   - `katalog_150.md` → `docs/05-technical/godot/greske-katalog.md`, broj #150 (brojeve od #150 dodjeljuje glavna sesija);
   - changelog unos K11 u sekciju 2026-12-25;
   - red u `scope-i-granice.md`;
   - `mod-za-ljevake.md` → `status: zatvoreno`, skini WIP banner.
6. **Commitovi**, svaki posebno: „Build 24 C7: same seeds lean toward the lifted seed“ i „Build 24 K11: left-handed mode“. Commit poruke na engleskom, na kraju `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Fajlove dodaj po imenu.

## 4. Komande za provjeru

Pravila i dalje važe:
- najviše jedan Godot proces odjednom, samo kad je slobodno ≥ 1 GB RAM-a;
- `--audio-driver Dummy`, bez prozora;
- APPDATA u kopiji, nikad vlasnikov pravi save;
- nikad `godot-run.ps1`, `godot-open.ps1` ni `screen-matrix.ps1`.

Pomoćne skripte su u `docs/06-production/wip/b24-arena/alati/`: `gd.ps1` (headless), `cap.ps1` (renderer, prozor van ekrana), `gut.ps1`, `wait_godot.ps1`, `c7_chain2.ps1`. Prije upotrebe u njima promijeni `$s` / `$scratch` na svoj scratch folder; sad pokazuju na scratchpad ove sesije, koji se briše.

- GUT (scratch APPDATA):
  ```powershell
  .\alati\gut.ps1 -Tag gut_k11
  ```
  Ovo radi `scripts/gut-run.ps1` s `APPDATA` u scratch folderu.
- Smoke, headless:
  ```powershell
  .\alati\gd.ps1 -Tag smoke_x -TimeoutSec 300 --headless -s res://scripts/dev/left_handed_smoke.gd
  ```
  Isto za `arena_seed_lean_smoke.gd` i `text_clip_audit_smoke.gd`.
- C7 bench (treba renderer):
  ```powershell
  $env:MM_SEC="4"; $env:MM_ROUNDS="10"; .\alati\cap.ps1 -Tag c7_bench -TimeoutSec 1500 -s res://scripts/dev/arena_seed_lean_bench.gd
  ```
  Čitaj redove `BENCH` iz loga.
- Slike:
  ```powershell
  .\alati\cap.ps1 -Tag cap -s res://scripts/dev/left_handed_capture.gd
  ```
  Isto za `arena_seed_lean_capture.gd`.
- Godot: `C:\Users\Alem\Downloads\Godot_v4.7-stable_win64.exe\Godot_v4.7-stable_win64_console.exe`, s `--rendering-driver opengl3`.
