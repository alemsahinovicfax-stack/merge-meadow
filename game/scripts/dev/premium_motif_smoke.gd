extends SceneTree

## Build 24 · § 12.6 (I5): motiv plaćene teme na 4 mjesta — gornji desni ugao Home kartice sezone,
## iza imena na Camp kartici (ona reže sve van okvira, ugao drži cijena), Journal zaglavlje sezone i
## naslov ekrana plijena poslije runa u toj temi.
## Svaka tema s motivom ga ima na svakom mjestu; besplatne sezone nigdje. Motiv ne pokriva ime
## sezone, cijenu ni tekst naslova i ostaje na ekranu.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PAID := ["moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"]

var _backup: String = ""
var _failed: bool = false
var _gs: Node
var _hub: Node
var _motif: Script


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("premium_motif_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node("Page_%d" % index)


func _with_motif() -> Array[String]:
	var out: Array[String] = []
	for sid in PAID:
		if bool(_motif.call("has_motif", sid)):
			out.append(sid)
	return out


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	# Skripta motiva zove GameState — učitava se tek ovdje, kad autoloadi postoje (katalog #108).
	_motif = load("res://scripts/visual/ui_theme_motif.gd")
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	_gs.call("reset_seasons_to_s1")
	var unlocked: Array = _gs.get("unlocked_seasons")
	for def in SeasonCatalog.free_defs_sorted():
		if not unlocked.has(def.id):
			unlocked.append(def.id)
	_gs.set("unlocked_seasons", unlocked)
	for sid in PAID:
		_gs.call("grant_paid_season", sid)
	var motif_ids := _with_motif()
	if motif_ids.size() < 3:
		_fail("Moonlit Warren, Coral Tide and Starfall Glade need a motif (got %s)" % str(motif_ids))
	if bool(_gs.call("is_test_locked_season", "ember_fen")) and motif_ids.has("ember_fen"):
		_fail("Ember Fen gets its ember only when it is released")
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_quit()
		return
	await _frames(20)
	_hub = get_nodes_in_group("meta_hub")[0]
	await _check_home(motif_ids)
	await _check_journal(motif_ids)
	await _check_camp(motif_ids)
	await _check_loot(motif_ids)
	if not _failed:
		print("premium_motif_smoke OK (%d themes × 4 places, free seasons clean)" % motif_ids.size())
	_quit()


func _quit() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(1 if _failed else 0)


# --- Home kartica ---

func _check_home(motif_ids: Array[String]) -> void:
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(6)
	var home: Node = _page(MetaHubPages.MAIN)
	var stage: Control = home.get_node("%SeasonStage")
	var view := root.get_visible_rect()
	for sid in motif_ids:
		_gs.call("set_paid_strip_focus", sid)
		_gs.call("set_home_band", "paid")
		home.call("refresh_for_meta_hub")
		await _frames(6)
		if str(stage.call("viewed_id")) != sid:
			_fail("home: could not view %s (got %s)" % [sid, stage.call("viewed_id")])
			continue
		var content: Control = stage.call("get_card_content")
		var local: Rect2 = content.call("motif_rect")
		if local.size.x <= 0.0:
			_fail("home: %s card should carry its motif" % sid)
			continue
		var card := Rect2(Vector2.ZERO, content.size)
		if local.get_center().x < card.size.x * 0.75 or local.get_center().y > card.size.x * 0.25:
			_fail("home: %s motif should sit in the top-right corner (%s in %s)" % [sid, local, card])
		if not card.encloses(local):
			_fail("home: %s motif leaves the card" % sid)
		var g := content.get_global_transform_with_canvas() * local
		if not view.encloses(g):
			_fail("home: %s motif off screen (%s)" % [sid, g])
		# Ime sezone (putujuće, 80 px, centrirano na kartici) ne smije dodirnuti motiv.
		var def := SeasonCatalog.get_def(sid)
		var name_w := UiHomeV3.text_w(900, UiHomeV3.NAME_CARD_SIZE, def.display_name, UiHomeV3.NAME_CARD_LS)
		var name_right := card.size.x * 0.5 + name_w * 0.5
		if name_right + 8.0 > local.position.x:
			_fail("home: '%s' (right edge %.0f) runs into the motif (left %.0f)" % [def.display_name, name_right, local.position.x])
		print("  home %s: motif %s, name right %.0f" % [sid, local, name_right])
	_gs.call("set_free_strip_focus", "country_bloom")
	_gs.call("set_home_band", "free")
	home.call("refresh_for_meta_hub")
	await _frames(6)
	var free_content: Control = stage.call("get_card_content")
	if (free_content.call("motif_rect") as Rect2).size.x > 0.0:
		_fail("home: a free season card has no motif")


# --- Journal ---

func _check_journal(motif_ids: Array[String]) -> void:
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _frames(8)
	var journal: Node = _page(MetaHubPages.COLLECTION)
	var total := int(journal.call("total_season_count"))
	var guard := 0
	while (journal.get("_groups") as Array).size() < total and guard < 10:
		journal.call("_add_season", (journal.get("_groups") as Array).size())
		guard += 1
		await _frames(2)
	await _frames(4)
	var seen := {}
	for g in journal.get("_groups"):
		var sid := str(g["sid"])
		var group: Control = g["group"]
		var header := group.find_child("SeasonHeader", true, false) as Control
		var badge := header.find_child("ThemeMotif", false, false) as Control if header != null else null
		var want := motif_ids.has(sid)
		var has := badge != null and badge.visible
		if has != want:
			_fail("journal: %s header motif %s, want %s" % [sid, has, want])
			continue
		if not has:
			continue
		seen[sid] = true
		if str(badge.get("season_id")) != sid:
			_fail("journal: %s header shows the motif of %s" % [sid, badge.get("season_id")])
		var name := header.get_child(0) as Label
		if name == null or badge.get_index() != 1:
			_fail("journal: %s motif should follow the season name" % sid)
		if badge.size.y > header.size.y + 0.5:
			_fail("journal: %s motif taller than the header" % sid)
	for sid in motif_ids:
		if not seen.has(sid):
			_fail("journal: %s season header missing" % sid)


# --- Camp kartica (nudi prvu plaćenu temu koju igrač nema) ---

func _check_camp(motif_ids: Array[String]) -> void:
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(8)
	var camp: Node = _page(MetaHubPages.CAMP)
	var card: Control = camp.get_node("%SeasonLinkCard")
	var view := root.get_visible_rect()
	var shown := 0
	for target in motif_ids:
		_gs.call("clear_owned_paid_seasons")
		for other in PAID:
			if other == target:
				break
			_gs.call("grant_paid_season", other)
		camp.call("refresh_for_meta_hub")
		await _frames(4)
		if not card.visible or str(card.call("get_season_id")) != target:
			_fail("camp: card should offer %s (got %s)" % [target, card.call("get_season_id")])
			continue
		shown += 1
		var local: Rect2 = card.call("motif_rect")
		if local.size.x <= 0.0:
			_fail("camp: %s card should carry its motif" % target)
			continue
		if not Rect2(Vector2.ZERO, card.size).encloses(local):
			_fail("camp: %s motif leaves the card (the card clips it) — %s in %s" % [target, local, card.size])
		# Odmah iza imena, na sredini njegove visine.
		var title := card.get("title_label") as Label
		var tg := title.get_global_rect()
		var g := card.get_global_transform_with_canvas() * local
		var font := title.get_theme_font("font")
		var text_right := tg.position.x + font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
		if g.position.x < text_right + 4.0 or g.position.x > text_right + 40.0:
			_fail("camp: %s motif should follow the name (text ends %.0f, motif at %.0f)" % [target, text_right, g.position.x])
		if absf(g.get_center().y - tg.get_center().y) > 2.0:
			_fail("camp: %s motif should sit on the name's middle" % target)
		if not view.encloses(g):
			_fail("camp: %s motif off screen (%s)" % [target, g])
		# Cijena (pilula, poluprečnik = pola visine) ne smije dodirnuti krug motiva.
		var price := card.get("unlock_button") as Control
		if price != null and price.is_visible_in_tree():
			var pr := price.get_global_rect()
			var gap := _circle_pill_gap(g.get_center(), g.size.x * 0.5, pr)
			if gap < 2.0:
				_fail("camp: %s motif touches the price (gap %.1f px)" % [target, gap])
			print("  camp %s: motif %s, price %s, gap %.1f" % [target, g, pr, gap])
	if shown == 0:
		_fail("camp: no paid theme was offered")
	# Besplatna ponuda (zaključana besplatna sezona) — bez motiva.
	_gs.call("reset_seasons_to_s1")
	camp.call("refresh_for_meta_hub")
	await _frames(4)
	if card.visible and (card.call("motif_rect") as Rect2).size.x > 0.0:
		_fail("camp: a free season card has no motif (showing %s)" % card.call("get_season_id"))
	var unlocked: Array = _gs.get("unlocked_seasons")
	for def in SeasonCatalog.free_defs_sorted():
		if not unlocked.has(def.id):
			unlocked.append(def.id)
	_gs.set("unlocked_seasons", unlocked)
	for sid in PAID:
		_gs.call("grant_paid_season", sid)


## Razmak između kruga i pilule (pravougaonik s poluprečnikom pola visine); < 0 = preklapaju se.
func _circle_pill_gap(c: Vector2, r: float, pill: Rect2) -> float:
	var rr := pill.size.y * 0.5
	var inner := pill.grow_individual(-rr, -rr, -rr, -rr)
	var q := Vector2(clampf(c.x, inner.position.x, inner.end.x), clampf(c.y, inner.position.y, inner.end.y))
	return c.distance_to(q) - rr - r


# --- Ekran plijena ---

func _check_loot(motif_ids: Array[String]) -> void:
	var runs: Array[String] = motif_ids.duplicate()
	runs.append("country_bloom")
	runs.append("lantern_meadow")
	for sid in runs:
		_gs.call("set_active_season", sid)
		if str(_gs.get("active_season_id")) != sid:
			_fail("loot: could not play %s" % sid)
			continue
		var seeds: Array = SeedCatalog.types_for_season(sid)
		_gs.call("finish_run", {str(seeds[0]): 2}, 2, true, 10.0)
		if change_scene_to_file("res://scenes/ui/loot_screen.tscn") != OK:
			_fail("loot screen load failed")
			return
		await _frames(14)
		var screen: Node = current_scene
		var modal: Control = screen.get("modal")
		var tail: Control = modal.get("plate_tail") if modal != null else null
		var want := motif_ids.has(sid)
		var has := tail != null and is_instance_valid(tail) and tail.visible
		if has != want:
			_fail("loot: after a %s run the title motif is %s, want %s" % [sid, has, want])
			continue
		if not has:
			continue
		if str(tail.get("season_id")) != sid:
			_fail("loot: %s title shows the motif of %s" % [sid, tail.get("season_id")])
		var plate: Control = modal.get("plate")
		var pr := Rect2(Vector2.ZERO, plate.size)
		var tr := Rect2(tail.position, tail.size)
		if not pr.encloses(tr):
			_fail("loot: %s motif leaves the title plate (%s in %s)" % [sid, tr, pr])
		var title_w := UiPopups.text_w(900, UiPopups.PLATE_TITLE, str(screen.call("get_title")))
		var text_right := UiPopups.PLATE_PAD_X + float(modal.call("_icon_w")) + title_w
		if text_right > tr.position.x - 8.0:
			_fail("loot: %s title text (right %.0f) runs into the motif (left %.0f)" % [sid, text_right, tr.position.x])
		var view := root.get_visible_rect()
		if not view.encloses(tail.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, tail.size)):
			_fail("loot: %s motif off screen" % sid)
		print("  loot %s: '%s' + motif %s in plate %s" % [sid, screen.call("get_title"), tr, pr])
