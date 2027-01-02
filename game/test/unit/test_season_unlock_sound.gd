## S2 B (plan-ugradnje § 6.2, U0b): kupljena sezona (coini ili Play) zvuči kao besplatna — poslije
## zvuka kupovine `unlock` SEASON_UNLOCK_DELAY (0,3 s) kasnije, na jednom mjestu (AudioManager), i
## tačno jednom: Camp kartica koja uz kupovinu sama pusti `unlock` ne daje drugi.
## Uz to Sfx korak lanca: `bloom_step` za tier T2 / T3 diže ton +2 / +4 polutona (step = tier − 1),
## T1, ručni tap i Reduce motion su tihi (novi-zvukovi.md § bloom_step).
## Pravi autoloadi (GUT ide s --audio-driver Dummy, ništa se ne čuje); save se vraća (bazna klasa).
extends "res://test/unit/game_state_test_base.gd"

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const MOONLIT := "season_pack_moonlit_warren"
const HINT := "booster_merge_hint"
## Tajmer od 0,3 s + rezerva za spor headless frejm.
const AFTER_DELAY := 0.5

var _am: Node
var _iap: Variant
var _was_enabled := true
var _was_rm := false
## [sound_id, msec] svakog puštenog zvuka (AudioManager.played).
var _log: Array = []


func before_each() -> void:
	super.before_each()
	_am = get_tree().root.get_node("AudioManager")
	_iap = get_node("/root/IAPManager")
	_was_enabled = bool(_am.get("enabled"))
	_was_rm = bool(_gs.reduce_motion)
	_gs.reduce_motion = false
	_am.set("enabled", true)
	CONFIG.iap_override = 0
	_reset_audio()
	_log.clear()
	_am.played.connect(_on_played)


func after_each() -> void:
	if _am.played.is_connected(_on_played):
		_am.played.disconnect(_on_played)
	_reset_audio()
	_am.set("enabled", _was_enabled)
	_gs.reduce_motion = _was_rm
	CONFIG.iap_override = -1
	super.after_each()
	_gs.load_player_save()


func _reset_audio() -> void:
	_am.call("stop_all_sfx")
	(_am.get("_last_ms") as Dictionary).clear()
	(_am.get("_chain") as Dictionary).clear()
	# Tajmer prethodnog testa se poništi istim serialom koji koristi AudioManager.
	_am.set("_season_unlock_serial", int(_am.get("_season_unlock_serial")) + 1)
	_am.set("_season_unlock_pending", false)


func _on_played(id: String) -> void:
	_log.append([id, Time.get_ticks_msec(), Engine.get_process_frames()])


func _count(id: String) -> int:
	var n := 0
	for e in _log:
		if e[0] == id:
			n += 1
	return n


func _first_ms(id: String) -> int:
	for e in _log:
		if e[0] == id:
			return int(e[1])
	return -1


func _fresh_owner(coins: int) -> void:
	_gs.merge_hint_owned = false
	_gs.clear_owned_paid_seasons()
	_gs.revoke_iap_cosmetics()
	_gs.reset_seasons_to_s1()
	_gs.wallet_coins = coins


func _buy_moonlit() -> void:
	_fresh_owner(int(_iap.get_coin_price(MOONLIT)) + 10)
	_log.clear()
	assert_true(str(_iap.buy_with_coins(MOONLIT)).begins_with("Purchased"), "coin purchase of a season")


func test_coin_season_purchase_plays_spend_then_unlock() -> void:
	_buy_moonlit()
	assert_eq(_count("coins_spend"), 1, "coin purchase sound right away")
	assert_eq(_count("unlock"), 0, "unlock waits for the delay")
	assert_true(bool(_am.call("is_season_unlock_pending")))
	await wait_seconds(AFTER_DELAY)
	assert_eq(_count("unlock"), 1, "exactly one unlock after the purchase")
	assert_false(bool(_am.call("is_season_unlock_pending")))
	var gap := _first_ms("unlock") - _first_ms("coins_spend")
	assert_between(gap, 250, 480, "unlock ~0.3 s after coins_spend (got %d ms, log %s)" % [gap, str(_log)])


func test_camp_card_unlock_is_absorbed() -> void:
	# Camp kartica (season_link_card._on_purchase_completed) pusti `unlock` u istom trenutku.
	_buy_moonlit()
	Sfx.play("unlock")
	assert_eq(_count("unlock"), 0, "the card's unlock is replaced by the scheduled one")
	await wait_seconds(AFTER_DELAY)
	assert_eq(_count("unlock"), 1, "still one unlock")


func test_unlock_before_schedule_still_once() -> void:
	# Kartica koja bi zvuk pustila prije AudioManagerove veze: zakazani udari u cooldown (600 ms).
	_fresh_owner(int(_iap.get_coin_price(MOONLIT)) + 10)
	_log.clear()
	Sfx.play("unlock")
	assert_true(str(_iap.buy_with_coins(MOONLIT)).begins_with("Purchased"))
	await wait_seconds(AFTER_DELAY)
	assert_eq(_count("unlock"), 1, "one unlock when the card played first")


func test_iap_season_purchase_plays_ok_then_unlock() -> void:
	_am.call("_on_purchase_completed", MOONLIT)
	assert_eq(_count("purchase_ok"), 1, "Play purchase sound")
	assert_eq(_count("coins_spend"), 0)
	await wait_seconds(AFTER_DELAY)
	assert_eq(_count("unlock"), 1, "IAP season purchase gets the same unlock")


func test_booster_purchase_has_no_unlock() -> void:
	_fresh_owner(int(_iap.get_coin_price(HINT)) + 10)
	_log.clear()
	assert_true(str(_iap.buy_with_coins(HINT)).begins_with("Purchased"))
	assert_eq(_count("coins_spend"), 1)
	assert_false(bool(_am.call("is_season_unlock_pending")), "not a season")
	await wait_seconds(AFTER_DELAY)
	assert_eq(_count("unlock"), 0, "booster purchase stays modest")


func test_free_unlock_plays_immediately() -> void:
	Sfx.play("unlock")
	assert_eq(_count("unlock"), 1, "free season unlock (Stage / Camp) is unchanged")


# --- bloom_step: korak = tier − 1 ---

func _bloom_pitch() -> float:
	var best: AudioStreamPlayer = null
	for p in _am.get("_pool"):
		var q := p as AudioStreamPlayer
		if q.playing and str(q.get_meta("sfx", "")) == "bloom_step":
			best = q
	return best.pitch_scale if best != null else -1.0


func _bloom(tier: int) -> float:
	_reset_audio()
	assert_true(Sfx.bloom_step(tier), "T%d plays" % tier)
	return _bloom_pitch()


func test_bloom_step_raises_pitch_per_tier() -> void:
	if not (_am.get("_sfx") as Dictionary).has("bloom_step"):
		pending("bloom_step not in the catalog")
		return
	var t2 := _bloom(2)
	var t3 := _bloom(3)
	var t4 := _bloom(4)
	var two := pow(2.0, 2.0 / 12.0)
	var four := pow(2.0, 4.0 / 12.0)
	assert_between(t2, 0.99 * two - 0.001, 1.01 * two + 0.001, "T2 = step 1 = +2 st (%.4f)" % t2)
	assert_between(t3, 0.99 * four - 0.001, 1.01 * four + 0.001, "T3 = step 2 = +4 st (%.4f)" % t3)
	assert_between(t4, 0.99 * four - 0.001, 1.01 * four + 0.001, "max_steps 2 caps higher tiers (%.4f)" % t4)
	assert_gt(_count("bloom_step"), 2)


func test_bloom_step_silent_cases() -> void:
	_reset_audio()
	assert_false(Sfx.bloom_step(1), "T1 is carried by the tap / opening")
	assert_false(Sfx.bloom_step(3, true), "manual tier tap is silent")
	_gs.reduce_motion = true
	assert_false(Sfx.bloom_step(3), "Reduce motion: T3 at once, no step sound")
	_gs.reduce_motion = false
	assert_eq(_count("bloom_step"), 0)
