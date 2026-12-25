class_name GuideHub
extends RefCounted

## FIX-TEL-6e (2026-12-08): lekcije vodiča po stranicama huba. Hub zove tick() četiri puta u
## sekundi; lekcija krene kad je njena stranica na ekranu, sve miruje (pager, prelazi polja i puta,
## sheetovi, popupi, prst) i lekcija još nije viđena. Tekstovi su kratki (naslov ≤ 4 riječi).
## Prije kraja tutorijala (prvi run, Level 1) radi samo uvod na Homeu.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
## Koliko stranica mora stajati prije lekcije (s).
const SETTLE_SEC := 0.6
## Build 21 (10h T8): najmanji razmak između dvije Home lekcije (od početka prethodne, s).
const HOME_EXTRA_GAP_SEC := 45.0

static var _page_since_ms: int = 0
static var _last_page: int = -1
static var _last_home_ms: int = -1000000


static func tick(hub: Node, page: int) -> void:
	if hub == null or not hub.is_inside_tree():
		return
	if Guide.is_running():
		_leave_if_off_page(hub, page)
		return
	if not Guide.enabled():
		return
	if page != _last_page:
		_last_page = page
		_page_since_ms = Time.get_ticks_msec()
		return
	if Time.get_ticks_msec() - _page_since_ms < int(SETTLE_SEC * 1000.0):
		return
	if UiActivity.busy() or hub.get_tree().paused or bool(hub.call("is_settings_open")):
		return
	if hub.has_method("is_notice_open") and bool(hub.call("is_notice_open")):
		return  # Build 21 (10f3): poruka o nečitljivom saveu je otvorena.
	if AdManager.is_consent_form_open():
		return  # Build 21 (10h T12): Googleov prozor za pristanak je preko igre.
	if hub.has_method("is_missing_highlight_active") and bool(hub.call("is_missing_highlight_active")):
		return  # FIX-TEL-9d: Camp upravo pokazuje šta fali za boost — lekcija čeka.
	var pager: Node = hub.get("swipe_pager")
	if pager != null and bool(pager.call("is_moving")):
		return
	var host: Node = pager.call("get_pages_host") if pager != null else null
	if host == null:
		return
	var p: Node = host.get_node_or_null("Page_%d" % page)
	if p == null:
		return
	match page:
		MetaHubPages.MAIN:
			_home(hub, p)
		MetaHubPages.CAMP:
			_camp(hub, p)
		MetaHubPages.ARENA:
			_arena(hub, p)
		MetaHubPages.COLLECTION:
			_single(p, "journal", "Journal", "Every flower you find is saved here. New ones get a NEW tag.")
		MetaHubPages.SHOP:
			_single(p, "shop", "Shop", "Spend coins on new themes, looks for Pip and boosters.")


## P11-B: lekcija stranice huba, a igrač je na drugoj stranici (tab, swipe, kartica koja vodi
## drugdje — dodir prolazi do cilja). Ranije je overlay ostajao preko druge stranice.
static func _leave_if_off_page(hub: Node, page: int) -> void:
	var o := Guide.active
	var pager: Node = hub.get("swipe_pager")
	var pages: Node = pager.call("get_pages_host") if pager != null else null
	if o == null or pages == null:
		return
	var n: Node = o.host()
	while n != null and n.get_parent() != pages:
		n = n.get_parent()
	if n != null and str(n.name) != "Page_%d" % page:
		o.leave()


static func _tutorial_done() -> bool:
	return bool(Guide._gs().get("tutorial_complete"))


static func _cb_rect(node: Variant, grow: float = 0.0) -> Callable:
	return func() -> Rect2:
		var c := node as CanvasItem
		var r := Guide.rect_of(c)
		return r.grow(grow) if r.size != Vector2.ZERO or grow > 0.0 and r.position != Vector2.ZERO else r


static func _tab_rect(hub: Node, index: int) -> Callable:
	return func() -> Rect2:
		var tabs: Array = hub.get("_tabs")
		return Guide.rect_of(tabs[index]) if index < tabs.size() else Rect2()


static func _single(host: Node, id: String, title: String, text: String) -> void:
	if not _tutorial_done():
		return
	Guide.start(host, id, [{"title": title, "text": text, "pause": false}])


# ── Home ─────────────────────────────────────────────────────────────────────

static func _home(hub: Node, menu: Node) -> void:
	var stage: Node = menu.get_node_or_null("%SeasonStage")
	if stage == null or bool(stage.call("is_busy")):
		return
	if menu.get("upgrades_overlay") != null and (menu.get("upgrades_overlay") as Control).visible:
		return
	if menu.get("basket_picker_overlay") != null and (menu.get("basket_picker_overlay") as Control).visible:
		return
	var ws: Node = menu.get("wardrobe_sheet")
	if ws != null and is_instance_valid(ws) and bool(ws.call("is_open")):
		_wardrobe(ws)
		return
	var gs := Guide._gs()
	var play: Control = stage.get_node_or_null("%PlayButton")
	# button_rect() je u koordinatama stranice 1080 × 1633; na višem ekranu je Play niže za
	# razliku visine (isto kao roza tačka, katalog #76).
	var play_rect := func() -> Rect2:
		if play == null:
			return Rect2()
		var br: Rect2 = play.call("button_rect")
		var st := stage as Control
		br.position.y += maxf(0.0, st.size.y - UiHomeV3.PAGE.y)
		var xf := st.get_global_transform_with_canvas()
		return Rect2(xf * br.position, br.size * xf.get_scale())
	if bool(stage.call("is_level_path_open")):
		var path: Node = stage.get("level_path")
		if path == null or (path.get_popup() != null and path.get_popup().is_open()):
			return
		Guide.start(menu, "home_path", [{
			"title": "Level path",
			"text": "Clear levels to climb. A chest waits every 5 levels.",
			"through": true,
			"target": func() -> Rect2:
				var ch: Control = path.call("chest_node", 5)
				var r := Guide.rect_of(ch)
				var v := menu.get_viewport().get_visible_rect()
				return r if v.encloses(r) else Rect2(),
		}])
		return
	if bool(gs.get("home_season_field_open")):
		if not _tutorial_done():
			return
		# Build 21 (10h T8): kratka lekcija polja (Pages, Play — tap na Play pokrene level), ostalo
		# po jedna kartica kad postane bitno (_home_extra). Stari „home_field" (7 kartica) = viđeno.
		if bool(gs.call("guide_should_show", "home_play")):
			if Guide.start(menu, "home_play", [
				{"title": "Pages", "text": "Swipe left or right, or tap a tab: Shop, Journal, Home, Camp and Arena.",
					"target": _cb_rect(hub.get("nav_panel")), "through": true},
				{"title": "Play", "text": "Play the next level on your path.", "target": play_rect, "gesture": "tap"},
			]) != null:
				_last_home_ms = Time.get_ticks_msec()
			return
		# Berba (FIX-TEL-7c): poslije lekcije polja, jednom, kad bar jedan cvijet čeka.
		if _home_pick(menu, stage):
			return
		_home_extra(menu)
		return
	Guide.start(menu, "home_seasons", [
		# Build 24 (§ 8.6 · A2): jedna rečenica svijeta — zašto Pip trči.
		{"title": "Welcome!", "text": "Help Pip bring color back to the meadow — run, collect seeds, grow crystal flowers."},
		{"title": "Your meadows", "text": "Each season has its own flowers. Swipe the card to see the others.",
			"target": _cb_rect(stage.get("season_card")), "gesture": "swipe"},
		{"title": "Play", "text": "Tap Play to open this meadow and start running.", "target": play_rect, "gesture": "tap"},
	])


## Prvi spreman cvijet sprijeda (zadnji u redu crtanja) — meta savjeta o berbi. True = lekcija krenula.
static func _home_pick(menu: Node, stage: Node) -> bool:
	if not Guide.should("home_pick"):
		return false
	var field: Node = stage.get_node_or_null("%SeasonField")
	if field == null or not bool(field.call("is_harvest_on")):
		return false
	var ready: Control = null
	for c in field.get_children():
		if c is SeasonFieldFlower and (c as SeasonFieldFlower).is_ready_to_pick():
			ready = c as Control
	if ready == null:
		return false
	if Time.get_ticks_msec() - _last_home_ms < int(HOME_EXTRA_GAP_SEC * 1000.0):
		return true  # Upravo je bila lekcija — berba čeka (ne lanac kartica).
	_last_home_ms = Time.get_ticks_msec()
	return Guide.start(menu, "home_pick", [{
		"title": "Pick blooms",
		"text": "Tap a bloom to pick it for coins, often a seed too. It blooms again after 2 cleared levels or 2 min in Endless.",
		"target": _cb_rect(ready, 12.0),
		"gesture": "tap",
	}]) != null


## Build 22 P12 (vlasnik: „neka se basket tutorijal prikaže tek onda kada ima neko sjeme da se
## selektuje"): picker polja nudi bar jednu vrstu (uhvaćena + otključana, sezona polja na Homeu).
## Bez toga lekcija čeka — picker bi pokazao samo praznu karticu.
static func _basket_has_choice(gs: Node) -> bool:
	if gs == null:
		return false
	var season := str(gs.get("home_season_field_id"))
	return not (gs.call("get_basket_candidates", season) as Array).is_empty()


## Build 21 (10h T8): umjesto 7 kartica zaredom (stari „home_field") — po jedna kartica kad stvar
## postane bitna, i najviše jedna u HOME_EXTRA_GAP_SEC (bez lanca lekcija). Tap na cilj ga i otvori.
static func _home_extra(menu: Node) -> void:
	if Time.get_ticks_msec() - _last_home_ms < int(HOME_EXTRA_GAP_SEC * 1000.0):
		return
	var gs := Guide._gs()
	var card: Array = []
	if Guide.should("home_gift") and bool(menu.call("is_gift_claimable")):
		card = ["home_gift", "Daily gift", "Open a free gift here every day.", menu.get("gift_chest"), "tap"]
	elif Guide.should("home_basket") and not bool(menu.get("_basket_locked")) and _shown(menu.get("field_basket")) \
			and _basket_has_choice(gs):
		card = ["home_basket", "Choose seeds", "Pick which seeds Pip collects in runs.", menu.get("field_basket"), "tap"]
	elif Guide.should("home_boosts") and _boost_ready(gs) and _shown(menu.get("upgrades_button")):
		card = ["home_boosts", "Boosts", "Use coins and flowers to make your runs stronger.", menu.get("upgrades_button"), "tap"]
	elif Guide.should("home_looks") and _looks_new(gs) and _shown(menu.get("wardrobe_button")):
		card = ["home_looks", "Looks", "Dress Pip up in the looks you unlock.", menu.get("wardrobe_button"), "tap"]
	elif Guide.should("home_endless") and bool(menu.call("is_endless_unlocked_here")) \
			and _shown(menu.get("endless_play_button")):
		card = ["home_endless", "Endless", "Run as long as you can. Your best time is saved.", menu.get("endless_play_button"), "tap"]
	if card.is_empty():
		return
	if Guide.start(menu, str(card[0]), [{"title": card[1], "text": card[2], "target": _cb_rect(card[3]),
			"gesture": card[4]}]) != null:
		_last_home_ms = Time.get_ticks_msec()


## Build 21 (10h T15): Mochi se bira u Ormaru (g1) — jedna kartica kad je otključan.
static func _wardrobe(ws: Node) -> void:
	if not _tutorial_done() or bool(ws.call("is_closing")):
		return
	if not bool(Guide._gs().call("is_companion_unlocked", CompanionConfig.ID_MOCHI)):
		return
	var pill: Variant = ws.call("runner_pill", CompanionConfig.ID_MOCHI)
	if not _shown(pill):
		return
	Guide.start(ws, "wardrobe_mochi", [{"title": "Mochi", "text": "Mochi can run for you now. Tap here to pick who runs.",
		"target": _cb_rect(pill, 8.0), "gesture": "tap"}])


static func _shown(node: Variant) -> bool:
	return node is CanvasItem and is_instance_valid(node) and (node as CanvasItem).is_visible_in_tree()


static func _boost_ready(gs: Node) -> bool:
	var sid := str(gs.call("upgrade_sheet_season_id"))
	for track in gs.call("upgrade_tracks"):
		if str(gs.call("upgrade_button_state", track, sid)) == UiCamp.UP_CAN:
			return true
	return false


static func _looks_new(gs: Node) -> bool:
	var c: Variant = gs.get("cosmetics")
	return c != null and bool((c as Object).call("has_new"))


# ── Camp ─────────────────────────────────────────────────────────────────────

static func _camp(hub: Node, camp: Node) -> void:
	if not _tutorial_done():
		return
	var flowers := str(camp.get("_active_tab")) == UiCamp.TAB_FLOWERS
	if flowers:
		_camp_sell(camp)
		return
	# Build 21 (10h T13): sjeme se čuva za Arenu; tačka na tabu Flowers = novi višak za prodaju.
	var flowers_tab: Node = camp.get("flowers_tab")
	var dot := flowers_tab != null and bool(flowers_tab.call("is_notify_on"))
	var steps: Array = [
		{"title": "Your seeds", "text": "Seeds from your runs land here. Keep them for the Arena.",
			"target": _cb_rect(camp.get("stash_scroll")), "through": true},
		{"title": "Trade", "text": "Tap a seed, then Trade it for coins. Hold to trade fast.",
			"target": _cb_rect(camp.get("exchange_bar")), "through": true},
		{"title": "Flowers tab",
			"text": "A red dot means new extra flowers to sell." if dot else "Crystal flowers you make are on the Flowers tab.",
			"target": _cb_rect(flowers_tab), "gesture": "tap"},
		{"title": "Next meadow", "text": "This card shows what unlocks the next season.",
			"target": _cb_rect(camp.get("season_link_card")), "through": true},
	]
	# Build 21 (10h T14): na Arenu se pokazuje samo kad su vrata otvorena (ranije i na zaključan tab).
	if bool(Guide._gs().call("arena_gate_open")):
		steps.append({"title": "Arena", "text": "Merge your seeds into flowers in the Arena.",
			"target": _tab_rect(hub, MetaHubPages.ARENA), "gesture": "tap"})
	Guide.start(camp, "camp_seeds", steps)


## Build 21 (10h T13): Flowers je podijeljen na Recommended / Not recommended to sell — nova
## lekcija (novi id, pa je vide i igrači koji su vidjeli staru „camp_flowers"). 1–3 kartice:
## samo dijelovi koji su na ekranu (rezerva, dugme Sell all).
static func _camp_sell(camp: Node) -> void:
	var extra_head: Node = camp.call("section_head", UiCamp.HEAD_EXTRA)
	var kept_head: Node = camp.call("section_head", UiCamp.HEAD_KEPT)
	if extra_head == null or not (extra_head as CanvasItem).is_visible_in_tree():
		return
	# Build 22: rezerva je gore, višak dolje — lekcija ide istim redom.
	var steps: Array = []
	if kept_head != null and (kept_head as CanvasItem).is_visible_in_tree():
		steps.append({"title": "Kept safe", "text": "Flowers on top are kept for Boosts and the next season.",
			"target": _cb_rect(kept_head)})
	# P11-B: dugme Sell all je u zaglavlju viška — jedan korak na dugme (tap proda; prodaja je
	# izbor igrača, pa „Got it" ostaje). Bez dugmeta: samo objašnjenje zaglavlja.
	var btn: Node = extra_head.call("sell_all_button")
	if btn != null and (btn as CanvasItem).is_visible_in_tree():
		steps.append({"title": "Sell extras", "text": "Extra flowers sit below. Tap Sell all to sell them for coins. Kept ones stay.",
			"target": _cb_rect(btn), "gesture": "tap", "next": true})
	else:
		steps.append({"title": "Sell these", "text": "Extra flowers sit below. Sell them for coins.",
			"target": _cb_rect(extra_head)})
	Guide.start(camp, "camp_sell", steps)


# ── Arena ────────────────────────────────────────────────────────────────────

## Najbliži par iste vrste i tiera (reflektor i ruka ne smiju preko pola polja).
static func _pair(arena: Node) -> Array:
	var chips: Array = arena.get("_chips")
	var best: Array = []
	var best_d := INF
	for i in chips.size():
		var a: Variant = chips[i]
		if not is_instance_valid(a) or bool(a.call("is_dragging")) or bool(a.call("is_being_eaten")):
			continue
		for j in range(i + 1, chips.size()):
			var b: Variant = chips[j]
			if not is_instance_valid(b) or bool(b.call("is_dragging")) or bool(b.call("is_being_eaten")):
				continue
			if str(a.get("type_id")) != str(b.get("type_id")) or int(a.get("tier")) != int(b.get("tier")):
				continue
			var d := (a.call("get_center") as Vector2).distance_to(b.call("get_center") as Vector2)
			if d < best_d:
				best_d = d
				best = [a, b]
	return best


static func _arena(hub: Node, arena: Node) -> void:
	if not _tutorial_done():
		return
	var gs := Guide._gs()
	var chips: Array = arena.get("_chips")
	var bag: Control = arena.get("_seed_bag")
	var tut: Object = gs.get("tutorial")
	var merged := tut != null and bool(tut.get("merged"))
	var pest: Node = arena.get("_pest")
	# Build 21 (10h T2): redoslijed pour → merge → tiers → Nibbs. Nibbs spava do prvog spoja
	# (merge_arena_controller._wake_pest); igrač koji je spojio prije lekcije „Merge" je ne treba.
	if merged and Guide.should("arena_merge"):
		Guide.mark("arena_merge")
	if chips.is_empty() and bag != null and int(bag.call("get_seed_count")) > 0 and bool(gs.call("arena_gate_open")):
		Guide.start(arena, "arena_pour", [{
			"title": "Pour",
			"text": "Tap the basket to pour your seeds onto the field.",
			"target": _cb_rect(bag), "gesture": "tap", "wait": "action",
			"action": func() -> bool: return not (arena.get("_chips") as Array).is_empty(),
		}])
		return
	if not merged and chips.size() >= 2 and not Guide.should("arena_pour") and Guide.should("arena_merge"):
		var pair := _pair(arena)
		if pair.is_empty():
			return
		var a: Control = pair[0]
		var b: Control = pair[1]
		var center := func(c: Control) -> Vector2:
			return Guide.rect_of(c).get_center() if is_instance_valid(c) else Vector2.INF
		Guide.start(arena, "arena_merge", [{
			"title": "Merge",
			"text": "Drag a seed onto another seed of the same kind.",
			"target": func() -> Rect2:
				if not is_instance_valid(a) or not is_instance_valid(b):
					return Rect2()
				return Guide.union([Guide.rect_of(a), Guide.rect_of(b)]),
			"gesture": "drag",
			"radius": func() -> float:
				return minf(Guide.rect_of(a).size.x, Guide.rect_of(a).size.y) * 0.5 if is_instance_valid(a) else 0.0,
			"drag_from": func() -> Vector2: return center.call(a),
			"drag_to": func() -> Vector2: return center.call(b),
			"wait": "action",
			"action": func() -> bool:
				var t: Object = Guide._gs().get("tutorial")
				return t != null and bool(t.get("merged")),
		}])
		return
	if merged and Guide.should("arena_tiers"):
		Guide.start(arena, "arena_tiers", [{
			"title": "Grow",
			"text": "Two seeds make a T2. Two T2 make a T3 crystal flower that blooms on your field.",
			"pause": true,
		}])
		return
	if pest != null and is_instance_valid(pest) and bool(pest.call("is_active")) and Guide.should("arena_muncher"):
		var rig: Variant = pest.get("_rig")
		Guide.start(arena, "arena_muncher", [{
			"title": "Nibbs!",
			"text": "He eats seeds on the field. Merge a T3 to freeze him.",
			"target": func() -> Rect2:
				var r := Guide.rect_of(rig as CanvasItem)
				return r.grow(110.0) if r.position != Vector2.ZERO else Rect2(),
			"round": true,
			"pause": true,
		}])
