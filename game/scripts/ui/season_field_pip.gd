extends Control

## HOME-14 LIFE-D — Pip na SeasonField. FSM i dalje živi na SeasonField;
## ovdje je host za UiPip (design_handoff_pip): hop u profilu, idle / sniff / sleep.
## FIX-TEL-9c: pivot = stopala (sredina dna) — SeasonField skalira host po dubini (perspektiva),
## a stopala ostaju na `position + pivot_offset`.
## Build 24 · § 8.5 (D2): play_life — idle varijanta / kihanje / divljenje / sezonska interakcija
## (tiho, najviše jedan zvuk). Svaki novi klip prvo vrati rekvizite i fx u mirovanje: tap ili
## poklon usred sezonske ne ostavlja leptira u zraku. Reduce motion (Q3): hod bez skakutanja —
## Pip klizi u mirnoj pozi profila.
## Build 24 · § 12.5 (D7): hold_seed — poslije runa Pip drži najbolje sjeme u skupljenim šapama.

const PIP_SIDE := 190.0
const HeldSeed := preload("res://scripts/ui/pip_held_seed.gd")
## Sjeme u koordinatama `body` (šape su na ±22, −30): iznad šapa, malo preko brade.
const HOLD_SEED_POS := Vector2(0.0, -42.0)
## Između glave (z 6) i šapa (z 8): šape prekriju donji dio sjemena.
const HOLD_SEED_Z := 7
## Šape skupljene kao kad hvata laticu (sg_petal 1,4–2,4 s): pomak od mirovanja i ugao.
const HOLD_ARM_SHIFT := Vector2(8.0, -6.0)
const HOLD_ARM_DEG := 40.0
## Gradnja pogleda za hod unaprijed (_prebuild_walk): toliko s poslije riga, pa opet dok igrač dira.
const PREBUILD_WALK_SEC := 3.0
const PREBUILD_WALK_TRIES := 10

var actor: UiPip
var _pose: String = "walk"
var _walking: bool = false
var _last_x: float = 0.0
var _apply_playing: bool = false
var _spawning: bool = false
var _held: Node2D = null
## Sjeme koje Pip treba držati i kad se rig tek pravi (atlas još nije spreman).
var _hold_want: String = ""
## Review N-18: sjeme koje je Pip držao kad je krenuo apply klip (Ormar) — vrati se u šape kad
## klip završi (polje i dalje broji „drži nalaz“). Prazno = ništa; drop_seed ga briše.
var _hold_after_apply: String = ""
var _arms_posed: bool = false
var _prebuild_tries: int = 0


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
	var want := _hold_want
	set_pose(_pose, _walking)
	if not want.is_empty():
		hold_seed(want)
	_prebuild_walk_soon()


## FPS b24 (Otvoreno 3): pogled za hod (profil) se gradi unaprijed, dok je Pip polja skriven
## (polje zatvoreno) i igrač ne dira ekran. Inače ga gradi prvi hod poslije prvog otvaranja
## polja, u frejmu kraja otvaranja (5–9 ms). Vidljiv Pip ga gradi kao i prije, prvim hodom.
func _prebuild_walk_soon() -> void:
	if not is_inside_tree() or _prebuild_tries >= PREBUILD_WALK_TRIES:
		return
	_prebuild_tries += 1
	get_tree().create_timer(PREBUILD_WALK_SEC).timeout.connect(_prebuild_walk)


func _prebuild_walk() -> void:
	if actor == null or not is_instance_valid(actor) or not is_inside_tree() or actor.is_visible_in_tree():
		return
	if UiActivity.busy():
		_prebuild_walk_soon()
		return
	actor.prebuild_view("side")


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
	var keep := _hold_want
	_apply_playing = true
	actor.set_view("front")
	_begin_clip(0.0, -1)
	_hold_after_apply = keep
	actor.play("apply")
	actor.loop_id = "idle"
	# Klip se nije pustio (nema ga u biblioteci): kraja neće biti — sjeme odmah nazad u šape.
	if not actor.is_playing("apply"):
		_on_actor_done(&"apply")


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


## Build 24 · § 12.5: Pip drži sjeme (licem prema igraču, šape skupljene). Zove se POSLIJE
## set_pose("idle"): svaka nova poza / klip (_begin_clip) ga spremi.
func hold_seed(type_id: String) -> void:
	_hold_want = type_id
	_ensure_actor()
	if actor == null or type_id.is_empty():
		return
	var body := actor.nodes.get("body") as Node2D
	if body == null:
		return
	if _held == null or not is_instance_valid(_held) or _held.get_parent() != body:
		_held = HeldSeed.new()
		_held.name = "HeldSeed"
		_held.z_as_relative = true
		body.add_child(_held)
	_held.z_index = HOLD_SEED_Z
	_held.position = HOLD_SEED_POS
	_held.call("setup", type_id)
	_pose_arms(true)


## Pip spremi sjeme (animated: kratko smanjenje, bez Reduce motiona) i spusti šape.
func drop_seed(animated: bool = true) -> void:
	_hold_want = ""
	_hold_after_apply = ""
	if _held != null and is_instance_valid(_held) and bool(_held.get("held")):
		_held.call("put_away", animated)
	_pose_arms(false)


## Vrsta sjemena koju Pip sad drži ("" = ništa) — za FSM i testove.
func held_seed_type() -> String:
	if _held == null or not is_instance_valid(_held) or not bool(_held.get("held")) or not _held.is_visible_in_tree():
		return ""
	return str(_held.get("type_id"))


## Čvor sjemena u šapama (za testove: položaj na ekranu).
func held_seed_node() -> Node2D:
	return _held if _held != null and is_instance_valid(_held) else null


func _pose_arms(on: bool) -> void:
	if actor == null or (not on and not _arms_posed):
		return
	_arms_posed = on
	for id in ["arm_L", "arm_R"]:
		var arm := actor.nodes.get(id) as Node2D
		if arm == null:
			continue
		var rest: Array = arm.get_meta("rest", [])
		if rest.size() < 3:
			continue
		var side := 1.0 if id == "arm_L" else -1.0
		arm.position = (rest[0] as Vector2) + (Vector2(HOLD_ARM_SHIFT.x * side, HOLD_ARM_SHIFT.y) if on else Vector2.ZERO)
		arm.rotation_degrees = float(rest[1]) + (-HOLD_ARM_DEG * side if on else 0.0)


static func _is_prop(id: String) -> bool:
	return id.begins_with("fx_") or id.begins_with("prop") or id == "emote"


## Prije svakog klipa: rekviziti i fx u mirovanje (u rig.json su svi skriveni), biblioteka u skladu
## s Reduce motionom (prekidač u Settingsu ne gradi Pipa iznova), zvuk klipa (db, koliko komada).
func _begin_clip(db: float, budget: int) -> void:
	if actor == null:
		return
	drop_seed(false)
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
		if not _hold_after_apply.is_empty():
			var type_id := _hold_after_apply
			_hold_after_apply = ""
			hold_seed(type_id)


func _process(_delta: float) -> void:
	if actor == null or not _walking:
		_last_x = position.x
		return
	var dx := position.x - _last_x
	if absf(dx) > 0.4:
		actor.set_facing(dx < 0.0)
	_last_x = position.x
