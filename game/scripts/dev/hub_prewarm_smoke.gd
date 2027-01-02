extends SceneTree

## U0b (plan-ugradnje § 6.2; fps-budzet-godot § 9 pravila 12, 14, 15): kuke huba za stranice redizajna.
## Shop stranica (Page_0) se zamijeni lažnom stranicom koja ima kuke i broji pozive:
##   1. hub_page_entered / hub_page_left: tačno jednom po ulasku i izlasku, ulazak prije izlaska;
##   2. hub_prewarm_step: tek poslije odgode (≥ PREWARM_PAGE_DELAY_SEC), najviše jedan komad po frejmu,
##      staje kad stranica vrati true;
##   3. dok prst radi (UiActivity.busy) i dok pager klizi — nijedan komad; prvi tek kad je hub miran
##      PREWARM_CALM_MS (ne u frejmu u kojem se prst digne / snap stane);
##   4. skup komad (> 2,5 ms) se plati pauzom: sljedeći komad tek poslije ceil(ms / 2,5) − 1 frejmova;
##      prewarm_stats broji komade preko budžeta;
##   5. stari Journal (prewarm(), bez kuke) ide kroz isti red: poslije odlaska s Journala, jednom;
##   6. draw_under_cover: stranica van ekrana ide na mjesto trenutne, iza pozadine (COVER_Z), i vrati
##      se; dodir prekine pokrov odmah, dio stranice tada dobije visible = false;
##   7. izlazak iz huba javi hub_page_left stranici na kojoj je igrač — dok je stranica još u stablu
##      (N-42: tween, get_tree() i zvuk tu rade);
##   0. N-40: ulaz u pravi Shop osvježi ga jednom (jedan refresh_shop() u frejmu ulaska). Hub zove
##      refresh_for_meta_hub pa hub_page_entered (ugovor; U4-a Journal ulazi u refreshu), a Shopova
##      kuka u istom frejmu ne radi ništa. Prvi ulaz je zagrijavanje: Looks smije javiti chrome_changed
##      za izglede koje igrač još nije vidio. U koraku 1 probna stranica: refresh tačno jednom, prije kuke.
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/hub_prewarm_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const STEPS := 6


class FakePage:
	extends Control

	var log: Array = []
	var steps_left: int = 0
	## Koliko ms troši svaki komad (vrti petlju).
	var cost_ms: float = 0.2
	var step_frames: Array[int] = []
	var step_ms: Array[int] = []
	## Ugovor ulaza (N-40): refresh_for_meta_hub jednom, pa hub_page_entered.
	var calls: Array = []
	## Za svaki hub_page_left: stranica u stablu i get_tree() radi (N-42).
	var left_in_tree: Array = []

	func hub_page_entered() -> void:
		log.append("entered")
		calls.append("entered")

	func hub_page_left() -> void:
		log.append("left")
		left_in_tree.append(is_inside_tree() and get_tree() != null)

	func refresh_for_meta_hub() -> void:
		calls.append("refresh")

	func hub_prewarm_step() -> bool:
		step_frames.append(Engine.get_process_frames())
		step_ms.append(Time.get_ticks_msec())
		var t0 := Time.get_ticks_usec()
		while float(Time.get_ticks_usec() - t0) < cost_ms * 1000.0:
			pass
		if steps_left > 0:
			steps_left -= 1
		return steps_left <= 0


## Broji `call_group("meta_hub", "refresh_top_bar")` — Shop ga zove na kraju svakog refresh_shop().
class ChromeCounter:
	extends Node

	var calls: int = 0

	func _ready() -> void:
		add_to_group("meta_hub")

	func refresh_top_bar() -> void:
		calls += 1


var _backup := ""
var _gs: Node
var _hub: Node
var _pager: SwipePager
var _host: Control
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("hub_prewarm_smoke: %s" % msg)
	print("hub_prewarm_smoke FAIL: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _go(index: int) -> void:
	_hub.call("go_to_page", index, false)
	await _frames(3)


func _await_steps(fake: FakePage, sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while fake.steps_left > 0 and Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame
	await _frames(3)


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	UiActivity.reset()
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return _finish()
	await _frames(16)
	_hub = get_nodes_in_group("meta_hub")[0]
	_pager = _hub.get_node("RootVBox/SwipePager") as SwipePager
	_host = _pager.get_pages_host()
	var main := MetaHubPages.MAIN
	var shop := MetaHubPages.SHOP
	var journal := MetaHubPages.COLLECTION
	# Sve stranice učitane (pozadina) — da zamjena Page_0 ostane zamjena.
	var t0 := Time.get_ticks_msec()
	while (_hub.get("_pages_loaded") as Array).has(false) and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	if (_hub.get("_pages_loaded") as Array).has(false):
		_fail("setup: hub pages did not load in 20 s")
		return _finish()

	# 0 · N-40: pravi Shop (refresh_for_meta_hub + hub_page_entered) — jedan refresh_shop() po ulasku;
	# prvi ulaz zagrijava (NEW izgledi), provjeravaju se drugi i treći
	await _go(main)
	var real := _host.get_node("Page_%d" % shop) as Control
	if not real.has_method("hub_page_entered") or not real.has_method("refresh_for_meta_hub"):
		_fail("setup: the real Shop should have hub_page_entered and refresh_for_meta_hub")
	var counter := ChromeCounter.new()
	root.add_child(counter)
	for visit in 3:
		counter.calls = 0
		_hub.call("go_to_page", shop, false)
		# Isti frejm: page_changed → _on_page_changed ide sinhrono.
		if visit > 0 and counter.calls != 1:
			_fail("entering the Shop (visit %d) ran refresh_shop() %d times in one frame (want 1)" % [visit + 1, counter.calls])
		await _frames(3)
		await _go(main)
	counter.queue_free()
	await _frames(2)
	_host.remove_child(real)
	var fake := FakePage.new()
	fake.name = "Page_%d" % shop
	fake.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var part := ColorRect.new()
	part.name = "Part"
	part.size = Vector2(200, 200)
	fake.add_child(part)
	_host.add_child(fake)
	_host.move_child(fake, shop)
	_pager.notify_pages_changed()
	await _go(main)
	await _wait(0.8)
	_hub.call("reset_prewarm_stats")

	# 2 · priprema poslije odgode, jedan komad po frejmu, kraj na true
	fake.step_frames.clear()
	fake.step_ms.clear()
	fake.steps_left = STEPS
	var changed_ms := Time.get_ticks_msec()
	await _go(journal)
	# Od U4-a Journal ima svoju pripremu, a trenutna stranica ide prva u redu: pod opterećenjem laptopa
	# probna stranica čeka i više od 4 s (dva pada od četiri runa). Čekanje staje čim komadi stignu.
	await _await_steps(fake, 12.0)
	if fake.step_frames.size() != STEPS:
		_fail("expected %d prewarm steps, got %d (pending %s, current %d, stats %s)" % [STEPS, fake.step_frames.size(),
			str(_hub.call("prewarm_pending")), int(_hub.call("current_page_index")), str(_hub.call("prewarm_stats"))])
	elif fake.step_ms[0] - changed_ms < int(_hub.get("PREWARM_PAGE_DELAY_SEC") * 1000.0) - 20:
		_fail("first prewarm step came %d ms after the page change (delay %.2f s)" % [fake.step_ms[0] - changed_ms, float(_hub.get("PREWARM_PAGE_DELAY_SEC"))])
	for i in range(1, fake.step_frames.size()):
		if fake.step_frames[i] == fake.step_frames[i - 1]:
			_fail("two prewarm steps in one frame (%d)" % fake.step_frames[i])
	await _frames(20)
	if fake.step_frames.size() != STEPS:
		_fail("prewarm went on after the page returned true (%d steps)" % fake.step_frames.size())
	if (_hub.call("prewarm_pending") as Array).has(shop):
		_fail("a finished page stays in the prewarm queue")

	# 3 · dok prst radi: nijedan komad
	fake.step_frames.clear()
	fake.step_ms.clear()
	fake.steps_left = 2
	_hub.call("_arm_prewarm", shop, 0.0)
	var busy_until := Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < busy_until:
		UiActivity.poke(true)
		await process_frame
	if not fake.step_frames.is_empty():
		_fail("prewarm ran while the finger was down (%d steps)" % fake.step_frames.size())
	UiActivity.reset()
	var calm_ms := Time.get_ticks_msec()
	await _await_steps(fake, 2.0)
	if fake.steps_left != 0:
		_fail("prewarm did not resume after the finger lifted")
	elif fake.step_ms[0] - calm_ms < int(_hub.get("PREWARM_CALM_MS")) - 20:
		_fail("first step %d ms after the finger lifted (hub must be calm %d ms first)" % [fake.step_ms[0] - calm_ms, int(_hub.get("PREWARM_CALM_MS"))])

	# 4 · skup komad: pauza od ceil(ms / 2,5) − 1 frejmova i statistika
	_hub.call("reset_prewarm_stats")
	fake.step_frames.clear()
	fake.step_ms.clear()
	fake.cost_ms = 6.5
	fake.steps_left = 3
	_hub.call("_arm_prewarm", shop, 0.0)
	await _await_steps(fake, 3.0)
	var gap_need := int(ceil(6.5 / float(_hub.get("PREWARM_BUDGET_MS"))))
	for i in range(1, fake.step_frames.size()):
		if fake.step_frames[i] - fake.step_frames[i - 1] < gap_need:
			_fail("a %.1f ms step must be followed by %d quiet frames (got %d)" % [fake.cost_ms, gap_need - 1, fake.step_frames[i] - fake.step_frames[i - 1] - 1])
	var st: Dictionary = _hub.call("prewarm_stats")
	var by: Dictionary = st["by_page"]
	if not by.has(shop) or int(by[shop]["steps"]) != 3 or int(by[shop]["over"]) != 3 or float(by[shop]["max_ms"]) < 6.0:
		_fail("prewarm_stats should count the expensive steps: %s" % str(by))
	if int(st["over"]) < 3 or int(st["skipped"]) < 2 * (gap_need - 1):
		_fail("prewarm_stats totals: %s" % str(st))
	fake.cost_ms = 0.2

	# 1 · ulazak i izlazak
	fake.log.clear()
	fake.calls.clear()
	await _go(shop)
	await _go(main)
	if fake.log != ["entered", "left"]:
		_fail("hub_page_entered / hub_page_left order: %s" % str(fake.log))
	if fake.calls != ["refresh", "entered"]:
		_fail("entry contract: refresh_for_meta_hub once, then hub_page_entered (%s)" % str(fake.calls))
	if fake.left_in_tree.has(false):
		_fail("hub_page_left on a page change should come while the page is in the tree")

	# 5 · stari Journal kroz isti red
	_hub.call("reset_prewarm_stats")
	await _go(journal)
	await _frames(4)
	await _go(main)
	if not (_hub.call("prewarm_pending") as Array).has(journal):
		_fail("leaving the Journal should queue its prewarm")
	await _wait(float(_hub.get("JOURNAL_PREWARM_DELAY_SEC")) + 0.6)
	st = _hub.call("prewarm_stats")
	by = st["by_page"]
	var jpage := _host.get_node("Page_%d" % journal)
	if jpage.has_method("hub_prewarm_step"):
		# Novi Journal (U4) ima kuku: priprema po komadima, ovdje samo da je krenula.
		if not by.has(journal):
			_fail("Journal with hub_prewarm_step was not prewarmed after leaving it: %s" % str(by))
	else:
		if not by.has(journal) or int(by[journal]["steps"]) != 1:
			_fail("legacy Journal prewarm() should run once after leaving it: %s" % str(by))
		if (_hub.call("prewarm_pending") as Array).has(journal):
			_fail("legacy Journal prewarm stays queued")

	# 6 · pokrov za prvo crtanje
	await _go(main)
	var cur := _host.get_node("Page_%d" % main) as Control
	var pos0 := fake.position
	var z0 := fake.z_index
	_hub.call("draw_under_cover", fake, true)
	_hub.call("draw_under_cover", part, true)
	var cover_z := int(_hub.get("COVER_Z"))
	if fake.position != cur.position or fake.z_index != cover_z or fake.z_as_relative:
		_fail("covered page should sit under the current one at z %d (pos %s vs %s, z %d)" % [cover_z, fake.position, cur.position, fake.z_index])
	if part.z_index != cover_z or not bool(_hub.call("is_drawing_under_cover", part)):
		_fail("covered part should draw at z %d" % cover_z)
	_hub.call("draw_under_cover", part, false)
	if part.z_index != 0 or not part.z_as_relative or not part.visible:
		_fail("draw_under_cover(false) should restore the part")
	_hub.call("draw_under_cover", part, true)
	await _frames(2)
	# Dodir preko providnog štita: hub ga vidi u _input (prekid pokrova, prije GUI-ja), a štit
	# pojede GUI dio — ništa na Homeu ne klikne. (Dodir van viewporta ne stiže ni do _input.)
	var shield := Control.new()
	shield.mouse_filter = Control.MOUSE_FILTER_STOP
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shield.z_index = 4000
	root.add_child(shield)
	var spot := Vector2(root.get_visible_rect().size.x * 0.5, 40.0)
	TouchDrive.press(self, spot)
	await _frames(1)
	TouchDrive.release(self, spot)
	await _frames(2)
	shield.queue_free()
	if fake.position != pos0 or fake.z_index != z0 or not fake.z_as_relative:
		_fail("a touch should put the covered page back (pos %s vs %s, z %d)" % [fake.position, pos0, fake.z_index])
	if part.visible:
		_fail("an interrupted covered part should be hidden (the page shows it again in its next step)")
	if not fake.visible:
		_fail("the page itself stays visible after an interrupted cover")
	if bool(_hub.call("is_drawing_under_cover", fake)):
		_fail("cover still active after a touch")
	UiActivity.reset()

	# 7 · izlazak iz huba
	await _go(shop)
	var log_ref: Array = fake.log
	var in_tree_ref: Array = fake.left_in_tree
	log_ref.clear()
	in_tree_ref.clear()
	real.free()
	unload_current_scene()
	await _frames(4)
	if not log_ref.has("left"):
		_fail("leaving the hub should call hub_page_left on the current page (%s)" % str(log_ref))
	elif log_ref.count("left") != 1:
		_fail("leaving the hub should call hub_page_left once (%s)" % str(log_ref))
	elif in_tree_ref.has(false):
		_fail("leaving the hub: hub_page_left came after the page left the tree (N-42: no tween / get_tree there)")
	_finish()


func _finish() -> void:
	_gs.set("reduce_motion", false)
	UiActivity.reset()
	var t0 := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("hub_prewarm_smoke FAILED")
		quit(1)
		return
	print("hub_prewarm_smoke OK")
	quit(0)
