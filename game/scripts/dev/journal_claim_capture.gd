extends SceneTree

## Build 22 P6 (izmjene 8 i 16): slike Journala (ulazak bez skrola, ★3 „Tap!" — sjaj / titranje /
## prsten i coini poslije tapa / Reduce motion / poslije claima) i FPS mjerenje efekta.
## U4: Journal je knjiga — ★3 kartice su na stranici aktivne sezone (_top_sid); ulazak s NEW u
## četvrtoj sezoni otvori tu stranicu (spec § 3.2), pa _visit poslije ulaska otvori stranicu _top_sid.
## Hub se crta u SubViewport (MM_SIZE, npr. 1080x2400); prozor igre je samo nosač, van ekrana.
## Slike u $MM_OUT. MM_BENCH=1 → samo mjerenje (frejm bez vsynca):
##   A · nijedan ★3 ne čeka · B · svih 6 redova sezone na vrhu čeka (najgori slučaj na ekranu) ·
##   C · isto uz Reduce motion; naizmjenično po 2 s, 5 krugova (medijan, p95).
##   godot --path game --rendering-driver opengl3 -s res://scripts/dev/journal_claim_capture.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _svp: SubViewport
var _hub: Node
var _journal: Node
var _out := ""
var _tag := ""
var _gs: Node
var _top: Array = []
var _top_sid := ""
var _far := ""


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _capture(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_%s.png" % [shot, _tag])
	_svp.get_texture().get_image().save_png(path)
	print("captured ", path.get_file())


func _row(type_id: String) -> Node:
	return _journal.call("row_for", type_id)


## Stanje: ★3 za `t3` (čeka ili ne), T2 za ostatak sezone na vrhu, NEW u četvrtoj sezoni.
func _state(t3: Array, claimed: Array) -> void:
	var kept := {}
	var disc := {_far: true}
	for id in _top:
		kept[id] = 3 if t3.has(id) else 2
		disc[id] = true
	var cl := {}
	for id in claimed:
		cl[id] = true
	_gs.set("discovered_blooms", disc)
	_gs.set("collection_kept_tiers", kept)
	_gs.set("journal_t3_claimed", cl)
	_gs.set("collection_journal_pending", {_far: 1})


func _visit(top: bool = true) -> void:
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(4)
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	var t0 := Time.get_ticks_msec()
	await _frames(4)
	if top:
		(_journal.call("album") as Node).call("open_page", _top_sid, "", false)
	while bool(_journal.call("is_building")) and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	await _wait(0.5)


## Vremena frejmova (µs) za `sec` sekundi.
func _sample(sec: float) -> Array:
	var times: Array = []
	var start := Time.get_ticks_usec()
	var last := start
	while Time.get_ticks_usec() - start < int(sec * 1000000.0):
		await process_frame
		var now := Time.get_ticks_usec()
		times.append(now - last)
		last = now
	return times


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	var size_s := OS.get_environment("MM_SIZE")
	var vp_size := Vector2i(1080, 1920)
	if size_s.find("x") > 0:
		vp_size = Vector2i(int(size_s.get_slice("x", 0)), int(size_s.get_slice("x", 1)))
	_tag = "%dx%d" % [vp_size.x, vp_size.y]
	var bench := OS.get_environment("MM_BENCH") == "1"
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", 1240)
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	var order: Array = uj.call("book_pages", _gs.call("get_collection_journal_entries"))
	_top_sid = str(_gs.get("active_season_id"))
	var top_i := 0
	for i in order.size():
		if str(order[i]["sid"]) == _top_sid:
			top_i = i
	for e: Dictionary in order[top_i]["entries"]:
		_top.append(str(e["type_id"]))
	_far = str((order[(top_i + 3) % order.size()]["entries"] as Array)[0]["type_id"])
	_svp = SubViewport.new()
	_svp.size = vp_size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	_hub = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(_hub)
	await _frames(30)
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_journal = host.get_node("Page_%d" % MetaHubPages.COLLECTION)

	if bench:
		Engine.max_fps = 0
		OS.low_processor_usage_mode = false
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		# Naizmjenično A / B / C po 2 s, 5 krugova (MM_ROUNDS; šum laptopa i grijanje se podijele jednako).
		var modes := ["A", "B", "C"]
		var acc := {}
		for m in modes:
			acc[m] = []
		var rounds := int(OS.get_environment("MM_ROUNDS")) if OS.has_environment("MM_ROUNDS") else 5
		for k in rounds:
			for mode in modes:
				_gs.set("reduce_motion", mode == "C")
				_state(_top, _top if mode == "A" else [])
				await _visit()
				(acc[mode] as Array).append_array(await _sample(2.0))
		_gs.set("reduce_motion", false)
		var names := {"A": "A none waiting", "B": "B 6 waiting, animated", "C": "C 6 waiting, Reduce motion"}
		for mode in modes:
			var times: Array = acc[mode]
			times.sort()
			var n := times.size()
			var sum := 0.0
			for x in times:
				sum += float(x)
			print("journal_claim_bench %-28s median %.3f ms · avg %.3f ms · p95 %.3f ms · frames %d" % [
				names[mode], float(times[n / 2]) / 1000.0, sum / 1000.0 / n, float(times[int(n * 0.95)]) / 1000.0, n])
		CampSmokeUtil.restore_save(self, _backup)
		quit(0)
		return

	var a := str(_top[0])
	var b := str(_top[min(3, _top.size() - 1)])
	# 1. Prije: ulazak s novim cvijetom u četvrtoj sezoni, bez ★3 (ulazna stranica = ta sezona, NEW).
	_state([], [])
	await _visit(false)
	await _capture("journal_enter_top")
	# 2. ★3 čeka tap (dva reda): sjaj, iskrice, oznaka; pa trenutak titranja.
	_state([a, b], [])
	await _visit()
	# Shader i titranje se zamrznu na trenutku s iskricama (slika je uvijek ista).
	var fx: Control = _row(a).call("get_claim_fx")
	var fx_b: Control = _row(b).call("get_claim_fx")
	fx.call("freeze_at", 0.42)
	fx_b.call("freeze_at", 0.9)
	await _wait(0.3)
	await _capture("journal_claim_wait")
	fx.call("_set_wobble", false)
	fx.call("_wobble_at", 0.13)
	await _frames(2)
	await _capture("journal_claim_wobble")
	fx.call("_wobble_at", 1.0)
	fx.call("freeze_at", -1.0)
	fx_b.call("freeze_at", -1.0)
	# 3. Tap na prvi: prsten i iskre, coini lete do brojača; pa kraj.
	_row(a).call("_on_claim_tapped")
	await _wait(0.14)
	await _capture("journal_claim_burst")
	await _wait(0.24)
	await _capture("journal_claim_fly")
	await _wait(1.0)
	await _capture("journal_claim_after")
	# 4. Reduce motion: mirna zlatna ivica i „Tap!".
	_gs.set("reduce_motion", true)
	_state([a, b], [a])
	await _visit()
	await _capture("journal_claim_reduce_motion")
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)
