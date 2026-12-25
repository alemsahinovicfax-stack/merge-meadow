---
type: tehnicko
status: aktivan
milestone: M6
tags: [tehnicko, arhitektura]
povezano:
  - engine-odluka
  - platforme
  - scope-i-granice
ai_sažetak: "Godot 4 scene tree + autoload singletoni; offline-first bez servera u v1."
---

# Arhitektura

## Sažetak

Godot 4 **scene tree** + autoload singletoni. Offline-first; bez servera u v1.

*Ažurirano 2026-12-25:* i dalje bez vlastitog servera. Mrežu koriste samo servisi trećih strana: AdMob (`AdManager`), Google Play (`IAPManager`, `AppUpdate`) i Aptabase analitika (`Analytics`, bez ID-a igrača).

## Visoka razina

```
main.tscn
├── MainMenu
├── RunScene (lane gameplay)
├── LootScreen
├── CampScene (merge + upgrades)
└── ShopOverlay

Autoloads (game/project.godot § [autoload]):
├── RunLevelLibrary  # leveli iz data/run_levels/levels.json
├── GameState        # sve stanje igre + save (user://player_save.json)
├── SceneRouter      # promjena scene, keš učitanih scena
├── UiClickGuard     # debounce UI klikova
├── AudioManager
├── AdManager        # AdMob + UMP pristanak (stub na desktopu)
├── IAPManager       # Google Play Billing (stub na desktopu)
├── Analytics        # Aptabase, bez ID-a, red na disku user://analytics.json
└── AppUpdate        # Play in-app updates (build 22)
```

*Ažurirano 2026-12-25:* lista autoloada je prepisana iz `project.godot`. `SaveManager` nikad nije napravljen (nema ga ni u git historiji) — save radi `GameState`, vidi [[resursi-save|resursi-save]]. Stablo scena gore je stari plan: nema `main.tscn` ni overlaya. Glavna scena je `scenes/meta/meta_hub.tscn`; ostali ekrani su zasebne scene (`run/run_scene.tscn`, `ui/loot_screen.tscn`, `camp/camp_scene.tscn`, `camp/merge_arena.tscn`, `ui/shop_screen.tscn` …).

## Moduli

| Modul | Odgovornost | Godot pattern |
|-------|-------------|---------------|
| **Input** | Swipe L/R, drag merge | `_input()` + touch events |
| **RunController** | Spawn, scroll, collision, loot tally | Node2D + Area2D |
| **CampController** | Merge grid, upgrade UI | Control + drag-drop |
| **GameState** | Orbs, tiers, upgrade levels — *ažurirano 2026-12-25:* sve stanje igre i save; dijelovi su izdvojeni u domene u `scripts/economy/` (`level_path_domain`, `crystal_stash_domain`, `seed_bag_domain`, `arena_domain`, `seasons_domain` …) | Autoload `Node`; domene su `RefCounted` klase |
| ~~**SaveManager**~~ | ~~Persist kamp + settings~~ — *ažurirano 2026-12-25:* ne postoji; save je u GameStateu (`save_migrations.gd`, `save_dict_utils.gd`), postavke u `UiSettings` | ~~`user://save.json`~~ → `user://player_save.json`; postavke `user://settings.cfg` |
| ~~**UIManager**~~ → **SceneRouter** | Screen transitions — *ažurirano 2026-12-25:* UIManager ne postoji, to radi autoload SceneRouter | ~~Scene change + fade~~ → `SceneRouter.change_to()`, scene ostaju u kešu (FIX-TEL-6c) |
| **AudioManager** | Efekti (pool 12, bus `SFX`) + muzika (2 playera, crossfade, bus `Music`); katalog `data/audio/sounds.json`; poziv iz bilo koje klase preko `Sfx` — u igri od 2026-10-14, [[../04-experience/audio-direction\|audio-direction]] | Autoload + AudioStreamPlayer pool, učitavanje u threadu |
| **AdManager** | Rewarded callbacks | Plugin singleton (M7) |
| **IAPManager** | Purchase flow | Plugin (launch) |

## Data flow

```
RunScene (run_controller.gd)
  → (run_end) → GameState.finish_run(sjemena, coini, pad, vrijeme)
  → GameState.save_player_save()
  → LootScreen (GameState.go_to_scene)
  → hub / CampScene / MergeArena
  → merge/upgrade mutira GameState (i njegove domene)
  → GameState.save_player_save() ili save_player_save_soon()
```

*Ažurirano 2026-12-25:* tok prepisan prema kodu; `SaveManager.save()` i `add_orbs()` ne postoje. `save_player_save_soon()` (Arena) snima jednom 0,5 s kasnije, u pozadinskoj niti. `GameState.go_to_scene()` prije promjene scene isprazni odgođeni save.

## Scene organizacija (`game/`)

```
game/
├── project.godot
├── scenes/
│   ├── main.tscn
│   ├── run/
│   ├── camp/
│   ├── ui/
│   └── tutorial/
├── scripts/
│   ├── autoload/
│   └── systems/
├── assets/
│   ├── sprites/
│   ├── audio/
│   └── fonts/
└── export/          # export presets (gitignore binaries)
```

*Ažurirano 2026-12-25:* ovo je bio plan. Danas nema `scenes/main.tscn`, `scenes/tutorial/`, `scripts/systems/` ni `export/`. Scene su u `scenes/{camp,meta,run,ui}/` + `main_menu.tscn`. Skripte su po oblasti (`scripts/autoload`, `economy`, `run`, `camp`, `ui`, `monetization`, `analytics`, `seasons`, `visual`, `dev` …). Podaci su u `data/*.json`, testovi u `test/`, a `export_presets.cfg` je u korijenu `game/`.

## Odluke

| Pitanje | Odluka |
|---------|--------|
| ECS vs OOP | **Scene tree + skripte** — dovoljno za scope |
| Save format | JSON u `user://` (`player_save.json`, uz `.tmp` / `.bak`; Android Auto Backup uključen od builda 21) |
| Online | Ne u v1 |
| `game/` folder | Nakon [[CHECKPOINT|CHECKPOINT]] Sekcija A ✅ |

## Otvorena pitanja

- [x] Resource (.tres) za level config vs JSON — *ažurirano 2026-12-25:* u praksi JSON u `game/data/` (npr. `data/run_levels/levels.json`); `.tres` se za config ne koristi
- [ ] Object pooling za orbs — implement u greyboxu ako FPS padne

## Povezano

- [[engine-odluka|engine-odluka]]
- [[platforme|platforme]]
- [[../06-production/CHECKPOINT|CHECKPOINT]]
