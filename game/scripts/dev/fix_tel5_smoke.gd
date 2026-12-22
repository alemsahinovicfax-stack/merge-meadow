extends SceneTree

## FIX-TEL-5 (2026-11-21, prijave s telefona, build 14):
##  1. Journal: NEW se pali samo kad vrsta stigne do tiera koji još nije imala. Prije je svako
##     T3 spajanje i svaki T3 koji uđe u stash ponovo palio NEW za cvijeće koje igrač već ima.
##  2. Roza tačka „čeka sanduk na Level Pathu" u polju stoji na uglu Play dugmeta i na visokom
##     telefonu (lebdjela je 233 px iznad, pored Pipa); bez sanduka je nema.
##  3. Jednokratni reset napretka: save bez reset_epoch (buildovi do code 14) se na telefonu
##     briše pri prvom pokretanju; novi save se ne briše; na laptopu se ništa ne briše.
## S prozorom (MM_OUT postavljen) snimi i sliku polja na visokom ekranu.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SAVE := "user://player_save.json"

var _backup := ""
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("fix_tel5_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _pending(gs: Node) -> Dictionary:
	return gs.get("collection_journal_pending") as Dictionary


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	await process_frame

	# --- 1 · Journal NEW ---
	gs.set("discovered_blooms", {"pumpkin": true, "tulip": true, "clover": true})
	gs.set("collection_kept_tiers", {"pumpkin": 3, "tulip": 2})
	gs.set("collection_journal_pending", {})
	gs.call("record_star3_in_album", "pumpkin")
	if not _pending(gs).is_empty():
		_fail("a ★3 the player already had must not turn NEW again: %s" % _pending(gs))
	gs.call("record_merge_tier_in_album", "tulip", 2)
	if not _pending(gs).is_empty():
		_fail("merging to a tier already in the Journal must not turn NEW: %s" % _pending(gs))
	var arena = gs.get("arena_domain")
	if arena == null:
		_fail("arena domain not found")
	else:
		var chips := {
			1: {"chip_id": 1, "type_id": "pumpkin", "tier": 2, "pos": Vector2.ZERO},
			2: {"chip_id": 2, "type_id": "pumpkin", "tier": 2, "pos": Vector2.ZERO},
		}
		var res: Dictionary = arena.try_merge_chips(1, 2, chips)
		if not bool(res.get("ok", false)):
			_fail("T2 + T2 should merge: %s" % res)
		if not _pending(gs).is_empty():
			_fail("a T3 merge of a flower already at T3 must not turn NEW: %s" % _pending(gs))
	gs.call("push_bloom_inbox", "clover", 2)
	if _pending(gs).has("clover"):
		_fail("an inbox bloom of a known flower must not turn NEW")
	# I dalje se pali kad je tier stvarno nov.
	gs.call("record_star3_in_album", "tulip")
	if int(_pending(gs).get("tulip", 0)) != 3:
		_fail("the first ★3 of a flower should still turn NEW (tier 3): %s" % _pending(gs))
	gs.call("record_merge_tier_in_album", "clover", 2)
	if int(_pending(gs).get("clover", 0)) != 2:
		_fail("the first T2 of a flower should still turn NEW (tier 2): %s" % _pending(gs))
	gs.set("collection_journal_pending", {})

	# --- 3 · reset napretka ---
	var epoch := int((gs.get_script() as Script).get_script_constant_map().get("SAVE_RESET_EPOCH", 0))
	if epoch < 1:
		_fail("SAVE_RESET_EPOCH should be at least 1")
	gs.set("save_async_enabled", false)
	gs.set("wallet_coins", 4321)
	gs.call("save_player_save")
	var fresh: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not (fresh is Dictionary) or int((fresh as Dictionary).get("reset_epoch", 0)) != epoch:
		_fail("a new save should carry reset_epoch %d" % epoch)
	# Stari save (bez reset_epoch), laptop: ne dira se.
	var old: Dictionary = (fresh as Dictionary).duplicate(true)
	old.erase("reset_epoch")
	var old_text := JSON.stringify(old)
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(old_text)
	f.close()
	gs.set("save_reset_enabled", false)
	if not bool(gs.call("load_player_save")) or not FileAccess.file_exists(SAVE):
		_fail("with the reset off (laptop) an old save must load untouched")
	# Stari save, telefon: briše se, igra kreće od nule.
	gs.set("save_reset_enabled", true)
	if bool(gs.call("load_player_save")):
		_fail("an old save should be dropped on the phone (load returns false)")
	if FileAccess.file_exists(SAVE) or FileAccess.file_exists(SAVE + ".bak"):
		_fail("the old save file and its backup should be deleted")
	# Novi save poslije reseta: više se ne briše.
	gs.set("wallet_coins", 77)
	gs.call("save_player_save")
	gs.set("wallet_coins", 0)
	if not bool(gs.call("load_player_save")) or int(gs.get("wallet_coins")) != 77:
		_fail("a save written after the reset must load normally (coins %s)" % gs.get("wallet_coins"))
	gs.set("save_reset_enabled", false)

	# --- 2 · tačka na Play dugmetu, visok ekran ---
	gs.set("skip_debug_season_unlock", true)
	gs.call("reset_seasons_to_s1")
	gs.set("tutorial_complete", true)
	gs.set("last_daily_chest_day", Time.get_date_string_from_system())
	var d: LevelPathDomain = gs.get("level_path_domain")
	d.reset()
	d.set_level("country_bloom", 7)
	for page_h in [1920, 2400]:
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
		if not bool(stage.call("has_badge")):
			_fail("%d: the card should show the dot while chest 5 waits" % page_h)
		stage.call("open_season_field", "country_bloom", false)
		await _frames(8)
		var badge: NotifyDot = stage.call("badge_dot")
		var play: Control = stage.get("play_button")
		if not bool(stage.call("has_badge")):
			_fail("%d: the field should show the dot while chest 5 waits" % page_h)
		else:
			# button_rect() je u koordinatama stranice 1080 × 1633; na višoj stranici je Play niže
			# tačno za razliku visine.
			var pr: Rect2 = play.call("button_rect")
			var extra := float(page_h - 1920)
			var corner := stage.global_position + Vector2(pr.end.x, pr.position.y + extra)
			# Build 22 P7: tačka je NotifyDot (čvor pokrije cijelo dugme + rub) — mjeri centar tačke.
			var dot := badge.dot_center_global()
			if dot.distance_to(corner) > 40.0:
				_fail("%d: the dot (%s) should sit on the Play button corner (%s)" % [page_h, dot, corner])
		var out := OS.get_environment("MM_OUT")
		if not out.is_empty() and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			svp.get_texture().get_image().save_png(out.path_join("tel5_field_%d.png" % page_h))
		# Sanduk uzet → tačke nema.
		gs.call("claim_level_reward", "country_bloom", 5)
		stage.call("_apply_badges", false, "country_bloom", 0.0)
		if bool(stage.call("has_badge")):
			_fail("%d: no dot once the chest is claimed" % page_h)
		d.claimed.erase("country_bloom")
		svp.queue_free()
		await _frames(3)

	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("fix_tel5_smoke FAILED")
		quit(1)
		return
	print("fix_tel5_smoke OK")
	quit(0)
