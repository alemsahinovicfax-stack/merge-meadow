## Q11 (pregled build 24, dizajn-sljedeci-talas § 0.2): sjemenka koju igrač uhvati dok je Nibbs jede
## ipak je nestajala iz prsta — jelo od 0,5 s je teklo dalje, a kraj jela ju je brisao bez obzira na
## prst. Pravilo sada: sjemenka u prstu se nikad ne jede. Uhvaćena usred jela je spašena; uhvaćena
## dok je Nibbs već stigao do nje (jedina hrana, meta otprije) čeka puštanje.
## Pravi Nibbs (ArenaPest) i prave sjemenke; lažni domaćin samo drži listu i briše pojedene kao
## kontroler Arene (_pest_eat_chip). Arena s pravim dodirom: arena_pest_rescue_smoke.
extends GutTest


const DT := 0.016
const FIELD := Rect2(0, 0, 1080, 1500)

var _pest: ArenaPest
var _chips: Array = []
var _eaten: Array = []


func before_each() -> void:
	_chips = []
	_eaten = []
	_pest = ArenaPest.new()
	add_child_autofree(_pest)
	_pest.setup(_edible, func() -> Rect2: return Rect2(), func() -> Rect2: return FIELD, _eat)
	_pest.set_nest_position(Vector2(540, 120))
	_pest.reset_to_nest()


## Isto pravilo kao kontroler Arene (_get_edible_chips_for_pest): prst i let nisu hrana.
func _edible() -> Array:
	var out: Array = []
	for chip in _chips:
		if is_instance_valid(chip) and not chip.is_dragging() and not chip.is_auto_flying() and chip.tier <= 2:
			out.append(chip)
	return out


func _eat(chip: ArenaSeedChip) -> void:
	_eaten.append(chip)
	_chips.erase(chip)
	chip.queue_free()


func _chip(id: int, at: Vector2) -> ArenaSeedChip:
	var chip := ArenaSeedChip.new()
	add_child_autofree(chip)
	chip.setup(id, "clover", at, 1)
	chip.set_center(at)
	_chips.append(chip)
	return chip


func _touch(chip: ArenaSeedChip, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.pressed = pressed
	ev.position = Vector2(20, 20)
	chip._gui_input(ev)


func _run(sec: float) -> void:
	for _i in int(ceil(sec / DT)):
		_pest.tick(DT)


## Nibbs lovi, usta na sjemenci: prvi tick počne jelo.
func _start_eating(chip: ArenaSeedChip) -> void:
	_pest.set("_state", ArenaPest.State.HUNTING)
	_pest.set("_pest_center", chip.get_center())
	_pest.set("_target_reeval", 0.0)
	_pest.tick(DT)


func test_uncaught_seed_is_eaten_as_before() -> void:
	var a := _chip(1, Vector2(540, 700))
	_start_eating(a)
	assert_eq(_pest.get_pose_key(), "eat", "Nibbs starts eating the seed under his mouth")
	assert_true(a.is_being_eaten(), "the seed shows the eaten look")
	_run(GameState.ARENA_PEST_EAT_DURATION + 0.1)
	assert_eq(_eaten.size(), 1, "a seed nobody touches is eaten after 0.5 s")


func test_seed_grabbed_while_eaten_survives() -> void:
	var a := _chip(1, Vector2(540, 700))
	_start_eating(a)
	assert_eq(_pest.get_pose_key(), "eat", "eating started")
	_run(0.2)
	_touch(a, true)
	assert_true(a.is_dragging(), "the player holds the seed")
	_run(1.0)
	assert_true(_eaten.is_empty(), "the seed in the finger is not eaten (Q11)")
	assert_true(is_instance_valid(a) and _chips.has(a), "the seed is still on the field")
	if is_instance_valid(a):
		assert_false(a.is_being_eaten(), "the eaten look is gone")
	assert_ne(_pest.get_pose_key(), "eat", "Nibbs stopped eating")


func test_held_only_seed_waits_for_release() -> void:
	# Meta izabrana prije hvatanja; igrač drži jedinu sjemenku i Nibbs stigne do nje.
	var a := _chip(1, Vector2(540, 700))
	_pest.set("_state", ArenaPest.State.HUNTING)
	_pest.set("_pest_center", Vector2(540, 620))
	_pest.set("_target_chip", a)
	_pest.set("_target_reeval", 1.0)
	_touch(a, true)
	_run(2.0)
	assert_true(_eaten.is_empty(), "Nibbs reaches a held seed but does not eat it")
	assert_ne(_pest.get_pose_key(), "eat", "no eating while the seed is in the finger")
	_touch(a, false)
	_run(1.6)
	assert_eq(_eaten.size(), 1, "after the release the normal rules apply again (eaten)")


## C2: poslije spasa Nibbs se naduri — RESCUE_HUFF_SEC bez mete i bez hoda, pa najbliža sjemenka.
func test_rescue_huff_no_target() -> void:
	var a := _chip(1, Vector2(540, 700))
	var b := _chip(2, Vector2(640, 760))
	_start_eating(a)
	assert_eq(_pest.get_target_chip(), a, "Nibbs eats the seed under his mouth")
	_touch(a, true)
	_pest.tick(DT)
	assert_true(_pest.is_huffing(), "the rescue starts the huff")
	var at := _pest.get_center_point()
	var huff := ArenaPest.RESCUE_HUFF_SEC
	var seen_target := false
	for _i in int(floor((huff - 0.05) / DT)):
		_pest.tick(DT)
		if _pest.get_target_chip() != null:
			seen_target = true
	assert_false(seen_target, "no target for %.1f s after the rescue" % huff)
	assert_almost_eq(_pest.get_center_point().distance_to(at), 0.0, 0.01, "Nibbs stands still while he huffs")
	_run(0.15)
	assert_false(_pest.is_huffing(), "the huff ends")
	assert_eq(_pest.get_target_chip(), b, "then he goes for the nearest free seed")
	assert_true(_chips.has(a) and a.is_dragging(), "the rescued seed stays in the finger")


## C2: spašena sjemenka se vrati u pozu pod prstom (podignuta, puna boja), ne u „mirnu“ veličinu.
func test_rescued_seed_back_to_finger_pose() -> void:
	var a := _chip(1, Vector2(540, 700))
	_start_eating(a)
	await wait_seconds(0.2)
	assert_lt(a.scale.x, 0.95, "the seed shrinks while being eaten")
	_touch(a, true)
	_pest.tick(DT)
	await wait_seconds(0.3)
	assert_almost_eq(a.scale.x, ArenaSeedChip.DRAG_SCALE, 0.02, "back to the lifted size under the finger")
	assert_almost_eq(a.modulate.a, 1.0, 0.02, "full colour again")
	_touch(a, false)
	await wait_seconds(0.3)
	assert_almost_eq(a.scale.x, 1.0, 0.02, "released: normal size")


## Build 24 pregled #9: spašena sjemenka puštena odmah (brz tap, prije kraja povratka od 0,15 s)
## sjedne ravno na polje — ne ostane podignuta i nagnuta kao u prstu.
func test_quick_tap_rescue_lands_flat() -> void:
	var a := _chip(1, Vector2(540, 700))
	_start_eating(a)
	await wait_seconds(0.2)
	_touch(a, true)
	_pest.tick(DT)
	assert_false(a.is_being_eaten(), "setup: the seed is rescued")
	_touch(a, false)
	assert_false(a.is_dragging())
	await wait_seconds(0.35)
	assert_almost_eq(a.scale.x, 1.0, 0.02, "released at once: normal size")
	assert_almost_eq(a.rotation, 0.0, 0.005, "released at once: no tilt")
	assert_almost_eq(a.modulate.a, 1.0, 0.02, "full colour")
