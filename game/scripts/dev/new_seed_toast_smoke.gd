extends SceneTree

## Build 23 (B9) — „New seed!" u runu (docs/06-production/build-23/male-stavke.md § B9):
##  1. sjemenka vrste koje nema u Journalu → kad komadi stignu do brojača, poruka „+1 Ime" ima
##     zlatni natpis „New seed!" (NewsToast) i drži duže; vrsta je poslije u Journalu;
##  2. druga sjemenka iste vrste → obična poruka (FloatPop), bez natpisa;
##  3. vrsta koja je već u Journalu → obična poruka;
##  4. twin (+2) nove vrste → jedna poruka „New seed!" s „+2";
##  5. grm sa sjemenom nove vrste → „New seed!" kad komadi grma stignu;
##  6. natpis stane u svoju kutiju (širina ≥ tekst), poruka ne izlazi desno van feeda; poruke nestanu.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s scripts/dev/new_seed_toast_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
## Feed se učitava u _run (load), ne preload: preload u -s skripti kompajlira game_state.gd prije autoloada.
const FEED_PATH := "res://scripts/ui/run_pickup_feed.gd"

var _failed: bool = false
var _backup: String = ""
var _gs: Node
var _s_new_seed: String = ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _fail(msg: String) -> void:
	_failed = true
	push_error("new_seed_toast_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	_gs = get_root().get_node("GameState")
	await _frames(2)
	_s_new_seed = str((load(FEED_PATH) as GDScript).get_script_constant_map().get("S_NEW_SEED", ""))
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("active_season_id", "country_bloom")
	# Sve vrste sezone (★1–★3), ne samo otključane: smoke sam stvara sjemenke.
	var pool: Array = (_gs.call("get_season_def", "country_bloom") as Object).get("seed_type_ids")
	if pool.size() < 4:
		_fail("country_bloom should have at least 4 seed types, got %s" % str(pool))
		_quit(1)
		return
	var known := str(pool[0])
	_gs.set("discovered_blooms", {known: true})
	_gs.set("lifetime_seeds_collected", {known: 3})
	_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	get_root().add_child(run)
	await _frames(40)
	var player: Node2D = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	run.set_process(false)
	_clear_world(run)
	var feed: Control = run.get("pickup_feed")
	if feed == null:
		_fail("run has no PickupFeed")
		_quit(1)
		return
	var at := player.position + Vector2(0, -80)

	# 1 · nova vrsta sa staze.
	var fresh := str(pool[1])
	_spawn_seed(run, at, fresh).call("collect")
	if not bool((_gs.get("discovered_blooms") as Dictionary).get(fresh, false)):
		_fail("the pickup should write %s into the Journal at once" % fresh)
	await _wait(1.2)
	var last: Variant = _last_toast(feed)
	if not _is_news(last, _s_new_seed):
		_fail("first %s should pop with „New seed!\", got %s" % [fresh, _describe(last)])
	else:
		_check_news_box(feed, last)
	var names: Dictionary = (_gs.get_script() as GDScript).get_script_constant_map().get("SEED_DISPLAY_NAMES", {})
	var name_txt := str(names.get(fresh, fresh.capitalize()))
	if not (feed.call("get_toast_texts") as PackedStringArray).has(name_txt):
		_fail("the New seed toast should still name the seed (%s)" % name_txt)

	# 2 · druga sjemenka iste vrste → obična poruka.
	_spawn_seed(run, at, fresh).call("collect")
	await _wait(1.2)
	last = _last_toast(feed)
	if not (last is FloatPop):
		_fail("second %s should be a plain toast, got %s" % [fresh, _describe(last)])

	# 3 · poznata vrsta → obična poruka.
	_spawn_seed(run, at, known).call("collect")
	await _wait(1.2)
	last = _last_toast(feed)
	if not (last is FloatPop):
		_fail("known %s should be a plain toast, got %s" % [known, _describe(last)])

	# 4 · twin nove vrste → jedna „New seed!" s „+2".
	var twin_type := str(pool[2])
	(run.get("_pickup_fx") as PickupFx).start_seed(twin_type, int(_gs.call("get_seed_rarity", twin_type)), 2, at)
	run.call("_note_new_seed", twin_type)
	_gs.call("record_seed_pickup_lifetime", twin_type, 1)
	await _wait(1.3)
	var captions: PackedStringArray = feed.call("get_news_captions")
	last = _last_toast(feed)
	if not _is_news(last, _s_new_seed):
		_fail("twin of a new species should pop „New seed!\", got %s" % _describe(last))
	elif str((last as Control).get("pop").get("text")) != "+2":
		_fail("twin New seed toast should say +2, got %s" % str((last as Control).get("pop").get("text")))
	if captions.count(_s_new_seed) > 2:
		_fail("one twin pickup must not pop several New seed toasts (%s)" % str(captions))

	# 5 · grm sa sjemenom nove vrste.
	_clear_world(run)
	var bush_type := str(pool[3])
	var bush: Node2D = run.call("_spawn_bush", 0, 400.0, {"kind": "seed", "amount": 1, "type_id": bush_type})
	if str(bush.get("reward_type_id")) != bush_type:
		_fail("forced bush should carry %s, got %s" % [bush_type, str(bush.get("reward_type_id"))])
	run.call("_on_bush_collected", bush)
	await _wait(1.6)
	last = _last_toast(feed)
	if not _is_news(last, _s_new_seed):
		_fail("bush seed of a new species should pop „New seed!\", got %s" % _describe(last))
	if not bool((_gs.get("discovered_blooms") as Dictionary).get(bush_type, false)):
		_fail("bush seed should write %s into the Journal" % bush_type)

	# 6 · poruka nestane (2,2 s + izlaz) i feed se isprazni.
	await _wait(2.8)
	if not (feed.call("get_news_captions") as PackedStringArray).is_empty():
		_fail("New seed toasts should fade out after their 2.2 s")

	run.queue_free()
	await _frames(3)
	if _failed:
		_quit(1)
		return
	print("new_seed_toast_smoke OK")
	_quit(0)


func _clear_world(run: Node) -> void:
	for c in run.get_node("World").get_children():
		c.free()


func _spawn_seed(run: Node, pos: Vector2, type_id: String) -> Node:
	var s: Node2D = (run.get("_seed_scene") as PackedScene).instantiate()
	s.position = pos
	s.call("setup", type_id, int(_gs.call("get_seed_rarity", type_id)))
	s.connect("collected", Callable(run, "_on_seed_collected"))
	run.get_node("World").add_child(s)
	return s


func _last_toast(feed: Node) -> Variant:
	var list: Array = feed.get("_toasts")
	for i in range(list.size() - 1, -1, -1):
		if is_instance_valid(list[i]):
			return list[i]
	return null


func _is_news(t: Variant, caption: String) -> bool:
	# Po natpisu, ne po imenu: druga NewsToast uz živu prvu dobije ime @Control@N.
	return t is Control and is_instance_valid(t) and str((t as Control).get("caption")) == caption


func _describe(t: Variant) -> String:
	if t == null or not is_instance_valid(t):
		return "nothing"
	return "%s (%s)" % [(t as Node).name, (t as Object).get_class()]


func _check_news_box(feed: Control, t: Control) -> void:
	var cw := float(t.call("caption_width"))
	if t.size.x + 0.5 < cw:
		_fail("New seed caption is wider (%.0f) than its toast (%.0f)" % [cw, t.size.x])
	var pop: Control = t.get("pop")
	if pop == null or pop.position.y < 40.0:
		_fail("the seed line should sit under the caption")
	if feed.size.x > 8.0 and t.position.x + t.size.x > feed.size.x + 0.5:
		_fail("New seed toast sticks out right of the feed")
