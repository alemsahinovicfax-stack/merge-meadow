extends SceneTree

## FIX-TEL-7a (2026-12-09): kartica sezone na visokom telefonu raste do tačkica, a dodatna
## visina nosi traku stanja (level · livada · Endless / šta treba / nove teme).
##  · 1080 × 1920: kartica, Play, strelice i diskovi su TAČNO kao prije (± 1 px), bez trake.
##  · 1080 × 2400 (i s izrezom kamere 110 px): između dna kartice i tačkica ≤ 40 px, traka
##    postoji, stane u karticu i ne dira cvijeće / status / Pipa; diskovi ≤ +12 %.
##  · prelaz kartica → polje → kartica bez skoka (rect na u = 0 i u = 1, i svaki frame).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const TOL := 1.0
## Stanje, ne vrijeme (#115): koliko px kadar prelaza smije odstupiti od putanje (float32 zaokruživanje).
const PATH_TOL := 2.0

var _backup := ""
var _failed := false
var V: GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("home_layout_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _near(a: Rect2, b: Rect2, tol: float = TOL) -> bool:
	return a.position.distance_to(b.position) <= tol and a.size.distance_to(b.size) <= tol


func _rect(c: Control) -> Rect2:
	return Rect2(c.position, c.size)


func _settle(stage: Node) -> void:
	# Stanje, ne vrijeme (#115): rok po satu (15 s), ne 400 frejmova (brz headless ih potroši prije kraja).
	await SmokeWait.until(func() -> bool: return not bool(stage.call("is_busy")), 15.0)
	await _frames(2)


func _run() -> void:
	V = load("res://scripts/visual/ui_home_v3.gd")
	var safe: GDScript = load("res://scripts/ui/safe_area_helper.gd")
	var gs: Node = root.get_node("GameState")
	await process_frame
	gs.set("save_async_enabled", false)
	gs.set("skip_debug_season_unlock", true)
	gs.call("reset_seasons_to_s1")
	(gs.get("unlocked_seasons") as Array).append("frost_orchard")
	gs.set("tutorial_complete", true)
	gs.set("reduce_motion", false)
	gs.set("wallet_coins", 2400)
	gs.set("last_daily_chest_day", Time.get_date_string_from_system())
	# Build 21 (P2, 10f7): „Meadow 0 /" za Frost Orchard ne smije zavisiti od savea igrača
	# (vlasnikov save ima izraslo cvijeće) — test kreće bez ijednog izraslog ★3.
	(gs.get("crystal_stash_domain") as RefCounted).set("grown", {})
	var d: LevelPathDomain = gs.get("level_path_domain")
	d.reset()
	d.set_level("country_bloom", 7)

	for case in [[1920, false], [2400, false], [2400, true]]:
		var page_h: int = case[0]
		var cutout: bool = case[1]
		safe.set("debug_override", Vector4(110, 0, 0, 0) if cutout else Vector4(-1, -1, -1, -1))
		var tag := "%d%s" % [page_h, " cutout" if cutout else ""]
		var svp := SubViewport.new()
		svp.size = Vector2i(1080, page_h)
		svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(svp)
		var hub: Node = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
		svp.add_child(hub)
		await _frames(30)
		hub.call("go_to_page", MetaHubPages.MAIN, false)
		await _frames(10)
		var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
		var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
		var stage: Control = home.get_node("%SeasonStage")
		gs.call("set_active_season", "country_bloom")
		stage.call("show_season", "country_bloom", false)
		await _frames(4)
		await _check_page(stage, tag)
		svp.queue_free()
		await _frames(3)
	safe.set("debug_override", Vector4(-1, -1, -1, -1))

	# Hub u pozadini grije scene (run, loot) kroz BackgroundLoad; izlaz usred učitavanja
	# obori obstacle.tscn („Parse Error … non-existent resource") — sačekaj da se završi.
	var t0 := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("home_layout_smoke FAILED")
		quit(1)
		return
	print("home_layout_smoke OK")
	quit(0)


func _check_page(stage: Control, tag: String) -> void:
	var page := stage.size
	var extra := maxf(0.0, page.y - (V.PAGE as Vector2).y)
	var card: Control = stage.get_node("%SeasonCard")
	var play: Control = stage.get_node("%PlayButton")
	var prev: Control = stage.get_node("%PrevSeason")
	var next: Control = stage.get_node("%NextSeason")
	var pip: Control = stage.get_node("%TravelPip")
	var content: Control = stage.call("get_card_content")
	var card_r := _rect(card)
	print("%s: page %s extra %.0f card %s" % [tag, page, extra, card_r])

	if extra < 0.5:
		# --- 16:9: ništa se ne pomjera ---
		if not _near(card_r, V.CARD_RECT):
			_fail("%s: card should stay at %s, got %s" % [tag, V.CARD_RECT, card_r])
		if not _near(_rect(play), V.PLAY_CARD["rect"]):
			_fail("%s: Play should stay at %s, got %s" % [tag, V.PLAY_CARD["rect"], _rect(play)])
		if not _near(_rect(prev), V.PREV_RECT) or not _near(_rect(next), V.NEXT_RECT):
			_fail("%s: arrows moved: %s / %s" % [tag, _rect(prev), _rect(next)])
		var discs: Array = content.call("disc_rects")
		for i in discs.size():
			if not _near(discs[i], V.ROSTER6[i]):
				_fail("%s: disc %d moved: %s" % [tag, i, discs[i]])
		if bool(content.call("has_strip")):
			_fail("%s: no status strip on 16:9" % tag)
		var pip_r: Rect2 = pip.get("rect")
		if pip_r.position.distance_to(V.PIP_CARD_POS) > TOL:
			_fail("%s: Pip on the card moved: %s" % [tag, pip_r])
		await _check_transition(stage, tag)
		return

	# --- visok telefon ---
	if extra < 140.0:
		_fail("%s: expected a tall page (extra ≥ 140), got %.0f" % [tag, extra])
		return
	var dots_top := float(V.DOTS_TOP) + extra
	var gap := dots_top - card_r.end.y
	if gap < 0.0 or gap > 40.0:
		_fail("%s: card bottom %.0f to dots %.0f = %.0f px (want 0–40)" % [tag, card_r.end.y, dots_top, gap])
	if absf(card_r.position.y - (V.CARD_RECT as Rect2).position.y) > TOL:
		_fail("%s: card top should stay at 172, got %.0f" % [tag, card_r.position.y])
	var pr: Rect2 = play.call("button_rect")
	if absf(play.position.y - (pr.position.y + extra)) > TOL:
		_fail("%s: Play should sit extra px lower (button_rect contract)" % tag)
	if card_r.end.y > play.position.y:
		_fail("%s: card overlaps Play" % tag)
	# Diskovi rastu najviše 12 %, ostaju u kartici, ne preklapaju se.
	var discs2: Array = content.call("disc_rects")
	for i in discs2.size():
		var r: Rect2 = discs2[i]
		var base: Rect2 = V.ROSTER6[i]
		if r.size.x > base.size.x * 1.12 + 0.5 or r.size.x < base.size.x - 0.5:
			_fail("%s: disc %d size %.1f outside 1.00–1.12 × %.0f" % [tag, i, r.size.x, base.size.x])
		if r.position.y < 160.0:
			_fail("%s: disc %d reaches the season name (%.0f)" % [tag, i, r.position.y])
	await _check_strip(stage, content, tag, card_r, "country_bloom", ["Level 7 / 25", "Meadow"])
	# Pip stoji ispod cvijeća, iznad trake.
	var pip_r2: Rect2 = pip.get("rect")
	var strip0: Array = content.call("strip_rects")
	if not strip0.is_empty():
		var strip_top := card_r.position.y + (strip0[0] as Rect2).position.y
		if pip_r2.end.y > strip_top - 4.0:
			_fail("%s: Pip (%s) runs into the strip (top %.0f)" % [tag, pip_r2, strip_top])
		var last_disc: Rect2 = discs2[discs2.size() - 1]
		if pip_r2.position.y + 40.0 < card_r.position.y + last_disc.end.y:
			_fail("%s: Pip sits over the flowers" % tag)
	# Strelice: u visini drugog reda, unutar kartice.
	if prev.position.y < card_r.position.y or prev.position.y + prev.size.y > card_r.end.y:
		_fail("%s: arrows left the card" % tag)
	stage.call("show_season", "frost_orchard", false)
	await _frames(3)
	await _check_strip(stage, content, tag, card_r, "frost_orchard", ["Level 1 / 25", "Meadow 0 /"])
	stage.call("show_season", "lantern_meadow", false)
	await _frames(3)
	await _check_strip(stage, content, tag, card_r, "lantern_meadow", ["from Frost Orchard"])
	stage.call("show_season", "moonlit_warren", false)
	await _frames(3)
	if str(stage.call("viewed_id")) == "moonlit_warren":
		await _check_strip(stage, content, tag, card_r, "moonlit_warren", ["new flowers", "Not yours yet"])
	stage.call("show_season", "country_bloom", false)
	await _frames(3)
	await _check_transition(stage, tag)


func _check_strip(stage: Control, content: Control, tag: String, card_r: Rect2, id: String, want: Array) -> void:
	if str(stage.call("viewed_id")) != id:
		_fail("%s: could not show %s" % [tag, id])
		return
	if not bool(content.call("has_strip")):
		_fail("%s %s: status strip missing on the tall card" % [tag, id])
		return
	var texts: PackedStringArray = content.call("strip_texts")
	var joined := " | ".join(texts)
	print("  %s strip: %s (font %d)" % [id, joined, int(content.call("strip_font_px"))])
	for w in want:
		if joined.find(str(w)) < 0:
			_fail("%s %s: strip should mention '%s', got '%s'" % [tag, id, w, joined])
	var rects: Array = content.call("strip_rects")
	var inner := Rect2(Vector2(16, 0), Vector2(card_r.size.x - 32.0, card_r.size.y - 16.0))
	var low := 0.0
	for r: Rect2 in content.call("disc_rects"):
		low = maxf(low, r.end.y)
	for r: Rect2 in content.call("name_boxes"):
		low = maxf(low, r.end.y)
	for part in ["gate", "unlock", "buy", "owned", "soon"]:
		var pr: Rect2 = content.call("part_rect", part)
		if pr.size.x > 0.0:
			low = maxf(low, pr.end.y + 8.0)
	for r: Rect2 in content.call("chip_rects"):
		low = maxf(low, r.end.y)
	for i in rects.size():
		var r: Rect2 = rects[i]
		if not inner.encloses(r):
			_fail("%s %s: strip pill %d %s leaves the card" % [tag, id, i, r])
		if r.position.y < low:
			_fail("%s %s: strip pill %d (top %.0f) overlaps the card content (bottom %.0f)" % [tag, id, i, r.position.y, low])
		if i > 0 and (rects[i - 1] as Rect2).intersects(r):
			_fail("%s %s: strip pills overlap" % [tag, id])


## Prelaz kartica → polje → kartica: rect na u = 0 je kartica (viša na visokom telefonu),
## na u = 1 cijela stranica, a između nema skoka.
func _check_transition(stage: Control, tag: String) -> void:
	var page := stage.size
	var card: Control = stage.get_node("%SeasonCard")
	var clip: Control = stage.get_node("%FieldClip")
	var idle := _rect(card)
	var r0: Rect2 = V.call("card_rect_at", 0.0, page)
	var r1: Rect2 = V.call("card_rect_at", 1.0, page)
	if not _near(r0, idle):
		_fail("%s: card_rect_at(0) %s != card %s" % [tag, r0, idle])
	if not _near(r1, Rect2(Vector2.ZERO, page)):
		_fail("%s: card_rect_at(1) should be the whole page, got %s" % [tag, r1])
	if not bool(stage.call("open_season_field", "country_bloom", true)):
		_fail("%s: field did not open" % tag)
		return
	# Stanje, ne vrijeme (#115): prelaz je linearan po satu (0,56 s × ~2100 px), pa pod opterećenjem
	# (frejm 160+ ms) i ispravan prelaz pređe > 600 px u jednom frejmu. Zato se svaki frejm poredi s
	# putanjom card_rect_at(ease_t(u)) za u koji je stage stvarno nacrtao (transition_u), a „skok" je
	# dio koraka koji napredak u ne objašnjava. Na 60 fps putanja pređe ≤ ~95 px po frejmu, pa prag od
	# 600 px hvata isto kao prije; kartica koja na u = 0 kreće s druge visine pada i na putanji (± 2 px).
	# Petlje imaju rok po satu (15 s), ne 400 frejmova.
	var seen := {"last": idle, "last_want": r0, "step": 0.0, "jump": 0.0, "off": 0.0, "off_u": 0.0, "off_rect": idle}
	var t_open := Time.get_ticks_msec()
	while SmokeWait.since(t_open) < 15000:
		await process_frame
		_track_step(stage, _rect(clip), page, seen)
		if not bool(stage.call("is_field_transitioning")):
			break
	if not _near(_rect(clip), Rect2(Vector2.ZERO, page)):
		_fail("%s: open field should fill the page, got %s" % [tag, _rect(clip)])
	stage.call("close_season_field", true)
	var t_close := Time.get_ticks_msec()
	while SmokeWait.since(t_close) < 15000:
		await process_frame
		if card.visible:
			_track_step(stage, _rect(card), page, seen)
		if not bool(stage.call("is_field_transitioning")):
			break
	await _settle(stage)
	if not _near(_rect(card), idle):
		_fail("%s: after closing the card should be back at %s, got %s" % [tag, idle, _rect(card)])
	# Stanje, ne vrijeme (#115): svaki nacrtani frejm prelaza leži na putanji kartica → stranica.
	if float(seen["off"]) > PATH_TOL:
		_fail("%s: the card leaves the transition path by %.0f px at u %.2f (%s)" % [
			tag, float(seen["off"]), float(seen["off_u"]), seen["off_rect"]])
	# Headless frame je ~1/60 s ili sporiji; 560 ms prelaz × ~2100 px — korak od 600 px bi
	# bio skok (npr. kartica koja na u = 0 kreće s druge visine). Mjeri se korak preko putanje (gore).
	var max_step := float(seen["jump"])
	if max_step > 600.0:
		_fail("%s: the card jumps %.0f px in one frame during the transition" % [tag, max_step])
	print("  %s transition max step %.0f px (beyond the path %.0f px)" % [tag, float(seen["step"]), max_step])


## Stanje, ne vrijeme (#115): jedan nacrtani frejm prelaza — odstupanje od putanje za u ovog
## frejma i „skok" = korak kartice minus korak putanje između u prošlog i ovog frejma.
func _track_step(stage: Control, cur: Rect2, page: Vector2, seen: Dictionary) -> void:
	var u := float(stage.call("transition_u"))
	var want: Rect2 = V.call("card_rect_at", float(V.call("ease_t", u)), page)
	var last: Rect2 = seen["last"]
	var last_want: Rect2 = seen["last_want"]
	var step := maxf(cur.position.distance_to(last.position), cur.end.distance_to(last.end))
	var path_step := maxf(want.position.distance_to(last_want.position), want.end.distance_to(last_want.end))
	seen["step"] = maxf(float(seen["step"]), step)
	seen["jump"] = maxf(float(seen["jump"]), step - path_step)
	var off := maxf(cur.position.distance_to(want.position), cur.end.distance_to(want.end))
	if off > float(seen["off"]):
		seen["off"] = off
		seen["off_u"] = u
		seen["off_rect"] = cur
	seen["last"] = cur
	seen["last_want"] = want
