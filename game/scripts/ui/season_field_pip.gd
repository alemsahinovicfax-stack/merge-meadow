extends Control

## HOME-14 LIFE-D — Pip na SeasonField. FSM i dalje živi na SeasonField;
## ovdje je host za UiPip (design_handoff_pip): hop u profilu, idle / sniff / sleep.
## FIX-TEL-9c: pivot = stopala (sredina dna) — SeasonField skalira host po dubini (perspektiva),
## a stopala ostaju na `position + pivot_offset`.
## Build 24 · § 8.5 (D2): play_life — idle varijanta / kihanje / divljenje / sezonska interakcija
## (tiho, najviše jedan zvuk). Svaki novi klip prvo vrati rekvizite i fx u mirovanje: tap ili
## poklon usred sezonske ne ostavlja leptira u zraku. Reduce motion (Q3): hod bez skakutanja —
## Pip klizi u mirnoj pozi profila.

const PIP_SIDE := 190.0

var actor: UiPip
var _pose: String = "walk"
var _walking: bool = false
var _last_x: float = 0.0
var _apply_playing: bool = false
var _spawning: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(PIP_SIDE, PIP_SIDE)
	size = custom_minimum_size
	pivot_offset = Vector2(size.x * 0.5, size.y)
	z_index = 20
	_ensure_actor()
	set_process(true)


func _ensure_actor() -> void:
	if actor != null or _spawning:
		return
	_spawning = true
	var key := UiPip.equipped_skin_key()
	while not UiPip.atlas_ready(key):
		UiPip.request_atlas(key)
		await get_tree().process_frame
		if not is_inside_tree():
			_spawning = false
			return
	actor = UiPip.new()
	actor.name = "Actor"
	actor.view = "front"
	actor.box_px = PIP_SIDE
	actor.follow_equipped = true
	actor.skin = key
	add_child(actor)
	actor.place_feet_in(self)
	actor.set_loop("idle")
	if actor.body != null and not actor.body.animation_finished.is_connected(_on_actor_done):
		actor.body.animation_finished.connect(_on_actor_done)
	_spawning = false
	set_pose(_pose, _walking)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		pivot_offset = Vector2(size.x * 0.5, size.y)
		if actor != null:
			actor.place_feet_in(self)


func set_pose(pose: String, walking: bool = false, tilt_dir: float = 1.0) -> void:
	_pose = pose
	_walking = walking and pose == "walk"
	_ensure_actor()
	if actor == null:
		return
	_begin_clip(0.0, -1)
	if _walking:
		actor.set_view("side")
		actor.set_facing(tilt_dir < 0.0)
		# Build 24 (Q3): Reduce motion — idle je mirna petlja (stoji na prvoj pozi) → klizi bez hop odskoka.
		actor.set_loop("idle" if UiPip.reduce_motion() else "hop")
	elif pose == "sniff":
		actor.set_view("front")
		actor.set_facing(false)
		actor.play("sniff")
		actor.loop_id = "idle"
	elif pose == "sleep":
		actor.set_view("front")
		actor.set_facing(false)
		actor.play("fall_asleep")
		actor.loop_id = "sleep"
	else:
		actor.set_view("front")
		actor.set_facing(false)
		actor.set_loop("idle")


func get_pose() -> String:
	return _pose


func is_walking() -> bool:
	return _walking


func play_apply() -> void:
	_ensure_actor()
	if actor == null:
		return
	_apply_playing = true
	actor.set_view("front")
	_begin_clip(0.0, -1)
	actor.play("apply")
	actor.loop_id = "idle"


## Build 21 · g2: reakcija na tap (tap_giggle / tap_hop / tap_huff / tap_flop / wake) —
## licem prema igraču, pa nazad u idle. Vraća dužinu klipa (s).
func play_reaction(id: String) -> float:
	_pose = "idle"
	_walking = false
	_ensure_actor()
	if actor == null:
		return 0.0
	actor.set_view("front")
	actor.set_facing(false)
	_begin_clip(0.0, -1)
	actor.play(id)
	actor.loop_id = "idle"
	return UiPip.anim_length(id)


## Build 24 · § 8.5: interakcija na polju (licem prema igraču), pa nazad u idle. Zvuk iz klipa
## tiše (db) i najviše jedan. Vraća dužinu klipa (s); 0 kad Pip nije spreman.
func play_life(id: String, db: float = -6.0) -> float:
	_pose = "idle"
	_walking = false
	_ensure_actor()
	if actor == null:
		return 0.0
	actor.set_view("front")
	actor.set_facing(false)
	_begin_clip(db, 1)
	actor.play(id)
	actor.loop_id = "idle"
	return UiPip.anim_length(id)


## Klip koji je sad na tijelu (za testove).
func current_clip() -> String:
	if actor == null or actor.body == null:
		return ""
	return str(actor.body.current_animation)


## Vidljivi rekviziti / fx (prop, prop2, fx_*, emote) — za testove.
func visible_props() -> PackedStringArray:
	var out := PackedStringArray()
	if actor == null:
		return out
	for id in actor.nodes:
		var nd := actor.nodes[id] as Node2D
		if _is_prop(str(id)) and nd != null and nd.visible:
			out.append(str(id))
	return out


static func _is_prop(id: String) -> bool:
	return id.begins_with("fx_") or id.begins_with("prop") or id == "emote"


## Prije svakog klipa: rekviziti i fx u mirovanje (u rig.json su svi skriveni), biblioteka u skladu
## s Reduce motionom (prekidač u Settingsu ne gradi Pipa iznova), zvuk klipa (db, koliko komada).
func _begin_clip(db: float, budget: int) -> void:
	if actor == null:
		return
	if bool(actor.get("_lib_rm")) != UiPip.reduce_motion():
		var cur := actor.loop_id
		actor.build()
		actor.loop_id = cur
	actor.sfx_db = db
	actor.sfx_budget = budget
	for id in actor.nodes:
		if not _is_prop(str(id)):
			continue
		var nd := actor.nodes[id] as Node2D
		if nd == null:
			continue
		var rest: Array = nd.get_meta("rest", [])
		if rest.size() >= 3:
			nd.position = rest[0]
			nd.rotation_degrees = float(rest[1])
			nd.scale = rest[2]
		nd.visible = false
		nd.modulate.a = 1.0


func is_apply_playing() -> bool:
	if _apply_playing:
		return true
	return actor != null and actor.is_playing("apply")


func _on_actor_done(id: StringName) -> void:
	if str(id) == "apply":
		_apply_playing = false


func _process(_delta: float) -> void:
	if actor == null or not _walking:
		_last_x = position.x
		return
	var dx := position.x - _last_x
	if absf(dx) > 0.4:
		actor.set_facing(dx < 0.0)
	_last_x = position.x
