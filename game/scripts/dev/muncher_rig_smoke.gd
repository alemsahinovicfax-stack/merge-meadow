extends SceneTree

## Nibbs (design_handoff_muncher_premium_pip · A) u pravoj Areni — pravila ista, klipovi po stanju:
##   rig + krtičnjak, 16 klipova, z ispod oblačića tutoriala; spava u rupi (usna preko njega);
##   buđenje „!" + baner „Muncher's awake!" + m_awake samo prvi put u sesiji; pogled lova po
##   smjeru (bočno / ← zrcaljeno / naprijed / nazad); sjemenka pobjegla = m_escaped preko lova;
##   T3 = led 1 s, zadnjih 0,25 s pucanje; prazno polje = m_doze → m_sleep_spot.
## Build 23 (#115): SAT NIBBSA VODI TEST. Kontroler Arene mu daje pravi delta frejma, pa je na
## opterećenom laptopu (frejm 100–300 ms) „0,85 s pa provjeri" znalo preskočiti cijeli prozor
## pucanja od 0,25 s. Sad test Areni ugasi _process i sam zove `tick(1/60)`: „0,8 s" = 48 tikova,
## isto na brzom i na sporom računaru. Klipovi koje završava AnimationPlayer (m_freeze → m_frozen,
## m_doze → m_sleep_spot) se čekaju kao stanje, dok sat igre stoji.

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

const CLIPS := [
	"m_sleep_nest", "m_sleep_spot", "m_wake_nest", "m_wake_spot", "m_awake", "m_hunt_front",
	"m_hunt_side", "m_hunt_back", "m_eat_front", "m_eat_side", "m_freeze", "m_frozen", "m_thaw",
	"m_doze", "m_escaped_front", "m_escaped_side",
]
## Jedan tik sata igre (s).
const DT := 1.0 / 60.0

var _backup := ""
var _failed := false
var _arena: Node
var _pest: Node
var _ticks := 0


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	if _failed:
		return
	_failed = true
	push_error("muncher_rig_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _clip() -> String:
	return str(_pest.call("get_clip"))


## n tikova sata igre odjednom (bez čekanja frejma).
func _tick(n: int = 1) -> void:
	for _i in n:
		_pest.call("tick", DT)
	_ticks += n


## Sat igre do `sec` sekundi od oznake `mark` (vrijednost _ticks u tom trenutku).
func _tick_to(mark: int, sec: float) -> void:
	_tick(maxi(0, int(round(sec / DT)) - (_ticks - mark)))


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("muncher_rig_smoke OK")
	quit(0)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	var gs := get_root().get_node("GameState")
	gs.set("tutorial_complete", true)
	gs.call("mark_arena_pest_tutorial_shown")
	gs.set("seed_bag", {})
	var err := change_scene_to_file("res://scenes/camp/merge_arena.tscn")
	if err != OK:
		_fail("arena load failed %d" % err)
		_finish()
		return
	await _frames(2)
	if not await SmokeWait.until(func() -> bool:
		return current_scene != null and current_scene.get_node_or_null("RootVBox/Playfield/MuncherPest") != null, 30.0):
		_fail("arena with MuncherPest never loaded")
		_finish()
		return
	_arena = current_scene
	_pest = _arena.get_node("RootVBox/Playfield/MuncherPest")
	# Rig se složi kad je atlas gotov (pozadinski thread; pod punim CPU-om zna trajati) — dok
	# se čeka, Arena još sama tika Nibbsa (rig se gradi iz tick → _sync_visual).
	await SmokeWait.until(func() -> bool: return _pest.call("get_rig") != null, 60.0)
	var rig: Node = _pest.call("get_rig")
	if rig == null:
		_fail("muncher rig never built (atlas)")
		_finish()
		return
	_arena.set_process(false)
	_check_data(rig)
	_pest.call("reset_to_nest")
	_tick()
	if _clip() != "m_sleep_nest" or not bool(_pest.call("is_nest_front_over")) or str(_pest.call("get_view")) != "front":
		_fail("asleep: expected m_sleep_nest under the nest lip, got %s" % _clip())

	# Buđenje (prvo u sesiji): „!" + baner, pa m_awake prije lova.
	var chips := await _spawn(4)
	var woke := _ticks
	_pest.call("on_seeds_poured", true)
	if _clip() != "m_wake_nest" or not bool(_pest.call("is_banner_showing")):
		_fail("first wake: expected m_wake_nest + banner, got %s / %s" % [_clip(), _pest.call("is_banner_showing")])
	_tick_to(woke, 0.45)
	if _clip() != "m_awake" or str(_pest.call("get_pose_key")) != "wake":
		_fail("first wake: expected the m_awake moment, got %s" % _clip())
	_tick_to(woke, 1.95)
	if not (_clip().begins_with("m_hunt_") or _clip().begins_with("m_eat_")):
		_fail("after m_awake he should hunt, got %s" % _clip())
	if bool(_pest.call("is_nest_front_over")):
		_fail("nest lip must go under him once he leaves the hole")

	_check_views(rig, chips)
	await _check_escaped(rig)
	await _check_freeze()
	await _check_sleep_and_rewake()
	_finish()


func _check_data(rig: Node) -> void:
	for id in CLIPS:
		if not bool(MuncherRig.has_anim(id)):
			_fail("clip %s missing" % id)
	var tex: Texture2D = MuncherRig.atlas()["texture"]
	if tex.get_width() > 1024 or tex.get_height() > 1024:
		_fail("muncher atlas over 1024: %dx%d" % [tex.get_width(), tex.get_height()])
	var lo := 99
	var hi := -99
	for v in ["front", "side", "back"]:
		for n in (rig.get_node(v) as Node).find_children("*", "Node2D", true, false):
			if n is Sprite2D:
				continue
			lo = mini(lo, (n as Node2D).z_index)
			hi = maxi(hi, (n as Node2D).z_index)
	var pz := int(_pest.get("z_index"))
	if lo < -4 or hi > 9 or pz + hi >= 56:
		_fail("muncher z must stay under the arena cue (56): pest %d parts %d..%d" % [pz, lo, hi])


## Sjemenke se postave odmah (_spawn_poured_chips ne animira; let iz vreće je _animate_pour).
func _spawn(n: int) -> Array:
	var list := []
	for i in n:
		list.append({"chip_id": 9700 + i, "type_id": "clover", "tier": 1})
	_arena.call("_spawn_poured_chips", list)
	await _frames(3)
	return _arena.get("_chips")


func _place(chip: Node, center: Vector2) -> void:
	var c := chip as Control
	c.position = center - c.size * 0.5


## Pogled po smjeru prema cilju (|dx| ≥ 0,8·|dy| → bočno, ← zrcaljeno; inače naprijed / nazad).
func _check_views(rig: Node, chips: Array) -> void:
	var live: Array = []
	for c in chips:
		if is_instance_valid(c):
			live.append(c)
	if live.size() < 2:
		_fail("views: not enough chips left")
		return
	var center := Vector2(540, 800)
	for c in live:
		_place(c, center + Vector2(0, 600))
	var target: Node = live[0]
	_pest.set("_state", 2)  # ArenaPest.State.HUNTING
	_pest.set("_pest_center", center)
	_pest.set("_target_chip", target)
	_place(target, center + Vector2(-380, 0))
	_tick_to(_ticks, 0.5)
	if _clip() != "m_hunt_side" or not bool(rig.get("flip")):
		_fail("target on the left: expected m_hunt_side mirrored, got %s flip %s" % [_clip(), rig.get("flip")])
	_place(target, Vector2(float(_pest.get("_pest_center").x), float(_pest.get("_pest_center").y) + 420.0))
	_tick_to(_ticks, 0.5)
	if _clip() != "m_hunt_front":
		_fail("target below: expected m_hunt_front, got %s" % _clip())
	_place(target, Vector2(float(_pest.get("_pest_center").x), float(_pest.get("_pest_center").y) - 420.0))
	_tick_to(_ticks, 0.5)
	if _clip() != "m_hunt_back":
		_fail("target above: expected m_hunt_back, got %s" % _clip())


## Cilj nestane usred lova (spojen / u korpu): „hmph" preko lova, lov ide dalje.
func _check_escaped(rig: Node) -> void:
	var target: Node = _pest.get("_target_chip")
	if target == null or not is_instance_valid(target):
		_fail("escaped: no target to merge away")
		return
	_arena.call("_remove_chip", target)
	await _frames(2)
	_tick()
	var over: AnimationPlayer = rig.get("overlay")
	if over == null or not over.is_playing() or not str(over.current_animation).begins_with("m_escaped_"):
		_fail("target merged away: expected m_escaped overlay")
	if str(_pest.call("get_pose_key")) != "hunt":
		_fail("he should keep hunting after the hmph")


## Led 1 s (GameState.ARENA_PEST_T3_FREEZE; do 2026-11-12 bio 2 s): m_freeze → m_frozen,
## zadnjih 0,25 s m_thaw, pa lov.
func _check_freeze() -> void:
	var froze := _ticks
	_pest.call("on_t3_created")
	_tick()
	if _clip() != "m_freeze":
		_fail("T3: expected m_freeze, got %s" % _clip())
	# m_freeze → m_frozen je kraj klipa (AnimationPlayer, pravo vrijeme); sat igre za to vrijeme stoji.
	var freeze_len := float(MuncherRig.anim_length("m_freeze"))
	if freeze_len > 0.4:
		_fail("T3: m_freeze should hand over to m_frozen within 0.4 s (clip %.2f s)" % freeze_len)
	await SmokeWait.until(func() -> bool: return _clip() != "m_freeze", 10.0)
	if _clip() != "m_frozen":
		_fail("T3: expected m_frozen, got %s" % _clip())
	var freeze_sec := float(root.get_node("GameState").get_script().get_script_constant_map().get("ARENA_PEST_T3_FREEZE", 1.0))
	if not is_equal_approx(freeze_sec, 1.0):
		_fail("T3 freeze should last 1 s, constant is %s" % str(freeze_sec))
	_tick_to(froze, 0.7)
	if _clip() != "m_frozen" or str(_pest.call("get_pose_key")) != "frozen":
		_fail("T3: at 0.7 s he should still be frozen solid (m_frozen), got %s" % _clip())
	_tick_to(froze, 0.8)
	if _clip() != "m_thaw" or str(_pest.call("get_pose_key")) != "frozen":
		_fail("T3: last 0.25 s should be m_thaw while still frozen, got %s" % _clip())
	_tick_to(froze, 0.95)
	if str(_pest.call("get_pose_key")) != "frozen":
		_fail("T3: the freeze must last the whole 1 s")
	_tick_to(froze, 1.05)
	if str(_pest.call("get_pose_key")) == "frozen":
		_fail("T3: freeze must end at 1 s")


## Prazno polje: m_doze → m_sleep_spot; drugo buđenje u sesiji je bez banera i bez m_awake.
func _check_sleep_and_rewake() -> void:
	for c in (_arena.get("_chips") as Array).duplicate():
		_arena.call("_remove_chip", c)
	_pest.call("on_field_chip_count_changed", 0)
	_tick()
	if _clip() != "m_doze":
		_fail("empty field: expected m_doze, got %s" % _clip())
	# m_doze → m_sleep_spot je kraj klipa (pravo vrijeme); prije je test čekao 1,1 s.
	var doze_len := float(MuncherRig.anim_length("m_doze"))
	if doze_len > 1.1:
		_fail("empty field: m_doze should hand over to m_sleep_spot within 1.1 s (clip %.2f s)" % doze_len)
	await SmokeWait.until(func() -> bool: return _clip() != "m_doze", 10.0)
	if _clip() != "m_sleep_spot":
		_fail("empty field: expected m_sleep_spot, got %s" % _clip())
	# Baner prvog buđenja odlazi sam (tween u pravom vremenu: 0,32 + 1,6 + 0,32 s). Sat igre u
	# testu ide brže od toga, pa se čeka da ode — inače bi „drugo buđenje bez banera" vidjelo stari.
	await SmokeWait.until(func() -> bool: return not bool(_pest.call("is_banner_showing")), 10.0)
	if bool(_pest.call("is_banner_showing")):
		_fail("the first-wake banner should slide away on its own")
	await _spawn(2)
	var woke := _ticks
	_pest.call("on_seeds_poured", true)
	if _clip() != "m_wake_spot" or bool(_pest.call("is_banner_showing")):
		_fail("second wake: expected m_wake_spot without banner, got %s" % _clip())
	_tick_to(woke, 0.45)
	if _clip() == "m_awake":
		_fail("second wake must not replay m_awake")
	# Nova sesija (reset u gnijezdo) → baner opet; tutorial ga može sakriti.
	_pest.call("reset_to_nest")
	_pest.call("on_seeds_poured", true)
	_tick()
	if not bool(_pest.call("is_banner_showing")):
		_fail("new session: banner should show again")
	_pest.call("hide_awake_banner")
	if bool(_pest.call("is_banner_showing")):
		_fail("hide_awake_banner should hide it")
