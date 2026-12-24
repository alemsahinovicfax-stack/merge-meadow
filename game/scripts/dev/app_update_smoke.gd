extends SceneTree

## Build 22 P15: ažuriranje s Playa na pravom hubu (autoload AppUpdate + lažni plugin).
##  1. Bez plugina (desktop / headless): hub se otvori, ništa se ne desi.
##  2. Nova verzija tokom runde u Areni (navigacija zaključana) → čeka; kraj runde → Playev ekran.
##  3. Van huba (run) nije trenutak za ažuriranje.
##  4. Igrač zatvori Playev ekran 3. dana → „Update needed" preko igre na 4 omjera ekrana: panel i
##     dugme na ekranu, tekst u najviše 3 reda, vodič čeka (is_notice_open).
##  5. Pravi dodir: tap van panela ne zatvara i ne prolazi do huba; tap na Update otvara Playev ekran.
##  6. Bez interneta na povratku u igru → ekran nestane, igra radi.
## MM_OUT (i bez --headless): PNG ekrana po omjeru, za docs (P15-slike). Uvijek --audio-driver Dummy.
## Pokretanje: godot --headless --path game -s res://scripts/dev/app_update_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const FakePlay := preload("res://scripts/dev/fake_play_update.gd")
## Ne preload: app_update.gd vuče PopupButton → HubPressable → autoload SceneRouter, kojeg još
## nema dok se ovaj skript prevodi. Konstante se čitaju iz skripte autoloada (K) u _run.
const SIZES: Array[Vector2i] = [
	Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1440, 1920), Vector2i(1080, 2160),
]

var _failed := false
var _backup := ""
var _gs: Node
var _au: Node
var _out := ""
var K: Variant = null


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("app_update_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _touch(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = pos
		ev.pressed = pressed
		root.push_input(ev, true)
		await process_frame


## Ekranska tačka (prozor) za tačku u canvasu (stretch canvas_items).
func _to_screen(p: Vector2) -> Vector2:
	return root.get_final_transform() * p


func _open_hub() -> Node:
	_gs.set("meta_hub_pending_page", MetaHubPages.MAIN)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _frames(20)
	return current_scene


func _run() -> void:
	await _frames(2)
	_gs = root.get_node("GameState")
	_au = root.get_node("AppUpdate")
	K = _au.get_script()
	_out = OS.get_environment("MM_OUT")
	if DisplayServer.get_name() == "headless":
		_out = ""

	# 1) Bez plugina.
	if bool(_au.call("has_backend")):
		_fail("desktop has no PlayAppUpdate plugin — AppUpdate must have no backend")
	var hub := await _open_hub()
	await _frames(10)
	if _au.call("screen") != null or bool(_au.call("is_blocking")):
		_fail("without the plugin nothing may show")
	if int(_au.get("phase")) != K.Phase.IDLE:
		_fail("without the plugin AppUpdate stays idle")

	var fake: FakePlay = FakePlay.new()
	root.add_child(fake)
	_au.call("set_backend", fake)

	# 2) Runda u Areni: čeka.
	hub.call("set_nav_locked", true)
	_au.call("request_check", true)
	if fake.checks != 1:
		_fail("request_check must ask Play (checks %d)" % fake.checks)
	fake.answer(K.AVAIL_READY, true, 5)
	await _wait(1.2)
	if fake.flows != 0:
		_fail("Play's update screen must not open during an Arena round")
	if int(_au.get("phase")) != K.Phase.WAITING:
		_fail("update must wait for the hub (phase %d)" % int(_au.get("phase")))
	hub.call("set_nav_locked", false)
	await _wait(1.2)
	if fake.flows != 1:
		_fail("round over → Play's update screen must open (flows %d)" % fake.flows)

	# 3) Van huba (run, loot, Camp scena) nije trenutak.
	_gs.set("meta_hub_active", false)
	if bool(_au.call("_is_safe_moment")):
		_fail("outside the hub (run) is never a safe moment")
	_gs.set("meta_hub_active", true)

	# 4) Zatvorio ga je 3. dana (pending.days 5) → naš ekran.
	fake.flow(K.FLOW_CANCELED)
	await _frames(20)
	if not bool(_au.call("is_blocking")):
		_fail("cancel from day 3 must block")
	if not bool(hub.call("is_notice_open")):
		_fail("guide lessons must wait while the update screen is up")
	for size in SIZES:
		root.size = size
		_gs.call("_apply_tall_screen")
		await _frames(12)
		await _check_screen("%dx%d" % [size.x, size.y])

	# 5) Pravi dodir.
	root.size = SIZES[0]
	_gs.call("_apply_tall_screen")
	await _frames(12)
	var modal := _au.call("screen") as Control
	if modal != null:
		var page_before := int(hub.call("current_page_index"))
		var vis := root.get_visible_rect()
		# Footer tab Camp (dno ekrana, lijevo od sredine) — iza ekrana ne smije reagovati.
		await _touch(_to_screen(Vector2(vis.size.x * 0.3, vis.size.y - 60.0)))
		await _touch(_to_screen(Vector2(vis.size.x * 0.5, 120.0)))
		await _frames(10)
		if not bool(_au.call("is_blocking")) or not bool(modal.call("is_open")):
			_fail("tapping outside must not close the update screen")
		if int(hub.call("current_page_index")) != page_before:
			_fail("a tap must not reach the hub behind the update screen")
		if fake.flows != 1:
			_fail("tapping outside must not start the update (flows %d)" % fake.flows)
		var button := modal.find_child("UpdateNeededButton", true, false) as Control
		if button == null:
			_fail("no Update button")
		else:
			await _touch(_to_screen(button.get_global_rect().get_center()))
			await _frames(5)
			if fake.flows != 2:
				_fail("Update tap must open Play's screen again (flows %d)" % fake.flows)
			fake.flow(K.FLOW_CANCELED)
			await _frames(5)
			if not bool(_au.call("is_blocking")):
				_fail("closed again → still blocked")

	# 6) Povratak bez interneta.
	_au.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	if fake.checks < 2:
		_fail("a blocked player must be re-checked on return (checks %d)" % fake.checks)
	fake.fail(-3)
	await _frames(10)
	if bool(_au.call("is_blocking")) or _au.call("screen") != null:
		_fail("offline → the update screen must go away")
	if bool(hub.call("is_notice_open")):
		_fail("guide must run again after release")

	_au.call("set_backend", null)
	_au.set("phase", K.Phase.IDLE)
	fake.queue_free()
	root.size = SIZES[0]
	_gs.call("_apply_tall_screen")
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _frames(2)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("app_update_smoke FAILED")
		quit(1)
		return
	print("app_update_smoke OK")
	quit(0)


func _check_screen(tag: String) -> void:
	var modal := _au.call("screen") as Control
	if modal == null or not bool(modal.call("is_open")) or not modal.is_visible_in_tree():
		_fail("%s: update screen must be visible" % tag)
		return
	if str(modal.get("title")) != K.TITLE:
		_fail("%s: title must be '%s'" % [tag, K.TITLE])
	var vis := root.get_visible_rect()
	var panel := (modal.get("panel") as Control).get_global_rect()
	var plate := (modal.get("plate") as Control).get_global_rect()
	if not vis.encloses(panel) or not vis.encloses(plate):
		_fail("%s: panel %s / plate %s must be on screen %s" % [tag, panel, plate, vis])
	var scrim := (modal.get("scrim") as Control).get_global_rect()
	if not scrim.encloses(vis.grow(-1.0)):
		_fail("%s: scrim %s must cover the whole screen %s" % [tag, scrim, vis])
	var lab := modal.find_child("UpdateNeededText", true, false) as Label
	if lab == null or lab.text != K.BODY:
		_fail("%s: body text missing" % tag)
	elif lab.get_line_count() > 3:
		_fail("%s: body must fit in 3 lines (%d)" % [tag, lab.get_line_count()])
	var button := modal.find_child("UpdateNeededButton", true, false) as Control
	if button == null or not panel.encloses(button.get_global_rect()):
		_fail("%s: Update button must sit inside the panel" % tag)
	print("app_update_smoke: %s visible %s panel %s" % [tag, vis.size, panel])
	if not _out.is_empty():
		await _frames(30)
		var img := root.get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(_out)
		img.save_png(_out.path_join("update_needed_%s.png" % tag))
