extends SceneTree

## Build 24 (§ 8.6 · H5 + H7 + A2) + U4 (redizajn Journala): detalj cvijeta na stranici Albuma, traka
## sezone, uvod vodiča. Pravi dodir kao na telefonu: Input.parse_input_event (InputEventScreenTouch /
## ScreenDrag + emulirani miš), kroz pravi hub.
##   1. tap na karticu otkrivenog cvijeta → detalj: ime, rijetkost, sezona, rečenica iz flower_notes,
##      „Grown: N" (★3 ikad uzgojeno), „Found in <sezona> runs"; velika slika = najviši tier, ostali
##      tierovi silueta;
##   2. Back (ui_cancel) i Android back (NOTIFICATION_WM_GO_BACK_REQUEST) zatvaraju sheet, ne Journal;
##   3. tap na pilulu ★3 nagrade → claim (coini), NE detalj; drugi tap na isto mjesto (više ne čeka)
##      → detalj tog cvijeta (T3, bez silueta); Close (pravi dodir) zatvara;
##   4. povlačenje prstom preko kartice skrola stranicu i NE otvara detalj; dok je sheet otvoren, potez
##      preko njega ne skrola stranicu ispod;
##   5. tap na scrim zatvara; povlačenje sheeta dolje > 160 px zatvara, kraće ga vrati;
##   6. zaključana kartica („???") nema detalj — otvori mali sheet „Not found yet" (spec § 6.6), „Got it"
##      ga zatvori (pravi dodir);
##   7. N-17: traka sezone je iznad bedževa „This week" / NEW (apsolutni z svakog dijela kartice s
##      bedžom ≤ z trake, traka se crta poslije skrola); scena nosi tagline; skrol zalijepi traku;
##      tap na zalijepljenu traku ne otvori karticu ispod nje (b24 #2) i vrati stranicu na vrh;
##      potez s trake skrola; traka prati papir albuma (b24 #7);
##   8. Home polje: tagline aktivne sezone ispod imena; vodič: uvod „Help Pip bring color back…".
##   9. U4-b: ‹ › u heroju vode na susjedni otkriven cvijet sezone (neotkriven: toast „Not found yet", cvijet
##      ostaje), tier T1 / T2 / T3 mijenja veliki cvijet, „Collect N coins" u detalju plaća jednom
##      (seed_pick + gift), dno postane „Crystal reward collected"; dok sheet pokriva stranicu, Journal
##      ispod je skriven (pravilo 5) i vrati se pri zatvaranju;
##  10. U4-b Reduce motion: detalj i „Not found yet" se pojave i zatvore na mjestu, čestice heroja stoje.
##  11. U4-c: Album za trenutnu stranicu zatraži T1–T2 otkrivenih cvjetova u pozadini (čeka dok prst radi,
##      zaključan ne, malo RAM-a ne); detalj ne čeka sliku tiera — T3 dok stiže, zamjena u frejmu kad stigne,
##      nikad prazan, bez animacije (i pod Reduce motion).
##   godot --headless --path game -s res://scripts/dev/journal_detail_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const FlowerNotes := preload("res://scripts/seasons/flower_notes.gd")

var _backup := ""
var _gs: Node
var _hub: Node
var _journal: Node
var _page: Control
var _bar_h := 0.0
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("journal_detail_smoke: %s" % msg)
	print("journal_detail_smoke FAIL: %s" % msg)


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


func _drag(from: Vector2, to: Vector2, steps: int = 10) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = p
		ev.relative = p - prev
		ev.velocity = (p - prev) * 60.0
		Input.parse_input_event(ev)
		prev = p
		await process_frame


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await _frames(2)
	_touch(pos, false)
	await _frames(4)


## Kanvas (globalne koordinate kontrole) → koordinate prozora za InputEvent.
func _screen(p: Vector2) -> Vector2:
	return root.get_final_transform() * p


func _card(type_id: String) -> Control:
	return _journal.call("row_for", type_id) as Control


func _await_card(type_id: String) -> Control:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000:
		var r := _card(type_id)
		if r != null:
			return r
		await process_frame
	return null


## Tačka za tap na karticu: sredina ploče s cvijetom (pilula nagrade je pri dnu).
func _card_point(card: Control) -> Vector2:
	var r := card.get_global_rect()
	return _screen(Vector2(r.get_center().x, r.position.y + r.size.y * 0.35))


func _scroll() -> ScrollContainer:
	return _page.call("scroll") as ScrollContainer


func _bar() -> Control:
	return _page.call("bar") as Control


## Review N-22 na novom Journalu: pilula ★3 (t3 ponovo čeka nagradu) ispod zalijepljene trake, pravi tap
## na traku — novčanik isti, pilula i dalje čeka, detalj zatvoren. Stanje se vrati na kraju.
## Pod zalijepljenu traku prolazi prvi red kartica (drugi red na kratkoj stranici nikad ne dođe do vrha):
## kartica prvog reda privremeno ima ★3 s nagradom; stanje se vrati na kraju.
func _bar_over_pill(uj: GDScript, sid: String, bar: Control, scroll: ScrollContainer) -> void:
	var before: Dictionary = (_gs.get("journal_t3_claimed") as Dictionary).duplicate()
	var kept_before: Dictionary = (_gs.get("collection_kept_tiers") as Dictionary).duplicate()
	var found_before: Dictionary = (_gs.get("discovered_blooms") as Dictionary).duplicate()
	var t3 := ""
	for c in _page.call("cards"):
		if (c as Control).visible:
			t3 = str(c.call("get_type_id"))
			break
	var kept := kept_before.duplicate()
	kept[t3] = 3
	var found := found_before.duplicate()
	found[t3] = true
	_gs.set("collection_kept_tiers", kept)
	_gs.set("discovered_blooms", found)
	_gs.set("journal_t3_claimed", {})
	_page.call("refresh", _book_page(uj, sid))
	await _frames(2)
	var card3 := _card(t3)
	var zone: Control = card3.call("get_claim_zone") if card3 != null else null
	if card3 == null or not bool(card3.call("is_t3_claim_waiting")) or zone == null or not zone.is_visible_in_tree():
		_fail("setup: the first-row card %s should wait for a claim" % t3)
	else:
		scroll.scroll_vertical = int(float(_page.call("scene_height")) + 40.0)
		await _frames(3)
		var br := bar.get_global_rect()
		var zr := zone.get_global_rect()
		scroll.scroll_vertical += int(zr.get_center().y - br.get_center().y)
		await _frames(3)
		br = bar.get_global_rect()
		zr = zone.get_global_rect()
		var pc := Vector2(zr.get_center().x, br.get_center().y)
		if not bool(_page.call("is_bar_stuck")) or not zr.has_point(pc) or not br.has_point(pc):
			_fail("setup: the %s pill should lie under the stuck bar (bar %s, pill %s)" % [t3, str(br), str(zr)])
		else:
			var coins := int(_gs.get("wallet_coins"))
			await _tap(_screen(pc))
			await _frames(4)
			if int(_gs.get("wallet_coins")) != coins or not bool(card3.call("is_t3_claim_waiting")):
				_fail("a tap on the stuck bar must not claim the ★3 under it (wallet %d -> %d)" % [coins, int(_gs.get("wallet_coins"))])
			if _is_open():
				_fail("a tap on the stuck bar must not open the ★3 card under it")
				_journal.call("close_flower_detail", false)
				await _await_closed()
	_gs.set("journal_t3_claimed", before)
	_gs.set("collection_kept_tiers", kept_before)
	_gs.set("discovered_blooms", found_before)
	_page.call("refresh", _book_page(uj, sid))
	scroll.scroll_vertical = 0
	await _frames(3)


func _book_page(uj: GDScript, sid: String) -> Dictionary:
	for p in uj.call("book_pages", _gs.call("get_collection_journal_entries")):
		if str((p as Dictionary)["sid"]) == sid:
			return p
	return {}


## U4-b (spec § 6): strelice heroja, tier, „Collect N coins" u detalju, stranica skrivena dok sheet pokriva.
func _u4b_detail(t1: String, t2: String, t3: String, locked: String) -> void:
	_journal.call("open_flower_detail", t2, false)
	await _await_settled()
	var d := _detail()
	if not _is_open() or str(d.call("type_id")) != t2:
		_fail("9: the %s detail should open from the shell" % t2)
		return
	await _frames(4)
	if not bool(_journal.call("is_page_covered")) or not bool(d.call("is_covering")):
		_fail("9: while the sheet covers the page, the Journal under it should be hidden (rule 5)")
	# ‹ na t1 (otkriven): pravi dodir na strelicu heroja
	var hero: Node = d.call("hero")
	var prev: Control = hero.get("_prev")
	await _tap(_screen(prev.get_global_rect().get_center()))
	var ts := Time.get_ticks_msec()
	while (bool(d.call("is_stepping")) or str(d.call("type_id")) == t2) and Time.get_ticks_msec() - ts < 2000:
		await process_frame
	if str(d.call("type_id")) != t1:
		_fail("9: ‹ should step to the previous found flower %s (got %s)" % [t1, str(d.call("type_id"))])
	# › s t2 na zaključan: toast, cvijet ostaje
	d.call("step", 1)
	await _frames(2)
	ts = Time.get_ticks_msec()
	while bool(d.call("is_stepping")) and Time.get_ticks_msec() - ts < 2000:
		await process_frame
	var toasts: Array = []
	d.connect("toast_requested", func(text: String) -> void: toasts.append(text))
	d.call("step", 1)
	await _frames(2)
	if str(d.call("type_id")) != t2 or toasts != ["Not found yet"]:
		_fail("9: › onto the locked %s should toast 'Not found yet' and stay on %s (got %s, %s)" % [locked, t2, str(d.call("type_id")), str(toasts)])
	# Tier: T1 pa T3 (silueta) — veliki cvijet prati izbor
	var tiers: Array = (d.call("body") as Node).get("_tiers")
	await _tap(_screen((tiers[0] as Control).get_global_rect().get_center()))
	if int(d.call("shown_tier")) != 1:
		_fail("9: a tap on T1 should show the T1 flower (got %d)" % int(d.call("shown_tier")))
	d.call("pick_tier", 2)
	_journal.call("close_flower_detail", false)
	await _frames(4)
	if bool(_journal.call("is_page_covered")):
		_fail("9: closing the detail should show the Journal again")
	# Claim iz detalja: t3 ponovo čeka nagradu
	var claimed: Dictionary = _gs.get("journal_t3_claimed")
	claimed.erase(t3)
	_journal.call("refresh_for_meta_hub")
	await _frames(4)
	var wallet := int(_gs.get("wallet_coins"))
	var reward := int(_gs.call("journal_t3_reward", t3))
	_journal.call("open_flower_detail", t3, false)
	await _await_settled()
	d = _detail()
	if str((d.call("texts") as Dictionary)["cta"]) != "Collect %d coins" % reward:
		_fail("9: the ★3 detail should offer 'Collect %d coins' (got '%s')" % [reward, str((d.call("texts") as Dictionary)["cta"])])
	var heard: Array[String] = []
	root.get_node("AudioManager").connect("played", func(id: String) -> void: heard.append(id))
	var cta: Control = (d.call("cta_node") as Node).call("button")
	await _tap(_screen(cta.get_global_rect().get_center()))
	if int(_gs.get("wallet_coins")) != wallet + reward:
		_fail("9: 'Collect' in the detail should pay %d once (wallet %d -> %d)" % [reward, wallet, int(_gs.get("wallet_coins"))])
	if not heard.has("gift") or not heard.has("seed_pick"):
		_fail("9: the detail claim is heard like the card claim (heard %s)" % str(heard))
	await _frames(2)
	if cta.is_visible_in_tree() or str((d.call("texts") as Dictionary)["cta"]) != "✓ Crystal reward collected":
		_fail("9: after the claim the button should give way to '✓ Crystal reward collected' (got '%s')" % str((d.call("texts") as Dictionary)["cta"]))
	await _tap(_screen(cta.get_global_rect().get_center()))
	if int(_gs.get("wallet_coins")) != wallet + reward:
		_fail("9: a second tap must not pay again")
	_journal.call("close_flower_detail", false)
	await _frames(4)
	if bool(_journal.call("is_page_covered")):
		_fail("9: after the detail closes, the Journal page should be drawn again (rule 5)")


## 10 · U4-b Reduce motion: detalj i „Not found yet" se pojave na mjestu (bez klizanja), čestice heroja
## stoje, zatvaranje je odmah.
func _rm_detail(t2: String, locked: String) -> void:
	_gs.set("reduce_motion", true)
	_journal.call("open_flower_detail", t2, true)
	await _frames(1)
	var d := _detail()
	var sh: Control = d.call("sheet_node")
	if not _is_open() or absf(sh.position.y - float(d.call("open_y"))) > 0.5:
		_fail("10: with Reduce motion the detail should open in place (sheet y %.0f, open y %.0f)" % [sh.position.y, float(d.call("open_y"))])
	var amb: Node = (d.call("hero") as Node).get("_ambient")
	if amb != null and not bool(amb.call("is_still")):
		_fail("10: with Reduce motion the hero particles should stand still")
	_journal.call("close_flower_detail", true)
	await _frames(1)
	if _is_open() or d.visible:
		_fail("10: with Reduce motion the detail should close at once")
	_journal.call("_show_mystery", locked)
	await _frames(1)
	if bool(d.call("is_mystery_open")):
		var card: Control = (d.call("mystery") as Node).call("card")
		var want := (d.call("mystery") as Control).size.y - card.size.y
		if absf(card.position.y - want) > 0.5:
			_fail("10: with Reduce motion 'Not found yet' should appear in place (y %.0f, want %.0f)" % [card.position.y, want])
		d.call("close_mystery", true)
		await _frames(1)
		if bool(d.call("is_mystery_open")) or d.visible:
			_fail("10: with Reduce motion 'Not found yet' should close at once")
	else:
		_fail("10: the locked card should open 'Not found yet' (Reduce motion)")
	_gs.set("reduce_motion", false)


## Slika ponovo „neučitana": ako se još učitava, preuzme se (bez sudara s novim zahtjevom), pa se briše.
func _forget_art(type_id: String, tier: int) -> void:
	var key := "%s_t%d" % [type_id, tier]
	if FlowerAssets._pending.has(key):
		FlowerAssets.get_texture(type_id, tier)
	FlowerAssets._cache.erase(key)


func _art_known(type_id: String, tier: int) -> bool:
	var key := "%s_t%d" % [type_id, tier]
	return FlowerAssets._cache.has(key) or FlowerAssets._pending.has(key)


## 11 · U4-c: slike tierova unaprijed (Album) i bez čekanja (detalj).
func _u4c_art(t1: String, t2: String, t3: String, locked: String) -> void:
	var album: Node = _journal.call("album")
	var want: Array = [[t3, 1], [t3, 2], [t2, 1]]
	var never: Array = [[locked, 1], [locked, 2]]
	for a: Array in want + never:
		_forget_art(str(a[0]), int(a[1]))
	album.set("_art_sid", "")
	UiActivity.poke(true)
	album.call("set_active", true)
	var queued := int(album.call("art_queue_size"))
	if queued != 6:
		_fail("11: the Album should queue T1 and T2 of the 3 found flowers on the page (queued %d)" % queued)
	await _frames(10)
	if int(album.call("art_queue_size")) != queued:
		_fail("11: while a finger is down the Album must not request art (queue %d -> %d)" % [queued, int(album.call("art_queue_size"))])
	for a: Array in want:
		if _art_known(str(a[0]), int(a[1])):
			_fail("11: %s T%d was requested while a finger was down" % [str(a[0]), int(a[1])])
	UiActivity.poke(false)
	var t0 := Time.get_ticks_msec()
	while int(album.call("art_queue_size")) > 0 and Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	if int(album.call("art_queue_size")) > 0:
		_fail("11: the Album should request the page art once the screen is quiet (left %d)" % int(album.call("art_queue_size")))
	for a: Array in want:
		if not _art_known(str(a[0]), int(a[1])):
			_fail("11: the Album should have requested %s T%d for the detail" % [str(a[0]), int(a[1])])
	for a: Array in never:
		if _art_known(str(a[0]), int(a[1])):
			_fail("11: the locked %s T%d must not be requested" % [str(a[0]), int(a[1])])
	LowRamMode.force(1)
	album.set("_art_sid", "")
	album.call("set_active", true)
	if int(album.call("art_queue_size")) != 0:
		_fail("11: on a low-RAM phone the Album should not request page art (queued %d)" % int(album.call("art_queue_size")))
	LowRamMode.force(-1)
	# Detalj: T1 cvijeta t2 nije učitan; tap na T1 odmah poslije otvaranja.
	for rm: bool in [false, true]:
		_gs.set("reduce_motion", rm)
		_forget_art(t2, 1)
		var t3_tex := FlowerAssets.get_texture(t2, 3)
		_journal.call("open_flower_detail", t2, false)
		var d := _detail()
		d.call("pick_tier", 1)
		var hero: Node = d.call("hero")
		var art: TextureRect = hero.get("_art")
		var waited := bool(hero.call("is_art_waiting"))
		if art.texture == null:
			_fail("11: the hero must never be empty while T1 loads (rm %s)" % str(rm))
		elif waited and art.texture != t3_tex:
			_fail("11: while T1 loads the hero should show the T3 art (rm %s)" % str(rm))
		var loaded_at := -1
		var swapped_at := -1
		var empty := false
		for f in 300:
			await process_frame
			if art.texture == null:
				empty = true
			if loaded_at < 0 and not FlowerAssets.is_loading(t2, 1):
				loaded_at = f
			if swapped_at < 0 and FlowerAssets._cache.has("%s_t1" % t2) and art.texture == FlowerAssets._cache["%s_t1" % t2]:
				swapped_at = f
			if loaded_at >= 0 and swapped_at >= 0:
				break
		if empty:
			_fail("11: the hero went empty for a frame during the swap (rm %s)" % str(rm))
		if swapped_at < 0:
			_fail("11: the hero should show the T1 art once it arrives (rm %s, waited %s)" % [str(rm), str(waited)])
		elif swapped_at - loaded_at > 1:
			_fail("11: the swap should follow the arrival within a frame (arrived %d, swapped %d)" % [loaded_at, swapped_at])
		if bool(hero.call("is_art_waiting")):
			_fail("11: after the swap the hero should stop waiting for art")
		if rm:
			var tw: Variant = hero.get("_art_tween")
			if art.scale != Vector2.ONE or (tw is Tween and (tw as Tween).is_valid() and (tw as Tween).is_running()):
				_fail("11: with Reduce motion the art swap is plain (scale %s)" % str(art.scale))
		print("journal_detail_smoke 11: rm %s, T3 while loading %s, arrived f%d, swapped f%d" % [str(rm), str(waited), loaded_at, swapped_at])
		_journal.call("close_flower_detail", false)
		await _frames(3)
	_gs.set("reduce_motion", false)


func _detail() -> Control:
	return _journal.call("flower_detail") as Control


func _is_open() -> bool:
	return bool(_journal.call("is_flower_detail_open"))


func _await_closed() -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2000:
		var d := _detail()
		if d == null or (not bool(d.call("is_open")) and not d.visible):
			return true
		await process_frame
	return false


func _await_settled() -> void:
	# SheetSlide / tween otvaranja: čekaj da sheet stane na mjesto.
	var d := _detail()
	var t0 := Time.get_ticks_msec()
	while d != null and Time.get_ticks_msec() - t0 < 2000:
		var sheet: Control = d.call("sheet_node")
		if absf(sheet.position.y - float(d.call("open_y"))) < 0.5:
			break
		await process_frame
	await _frames(2)


func _page_index() -> int:
	return int(_hub.get_node("RootVBox/SwipePager").get("current_page"))


## Apsolutni z (kao što ga crta Godot): zbir z_index uz roditelje dok je z relativan.
func _abs_z(ci: CanvasItem) -> int:
	var z := 0
	var n: Node = ci
	while n is CanvasItem:
		z += (n as CanvasItem).z_index
		if not (n as CanvasItem).z_as_relative:
			break
		n = n.get_parent()
	return z


func _canvas_items(n: Node, out: Array) -> void:
	if n is CanvasItem:
		out.append(n)
	for c in n.get_children():
		_canvas_items(c, out)


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	_bar_h = float(uj.get_script_constant_map()["BAR_H"])
	# Stranice knjige, aktivna sezona prva (kao stari order_seasons, koji U4-b briše).
	var order: Array = []
	var book: Array = uj.call("book_pages", _gs.call("get_collection_journal_entries"))
	for p in book:
		if str(p["sid"]) == str(_gs.get("active_season_id")):
			order.append(p)
	for p in book:
		if str(p["sid"]) != str(_gs.get("active_season_id")):
			order.append(p)
	if order.size() < 3:
		_fail("need at least 3 seasons in the Journal (got %d)" % order.size())
		return _finish()
	var sid := str(order[0]["sid"])
	var top: Array = order[0]["entries"]
	# t3: ★3 čeka claim · t2: T2 · t1: samo viđen (T1), NEW · locked: zaključana kartica.
	var t3 := str(top[top.size() - 1]["type_id"])
	var t2 := str(top[1]["type_id"])
	var t1 := str(top[0]["type_id"])
	var locked := str(top[2]["type_id"])
	_gs.set("discovered_blooms", {t1: true, t2: true, t3: true})
	_gs.set("collection_kept_tiers", {t3: 3, t2: 2})
	# NEW na t1 (bedž za N-17); ulazak ga upiše kao viđen, ali stranica ga drži do odlaska (spec § 3.4).
	_gs.set("collection_journal_pending", {t1: 1})
	_gs.set("journal_t3_claimed", {})
	_gs.set("wallet_coins", 100)
	var grown: Dictionary = _gs.get("crystal_stash_domain").get("grown")
	grown[t3] = 7

	# Review N-22: keš FlowerAssets je statičan (cijeli proces) — T2 cvijeta t1 se briše prije huba, pa
	# provjera #11b niže vidi samo ono što zatraži kartica Journala.
	FlowerAssets._cache.erase("%s_t2" % t1)
	if FlowerAssets._pending.has("%s_t2" % t1):
		_fail("setup: %s_t2 is already loading before the hub" % t1)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return _finish()
	await _frames(16)
	_hub = get_nodes_in_group("meta_hub")[0]
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _frames(6)
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_journal = host.get_node("Page_%d" % MetaHubPages.COLLECTION)
	var album: Node = _journal.call("album")
	album.call("open_page", sid, "", false)
	await _frames(2)
	_page = album.call("current_page") as Control
	if _page == null or str(_page.call("season_id")) != sid:
		_fail("setup: the Album should show the %s page" % sid)
		return _finish()
	var card2 := await _await_card(t2)
	var card3 := await _await_card(t3)
	var card1 := await _await_card(t1)
	var cardl := await _await_card(locked)
	if card2 == null or card3 == null or card1 == null or cardl == null:
		_fail("cards of the %s page were not built" % sid)
		return _finish()
	var t0 := Time.get_ticks_msec()
	while bool(_journal.call("is_building")) and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	await _frames(4)
	# Build 24 pregled #11b: kartica viđenog cvijeta (samo T1) zatraži T2 u pozadini — detalj crta i
	# siluetu T2, i bez ovoga bi je prvo otvaranje učitalo sinhrono.
	var k2 := "%s_t2" % t1
	if not (FlowerAssets._cache.has(k2) or FlowerAssets._pending.has(k2)):
		_fail("the T1-only %s card should prefetch its T2 art for the detail" % t1)
	var scroll := _scroll()
	scroll.scroll_vertical = 0
	await _frames(3)

	# 7a · N-17 (prije claima: nagrada i NEW su još na stranici)
	var bar := _bar()
	var with_badge := 0
	for c in _page.call("cards"):
		var card := c as Control
		if not card.visible or (card.call("badge_rects") as Array).is_empty():
			continue
		with_badge += 1
		var parts: Array = []
		_canvas_items(card, parts)
		for ci in parts:
			if _abs_z(ci as CanvasItem) > _abs_z(bar):
				_fail("N-17: %s on the %s card draws at z %d, above the season bar (z %d)" % [(ci as Node).name, str(card.call("get_type_id")), _abs_z(ci as CanvasItem), _abs_z(bar)])
	if with_badge == 0:
		_fail("setup: no card with a NEW / This week badge on the %s page" % sid)
	if bar.get_parent() != _page or bar.get_index() <= scroll.get_index():
		_fail("N-17: the season bar must be drawn after the page scroll (bar %d, scroll %d)" % [bar.get_index(), scroll.get_index()])
	var fx: CanvasItem = card3.call("get_claim_fx")
	if fx != null and _abs_z(fx) > _abs_z(bar):
		_fail("N-17: the reward glow of %s draws above the season bar (z %d)" % [t3, _abs_z(fx)])

	# 1 · tap na karticu T2 → detalj
	await _tap(_card_point(card2))
	await _await_settled()
	var d := _detail()
	if not _is_open() or d == null or str(d.call("type_id")) != t2:
		_fail("a tap on the %s card should open its detail" % t2)
		return _finish()
	var tx: Dictionary = d.call("texts")
	var def_season: Object = load("res://scripts/seasons/season_catalog.gd").call("get_def", sid)
	var season_name := str(def_season.get("display_name"))
	if str(tx["name"]) != str(_gs.call("get_seed_display_name", t2)):
		_fail("detail name '%s'" % str(tx["name"]))
	if str(tx["note"]).is_empty() or str(tx["note"]) != FlowerNotes.note(t2):
		_fail("detail should show the flower note, got '%s'" % str(tx["note"]))
	if str(tx["season"]) != season_name or str(tx["found"]) != "Found in %s runs and levels" % season_name:
		_fail("season / found lines: '%s' / '%s'" % [str(tx["season"]), str(tx["found"])])
	if str(tx["grown"]) != str(int(_gs.call("star3_grown_count", t2))):
		_fail("grown line '%s'" % str(tx["grown"]))
	var rar: String = ["Common", "Rare", "Epic"][clampi(int(_gs.call("get_seed_rarity", t2)), 1, 3) - 1]
	if str(tx["rarity"]) != rar:
		_fail("rarity '%s', want %s" % [str(tx["rarity"]), rar])
	if int(d.call("shown_tier")) != 2 or int(d.call("silhouette_count")) != 1:
		_fail("T2 flower: big art T2 and one silhouette (got tier %d, %d silhouettes)" % [int(d.call("shown_tier")), int(d.call("silhouette_count"))])
	var sheet: Control = d.call("sheet_node")
	var vis := root.get_visible_rect()
	var sr := sheet.get_global_rect()
	if sr.position.y < 0.0 or sr.end.y > vis.size.y + 1.0:
		_fail("sheet should sit inside the page: %s, page %s" % [str(sr), str(vis.size)])
	var close_btn: Control = d.call("close_button")
	if close_btn.get_global_rect().end.y > vis.size.y + 1.0:
		_fail("Close button below the screen: %s" % str(close_btn.get_global_rect()))
	# Build 24 pregled #13: sheet ne klizi preko trake tabova — overlay reže crtanje na stranicu.
	var page_rect := (_journal as Control).get_global_rect()
	if not d.clip_contents or d.get_global_rect().end.y > page_rect.end.y + 0.5:
		_fail("the detail overlay should clip the sheet to the Journal page (clip %s, overlay %s, page %s)" % [str(d.clip_contents), str(d.get_global_rect()), str(page_rect)])
	print("journal_detail_smoke: detail %s — '%s' · %s · %s · %s" % [t2, str(tx["note"]), str(tx["rarity"]), str(tx["grown"]), str(tx["found"])])

	# 4b · dok je sheet otvoren, potez preko njega ne skrola stranicu (ni ne lista knjigu)
	var mid := _screen(sr.get_center() + Vector2(0.0, -140.0))
	_touch(mid, true)
	await process_frame
	await _drag(mid, mid + Vector2(0.0, -260.0))
	_touch(mid + Vector2(0.0, -260.0), false)
	await _frames(6)
	if scroll.scroll_vertical != 0:
		_fail("a drag on the open sheet must not scroll the page under it (scroll %d)" % scroll.scroll_vertical)
	if not _is_open():
		_fail("an upward drag must not close the sheet")
	var side := _screen(sr.get_center())
	_touch(side, true)
	await process_frame
	await _drag(side, side + Vector2(-420.0, 0.0))
	_touch(side + Vector2(-420.0, 0.0), false)
	await _frames(8)
	if str(album.call("current_season_id")) != sid or bool(album.call("is_turning")):
		_fail("a sideways drag on the open sheet must not turn the book page")
	await _await_settled()

	# 2 · Back (ui_cancel) zatvara sheet, ne Journal
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	Input.parse_input_event(back)
	await _frames(2)
	if not await _await_closed():
		_fail("Back (ui_cancel) should close the detail")
	if _page_index() != MetaHubPages.COLLECTION:
		_fail("Back must close only the sheet, the hub left the Journal (page %d)" % _page_index())
	# Android back
	_journal.call("open_flower_detail", t2, false)
	await _frames(2)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	if not await _await_closed():
		_fail("Android back should close the detail")
	if _page_index() != MetaHubPages.COLLECTION:
		_fail("Android back must keep the Journal open (page %d)" % _page_index())

	# 3 · pilula nagrade → claim, ne detalj
	if not bool(card3.call("is_t3_claim_waiting")):
		_fail("★3 card should wait for a claim")
	var zone: Control = card3.call("get_claim_zone")
	var want := 100 + int(_gs.call("journal_t3_reward", t3))
	# Kartice su 3 u redu: zadnja kartica sezone je ispod vidljivog dijela stranice na vrhu — skrol je
	# dovede na ekran (ispod trake sezone, koja hvata dodir).
	var view := scroll.get_global_rect()
	var cr := card3.get_global_rect()
	if cr.end.y > view.end.y or cr.position.y < view.position.y + _bar_h:
		scroll.scroll_vertical += int(cr.end.y - view.end.y + 40.0)
		await _frames(3)
	var zone_at := _screen(zone.get_global_rect().get_center())
	await _tap(zone_at)
	await _frames(4)
	if int(_gs.get("wallet_coins")) != want:
		_fail("tap on the reward pill should claim (wallet %d, want %d)" % [int(_gs.get("wallet_coins")), want])
	if _is_open():
		_fail("a claim tap must not open the detail")
		_journal.call("close_flower_detail", false)
	await _wait(1.2)
	# Drugi tap na isto mjesto (pilule više nema) → detalj ★3 cvijeta.
	card3 = _card(t3)
	await _tap(zone_at)
	await _await_settled()
	d = _detail()
	if not _is_open() or str(d.call("type_id")) != t3:
		_fail("after the claim, a tap on the card should open the %s detail" % t3)
	else:
		if int(d.call("shown_tier")) != 3 or int(d.call("silhouette_count")) != 0:
			_fail("T3 flower: big art T3, no silhouettes (got %d, %d)" % [int(d.call("shown_tier")), int(d.call("silhouette_count"))])
		if str((d.call("texts") as Dictionary)["grown"]) != "7":
			_fail("grown should count ★3 ever grown (7), got '%s'" % str((d.call("texts") as Dictionary)["grown"]))
		if int(_gs.get("wallet_coins")) != want:
			_fail("opening the detail must not pay again")
		# Close pravim dodirom
		close_btn = d.call("close_button")
		await _tap(_screen(close_btn.get_global_rect().get_center()))
		if not await _await_closed():
			_fail("Close (real touch) should close the detail")

	# 6 · zaključana kartica nema detalj: mali sheet „Not found yet", „Got it" ga zatvori
	cardl = _card(locked)
	await _tap(_card_point(cardl))
	await _frames(4)
	d = _detail()
	if _is_open():
		_fail("a locked card (???) must not open a detail")
		_journal.call("close_flower_detail", false)
		await _frames(2)
	elif d == null or not bool(d.call("is_mystery_open")):
		_fail("a locked card (???) should open the 'Not found yet' sheet")
	else:
		await _wait(0.5)
		var ok: Control = (d.call("mystery") as Node).call("got_it")
		await _tap(_screen(ok.get_global_rect().get_center()))
		var tm := Time.get_ticks_msec()
		while bool(d.call("is_mystery_open")) and Time.get_ticks_msec() - tm < 2000:
			await process_frame
		if bool(d.call("is_mystery_open")):
			_fail("'Got it' (real touch) should close the 'Not found yet' sheet")
		# Overlay se skloni kad sheet „Not found yet" izađe (SHEET_OUT_SEC), ne u frejmu tapa.
		tm = Time.get_ticks_msec()
		while d.visible and Time.get_ticks_msec() - tm < 1500:
			await process_frame
		if d.visible:
			_fail("after 'Got it' the detail overlay should hide again")

	# 5 · scrim i povlačenje dolje
	card1 = _card(t1)
	await _tap(_card_point(card1))
	await _await_settled()
	d = _detail()
	if not _is_open() or str(d.call("type_id")) != t1:
		_fail("a tap on the T1 card should open its detail")
	else:
		if int(d.call("shown_tier")) != 1 or int(d.call("silhouette_count")) != 2:
			_fail("T1 flower: big art T1, two silhouettes (got %d, %d)" % [int(d.call("shown_tier")), int(d.call("silhouette_count"))])
		# Scrim pokriva stranicu Journala (header i footer huba ostaju svoji): tap iznad sheeta.
		var page_r := (_journal as Control).get_global_rect()
		var sheet_top := (d.call("sheet_node") as Control).get_global_rect().position.y
		await _tap(_screen(Vector2(page_r.get_center().x, (page_r.position.y + sheet_top) * 0.5)))
		if not await _await_closed():
			_fail("a tap on the scrim should close the detail")
	await _tap(_card_point(card1))
	await _await_settled()
	d = _detail()
	if _is_open():
		sheet = d.call("sheet_node")
		# Udaljenosti u px igre (kanvas), pa u prozor — headless prozor nije 1080 širok.
		var c0 := sheet.get_global_rect().position + Vector2(540.0, 300.0)
		var p0 := _screen(c0)
		var p90 := _screen(c0 + Vector2(0.0, 90.0))
		var p320 := _screen(c0 + Vector2(0.0, 320.0))
		_touch(p0, true)
		await process_frame
		await _drag(p0, p90, 6)
		_touch(p90, false)
		await _wait(0.4)
		if not _is_open():
			_fail("a short drag down (90 px) should snap the sheet back, not close it")
		_touch(p0, true)
		await process_frame
		await _drag(p0, p320, 10)
		_touch(p320, false)
		if not await _await_closed():
			_fail("a drag down > 160 px should close the detail")
	else:
		_fail("detail did not open for the drag test")

	# 4 · povlačenje preko kartice skrola stranicu i ne otvara detalj
	scroll.scroll_vertical = 0
	await _frames(3)
	var start := _card_point(_card(t2))
	_touch(start, true)
	await process_frame
	await _drag(start, start + Vector2(0.0, -300.0))
	_touch(start + Vector2(0.0, -300.0), false)
	await _wait(0.8)
	if scroll.scroll_vertical < 100:
		_fail("a drag over a card should scroll the page (scroll %d)" % scroll.scroll_vertical)
	if _is_open():
		_fail("a drag over a card must not open the detail")
		_journal.call("close_flower_detail", false)

	# 7b · tagline na sceni; zalijepljena traka
	var tagline := str(def_season.get("tagline"))
	if str(uj.call("tagline_text", _page.get("page"))) != tagline:
		_fail("the season scene should carry the tagline '%s'" % tagline)
	scroll.scroll_vertical = 0
	await _frames(3)
	if bool(_page.call("is_bar_stuck")):
		_fail("at the top of the page the season bar should not be stuck")
	var sh := float(_page.call("scene_height"))
	scroll.scroll_vertical = int(sh + 40.0)
	await _frames(3)
	if not bool(_page.call("is_bar_stuck")) or absf(bar.position.y) > 0.5:
		_fail("scrolled past the scene: the season bar should stick at the page top (y %.1f)" % bar.position.y)
	if str(_journal.call("sticky_season_id")) != sid:
		_fail("sticky season should be %s (got '%s')" % [sid, str(_journal.call("sticky_season_id"))])
	# Build 24 #2: tap na zalijepljenu traku ne ide kartici skrolovanoj ispod nje (pravi dodir:
	# Godot bira metu po stablu i filteru, ne po onome što se vidi — katalog #97).
	card2 = _card(t2)
	var br := bar.get_global_rect()
	var under := card2.get_global_rect()
	scroll.scroll_vertical += int(under.position.y + under.size.y * 0.35 - (br.position.y + _bar_h * 0.5))
	await _frames(3)
	br = bar.get_global_rect()
	under = card2.get_global_rect()
	var p := Vector2(under.get_center().x, br.position.y + _bar_h * 0.5)
	if not bool(_page.call("is_bar_stuck")) or not under.has_point(p):
		_fail("setup: the %s card should lie under the stuck bar (bar %s, card %s)" % [t2, str(br), str(under)])
	else:
		var coins := int(_gs.get("wallet_coins"))
		await _tap(_screen(p))
		await _frames(4)
		if _is_open():
			_fail("a tap on the stuck bar must not open the card hidden under it")
			_journal.call("close_flower_detail", false)
			await _await_closed()
		if int(_gs.get("wallet_coins")) != coins:
			_fail("a tap on the stuck bar must not claim anything (wallet %d -> %d)" % [coins, int(_gs.get("wallet_coins"))])
		await _wait(0.5)
		if scroll.scroll_vertical != 0:
			_fail("a tap on the stuck bar should scroll the page back to the top (scroll %d)" % scroll.scroll_vertical)
		# Potez prstom koji počne na traci i dalje skrola stranicu (TouchScroller čita _input).
		scroll.scroll_vertical = int(sh + 400.0)
		await _frames(3)
		var sv := scroll.scroll_vertical
		var bp := Vector2(br.position.x + 200.0, bar.get_global_rect().position.y + _bar_h * 0.5)
		var p_end := bp + Vector2(0.0, 240.0)
		_touch(_screen(bp), true)
		await process_frame
		await _drag(_screen(bp), _screen(p_end))
		_touch(_screen(p_end), false)
		await _wait(1.5)
		if scroll.scroll_vertical > sv - 100:
			_fail("a drag that starts on the stuck bar should still scroll the page (%d -> %d)" % [sv, scroll.scroll_vertical])
		if _is_open():
			_fail("a drag from the stuck bar must not open a card")
			_journal.call("close_flower_detail", false)
			await _await_closed()
	# 7b-2 · review N-22 (na kartici): ispod zalijepljene trake je pilula ★3 koja čeka claim — tap na traku je
	# ne smije uzeti. Kartica t2 nema pilulu, pa provjera „ništa ne plati" iznad nije mogla pasti.
	await _bar_over_pill(uj, sid, bar, scroll)
	# 7c · build 24 #7: traka prati papir albuma (Night Sky = lavanda).
	var was_frame := str(_gs.call("get_equipped_cosmetic", CosmeticCatalog.SLOT_JOURNAL_FRAME))
	var base_paper: Color = (_journal.get_node("Bg") as ColorRect).color
	(_gs.get("cosmetics").get("owned") as Dictionary)["journal_night"] = true
	_gs.call("equip_cosmetic", "journal_night")
	await _frames(2)
	var page_bg: Color = (_journal.get_node("Bg") as ColorRect).color
	var bar_paper: Color = (_page.get("frame_style") as Object).get("paper")
	if page_bg.is_equal_approx(base_paper) or not bar_paper.is_equal_approx(page_bg):
		_fail("the season bar should follow the album paper (bar %s, page %s, before %s)" % [str(bar_paper), str(page_bg), str(base_paper)])
	if was_frame.is_empty():
		_gs.call("unequip_cosmetic", CosmeticCatalog.SLOT_JOURNAL_FRAME)
	else:
		_gs.call("equip_cosmetic", was_frame)
	await _frames(2)
	page_bg = (_journal.get_node("Bg") as ColorRect).color
	bar_paper = (_page.get("frame_style") as Object).get("paper")
	if not bar_paper.is_equal_approx(page_bg):
		_fail("after the frame change the season bar should match the page again (%s vs %s)" % [str(bar_paper), str(page_bg)])
	scroll.scroll_vertical = 0
	await _frames(2)

	# 9 · U4-b: ‹ ›, tier, claim iz detalja, pokrivanje (pravilo 5)
	await _u4b_detail(t1, t2, t3, locked)
	await _rm_detail(t2, locked)
	await _u4c_art(t1, t2, t3, locked)

	# 8 · Home polje: tagline; vodič: uvod
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(6)
	if _is_open():
		_fail("leaving the Journal should close the detail")
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("open_season_field", str(_gs.get("active_season_id")), false)
	await _frames(6)
	var active_def: Object = load("res://scripts/seasons/season_catalog.gd").call("get_def", str(_gs.get("active_season_id")))
	if str(stage.call("tagline_text")) != str(active_def.get("tagline")):
		_fail("Home field should show the tagline '%s' under the season name (got '%s')" % [str(active_def.get("tagline")), str(stage.call("tagline_text"))])
	var tl: Label = stage.call("tagline_node")
	if tl != null and tl.is_visible_in_tree():
		var r := tl.get_global_rect()
		# Između poklona (x ≤ 204) i Boosts pločice (x ≥ 876), ispod imena.
		if r.position.x < 204.0 or r.end.x > 876.0 or r.position.y < 92.0:
			_fail("field tagline overlaps the corner tiles: %s" % str(r))
		if tl.get_line_count() > 2:
			_fail("field tagline should fit in two lines (got %d)" % tl.get_line_count())
		# Build 24 pregled #11a: prelaz polja (svaki frejm) ne mijenja temu taglinea — Label bi
		# svaki put ponovo oblikovao tekst; boja se postavi samo kad se promijeni sezona.
		var themes := [0]
		var count_theme := func() -> void: themes[0] += 1
		tl.theme_changed.connect(count_theme)
		for i in 10:
			stage.call("_apply_tagline", str(_gs.get("active_season_id")), 0.7 + 0.03 * float(i))
		tl.theme_changed.disconnect(count_theme)
		if int(themes[0]) > 0:
			_fail("field transition frames should not touch the tagline theme (%d changes in 10 frames)" % int(themes[0]))
	stage.call("close_season_field", false)
	await _frames(3)
	if str(stage.call("tagline_text")) != "":
		_fail("the card (field closed) should not show the tagline")
	# Izvor vodiča (u exportovanom paketu skripte nisu tekst — tamo se preskače).
	var guide_src := FileAccess.get_file_as_string("res://scripts/ui/guide/guide_hub.gd")
	if guide_src.find("GuideHub") >= 0 and guide_src.find("Help Pip bring color back to the meadow") < 0:
		_fail("the guide intro should say 'Help Pip bring color back to the meadow…'")
	_finish()


func _finish() -> void:
	_gs.set("reduce_motion", false)
	var t0 := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("journal_detail_smoke FAILED")
		quit(1)
		return
	print("journal_detail_smoke OK")
	quit(0)
