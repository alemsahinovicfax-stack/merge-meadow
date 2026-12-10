extends SceneTree

## Dev (FIX-TEL-7d, 2026-12-09): slike novog dnevnog sanduka. BEZ --headless (prozor = omjer telefona).
## PNG u $MM_OUT (ili %TEMP%/mm_daily_chest).
##  · MM_MODE=preview — samo SVG-ovi (čita tekst SVG-a, radi i prije importa): 3 stanja na 3×,
##    na pravoj veličini (108 px, ekran 1080) i na veličini prozora 405 (≈ 40 px).
##  · inače — kartica Gift u tri stanja na pravoj veličini (SubViewport 1:1) + Home polje u tri stanja.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const STATES: Array[String] = ["ready", "open", "locked"]
const BG := Color("#243329")

var _out := ""
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s.png" % name))
	print("captured ", name)


func _svg_image(state: String, width: float) -> Image:
	var path := "res://assets/home/daily_chest_%s.svg" % state
	var text := FileAccess.get_file_as_string(path)
	var img := Image.new()
	img.load_svg_from_string(text, width / 160.0)
	return img


func _preview() -> void:
	var sheet := Image.create(3 * 500, 480 + 140 + 60, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#FFF8F0"))
	for i in STATES.size():
		var big := _svg_image(STATES[i], 480.0)
		sheet.blend_rect(big, Rect2i(Vector2i.ZERO, big.get_size()), Vector2i(i * 500 + 10, 0))
		var real := _svg_image(STATES[i], 108.0)
		sheet.blend_rect(real, Rect2i(Vector2i.ZERO, real.get_size()), Vector2i(i * 500 + 10, 480))
		var small := _svg_image(STATES[i], 40.0)
		sheet.blend_rect(small, Rect2i(Vector2i.ZERO, small.get_size()), Vector2i(i * 500 + 160, 480 + 20))
	sheet.save_png(_out.path_join("00_preview.png"))
	print("captured 00_preview")


## Tri kartice 1:1 (180 px = prava veličina na ekranu 1080) na tamnoj pozadini Homea.
func _cards_real_size() -> void:
	var card_script := load("res://scripts/ui/home_gift_card.gd") as GDScript
	var svp := SubViewport.new()
	svp.size = Vector2i(3 * 220 + 20, 240)
	svp.transparent_bg = false
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(svp)
	var bg := ColorRect.new()
	bg.color = BG
	bg.size = Vector2(svp.size)
	svp.add_child(bg)
	for i in STATES.size():
		var card := card_script.new() as Control
		card.position = Vector2(20 + i * 220, 30)
		card.size = Vector2(180, 180)
		card.set("drop", true)
		card.set("locked", STATES[i] == "locked")
		card.set("claimable", STATES[i] == "ready")
		svp.add_child(card)
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	svp.get_texture().get_image().save_png(_out.path_join("01_cards_1to1.png"))
	print("captured 01_cards_1to1")
	svp.queue_free()


## Isječak kartice sa slike prozora (veličina kakvu vidi prozor 405) — za uvećani pregled.
func _card_crop(card: Control) -> Image:
	var img := root.get_texture().get_image()
	var scale := float(img.get_width()) / float(card.get_viewport_rect().size.x)
	var rr := card.get_global_rect().grow(16.0)
	var r := Rect2i(Vector2i(rr.position * scale), Vector2i(rr.size * scale)).intersection(
			Rect2i(Vector2i.ZERO, img.get_size()))
	return img.get_region(r)


func _save_zoom(crops: Array[Image]) -> void:
	if crops.is_empty():
		return
	var cw := crops[0].get_width()
	var ch := crops[0].get_height()
	var sheet := Image.create(cw * crops.size(), ch, false, Image.FORMAT_RGBA8)
	for i in crops.size():
		var c := crops[i]
		c.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(c, Rect2i(Vector2i.ZERO, c.get_size()), Vector2i(i * cw, 0))
	sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
	sheet.save_png(_out.path_join("03_field_cards_zoom3x.png"))
	print("captured 03_field_cards_zoom3x")


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_daily_chest")
	DirAccess.make_dir_recursive_absolute(_out)
	if OS.get_environment("MM_MODE") == "preview":
		_preview()
		quit(0)
		return
	_gs = root.get_node("GameState")
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("last_daily_chest_day", "")
	_gs.set("wallet_coins", 2400)
	await _cards_real_size()
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(3.0)
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var menu: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = menu.get_node("%SeasonStage")
	_gs.call("set_active_season", "country_bloom")
	stage.call("show_season", "country_bloom", false)
	await _wait(0.6)
	stage.call("open_season_field", "country_bloom", false)
	await _wait(2.0)
	var card: Control = menu.get("gift_chest")
	var crops: Array[Image] = []
	for state in STATES:
		_gs.set("tutorial_complete", state != "locked")
		_gs.set("last_daily_chest_day", Time.get_date_string_from_system() if state == "open" else "")
		menu.call("_refresh_chest_card")
		# Ako main_menu još ne postavlja locked, ovdje se simulira ta jedna linija.
		card.set("locked", state == "locked")
		await _wait(0.9)
		await _shot("02_field_%s" % state)
		crops.append(_card_crop(card))
	_save_zoom(crops)
	print("daily_chest_capture OK")
	quit(0)
