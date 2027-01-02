extends SceneTree

## U2-a · pop-up Looksa (LookSheet + LookStagePip, spec design/ui-redesign/shop-looks/spec.md § 5):
##  1. raspored na visinama stranice od tableta 4:3 do 20:9: bina 320–1104, dugmad u panelu, ispod
##     560 px bine kompaktno (1 red opisa, bez čipova); visina se računa iz stranice (nikad 1633);
##  2. otvaranje: `ui_open`, proba izgleda (`apply` + `wear`) tek kad sheet stane; ekran ispod sakriven
##     (pravilo 5); oblačić „Tap Pip!" poslije ~1,1 s, tap na Pipa ga ugasi zauvijek (+ `pip_pop`);
##  3. tap na nebo = potpis, na sredinu bine = `ui_tap` + skok; bina ima ≤ 24 živa dijela;
##  4. ‹ › u krug kroz sekciju, tačke prate; brzi ‹ › ‹ ne ostavi Pipa u pogrešnom skinu;
##  5. zatvaranje: bina parkirana (bez hoda i oblačića), keš ≤ 2 skina, Pip ne radi ništa iza sheeta;
##  6. Reduce motion: sheet se otvori, dijelovi bine mirni, hod bez petlje skoka, ulaz bez pomaka.
## Pokretanje: godot --headless --path game -s res://scripts/dev/look_sheet_smoke.gd

var _backup := ""
var _failed := false
var _gs: Node
var _shop: Node
var _looks: Node
var _sheet: Node


## `-s` test se kompajlira prije autoloada: klase koje (i preko ovisnosti) zovu GameState / IAPManager
## učitavaju se tek u _run() (greske-katalog, -s i autoload).
var _SS: GDScript
var _LSP: GDScript
var _UL: GDScript

func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("look_sheet_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


## Pop-up potpuno otvoren (ShopSheet.is_fully_open): na sporom FPS-u SheetSlide traje duže od fiksnog
## čekanja, a bina, X i dugmad dotle još putuju — tap na staro mjesto pogodi nešto drugo (integracija 2. 1.).
func _wait_fully_open(s: Node, limit: float = 4.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limit * 1000.0):
		if bool(s.call("is_fully_open")):
			return true
		if not bool(s.call("is_open")) or bool(s.call("is_closing")):
			return false
		await process_frame
	return bool(s.call("is_fully_open"))


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await _frames(2)
	_touch(pos, false)
	await _frames(3)


func _heard(sound_id: String) -> bool:
	var am := root.get_node_or_null("AudioManager")
	return am != null and (am.get("recent") as Array).has(sound_id)


func _clear_heard() -> void:
	var am := root.get_node_or_null("AudioManager")
	if am != null:
		(am.get("recent") as Array).clear()


func _stage() -> Control:
	return _sheet.get("stage") as Control


func _stage_tap(local: Vector2) -> void:
	await _tap(_stage().get_global_transform_with_canvas() * local)


func _wait_ready(key: String, sec: float = 6.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0) and not bool(_stage().call("is_prepared", key)):
		await process_frame
	return bool(_stage().call("is_prepared", key))


func _run() -> void:
	_SS = load("res://scripts/ui/shop/shop_sheet.gd") as GDScript
	_LSP = load("res://scripts/ui/shop/look_stage_pip.gd") as GDScript
	_UL = load("res://scripts/visual/ui_shop_looks.gd") as GDScript
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {"pip_blossom": true})
	cos.set("equipped", {"pip_skin": "pip_blossom"})
	cos.set("looks_seen", CosmeticCatalog.catalog_version())
	_gs.set("wallet_coins", 4000)
	change_scene_to_file("res://scenes/ui/shop_screen.tscn")
	await _frames(30)
	_shop = current_scene
	_shop.call("select_tab", "looks", false)
	await _frames(10)
	_looks = _shop.call("_page", "looks") as Node
	_sheet = _looks.call("get_sheet") as Node
	if _sheet == null:
		_fail("Looks has no pop-up")
		_finish()
		return
	_check_fit()
	await _check_open()
	await _check_stage_taps()
	await _check_steps()
	await _check_close()
	await _check_reduce_motion()
	_finish()


func _finish() -> void:
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("look_sheet_smoke OK")
	quit(0)


# 1 ─────────────────────────────────────────────────────────────────────────


func _check_fit() -> void:
	var host := _shop as Control
	var real_h := host.size.y
	# Visine stranice: tablet 4:3 (1440), 16:10 (1728), 16:9 (1920), 19.5:9 (2340), 20:9 (2400), 21:9 (2520).
	for h in [1440.0, 1728.0, 1920.0, 2340.0, 2400.0, 2520.0]:
		_sheet.call("fit", h)
		var sheet_h := float(_sheet.get("sheet_h"))
		var stage_h := (_sheet.get("stage_slot") as Control).size.y
		var compact := bool(_sheet.get("compact"))
		if sheet_h > h - 16.0 + 0.5:
			_fail("h %.0f: sheet %.0f taller than the page" % [h, sheet_h])
		if stage_h < 320.0 - 0.5 or stage_h > 1104.0 + 0.5:
			_fail("h %.0f: stage %.0f outside 320–1104" % [h, stage_h])
		var holder := _sheet.get("holder") as Control
		var body := _sheet.get("body") as Control
		var bottom := body.position.y + holder.position.y + holder.size.y
		if bottom > sheet_h + 0.5:
			_fail("h %.0f: buttons end at %.0f, below the panel (%.0f)" % [h, bottom, sheet_h])
		if h >= 2340.0 and compact:
			_fail("h %.0f: tall phones should not be compact" % h)
		if compact and stage_h >= 560.0:
			_fail("h %.0f: compact only when the stage would be under 560" % h)
	_sheet.call("fit", real_h)


# 2 ─────────────────────────────────────────────────────────────────────────


func _check_open() -> void:
	_clear_heard()
	_looks.call("_open_sheet", "pip_lantern")
	await _frames(2)
	if not bool(_sheet.call("is_open")):
		_fail("pop-up did not open")
		return
	if not _heard("ui_open"):
		_fail("opening should play ui_open")
	if _heard("wear"):
		_fail("try-on (wear) must wait until the sheet settles")
	if not await _wait_ready("lantern"):
		_fail("Lantern stage not ready in 6 s")
		return
	if not await _wait_fully_open(_sheet):
		_fail("pop-up did not settle in 4 s")
	await _wait(0.15)
	if not bool(_sheet.call("is_under_hidden")):
		_fail("the Shop under an open pop-up should be hidden (rule 5)")
	if not _heard("wear"):
		_fail("try-on should play wear once the sheet settles")
	var actor := _stage().get("actor") as Node
	if actor == null or str(actor.get("skin")) != "lantern":
		_fail("stage Pip should wear Lantern")
		return
	_LSP._tap_hint_done = false
	await _wait(UiPip.anim_length("apply") + _LSP.BUBBLE_DELAY + 0.3)
	if not bool(_stage().call("bubble_shown")):
		_fail("'Tap Pip!' should show after the try-on")
	_clear_heard()
	await _stage_tap(_stage().call("pip_point") as Vector2)
	if bool(_stage().call("bubble_shown")):
		_fail("tap on Pip should hide the bubble")
	if not _heard("pip_pop") or not bool(actor.call("is_playing", "sig_lantern")):
		_fail("tap on Pip should play pip_pop and sig_lantern")
	if not _LSP._tap_hint_done:
		_fail("the hint should not come back once Pip was tapped")


# 3 ─────────────────────────────────────────────────────────────────────────


func _check_stage_taps() -> void:
	await _wait(1.6)
	var actor := _stage().get("actor") as Node
	_clear_heard()
	await _stage_tap(_stage().call("sky_point") as Vector2)
	if not bool(actor.call("is_playing", "sig_lantern")):
		_fail("tap on the sky should play the signature")
	await _wait(1.6)
	_clear_heard()
	# Sredina bine (ispod neba, iznad tla), lijevo od Pipa: jedinice umjetnosti (160, 560).
	await _stage_tap(_stage().call("_art_to_px", Vector2(160.0, 560.0)) as Vector2)
	if not _heard("ui_tap"):
		_fail("tap between sky and ground should play ui_tap")
	if bool(_stage().call("is_walking")):
		_fail("tap above the ground must not walk")
	var parts := int(_stage().call("part_count"))
	if parts > PartMotion.CARD_MAX_PARTS:
		_fail("stage has %d live parts (cap %d)" % [parts, PartMotion.CARD_MAX_PARTS])
	if bool(_stage().call("parts_still")) and parts > 0:
		_fail("stage parts should move with Reduce motion off")


# 4 ─────────────────────────────────────────────────────────────────────────


func _check_steps() -> void:
	var items: Array = _sheet.get("items")
	if items.size() < 3:
		_fail("Pip section should have several looks, got %d" % items.size())
		return
	var start := str(_sheet.get("item_id"))
	for _i in items.size():
		_sheet.call("step", 1)
		await _frames(2)
	if str(_sheet.get("item_id")) != start:
		_fail("› through the whole section should come back to %s, at %s" % [start, str(_sheet.get("item_id"))])
	# Brzo ‹ › ‹: završi na prethodnoj stavci, bina i Pip u njenom skinu.
	_sheet.call("step", -1)
	_sheet.call("step", 1)
	_sheet.call("step", -1)
	var want := str(_sheet.get("item_id"))
	var key: String = str(_UL.skin_key(want))
	if not await _wait_ready(key):
		_fail("stage for %s not ready after fast steps" % want)
		return
	await _wait(0.4)
	var actor := _stage().get("actor") as Node
	if str(_stage().get("skin_key")) != key or str(actor.get("skin")) != key:
		_fail("after ‹ › ‹ the stage should show %s (stage %s, Pip %s)" % [key, str(_stage().get("skin_key")), str(actor.get("skin"))])


# 5 ─────────────────────────────────────────────────────────────────────────


func _check_close() -> void:
	await _stage_tap(_stage().call("ground_point", 700.0) as Vector2)
	_sheet.call("close", false)
	await _frames(3)
	if bool(_sheet.call("is_open")):
		_fail("close(false) should close at once")
	if bool(_stage().call("is_walking")) or bool(_stage().call("bubble_shown")):
		_fail("closing should park the stage (no walk, no bubble)")
	if _LSP.cached_skins().size() > 2:
		_fail("stage cache keeps at most 2 skins, has %s" % str(_LSP.cached_skins()))


# 6 ─────────────────────────────────────────────────────────────────────────


func _check_reduce_motion() -> void:
	_gs.set("reduce_motion", true)
	_looks.call("_open_sheet", "pip_acorn")
	if not await _wait_ready("acorn"):
		_fail("RM: Acorn stage not ready")
		return
	if not await _wait_fully_open(_sheet):
		_fail("RM: pop-up did not settle in 4 s")
	await _wait(0.5)
	if not bool(_sheet.call("is_open")):
		_fail("RM: pop-up should open")
	if absf((_stage() as Control).position.x) > 0.5:
		_fail("RM: stage should not slide in")
	if not bool(_stage().call("parts_still")):
		_fail("RM: stage parts should stand still")
	await _stage_tap(_stage().call("ground_point", 260.0) as Vector2)
	var actor := _stage().get("actor") as Node
	if bool(_stage().call("is_walking")) and str(actor.get("loop_id")) == "hop":
		_fail("RM: Pip should slide, not loop the hop")
	_sheet.call("close", false)
	await _frames(3)
	_gs.set("reduce_motion", false)
