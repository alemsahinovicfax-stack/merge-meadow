## Glasovi AudioManagera u rafalu (zvuk-audit-b24 § 3, pitanja Z3 i Z4).
## Z3: rafal kratkih zvukova ne prekida fanfaru ni nagradu; one idu tek kad sviraju svih 12
## (greske-katalog #157).
## Z4: svaki coin koji već svira utiša novi za 2 dB (`stack_db` u katalogu): prva 4 coina su +3,6 dB
## iznad jednog umjesto +6, a u dužem rafalu svaki novi ide s −6 dB (≈ glasan kao fanfara).
## Testovi sviraju na pravom autoloadu (GUT ide s --audio-driver Dummy, ništa se ne čuje) i ne
## zavise od pozicije reprodukcije: Dummy driver miksa u velikim komadima, pa je pozicija grubo
## ažurirana. Sve se pusti u istom frejmu; najkraći zvuk ovdje traje 0,5 s.
extends GutTest

## Kratki zvukovi (kategorije ui / soft / game), svaki ≥ 0,5 s.
const SHORT := ["pour", "crystal_fly", "muncher_freeze", "run_go", "muncher_awake", "field_open",
	"field_close", "muncher_yawn", "ui_play", "bush", "muncher_thaw", "muncher_hmph"]
## Fanfare i nagrade (kategorije reward / big), svaki ≥ 0,7 s.
const FANFARES := ["run_finish", "unlock", "purchase_ok", "merge_t3", "field_clear", "gate_open",
	"loot_double", "discover", "gift", "upgrade", "coins_spend", "wear", "revive"]

var _am: Node
var _was_enabled := true


func before_each() -> void:
	_am = get_tree().root.get_node("AudioManager")
	_was_enabled = bool(_am.get("enabled"))
	_am.set("enabled", true)
	_reset()


func after_each() -> void:
	_reset()
	_am.set("enabled", _was_enabled)


func _reset() -> void:
	_am.call("stop_all_sfx")
	(_am.get("_last_ms") as Dictionary).clear()
	(_am.get("_chain") as Dictionary).clear()


## Pusti zvuk bez obzira na cooldown (isti zvuk više puta u istom frejmu).
func _play(id: String) -> void:
	(_am.get("_last_ms") as Dictionary).clear()
	assert_true(bool(_am.call("play", id)), "%s should play" % id)


func _voices(id: String) -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for p in _am.get("_pool"):
		var q := p as AudioStreamPlayer
		if q.playing and str(q.get_meta("sfx", "")) == id:
			out.append(q)
	return out


func _busy() -> int:
	var n := 0
	for p in _am.get("_pool"):
		if (p as AudioStreamPlayer).playing:
			n += 1
	return n


func _cat(id: String) -> String:
	return str((_am.get("_sfx") as Dictionary).get(id, {}).get("cat", ""))


func test_test_sounds_have_the_expected_categories() -> void:
	var keep: Array = _am.get("KEEP_CATS")
	assert_eq(keep, ["reward", "big"], "fanfares and rewards are kept")
	for id in SHORT:
		assert_false(_cat(id) in keep, "%s is a short sound (%s)" % [id, _cat(id)])
	for id in FANFARES:
		assert_true(_cat(id) in keep, "%s is a fanfare (%s)" % [id, _cat(id)])


## Fanfara je najstariji glas (pusti se prva, prva zauzme Sfx0) — ranije je baš ona išla.
func test_full_pool_steals_a_short_sound_not_the_fanfare() -> void:
	_play("unlock")
	for i in 11:
		_play(SHORT[i])
	assert_eq(_busy(), 12, "pool is full")
	_play(SHORT[11])
	assert_eq(_busy(), 12)
	assert_eq(_voices("unlock").size(), 1, "the fanfare keeps playing")
	assert_eq(_voices(SHORT[11]).size(), 1, "the new short sound plays")
	var left := 0
	for i in 11:
		left += _voices(SHORT[i]).size()
	assert_eq(left, 10, "one short sound made room")


func test_full_pool_new_fanfare_also_takes_a_short_sound() -> void:
	_play("unlock")
	for i in 11:
		_play(SHORT[i])
	_play("purchase_ok")
	assert_eq(_voices("unlock").size(), 1, "the first fanfare keeps playing")
	assert_eq(_voices("purchase_ok").size(), 1, "the new fanfare plays")


func test_only_fanfares_playing_steals_a_fanfare() -> void:
	for i in 12:
		_play(FANFARES[i])
	assert_eq(_busy(), 12, "pool is full of fanfares")
	_play(FANFARES[12])
	assert_eq(_busy(), 12)
	assert_eq(_voices(FANFARES[12]).size(), 1, "the new fanfare plays")
	var left := 0
	for i in 12:
		left += _voices(FANFARES[i]).size()
	assert_eq(left, 11, "one fanfare made room")


func test_same_sound_limit_still_steals_its_own_voice() -> void:
	_play("unlock")
	for i in 5:
		_play("merge")
	assert_eq(_voices("merge").size(), 3, "merge keeps its max of 3")
	assert_eq(_voices("unlock").size(), 1, "the fanfare is untouched")
	assert_eq(_busy(), 4)


# ── Z4: rafal coina ───────────────────────────────────────────────────────────

func _db(id: String) -> float:
	return float((_am.get("_sfx") as Dictionary).get(id, {}).get("db", 0.0))


## Zbir snage glasova istog zvuka (po volume_db playera), u dB iznad jednog glasa na punoj jačini.
func _burst_db(id: String) -> float:
	var power := 0.0
	for p in _voices(id):
		power += pow(10.0, (p.volume_db - _db(id)) / 10.0)
	return 10.0 * log(power) / log(10.0) if power > 0.0 else -INF


func test_only_coin_has_stack_db() -> void:
	var sfx: Dictionary = _am.get("_sfx")
	assert_almost_eq(float(sfx["coin"].get("stack_db", 0.0)), -2.0, 0.001, "coin: −2 dB per extra voice")
	for id in sfx:
		if id != "coin":
			assert_false(sfx[id].has("stack_db"), "%s plays every voice at full level" % id)


func test_each_extra_coin_is_2_db_quieter() -> void:
	var pool: Array = _am.get("_pool")
	for i in 4:
		_play("coin")
	# Prazan bazen: coini zauzmu Sfx0…Sfx3 redom.
	for i in 4:
		var p := pool[i] as AudioStreamPlayer
		assert_eq(str(p.get_meta("sfx", "")), "coin")
		assert_almost_eq(p.volume_db, _db("coin") - 2.0 * i, 0.001, "coin %d" % (i + 1))
	assert_almost_eq(_burst_db("coin"), 3.58, 0.05, "4 coins: +3.6 dB over one (was +6.0)")


func test_coin_burst_stays_under_4_db_while_it_steals_its_own_voices() -> void:
	for i in 12:
		_play("coin")
		assert_true(_voices("coin").size() <= 4, "coin keeps its max of 4")
		assert_true(_burst_db("coin") <= 3.6, "burst after coin %d: +%.2f dB" % [i + 1, _burst_db("coin")])
	assert_eq(_voices("coin").size(), 4)


func test_coin_after_the_burst_is_full_level_again() -> void:
	for i in 3:
		_play("coin")
	_reset()
	_play("coin")
	assert_almost_eq(_voices("coin")[0].volume_db, _db("coin"), 0.001, "a lone coin plays at its catalog level")


func test_other_sounds_and_caller_volume_are_unchanged() -> void:
	for i in 3:
		_play("merge")
	for p in _voices("merge"):
		assert_almost_eq(p.volume_db, _db("merge"), 0.001, "merge has no stack_db")
	_reset()
	(_am.get("_last_ms") as Dictionary).clear()
	assert_true(bool(_am.call("play", "coin", -1, 1.0, -3.0)))
	(_am.get("_last_ms") as Dictionary).clear()
	assert_true(bool(_am.call("play", "coin", -1, 1.0, -3.0)))
	var vols: Array = []
	for p in _voices("coin"):
		vols.append(p.volume_db)
	vols.sort()
	assert_almost_eq(float(vols[1]), _db("coin") - 3.0, 0.001, "first coin: catalog + caller")
	assert_almost_eq(float(vols[0]), _db("coin") - 5.0, 0.001, "second coin: catalog + caller − 2")
