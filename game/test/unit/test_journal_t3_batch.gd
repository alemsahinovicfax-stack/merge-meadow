## U4-b: Collect N u Journalu (spec § 7) — `claim_journal_t3_batch` plati svaku ★3 nagradu jednom, po istom
## pravilu kao `claim_journal_t3`, i upiše save JEDNOM (claim po claim je bio N saveova u frejmu tapa).
## Jedan save se vidi po `.bak`: poslije jednog pisanja on je stanje prije poziva.
extends "res://test/unit/game_state_test_base.gd"

const BAK_PATH := "user://player_save.json.bak"

var _claimed: Dictionary
var _kept: Dictionary
var _coins: int


func before_each() -> void:
	super.before_each()
	_claimed = (_gs.journal_t3_claimed as Dictionary).duplicate()
	_kept = (_gs.collection_kept_tiers as Dictionary).duplicate()
	_coins = _gs.wallet_coins


func after_each() -> void:
	super.after_each()
	if not _gs.load_player_save():
		_gs.journal_t3_claimed = _claimed
		_gs.collection_kept_tiers = _kept
		_gs.wallet_coins = _coins


## Prvih n vrsta koje Journal prikazuje.
func _ids(n: int) -> Array:
	var out: Array = []
	for e in _gs.get_collection_journal_entries():
		var id := str((e as Dictionary).get("type_id", ""))
		if not id.is_empty() and not SeedCatalog.season_id_for(id).is_empty() and not out.has(id):
			out.append(id)
		if out.size() >= n:
			break
	return out


func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


func test_batch_pays_each_reward_once_with_one_save() -> void:
	var ids := _ids(4)
	assert_eq(ids.size(), 4, "the Journal should list at least 4 flowers")
	if ids.size() < 4:
		return
	var kept := {}
	for i in 3:
		kept[ids[i]] = _gs.MAX_MERGE_TIER
	kept[ids[3]] = 1
	_gs.collection_kept_tiers = kept
	_gs.journal_t3_claimed = {}
	_gs.wallet_coins = 100
	_gs.save_player_save()
	var want := 0
	for i in 3:
		want += int(_gs.journal_t3_reward(ids[i]))

	var paid: Dictionary = _gs.claim_journal_t3_batch([ids[0], ids[1], ids[0], ids[2], ids[3], "no_such_flower"])

	assert_eq(paid.size(), 3, "three ★3 flowers, each paid once (a repeated id pays nothing)")
	for i in 3:
		assert_eq(int(paid.get(ids[i], 0)), int(_gs.journal_t3_reward(ids[i])), "same amount as one claim")
		assert_true(bool(_gs.journal_t3_claimed.get(ids[i], false)), "%s is claimed" % ids[i])
	assert_false(paid.has(ids[3]), "a flower below ★3 is not paid")
	assert_false(bool(_gs.journal_t3_claimed.get(ids[3], false)))
	assert_eq(_gs.wallet_coins, 100 + want)
	var live := _json(_gs.PLAYER_SAVE_PATH)
	var bak := _json(BAK_PATH)
	assert_eq(int(live.get("wallet_coins", -1)), 100 + want, "the save holds the new wallet")
	assert_eq(int(bak.get("wallet_coins", -1)), 100, "one save only: the backup is the state before the batch")
	var bak_claimed: Dictionary = bak.get("journal_t3_claimed", {})
	for i in 3:
		assert_false(bak_claimed.has(ids[i]), "one save only: the backup has no claim of %s" % ids[i])


func test_batch_with_nothing_to_pay_does_not_save() -> void:
	var ids := _ids(2)
	if ids.size() < 2:
		fail_test("the Journal should list at least 2 flowers")
		return
	_gs.collection_kept_tiers = {ids[0]: _gs.MAX_MERGE_TIER, ids[1]: _gs.MAX_MERGE_TIER}
	_gs.journal_t3_claimed = {ids[0]: true, ids[1]: true}
	_gs.wallet_coins = 50
	_gs.save_player_save()
	var disk := FileAccess.get_file_as_string(_gs.PLAYER_SAVE_PATH)

	var paid: Dictionary = _gs.claim_journal_t3_batch(ids)

	assert_true(paid.is_empty(), "already claimed rewards are not paid again")
	assert_eq(_gs.wallet_coins, 50)
	assert_eq(FileAccess.get_file_as_string(_gs.PLAYER_SAVE_PATH), disk, "nothing paid, nothing written")


func test_batch_and_single_claim_agree() -> void:
	var ids := _ids(2)
	if ids.size() < 2:
		fail_test("the Journal should list at least 2 flowers")
		return
	_gs.collection_kept_tiers = {ids[0]: _gs.MAX_MERGE_TIER, ids[1]: _gs.MAX_MERGE_TIER}
	_gs.journal_t3_claimed = {}
	_gs.wallet_coins = 0
	var one: int = _gs.claim_journal_t3(ids[0])
	var paid: Dictionary = _gs.claim_journal_t3_batch(ids)
	assert_eq(paid.keys(), [ids[1]], "the batch skips what a single claim already took")
	assert_eq(_gs.wallet_coins, one + int(paid[ids[1]]))
