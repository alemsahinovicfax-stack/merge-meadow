extends SceneTree

## N-74 (greske-katalog #524), u pravoj igri: pop-up Looksa i Ormar su dvije LookStagePip bine sa zajedničkim
## statičkim kešom atlasa dijelova. Tok: Shop › Looks pop-up Frost Pipa → zatvori → Ormar (nošen Blossom) →
## zatvori → opet pop-up Frost Pipa: bina mora imati oblake / pahulje (part_count kao prvi put), a ne samo
## pozadinu i Pipa. Pa isto uz LowRamMode (zatvaranje pusti sve, i svoj skin): isti pop-up, isti skin.
## N-76 (#526): pod LowRamMode zatvorena bina (pop-up Looksa i Ormar) ne drži nijednu sliku ni atlas dijelova.
## Bez statičkih tipova za klase koje vide GameState (-s skripta se kompajlira prije autoloada).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const X_ITEM := "pip_frost"
const W_ITEM := "pip_blossom"

var _failed: bool = false
var _backup := ""
var _gs: Node
var _hub: Node
var _lrm: Script
var _lsp: Script
var _usl: Script


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("looks_wardrobe_stage_parts_smoke: " + msg)


func _finish() -> void:
	if _lrm != null:
		_lrm.call("force", -1)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("looks_wardrobe_stage_parts_smoke OK")
	quit(0)


func _cached() -> Array:
	return _lsp.call("cached_skins")


func _find_shop(n: Node) -> Node:
	if n.has_method("get_tab_bar") and n.has_method("page_node"):
		return n
	for ch in n.get_children():
		var f := _find_shop(ch)
		if f != null:
			return f
	return null


## Čekaj dok bina ne pokaže skin (show_skin → _shown_key) ili 15 s.
func _until_shown(stage: Node, key: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while str(stage.get("_shown_key")) != key and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	for _i in 3:
		await process_frame
	return str(stage.get("_shown_key")) == key


func _looks_page() -> Node:
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		await process_frame
		var shop := _find_shop(_hub)
		if shop != null:
			var looks: Node = shop.call("_page", "looks") as Node
			if looks != null and looks.has_method("get_sheet") and looks.call("get_sheet") != null:
				shop.call("select_tab", "looks", false)
				await create_timer(0.6).timeout
				return looks
	return null


## Pop-up Looksa za X_ITEM: vrati broj dijelova na bini (−1 ako se nije pokazao), pa zatvori.
func _looks_pop_up(label: String) -> int:
	var looks := await _looks_page()
	if looks == null:
		_fail("Shop › Looks did not build")
		return -1
	var sheet: Node = looks.call("get_sheet")
	var stage: Node = sheet.get("stage")
	looks.call("_open_sheet", X_ITEM)
	var key := str(_usl.call("skin_key", X_ITEM))
	if not await _until_shown(stage, key):
		_fail("%s: the Looks stage did not show %s" % [label, key])
		return -1
	var n := int(stage.call("part_count"))
	print("looks_wardrobe_stage_parts_smoke: %s · %s parts %d · cached %s" % [label, key, n, str(_cached())])
	sheet.call("close", false)
	await create_timer(0.5).timeout
	return n


func _wardrobe() -> Node:
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await create_timer(0.8).timeout
	var page := _hub.find_child("Page_%d" % MetaHubPages.MAIN, true, false) as Control
	var field: Node = page.get_node_or_null("%SeasonStage")
	var sid := str(_gs.get("active_season_id"))
	field.call("open_season_field", sid)
	var tw: Tween = field.get("_field_tween")
	if tw:
		tw.kill()
	field.call("_set_u", 1.0)
	field.call("_on_field_tween_finished")
	await create_timer(1.0).timeout
	var ws: Node = page.get("wardrobe_sheet")
	ws.call("open", sid, false, "pip_skin")
	var key := str(_usl.call("skin_key", W_ITEM))
	if not await _until_shown(ws.get("_stage_pip"), key):
		_fail("the Wardrobe stage did not show %s" % key)
	print("looks_wardrobe_stage_parts_smoke: Wardrobe · %s · cached %s" % [key, str(_cached())])
	ws.call("close", false)
	await create_timer(0.5).timeout
	field.call("close_season_field", false)
	await create_timer(0.3).timeout
	return ws.get("_stage_pip")


## N-76: pod LowRamMode zatvorena bina ne drži slike bine ni atlase dijelova.
func _check_released(stage: Node, label: String) -> void:
	var holds := stage == null or not stage.has_method("holds_art") or bool(stage.call("holds_art"))
	print("looks_wardrobe_stage_parts_smoke: LowRamMode · %s closed · holds art %s" % [label, str(holds)])
	if holds:
		_fail("LowRamMode: the closed %s stage still holds its images / part atlases (N-76)" % label)


func _run() -> void:
	_gs = root.get_node("GameState")
	_lrm = load("res://scripts/visual/low_ram_mode.gd") as Script
	_lsp = load("res://scripts/ui/shop/look_stage_pip.gd") as Script
	_usl = load("res://scripts/visual/ui_shop_looks.gd") as Script
	# Koji put učitavanja bine radi: prozor / telefon = PriorityLoad u niti, headless = odmah, bez niti (#518).
	var pl := load("res://scripts/visual/priority_load.gd") as Script
	print("looks_wardrobe_stage_parts_smoke: display %s · stage art %s" % [DisplayServer.get_name(),
		"PriorityLoad thread job" if bool(pl.get("use_threads")) else "main thread, no thread job (headless)"])
	_lrm.call("force", 0)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {"pip_blossom": true, "pip_frost": true})
	cos.set("equipped", {"pip_skin": W_ITEM})
	cos.set("wardrobe_seen", 99)
	cos.set("looks_seen", CosmeticCatalog.catalog_version())
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	while current_scene == null or not current_scene.is_node_ready():
		await process_frame
	_hub = current_scene
	await create_timer(1.5).timeout

	# 1. Pop-up X → Ormar (W) → pop-up X.
	var first := await _looks_pop_up("pop-up 1")
	if first <= 0:
		_fail("%s should have clouds / snow on the Looks stage (parts %d)" % [X_ITEM, first])
	await _wardrobe()
	var x_key := str(_usl.call("skin_key", X_ITEM))
	if _cached().has(x_key):
		print("looks_wardrobe_stage_parts_smoke: note · the Wardrobe closing kept %s in the shared cache" % x_key)
	var again := await _looks_pop_up("pop-up 2 after the Wardrobe")
	if again != first:
		_fail("after the Wardrobe the Looks stage has %d parts, first time %d (N-74)" % [again, first])

	# 2. LowRamMode: zatvaranje pusti sve, i svoj skin; isti skin opet mora imati dijelove.
	_lrm.call("force", 1)
	var low_1 := await _looks_pop_up("LowRamMode 1")
	if not _cached().is_empty():
		_fail("LowRamMode: closing should keep no part atlas, kept %s" % str(_cached()))
	var looks := await _looks_page()
	_check_released((looks.call("get_sheet") as Node).get("stage") if looks != null else null, "Looks pop-up")
	var low_2 := await _looks_pop_up("LowRamMode 2")
	if low_1 <= 0 or low_2 != low_1:
		_fail("LowRamMode: the same skin reopened has %d parts, before %d (N-74)" % [low_2, low_1])
	_check_released(await _wardrobe(), "Wardrobe")
	_finish()
