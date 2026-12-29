## Shared GUT base for GameState characterization tests.
## Tests run against the live GameState autoload (same pattern scripts/dev/*_smoke.gd
## already use), which means _ready() has already loaded the developer's REAL
## user://player_save.json into memory before any test runs. Any test whose code
## path calls save_player_save() would otherwise clobber that real save file on
## disk. This base backs up the raw save file before each test and restores it
## after, so running the suite never loses real dev save progress.
## #304: a crash mid-test still leaves its state on disk, so these tests now run only with a
## scratch APPDATA (test/save_guard.gd): on the real save folder the script is skipped.
extends GutTest

const PLAYER_SAVE_PATH := "user://player_save.json"
const SaveGuard := preload("res://test/save_guard.gd")

## Untyped on purpose: GameState's script members (wallet_coins, SEED_BAG_SOFT_CAP,
## _apply_save_dict, ...) aren't part of the Node API, so a `Node`-typed var would
## fail GDScript's static member check. Variant defers member access to runtime
## (the same reason existing scripts/dev/*_smoke.gd use .get()/.set()/.call()).
var _gs: Variant
var _save_backup: String = ""
var _save_existed: bool = false


## GUT panel u editoru ne pušta pre-run hook iz .gutconfig.json — ovo je druga linija.
## GUT svaki String (i prazan) čita kao „preskoči”, pa bez razloga vraća false.
## Bez tipa povratka: GutTest.should_skip_script() ga nema, a potpis mora biti isti.
func should_skip_script():
	var reason: String = SaveGuard.refusal()
	if reason.is_empty():
		return false
	return reason


func before_each() -> void:
	_gs = get_node("/root/GameState")
	_save_existed = FileAccess.file_exists(PLAYER_SAVE_PATH)
	if _save_existed:
		var f := FileAccess.open(PLAYER_SAVE_PATH, FileAccess.READ)
		_save_backup = f.get_as_text()
		f.close()


func after_each() -> void:
	if _save_existed:
		var f := FileAccess.open(PLAYER_SAVE_PATH, FileAccess.WRITE)
		f.store_string(_save_backup)
		f.close()
	else:
		# Build 21: bez zivog fajla load_player_save vraca .tmp / .bak — test ih ne smije ostaviti.
		for path in [PLAYER_SAVE_PATH, PLAYER_SAVE_PATH + ".bak", PLAYER_SAVE_PATH + ".tmp"]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
