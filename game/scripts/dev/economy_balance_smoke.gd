extends SceneTree

## Balans ciklus 1 (2026-10-21) — pravila koja simulacija (economy_sim.gd) pretpostavlja:
##  1. leveli 1–20: duži (60 → 120 s), brži, više prepreka i parova, više plijena i rijetkog
##     sjemena — svaki level barem kao prethodni;
##  2. Endless: lagan start, stepenice svakih 20 s samo teže, bez tajmera, granice prepreka;
##  3. sjeme po rijetkosti: ★1 > ★2 > ★3 po tipu u svakom levelu i Endless koraku (udio iz
##     RunBalance = stvarni izbor, 30 000 izvlačenja); ★3 ×2 od 2026-10-27 (na zahtjev), ali svaki
##     ★3 tip i dalje rjeđi od svakog ★2 tipa (L1 ★3 ≥ 6 %, nigdje > 13 % u levelima);
##  4. Endless sezone se otključa poslije levela 15; rekord po sezoni; pad u Endlessu čuva cijeli
##     plijen, pad u levelu pola;
##  5. par prepreka uvijek ostavi slobodnu stazu; max magnet dohvata susjednu stazu;
##  6. cijene: sezone i nadogradnje rastu, dugme nadogradnje stane i za najveću cijenu;
##  7. run u Endlessu: stepenica se primijeni na run, sat u čipu; pred kraj levela nema spawna
##     koji ne bi stigao do Pipa (u Endlessu uvijek ima);
##  8. coin cijene bez kupovina pravim novcem (v1, 2026-10-26, coin_offer_sim.gd): Remove Ads i
##     Starter Pack se ne prodaju za coine, ostalo ima cijenu; Merge Hint jeftiniji od prve besplatne
##     sezone (rano); teme i Sir Pip ne jeftiniji od najskupljeg izgleda (dugoročno); Loot Burst ne
##     ispod praga po ★3 (ispod njega ubrzava besplatne sezone > 10 %).
## Pokretanje: godot --headless --path game -s res://scripts/dev/economy_balance_smoke.gd

## Loot Burst: najmanje coina po ★3 cvijetu (cijena / LOOT_BURST_STAR3) — coin_offer_sim.gd D3
## (2026-10-27): 500 C (100 / ★3) ubrza casualu Frost Orchard 37 %, 1000 C (200 / ★3) 0 %.
const LOOT_BURST_MIN_PER_STAR3 := 200

var _backup := ""
var _failed := false
var _gs: Node
var _rll: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("economy_balance_smoke: " + msg)


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if not _failed:
		print("economy_balance_smoke OK")
	quit(1 if _failed else 0)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	await _frames(2)
	_gs = get_root().get_node("GameState")
	_rll = get_root().get_node("RunLevelLibrary")
	_check_levels()
	_check_endless_ramp()
	_check_seed_weights()
	_check_endless_unlock_and_loot()
	_check_pairs_and_magnet()
	_check_prices()
	_check_coin_offers()
	await _check_endless_run()
	await _check_obstacle_stream()
	_finish()


func _check_levels() -> void:
	var prev = null
	for n in range(1, 26):
		var c = _rll.call("get_level", n)
		if int(c.id) != n:
			_fail("level %d missing from levels.json" % n)
			return
		if prev != null:
			for f in ["duration_sec", "scroll_speed_mult", "speed_ramp", "obstacle_chance", "pair_chance",
					"pickup_seed_chance", "rare2_mult", "rare3_mult", "spawn_chance"]:
				if float(c.get(f)) < float(prev.get(f)) - 1e-6:
					_fail("level %d %s %.3f < level %d %.3f" % [n, f, float(c.get(f)), n - 1, float(prev.get(f))])
			if float(c.spawn_interval) > float(prev.spawn_interval) + 1e-6:
				_fail("level %d spawns slower than level %d" % [n, n - 1])
			# FIX-TEL-4: od levela 20 trajanje stoji na 120 s (gornja granica).
			if float(c.duration_sec) > 120.0 + 1e-6:
				_fail("level %d is longer than 2 minutes" % n)
			if n <= 20 and float(c.duration_sec) <= float(prev.duration_sec):
				_fail("level %d is not longer than level %d" % [n, n - 1])
		# Po tipu: svaki ★1 tip češći od svakog ★2, a ★2 od ★3 (i poslije ★3 ×2, 2026-10-27).
		if not (1.0 > float(c.rare2_mult) and float(c.rare2_mult) > float(c.rare3_mult)):
			_fail("level %d weights should be ★1 > ★2 > ★3 (1 / %.2f / %.2f)" % [n, c.rare2_mult, c.rare3_mult])
		prev = c
	var l1 = _rll.call("get_level", 1)
	var l20 = _rll.call("get_level", 20)
	if float(l1.duration_sec) < 60.0 or float(l20.duration_sec) < 2.0 * float(l1.duration_sec) - 1.0:
		_fail("levels should run 60 s → 120 s, got %.0f → %.0f" % [l1.duration_sec, l20.duration_sec])
	# Ciklus 1c (build 21, 10j): level 1 = stari level 5 (ciklus 1b) — brzina ×1.14, ~16 redova prepreka u minuti,
	# parovi 10.6 %; pickupa u minuti isto kao prije (staro: 60 / 1.3 × 0.65 × 0.892 = 26.8).
	var l1_rows := 60.0 / float(l1.spawn_interval) * float(l1.spawn_chance) * float(l1.obstacle_chance) \
			* float(_rll.call("obstacle_rate_mult"))
	var l1_picks := 60.0 / float(l1.spawn_interval) * float(l1.spawn_chance) * (1.0 - float(l1.obstacle_chance))
	if absf(float(l1.scroll_speed_mult) - 1.14) > 0.001 or absf(l1_rows - 16.0) > 0.3 \
			or absf(float(l1.pair_chance) - 0.106) > 0.001 or absf(l1_picks - 26.8) > 0.3:
		_fail("level 1 should play like old level 5 (×1.14, 16 rows/min, 10.6 %% pairs, 26.8 pickups/min) — got ×%.3f, %.1f rows, %.3f pairs, %.1f pickups" \
				% [l1.scroll_speed_mult, l1_rows, l1.pair_chance, l1_picks])
	var l15 = _rll.call("get_level", 15)
	if absf(float(l15.scroll_speed_mult) - 1.3) > 0.001 or absf(float(l15.obstacle_chance) - 0.3) > 0.001:
		_fail("level 15 should stay old level 15 (×1.30, 30 %% obstacles)")
	if float(l20.scroll_speed_mult) <= 1.3 or float(l20.pair_chance) > 0.45 + 1e-6:
		_fail("level 20 should be past old level 20 (extrapolated), pairs ≤ 45 %%")
	var mult := float(_rll.call("obstacle_rate_mult"))
	if mult < 3.0 - 1e-6:
		_fail("obstacles should come at least 3× as often (obstacle_rate_mult %.2f)" % mult)
	if int(_rll.call("get_level", 57).id) != 25:
		_fail("levels above 25 should clamp to 25 (complete path replays 25)")


func _check_endless_ramp() -> void:
	var prev = null
	var tier_sec := float((_rll.get_script() as Script).get_script_constant_map().get("ENDLESS_TIER_SEC", 20.0))
	for i in 60:
		var t := i * tier_sec
		var c = _rll.call("get_endless_config_at", t + tier_sec * 0.5)
		if int(_rll.call("endless_tier", t + 0.1)) != i:
			_fail("endless tier at %.0f s should be %d" % [t, i])
		if not is_inf(float(c.duration_sec)) or float(c.speed_ramp) != 0.0:
			_fail("endless has no timer and steps speed only by tier")
		if prev != null:
			for f in ["scroll_speed_mult", "obstacle_chance", "pair_chance", "spawn_chance", "rare3_mult"]:
				if float(c.get(f)) < float(prev.get(f)) - 1e-6:
					_fail("endless %s drops at %.0f s" % [f, t])
			if float(c.spawn_interval) > float(prev.spawn_interval) + 1e-6:
				_fail("endless spawns slower at %.0f s" % t)
		if float(c.obstacle_chance) > 0.45 + 1e-6 or float(c.pair_chance) > 0.45 + 1e-6:
			_fail("endless obstacle caps broken at %.0f s" % t)
		if not (1.0 > float(c.rare2_mult) and float(c.rare2_mult) > float(c.rare3_mult)):
			_fail("endless at %.0f s: weights should stay ★1 > ★2 > ★3" % t)
		prev = c
	# Ciklus 1b: Endless kreće 60 s ispred sata — kao stari ključ t = 60 (≈ stari level 8), s parovima.
	var start = _rll.call("get_endless_config_at", 0.0)
	if absf(float(start.scroll_speed_mult) - 1.15) > 0.001 or float(start.pair_chance) <= 0.0 \
			or float(start.obstacle_rate_mult) < 3.0 - 1e-6:
		_fail("endless should start at the old 1:00 step (×1.15, pairs) with 3× obstacles")
	var late = _rll.call("get_endless_config_at", 600.0)
	var l20 = _rll.call("get_level", 20)
	if float(late.scroll_speed_mult) <= float(l20.scroll_speed_mult) or float(late.obstacle_chance) <= float(l20.obstacle_chance):
		_fail("endless after 10 min should be harder than level 20")


func _check_seed_weights() -> void:
	var pool: Array[String] = ["a1", "b1", "c1", "d2", "e2", "f3"]
	var rar: Array[int] = [1, 1, 1, 2, 2, 3]
	for n in [1, 10, 20]:
		var c = _rll.call("get_level", n)
		var r2 := float(c.rare2_mult)
		var r3 := float(c.rare3_mult)
		var counts := {1: 0, 2: 0, 3: 0}
		var draws := 30000
		for i in draws:
			var t := RunBalance.pick_weighted(pool, rar, r2, r3, (float(i) + 0.5) / draws)
			var r := rar[pool.find(t)]
			counts[r] = int(counts[r]) + 1
		for r in [1, 2, 3]:
			var want := RunBalance.rarity_share(rar, r, r2, r3)
			var got := float(counts[r]) / draws
			if absf(got - want) > 0.01:
				_fail("level %d ★%d share %.3f, formula %.3f" % [n, r, got, want])
		# ★3 ×2 (2026-10-27): L1 7,3 %, najviše 12,3 % (L20) jer ★3 tip ostaje ispod ★2 tipa.
		var s3 := RunBalance.rarity_share(rar, 3, r2, r3)
		if s3 > 0.13:
			_fail("level %d: ★3 should be rare (≤ 13 %% of seeds), got %.1f %%" % [n, s3 * 100.0])
		if n == 1 and s3 < 0.06:
			_fail("level 1: ★3 should be doubled (≥ 6 %% of seeds), got %.1f %%" % (s3 * 100.0))
	if not RunBalance.pick_weighted([] as Array[String], [] as Array[int], 1.0, 1.0, 0.5).is_empty():
		_fail("empty pool should give empty type")


func _check_endless_unlock_and_loot() -> void:
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.set_level("frost_orchard", LevelPathDomain.ENDLESS_UNLOCK_LEVEL)
	if bool(_gs.call("is_endless_unlocked", "frost_orchard")):
		_fail("Endless must stay locked while level 15 is not passed")
	d.set_level("frost_orchard", LevelPathDomain.ENDLESS_UNLOCK_LEVEL + 1)
	if not bool(_gs.call("is_endless_unlocked", "frost_orchard")):
		_fail("Endless should unlock once level 15 is passed")
	if bool(_gs.call("is_endless_unlocked", "lantern_meadow")) and d.level_of("lantern_meadow") <= 15:
		_fail("Endless unlock must be per season")
	# save round trip rekorda
	d.endless_best["frost_orchard"] = 0.0
	if not d.record_endless("frost_orchard", 91.5) or d.record_endless("frost_orchard", 80.0):
		_fail("record_endless should keep only a longer run")
	var copy := LevelPathDomain.new(_gs)
	copy.apply_from_save(d.to_save_dict())
	if absf(copy.endless_best_of("frost_orchard") - 91.5) > 0.01:
		_fail("endless best should survive save / load")
	# pad: level → pola, Endless → sve
	_gs.set("tutorial_complete", true)
	_gs.call("set_active_season", "country_bloom")
	_gs.set("multiplier_level", 0)
	_gs.set("run_is_endless", false)
	_gs.call("begin_fresh_run")
	_gs.call("finish_run", {"clover": 10}, 20, true, 30.0)
	if int(_gs.get("last_run_coins")) != 10 or int((_gs.get("last_seed_bag") as Dictionary).get("clover", 0)) != 5:
		_fail("level fail should keep half (10 coins, 5 seeds)")
	_gs.set("run_is_endless", true)
	var lvl_before := d.level_of("country_bloom")
	_gs.call("begin_fresh_run")
	_gs.call("finish_run", {"clover": 10}, 20, true, 75.0)
	if int(_gs.get("last_run_coins")) != 20 or int((_gs.get("last_seed_bag") as Dictionary).get("clover", 0)) != 10:
		_fail("Endless fall should keep everything (20 coins, 10 seeds)")
	if not bool(_gs.get("last_run_endless")) or absf(float(_gs.get("last_endless_sec")) - 75.0) > 0.01:
		_fail("finish_run should remember the Endless time")
	if d.level_of("country_bloom") != lvl_before:
		_fail("Endless must not move the Level Path")
	_gs.set("run_is_endless", false)
	_gs.call("begin_fresh_run")


func _check_pairs_and_magnet() -> void:
	for lane in 3:
		for k in 10:
			var other := RunBalance.pair_lane(lane, float(k) / 10.0)
			if other == lane or other < 0 or other > 2:
				_fail("pair lane %d → %d must be another lane" % [lane, other])
	var max_lv := int((_gs.get_script() as Script).get_script_constant_map().get("MAGNET_MAX_LEVEL", 4))
	var max_r := float(_gs.call("get_magnet_radius_for_level", max_lv))
	if max_r + 18.0 < 270.0:
		_fail("max magnet %.0f px should reach the next lane (270 px)" % max_r)
	if float(_gs.call("get_magnet_radius_for_level", max_lv - 1)) + 26.0 >= 270.0:
		_fail("only max magnet should reach the next lane")


func _check_prices() -> void:
	var prev := 0
	for def in SeasonCatalog.free_defs_sorted():
		if def.coins_cost <= 0:
			continue
		if def.coins_cost <= prev:
			_fail("free season %s should cost more than the one before" % def.id)
		if def.t3_flowers_required < 30:
			_fail("free season %s needs ≥ 30 ★3 (30 / 35 / 40 od 2026-11-12)" % def.id)
		prev = def.coins_cost
	for lv in UiCamp.UP_LEVELS - 1:
		if UiCamp.upgrade_coin_cost(lv + 1) <= UiCamp.upgrade_coin_cost(lv):
			_fail("upgrade level %d should cost more coins than %d" % [lv + 1, lv])
	# Cvijeće po levelu (od 2026-11-12): 5 × prvi ★2, 10 × drugi ★2, 2 × ★3, 5 × ★3 — unutar
	# iste vrste cijena raste (★2: 5 → 10, ★3: 2 → 5).
	if UiCamp.UP_FLOWER_COSTS != [5, 10, 2, 5] or UiCamp.UP_FLOWER_SLOT != [0, 1, 2, 2]:
		_fail("boost flower prices should be 5 / 10 / 2 / 5 in slots 0 / 1 / 2 / 2, got %s %s" % [str(UiCamp.UP_FLOWER_COSTS), str(UiCamp.UP_FLOWER_SLOT)])
	if UiCamp.upgrade_state(2, 1, 100000) != UiCamp.UP_SHORT_FLOWER:
		_fail("level 3 upgrade needs %d ★3, 1 should be short" % UiCamp.upgrade_flower_cost(2))
	# Najskuplje dugme nadogradnje (cvijet + „×3" + coin + cijena) stane u 340 px. PopupButton se
	# učitava tek ovdje — zavisi od autoloada (SceneRouter), pa se ne smije spomenuti statički.
	var btn: Control = (load("res://scripts/ui/popup/popup_button.gd") as GDScript).new()
	btn.call("configure", "primary", "×%d" % UiCamp.UP_FLOWER_COSTS.max())
	btn.call("set_art", "pumpkin", 3, 64.0)
	btn.set("coin_text", str(UiCamp.upgrade_coin_cost(UiCamp.UP_LEVELS - 1)))
	var w := float(btn.call("content_width"))
	if w > 340.0 - 24.0:
		_fail("upgrade button content %.0f px does not fit 340" % w)
	btn.free()


func _check_coin_offers() -> void:
	var first_season := 1 << 30
	for def in SeasonCatalog.free_defs_sorted():
		if def.coins_cost > 0:
			first_season = mini(first_season, def.coins_cost)
	# Premium SKU (Sir Pip, teme) je dugi cilj naspram izgleda iz lansiranja (new_since prazan).
	# Paket 2 (build 24 · kozmetika 2) ima Gardener Pip za 6000 C, skuplji od Sir Pipa (3000) —
	# cijene iz spec-a (simulacija § 11.7), odluka u kozmetika-2.md § 7. Nijedan izgled ne smije
	# koštati koliko tema.
	var dearest_look := 0
	for id in CosmeticCatalog.all_ids():
		if not CosmeticCatalog.is_shop_item(id):
			continue
		var cost := CosmeticCatalog.get_coin_cost(id)
		if CosmeticCatalog.get_new_since(id) < 0:
			dearest_look = maxi(dearest_look, cost)
		if cost >= MonetizationConfig.PREMIUM_SEASON_COINS:
			_fail("look %s %d C should stay below a theme (%d C)" % [id, cost, MonetizationConfig.PREMIUM_SEASON_COINS])
	var star3_sell := int((_gs.get_script() as Script).get_script_constant_map() \
		.get("CRYSTAL_EXCHANGE_COINS_BY_RARITY", {}).get(3, 20))
	for sku in MonetizationConfig.all_skus():
		var c := MonetizationConfig.coin_price(sku)
		if sku in [MonetizationConfig.SKU_REMOVE_ADS, MonetizationConfig.SKU_STARTER_PACK]:
			if c != 0:
				_fail("%s must not be sold for coins (ads are the only income / coin pack)" % sku)
			continue
		if c <= 0:
			_fail("%s needs a coin price for the ads-only v1" % sku)
			continue
		if sku == MonetizationConfig.SKU_BOOSTER_MERGE_HINT:
			if c >= first_season:
				_fail("Merge Hint %d should be cheaper than the first free season %d (early goal)" % [c, first_season])
		elif sku == MonetizationConfig.SKU_BOOSTER_LOOT_BURST:
			var per := float(c) / float(MonetizationConfig.LOOT_BURST_STAR3)
			if per < float(LOOT_BURST_MIN_PER_STAR3):
				_fail("Loot Burst %d C = %.0f C per ★3, below %d (speeds up free seasons)" % [c, per, LOOT_BURST_MIN_PER_STAR3])
			if per <= float(star3_sell):
				_fail("Loot Burst must cost more per ★3 than selling one (%d C)" % star3_sell)
		elif c < dearest_look:
			_fail("%s %d should not be cheaper than the dearest coin look %d (long-term goal)" % [sku, c, dearest_look])


func _check_endless_run() -> void:
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("begin_endless_run")
	if change_scene_to_file("res://scenes/run/run_scene.tscn") != OK:
		_fail("run scene failed to load")
		return
	await _frames(20)
	var run := current_scene
	if run == null or not run.has_method("endless_tier"):
		_fail("run scene missing")
		return
	run.set("_state", 2)
	if int(run.call("endless_tier")) != 0:
		_fail("Endless should start on tier 0, got %d" % int(run.call("endless_tier")))
	if is_finite(float(_gs.call("get_run_duration"))):
		_fail("Endless must not have a timer")
	run.set("elapsed", 65.0)
	run.call("_update_endless_tier")
	var cfg = _rll.call("get_endless_config_at", 65.0)
	if int(run.call("endless_tier")) != 6 or absf(float(run.get("_obstacle_chance")) - float(cfg.obstacle_chance)) > 1e-6:
		_fail("tier 6 config should be live in the run at 65 s (Pace every 10 s)")
	if absf(float(run.get("_pair_chance")) - float(cfg.pair_chance)) > 1e-6:
		_fail("Endless pairs should follow the tier")
	run.call("_update_hud")
	# Endless čip (design_handoff_leveli_endless · B3): sat · Pace · Best u LevelChipu.
	var ec = run.get("endless_chip")
	if ec == null or not ec.visible or str(ec.call("clock_text")) != "1:05" or str(ec.call("pace_text")) != "Pace 6":
		_fail("Endless chip should show 1:05 · Pace 6, got %s" % (str(ec.call("clock_text")) if ec else "no chip"))
	run.set("elapsed", 3599.0)
	run.call("_update_hud")
	var chip := run.get_node("HUD/TopHud/LevelChip") as Control
	if str(ec.call("clock_text")) != "59:59" or chip.size.x > UiRun.LEVEL_CHIP_MAX_W + 0.5:
		_fail("long Endless clock should fit the chip, got '%s' width %.1f" % [str(ec.call("clock_text")), chip.size.x])
	if not bool(run.call("_spawn_reaches_pip")):
		_fail("Endless has no end — spawns must never stop")
	# Kraj levela: ništa što ne bi stiglo do Pipa prije kraja (put 1654 px / 500 px/s ≈ 3,3 s).
	_gs.set("run_is_endless", false)
	_gs.set("run_level", 10)
	var dur := float(_gs.call("get_run_duration"))
	run.set("scroll_speed", 500.0)
	for row in [[10.0, true], [dur - 4.0, true], [dur - 2.0, false], [dur - 0.5, false]]:
		run.set("elapsed", float(row[0]))
		if bool(run.call("_spawn_reaches_pip")) != bool(row[1]):
			_fail("level end: at %.1f / %.0f s spawn open should be %s" % [float(row[0]), dur, str(row[1])])


## Ciklus 1b: prepreke idu svojim tokom × obstacle_rate_mult. 90 s levela 10 u ručnim frejmovima:
## redova ≈ 3 × stari tick (±35 %), razmak susjednih redova ≥ 300 px, nikad sve tri staze u redu,
## pickup nikad u istoj stazi ±170 px od prepreke.
func _check_obstacle_stream() -> void:
	_gs.set("tutorial_complete", true)
	_gs.set("run_level", 10)
	_gs.call("begin_campaign_run")
	change_scene_to_file("res://scenes/run/run_scene.tscn")
	await _frames(12)
	var run := current_scene
	run.set("_state", 2)
	var hit := Callable(run, "_on_player_hit_obstacle")
	if run.get_node("Player").is_connected("hit_obstacle", hit):
		run.get_node("Player").disconnect("hit_obstacle", hit)
	run.call("_clear_world_entities")
	await _frames(1)
	var world := run.get_node("World") as Node2D
	var cfg = _rll.call("get_level", 10)
	var old_rate := float(cfg.spawn_chance) * float(cfg.obstacle_chance) / float(cfg.spawn_interval)
	run.set("elapsed", 5.0)
	run.set("_state", 0)
	var seen := {}
	var rows := 0
	var dt := 1.0 / 60.0
	var sim := 0.0
	while sim < 60.0:
		run.call("_process", dt)
		sim += dt
		var fresh: Array = []
		for c in world.get_children():
			if c.is_queued_for_deletion() or seen.has(c.get_instance_id()):
				continue
			seen[c.get_instance_id()] = true
			if c.is_in_group("obstacle"):
				fresh.append(c)
			if c.is_in_group("pickup") or c.is_in_group("obstacle"):
				var other := "obstacle" if c.is_in_group("pickup") else "pickup"
				for o in world.get_children():
					if o != c and o.is_in_group(other) and absf(o.position.x - c.position.x) < 1.0 							and absf(o.position.y - c.position.y) < 169.0:
						_fail("pickup and obstacle overlap in a lane (dy %.0f)" % absf(o.position.y - c.position.y))
		if not fresh.is_empty():
			rows += 1
			if fresh.size() > 2:
				_fail("an obstacle row closed all three lanes")
			var y := float(fresh[0].position.y)
			for o in world.get_children():
				if o.is_in_group("obstacle") and not fresh.has(o) and absf(o.position.y - y) < 299.0:
					_fail("obstacle rows closer than 300 px (%.0f)" % absf(o.position.y - y))
					break
	run.set("_state", 2)
	var want := old_rate * float(_rll.call("obstacle_rate_mult")) * 60.0
	if float(rows) < want * 0.65 or float(rows) > want * 1.35:
		_fail("level 10: %d obstacle rows in 60 s, expected ≈ %.0f (3× the old %.0f)" % [rows, want, old_rate * 60.0])
	else:
		print("obstacle stream L10: %d rows / min (old tick %.1f)" % [rows, old_rate * 60.0])
