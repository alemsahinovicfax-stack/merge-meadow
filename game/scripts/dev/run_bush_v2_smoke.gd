extends SceneTree

## FIX-TEL-9a (plan-fix-tel-9a-grm): grm pokazuje TAČNO nagradu.
##   - sjeme: vrsta izabrana pri spawnu, nacrtan T2 cvijet te vrste (1 ili 2), pokupi se baš ta vrsta
##     i baš toliko, komadi u letu su isti crtež;
##   - coini 1–5: nacrtano tačno N, +N u brojač, N komada u letu (icon_coin);
##   - korpa (FIX-TEL-8f): izbor vrste pri spawnu ide kroz pick_run_seed_type (×2);
##   - 8 sezona × 3 oblika × back / front + list se učitavaju; varijacija po grmu deterministična;
##   - Reduce motion: bez njihanja, 1 komad, nagrada i dalje stigne; grm ≤ 3 čvora, bez _process.
## Tipovi RewardBush / RunBushFx se ne spominju statički (zavise od GameState autoloada).
## Headless:  godot --headless --path game -s scripts/dev/run_bush_v2_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const BUSH_SCRIPT := "res://scripts/run/reward_bush.gd"
const SEASONS := [
	"country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
	"moonlit_warren", "coral_tide", "starfall_glade", "ember_fen",
]
const BASKET_SPAWNS := 1500
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""
var _failed := false
var _gs: Node
var _bush_gd: GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_bush_v2_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_gs = get_root().get_node("GameState")
	_bush_gd = load(BUSH_SCRIPT) as GDScript
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("reduce_motion", false)
	_gs.call("debug_unlock_all_seasons")
	_gs.set("loadout_type_id", "")
	# Frost Orchard: svih 6 vrsta otključano (Country Bloom na čistom saveu ima samo djetelinu).
	_gs.set("active_season_id", "frost_orchard")
	_gs.call("begin_campaign_run")
	if change_scene_to_file(RUN_SCENE) != OK:
		_fail("run scene failed to load")
		_finish()
		return
	await _frames(20)
	var run := current_scene
	if run == null or not run.has_method("_spawn_bush"):
		_fail("run scene missing")
		_finish()
		return
	run.set("_state", 2)
	_clear_world(run)
	_check_rules()
	_check_assets()
	_check_variation()
	await _check_seed_bush(run, 1)
	await _check_seed_bush(run, 2)
	for n in [1, 2, 3, 4, 5]:
		await _check_coin_bush(run, n)
	_check_basket(run)
	await _check_reduce_motion(run)
	_finish()


func _clear_world(run: Node) -> void:
	for child in run.get_node("World").get_children():
		child.free()
	run.set("_bush", null)


## Iznosi se ne mijenjaju (economy_sim čita isti roll), a 2 sjemena iz grma postoje.
func _check_rules() -> void:
	var seen := {}
	for i in 20:
		for j in 20:
			var r := UiRun.roll_bush_reward(float(i) / 20.0, float(j) / 20.0)
			seen["%s%d" % [r["kind"], int(r["amount"])]] = true
	for key in ["coin3", "coin4", "coin5", "seed1", "seed2"]:
		if not seen.has(key):
			_fail("roll_bush_reward never gives %s" % key)
	for key in seen:
		if not str(key) in ["coin3", "coin4", "coin5", "seed1", "seed2"]:
			_fail("roll_bush_reward gives unexpected %s (amounts changed without the sim)" % key)
	for n in [1, 2, 3, 4, 5]:
		var lay: Array = UiRun.bush_coin_layout(n)
		if lay.size() != n:
			_fail("coin layout %d has %d slots" % [n, lay.size()])
		for v in lay:
			var s: Vector4 = v
			if s.x - s.z * 0.5 < -2.0 or s.x + s.z * 0.5 > UiRun.BUSH_SIZE.x + 2.0 or s.y - s.z * 0.5 < -12.0:
				_fail("coin slot %s (n %d) leaves the bush" % [str(s), n])
	if UiRun.BUSH_MAX_FLY_SPRITES < 5 or 1 + UiRun.BUSH_LEAF_ANGLES.size() + UiRun.BUSH_MAX_FLY_SPRITES > 12:
		_fail("burst budget: 5 coins must fly and ring + leaves + pieces must stay ≤ 12")


## 8 sezona × 3 oblika × back / front + list; svaki cvijet sezone ima T2 isječak koji viri.
func _check_assets() -> void:
	for season in SEASONS:
		for shape in UiRun.BUSH_SHAPES:
			for part in ["back", "front"]:
				var path := UiRun.bush_texture_path(season, part, shape)
				if not ResourceLoader.exists(path):
					_fail("missing %s" % path)
					continue
				var tex := load(path) as Texture2D
				if tex == null:
					_fail("cannot load %s" % path)
					continue
				var aspect := tex.get_size().x / tex.get_size().y
				if absf(aspect - UiRun.BUSH_SIZE.x / UiRun.BUSH_SIZE.y) > 0.02 or tex.get_size().x < UiRun.BUSH_SIZE.x:
					_fail("%s is %s (want 120 × 140 or larger, same aspect)" % [path, str(tex.get_size())])
		if not ResourceLoader.exists(UiRun.bush_texture_path(season, "leaf")):
			_fail("missing leaf for %s" % season)
		for type_id in SeedCatalog.types_for_season(season):
			var flower: Texture2D = _bush_gd.call("flower_texture", type_id)
			var want := PickupArt.plant(type_id, 2)
			if flower == null or flower != want:
				_fail("%s: bush flower should be the T2 crop (PickupArt.plant(type, 2))" % type_id)
				continue
			for count in [1, 2]:
				for i in count:
					var place := UiRun.bush_flower_place(flower.get_size(), i, count)
					var size: Vector2 = place["size"]
					var xf: Transform2D = place["xf"]
					var top := xf.origin.y - size.y
					if xf.origin.y < UiRun.BUSH_FRONT_TOP + 4.0:
						_fail("%s ×%d: stem base %.0f should hide behind the front clumps" % [type_id, count, xf.origin.y])
					# Iznad prednjih grudvi mora ostati ≥ 20 px ili ≥ 60 % visine (niski lokvanj je ravan).
					var shown := UiRun.BUSH_FRONT_TOP - top
					if shown < minf(20.0, size.y * 0.6):
						_fail("%s ×%d: only %.0f of %.0f px peeks out" % [type_id, count, shown, size.y])
					if xf.origin.x - size.x * 0.5 < -14.0 or xf.origin.x + size.x * 0.5 > UiRun.BUSH_SIZE.x + 14.0:
						_fail("%s ×%d: flower leaves the bush sideways" % [type_id, count])


func _check_variation() -> void:
	var shapes := {}
	var flips := {}
	for v in 12:
		var a := UiRun.bush_look(v)
		var b := UiRun.bush_look(v)
		if a != b:
			_fail("bush_look(%d) is not deterministic" % v)
		shapes[int(a["shape"])] = true
		flips[bool(a["flip"])] = true
		var t: Color = a["tint"]
		var low := 1.0 - UiRun.BUSH_TINT_VALUE - UiRun.BUSH_TINT_WARM - 0.01
		for c in [t.r, t.g, t.b]:
			if c > 1.0 or c < low:
				_fail("bush tint %s out of range (modulate ≤ 1, subtle)" % str(t))
	if shapes.size() != UiRun.BUSH_SHAPES or flips.size() != 2:
		_fail("variants should use all %d shapes and both flips (got %d / %d)" % [UiRun.BUSH_SHAPES, shapes.size(), flips.size()])
	var b0: Node2D = _bush_gd.new()
	b0.call("setup", 0, "frost_orchard", {"kind": "coin", "amount": 3, "variant": 0})
	var b1: Node2D = _bush_gd.new()
	b1.call("setup", 0, "frost_orchard", {"kind": "coin", "amount": 3, "variant": 4})
	get_root().add_child(b0)
	get_root().add_child(b1)
	var l0: Dictionary = b0.call("look")
	var l1: Dictionary = b1.call("look")
	if l0["back"] == l1["back"] or l0["flip"] == l1["flip"]:
		_fail("variants 0 and 4 should differ in shape and flip")
	b0.free()
	b1.free()


func _flying(run: Node) -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	var sc: Node = run.get("scatter_fx")
	if sc == null:
		return out
	for c in sc.get_children():
		if c is Sprite2D and (c as Sprite2D).visible:
			out.append(c as Sprite2D)
	return out


func _check_seed_bush(run: Node, amount: int) -> void:
	_clear_world(run)
	var bush: Node2D = run.call("_spawn_bush", 0, 400.0, {"kind": "seed", "amount": amount})
	var type_id := str(bush.get("reward_type_id"))
	var pool: Array = _gs.call("get_active_season_spawn_types")
	if type_id.is_empty() or not pool.has(type_id):
		_fail("seed bush ×%d: type '%s' should be picked at spawn from the season pool" % [amount, type_id])
		return
	var flower: Texture2D = _bush_gd.call("flower_texture", type_id)
	var drawn: Array = bush.call("drawn_pieces")
	if drawn.size() != amount:
		_fail("seed bush ×%d draws %d flowers" % [amount, drawn.size()])
	for p in drawn:
		if str(p["kind"]) != "flower" or p["tex"] != flower:
			_fail("seed bush ×%d: drawn piece is not the %s flower" % [amount, type_id])
	var halos := 0
	for p in bush.call("drawn_pieces", true):
		if str(p["kind"]) == "halo":
			halos += 1
			var want := UiPalette.rarity_bg_color(SeedCatalog.rarity(type_id))
			var got: Color = p["mod"]
			if not Color(got.r, got.g, got.b).is_equal_approx(Color(want.r, want.g, want.b)):
				_fail("rarity disc colour %s should be UiPalette.rarity_bg_color" % str(got))
	if UiRun.BUSH_FLOWER_HALO and halos != amount:
		_fail("seed bush ×%d should have %d rarity discs, got %d" % [amount, amount, halos])
	var before: Dictionary = (run.get("seeds_by_type") as Dictionary).duplicate()
	run.call("_on_bush_collected", bush)
	var after: Dictionary = run.get("seeds_by_type")
	for t in after:
		var gained := int(after[t]) - int(before.get(t, 0))
		if str(t) == type_id and gained != amount:
			_fail("seed bush ×%d awarded %d of the drawn type %s" % [amount, gained, type_id])
		elif str(t) != type_id and gained != 0:
			_fail("seed bush awarded %s, but it drew %s" % [t, type_id])
	if not after.has(type_id):
		_fail("seed bush never awarded the drawn type %s" % type_id)
	if int(run.get("_pending_seeds")) != amount:
		_fail("seed chip should wait for %d flower pieces (pending %d)" % [amount, int(run.get("_pending_seeds"))])
	var fly := _flying(run)
	if fly.size() != amount:
		_fail("seed bush ×%d: %d pieces in flight" % [amount, fly.size()])
	for s in fly:
		if s.texture != flower:
			_fail("flying piece should be the same flower art that peeked out")
	bush.free()
	run.set("_bush", null)
	# Stanje, ne vrijeme (#115): komadi stignu kroz tween (do ~0,8 s); tajmer istog frejma okida prije
	# tweenova, pa čekamo stanje (rok je gornja granica).
	await SmokeWait.until(func() -> bool: return int(run.get("_pending_seeds")) == 0, 5.0)
	if int(run.get("_pending_seeds")) != 0:
		_fail("seed pieces never arrived")
	var feed: Node = run.get("pickup_feed")
	if feed != null and feed.has_method("get_toast_texts"):
		var names: PackedStringArray = feed.call("get_toast_texts")
		var want_name := str(_gs.call("get_seed_display_name", type_id))
		if not names.has(want_name):
			_fail("feed should say +%d %s (got %s)" % [amount, want_name, str(names)])


func _check_coin_bush(run: Node, n: int) -> void:
	_clear_world(run)
	var bush: Node2D = run.call("_spawn_bush", 1, 400.0, {"kind": "coin", "amount": n})
	var coin := UiAssets.get_chrome_icon("icon_coin")
	var drawn: Array = bush.call("drawn_pieces", true)
	if drawn.size() != n:
		_fail("coin bush %d draws %d pieces" % [n, drawn.size()])
	for p in drawn:
		if str(p["kind"]) != "coin" or p["tex"] != coin:
			_fail("coin bush %d: drawn piece is not icon_coin" % n)
	if str(bush.get("reward_type_id")) != "":
		_fail("coin bush should not carry a seed type")
	var coins := int(run.get("coin_count"))
	run.call("_on_bush_collected", bush)
	if int(run.get("coin_count")) != coins + n:
		_fail("coin bush %d added %d coins" % [n, int(run.get("coin_count")) - coins])
	var fly := _flying(run)
	if fly.size() != n:
		_fail("coin bush %d: %d coins in flight (want the %d that were drawn)" % [n, fly.size(), n])
	for s in fly:
		if s.texture != coin:
			_fail("flying coin piece should be icon_coin")
	bush.free()
	run.set("_bush", null)
	# Stanje, ne vrijeme (#115): isto — svih n komada sleti (tween), pa provjera.
	await SmokeWait.until(func() -> bool: return int(run.get("_pending_coins")) == 0, 5.0)
	if int(run.get("_pending_coins")) != 0:
		_fail("coin pieces never arrived")


## Korpa (+20 %, FIX-TEL-9g) i rariteti levela važe i za grm — izbor ide kroz pick_run_seed_type PRI
## SPAWNU, a šansa da grm da sjeme kroz GameState.loadout_seed_chance.
func _check_basket(run: Node) -> void:
	var pool: Array[String] = _gs.call("get_active_season_spawn_types")
	if pool.size() < 3:
		_fail("frost_orchard pool too small for the basket test (%d)" % pool.size())
		return
	var pick := "ice_crocus" if pool.has("ice_crocus") else pool[0]
	var rarities: Array[int] = []
	for t in pool:
		rarities.append(int(_gs.call("get_seed_rarity", t)))
	var r2 := float(run.get("_rare2"))
	var r3 := float(run.get("_rare3"))
	var base := RunBalance.type_share(pool, rarities, pick, r2, r3)
	var bonus := float((_gs.get_script() as GDScript).get_script_constant_map().get("LOADOUT_SEED_BONUS", 0.2))
	# Build 24 · E3: sjemenka sedmice (×1,5) mijenja udio vrste u grmu kao i na stazi.
	var week: Dictionary = _gs.call("weekly_run_mults")
	var picked_base := RunBalance.type_share(pool, rarities, pick, r2, r3, "", 1.0, week)
	var boosted := RunBalance.type_share(pool, rarities, pick, r2, r3, pick, 1.0 + bonus, week)
	# Šansa da grm da sjeme: bez korpe 1 − BUSH_COIN_WEIGHT, s korpom tačno za dio izabrane vrste.
	_gs.set("loadout_type_id", "")
	var sc_off := float(_gs.call("loadout_seed_chance", UiRun.bush_seed_chance(), r2, r3))
	_gs.set("loadout_type_id", pick)
	var sc_on := float(_gs.call("loadout_seed_chance", UiRun.bush_seed_chance(), r2, r3))
	var sc_want := RunBalance.basket_seed_chance(sc_off, base, bonus)
	if not is_equal_approx(sc_off, UiRun.bush_seed_chance()) or not is_equal_approx(sc_on, sc_want):
		_fail("bush seed chance with basket: off %s on %s (share %s)" % [str(sc_off), str(sc_on), str(base)])
	var edge := 1.0 - (sc_off + sc_on) * 0.5
	if str(UiRun.roll_bush_reward(edge, 0.0).kind) != "coin" or str(UiRun.roll_bush_reward(edge, 0.0, sc_on).kind) != "seed":
		_fail("roll_bush_reward should turn a coin into a seed with the basket chance")
	for basket in [false, true]:
		_gs.set("loadout_type_id", pick if basket else "")
		var hits := 0
		for i in BASKET_SPAWNS:
			var b: Node2D = run.call("_spawn_bush", i % 2, -400.0, {"kind": "seed", "amount": 1})
			if str(b.get("reward_type_id")) == pick:
				hits += 1
			b.free()
		run.set("_bush", null)
		var share := float(hits) / float(BASKET_SPAWNS)
		var want := boosted if basket else picked_base
		if absf(share - want) > 0.04:
			_fail("basket %s: %s share %.3f, expected %.3f" % [str(basket), pick, share, want])
		print("run_bush_v2_smoke: basket=%s %s share %.3f (expected %.3f)" % [str(basket), pick, share, want])
	_gs.set("loadout_type_id", "")


func _check_reduce_motion(run: Node) -> void:
	_clear_world(run)
	_gs.set("reduce_motion", true)
	var bush: Node2D = run.call("_spawn_bush", 0, 400.0, {"kind": "seed", "amount": 2})
	if bush.get("_idle") != null:
		_fail("Reduce motion: bush should not sway")
	var nodes := 0
	var stack: Array[Node] = [bush]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.is_processing() or n.is_physics_processing():
			_fail("bush node %s runs _process" % n.name)
		for c in n.get_children():
			nodes += 1
			stack.append(c)
	if nodes > 3:
		_fail("bush has %d child nodes (want Visual, Art, CollisionShape2D)" % nodes)
	run.call("_on_bush_collected", bush)
	if _flying(run).size() != 1:
		_fail("Reduce motion: one piece should fly (got %d)" % _flying(run).size())
	bush.free()
	run.set("_bush", null)
	# Stanje, ne vrijeme (#115): jedan komad (0,35 s let) sleti — čekamo stanje, ne tajmer.
	await SmokeWait.until(func() -> bool: return int(run.get("_pending_seeds")) == 0, 5.0)
	if int(run.get("_pending_seeds")) != 0:
		_fail("Reduce motion: the bush reward should still arrive")
	_gs.set("reduce_motion", false)


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("run_bush_v2_smoke OK")
	quit(0)
