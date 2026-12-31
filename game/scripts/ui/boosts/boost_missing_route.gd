class_name BoostMissingRoute
extends RefCounted

## U3b · FIX-TEL-9d za sva mjesta kupovine nivoa traka: fali cvijeta ili coina → poslije tresa dugmeta
## hub ode u CAMP i pokaže šta fali (meta_hub.show_missing_resources). NIKAD u Shop (Pillar 2: Camp
## pokazuje kako se do cvijeta dolazi igrom). Zovu ga Home Boosts sheet (main_menu), sheet pregleda
## (BoostTrackSheet, iz Shopa i s Homea) i Shop kartica traka (BoostTrackCard).
## Redoslijed (spec § 2c): `ui_denied` + tres dugmeta (radi pozivalac) → čekanje tres + 0,14 s
## (Reduce motion: 0,3 s) → `show_missing_resources(GameState.upgrade_shortfall(track))` (stranice
## klize, `ui_swipe`) → 0,35 s kasnije pozivalac zatvori svoj sheet bez animacije (`close_after`).
## Dva tapa zaredom = jedan prelaz (jedan prelaz u toku za cijelu igru). Otkazuje se kad pozivalac
## više nije otvoren (`still_open`), kad je hub otišao s polazne stranice ili je zaključan.

const BEAT := 0.14
const RM_WAIT := 0.3
const SHEET_CLOSE_AFTER := 0.35

static var _pending: bool = false
## Broj započetih prelaza (testovi: dupli tap = jedan prelaz).
static var started_count: int = 0


static func is_pending() -> bool:
	return _pending


## Da li za `track` uopšte nešto fali (cvijeće ili coini) u sezoni kupovine.
static func shortfall(track: String) -> Dictionary:
	var req := GameState.upgrade_shortfall(track)
	if req.is_empty() or (int(req.get("flower_need", 0)) <= 0 and int(req.get("coin_need", 0)) <= 0):
		return {}
	return req


static func meta_hub(host: Node) -> Node:
	if host == null or not host.is_inside_tree():
		return null
	var hubs := host.get_tree().get_nodes_in_group("meta_hub")
	return hubs[0] if not hubs.is_empty() else null


## Pokreni prelaz. `shake_sec` = trajanje tresa dugmeta (0 = Reduce motion / bez tresa).
## `still_open()` → bool: pozivalac je još otvoren (sheet otvoren, kartica vidljiva).
## `close_after` (opciono): zove se 0,35 s poslije prelaza ako hub nije na polaznoj stranici —
## pozivalac tad zatvori svoj sheet bez animacije. Vraća true ako je prelaz zakazan.
static func start(host: Node, track: String, shake_sec: float, still_open: Callable, close_after: Callable = Callable()) -> bool:
	if _pending:
		return false
	var hub := meta_hub(host)
	if hub == null or not hub.has_method("show_missing_resources"):
		return false
	if shortfall(track).is_empty():
		return false
	var from_page := int(hub.call("current_page_index")) if hub.has_method("current_page_index") else -1
	_pending = true
	started_count += 1
	_run(host, hub, track, shake_sec, from_page, still_open, close_after)
	return true


static func _run(host: Node, hub: Node, track: String, shake_sec: float, from_page: int, still_open: Callable, close_after: Callable) -> void:
	var wait := shake_sec + BEAT if shake_sec > 0.0 else RM_WAIT
	await host.get_tree().create_timer(wait).timeout
	_pending = false
	if not is_instance_valid(host) or not host.is_inside_tree() or not is_instance_valid(hub):
		return
	if still_open.is_valid() and not bool(still_open.call()):
		return
	if hub.has_method("current_page_index") and int(hub.call("current_page_index")) != from_page:
		return
	if hub.has_method("is_nav_locked") and bool(hub.call("is_nav_locked")):
		return
	# Stanje se moglo promijeniti dok je trajao tres — šta fali računa se ponovo.
	var req := shortfall(track)
	if req.is_empty():
		return
	if not bool(hub.call("show_missing_resources", req)):
		return
	if not close_after.is_valid():
		return
	await host.get_tree().create_timer(SHEET_CLOSE_AFTER).timeout
	if is_instance_valid(host) and host.is_inside_tree() and is_instance_valid(hub) \
			and int(hub.call("current_page_index")) != from_page:
		close_after.call()
