extends SceneTree

## FIX-TEL-7d (2026-12-09): novi izgled dnevnog sanduka na kartici Gift.
##  1. Tri SVG teksture postoje (ResourceLoader.exists — i u exportu) i učitavaju se.
##  2. Tri stanja kartice biraju tri različite teksture (spreman / uzet / zaključan).
##  3. Spreman sanduk se njiše (najviše ±4°), uzet i zaključan stoje; sakrivena kartica ne animira.
##  4. Reduce motion → nagib 0 cijelo vrijeme (i kad se prekidač upali usred njihanja).
##  1b. FIX-TEL-8c: pravi sanduk — drvo + zlatni obod (ne lavanda), sjaj samo na spremnom, katanac na
##      zaključanom, prigušen otvoren; omjer teksture = CHEST_ASPECT.
##  5. Home polje: stanja prate GameState; tap na spreman sanduk i dalje otvara poklon.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const CARD := "res://scripts/ui/home_gift_card.gd"
const TEX := {
	"ready": "res://assets/home/daily_chest_ready.svg",
	"open": "res://assets/home/daily_chest_open.svg",
	"locked": "res://assets/home/daily_chest_locked.svg",
}
const MAX_ANGLE := 4.0 * PI / 180.0 + 0.0001

var _backup := ""
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("daily_chest_look_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _set_card(card: Control, state: String) -> void:
	card.set("locked", state == "locked")
	card.set("claimable", state == "ready")


func _tex_path(card: Control) -> String:
	var tex := card.call("chest_texture") as Texture2D
	return tex.resource_path if tex != null else ""


## Najveći |nagib| tokom n frejmova.
func _max_angle(card: Control, n: int) -> float:
	var m := 0.0
	for _i in n:
		await process_frame
		m = maxf(m, absf(float(card.call("chest_angle"))))
	return m


## Boja teksture u tački (u, v) viewBoxa 160 x 140.
func _px(img: Image, u: float, v: float) -> Color:
	var x := clampi(int(u / 160.0 * img.get_width()), 0, img.get_width() - 1)
	var y := clampi(int(v / 140.0 * img.get_height()), 0, img.get_height() - 1)
	return img.get_pixel(x, y)


func _warm(c: Color) -> bool:
	return c.a > 0.9 and c.r > c.g and c.g > c.b and c.r - c.b > 0.25


func _check_chest_art() -> void:
	var card_gd := load(CARD) as GDScript
	var aspect := float(card_gd.get_script_constant_map().get("CHEST_ASPECT", 0.0))
	for state in TEX:
		var tex := load(TEX[state]) as Texture2D
		if tex == null:
			continue
		if absf(float(tex.get_height()) / float(tex.get_width()) - aspect) > 0.02:
			_fail("%s is %dx%d — CHEST_ASPECT %.3f no longer matches (update home_gift_card.gd)"
					% [state, tex.get_width(), tex.get_height(), aspect])
		if card_gd.call("texture_for", state) != tex:
			_fail("HomeGiftCard.texture_for(%s) should return %s" % [state, TEX[state]])
		var img := tex.get_image()
		if img == null:
			_fail("%s has no image data" % state)
			continue
		if img.is_compressed():
			img.decompress()
		# Prednja daska (lijevo od brave, ispod oboda) i poklopac.
		var front := _px(img, 54.0, 112.0)
		var lid := _px(img, 60.0, 50.0) if state != "open" else _px(img, 80.0, 10.0)
		for c in [front, lid]:
			if state == "open":
				# Prigušeno drvo: toplo, ali blijedo.
				if c.a < 0.9 or c.r < c.b or c.s > 0.35:
					_fail("open chest should be washed-out wood, got %s" % c.to_html())
			elif not _warm(c):
				_fail("%s chest should be warm wood (not the old lavender box), got %s" % [state, c.to_html()])
			if c.b > c.g + 0.05:
				_fail("%s chest still looks lavender (%s)" % [state, c.to_html()])
		# Zlatni obod preko sredine.
		var rim := _px(img, 24.0, 71.0)
		if not (rim.r > 0.85 and rim.g > 0.75 and rim.b < 0.75) and state != "open":
			_fail("%s chest should have a gold rim, got %s" % [state, rim.to_html()])
	var ready_img := (load(TEX.ready) as Texture2D).get_image()
	var locked_img := (load(TEX.locked) as Texture2D).get_image()
	if ready_img != null and locked_img != null:
		# Sjaj iza spremnog sanduka; zaključan je bez sjaja (prozirno iznad poklopca).
		if _px(ready_img, 80.0, 6.0).a < 0.1:
			_fail("the ready chest should have a soft glow around it")
		if _px(locked_img, 80.0, 6.0).a > 0.05:
			_fail("the locked chest should not glow")
		# Katanac (čelik, hladno sivo) na zaključanom, zlatna brava na spremnom.
		var lock_c := _px(locked_img, 88.0, 108.0)
		if not (lock_c.b >= lock_c.r and lock_c.s < 0.25 and lock_c.v > 0.6):
			_fail("the locked chest should show a steel padlock, got %s" % lock_c.to_html())
		var latch := _px(ready_img, 72.0, 76.0)
		if not (latch.r > 0.85 and latch.g > 0.75 and latch.b < 0.6):
			_fail("the ready chest should show a gold latch, got %s" % latch.to_html())


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("reduce_motion", false)

	# --- 1 · teksture ---
	for state in TEX:
		var path: String = TEX[state]
		if not ResourceLoader.exists(path):
			_fail("%s is missing (run scripts/godot-import.ps1)" % path)
		elif not (load(path) is Texture2D):
			_fail("%s does not load as a Texture2D" % path)

	# --- 1b · FIX-TEL-8c: pravi sanduk (drvo + zlato), ne lavanda kutija; isti omjer kao kartica ---
	_check_chest_art()

	# --- 2 · tri stanja = tri teksture ---
	var card := (load(CARD) as GDScript).new() as Control
	card.position = Vector2(40, 40)
	card.size = Vector2(180, 180)
	root.add_child(card)
	await process_frame
	var seen := {}
	for state in ["ready", "open", "locked"]:
		_set_card(card, state)
		if str(card.call("chest_state")) != state:
			_fail("card state should be %s, got %s" % [state, card.call("chest_state")])
		var path := _tex_path(card)
		if path != TEX[state]:
			_fail("state %s should draw %s, got '%s'" % [state, TEX[state], path])
		seen[path] = true
	if seen.size() != 3:
		_fail("the three states should use three different textures: %s" % seen.keys())

	# --- 3 · njihanje ---
	_set_card(card, "ready")
	var sway := await _max_angle(card, 60)
	if sway <= 0.002:
		_fail("the ready chest should sway (max angle %.4f rad)" % sway)
	if sway > MAX_ANGLE:
		_fail("the sway should stay within ±4° (max %.2f°)" % rad_to_deg(sway))
	for state in ["open", "locked"]:
		_set_card(card, state)
		var a := await _max_angle(card, 30)
		if a != 0.0:
			_fail("the %s chest must stand still (angle %.4f)" % [state, a])
	_set_card(card, "ready")
	await _frames(10)
	card.visible = false
	await process_frame
	if card.is_processing() or float(card.call("chest_angle")) != 0.0:
		_fail("a hidden card must not animate")
	card.visible = true
	await _frames(10)
	if not card.is_processing():
		_fail("the ready chest should sway again once the card is shown")

	# --- 4 · Reduce motion ---
	_gs.set("reduce_motion", true)
	var still := await _max_angle(card, 90)
	if still != 0.0:
		_fail("with Reduce motion the ready chest must stand still (max angle %.4f)" % still)
	_gs.set("reduce_motion", false)
	card.queue_free()
	await process_frame

	# --- 5 · Home polje ---
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("last_daily_chest_day", "")
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	var menu: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if menu == null:
		_fail("hub never loaded")
		CampSmokeUtil.restore_save(self, _backup)
		quit(1)
		return
	await _frames(2)
	var stage: Node = menu.get_node("%SeasonStage")
	_gs.call("set_active_season", "country_bloom")
	stage.call("show_season", "country_bloom", false)
	await _wait(0.4)
	stage.call("open_season_field", "country_bloom", false)
	await _wait(1.5)
	var gift: Control = menu.get("gift_chest")
	if gift == null or not gift.is_visible_in_tree():
		_fail("the Gift card should be visible on the open season field")
	else:
		# Zaključan dok traje tutorijal — samo ako main_menu već postavlja `locked`.
		var src := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
		if src.is_empty() or src.contains("gift_chest.locked"):
			_gs.set("tutorial_complete", false)
			menu.call("_refresh_chest_card")
			if str(gift.call("chest_state")) != "locked":
				_fail("during the tutorial the chest should be locked, got %s" % gift.call("chest_state"))
			_gs.set("tutorial_complete", true)
		else:
			print("  NOTE: main_menu.gd does not set gift_chest.locked yet — locked-on-Home check skipped")
		_gs.set("last_daily_chest_day", Time.get_date_string_from_system())
		menu.call("_refresh_chest_card")
		if str(gift.call("chest_state")) != "open":
			_fail("after today's gift the chest should be open, got %s" % gift.call("chest_state"))
		_gs.set("last_daily_chest_day", "")
		menu.call("_refresh_chest_card")
		if str(gift.call("chest_state")) != "ready":
			_fail("with a gift waiting the chest should be ready, got %s" % gift.call("chest_state"))
		await _frames(20)
		# Tap (pravi događaj kroz viewport) i dalje otvara poklon.
		var at := gift.get_global_rect().get_center()
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.pressed = true
		down.position = at
		down.global_position = at
		root.push_input(down, true)
		var up := down.duplicate() as InputEventMouseButton
		up.pressed = false
		root.push_input(up, true)
		# Stanje, ne vrijeme (#115): čekaj da je današnji poklon uzet i sanduk otvoren (rok 8 s), ne 1 s.
		var today := Time.get_date_string_from_system()
		await SmokeWait.until(func() -> bool:
			return str(_gs.get("last_daily_chest_day")) == today and str(gift.call("chest_state")) == "open", 8.0)
		if str(_gs.get("last_daily_chest_day")) != Time.get_date_string_from_system():
			_fail("tapping the ready chest should claim today's gift")
		if str(gift.call("chest_state")) != "open":
			_fail("after the tap the chest should show open, got %s" % gift.call("chest_state"))
		if float(gift.call("chest_angle")) != 0.0:
			_fail("the open chest must not stay tilted")

	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("daily_chest_look_smoke OK")
	quit(0)
