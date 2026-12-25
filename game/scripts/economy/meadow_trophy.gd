## Build 23 · D3 — sezonski trofej (vijenac livade). Owned by GameState as `meadow_trophies`.
##
## Kad svih 13 mjesta na polju sezone izraste (GameState.meadow_grown: svaka vrsta mjesta ima
## dovoljno IKAD uzgojenih ★3), na polju se pojavi vijenac; jedan tap da COINS jednom po sezoni.
## „Dobijeno" se ne čuva — izvedeno je iz uzgojenog, koje nikad ne pada (prodaja, otključavanje),
## pa je trofej trajan. Čuva se samo kad je nagrada uzeta: {season_id: unix}. Bez tajmera i roka.
## Plan: docs/06-production/build-23/ember-fen-trofej.md § D3.
class_name MeadowTrophyDomain
extends RefCounted

## Jednokratna nagrada po sezoni (Journal claim istih 6 vrsta = 330, Level Path L5 = 200, L10 = 400).
const COINS := 300

## season_id → unix sekunde claima.
var claimed: Dictionary = {}

## Untyped on purpose — see cosmetics.gd for why.
var _owner: Variant


func _init(owner: Variant) -> void:
	_owner = owner


func reset() -> void:
	claimed = {}


## Stari save nema ključ → ništa nije uzeto (vijenac sa claimom čeka na punom polju).
func apply_from_save(data: Dictionary) -> void:
	reset()
	var raw: Variant = data.get("meadow_trophies", {})
	if not raw is Dictionary:
		return
	for season_id in raw:
		var sid := str(season_id)
		if sid.is_empty():
			continue
		claimed[sid] = maxi(1, int(raw[season_id]))


func to_save_dict() -> Dictionary:
	return {"meadow_trophies": claimed.duplicate()}


func is_claimed(season_id: String) -> bool:
	return claimed.has(season_id)


## Upiše claim i vrati COINS; 0 kad je već uzeto ili nema sezone. Da li je polje puno provjerava
## pozivalac (GameState.claim_meadow_trophy) — domena ne zna za mjesta ni uzgoj.
func claim(season_id: String, now: int) -> int:
	if season_id.is_empty() or claimed.has(season_id):
		return 0
	claimed[season_id] = maxi(1, now)
	return COINS
