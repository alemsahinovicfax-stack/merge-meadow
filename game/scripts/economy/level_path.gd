## Level Path domain (design_handoff_level_path). Owned by GameState as `level_path_domain`.
## Napredak je po sezoni: level 1…25 je kamen na kojem Pip stoji, 26 = put završen
## („complete": Play ponovo igra level 25, nagrade se ne daju ponovo). Nagrade na 5 / 10 /
## 15 / 20 / 25 se ne daju same — kad je level pređen, sanduk čeka tap i Claim (claim()).
##
## Save: "season_levels" {id: 1…26} i "season_level_rewards" {id: [5, 10, …]}. Stari save
## ima samo globalni "run_level": prelazi na sezonu u kojoj se igralo (active_season_id),
## ograničen na COMPLETE — pređeni nagradni leveli tada čekaju Claim (odluka 2026-10-20).
## Težina: level N iste je težine u svakoj sezoni (RunLevelLibrary.get_level(N)).
##
## Endless sezone (balans ciklus 1, 2026-10-21): otključa se kad je level ENDLESS_UNLOCK_LEVEL
## pređen (Pip stoji na 16) — isti trenutak kad nagrada 15 postane spremna. Rekord (najduže
## preživljeno, s) je po sezoni: "season_endless_best". Trenutak otključavanja na putu (CD B2) se
## pokaže jednom po sezoni: "season_endless_seen" [id…].
## Build 23 (B15): Endless ciljevi (EndlessGoals, 1:00–5:00) pređeni po sezoni:
## "season_endless_goals" {id: [60, 120, …]} — svaki cilj daje coine jednom.
## Review N-12: ciljevi idu po STVARNO odigranom vremenu (Brisk kreće od sata 2:00), a rekord po
## satu — najduže odigrano po sezoni je "season_endless_played" {id: s}. Sezona bez reda (stari
## save, prije Briska) uzima rekord, jer je tada sat bio isto što i odigrano.
##
## Build 24 (BAL-01, Second wind): padovi zaredom na kamenu na kojem Pip stoji, po sezoni —
## "season_fail_streak" {id: {level, fails}}. Prolaz levela briše red; RunLevelLibrary od broja
## padova računa koliko prepreka otpada (samo kad je Second wind uključen).
class_name LevelPathDomain
extends RefCounted

const EndlessGoalsScript := preload("res://scripts/economy/endless_goals.gd")

## FIX-TEL-4 (2026-11-14): 25 levela (bilo 20). Stari save s 21 („put završen") sada stoji na
## levelu 21 i nastavlja; uzeti sanduci ostaju uzeti.
const LEVELS := 25
const COMPLETE := LEVELS + 1
const REWARD_LEVELS: Array[int] = [5, 10, 15, 20, 25]
## [T3 cvjetova, coina, koji cvijet sezone: 0 = prvi ★2, 1 = drugi ★2, 2 = ★3 (UiCamp.UP_SLOT_STAR3)].
## FIX-TEL-4: 10 × prvi ljubičasti, 15 i 20 × drugi ljubičasti, 5 i 10 × zlatni; coini kao prije,
## level 25 daje 2000.
const REWARDS := {5: [10, 200, 0], 10: [15, 400, 1], 15: [20, 600, 1], 20: [5, 1000, 2], 25: [10, 2000, 2]}
const ENDLESS_UNLOCK_LEVEL := 15

const STATE_DONE := "done"
const STATE_CURRENT := "current"
const STATE_LOCKED := "locked"
const REWARD_LOCKED := "reward_locked"
const REWARD_READY := "reward_ready"
const REWARD_CLAIMED := "reward_claimed"

var levels: Dictionary = {}
var claimed: Dictionary = {}
var endless_best: Dictionary = {}
var endless_seen: Array[String] = []
## B15: id sezone → pređeni ciljevi (sekunde, rastuće).
var endless_goals: Dictionary = {}
## N-12: id sezone → najduže stvarno odigrano vrijeme Endlessa (s).
var endless_played: Dictionary = {}
var fail_streak: Dictionary = {}

var _owner: Variant


func _init(owner: Variant) -> void:
	_owner = owner


func apply_from_save(data: Dictionary) -> void:
	levels.clear()
	claimed.clear()
	endless_best.clear()
	endless_seen.clear()
	endless_goals.clear()
	endless_played.clear()
	fail_streak.clear()
	var raw_levels: Variant = data.get("season_levels", null)
	if raw_levels is Dictionary:
		for id in raw_levels:
			levels[str(id)] = clampi(int(raw_levels[id]), 1, COMPLETE)
	elif data.has("run_level"):
		var old := int(data.get("run_level", 1))
		var sid := str(data.get("active_season_id", SeasonCatalog.DEFAULT_SEASON_ID))
		if old > 1 and not sid.is_empty():
			levels[sid] = clampi(old, 1, COMPLETE)
	var raw_claimed: Variant = data.get("season_level_rewards", {})
	if raw_claimed is Dictionary:
		for id in raw_claimed:
			var list: Array[int] = []
			if raw_claimed[id] is Array:
				for n in raw_claimed[id]:
					var v := int(n)
					if REWARDS.has(v) and not list.has(v):
						list.append(v)
			list.sort()
			claimed[str(id)] = list
	var raw_best: Variant = data.get("season_endless_best", {})
	if raw_best is Dictionary:
		for id in raw_best:
			endless_best[str(id)] = maxf(0.0, float(raw_best[id]))
	var raw_seen: Variant = data.get("season_endless_seen", [])
	if raw_seen is Array:
		for id in raw_seen:
			if not endless_seen.has(str(id)):
				endless_seen.append(str(id))
	var raw_goals: Variant = data.get("season_endless_goals", {})
	if raw_goals is Dictionary:
		var valid := EndlessGoalsScript.secs()
		for id in raw_goals:
			var list: Array[int] = []
			if raw_goals[id] is Array:
				for n in raw_goals[id]:
					var v := int(n)
					if valid.has(v) and not list.has(v):
						list.append(v)
			list.sort()
			if not list.is_empty():
				endless_goals[str(id)] = list
	var raw_played: Variant = data.get("season_endless_played", {})
	if raw_played is Dictionary:
		for id in raw_played:
			var v: Variant = raw_played[id]
			if v is float or v is int:
				endless_played[str(id)] = maxf(0.0, float(v))
	var raw_streak: Variant = data.get("season_fail_streak", {})
	if raw_streak is Dictionary:
		for id in raw_streak:
			var row: Variant = raw_streak[id]
			if row is Dictionary and int(row.get("fails", 0)) > 0:
				fail_streak[str(id)] = {
					"level": clampi(int(row.get("level", 1)), 1, LEVELS),
					"fails": clampi(int(row.get("fails", 0)), 0, 999),
				}


func to_save_dict() -> Dictionary:
	var out_claimed := {}
	for id in claimed:
		out_claimed[id] = (claimed[id] as Array).duplicate()
	return {
		"season_levels": levels.duplicate(),
		"season_level_rewards": out_claimed,
		"season_endless_best": endless_best.duplicate(),
		"season_endless_seen": endless_seen.duplicate(),
		"season_endless_goals": _goals_save(),
		"season_endless_played": endless_played.duplicate(),
		"season_fail_streak": fail_streak.duplicate(true),
	}


func _goals_save() -> Dictionary:
	var out := {}
	for id in endless_goals:
		out[id] = (endless_goals[id] as Array).duplicate()
	return out


func reset() -> void:
	levels.clear()
	claimed.clear()
	endless_best.clear()
	endless_seen.clear()
	endless_goals.clear()
	endless_played.clear()
	fail_streak.clear()


## 1…25, ili 26 kad je put završen.
func level_of(season_id: String) -> int:
	return clampi(int(levels.get(season_id, 1)), 1, COMPLETE)


## Level koji Play igra (complete → ponovo 25).
func play_level_of(season_id: String) -> int:
	return mini(level_of(season_id), LEVELS)


func is_complete(season_id: String) -> bool:
	return level_of(season_id) >= COMPLETE


func set_level(season_id: String, level: int) -> void:
	if season_id.is_empty():
		return
	levels[season_id] = clampi(level, 1, COMPLETE)


## Build 24 · Second wind: padova zaredom na `level` u sezoni (0 ako je niz na drugom levelu).
func fail_streak_of(season_id: String, level: int) -> int:
	var row: Variant = fail_streak.get(season_id, {})
	if row is Dictionary and int(row.get("level", 0)) == level:
		return int(row.get("fails", 0))
	return 0


## Pad na kamenu na kojem Pip stoji: +1 (ili 1 ako je niz bio na drugom levelu). Vraća novi broj.
func note_fail(season_id: String, level: int) -> int:
	if season_id.is_empty() or level < 1:
		return 0
	var n := fail_streak_of(season_id, level) + 1
	fail_streak[season_id] = {"level": level, "fails": n}
	return n


## Level pređen (ili put promijenjen): niz padova u sezoni počinje ispočetka.
func clear_fail_streak(season_id: String) -> void:
	fail_streak.erase(season_id)


## Uspješan kampanjski run: Pip ide na sljedeći kamen. Vraća [from, to] ili [] (već complete).
func advance(season_id: String) -> Array:
	var from := level_of(season_id)
	if from >= COMPLETE:
		return []
	set_level(season_id, from + 1)
	return [from, from + 1]


func is_endless_unlocked(season_id: String) -> bool:
	return level_of(season_id) > ENDLESS_UNLOCK_LEVEL


## Pređeno levela prema otključavanju Endlessa (prsten na zaključanom dugmetu): 0…15.
func endless_progress(season_id: String) -> int:
	return clampi(level_of(season_id) - 1, 0, ENDLESS_UNLOCK_LEVEL)


## Prvi put kad je Endless sezone otključan na putu (skok 15 → 16): true jednom, pa zapamti.
func take_endless_unlock_moment(season_id: String) -> bool:
	if season_id.is_empty() or endless_seen.has(season_id) or not is_endless_unlocked(season_id):
		return false
	endless_seen.append(season_id)
	return true


func endless_best_of(season_id: String) -> float:
	return float(endless_best.get(season_id, 0.0))


## Upiše preživljeno vrijeme Endlessa; true kad je novi rekord sezone.
func record_endless(season_id: String, sec: float) -> bool:
	if season_id.is_empty() or sec <= endless_best_of(season_id):
		return false
	endless_best[season_id] = sec
	return true


# --- B15 · Endless ciljevi ---

## Pređeni ciljevi sezone (sekunde, rastuće).
func endless_goals_of(season_id: String) -> Array[int]:
	var out: Array[int] = []
	for n in endless_goals.get(season_id, []):
		out.append(int(n))
	return out


## Upiše ciljeve koje preživljeno vrijeme `sec` dostiže; vraća samo nove (sekunde). Coine daje
## GameState.finish_run (jednom — pređen cilj se ne vraća).
func reach_endless_goals(season_id: String, sec: float) -> Array[int]:
	if season_id.is_empty():
		return [] as Array[int]
	var done := endless_goals_of(season_id)
	var fresh := EndlessGoalsScript.reached(sec, done)
	if fresh.is_empty():
		return fresh
	done.append_array(fresh)
	done.sort()
	endless_goals[season_id] = done
	return fresh


## N-12: najduže stvarno odigrano vrijeme Endlessa sezone. Bez reda → rekord (stari save: prije
## Briska je sat bio isto što i odigrano, pa rekord iz vremena prije ciljeva i dalje plati).
func endless_played_best_of(season_id: String) -> float:
	if endless_played.has(season_id):
		return float(endless_played[season_id])
	return endless_best_of(season_id)


## N-12: kraj Endless runa — ciljevi do max(odigrano u ovom runu, najduže odigrano), pa se upiše
## najduže odigrano. Zove se PRIJE record_endless: sezona bez reda inače bi uzela sat Brisk runa.
func reach_endless_goals_played(season_id: String, played_sec: float) -> Array[int]:
	if season_id.is_empty():
		return [] as Array[int]
	var best := maxf(maxf(0.0, played_sec), endless_played_best_of(season_id))
	endless_played[season_id] = best
	return reach_endless_goals(season_id, best)


## Sljedeći cilj sezone → {"sec", "coins"}; {} kad su svi pređeni.
func next_endless_goal(season_id: String) -> Dictionary:
	return EndlessGoalsScript.next_goal(endless_goals_of(season_id))


func claimed_of(season_id: String) -> Array[int]:
	var out: Array[int] = []
	for n in claimed.get(season_id, []):
		out.append(int(n))
	return out


static func cp_state(n: int, level: int) -> String:
	if n < level:
		return STATE_DONE
	if n == level:
		return STATE_CURRENT
	return STATE_LOCKED


static func reward_state_for(n: int, level: int, taken: Array) -> String:
	if n >= level:
		return REWARD_LOCKED
	return REWARD_CLAIMED if taken.has(n) else REWARD_READY


func reward_state(season_id: String, n: int) -> String:
	return reward_state_for(n, level_of(season_id), claimed_of(season_id))


func ready_list(season_id: String) -> Array[int]:
	var out: Array[int] = []
	for n in REWARD_LEVELS:
		if reward_state(season_id, n) == REWARD_READY:
			out.append(n)
	return out


func has_ready(season_id: String) -> bool:
	return not ready_list(season_id).is_empty()


## Koji T3 cvijet sezone daje sanduk n (★2 ili ★3 vrsta).
func reward_flower(season_id: String, n: int) -> String:
	if not REWARDS.has(n):
		return ""
	return _owner.season_flower_by_slot(season_id, int(REWARDS[n][2]))


## Nagrada N: T3 cvijet sezone (stash + Album) i coini. Vraća {flower, flowers, coins} ili {}.
func claim(season_id: String, n: int) -> Dictionary:
	if reward_state(season_id, n) != REWARD_READY:
		return {}
	var r: Array = REWARDS[n]
	var flower: String = reward_flower(season_id, n)
	var list := claimed_of(season_id)
	list.append(n)
	list.sort()
	claimed[season_id] = list
	if not flower.is_empty():
		_owner.crystal_stash_domain.add_many(flower, int(r[0]))
		_owner.record_star3_in_album(flower)
	_owner._add_coins(int(r[1]), "path")
	return {"flower": flower, "flowers": int(r[0]) if not flower.is_empty() else 0, "coins": int(r[1])}
