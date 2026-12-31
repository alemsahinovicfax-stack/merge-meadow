## Companions domain, extracted from GameState (plan-arhitektura-refaktor.md
## Stage 4.1). Owned by GameState as `companions`; GameState keeps facade
## methods (is_companion_unlocked, get_active_companion_id, ...) that forward
## here, so external call sites are unchanged. Since 2026-12-31 Pip is the only
## companion (the owner removed the second one): no unlock, no picker.
class_name Companions
extends RefCounted

var active_id: String

## Untyped on purpose — see cosmetics.gd for why.
var _owner: Variant


func _init(owner: Variant) -> void:
	_owner = owner
	active_id = _owner.COMPANION_PIP


## Save migration (2026-12-31): an old save can carry "active_companion_id": "mochi" + "mochi_unlock_seen".
## The cat is removed: an unknown id loads as Pip and the old key is not read, so the next
## save drops it. No message to the player.
func apply_from_save(data: Dictionary) -> void:
	active_id = str(data.get("active_companion_id", _owner.COMPANION_PIP))
	if not is_unlocked(active_id):
		active_id = _owner.COMPANION_PIP


func to_save_dict() -> Dictionary:
	return {
		"active_companion_id": get_active_id(),
	}


func is_unlocked(companion_id: String) -> bool:
	return companion_id == _owner.COMPANION_PIP


func get_active_id() -> String:
	if is_unlocked(active_id):
		return active_id
	return _owner.COMPANION_PIP


func display_name(companion_id: String = "") -> String:
	var id: String = companion_id if not companion_id.is_empty() else get_active_id()
	return _name(id)


func _name(companion_id: String) -> String:
	if companion_id == _owner.COMPANION_PIP:
		return "Pip"
	return companion_id.capitalize()
