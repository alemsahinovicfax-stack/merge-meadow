extends SceneTree

## design_handoff_run_pickups (dio A): pickupi u runu.
##  1. idle: coin = 3 sprite-a (sjena, novčić, iskrica); sjeme ★1 / ★2 / ★3 = broj sprite-ova iz
##     pickup_fx.json (oreol + iskrice samo za ★2 / ★3); ništa ne crta po frejmu (_draw);
##  2. dodir: collect() broji ODMAH, ali broj na čipu raste tek kad stigne zadnji komad rasipanja;
##     let do Pipa traje 0,12–0,2 s; događaj počinje poslije leta (touch_started), pa reward_arrived;
##     FIX-TEL-8a: nema pilule — komadi su goli Sprite2D (icon_coin / sadnica), bez pozadine;
##     serija novčića daje n komada (max 5), twin sjeme 2; brojevi na kraju runa tačni i kad je
##     budžet ScatterBursta pun ili run stane usred leta;
##  3. niz coina ≤ 0,6 s → coin_n1 … coin_n5, pa ostaje n5; pauza > 0,6 s vraća n1;
##  4. twin +2 → seed_rX_twin, 2 komada; ★3 → pickup_seed_rare;
##  5. Pip prioritet: coin ne prekida rare dok traje;
##  6. budžet: ≤ 8 sprite-ova po dodiru, komadi ≤ ScatterBurst.MAX_LIVE; poslije svega bazen je prazan
##     (svi sprite-ovi sakriveni, nema novih čvorova po dodiru kad je bazen zagrijan);
##  7. magnet krug: tačkice, vrti se, trzne se pri hvatanju.
## Pokretanje: godot --headless --path game -s scripts/dev/run_pickups_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _failed: bool = false
var _backup: String = ""
var _gs: Node
var _events: Array[String] = []
var _arrived: Array[String] = []


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_pickups_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


## Stanje, ne vrijeme (#115): sat PickupFx-a vrtimo ručno, korakom ≤ 1/60 s, bez frejma između
## (obrazac muncher_rig_smoke). Let traje 0,12–0,2 s, komadi lete ~0,56 s, trzaj kruga 0,1 s — jedan
## frejm od 60–300 ms (pun CPU) bi preskočio cijeli prozor. Pozivalac drži fx.set_process(false).
func _tick_fx(fx: PickupFx, sec: float) -> void:
	var n := maxi(1, ceili(sec * 60.0))
	var dt := sec / float(n)
	for _i in n:
		fx._process(dt)


## Isto, korak 1/60 s dok `cond` ne bude true (najviše `max_sec` sata PickupFx-a).
func _tick_fx_until(fx: PickupFx, cond: Callable, max_sec: float) -> bool:
	var n := ceili(max_sec * 60.0)
	for _i in n:
		if bool(cond.call()):
			return true
		fx._process(1.0 / 60.0)
	return bool(cond.call())


## Stanje, ne vrijeme (#115): tweenovi komada rasipanja ručno `sec` sekundi (odmah poslije puštanja,
## bez frejma između) — provjera komada (_check_bare_pieces) ide na kraju lepeze (SPREAD_TIME), kad je
## komad u punoj veličini, a ne na startnih 0,6× ni u nasumičnom frejmu.
func _step_scatter(sc: ScatterBurst, sec: float) -> void:
	var tws: Array = sc.get("_tweens")
	var n := maxi(1, ceili(sec * 60.0))
	for _i in n:
		for tw in tws:
			var t := tw as Tween
			if t != null and t.is_valid() and t.is_running():
				t.custom_step(sec / float(n))


## Stanje, ne vrijeme (#115): komadi prethodnog koraka sletjeli (tačan broj komada se broji od nule).
func _scatter_idle(fx: PickupFx) -> void:
	await SmokeWait.until(func() -> bool: return fx.scatter.active_pieces() == 0, 5.0)


func _run() -> void:
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("active_season_id", "country_bloom")
	_gs.call("begin_campaign_run")
	_check_data()
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	get_root().add_child(run)
	await _frames(40)
	var player: Node2D = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	run.set_process(false)
	for c in run.get_node("World").get_children():
		c.free()
	var fx: PickupFx = run.get("_pickup_fx")
	if fx == null:
		_fail("run has no PickupFx")
		_quit(1)
		return
	if fx.get_index() != player.get_index() + 1 or run.get_node("PickupFxUnder").get_index() != player.get_index() - 1:
		_fail("PickupFx must sit right after Player and PickupFxUnder right before it")
	if fx.z_index <= int(player.get_node("PipVisual").z_index):
		_fail("over layer must draw above Pip (z %d vs %d)" % [fx.z_index, player.get_node("PipVisual").z_index])
	# Build 22 (izmjena 13): dodir je iznad CIJELOG Pipa (i glave, očiju, čuperka, skina), ništa ispod.
	var pip_top := _max_effective_z(player.get_node("PipVisual"))
	if fx.z_index <= pip_top:
		_fail("pickup touch must draw above every Pip part (fx z %d, highest Pip part z %d)" % [fx.z_index, pip_top])
	if run.get_node("PickupFxUnder").get_child_count() != 0:
		_fail("no pickup layer may sit under Pip any more (build 22)")
	fx.touch_started.connect(func(t: PickupFx.Touch) -> void: _events.append(t.ev_id))
	fx.reward_arrived.connect(func(t: PickupFx.Touch) -> void: _arrived.append(t.ev_id))
	_check_scatter_setup(run, fx)
	await _check_idle(run)
	await _check_coin_flow(run, fx, player)
	await _check_streak(run, fx, player)
	await _check_seeds(run, fx, player)
	await _check_priority(run, fx, player)
	await _check_budget(run, fx, player)
	await _check_budget_full(run, fx, player)
	await _check_magnet(run, fx, player)
	var peak := fx.max_sprites()
	run.queue_free()
	await _frames(3)
	if _failed:
		_quit(1)
		return
	print("run_pickups_smoke OK (max %d sprites live)" % peak)
	_quit(0)


func _check_data() -> void:
	var d := PickupArt.data()
	for id in ["coin_n1", "coin_n5", "seed_r1", "seed_r2_twin", "seed_r3", "seed_r3_twin"]:
		if not d["events"].has(id):
			_fail("pickup_fx.json missing event %s" % id)
	for ev in d["events"].values():
		var n := (ev["sprites"] as Array).size()
		if n > 8:
			_fail("%s has %d touch sprites (budget 8)" % [ev["id"], n])
		if float(ev["len"]) > 0.4 + 0.001:
			_fail("%s lasts %.2f s (budget 0.4)" % [ev["id"], float(ev["len"])])
	for r in d["regions"]:
		if PickupArt.tex(str(r)) == null:
			_fail("atlas region %s does not load" % r)
	_check_rarity_colors()
	var anims: Dictionary = {}
	for a in (JSON.parse_string(FileAccess.get_file_as_string("res://data/pip/animations.json")) as Dictionary)["list"]:
		anims[str(a["id"])] = a
	for id in ["pickup_coin", "pickup_seed", "pickup_seed_rare", "pickup_twin"]:
		if not anims.has(id):
			_fail("Pip animation %s missing" % id)
		elif str(anims[id]["layer"]) != "overlay" or float(anims[id]["length"]) > 0.4:
			_fail("Pip %s must be an overlay ≤ 0.4 s" % id)
		elif not is_equal_approx(float(anims[id]["length"]), float(UiRun.PIP_PICKUP_LEN.get(id, -1.0))):
			_fail("UiRun.PIP_PICKUP_LEN[%s] out of sync with animations.json" % id)


## FIX-TEL-8d: raritet samo bojom (UiPalette): prsten / oreol dodira sjemena r1 plava, r2
## ljubičasta, r3 zlatna — tint × glavna boja regiona = rarity_deep_color(r); novčić ostaje zlatni.
func _check_rarity_colors() -> void:
	var bands: Dictionary = PickupArt.data().get("rarity_tint", {}).get("bands", {})
	var evs := PickupArt.events()
	for id in evs:
		var ev: PickupArt.CEvent = evs[id]
		var r := PickupArt.event_rarity(str(id))
		for sp in ev.sprites:
			if sp.id != "ring" and sp.id != "halo":
				continue
			var region := ""
			for k in bands:
				if sp.tex == PickupArt.tex(str(k)):
					region = str(k)
			if str(id).begins_with("coin"):
				if sp.tint != Color.WHITE:
					_fail("%s coin ring must not take a rarity tint" % id)
				continue
			if region.is_empty():
				_fail("%s %s has no rarity band" % [id, sp.id])
				continue
			var got := Color(bands[region]) * sp.tint
			if not _color_near(got, UiPalette.rarity_deep_color(r)):
				_fail("%s %s should be rarity %d color %s, got %s" % [id, sp.id, r, UiPalette.rarity_deep_color(r).to_html(false), got.to_html(false)])
	if PickupArt.rarity_tint("ring_lav", 1).b <= PickupArt.rarity_tint("ring_lav", 1).r:
		_fail("rarity 1 tint should read blue")


func _color_near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.02 and absf(a.g - b.g) < 0.02 and absf(a.b - b.b) < 0.02


## Oreol sjemena na stazi postoji za svaki raritet i nosi boju rariteta (r1 tih, bez iskrica).
func _check_idle_halo(seeds: Array[Node]) -> void:
	var bands: Dictionary = PickupArt.data().get("rarity_tint", {}).get("bands", {})
	var halo_cfg: Dictionary = PickupArt.data()["idle"]["seed"]["halo"]
	for i in 3:
		var r := i + 1
		var halo: Sprite2D = seeds[i].get_node("SeedVisual").get("_halo")
		if halo == null:
			_fail("seed ★%d has no rarity halo" % r)
			continue
		var band := Color(bands[str(halo_cfg[str(r)]["sprite"])])
		var got := Color(band.r * halo.modulate.r, band.g * halo.modulate.g, band.b * halo.modulate.b)
		if not _color_near(got, UiPalette.rarity_deep_color(r)):
			_fail("seed ★%d halo color %s, want %s" % [r, got.to_html(false), UiPalette.rarity_deep_color(r).to_html(false)])
	var h1: Sprite2D = seeds[0].get_node("SeedVisual").get("_halo")
	if h1 != null and (h1.modulate.a > 0.8 or (seeds[0].get_node("SeedVisual").get("_sparks") as Array).size() != 0):
		_fail("rarity 1 halo should be a subtle cue (faded, no sparks)")


func _check_idle(run: Node) -> void:
	var lanes: Array = run.get("lane_x_positions")
	var coin: Node2D = (run.get("_coin_scene") as PackedScene).instantiate()
	coin.position = Vector2(float(lanes[0]), 400)
	run.get_node("World").add_child(coin)
	var seeds: Array[Node] = []
	for r in [1, 2, 3]:
		var s: Node2D = (run.get("_seed_scene") as PackedScene).instantiate()
		s.position = Vector2(float(lanes[1]), 300 + r * 200)
		s.call("setup", "clover", r)
		run.get_node("World").add_child(s)
		seeds.append(s)
	await _frames(3)
	var cv: Node = coin.get_node("CoinVisual")
	if cv.get_child_count() != 3:
		_fail("coin idle should be 3 sprites, got %d" % cv.get_child_count())
	var idle: Dictionary = PickupArt.data()["idle"]["seed"]
	for i in 3:
		var want := (idle[str(i + 1)]["sprites"] as Array).size()
		var got := seeds[i].get_node("SeedVisual").find_children("*", "Sprite2D", true, false).size()
		if got != want:
			_fail("seed ★%d idle should be %d sprites, got %d" % [i + 1, want, got])
	_check_idle_halo(seeds)
	for v in [cv, seeds[0].get_node("SeedVisual")]:
		for c in (v as Node).get_children():
			if not (c is Sprite2D):
				_fail("idle child %s is not a Sprite2D" % c.name)
	# Idle je živ: novčić se vremenom okrene (frejm coin_edge) a sadnica se njiše.
	var saw_edge := false
	var sap: Sprite2D = seeds[0].get_node("SeedVisual").get("_sapling") as Sprite2D
	var r0 := sap.rotation
	var t_end := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < t_end:
		await process_frame
		if (cv.get_child(1) as Sprite2D).texture == PickupArt.tex("coin_edge"):
			saw_edge = true
	if not saw_edge:
		_fail("coin idle never flips to coin_edge")
	if is_equal_approx(sap.rotation, r0):
		_fail("sapling does not sway")
	for c in run.get_node("World").get_children():
		c.free()


func _spawn_coin(run: Node, pos: Vector2) -> Node:
	var coin: Node2D = (run.get("_coin_scene") as PackedScene).instantiate()
	coin.position = pos
	coin.connect("collected", Callable(run, "_on_coin_collected"))
	run.get_node("World").add_child(coin)
	return coin


func _spawn_seed(run: Node, pos: Vector2, type_id: String) -> Node:
	var s: Node2D = (run.get("_seed_scene") as PackedScene).instantiate()
	s.position = pos
	s.call("setup", type_id, int(_gs.call("get_seed_rarity", type_id)))
	s.connect("collected", Callable(run, "_on_seed_collected"))
	run.get_node("World").add_child(s)
	return s


func _label_int(run: Node, path: String) -> int:
	return int((run.get(path) as Label).text)


func _check_coin_flow(run: Node, fx: PickupFx, player: Node2D) -> void:
	_events.clear()
	_arrived.clear()
	var before := int(run.get("coin_count"))
	var shown := _label_int(run, "coin_counter_label")
	var sc: ScatterBurst = fx.scatter
	await _scatter_idle(fx)
	# Stanje, ne vrijeme (#115): let (0,12–0,2 s) i rasipanje idu po ručnom satu PickupFx-a — 0,08 s
	# je tada zaista usred leta, a broj komada se čita u frejmu kad su pušteni.
	fx.set_process(false)
	_spawn_coin(run, player.position + Vector2(0, -120)).call("collect")
	if int(run.get("coin_count")) != before + 1:
		_fail("coin must count at collect()")
	if _label_int(run, "coin_counter_label") != shown:
		_fail("coin chip must not change before the reward arrives")
	_tick_fx(fx, 0.08)
	if not _events.is_empty():
		_fail("event started during the magnet flight")
	_tick_fx_until(fx, func() -> bool: return sc.active_pieces() > 0 or not _arrived.is_empty(), 1.0)
	fx.set_process(true)
	if _events != ["coin_n1"]:
		_fail("single coin should play coin_n1, got %s" % str(_events))
	if sc.active_pieces() != 1:
		_fail("single coin should scatter 1 piece, got %d" % sc.active_pieces())
	_step_scatter(sc, ScatterBurst.SPREAD_TIME)
	_check_bare_pieces(sc, PickupFx.PIECE_COIN)
	# Stanje, ne vrijeme (#115): nagrada stigla i dodir završen (tajmer bi okinuo prije tweena istog frejma).
	await SmokeWait.until(func() -> bool: return not _arrived.is_empty() and fx.active_touches() == 0, 5.0)
	if _arrived != ["coin_n1"]:
		_fail("coin reward did not arrive, got %s" % str(_arrived))
	if _label_int(run, "coin_counter_label") != shown + 1:
		_fail("coin chip should show +1 after arrival")
	if fx.active_touches() != 0:
		_fail("touch not cleaned up")
	await _wait(0.7)


func _check_streak(run: Node, fx: PickupFx, player: Node2D) -> void:
	_events.clear()
	# Serija: n komada = streak (1…5), pa ostaje 5.
	var probe := PickupFx.Touch.new()
	for k in [[1, 1], [3, 3], [5, 5], [7, 5]]:
		probe.streak = int(k[0])
		if PickupFx.piece_count(probe) != int(k[1]):
			_fail("coin streak %d should scatter %d pieces, got %d" % [k[0], k[1], PickupFx.piece_count(probe)])
	probe.is_coin = false
	probe.amount = 2
	if PickupFx.piece_count(probe) != 2:
		_fail("twin seed should scatter 2 pieces")
	fx.set("_max_pieces", 0)
	for i in 6:
		_spawn_coin(run, player.position + Vector2(0, -60)).call("collect")
		await _wait(0.15)
	await _wait(0.8)
	if fx.max_pieces() < 5:
		_fail("coin streak should scatter more pieces (peak %d live)" % fx.max_pieces())
	var want := ["coin_n1", "coin_n2", "coin_n3", "coin_n4", "coin_n5", "coin_n5"]
	if _events != want:
		_fail("coin streak should rise to n5, got %s" % str(_events))
	_events.clear()
	_spawn_coin(run, player.position + Vector2(0, -60)).call("collect")
	await _wait(0.6)
	if _events != ["coin_n1"]:
		_fail("streak must reset after > 0.6 s, got %s" % str(_events))
	await _wait(0.5)


func _check_seeds(run: Node, fx: PickupFx, player: Node2D) -> void:
	_events.clear()
	_arrived.clear()
	var at := to_global_hack(run, player.position + Vector2(0, -80))
	await _scatter_idle(fx)
	# Stanje, ne vrijeme (#115): komadi lete samo ~0,6 s od hud_t0 — ručni sat PickupFx-a do
	# trenutka rasipanja, broj komada odmah poslije (bez frejma između).
	fx.set_process(false)
	fx.start_seed("clover", 3, 2, at)
	_tick_fx_until(fx, func() -> bool: return fx.scatter.active_pieces() > 0 or not _arrived.is_empty(), 1.0)
	fx.set_process(true)
	if fx.scatter.active_pieces() != 2:
		_fail("twin seed should scatter 2 pieces, got %d" % fx.scatter.active_pieces())
	if _events != ["seed_r3_twin"]:
		_fail("★3 twin should play seed_r3_twin, got %s" % str(_events))
	_events.clear()
	fx.start_seed("clover", 2, 1, at)
	# Stanje, ne vrijeme (#115): dodir ★2 počeo i završio (lista događaja je tada konačna).
	await SmokeWait.until(func() -> bool: return not _events.is_empty() and fx.active_touches() == 0, 5.0)
	if _events != ["seed_r2"]:
		_fail("★2 should play seed_r2, got %s" % str(_events))
	_events.clear()
	await _scatter_idle(fx)
	var shown := _label_int(run, "seed_counter_label")
	var bag_before := int(run.call("_sum_run_seeds"))
	# Stanje, ne vrijeme (#115): isto — broj komada u trenutku rasipanja.
	fx.set_process(false)
	_spawn_seed(run, player.position + Vector2(0, -80), "clover").call("collect")
	var added := int(run.call("_sum_run_seeds")) - bag_before
	if added < 1:
		_fail("seed must count at collect()")
	if _label_int(run, "seed_counter_label") != shown:
		_fail("seed chip must wait for the scattered pieces")
	_tick_fx_until(fx, func() -> bool: return fx.scatter.active_pieces() > 0 or int(run.get("_pending_seeds")) == 0, 1.0)
	fx.set_process(true)
	if fx.scatter.active_pieces() != added:
		_fail("seed +%d should scatter %d pieces, got %d" % [added, added, fx.scatter.active_pieces()])
	_step_scatter(fx.scatter, ScatterBurst.SPREAD_TIME)
	_check_bare_pieces(fx.scatter, PickupFx.PIECE_SEED, PickupFx.seed_piece("clover"))
	# Stanje, ne vrijeme (#115): čip porastao kad stigne zadnji komad (rok je gornja granica).
	await SmokeWait.until(func() -> bool: return _label_int(run, "seed_counter_label") == shown + added, 5.0)
	if _label_int(run, "seed_counter_label") != shown + added:
		_fail("seed chip should rise by %d after arrival" % added)
	var toasts: PackedStringArray = (run.get("pickup_feed") as Node).call("get_toast_texts")
	if toasts.is_empty():
		_fail("seed name toast should pop on arrival")
	# Poruka „+1 Ime": goli crtež sjemena + tekst s obrubom — bez diska / pozadine / djece.
	var consts: Dictionary = (load("res://scripts/ui/popup/float_pop.gd") as Script).get_script_constant_map()
	if consts.has("SEED_DISC") or not consts.has("SEED_ART"):
		_fail("seed toast should draw only the seed art (no SEED_DISC)")
	for t in (run.get("pickup_feed") as Node).get_children():
		if t is FloatPop and (t.get_child_count() > 0 or (t as FloatPop).seed_type.is_empty()):
			_fail("seed toast must be a bare FloatPop with the seed art")
	await _wait(0.4)


## Komadi rasipanja: samo goli Sprite2D (bez djece, pozadine, pilule); vidljivi nose ilustraciju.
func _check_bare_pieces(sc: ScatterBurst, size_px: float, tex: Texture2D = null) -> void:
	var seen := 0
	for c in sc.get_children():
		if not (c is Sprite2D):
			_fail("ScatterBurst child %s is %s, not a bare Sprite2D" % [c.name, c.get_class()])
			continue
		if c.get_child_count() != 0:
			_fail("scatter piece %s has child nodes (background?)" % c.name)
		var s := c as Sprite2D
		if not s.visible:
			continue
		seen += 1
		if tex != null and s.texture != tex:
			_fail("seed piece should be the seed's own art, got %s" % str(s.texture))
		if tex == null and s.texture != UiAssets.get_chrome_icon("icon_coin"):
			_fail("coin piece should be icon_coin")
		var side := maxf(s.texture.get_width(), s.texture.get_height()) * maxf(absf(s.scale.x), absf(s.scale.y))
		if side > size_px * 1.05:
			_fail("piece is %.0f px (want ≤ %.0f)" % [side, size_px])
	if seen == 0:
		_fail("no visible scatter piece")


## Zajednički ScatterBurst u FlyLayeru (iznad HUD-a), dijele ga PickupFx i grm; bazen zagrijan;
## nijedna pilula ni Control u FlyLayeru od pickupa.
func _check_scatter_setup(run: Node, fx: PickupFx) -> void:
	var sc: ScatterBurst = fx.scatter
	if sc == null:
		_fail("PickupFx has no ScatterBurst")
		return
	if sc != run.get("scatter_fx") or (run.get("bush_fx") as Node).get("scatter") != sc:
		_fail("pickups and the bush must share one ScatterBurst")
	if sc.get_parent() != run.get("fly_layer"):
		_fail("ScatterBurst must live in HUD/FlyLayer")
	if sc.get_child_count() < ScatterBurst.MAX_LIVE:
		_fail("ScatterBurst pool not prewarmed (%d < %d)" % [sc.get_child_count(), ScatterBurst.MAX_LIVE])
	for c in (run.get("fly_layer") as Node).get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("pickup_pill.gd"):
			_fail("PickupPill still in FlyLayer")


## Pun budžet ScatterBursta: nagrada se javi odmah, brojači na čipu i zbir runa ostaju tačni.
func _check_budget_full(run: Node, fx: PickupFx, player: Node2D) -> void:
	var sc: ScatterBurst = fx.scatter
	var coins := int(run.get("coin_count"))
	var bag := int(run.call("_sum_run_seeds"))
	var tex := UiAssets.get_chrome_icon("icon_coin")
	while sc.active_pieces() < ScatterBurst.MAX_LIVE:
		if sc.play(Vector2(540, 900), tex, ScatterBurst.MAX_PER_BURST, null, 64.0, "filler", false) == 0:
			break
	if sc.active_pieces() != ScatterBurst.MAX_LIVE:
		_fail("could not fill the scatter budget (%d)" % sc.active_pieces())
	_spawn_coin(run, player.position + Vector2(0, -60)).call("collect")
	_spawn_seed(run, player.position + Vector2(0, -60), "clover").call("collect")
	var added := int(run.call("_sum_run_seeds")) - bag
	if int(run.get("coin_count")) != coins + 1 or added < 1:
		_fail("full budget: totals must still count at collect()")
	# Stanje, ne vrijeme (#115): nagrada se javi na hud_t0 poslije leta (sat PickupFx-a) — čekaj je.
	await SmokeWait.until(func() -> bool: return int(run.get("_pending_coins")) == 0 and int(run.get("_pending_seeds")) == 0, 5.0)
	if int(run.get("_pending_coins")) != 0 or int(run.get("_pending_seeds")) != 0:
		_fail("full budget: rewards stuck pending (%d coins, %d seeds)" % [run.get("_pending_coins"), run.get("_pending_seeds")])
	if _label_int(run, "coin_counter_label") != int(run.get("coin_count")):
		_fail("full budget: coin chip %d ≠ run total %d" % [_label_int(run, "coin_counter_label"), run.get("coin_count")])
	if _label_int(run, "seed_counter_label") != int(run.call("_sum_run_seeds")):
		_fail("full budget: seed chip ≠ run total")
	# Stanje, ne vrijeme (#115): tajmer okida prije tweenova istog frejma — čekaj da svi komadi slete.
	await SmokeWait.until(func() -> bool: return sc.active_pieces() == 0, 5.0)
	if sc.active_pieces() != 0:
		_fail("scatter pieces left after the budget run (%d)" % sc.active_pieces())
	# Run stane usred leta: zbir je već tačan (broji se na collect), a reset (revive) prekine
	# komade bez gubitka u zbiru.
	var before := int(run.get("coin_count"))
	_spawn_coin(run, player.position + Vector2(0, -60)).call("collect")
	await _wait(0.35)
	fx.clear()
	run.set("_pending_coins", 0)
	if sc.active_pieces() != 0:
		_fail("PickupFx.clear() must stop the pieces in flight")
	if int(run.get("coin_count")) != before + 1:
		_fail("mid-flight clear lost the coin from the run total")


func to_global_hack(run: Node, local: Vector2) -> Vector2:
	return (run as Node2D).to_global(local)


func _check_priority(run: Node, fx: PickupFx, player: Node2D) -> void:
	var at := to_global_hack(run, player.position + Vector2(0, -50))
	# Stanje, ne vrijeme (#115): rare drži prioritet 0,40 s PRAVOG sata (run_controller._pip_pickup),
	# a dodir novčića dolazi po satu PickupFx-a. Ručni sat, bez frejma između: provjera je u trenutku
	# kad dodir novčića počne, dok rare sigurno još traje (dug frejm bi rare „istekao" prije novčića).
	_events.clear()
	fx.set_process(false)
	fx.start_seed("clover", 3, 1, at)
	_tick_fx_until(fx, func() -> bool: return not _events.is_empty(), 1.0)
	if int(run.get("_pip_pick_prio")) != int(PickupArt.data()["pip_priority"]["pickup_seed_rare"]):
		_fail("★3 should play pickup_seed_rare")
	fx.start_coin(at)
	_tick_fx_until(fx, func() -> bool: return _events.size() >= 2, 1.0)
	fx.set_process(true)
	if _events.size() < 2:
		_fail("coin touch never started (events %s)" % str(_events))
	if int(run.get("_pip_pick_prio")) != int(PickupArt.data()["pip_priority"]["pickup_seed_rare"]):
		_fail("coin must not interrupt pickup_seed_rare")
	await _wait(0.8)


func _count_visible(root: Node) -> int:
	var n := 0
	for layer in root.get_children():
		for s in layer.get_children():
			if s is Sprite2D and (s as Sprite2D).visible:
				n += 1
	return n


## Najveći stvarni z među dijelovima Pipa (z_as_relative se sabira niz stablo).
func _max_effective_z(n: Node) -> int:
	var best := -4096
	if n is CanvasItem:
		best = _effective_z(n as CanvasItem)
	for c in n.get_children():
		best = maxi(best, _max_effective_z(c))
	return best


func _effective_z(ci: CanvasItem) -> int:
	var z := ci.z_index
	var p := ci.get_parent()
	if ci.z_as_relative and p is CanvasItem:
		z += _effective_z(p as CanvasItem)
	return z


func _count_nodes(root: Node) -> int:
	var n := 0
	for layer in root.get_children():
		n += layer.get_child_count()
	return n


func _check_budget(run: Node, fx: PickupFx, player: Node2D) -> void:
	var under: Node = run.get_node("PickupFxUnder")
	var at := to_global_hack(run, player.position + Vector2(0, -50))
	# Zagrij: dva kruga najtežeg miksa, pa broj čvorova mora ostati isti.
	for pass_i in 3:
		if pass_i == 2:
			fx.set("_max_sprites", 0)
		var nodes_before := _count_nodes(fx) + _count_nodes(under)
		var pieces_before := fx.scatter.get_child_count()
		for k in 3:
			fx.start_seed("clover", 3, 2 if k == 0 else 1, at)
			fx.start_coin(at)
		var peak := 0
		for _i in 50:
			await process_frame
			peak = maxi(peak, _count_visible(fx) + _count_visible(under))
		await _wait(0.6)
		if pass_i == 2:
			if _count_nodes(fx) + _count_nodes(under) != nodes_before:
				_fail("warm pool still creates sprites per touch (%d → %d)" % [nodes_before, _count_nodes(fx) + _count_nodes(under)])
			if fx.scatter.get_child_count() != pieces_before:
				_fail("warm scatter pool still creates pieces (%d → %d)" % [pieces_before, fx.scatter.get_child_count()])
			if fx.max_sprites() > 48:
				_fail("6 concurrent touches used %d sprites (budget 8 each)" % fx.max_sprites())
	if _count_visible(fx) + _count_visible(under) != 0:
		_fail("sprites left visible after all touches ended")
	if fx.active_touches() != 0:
		_fail("touches left after budget run")


func _check_magnet(run: Node, fx: PickupFx, player: Node2D) -> void:
	var pv: Node2D = player.get_node("PipVisual")
	var ring: Node2D = pv.get_node("MagnetRing")
	var r0 := ring.rotation_degrees
	await _wait(0.3)
	if is_equal_approx(ring.rotation_degrees, r0):
		_fail("magnet ring should rotate 18°/s")
	# Stanje, ne vrijeme (#115): trzaj traje samo dok je let < 0,1 s (sat PickupFx-a) — frejm od
	# 100+ ms ga preskoči. Ručno jedan korak od 1/60 s, pa PickupFx stoji (trzaj ostaje) dok
	# PipVisual u svom _process ne pročita get_pull().
	fx.set_process(false)
	fx.start_coin(to_global_hack(run, player.position + Vector2(0, -150)))
	_tick_fx(fx, 1.0 / 60.0)
	var pulsed := false
	for _i in 6:
		await process_frame
		pulsed = pulsed or ring.scale.x > 1.0
	fx.set_process(true)
	if not pulsed:
		print("debug pull ", fx.get_pull(), " pv fx ", pv.get("_pickup_fx"), " scale ", ring.scale)
		_fail("magnet ring should pulse when it catches a pickup")
	await _wait(0.8)
