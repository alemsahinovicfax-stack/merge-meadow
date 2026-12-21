## MEAD-6 — atomarni save i odbijanje pokvarenog JSON-a.
## Build 21 (10f2–3): učitavanje kad živog fajla nema (.tmp, pa .bak), pisanje bez brisanja
## živog fajla, nečitljiv save → corrupt-* + jednokratna poruka umjesto tihe igre bez snimanja.
extends "res://test/unit/game_state_test_base.gd"

const LIVE := "user://player_save.json"
const BAK := "user://player_save.json.bak"
const TMP := "user://player_save.json.tmp"


func after_each() -> void:
	super.after_each()
	for path in [BAK, TMP]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_remove_corrupt_files()
	_gs._save_unreadable = false
	_gs.save_lost_notice = false
	_gs.load_player_save()


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Ispravan save s datim brojem coina (isti oblik kao pravi, preko _build_save_text).
func _save_text_with_coins(coins: int) -> String:
	var before: int = _gs.wallet_coins
	_gs.wallet_coins = coins
	var text: String = _gs._build_save_text()
	_gs.wallet_coins = before
	return text


func _corrupt_files() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("player_save.corrupt-"):
			out.append(f)
	return out


func _remove_corrupt_files() -> void:
	for f in _corrupt_files():
		DirAccess.remove_absolute("user://" + f)


func test_save_replaces_live_file_and_keeps_backup() -> void:
	_gs._save_unreadable = false
	# .bak nastaje samo kad postoji prethodni živi fajl (čist APPDATA ga nema).
	_write(LIVE, _save_text_with_coins(1))
	_gs.wallet_coins = 4242
	_gs.save_player_save()
	var text := FileAccess.get_file_as_string(LIVE)
	var parsed: Variant = JSON.parse_string(text)
	assert_true(parsed is Dictionary)
	assert_eq(int(parsed["wallet_coins"]), 4242)
	assert_true(FileAccess.file_exists(BAK))
	assert_false(FileAccess.file_exists(TMP))


## Pisanje preko postojećeg živog fajla: novi sadržaj, prethodni u .bak, .tmp ne ostaje.
func test_write_over_existing_live_file() -> void:
	_write(LIVE, _save_text_with_coins(111))
	assert_true(_gs._write_save_atomic(_save_text_with_coins(222)))
	assert_eq(int(JSON.parse_string(FileAccess.get_file_as_string(LIVE))["wallet_coins"]), 222)
	assert_eq(int(JSON.parse_string(FileAccess.get_file_as_string(BAK))["wallet_coins"]), 111)
	assert_false(FileAccess.file_exists(TMP))


## Prekid između brisanja i preimenovanja (stari Windows put): ostali .tmp (noviji) i .bak.
func test_missing_live_loads_tmp() -> void:
	_remove(LIVE)
	_write(TMP, _save_text_with_coins(3131))
	_write(BAK, _save_text_with_coins(1010))
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 3131)
	# .tmp je postao živi fajl; .bak (stariji) ostaje netaknut.
	assert_eq(int(JSON.parse_string(FileAccess.get_file_as_string(LIVE))["wallet_coins"]), 3131)
	assert_eq(int(JSON.parse_string(FileAccess.get_file_as_string(BAK))["wallet_coins"]), 1010)
	assert_false(_gs.has_save_lost_notice())


func test_missing_live_and_tmp_loads_bak() -> void:
	_remove(LIVE)
	_remove(TMP)
	_write(BAK, _save_text_with_coins(2020))
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 2020)
	assert_true(FileAccess.file_exists(LIVE))


## Napola napisan .tmp (nečitljiv) se preskače — .bak spašava napredak.
func test_broken_tmp_falls_back_to_bak() -> void:
	_remove(LIVE)
	_write(TMP, "{\"version\": 3, \"wallet_co")
	_write(BAK, _save_text_with_coins(4040))
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 4040)
	assert_engine_error_count(1, "half-written tmp json parse")


func test_empty_live_loads_bak() -> void:
	_write(LIVE, "")
	_remove(TMP)
	_write(BAK, _save_text_with_coins(5050))
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 5050)


## Ništa nije čitljivo: fajlovi se sklone (ne brišu), igra kreće iznova, SNIMA normalno i
## jednom pokaže poruku (ključ ide u save dok igrač ne tapne OK).
func test_unreadable_save_is_quarantined_and_game_saves_again() -> void:
	_remove(TMP)
	_write(LIVE, "{")
	_write(BAK, "not json")
	assert_false(_gs.load_player_save())
	assert_false(_gs._save_unreadable)
	assert_true(_gs.has_save_lost_notice())
	assert_false(FileAccess.file_exists(LIVE))
	assert_false(FileAccess.file_exists(BAK))
	var moved := _corrupt_files()
	assert_eq(moved.size(), 2, "live + bak moved aside: %s" % str(moved))
	var kept_live := ""
	for f in moved:
		if not f.ends_with(".bak.json"):
			kept_live = FileAccess.get_file_as_string("user://" + f)
	assert_eq(kept_live, "{", "original bytes kept")
	_gs.wallet_coins = 7777
	_gs.save_player_save()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIVE))
	assert_true(saved is Dictionary)
	assert_eq(int(saved["wallet_coins"]), 7777)
	assert_true(bool(saved["save_lost_notice"]))
	_gs.clear_save_lost_notice()
	assert_false(_gs.has_save_lost_notice())
	# Očekivani šum: dva JSON parse-a nečitljivih fajlova.
	assert_engine_error_count(2, "corrupt json parse")
