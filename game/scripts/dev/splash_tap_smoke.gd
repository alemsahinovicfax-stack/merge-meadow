extends SceneTree

## Review N-48 (2026-12-31): tap sa splasha ne smije okinuti dugme Homea.
## Hub se pravi kao main_scene (kao cold_start_probe): u _initialize se doda u root, pa autoloadi i hub
## dobiju _ready istim redom kao u igri. Dok traje prvi frejm huba (_finish_boot gradi Home, splash je
## još na ekranu) glavni thread ne čita ulaz: Android dodir drži u redu i preda ga na početku sljedećeg
## frejma. Ovdje isto: pravi InputEventScreenTouch kroz Input.parse_input_event usred prvog frejma
## (odmah poslije _finish_boot), a Input ga drži do sljedećeg flush-a ulaza.
## Očekivano: tap sa splasha ne okine Play; tap kad je Home na ekranu okine Play tačno jednom.
## MM_BOOT_PREFETCH=1: pravi hladan start (SceneRouter sam uključi zaštitu); bez toga je uključi smoke.

const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const SETTLE_FRAMES := 12

var _hub: Node
var _play: Control
var _fired := 0


func _initialize() -> void:
	var gs := root.get_node_or_null("GameState")
	var router := root.get_node_or_null("SceneRouter")
	if gs == null or router == null:
		_finish(1, "GameState / SceneRouter missing")
		return
	gs.set("skip_debug_season_unlock", true)
	# Home igrača koji je prošao uvod (bez vodiča preko Play-a).
	gs.ready.connect(func() -> void: gs.set("tutorial_complete", true), CONNECT_ONE_SHOT)
	var cold := OS.get_environment("MM_BOOT_PREFETCH") == "1"
	if not cold and router.has_method("guard_boot_touches"):
		router.call("guard_boot_touches")
	print("splash_tap_smoke cold_start=%s guard=%s accumulated_input=%s" % [cold,
			router.has_method("guard_boot_touches"), Input.use_accumulated_input])
	var packed := load(HUB_SCENE) as PackedScene
	_hub = packed.instantiate()
	# Signal ready dolazi poslije hubovog _ready, pa ovaj poziv stoji u redu iza _finish_boot.
	_hub.ready.connect(func() -> void: _during_first_frame.call_deferred(), CONNECT_ONE_SHOT)
	root.add_child(_hub)
	current_scene = _hub


func _during_first_frame() -> void:
	_play = _hub.find_child("PlayButton", true, false) as Control
	if _play == null:
		_finish(1, "Play button missing after the hub's first frame")
		return
	print("splash_tap_smoke first frame: process_frames=%d booted=%s play=%s" % [
			Engine.get_process_frames(), str(_hub.get("_booted")), str(_play.get_global_rect())])
	_play.connect("pressed", func() -> void: _fired += 1)
	var at := _play.get_global_rect().get_center()
	_tap(at)
	_check.call_deferred(at)


func _check(splash_at: Vector2) -> void:
	await process_frame
	var on_target := _play.is_visible_in_tree() and _play.get_global_rect().has_point(splash_at)
	for i in SETTLE_FRAMES:
		await process_frame
	var splash_fired := _fired
	var later := -1
	if is_instance_valid(_play) and _play.is_visible_in_tree():
		_tap(_play.get_global_rect().get_center())
		for i in SETTLE_FRAMES:
			await process_frame
		later = _fired - splash_fired
	print("splash_tap_smoke splash_tap_fired=%d later_tap_fired=%d splash_tap_on_play=%s" % [
			splash_fired, later, on_target])
	if not on_target:
		_finish(1, "the splash tap was not on the Play button (the check is not valid)")
	elif splash_fired != 0:
		_finish(1, "a tap made while the splash was on screen fired Play %d time(s)" % splash_fired)
	elif later != 1:
		_finish(1, "a tap after Home appeared must fire Play once (got %d)" % later)
	else:
		_finish(0, "")


## Pravi dodir (pritisak + puštanje) kroz Input: stiže na ekran pri sljedećem flush-u ulaza.
func _tap(at_canvas: Vector2) -> void:
	var at := root.get_final_transform() * at_canvas
	for down: bool in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = at
		ev.pressed = down
		Input.parse_input_event(ev)


func _finish(code: int, why: String) -> void:
	print("splash_tap_smoke OK" if code == 0 else "splash_tap_smoke FAIL: %s" % why)
	quit(code)
