---
type: tehnicko
status: aktivan
milestone: M7
tags: [tehnicko, godot, resursi, save]
povezano:
  - _index
  - ../arhitektura
  - ../../02-design/ekonomija
ai_sažetak: "preload vs load; config je u praksi JSON u game/data/; save igrača radi GameState: user://player_save.json uz .tmp, .bak, corrupt-* i Android Auto Backup."
---

# Resursi i save

> ~~⚠️ **M6 greybox nema save.** M7 slice: minimalni `user://player_save.json` v1 u `GameState` (vidi [[../../02-design/spec-vertical-slice|spec §5]]).~~
> *Ažurirano 2026-12-25:* save postoji od M7 i radi ga `GameState` — vidi [[#Save danas — GameState]] dolje.

## preload vs load

| | Kad | Ponašanje |
|---|-----|-----------|
| `preload("res://...")` | putanja fiksna | Učita se pri kompajliranju skripte; brže |
| `load("res://...")` | putanja dinamična (runtime) | Učita se kad se linija izvrši |

```gdscript
const OrbScene := preload("res://scenes/run/orb.tscn")   # uvijek treba
var skin := load("res://skins/%s.tres" % skin_id)         # dinamično
```

## Custom Resource za config (.tres)

Za level/balans podatke koristi tipizirani `Resource` umjesto magičnih brojki u kodu. Lako se uređuje u Inspectoru i verzionira.

```gdscript
# level_config.gd
extends Resource
class_name LevelConfig

@export var duration: float = 75.0
@export var scroll_speed: float = 400.0
@export var spawn_interval: float = 1.2
@export var obstacle_chance: float = 0.25
```

Snimiš instance kao `res://data/levels/level_01.tres`. Balans brojke usklađuj s [[../../02-design/ekonomija|ekonomija]] i `ekonomija-balans.csv`.

> Otvoreno pitanje iz [[../arhitektura|arhitektura]]: `.tres` vs JSON za level config. Za **statični dizajnerski config** → `.tres` (tipizirano, Inspector). Za **igračev save** → JSON (vidi dolje).
>
> *Ažurirano 2026-12-25:* u igri je config ipak **JSON** u `game/data/` (npr. `data/run_levels/levels.json`, koji čita `RunLevelLibrary`); `LevelConfig` iz primjera gore ne postoji. Release kapija provjerava da su `data/*.json` u paketu.

## Save igrača — JSON u `user://`

`user://` je jedina lokacija u koju build smije pisati (na Androidu app-private folder).

~~Primjer `SaveManager.gd` (autoload, `user://save.json`, `save_game()` / `load_game()`).~~ *Ažurirano 2026-12-25:* `SaveManager` nikad nije napravljen i `save.json` ne postoji. Stari primjer je skinut jer je pisao direktno preko fajla (bez `.tmp` / `.bak`). Pravi kod je ispod.

### Save danas — GameState

Provjereno u `game/scripts/autoload/game_state.gd` (2026-12-25):

- **Fajl:** `user://player_save.json`, JSON s poljem `version` (`SAVE_VERSION`, sada 12).
- **Pisanje** (`_write_save_atomic`): tekst ide u `player_save.json.tmp`. Prethodni čitljiv fajl se kopira u `player_save.json.bak` (pokvaren živi fajl ne gazi dobar `.bak`). Onda se `.tmp` preimenuje preko živog fajla — na Androidu atomično (build 21, 10f2).
- **Kad:** `save_player_save()` snima odmah. `save_player_save_soon()` (Arena) snima jednom 0,5 s kasnije, u pozadinskoj niti. Pauza, zatvaranje i `go_to_scene()` isprazne odgođeni save.
- **Čitanje** (`load_player_save`, u `_ready`): redom živi fajl, pa `.tmp`, pa `.bak`. Save vraćen iz rezerve odmah postaje živi fajl.
- **Nečitljiv save:** fajlovi se preimenuju u `player_save.corrupt-<unix>*.json` (ništa se ne briše). Igra kreće ispočetka i hub jednom kaže igraču (`save_lost_notice`). Ako ni preimenovanje ne uspije, igra ne prepisuje fajl.
- **Domene:** klase u `scripts/economy/` (`LevelPathDomain`, `CrystalStashDomain`, `SeedBagDomain`, `ArenaDomain`, `SeasonsDomain` …) imaju `to_save_dict()` / `apply_from_save()`. GameState ih spaja u `_build_save_text()` / `_apply_save_dict()`. Pomoć za parsiranje: `save_dict_utils.gd` (`SaveDictUtils`). Strukturne migracije: `save_migrations.gd` (`SaveMigrations`).
- **Reset epoch:** `SAVE_RESET_EPOCH` — povećanje briše napredak svim igračima pri updateu (samo Android). Poslije objave ga ne diraj.
- **Postavke** nisu u saveu: `user://settings.cfg` (`UiSettings`, `ConfigFile`). Red analitike je posebno: `user://analytics.json`.
- **Android Auto Backup** (build 21, 10f4): `user_data_backup/allow=true` u sva tri Android preseta (`export_presets.cfg`). Android nosi `user://` na igračev Google Drive i vraća ga pri instalaciji s istim Google računom. Kapija provjerava `allowBackup="true"` u manifestu; vraćanje na pravom telefonu (`adb shell bmgr backupnow …`) — provjeriti.

## Pravila

- **Nikad** ne piši u `res://` u buildu — read-only na uređaju.
- Save nakon svake bitne promjene stanja (loot dodijeljen, merge, upgrade).
- Validiraj učitane podatke (verzija save-a, tipovi) — igrač može imati stari format. *Ažurirano 2026-12-25:* na `master` (build 22) save iz **novije** verzije igre se još ne odbija (`_apply_save_dict` odbija samo `version < 1`). Ispravka za build 23 je na grani `claude/in-app-review-tech-1e71f2` (commit b85be95): save iz novije verzije se učita, ali se nikad ne prepisuje, i hub traži update. Kad se grana spoji, ovaj red ažurirati.
- Bez servera u v1 ([[../arhitektura|arhitektura]]) — sve lokalno.

## Povezano

- [[../arhitektura|arhitektura]] — autoloadi, GameState (~~SaveManager~~ ne postoji)
- [[../../06-production/build-21/P02-10f-hitno|P02-10f-hitno]] — sigurniji save i Auto Backup (build 21)
- [[../../02-design/ekonomija|ekonomija]] — brojke koje idu u config
- [[_index|← Godot priručnik]]
