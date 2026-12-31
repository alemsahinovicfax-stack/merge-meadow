extends SceneTree

## Review talas 2 (N-55, N-56, N-57): posjeta Journalu kroz pravi hub.
##   1. N-56: swipe huba koji se vrati na Journal (pravi dodir na zaglavlju, potez kraći od praga) i
##      zatvaranje Settingsa ne pokreću posjetu ponovo: knjiga ostaje na stranici na kojoj je igrač, a NEW
##      ostaje (spec § 3.4: gasi se tek pri odlasku). Claim ★3 na stranici s NEW ne gasi NEW;
##   2. N-55: prvo otvaranje detalja (slike heroja još nisu u kešu sesije): scena sezone, portret rijetkosti
##      i foto-uglovi stignu sami, bez ‹ › (provjera teksture, ne čvora);
##   3. N-57: „Not found yet" se zatvori kad igrač ode donjim menijem; prvi Back u Shopu vodi na Home, a
##      povratak u Journal ne zatekne otvoren sheet.
##   godot --headless --path game -s res://scripts/dev/journal_visit_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
## Putanje slika detalja (ART skripte detalja). Ne preload: skripta detalja zove autoload (SceneRouter),
## a -s skripta se kompajlira prije autoloada, pa bi se detalj pokvario za cijeli proces.
const SHEET := "res://scripts/ui/flower_detail_sheet.gd"
const G_FLOWER := "flower_detail_open"

var _backup := ""
var _gs: Node
var _hub: Node
var _journal: Node
var _album: Node
var _failed := false
var _fails := 0
var _art := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	_fails += 1
	push_error("journal_visit_smoke: %s" % msg)
	print("journal_visit_smoke FAIL: %s" % msg)


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("journal_visit_smoke OK")
	quit(0)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _drag_to(pos: Vector2, rel: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	ev.position = pos
	ev.relative = rel
	ev.velocity = rel * 60.0
	Input.parse_input_event(ev)


## Kanvas (globalne koordinate kontrole) → koordinate prozora za InputEvent.
func _screen(p: Vector2) -> Vector2:
	return root.get_final_transform() * p


func _page_index() -> int:
	return int(_hub.call("current_page_index"))


func _new_visible(type_id: String) -> bool:
	var row: Node = _journal.call("row_for", type_id)
	return row != null and bool(row.call("is_new_visible"))


func _sid() -> String:
	return str(_album.call("current_season_id"))


func _detail() -> Control:
	return _journal.call("flower_detail") as Control


func _await_settled() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000:
		if not bool(_album.call("is_turning")) and not bool(_journal.call("is_building")):
			break
		await process_frame
	await _frames(4)


## Kratak vodoravni potez na zaglavlju Journala (nije u block_hub_swipe): pager ga uzme kao swipe, ali je
## kraći od praga, pa se stranica vrati na Journal (SwipePager._end_drag pošalje page_changed za istu).
func _bounce_swipe() -> int:
	var pager: Node = _hub.get_node("RootVBox/SwipePager")
	var seen: Array[int] = []
	var on_changed := func(i: int) -> void: seen.append(i)
	pager.connect("page_changed", on_changed)
	var head := (_journal.call("header") as Control).get_global_rect()
	var from := head.get_center()
	_touch(_screen(from), true)
	await _frames(2)
	var prev := from
	for i in range(1, 9):
		var p := from + Vector2(-10.0 * i, 0.0)
		_drag_to(_screen(p), _screen(p) - _screen(prev))
		prev = p
		await process_frame
	# Prst stoji (brzina 0), pa pusti: ispod praga i bez zamaha → povratak na istu stranicu.
	await _wait(0.3)
	_drag_to(_screen(prev), Vector2.ZERO)
	await process_frame
	_drag_to(_screen(prev), Vector2.ZERO)
	await process_frame
	_touch(_screen(prev), false)
	await _wait(0.6)
	pager.disconnect("page_changed", on_changed)
	return seen.count(MetaHubPages.COLLECTION)


func _run() -> void:
	_gs = root.get_node("GameState")
	_art = str((load(SHEET) as GDScript).get_script_constant_map()["ART"])
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	# Sve sezone igrive (kartice drugih sezona otvaraju detalj; N-55 otvara cvijet druge sezone).
	var sd: Object = _gs.get("seasons_domain")
	var unlocked: Array[String] = sd.get("unlocked")
	var paid: Array[String] = sd.get("owned_paid")
	for def: SeasonDef in SeasonCatalog.all_defs():
		if def.is_free():
			if not unlocked.has(def.id):
				unlocked.append(def.id)
		elif not paid.has(def.id):
			paid.append(def.id)
	var active := str(_gs.get("active_season_id"))
	var book: Array = UiJournal.book_pages(_gs.call("get_collection_journal_entries"))
	var top: Array = []
	var other := ""
	var f2 := ""
	for p in book:
		if str(p.get("kind", "")) == UiJournal.KIND_EVENT:
			continue
		if str(p["sid"]) == active:
			top = p["entries"]
		elif other.is_empty() and (p["entries"] as Array).size() >= 2:
			other = str(p["sid"])
			f2 = str((p["entries"] as Array)[1]["type_id"])
	if top.size() < 4 or other.is_empty():
		_fail("setup: need the active season with 4+ flowers and a second season (active %d, other '%s')" % [top.size(), other])
		return _finish()
	# t1: NEW (T1) · t2: T2 · t3: ★3 čeka claim · locked: „???" · f2: cvijet druge sezone (N-55).
	var t1 := str(top[0]["type_id"])
	var t2 := str(top[1]["type_id"])
	var locked := str(top[2]["type_id"])
	var t3 := str(top[top.size() - 1]["type_id"])
	_gs.set("discovered_blooms", {t1: true, t2: true, t3: true, f2: true})
	_gs.set("collection_kept_tiers", {t3: 3, t2: 2, f2: 2})
	_gs.set("collection_journal_pending", {t1: 1})
	_gs.set("journal_t3_claimed", {})
	_gs.set("wallet_coins", 100)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return _finish()
	await _frames(16)
	_hub = get_nodes_in_group("meta_hub")[0]
	# Priprema huba (Journal iza pokrivača) do kraja, pa ulazak — kao igrač koji ide na Journal kasnije.
	var t0 := Time.get_ticks_msec()
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	while Time.get_ticks_msec() - t0 < 20000:
		var j: Node = host.get_node_or_null("Page_%d" % MetaHubPages.COLLECTION)
		if j != null and bool(j.call("prewarm_done")):
			break
		await process_frame
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _frames(8)
	_journal = host.get_node("Page_%d" % MetaHubPages.COLLECTION)
	_album = _journal.call("album")
	await _await_settled()
	if _sid() != active or not _new_visible(t1):
		_fail("setup: the Album should open the NEW page %s with NEW on %s (page %s, NEW %s)" % [active, t1, _sid(), str(_new_visible(t1))])
		return _finish()

	await _n56(active, other, t1, t3)
	await _n55(other, f2)
	await _n57(locked)
	_finish()


# --- N-56 ---

func _n56(active: String, other: String, t1: String, t3: String) -> void:
	var f0 := _fails
	# a · stranica s NEW: vraćeni swipe i Settings → NEW ostaje, knjiga ne skače
	var bounced := await _bounce_swipe()
	if bounced == 0 or _page_index() != MetaHubPages.COLLECTION:
		_fail("N-56 setup: the short header drag should snap back to the Journal (page_changed(Journal) x%d, page %d)" % [bounced, _page_index()])
	if not _new_visible(t1):
		_fail("N-56: a swipe that snaps back to the Journal must keep NEW on %s (spec § 3.4)" % t1)
	await _settings_round()
	if not _new_visible(t1):
		_fail("N-56: closing Settings must keep NEW on %s" % t1)
	# b · claim ★3 na stranici s NEW → NEW ostaje
	var card3: Node = _journal.call("row_for", t3)
	if card3 == null or not bool(card3.call("is_t3_claim_waiting")):
		_fail("N-56 setup: %s should wait for its ★3 claim" % t3)
	else:
		var want := int(_gs.get("wallet_coins")) + int(_gs.call("journal_t3_reward", t3))
		_album.emit_signal("claim_requested", t3, card3)
		await _wait(1.4)
		if int(_gs.get("wallet_coins")) != want:
			_fail("N-56 setup: the claim should pay (wallet %d, want %d)" % [int(_gs.get("wallet_coins")), want])
		if not _new_visible(t1):
			_fail("N-56: a ★3 claim must not hide NEW on %s for the rest of the visit" % t1)
	# c · druga stranica: vraćeni swipe i Settings → knjiga ostaje na njoj
	_album.call("open_page", other, "", false)
	await _await_settled()
	if _sid() != other:
		_fail("N-56 setup: the Album should show %s" % other)
		return
	bounced = await _bounce_swipe()
	await _await_settled()
	if _sid() != other:
		_fail("N-56: a swipe that snaps back must keep the book on %s (jumped to %s)" % [other, _sid()])
	await _settings_round()
	await _await_settled()
	if _sid() != other:
		_fail("N-56: closing Settings must keep the book on %s (jumped to %s)" % [other, _sid()])
	# d · odlazak gasi NEW (spec § 3.4), povratak ne pušta NEW ponovo — pravilo ostaje kao prije
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _wait(0.8)
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _await_settled()
	_album.call("open_page", active, "", false)
	await _await_settled()
	if _new_visible(t1):
		_fail("N-56: after leaving the Journal, NEW must be gone on the next visit")
	if _fails == f0:
		print("journal_visit_smoke: N-56 snap back x%d, page %s kept, NEW kept through swipe / Settings / claim" % [bounced, other])


func _settings_round() -> void:
	_hub.call("_on_settings_pressed")
	await _wait(0.8)
	var s: Node = _hub.get("_settings")
	if s == null or not bool(s.call("is_showing")):
		_fail("N-56 setup: Settings did not open")
		return
	var closed := [false]
	s.connect("closed", func() -> void: closed[0] = true, CONNECT_ONE_SHOT)
	s.call("close")
	var t0 := Time.get_ticks_msec()
	while not closed[0] and Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	if not closed[0]:
		_fail("N-56 setup: Settings did not close")
	await _frames(6)


# --- N-55 ---

## Slike heroja (scena, portreti, uglovi) se zaborave iz keša sesije: otvaranje je kao prvo u sesiji.
## Zahtjevi u toku prvo stignu (tex ih preuzme), da nijedan ne ostane nepreuzet.
func _forget_hero_art() -> void:
	var prefixes := [_art + "hero/", _art + "flower/"]
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		var waiting := false
		for path: String in UiJournal._tex_wait.keys():
			if _has_prefix(path, prefixes):
				UiJournal.tex(path)
				waiting = waiting or UiJournal.tex_pending(path)
		if not waiting:
			break
		await process_frame
	for path: String in UiJournal._tex_cache.keys():
		if _has_prefix(path, prefixes):
			UiJournal._tex_cache.erase(path)


func _has_prefix(path: String, prefixes: Array) -> bool:
	for p in prefixes:
		if path.begins_with(str(p)):
			return true
	return false


func _n55(other: String, f2: String) -> void:
	await _forget_hero_art()
	var scene_path := _art + "hero/%s.png" % other
	var fs: JournalFrameStyle = _journal.get("frame_style")
	var corner_path := _art + "flower/photo_corner_%s.png" % fs.art_key()
	if UiJournal._tex_cache.has(scene_path):
		_fail("N-55 setup: the %s hero scene is still cached" % other)
	_journal.call("open_flower_detail", f2, false)
	var t0 := Time.get_ticks_msec()
	var frames := 0
	await _frames(2)
	frames += 2
	var d := _detail()
	if d == null or not bool(d.call("is_open")) or str(d.call("type_id")) != f2:
		_fail("N-55 setup: the %s detail did not open" % f2)
		return
	var hero: Control = d.call("hero")
	var over: Node = hero.get("_over")
	var portrait := hero.get_node("Portrait") as TextureRect
	if str(hero.get("_scene_path")) != scene_path:
		_fail("N-55 setup: hero scene path %s, want %s" % [str(hero.get("_scene_path")), scene_path])
	var ok := false
	while Time.get_ticks_msec() - t0 < 4000:
		if _hero_ready(hero, over, portrait, scene_path, corner_path):
			ok = true
			break
		await process_frame
		frames += 1
	var waited := Time.get_ticks_msec() - t0
	if not ok:
		_fail("N-55: first open of %s: scene %s, portrait %s, corners %s after %d ms / %d frames (no ‹ ›)" % [
			f2, str(_scene_shown(hero, scene_path)), str(portrait.texture != null), str(_corner_shown(over, corner_path)), waited, frames])
	else:
		print("journal_visit_smoke: N-55 first open %s — scene, portrait and corners after %d frames (%d ms)" % [f2, frames, waited])
	_journal.call("close_flower_detail", false)
	await _frames(4)


func _hero_ready(hero: Control, over: Node, portrait: TextureRect, scene_path: String, corner_path: String) -> bool:
	return _scene_shown(hero, scene_path) and portrait.texture != null and _corner_shown(over, corner_path)


## Scena koju hero stvarno crta (drawn_scene, poslije popravke); stari kod: slika mora biti preuzeta u keš
## sesije (dok nije, _draw crta samo nebo).
func _scene_shown(hero: Control, scene_path: String) -> bool:
	if "drawn_scene" in hero:
		return hero.get("drawn_scene") != null
	return UiJournal._tex_cache.get(scene_path) != null


func _corner_shown(over: Node, corner_path: String) -> bool:
	if "drawn_corner" in over:
		return over.get("drawn_corner") != null
	return UiJournal._tex_cache.get(corner_path) != null


# --- N-57 ---

func _n57(locked: String) -> void:
	var f0 := _fails
	var active := str(_gs.get("active_season_id"))
	_album.call("open_page", active, "", false)
	await _await_settled()
	_journal.call("_show_mystery", locked)
	await _wait(0.6)
	var d := _detail()
	if d == null or not bool(d.call("is_mystery_open")):
		_fail("N-57 setup: „Not found yet\" did not open for %s" % locked)
		return
	# Donji meni: Shop (tab radi i dok je sheet otvoren, #13).
	_hub.call("_on_tab_pressed", MetaHubPages.SHOP)
	await _wait(0.8)
	if _page_index() != MetaHubPages.SHOP:
		_fail("N-57 setup: the Shop tab should open the Shop (page %d)" % _page_index())
		return
	if bool(d.call("is_mystery_open")) or d.visible:
		_fail("N-57: „Not found yet\" must close when the player leaves the Journal (open %s, overlay visible %s)" % [str(d.call("is_mystery_open")), str(d.visible)])
	if not get_nodes_in_group(G_FLOWER).is_empty():
		_fail("N-57: the detail overlay stays in %s after leaving the Journal" % G_FLOWER)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.8)
	if _page_index() != MetaHubPages.MAIN:
		_fail("N-57: the first Back in the Shop should go Home (page %d)" % _page_index())
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _await_settled()
	if bool(d.call("is_mystery_open")):
		_fail("N-57: coming back to the Journal must not find „Not found yet\" still open")
	if _fails == f0:
		print("journal_visit_smoke: N-57 „Not found yet\" closed on leave, Back in Shop → Home")
