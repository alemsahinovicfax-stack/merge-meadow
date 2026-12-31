extends SceneTree

## Dev (katalog #142): izgleda li tekst isto poslije GlyphCacheTrim — piksel po piksel, u istom procesu.
## Pravi hub (Home, Shop, Journal, Camp, Arena) i run u SubViewportu veličine telefona (MM_PHONE=1440x3200,
## logička širina 1080). Za svaki ekran: stablo na pauzi, shaderi s TIME privremeno bez materijala
## (inače se mijenjaju svaki frejm), pa:
##   A  — slika prije brisanja
##   A2 — ista scena 3 frejma kasnije, bez brisanja: šum (mora biti 0, inače poređenje ne vrijedi)
##   B  — poslije brisanja keša na oversamplingu 1,0 I ponovnog rasporeda svog teksta (THEME_CHANGED
##        ponovo oblikuje tekst; raspored tada pravi novi keš na 1,0) — „poslije" popravke
## Brisanje je prisilno i na 1080 px (tamo se u igri ne briše, jer se iz tog keša crta) — najgori slučaj.
## MM_PIX_PREWARM=1 (katalog #195): prije brisanja se zapamte glifovi keša na 1,0, poslije brisanja se odmah
## ponovo rasterizuju (render_glyph, kao predgrijavanje na lootu), pa B crta njih — na 1080 px se crta upravo iz
## tog keša, pa je to provjera da predgrijani glifovi izgledaju isto.
## Red: PIX <ekran> A-A2 <pikseli> A2-B <pikseli> ... Slike: MM_SHOTS=folder (<ekran>_A.png, _B.png, _diff.png).
##
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, APPDATA kopija, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 64x64 -s res://scripts/dev/glyph_trim_pixel_check.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const SETTLE_CAP_MS := 60000

var _backup := ""
var _svp: SubViewport
var _gs: Node
var _trim: GDScript
var _fails := 0
var _rows: Array[String] = []


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _entries_at_1() -> int:
	var n := 0
	for f: FontFile in _trim.call("fonts"):
		for ci in f.get_cache_count():
			n += f.get_size_cache_list(ci).size()
	return n


func _diff_count(a: Image, b: Image) -> int:
	if a.get_size() != b.get_size():
		return a.get_width() * a.get_height()
	var da := a.get_data()
	var db := b.get_data()
	if da == db:
		return 0
	var bpp := da.size() / (a.get_width() * a.get_height())
	var n := 0
	var i := 0
	while i < da.size():
		for k in bpp:
			if da[i + k] != db[i + k]:
				n += 1
				break
		i += bpp
	return n


func _diff_image(a: Image, b: Image) -> Image:
	var d := Image.create(a.get_width(), a.get_height(), false, Image.FORMAT_RGB8)
	for y in a.get_height():
		for x in a.get_width():
			d.set_pixel(x, y, Color.RED if a.get_pixel(x, y) != b.get_pixel(x, y) else a.get_pixel(x, y).darkened(0.7))
	return d


## Shaderi s TIME se mijenjaju i dok je stablo na pauzi — za vrijeme poređenja bez materijala.
func _freeze(scene: Node) -> Dictionary:
	var saved := {}
	for n in scene.find_children("*", "CanvasItem", true, false):
		var ci := n as CanvasItem
		var sm := ci.material as ShaderMaterial
		if sm != null and sm.shader != null and sm.shader.code.contains("TIME"):
			saved[ci] = sm
			ci.material = null
		if ci is GPUParticles2D:
			(ci as GPUParticles2D).speed_scale = 0.0
	return saved


func _unfreeze(saved: Dictionary) -> void:
	for ci: CanvasItem in saved:
		if is_instance_valid(ci):
			ci.material = saved[ci]


func _compare(label: String, scene: Node) -> void:
	paused = true
	var saved := _freeze(scene)
	await _frames(4)
	var a := _svp.get_texture().get_image()
	await _frames(3)
	var a2 := _svp.get_texture().get_image()
	var noise := _diff_count(a, a2)
	var before := _entries_at_1()
	var prewarm := OS.get_environment("MM_PIX_PREWARM") == "1"
	if prewarm:
		_trim.call("forget")
		for f: FontFile in _trim.call("fonts"):
			_trim.call("remember_font", f)
	var removed := 0
	for f: FontFile in _trim.call("fonts"):
		removed += int(_trim.call("trim_font", f))
	if prewarm:
		var warmed := int(_trim.call("prewarm_now"))
		var wr := "PREWARM %-8s nacrtano %d zapamćenih glifova prije novog rasporeda" % [label, warmed]
		print(wr)
		_rows.append(wr)
	# B0 (Q-01 / Q-15): igra poslije brisanja ništa ne precrtava — tekst koji je već nacrtan ostaje
	# u komandama crtanja. Ovo je slika koju igrač vidi; mora biti ista kao A2.
	await _frames(3)
	var b0 := _svp.get_texture().get_image()
	var changed0 := _diff_count(a2, b0)
	scene.propagate_notification(Control.NOTIFICATION_THEME_CHANGED)
	for n in scene.find_children("*", "CanvasItem", true, false):
		(n as CanvasItem).queue_redraw()
	await _frames(4)
	var b := _svp.get_texture().get_image()
	var after := _entries_at_1()
	var changed := _diff_count(a2, b)
	var row := "PIX %-8s %dx%d  A-A2 %d  A2-B0 %d  A2-B %d  (od %d)  keš 1,0 unosa (po varijacijama) prije %d, obrisano %d, poslije novog rasporeda %d  shadera s TIME %d" % [
		label, a.get_width(), a.get_height(), noise, changed0, changed, a.get_width() * a.get_height(), before, removed, after, saved.size()]
	print(row)
	_rows.append(row)
	# Polje: B (prisilno precrtavanje svega) pomjeri nasumične latice ambijenta — tu vrijedi samo B0.
	if noise != 0 or changed0 != 0 or (changed != 0 and label != "field"):
		_fails += 1
	var dir := OS.get_environment("MM_SHOTS")
	if not dir.is_empty():
		a2.save_png(dir.path_join("%s_A.png" % label))
		b.save_png(dir.path_join("%s_B.png" % label))
		b0.save_png(dir.path_join("%s_B0.png" % label))
		if changed0 != 0:
			_diff_image(a2, b0).save_png(dir.path_join("%s_diff0.png" % label))
		if changed != 0:
			_diff_image(a2, b).save_png(dir.path_join("%s_diff.png" % label))
	_unfreeze(saved)
	paused = false
	await _frames(2)


func _hub_settled(hub: Node) -> bool:
	var loaded: Array = hub.get("_pages_loaded")
	var settings: Variant = hub.get("_settings")
	return loaded.count(false) == 0 and settings != null and not bool(settings.call("is_building"))


func _wait_settled(hub: Node) -> void:
	var t0 := Time.get_ticks_msec()
	while not _hub_settled(hub) and Time.get_ticks_msec() - t0 < SETTLE_CAP_MS:
		await process_frame
	await _frames(60)


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.set("wallet_coins", 420)
	_gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
	_trim = load("res://scripts/visual/glyph_cache_trim.gd")
	_svp = SubViewport.new()
	var phone := OS.get_environment("MM_PHONE")
	if not phone.contains("x"):
		phone = "1080x2400"
	var pw := int(phone.get_slice("x", 0))
	var ph := int(phone.get_slice("x", 1))
	_svp.size = Vector2i(pw, ph)
	_svp.size_2d_override = Vector2i(1080, roundi(1080.0 * float(ph) / float(pw)))
	_svp.size_2d_override_stretch = true
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	# Ovdje briše samo _compare (periodično brisanje bi pomiješalo A i A2).
	_trim.set("target", _svp)
	_trim.set("enabled", false)
	await _frames(2)
	var head := "PHONE %dx%d  oversampling %.3f  brisanje u igri: %s" % [pw, ph, _svp.get_oversampling(),
		"da" if bool(_trim.call("needed", _svp.get_oversampling())) else "ne (1080 px)"]
	print(head)
	_rows.append(head)

	var hub := (load(HUB_SCENE) as PackedScene).instantiate()
	_svp.add_child(hub)
	await _wait_settled(hub)
	var pages := {"home": MetaHubPages.MAIN, "shop": MetaHubPages.SHOP, "journal": MetaHubPages.COLLECTION,
		"camp": MetaHubPages.CAMP, "arena": MetaHubPages.ARENA}
	for label: String in pages:
		hub.call("go_to_page", int(pages[label]), false)
		await _frames(90)
		await _compare(label, hub)
	# Q-01: polje sezone — dugme Play crta tekst u _draw i ne precrtava se dok igrač ništa ne dira.
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(30)
	var home_page: Node = hub.find_child("Page_%d" % MetaHubPages.MAIN, true, false)
	var stage: Node = home_page.get_node_or_null("%SeasonStage") if home_page else null
	if stage != null:
		stage.call("open_season_field", str(_gs.get("active_season_id")), false)
		await _frames(90)
		await _compare("field", hub)
	hub.queue_free()
	await _frames(3)

	_gs.set("active_season_id", "country_bloom")
	_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	_svp.add_child(run)
	# Bez sudara (kraj runa bi promijenio scenu usred poređenja).
	var player: Node = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	await _frames(180)
	await _compare("run", run)
	run.queue_free()
	await _frames(2)

	print("---- GLYPH TRIM PIXEL CHECK ----")
	for r in _rows:
		print(r)
	print("PIX REZULTAT %s (%d ekrana s razlikom)" % ["ISTO" if _fails == 0 else "RAZLIKA", _fails])
	CampSmokeUtil.restore_save(self, _backup)
	quit(0 if _fails == 0 else 1)
