extends SceneTree

## FIX-TEL-9c (2026-12-10): Pip na Home polju hoda do tapnutog cvijeta po x I y, s perspektivom.
## Vlasnik: „kad tapnem cvijet u zadnjem redu gore, Pip treba otići do njega; Pip se smanjuje kako
## ide prema nazad, u pravim proporcijama". Ranije: cilj = x cvijeta stegnut u pojas → samo lijevo-desno.
##  A. Model dubine: redovi iz rasporeda (zadnji, drugi, treći + prednji), skala 1 u pojasu, zadnji <
##     drugi < treći < 1, i Pip / cvijet u zadnjem redu = Pip / cvijet na vrhu pojasa (iste proporcije).
##  B. Pravi tap (push_input) na cvijet ZADNJEG reda: Pip krene, put nikad ne prolazi kroz cvijet iste
##     dubine, y stopala i skala idu samo prema cvijetu (monotono), stane pored njega (skala = dubina
##     cvijeta), z / stablo: cvijeće iza njega se crta ispod, ispred njega preko njega.
##  C. Tap na cvijet trećeg / prednjeg reda: Pip se vrati naprijed i poraste (zadnji < prednji < 1).
##  D. Nazad u pojas: skala 1, z 20 (iznad ambijenta) — kao prije 9c.
##  E. Visok telefon (livada 1080 × 2000): isti omjeri, hod radi, mjesto nije pod chromeom.
##  F. Reduce motion: nema šetnje u mirovanju, ali tap i dalje dovede Pipa; bez njuškanja cvijeta i
##     bez povratka — Pip ostane pored cvijeta.
## S MM_OUT (prozor) snimi 9c_pip_band / 9c_pip_walk / 9c_pip_back / 9c_pip_front (+ _tall).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const ARRIVE_TIMEOUT := 6.0

var _backup := ""
var _failed := false
var _out := ""
## Konstante SeasonField (load u vrijeme izvođenja — skripta zavisi od autoloada, -s skripta je ne
## smije vezati pri parsiranju).
var _c: Dictionary = {}


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("field_pip_walk_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


## Stanje, ne vrijeme (#115): pritisak i puštanje u istom frejmu — polje broji tap samo do
## TAP_MS = 650 ms po satu, a 2 frejma pod opterećenjem traju i duže. Hod kreće sinhrono s
## puštanjem; `after` frejmova poslije (0 = put se čita odmah, prije nego Pip stigne).
func _tap(pos: Vector2, after: int = 1) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	root.push_input(down, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	root.push_input(up, true)
	await _frames(after)


func _snap(name: String) -> void:
	if _out.is_empty():
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_out)
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	print("captured ", name)


func _flowers(field: Node) -> Array[Control]:
	var out: Array[Control] = []
	for c in field.get_children():
		if c is SeasonFieldFlower and c.has_meta("spot_index") and not c.is_queued_for_deletion():
			out.append(c as Control)
	return out


func _base(field: Node, c: Control) -> Vector2:
	return field.call("_spot_base", c)


## Cvijet reda `row_i` najbliži sredini livade.
func _flower_in_row(field: Node, row_i: int) -> Control:
	var rows: Array = field.call("depth_rows")
	var row: Dictionary = rows[row_i]
	var mid := (field as Control).size.x * 0.5
	var best: Control = null
	for f in _flowers(field):
		var b := _base(field, f)
		if b.y < float(row["y_lo"]) - 1.0 or b.y > float(row["y_hi"]) + 1.0:
			continue
		if best == null or absf(b.x - mid) < absf(_base(field, best).x - mid):
			best = f
	return best


## Svi uslovi da cvijet bude spreman za berbu (dva runa + osvježavanje polja).
func _ready_all(gs: Node, field: Node) -> void:
	var harvest = gs.get("field_harvest")
	harvest.note_run()
	harvest.note_run()
	field.call("refresh_growth")
	await _wait(0.7)


## Put ne smije proći kroz cvijet iste dubine (osim ciljnog — pored njega Pip stane).
func _check_path_clear(field: Node, path: PackedVector2Array, target: Control, what: String) -> void:
	if path.size() < 2:
		_fail("%s: walk path has %d points" % [what, path.size()])
		return
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		var n := maxi(1, ceili(a.distance_to(b) / 6.0))
		for k in n + 1:
			var p := a.lerp(b, float(k) / float(n))
			var s := float(field.call("depth_scale_at", p.y))
			var pw := float(UiHomeField.PIP_SIZE) * s * float(_c["PIP_BODY_HALF"])
			for f in _flowers(field):
				if f == target:
					continue
				var fb := _base(field, f)
				if absf(p.y - fb.y) > 10.0:
					continue
				var fw := float(field.call("_flower_half", f))
				if absf(p.x - fb.x) < fw + pw - 6.0:
					_fail("%s: path point %s walks through %s (base %s)" % [what, str(p.round()), f.name, str(fb.round())])
					return


## Tap na cvijet → Pip hoda; prati y / skalu dok ne stigne. Vraća {feet, scale, path} na dolasku.
func _visit(field: Node, fl: Control, what: String, expect_back: bool, snap_mid: String = "") -> Dictionary:
	var pip := field.get("meadow_pip") as Control
	var start_feet: Vector2 = field.call("pip_feet")
	var start_scale := pip.scale.x
	# Stanje, ne vrijeme (#115): put se bilježi kad tap padne (bez frejma) — dug frejm poslije tapa
	# može dovesti Pipa do cvijeta, pa bi put već bio prazan.
	await _tap(fl.get_global_rect().get_center(), 0)
	var path: PackedVector2Array = field.call("pip_walk_path")
	if path.is_empty():
		_fail("%s: tap must send Pip walking to the bloom" % what)
		return {}
	var dest := path[path.size() - 1]
	if OS.get_environment("MM_DEBUG") == "1":
		var pts: PackedStringArray = []
		for p in path:
			pts.append(str(p.round()))
		print("  %s: bloom %s base %s, path %s" % [what, fl.name, str(_base(field, fl).round()), " ".join(pts)])
	_check_path_clear(field, path, fl, what)
	var t0 := Time.get_ticks_msec()
	var last_y := start_feet.y
	var last_s := start_scale
	var bad_mono := 0
	var snapped := snap_mid.is_empty()
	while not (field.call("pip_walk_path") as PackedVector2Array).is_empty():
		if Time.get_ticks_msec() - t0 > int(ARRIVE_TIMEOUT * 1000.0):
			_fail("%s: Pip did not arrive in %.1f s" % [what, ARRIVE_TIMEOUT])
			return {}
		var feet: Vector2 = field.call("pip_feet")
		var s := pip.scale.x
		if expect_back and (feet.y > last_y + 1.0 or s > last_s + 0.002):
			bad_mono += 1
		if not expect_back and (feet.y < last_y - 1.0 or s < last_s - 0.002):
			bad_mono += 1
		if absf(s - float(field.call("depth_scale_at", feet.y))) > 0.003:
			_fail("%s: Pip scale %.3f must follow his depth (%.3f at y %.0f)" % [what, s, float(field.call("depth_scale_at", feet.y)), feet.y])
			return {}
		last_y = feet.y
		last_s = s
		if not snapped and (field.call("pip_walk_path") as PackedVector2Array).size() > 0 \
				and absf(feet.y - (start_feet.y + dest.y) * 0.5) < 40.0:
			snapped = true
			await _snap(snap_mid)
		await process_frame
	field.call("_stop_wander")
	var feet_end: Vector2 = field.call("pip_feet")
	if bad_mono > 0:
		_fail("%s: Pip moved away from the bloom %d times (y / scale must only go %s)" % [what, bad_mono, "back" if expect_back else "forward"])
	if feet_end.distance_to(dest) > 2.0:
		_fail("%s: Pip stopped at %s, slot %s" % [what, str(feet_end.round()), str(dest.round())])
	var fb := _base(field, fl)
	if absf(feet_end.y - fb.y) > 20.0:
		_fail("%s: Pip must stand at the bloom's depth (feet y %.0f, bloom base y %.0f)" % [what, feet_end.y, fb.y])
	var gap := absf(feet_end.x - fb.x)
	if gap > float(fl.size.x) * 1.2 + 40.0:
		_fail("%s: Pip must stand next to the bloom (dx %.0f)" % [what, gap])
	_check_order(field, what)
	return {"feet": feet_end, "scale": pip.scale.x, "path": path}


## Dubina crtanja: cvijeće iza Pipa (baza < stopala) ispod njega, ispred njega preko njega.
func _check_order(field: Node, what: String) -> void:
	var pip := field.get("meadow_pip") as Control
	var feet: Vector2 = field.call("pip_feet")
	var any_front := false
	for c in field.get_children():
		if not c.has_meta("spot_index") or not (c is Control) or c.is_queued_for_deletion():
			continue
		var b := _base(field, c as Control)
		if b.y > feet.y:
			any_front = true
	if any_front:
		if pip.z_index != 0:
			_fail("%s: Pip among the blooms must sort with them (z %d)" % [what, pip.z_index])
		for c in field.get_children():
			if not c.has_meta("spot_index") or not (c is Control) or c.is_queued_for_deletion():
				continue
			var b := _base(field, c as Control)
			if (b.y < feet.y) != (c.get_index() < pip.get_index()):
				_fail("%s: %s (base y %.0f) draws %s Pip (feet y %.0f)" % [
					what, c.name, b.y, "over" if c.get_index() > pip.get_index() else "under", feet.y])
				return
	elif pip.z_index != int(_c["PIP_Z_FRONT"]):
		_fail("%s: Pip in front of every bloom must be z %d (got %d)" % [what, int(_c["PIP_Z_FRONT"]), pip.z_index])


func _check_model(field: Node, label: String) -> Dictionary:
	var rows: Array = field.call("depth_rows")
	if rows.size() != 3:
		_fail("%s: expected 3 depth rows (back, middle, front), got %d" % [label, rows.size()])
		return {}
	var band_top := (field as Control).size.y * float(UiHomeField.PIP_BASE_ZONE.position.y) / float(UiHomeField.PAGE.y)
	var s_band := float(field.call("depth_scale_at", band_top + 40.0))
	var s0 := float(field.call("depth_scale_at", float(rows[0]["y_mid"])))
	var s1 := float(field.call("depth_scale_at", float(rows[1]["y_mid"])))
	var s2 := float(field.call("depth_scale_at", float(rows[2]["y_mid"])))
	if not is_equal_approx(s_band, 1.0):
		_fail("%s: Pip keeps scale 1 in his band (got %.3f)" % [label, s_band])
	if not (s0 < s1 and s1 < s2 and s2 < 1.0):
		_fail("%s: scale must shrink toward the back: back %.3f, middle %.3f, front %.3f" % [label, s0, s1, s2])
	# Iste proporcije: Pip / cvijet u zadnjem redu = Pip / cvijet na vrhu pojasa.
	var at_back := float(UiHomeField.PIP_SIZE) * s0 / float(field.call("flower_size_at", float(rows[0]["y_mid"])))
	var at_band := float(UiHomeField.PIP_SIZE) / float(field.call("flower_size_at", band_top))
	if absf(at_back / at_band - 1.0) > 0.02:
		_fail("%s: Pip/bloom ratio back %.3f vs band %.3f — perspective out of proportion" % [label, at_back, at_band])
	# Fit kroz stvarne veličine redova (88 / 116 / 136): greška < 6 %.
	for r in rows:
		var want := float(r["min_side"])
		var got := float(field.call("flower_size_at", float(r["y_mid"])))
		if absf(got / want - 1.0) > 0.06:
			_fail("%s: depth fit %.1f px vs row size %.1f px" % [label, got, want])
	print("field_pip_walk_smoke: %s — rows %d, scale back %.3f · middle %.3f · front %.3f, Pip/bloom %.2f" % [
		label, rows.size(), s0, s1, s2, at_band])
	return {"back": s0, "middle": s1, "front": s2}


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	await process_frame
	_out = OS.get_environment("MM_OUT")
	gs.set("tutorial_complete", true)
	gs.set("reduce_motion", false)
	gs.set("skip_debug_season_unlock", true)
	gs.call("reset_seasons_to_s1")
	gs.call("set_active_season", "country_bloom")
	var harvest = gs.get("field_harvest")
	harvest.reset()
	harvest.seed_roll = func() -> float: return 1.0
	var grown: Dictionary = gs.get("crystal_stash_domain").grown
	grown.clear()
	var def = gs.call("get_season_def", "country_bloom")
	for t in def.seed_type_ids:
		grown[str(t)] = 1
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	var menu: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if menu == null:
		_fail("hub never loaded")
		CampSmokeUtil.restore_save(self, _backup)
		print("field_pip_walk_smoke FAILED")
		quit(1)
		return
	await _frames(2)
	var stage: Node = menu.get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	await _wait(1.5)
	var field: Control = stage.get_node("%SeasonField")
	# Stanje, ne vrijeme (#115): tapovi rade tek kad polje prima dodir (rok 10 s).
	await SmokeWait.until(func() -> bool: return bool(field.call("is_harvest_on")), 10.0)
	var pip := field.get("meadow_pip") as Control
	_c = (field.get_script() as Script).get_script_constant_map()
	if _flowers(field).size() != 13:
		_fail("full field expected (13 blooms), got %d" % _flowers(field).size())
		CampSmokeUtil.restore_save(self, _backup)
		print("field_pip_walk_smoke FAILED")
		quit(1)
		return

	# Djeca mjesta su sortirana nazad → naprijed (Pip među njih stane po dubini).
	var last_y := -INF
	for c in field.get_children():
		if c.has_meta("spot_index") and c is Control:
			var by := _base(field, c as Control).y
			if by < last_y - 0.5:
				_fail("spot children must be ordered back → front (%s)" % c.name)
				break
			last_y = by

	# --- A: model dubine ---
	var scales := _check_model(field, "phone %dx%d" % [int(field.size.x), int(field.size.y)])

	# --- Pip kod kuće (pojas): skala 1, z 20 ---
	field.call("_restart_wander")
	field.call("_stop_wander")
	await _frames(2)
	if not is_equal_approx(pip.scale.x, 1.0) or pip.z_index != int(_c["PIP_Z_FRONT"]):
		_fail("Pip at home: scale 1 and z %d (got %.3f, z %d)" % [int(_c["PIP_Z_FRONT"]), pip.scale.x, pip.z_index])
	await _snap("9c_pip_band")

	# --- B: zadnji red ---
	var back := _flower_in_row(field, 0)
	var b := await _visit(field, back, "back row", true, "9c_pip_walk")
	if not b.is_empty():
		var want := float(field.call("depth_scale_at", (b["feet"] as Vector2).y))
		if absf(float(b["scale"]) - want) > 0.003 or float(b["scale"]) > float(scales.get("back", 1.0)) + 0.03:
			_fail("back row: Pip scale %.3f, expected about %.3f" % [float(b["scale"]), float(scales.get("back", 0.0))])
		print("field_pip_walk_smoke: back row — feet %s, scale %.3f, path %d points" % [
			str((b["feet"] as Vector2).round()), float(b["scale"]), (b["path"] as PackedVector2Array).size()])
		await _frames(3)
		await _snap("9c_pip_back")

	# --- C: treći / prednji red (Pip se vrati naprijed) ---
	await _ready_all(gs, field)
	var front := _flower_in_row(field, 2)
	var f := await _visit(field, front, "front row", false)
	if not f.is_empty() and not b.is_empty():
		if not (float(b["scale"]) < float(f["scale"]) and float(f["scale"]) < 1.0):
			_fail("scale: back %.3f < front %.3f < 1 expected" % [float(b["scale"]), float(f["scale"])])
		print("field_pip_walk_smoke: front row — feet %s, scale %.3f" % [str((f["feet"] as Vector2).round()), float(f["scale"])])
		await _frames(3)
		await _snap("9c_pip_front")

	# Srednji red s druge strane polja (put kroz razmake oba smjera).
	await _ready_all(gs, field)
	var mid := _flower_in_row(field, 1)
	await _visit(field, mid, "middle row", true)

	# --- D: nazad u pojas ---
	var st := {"done": false}
	var home: Vector2 = field.call("pip_feet")
	home = Vector2((field.size.x) * float(UiHomeField.PIP_DEFAULT_BASE.x) / float(UiHomeField.PAGE.x),
		field.size.y * float(UiHomeField.PIP_DEFAULT_BASE.y) / float(UiHomeField.PAGE.y))
	field.call("_walk_to", home, float(_c["PIP_VISIT_SPEED"]), 0.3, 3.0, func() -> void: st["done"] = true)
	var t0 := Time.get_ticks_msec()
	while not bool(st["done"]) and Time.get_ticks_msec() - t0 < 5000:
		await process_frame
	field.call("_stop_wander")
	if not is_equal_approx(pip.scale.x, 1.0) or pip.z_index != int(_c["PIP_Z_FRONT"]):
		_fail("back in the band: scale 1 and z %d (got %.3f, z %d)" % [int(_c["PIP_Z_FRONT"]), pip.scale.x, pip.z_index])

	# --- prelaz polje → kartica kreće od Pipove veličine (nema skoka na 190) ---
	await _ready_all(gs, field)
	var back2 := _flower_in_row(field, 0)
	await _visit(field, back2, "back row (before close)", true)
	var k_field := float(field.call("pip_scale"))
	stage.call("close_season_field")
	var tw: Tween = stage.get("_field_tween")
	if tw:
		tw.pause()
	stage.call("_set_u", 1.0)
	var travel := stage.get("travel_pip") as Control
	if travel != null and travel.visible:
		var r: Rect2 = travel.get("rect")
		if absf(r.size.x - float(UiHomeV3.PIP_FIELD_SIZE) * k_field) > 1.0:
			_fail("close: the card Pip must start at the field Pip's size (%.0f, field %.0f)" % [
				r.size.x, float(UiHomeV3.PIP_FIELD_SIZE) * k_field])
		print("field_pip_walk_smoke: close from the back row — card Pip starts at %.0f px (field scale %.3f)" % [r.size.x, k_field])
	else:
		_fail("close: the travelling card Pip must take over from the field Pip")
	if tw:
		tw.kill()
	stage.call("_on_field_tween_finished")
	await _frames(3)
	stage.call("open_season_field", "country_bloom", false)
	await _wait(1.2)
	field = stage.get_node("%SeasonField")
	pip = field.get("meadow_pip") as Control

	# --- E: visok telefon ---
	var page_rect := Rect2(Vector2.ZERO, field.size)
	var tall := Vector2(field.size.x, 2000.0)
	field.size = tall
	field.call("apply_reveal", 1.0, Rect2(Vector2.ZERO, tall))
	await _frames(4)
	var tall_scales := _check_model(field, "tall %dx%d" % [int(tall.x), int(tall.y)])
	for key in ["back", "middle", "front"]:
		if absf(float(tall_scales.get(key, 0.0)) - float(scales.get(key, 1.0))) > 0.01:
			_fail("tall phone: %s scale %.3f differs from %.3f — perspective must follow the layout" % [
				key, float(tall_scales.get(key, 0.0)), float(scales.get(key, 1.0))])
	field.call("_restart_wander")
	field.call("_stop_wander")
	await _ready_all(gs, field)
	var tall_back := _flower_in_row(field, 0)
	var tb := await _visit(field, tall_back, "tall back row", true)
	if not tb.is_empty():
		var feet: Vector2 = tb["feet"]
		var box := float(UiHomeField.PIP_SIZE) * float(tb["scale"])
		var pr := Rect2(feet - Vector2(box * 0.5, box), Vector2(box, box))
		var k := Vector2(tall.x / float(UiHomeField.PAGE.x), tall.y / float(UiHomeField.PAGE.y))
		for zone in UiHomeField.KEEPOUT:
			var z := Rect2(zone)
			if pr.intersects(Rect2(z.position * k, z.size * k)):
				_fail("tall: Pip at the back row sits under chrome %s" % str(z))
	field.size = page_rect.size
	field.call("apply_reveal", 1.0, page_rect)
	await _frames(4)

	# --- F: Reduce motion ---
	gs.set("reduce_motion", true)
	field.call("_restart_wander")
	await _frames(2)
	if bool(field.call("is_pip_wandering")):
		_fail("reduce motion: Pip must not wander on his own")
	await _ready_all(gs, field)
	var rm_fl := _flower_in_row(field, 0)
	var rm := await _visit(field, rm_fl, "reduce motion back row", true)
	if not rm.is_empty():
		# _visit je zaustavio hod na dolasku — pusti FSM da odradi njuškanje kao u igri.
		field.set("_last_sniff_id", rm_fl.get_instance_id())
		field.call("_start_sniff_idle")
		if bool(rm_fl.call("is_fx_playing")):
			_fail("reduce motion: the bloom must not bow / puff")
		await _wait(2.0)
		var feet_after: Vector2 = field.call("pip_feet")
		if feet_after.distance_to(rm["feet"]) > 1.0 or bool(field.call("is_pip_wandering")):
			_fail("reduce motion: after the visit Pip stays next to the bloom (moved to %s)" % str(feet_after.round()))
		if int(field.get("_pip_state")) != 0:
			_fail("reduce motion: Pip must go idle after the visit (state %d)" % int(field.get("_pip_state")))
		print("field_pip_walk_smoke: reduce motion — tap walked Pip to %s and he stayed" % str((rm["feet"] as Vector2).round()))
	gs.set("reduce_motion", false)

	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("field_pip_walk_smoke FAILED")
		quit(1)
		return
	print("field_pip_walk_smoke OK")
	quit(0)
