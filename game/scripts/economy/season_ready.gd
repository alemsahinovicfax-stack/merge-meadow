extends RefCounted

## Build 24 (§ 8.8 · D9 + F2): sljedeća besplatna sezona je „spremna" kad igrač ima coine ≥
## cijene i ★3 ≥ uslova (2500 / 40, 4500 / 45, 6500 / 50) — isto pravilo kao dugme Unlock
## (GameState.can_unlock_free). Plaćene teme nikad nisu „sljedeća besplatna".
##   · tačka na tabu Home (HomeNews `season_ready`) i na kartici sezone (Home i Camp) dok igrač ne
##     otvori karticu te sezone na Homeu; ugašena ostaje ugašena do sljedeće promjene stanja
##     (sezona prestane biti spremna — npr. coini potrošeni — pa opet postane spremna);
##   · poruka „{Season} is ready to unlock!" na Homeu jednom po sezoni (zauvijek).
## Save: `season_ready_seen` {season_id: true} (tačka viđena) i `season_ready_toast`
## {season_id: true} (poruka prikazana); oba opciona, stari save = prazno.
## Owned by GameState as `season_ready`. Bez class_name (preload).
## Pod-plan: docs/06-production/build-24/journal-sezona.md.

const SAVE_KEY := "season_ready_seen"
const TOAST_KEY := "season_ready_toast"
const S_READY := "%s is ready to unlock!"

var seen: Dictionary = {}
var toasted: Dictionary = {}

## Untyped on purpose — see cosmetics.gd for why.
var _owner: Variant


func _init(owner: Variant) -> void:
	_owner = owner


func apply_from_save(data: Dictionary) -> void:
	seen = _bool_dict(data.get(SAVE_KEY, {}))
	toasted = _bool_dict(data.get(TOAST_KEY, {}))


func to_save_dict() -> Dictionary:
	return {SAVE_KEY: seen.duplicate(), TOAST_KEY: toasted.duplicate()}


func reset() -> void:
	seen.clear()
	toasted.clear()


## Sezona koja se sada može otključati ("" = nijedna).
func ready_id() -> String:
	var sid := str(_owner.next_locked_free_id())
	if sid.is_empty() or not bool(_owner.can_unlock_free(sid)):
		return ""
	return sid


func is_ready(season_id: String) -> bool:
	return not season_id.is_empty() and season_id == ready_id()


## Tačka gori: spremna sezona (ili baš `season_id`) koju igrač još nije otvorio. Usput zaboravi
## „viđeno" za sezone koje više nisu spremne (promjena stanja) — hub ovo čita jednom u sekundi.
func dot_on(season_id: String = "") -> bool:
	_forget_stale()
	var r := ready_id()
	if r.is_empty() or (not season_id.is_empty() and season_id != r):
		return false
	return not bool(seen.get(r, false))


## Igrač je otvorio karticu spremne sezone: tačka se gasi. True = promjena (snimiti).
func mark_seen(season_id: String) -> bool:
	if not is_ready(season_id) or bool(seen.get(season_id, false)):
		return false
	seen[season_id] = true
	_owner.save_player_save_soon()
	return true


## Poruka na Homeu jednom po sezoni: id spremne sezone koja je još nije dobila (i zapamti), ili "".
func take_toast() -> String:
	var r := ready_id()
	if r.is_empty() or bool(toasted.get(r, false)):
		return ""
	toasted[r] = true
	_owner.save_player_save_soon()
	return r


static func toast_text(season_name: String) -> String:
	return S_READY % season_name


func _forget_stale() -> void:
	if seen.is_empty():
		return
	var r := ready_id()
	var changed := false
	for sid in seen.keys():
		if str(sid) != r:
			seen.erase(sid)
			changed = true
	if changed:
		_owner.save_player_save_soon()


static func _bool_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if raw is Dictionary:
		for k in raw:
			if bool(raw[k]):
				out[str(k)] = true
	return out
