extends SceneTree

## FIX-TEL-6b (2026-12-08): s uključenim Reduce motion se u MIROVANJU ništa ne pomjera.
## Ekrani: Home (izbor sezone), polje sezone, Level Path, Camp Seeds, Camp Flowers, Arena (sjemenke
## na polju, niko ne dira), Journal, Shop. Na svakom se 90 frejmova prati svaki CanvasItem: promjena
## position / rotation / scale između frejmova = animacija (fade nije pokret). Dozvoljeno je samo ono iz
## ALLOW (igra ili stvarni napredak, ne ukras). Plus: popup s Reduce motion nikad nema scale ≠ 1,
## let nagrade puta pravi najviše jedan cvijet i jedan coin, UiMotion pravila.
## MM_REPORT=1 samo ispiše nalaze (bez pada) — za audit.
## Audit b24 (2026-12-27, reduce-motion-audit-b24): i jednokratne animacije — prsten kupovine,
## „−N” ispod coin čipa, puls coin čipa, prasak pri otključavanju u Campu, Sell all, najava levela,
## skok pregleda izgleda, skok Pipa na Level Pathu i kraći prelazi (modal, Ormar, Camp / Shop tab).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const FRAMES := 90
## Dio putanje čvora (NodePath) koji smije da se mijenja i s Reduce motion.
const ALLOW: Array[String] = [
	"Muncher", "Pest", "Nibbs",  # Muncher je dio igre (kreće se po polju)
	"ActiveIndicator",            # podloga aktivnog taba prati pager
]

var _backup := ""
var _failed := false
var _report := false
var _gs: Node
var _settings_backup := ""
const SETTINGS_CFG := "user://settings.cfg"


## load(): skripta zavisi od autoloada, pa je -s skripta ne smije vezati pri parsiranju.
func _us() -> GDScript:
	return load("res://scripts/visual/ui_settings.gd") as GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	if _report:
		print("  FOUND: ", msg)
		return
	_failed = true
	push_error("reduce_motion_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _snap(root_node: Node, out: Dictionary) -> void:
	if root_node is CanvasItem and (root_node as CanvasItem).is_visible_in_tree():
		var ci := root_node as CanvasItem
		var v: Array
		if ci is Control:
			var c := ci as Control
			# Samo pokret (položaj, rotacija, skala). Fade (modulate) je ono što Reduce motion i treba
			# da koristi umjesto pokreta — poruka koja se polako ugasi nije pokret.
			v = [c.position.round(), snappedf(c.rotation, 0.001), c.scale.snapped(Vector2(0.001, 0.001))]
		elif ci is Node2D:
			var n := ci as Node2D
			v = [n.position.round(), snappedf(n.rotation, 0.001), n.scale.snapped(Vector2(0.001, 0.001))]
		else:
			v = []
		out[root_node.get_instance_id()] = v
	for ch in root_node.get_children():
		_snap(ch, out)


func _allowed(path: String) -> bool:
	for a in ALLOW:
		if a in path:
			return true
	return false


## Koliko se čvorova pomjera (za kontrolu bez Reduce motiona).
func _count_moving(scope: Node, frames: int) -> int:
	var prev := {}
	_snap(scope, prev)
	var moved := {}
	for _i in frames:
		await process_frame
		var cur := {}
		_snap(scope, cur)
		for id in cur:
			if prev.has(id) and prev[id] != cur[id]:
				moved[id] = true
		prev = cur
	return moved.size()


func _watch(label: String, scope: Node) -> void:
	await _wait(1.2)
	var prev := {}
	_snap(scope, prev)
	var moved := {}
	for _i in FRAMES:
		await process_frame
		var cur := {}
		_snap(scope, cur)
		for id in cur:
			if prev.has(id) and prev[id] != cur[id]:
				moved[id] = int(moved.get(id, 0)) + 1
		prev = cur
	var bad: Array[String] = []
	for id in moved:
		var obj := instance_from_id(id)
		if obj == null or not (obj is Node):
			continue
		var path := str((obj as Node).get_path())
		if _allowed(path) or int(moved[id]) < 3:
			continue
		bad.append("%s (%d frames)" % [path.replace("/root/MetaHub/RootVBox/SwipePager/", ""), int(moved[id])])
	if not bad.is_empty():
		bad.sort()
		_fail("%s: %d node(s) keep moving with Reduce motion on: %s" % [label, bad.size(), ", ".join(bad.slice(0, 8))])
	else:
		print("  %s: still" % label)


func _run() -> void:
	_report = OS.get_environment("MM_REPORT") == "1"
	_gs = get_root().get_node("GameState")
	# Reduce motion kao kod igrača: upisan u settings.cfg (Settings ga pri gradnji ponovo primijeni).
	if FileAccess.file_exists(SETTINGS_CFG):
		_settings_backup = FileAccess.get_file_as_string(SETTINGS_CFG)
	var sv: Dictionary = _us().load_settings()
	sv["reduce_motion"] = true
	_us().save_settings(sv)
	await process_frame
	# --- pravila ---
	_gs.set("reduce_motion", false)
	if UiMotion.on() or UiMotion.dur(0.3) != 0.3 or UiMotion.peak(1.12) != 1.12 or UiMotion.count(5) != 5:
		_fail("UiMotion must not change anything with Reduce motion off")
	_gs.set("reduce_motion", true)
	if not UiMotion.on() or UiMotion.peak(1.12) != 1.0 or UiMotion.from_scale(0.6) != 1.0 \
			or UiMotion.shake(10.0) != 0.0 or UiMotion.fx() or UiMotion.idle_loops() or UiMotion.count(5) != 1 \
			or UiMotion.dur(0.3) >= 0.3 or UiMotion.trans(Tween.TRANS_BACK) == Tween.TRANS_BACK:
		_fail("UiMotion rules wrong with Reduce motion on")
	# U0b (redizajn): tab bez pomaka od 48 px (K7), sheet se vraća odmah, shader petlje stoje;
	# pritisak 0,08 s ostaje (igra ga ne skraćuje).
	if UiMotion.tab_slide() != 0.0 or UiMotion.sheet_snap() != 0.0 or UiMotion.still() != 1.0 \
			or not is_equal_approx(UiMotion.PRESS_SEC, 0.08):
		_fail("UiMotion redesign tokens wrong with Reduce motion on")

	# --- ekrani ---
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 900)
	_gs.set("last_daily_chest_day", "")
	_gs.set("seed_bag", {"clover": 40, "daisy": 30, "buttercup": 30, "tulip": 12})
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash["pumpkin"] = 3
	stash["tulip"] = 2
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level("country_bloom", 7)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	if await SmokeWait.hub_page(MetaHubPages.MAIN) == null:
		_failed = true
		push_error("reduce_motion_smoke: hub never loaded")
		_restore_all()
		print("reduce_motion_smoke FAILED")
		quit(1)
		return
	await _frames(2)
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("show_season", "country_bloom", false)
	await _watch("Home seasons", hub)
	stage.call("open_season_field", "country_bloom", false)
	await _wait(0.8)
	# Kontrola: bez Reduce motiona isti posmatrač mora vidjeti pokret (Pip šeta) — inače test ništa ne mjeri.
	var off: Dictionary = _us().load_settings()
	off["reduce_motion"] = false
	_us().apply(off)
	stage.get_node("%SeasonField").call("_restart_wander")
	await _wait(0.6)
	var control := await _count_moving(hub, 60)
	if control < 3:
		_fail("control: with Reduce motion OFF the field should move (got %d moving nodes)" % control)
	off["reduce_motion"] = true
	_us().apply(off)
	stage.get_node("%SeasonField").call("_restart_wander")
	await _watch("Home field", hub)
	stage.call("open_level_path", false)
	await _wait(0.8)
	await _watch("Level Path", hub)
	stage.call("close_level_path", false)
	stage.call("close_season_field", false)
	hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _watch("Camp Seeds", hub)
	var camp: Node = host.get_node("Page_%d" % MetaHubPages.CAMP)
	camp.call("_on_tab_pressed", "flowers")
	await _watch("Camp Flowers", hub)
	hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _wait(1.5)
	await _watch("Journal", hub)
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	await _watch("Shop", hub)
	hub.call("go_to_page", MetaHubPages.ARENA, false)
	await _wait(0.8)
	var arena: Node = host.get_node("Page_%d" % MetaHubPages.ARENA)
	arena.set("_pest", null)
	arena.call("_on_bag_clicked")
	await _wait(2.5)
	if (arena.get("_chips") as Array).size() < 10:
		_fail("arena should have poured seeds for the still check")
	await _watch("Arena (seeds on field)", hub)

	# --- prekidač u Settings djeluje odmah na Pipa koji već diše ---
	var sv2: Dictionary = _us().load_settings()
	sv2["reduce_motion"] = false
	_us().apply(sv2)
	await _wait(0.4)
	var ap_actor = (arena.get("arena_pip") as Node).get("actor")
	if ap_actor != null and not ap_actor.body.is_playing():
		_fail("turning Reduce motion off should resume Pip's idle loop")
	sv2["reduce_motion"] = true
	_us().apply(sv2)
	await _frames(3)
	if ap_actor != null and ap_actor.body.is_playing():
		_fail("turning Reduce motion on should stop Pip's idle loop at once")

	# --- U0b: PartMotion i SeasonAmbient (follow_reduce_motion) stoje; prekidač ih pokrene kroz
	# grupu UiMotion.RM_GROUP (Settings je zove poslije UZ; ovdje isti poziv ručno) ---
	await _redesign_loops(hub)

	# --- popup bez skale ---
	var modal: Control = (load("res://scripts/ui/popup/popup_modal.gd") as GDScript).new()
	hub.add_child(modal)
	modal.call("setup", "Test", "decision", true)
	modal.size = Vector2(1080, 1920)
	modal.call("open", true)
	var box: Control = modal.get("box")
	var max_dev := 0.0
	for _i in 12:
		await process_frame
		if box != null:
			max_dev = maxf(max_dev, absf(box.scale.x - 1.0))
	if max_dev > 0.001:
		_fail("popup box scales (%.3f off 1) with Reduce motion on" % max_dev)
	modal.queue_free()

	# --- Audit b24: jednokratne animacije s Reduce motion ---
	await _one_shots(hub)

	_restore_all()
	if _failed:
		print("reduce_motion_smoke FAILED")
		quit(1)
		return
	print("reduce_motion_smoke OK")
	quit(0)


## Vrati Reduce motion, settings.cfg i save (i kad test stane ranije).
func _restore_all() -> void:
	_gs.set("reduce_motion", false)
	if _settings_backup.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_CFG))
	else:
		var f := FileAccess.open(SETTINGS_CFG, FileAccess.WRITE)
		f.store_string(_settings_backup)
		f.close()
	CampSmokeUtil.restore_save(self, _backup)


## load(): -s skripta ne smije vezati klase koje zavise od autoloada pri parsiranju.
func _redesign_loops(hub: Node) -> void:
	var pm := PartMotion.new()
	hub.add_child(pm)
	var amb := SeasonAmbient.new()
	amb.size = Vector2(540, 960)
	amb.follow_reduce_motion = true
	hub.add_child(amb)
	amb.set_season("country_bloom", 12)
	await _frames(3)
	var m := pm.get_shader_material()
	if float(m.get_shader_parameter("still")) != 1.0 or amb.is_looping():
		_fail("redesign loops should stand still with Reduce motion on (part still %.0f, ambient looping %s)" % [float(m.get_shader_parameter("still")), amb.is_looping()])
	var off: Dictionary = _us().load_settings()
	off["reduce_motion"] = false
	_us().apply(off)
	call_group(UiMotion.RM_GROUP, "on_reduce_motion_changed")
	await _frames(2)
	if float(m.get_shader_parameter("still")) != 0.0 or (amb.particle_count() > 0 and not amb.is_looping()):
		_fail("control: redesign loops should run with Reduce motion off")
	off["reduce_motion"] = true
	_us().apply(off)
	call_group(UiMotion.RM_GROUP, "on_reduce_motion_changed")
	await _frames(2)
	if float(m.get_shader_parameter("still")) != 1.0 or amb.is_looping():
		_fail("turning Reduce motion on should stop the redesign loops at once")
	pm.queue_free()
	amb.queue_free()
	print("  redesign loops (U0b): checked")


func _new(path: String) -> Object:
	return (load(path) as GDScript).new()


## Konstanta iz res://scripts/visual/<file>.gd bez vezanja klase pri parsiranju (UiShopV2 zove IAPManager).
func _k(file: String, key: String) -> Variant:
	return (load("res://scripts/visual/%s.gd" % file) as GDScript).get_script_constant_map()[key]


## Najveće odstupanje vrijednosti od `rest` u `sec` sekundi (vrijeme, ne frejmovi: headless vrti brže od 60 fps).
func _max_dev(sec: float, getter: Callable, rest: float) -> float:
	var dev := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame
		dev = maxf(dev, absf(float(getter.call()) - rest))
	return dev


## Prelaz traje ~55 % (UiMotion.dur): vrijeme igre (zbir delta — isto što dobija tween) do uslova, rok
## `limit`. Spor frejm ne obara test (greske-katalog #115): dozvoljen je jedan frejm preko.
func _expect_short(label: String, full: float, done: Callable, limit: float = 3.0) -> void:
	var t := 0.0
	var last := 0.0
	var prev := 0.0
	var ok := false
	while t < limit:
		await process_frame
		prev = last
		last = get_root().get_process_delta_time()
		t += last
		if bool(done.call()):
			ok = true
			break
	# Tween završi u frejmu k (poslije signala process_frame), a ovdje se to vidi u k+1, pa je
	# t − delta(k+1) − delta(k) < trajanje tweena. Fiksnih 0,02 s umjesto delta(k) je padalo pod punim
	# CPU-om (frejm 40+ ms, #115); ovo je tačna granica i ne propušta neskraćen prelaz.
	if not ok:
		_fail("%s: did not finish in %.1f s" % [label, limit])
	elif t - last - prev > UiMotion.dur(full) + 0.02:
		_fail("%s should take ~55 %% of %.2f s with Reduce motion on (took %.3f s)" % [label, full, t])


## Arena drži navigaciju zaključanom dok runda traje, a stranica van ekrana ima PROCESS_MODE_DISABLED
## (tweenovi stoje) — bez ovoga bi provjera „ništa se ne pomjera” prošla naprazno.
func _goto(hub: Node, index: int) -> void:
	hub.call("set_nav_locked", false)
	hub.call("go_to_page", index, false)
	await _frames(6)
	if int(hub.call("current_page_index")) != index:
		_fail("one-shots: page %d did not open" % index)


## Audit b24: prsten kupovine, „−N”, puls coin čipa, Home prsten, najava levela, skok pregleda izgleda,
## modal, skok Pipa na Level Pathu, Ormar, Camp tab + Sell all, Shop tab, prasak pri otključavanju u Campu.
func _one_shots(hub: Node) -> void:
	var host_pages: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	await _goto(hub, MetaHubPages.MAIN)
	var layer := Control.new()
	layer.name = "RmOneShots"
	layer.size = Vector2(1080, 1920)
	hub.add_child(layer)

	# Prsten kupovine (Shop Buy dugme): „✓ Yours” ostaje, prsten koji se širi ne.
	var b: Control = _new("res://scripts/ui/shop_buy_button.gd")
	b.set("size_key", "M")
	layer.add_child(b)
	b.call("configure", "coins.confirm", "500", "Yours", false)
	await _frames(2)
	b.call("configure", "play", "500", "Yours", true)
	if not bool(b.call("is_buying")):
		_fail("buy: the mint 'Yours' moment should still play with Reduce motion on")
	var ring_max := -1.0
	var scale_dev := 0.0
	var t_buy := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_buy < 350:
		await process_frame
		ring_max = maxf(ring_max, float(b.get("_ring_k")))
		scale_dev = maxf(scale_dev, absf(b.scale.x - 1.0))
	if ring_max >= 0.0:
		_fail("buy: the expanding ring should not draw with Reduce motion on (ring_k %.2f)" % ring_max)
	if scale_dev > 0.001:
		_fail("buy: the state pop should not scale with Reduce motion on (%.3f)" % scale_dev)
	b.queue_free()

	# „−N” ispod coin čipa: stoji i izblijedi.
	hub.call("show_coin_spend_pop", 500)
	var pop: Control = null
	for ch in hub.get_children():
		if ch.get_script() == load("res://scripts/ui/popup/float_pop.gd"):
			pop = ch
	if pop == null:
		_fail("spend pop missing")
	else:
		var y0 := pop.position.y
		var pop_ref: WeakRef = weakref(pop)
		pop = null
		var moved := 0.0
		var faded := false
		var t_pop := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t_pop < 2000:
			await process_frame
			var p := pop_ref.get_ref() as Control
			if p == null:
				break
			moved = maxf(moved, absf(p.position.y - y0))
			faded = faded or p.modulate.a < 0.95
		if moved > 0.5:
			_fail("spend '−N' should not fall with Reduce motion on (moved %.1f px)" % moved)
		if not faded:
			_fail("spend '−N' should still fade out with Reduce motion on")

	# Puls coin čipa (nema coina): bez skale; statičan prsten ostaje kao znak.
	var chip := hub.get("coin_chip") as Control
	hub.call("pulse_coin_chip")
	await process_frame
	if chip.get_node_or_null("CoinPulseRing") == null:
		_fail("coin pulse: the static ring (sign) should stay with Reduce motion on")
	var chip_dev: float = await _max_dev(0.3, func() -> float: return chip.scale.x, 1.0)
	if chip_dev > 0.001:
		_fail("coin pulse: chip should not scale with Reduce motion on (%.3f)" % chip_dev)

	# Prsten kupovine na kartici sezone (Home).
	var home: Node = host_pages.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("show_season", "country_bloom", false)
	await _frames(10)
	var content: Node = (stage.get("season_card") as Node).get("content")
	content.call("_play_buying")
	if not bool(content.call("is_buying_anim")):
		_fail("Home card: the 'Yours' moment should still play with Reduce motion on")
	var home_ring: float = await _max_dev(0.3, func() -> float: return float(content.get("_ring_k")), -1.0)
	if home_ring > 0.001:
		_fail("Home card buy ring should not draw with Reduce motion on")
	content.call("_stop_buying")

	# Najava levela u runu: bez popa, bez klizanja pilule, bez trzaja čipa; let u čip ostaje (jedan komad).
	var lchip := Control.new()
	lchip.size = Vector2(200, 80)
	layer.add_child(lchip)
	var intro: Control = _new("res://scripts/run/run_level_intro.gd")
	layer.add_child(intro)
	intro.call("play", 14, false, 102.0, lchip)
	var sub := intro.get("_sub") as Control
	var sub_y := sub.position.y
	var fly_at: float = (_k("ui_levels", "INTRO_FLY") as Vector2).x
	var intro_dev := 0.0
	var sub_dev := 0.0
	var lchip_dev := 0.0
	var flew := false
	var t_intro := Time.get_ticks_msec()
	while bool(intro.call("is_playing")) and Time.get_ticks_msec() - t_intro < 10000:
		await process_frame
		var t := float(intro.get("_t"))
		if t >= 0.0 and t < fly_at:
			intro_dev = maxf(intro_dev, absf(intro.scale.x - 1.0))
			sub_dev = maxf(sub_dev, absf(sub.position.y - sub_y))
		flew = flew or intro.position.x < -10.0
		lchip_dev = maxf(lchip_dev, absf(lchip.scale.x - 1.0))
	if intro_dev > 0.001 or sub_dev > 0.5 or lchip_dev > 0.001:
		_fail("level intro should not pop / slide / bump with Reduce motion on (%.3f / %.1f / %.3f)" % [intro_dev, sub_dev, lchip_dev])
	if not flew:
		_fail("level intro should still fly into the level chip (one piece)")
	intro.queue_free()
	lchip.queue_free()

	# Pregled izgleda bez Pipovog riga (ukras staze bez pokreta skače kroz _hop_k): ne skače.
	var prev: Control = _new("res://scripts/ui/item_preview.gd")
	prev.size = Vector2(400, 400)
	layer.add_child(prev)
	prev.call("configure", "trail", {}, {}, "country_bloom")
	await process_frame
	prev.call("hop")
	var hop_dev: float = await _max_dev(0.3, func() -> float: return float(prev.get("_hop_k")), 0.0)
	if hop_dev > 0.001:
		_fail("preview hop should not bounce with Reduce motion on (%.2f)" % hop_dev)
	prev.queue_free()

	# Modal: ulaz traje ~55 % (UiMotion.dur), bez skale (skala se provjerava gore).
	var modal_in: float = float((_k("ui_popups", "ANIM") as Dictionary)["modal_in"])
	var modal: Control = _new("res://scripts/ui/popup/popup_modal.gd")
	layer.add_child(modal)
	modal.call("setup", "Test", "decision", true)
	modal.size = Vector2(1080, 1920)
	modal.call("open", true)
	var box2 := modal.get("box") as Control
	await _expect_short("popup open", modal_in, func() -> bool: return box2.modulate.a >= 0.999)
	modal.queue_free()

	# Level Path: Pip ne skače lukom — nestane i pojavi se na sljedećem kamenu.
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.set_level("country_bloom", 3)
	stage.call("open_season_field", "country_bloom", false)
	await _frames(6)
	stage.call("open_level_path", false)
	await _wait(0.6)
	var path: Node = stage.get("level_path")
	var slot := path.get("_pip_slot") as Node2D
	path.call("play_hop", 3, 4)
	var a := slot.position
	var mid := 0
	var hid := false
	var t0 := Time.get_ticks_msec()
	while bool(path.call("is_busy")) and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
		hid = hid or slot.modulate.a < 0.5
		if not slot.position.is_equal_approx(a) and slot.modulate.a > 0.5 \
				and str(path.call("stone_state", 4)) != "current":
			mid += 1
	if mid > 0:
		_fail("path hop: Pip should not travel along an arc with Reduce motion on (%d frames)" % mid)
	if not hid or str(path.call("stone_state", 4)) != "current":
		_fail("path hop: Pip should fade to the next stone (hid=%s, stone 4 %s)" % [hid, path.call("stone_state", 4)])
	stage.call("close_level_path", false)
	stage.call("close_season_field", false)
	await _frames(4)

	# Ormar: zatvaranje traje ~55 %.
	var t_close: float = float(_k("ui_wardrobe", "T_CLOSE"))
	var ws: Node = home.get("wardrobe_sheet")
	if ws == null:
		_fail("wardrobe sheet missing on Home")
	else:
		ws.call("open", "country_bloom", false)
		await _frames(4)
		ws.call("close", true)
		await _expect_short("wardrobe close", t_close, func() -> bool: return not bool(ws.call("is_open")))

	# Camp: prelaz taba traje ~55 %; Sell all = jedan novčić.
	var t_tab_camp: float = float(_k("ui_camp", "T_TAB_CHANGE"))
	await _goto(hub, MetaHubPages.CAMP)
	var camp: Node = host_pages.get_node("Page_%d" % MetaHubPages.CAMP)
	camp.call("_on_tab_pressed", "seeds")
	await _frames(4)
	camp.call("_on_tab_pressed", "flowers")
	var tab0 := (camp.call("_tab_nodes", true) as Array)[0] as Control
	await _expect_short("Camp tab change", t_tab_camp, func() -> bool: return tab0.modulate.a >= 0.999)
	var stream: Node = hub.get_node_or_null("CoinStream")
	var launched0 := int(stream.get("launched")) if stream != null else 0
	camp.call("_fly_sell_all_coins", Vector2(540, 1300), 5)
	await _wait(0.5)
	stream = hub.get_node_or_null("CoinStream")
	var launched := (int(stream.get("launched")) if stream != null else 0) - launched0
	if launched != 1:
		_fail("Sell all should fly one coin with Reduce motion on, got %d" % launched)

	# Shop: prelaz taba traje ~55 %.
	var t_tab_shop: float = float(_k("ui_shop_v2", "T_TAB"))
	await _goto(hub, MetaHubPages.SHOP)
	var shop: Node = host_pages.get_node("Page_%d" % MetaHubPages.SHOP)
	shop.call("select_tab", "looks", false)
	await _frames(2)
	shop.call("select_tab", "boosters", true)
	var page := shop.call("page_node", "boosters") as Control
	await _expect_short("Shop tab change", t_tab_shop, func() -> bool:
		return absf(page.position.x) <= 0.5 and page.modulate.a >= 0.999)

	# Camp: otključavanje sezone — bez praska (prsten koji se širi), isti put do kraja.
	await _goto(hub, MetaHubPages.CAMP)
	var frost: Object = _gs.call("get_season_def", "frost_orchard")
	_gs.set("wallet_coins", int(frost.get("coins_cost")))
	_gs.set("garden_crystal_stash", {"pumpkin": int(frost.get("t3_flowers_required"))})
	camp.call("refresh_for_meta_hub")
	await _frames(4)
	var card := camp.get_node("%SeasonLinkCard") as Control
	card.call("_on_unlock_clicked")
	if not bool(card.get("_unlocking")):
		_fail("Camp unlock should start (state)")
	var burst_max: float = -1.0
	t0 = Time.get_ticks_msec()
	while bool(card.get("_unlocking")) and Time.get_ticks_msec() - t0 < 10000:
		await process_frame
		burst_max = maxf(burst_max, float(card.get("_burst")))
	if burst_max >= 0.0:
		_fail("Camp unlock burst ring should not draw with Reduce motion on")
	if bool(card.get("_unlocking")) or not bool(_gs.call("is_season_playable", "frost_orchard")):
		_fail("Camp unlock should still finish and grant the season")
	layer.queue_free()
	print("  one-shots (audit b24): checked")
