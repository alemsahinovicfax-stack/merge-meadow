## Glasovi AudioManagera kad je bazen od 12 pun (zvuk-audit-b24 § 3, pitanje Z3).
## Z3: rafal kratkih zvukova ne prekida fanfaru ni nagradu; one idu tek kad sviraju svih 12
## (greske-katalog #157).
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
