## Trail v2 (docs/06-production/sljedeci-build/trail-ukrasi-v2.md § 3, review N-69): povrat za izbačene
## ukrase pravim putem — fajl na disku → load_player_save → _apply_save_dict → retire_removed → save.
## Živi fajl, .tmp i .bak rezerva, dva učitavanja, id već u cosmetic_refunds, save iz novije verzije.
extends "res://test/unit/game_state_test_base.gd"

const LIVE := "user://player_save.json"
const BAK := "user://player_save.json.bak"
const TMP := "user://player_save.json.tmp"
const MUSH := "trail_mushroom_ring"
const BUNT := "trail_bunting"
const KEEP := "trail_flower_arch"

var _cos_snap: Dictionary = {}
var _wallet: int = 0


func before_each() -> void:
	super.before_each()
	_cos_snap = _gs.cosmetics.to_save_dict()
	_wallet = int(_gs.wallet_coins)
	_gs._save_unreadable = false


func after_each() -> void:
	super.after_each()
	for path in [BAK, TMP]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_gs.save_from_newer = false
	_gs.save_newer_build = 0
	_gs.save_newer_notice_seen = false
	_gs._save_newer_warned = false
	_gs.load_player_save()
	_gs.cosmetics.apply_from_save(_cos_snap)
	_gs.wallet_coins = _wallet


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Zapis povrata s diska kao {id: int} (JSON broj se čita kao float).
func _refunds_on_disk() -> Dictionary:
	var out := {}
	var r: Variant = _disk().get("cosmetic_refunds", {})
	if r is Dictionary:
		for k in r:
			out[str(k)] = int(r[k])
	return out


func _disk(path: String = LIVE) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## Save kao iz builda prije Trail v2: Mushroom Rings na sebi (equipped), Bunting kupljen, bez
## trail_enabled / cosmetic_refunds. `extra` se upiše preko (npr. build, cosmetic_refunds).
func _old_save(coins: int, looks: Array, extra: Dictionary = {}) -> String:
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	var owned := {KEEP: true}
	for iid in looks:
		owned[str(iid)] = true
	data["owned_cosmetics"] = owned
	data["equipped_cosmetics"] = {"trail": MUSH if looks.has(MUSH) else KEEP}
	for k in ["trail_enabled", "cosmetic_refunds", "cosmetic_refund_notice"]:
		data.erase(k)
	data["wallet_coins"] = coins
	data.merge(extra, true)
	return JSON.stringify(data)


func test_two_loads_refund_once() -> void:
	_remove(BAK)
	_remove(TMP)
	_write(LIVE, _old_save(100, [MUSH, BUNT]))
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 5100, "both retired decors paid back in full")
	assert_false(_gs.owns_cosmetic(MUSH))
	assert_false(_gs.owns_cosmetic(BUNT))
	assert_true(_gs.owns_cosmetic(KEEP))
	var disk := _disk()
	assert_eq(int(disk.get("wallet_coins", 0)), 5100, "coins are on disk")
	assert_false((disk.get("owned_cosmetics", {}) as Dictionary).has(MUSH), "retired look is off disk in the same write")
	assert_eq(_refunds_on_disk(), {MUSH: 2500, BUNT: 2500}, "refund record on disk")
	assert_eq(disk.get("trail_enabled", ["?"]), [], "the worn retired decor just falls off")
	# Drugo učitavanje istog fajla.
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 5100, "second load pays nothing")
	assert_eq(_gs.poll_trail_refund_notice(), "2 trail looks: +5,000 coins back", "one notice")
	assert_eq(_gs.poll_trail_refund_notice(), "")


func test_already_refunded_id_pays_nothing() -> void:
	_remove(BAK)
	_remove(TMP)
	# Npr. stari build (prije Trail v2) otvoren poslije novog: stvar je opet u owned, povrat je zapisan.
	_write(LIVE, _old_save(700, [MUSH], {"cosmetic_refunds": {MUSH: 2500}}))
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 700, "already refunded — no coins")
	assert_false(_gs.owns_cosmetic(MUSH), "but the look still leaves")
	assert_false((_disk().get("owned_cosmetics", {}) as Dictionary).has(MUSH))
	assert_eq(_gs.poll_trail_refund_notice(), "", "no notice without a refund")


func test_restore_from_tmp_refunds_once() -> void:
	_remove(LIVE)
	_remove(BAK)
	_write(TMP, _old_save(40, [BUNT]))
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 2540)
	assert_false(_gs.owns_cosmetic(BUNT))
	assert_true(FileAccess.file_exists(LIVE), "restored save became the live file")
	assert_eq(int(_disk().get("wallet_coins", 0)), 2540, "live file holds the refunded coins")
	assert_eq(_refunds_on_disk(), {BUNT: 2500})
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 2540, "no second refund after the restore")


func test_restore_from_bak_refunds_once() -> void:
	_remove(LIVE)
	_remove(TMP)
	_write(BAK, _old_save(0, [MUSH]))
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 2500)
	assert_false(_gs.owns_cosmetic(MUSH))
	assert_eq(int(_disk().get("wallet_coins", 0)), 2500)
	assert_eq(_refunds_on_disk(), {MUSH: 2500})
	assert_true(_gs.load_player_save())
	assert_eq(int(_gs.wallet_coins), 2500, "no second refund after the restore")


## Save iz novije verzije se nikad ne prepisuje: povrat je samo u memoriji ove sesije (ni coini ni
## brisanje stvari ne idu na disk), pa novija verzija poslije ažuriranja radi svoje — bez dupliranja.
func test_newer_save_refunds_in_memory_only() -> void:
	_remove(BAK)
	_remove(TMP)
	var text := _old_save(300, [MUSH], {"build": _gs.game_build() + 1})
	_write(LIVE, text)
	assert_true(_gs.load_player_save())
	assert_true(_gs.save_from_newer)
	assert_eq(int(_gs.wallet_coins), 2800, "shown in this session")
	assert_false(_gs.owns_cosmetic(MUSH))
	assert_eq(FileAccess.get_file_as_string(LIVE), text, "newer save stays byte for byte")
	assert_false(FileAccess.file_exists(BAK))


func test_migration_from_disk_keeps_the_worn_decor_on() -> void:
	_remove(BAK)
	_remove(TMP)
	_write(LIVE, _old_save(10, []))
	assert_true(_gs.load_player_save())
	assert_eq(_gs.get_enabled_trail_ids(), [KEEP] as Array[String], "old equipped trail is the one enabled")
	assert_eq(int(_gs.wallet_coins), 10, "no retired look, no refund")
	_gs.save_player_save()
	assert_eq(_disk().get("trail_enabled", []), [KEEP], "written as the new list")
	assert_eq((_disk().get("equipped_cosmetics", {}) as Dictionary).get("trail", ""), KEEP, "old key kept for old builds")
