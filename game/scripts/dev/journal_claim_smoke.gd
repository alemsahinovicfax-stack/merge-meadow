extends SceneTree

## Build 22 (izmjene 8 i 16): Journal u hubu, PRAVI InputEventScreenTouch / ScreenDrag kroz viewport.
##   1. brojač Journala = NEW + ★3 nagrade spremne za tap (vrsta se broji jednom);
##   2. ulazak s novim cvijetom u daljoj sezoni NE skrola: lista je na vrhu, a sezona na vrhu je
##      cijela na ekranu (i kad se gradnja redova završi);
##   3. ★3 red čeka tap: oznaka, tekst s iznosom, efekat radi, krug zatitra;
##   4. povlačenje koje POČNE na kristalu skrola listu i NE daje nagradu;
##   5. tap na kristal: +30 / 60 / 120 coina po rijetkosti, jednom; P11-A: zvuk (seed_pick + gift,
##      „tik" po komadu) i novčići se raspu kao berba (hubov ScatterBurst, 6 komada), brojač u
##      headeru raste dok slijeću; drugi tap ništa; izlazak / povratak ne vraća „Tap!";
##   6. save: ključ `journal_t3_claimed`; stari save bez ključa → ★3 odmah spreman;
##   7. Reduce motion: mirna verzija (bez petlje i titranja), tap → jedan coin ravno (kao berba),
##      bez prstena, zvuk ostaje.
## Build 23 (#115): čeka STANJE, ne vrijeme — tap je pritisak i puštanje u istom frejmu, let
## novčića i prsten se gledaju odmah poslije puštanja (claim je sinhron), titranje kristala se
## mjeri odvrtanjem tweena (custom_step), a ne uzorkom jednom po frejmu.
##   godot --headless --path game -s res://scripts/dev/journal_claim_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""
var _gs: Node
var _hub: Node
var _journal: Node
var _claims := 0
var _heard: Array[String] = []


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	push_error("journal_claim_smoke: %s" % msg)
	print("journal_claim_smoke FAIL: %s" % msg)
	CampSmokeUtil.restore_save(self, _backup)
	quit(1)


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
	root.push_input(ev, true)


func _drag(from: Vector2, to: Vector2, steps: int = 8) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = p
		ev.relative = p - prev
		ev.velocity = (p - prev) * 60.0
		root.push_input(ev, true)
		prev = p
		await process_frame


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await _frames(2)
	_touch(pos, false)
	await _frames(3)


## Tap bez čekanja: pritisak i puštanje u istom frejmu (dugme u skrolu klikne na puštanje,
## sinhrono) — provjera odmah poslije vidi početak leta, ma koliko frejm trajao.
func _tap_now(pos: Vector2) -> void:
	_touch(pos, true)
	_touch(pos, false)


func _rows(n: Node, out: Array) -> void:
	for child in n.get_children():
		if child.has_method("is_t3_claim_waiting"):
			out.append(child)
		else:
			_rows(child, out)


func _row(type_id: String) -> Node:
	var all: Array = []
	_rows(_journal.get_node("%List"), all)
	for r in all:
		if str(r.call("get_type_id")) == type_id:
			return r
	return null


func _zone_center(row: Node) -> Vector2:
	var zone: Control = row.call("get_claim_zone")
	return zone.get_global_rect().get_center()


func _flyers(row: Node) -> int:
	var n := 0
	for c in row.get_children():
		if c is Control and (c as Control).top_level:
			n += 1
	return n


func _open_journal() -> void:
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _frames(4)


func _leave_journal() -> void:
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(6)


## Čekaj da se izgradi prva sezona (redovi se grade po jedan u budžetu frejma).
func _await_row(type_id: String) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		var r := _row(type_id)
		if r != null:
			return r
		await process_frame
	return null


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	var order: Array = uj.call("order_seasons", _gs.call("get_collection_journal_entries"), str(_gs.get("active_season_id")))
	if order.size() < 4:
		return _fail("need at least 4 seasons in the Journal (got %d)" % order.size())
	# Tri vrste iz sezone na vrhu (po rijetkosti, ako postoje) i jedna NEW u četvrtoj sezoni.
	var top: Array = order[0]["entries"]
	var by_rarity := {}
	for e: Dictionary in top:
		var r := int(e.get("rarity", 1))
		if not by_rarity.has(r):
			by_rarity[r] = str(e["type_id"])
	var t_a := str(by_rarity.get(1, str(top[0]["type_id"])))
	var t_b := str(by_rarity.get(3, by_rarity.get(2, str(top[1]["type_id"]))))
	var t_c := str(top[top.size() - 1]["type_id"])
	if t_c == t_a or t_c == t_b:
		t_c = str(top[2]["type_id"])
	var far := str((order[3]["entries"] as Array)[0]["type_id"])
	_gs.set("discovered_blooms", {t_a: true, t_b: true, t_c: true, far: true})
	_gs.set("collection_kept_tiers", {t_a: 3, t_b: 3, t_c: 2})
	_gs.set("journal_t3_claimed", {})
	_gs.set("wallet_coins", 100)

	# 1 · brojač
	_gs.set("collection_journal_pending", {t_a: 3, far: 1})
	if int(_gs.call("count_collection_journal_news")) != 3:
		return _fail("badge should be NEW 2 + claim 1 more (t_a once) = 3, got %d" % int(_gs.call("count_collection_journal_news")))
	_gs.set("collection_journal_pending", {far: 1})
	if int(_gs.call("count_collection_journal_news")) != 3:
		return _fail("badge should be NEW 1 + 2 claims = 3, got %d" % int(_gs.call("count_collection_journal_news")))
	var want_a := int(_gs.call("journal_t3_reward", t_a))
	var want_b := int(_gs.call("journal_t3_reward", t_b))
	var rewards := {1: 30, 2: 60, 3: 120}
	if want_a != int(rewards[clampi(int(_gs.call("get_seed_rarity", t_a)), 1, 3)]) or want_b != int(rewards[clampi(int(_gs.call("get_seed_rarity", t_b)), 1, 3)]):
		return _fail("reward by rarity should be 30 / 60 / 120 (got %d, %d)" % [want_a, want_b])

	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		return _fail("hub load failed")
	await _frames(2)
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	if await SmokeWait.hub_page(MetaHubPages.MAIN) == null:
		return _fail("hub never loaded")
	_hub = get_nodes_in_group("meta_hub")[0]
	await _open_journal()
	_journal = await SmokeWait.hub_page(MetaHubPages.COLLECTION, 60.0)
	if _journal == null:
		return _fail("Journal page never loaded")
	var row_a := await _await_row(t_a)
	if row_a == null:
		return _fail("row for %s not built" % t_a)
	if int(_gs.call("count_collection_journal_news")) != 2:
		return _fail("after opening, the badge should count the 2 waiting claims, got %d" % int(_gs.call("count_collection_journal_news")))

	# 2 · bez skrola do novog cvijeta; sezona na vrhu cijela na ekranu
	var scroll: ScrollContainer = _journal.get("list_scroll")
	var t0 := Time.get_ticks_msec()
	while bool(_journal.get("_building")) and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	if bool(_journal.get("_building")):
		return _fail("Journal rows still building after 30 s")
	await _frames(6)
	if scroll.scroll_vertical != 0:
		return _fail("Journal must not scroll to the new bloom (scroll %d)" % scroll.scroll_vertical)
	var groups: Array = _journal.get("_groups")
	var top_group: Control = groups[0]["group"]
	var view := scroll.get_global_rect()
	var gr := top_group.get_global_rect()
	if gr.position.y < view.position.y - 0.5 or gr.end.y > view.end.y + 0.5:
		return _fail("top season should be fully on screen: group %s, list %s" % [str(gr), str(view)])
	print("journal_claim_smoke: top season %.0f..%.0f in list %.0f..%.0f (scroll 0)" % [gr.position.y, gr.end.y, view.position.y, view.end.y])

	# 3 · red čeka tap
	if not bool(row_a.call("is_t3_claim_waiting")):
		return _fail("★3 row should wait for a tap")
	var fx: Control = row_a.call("get_claim_fx")
	if not bool(fx.call("is_animating")) or not bool(fx.call("is_wobbling")) or not fx.visible or fx.is_processing():
		return _fail("claim effect should animate in the shader + wobble tween, no _process while waiting")
	var cap := str(row_a.call("get_caption_text"))
	if cap.find(str(want_a)) < 0:
		return _fail("caption should name the reward %d, got '%s'" % [want_a, cap])
	# Stanje, ne vrijeme (#115): titranje je tween u petlji (WOBBLE_EVERY 2,4 s, od toga 0,5 s
	# trzaj). Uzorak jednom po frejmu kroz 2,7 s je na zagušenom laptopu (frejm 200+ ms)
	# promašio cijeli trzaj (integracija build 23). Zato: tween mora sam ići (vrijeme mu raste),
	# a jedan cijeli krug petlje se odvrti ručno (custom_step po 20 ms) i mjeri ugao crteža.
	var slot: Control = fx.get("slot")
	var wob := fx.get("_wobble") as Tween
	if wob == null or not wob.is_running():
		return _fail("the crystal wobble tween should run while the reward waits")
	var e0 := wob.get_total_elapsed_time()
	if not await SmokeWait.until(func() -> bool: return wob.get_total_elapsed_time() > e0, 5.0):
		return _fail("the wobble tween should run on its own (elapsed stuck at %.2f s)" % e0)
	var cycle := float(fx.get_script().get_script_constant_map()["WOBBLE_EVERY"])
	var steps := int(ceil(cycle / 0.02)) + 1
	var max_rot := 0.0
	var still := 0
	for _i in steps:
		wob.custom_step(0.02)
		max_rot = maxf(max_rot, absf(slot.rotation))
		if absf(slot.rotation) < 0.0001:
			still += 1
	if max_rot < 0.02:
		return _fail("the crystal should wobble now and then (max %.3f rad)" % max_rot)
	if float(still) < float(steps) * 0.5:
		return _fail("the crystal should rest between wobbles (still in %d of %d steps)" % [still, steps])
	if not bool(_row(t_b).call("is_t3_claim_waiting")) or bool(_row(t_c).call("is_t3_claim_waiting")):
		return _fail("only ★3 rows wait (t_b yes, t_c T2 no)")
	row_a.connect("t3_claimed", func(_id: String, _c: int) -> void: _claims += 1)

	# 4 · povlačenje s kristala skrola i ne daje nagradu
	var start := _zone_center(row_a)
	_touch(start, true)
	await process_frame
	await _drag(start, start + Vector2(0.0, -320.0))
	_touch(start + Vector2(0.0, -320.0), false)
	# Stanje, ne vrijeme (#115): lista je krenula, pa se smiri (inercija) — umjesto „1,5 s".
	await SmokeWait.until(func() -> bool: return scroll.scroll_vertical >= 120, 5.0)
	var last_scroll: Array = [-1]
	await SmokeWait.until(func() -> bool:
		var same := scroll.scroll_vertical == int(last_scroll[0])
		last_scroll[0] = scroll.scroll_vertical
		return same, 5.0)
	if scroll.scroll_vertical < 120:
		return _fail("a drag that starts on the crystal should scroll the list (scroll %d)" % scroll.scroll_vertical)
	if int(_gs.get("wallet_coins")) != 100 or _claims != 0 or not bool(row_a.call("is_t3_claim_waiting")):
		return _fail("a drag on the crystal must not claim (wallet %d, claims %d)" % [int(_gs.get("wallet_coins")), _claims])
	scroll.scroll_vertical = 0
	await _frames(4)

	# 5 · tap — P11-A: zvuk i rasipanje novčića kao berba na Home polju (hubov ScatterBurst).
	_heard.clear()
	root.get_node("AudioManager").connect("played", func(id: String) -> void: _heard.append(id))
	# Stanje, ne vrijeme (#115): provjere ispod idu ODMAH poslije puštanja. Prije su išle 5
	# frejmova poslije pritiska — na zagušenom laptopu (frejm 200 ms = 1 s) su prvi novčići
	# (0,56 s) već sletjeli, a prsten (0,45 s) nestao.
	_tap_now(_zone_center(row_a))
	if _claims != 1 or int(_gs.get("wallet_coins")) != 100 + want_a:
		return _fail("tap should claim once: wallet %d, want %d, claims %d" % [int(_gs.get("wallet_coins")), 100 + want_a, _claims])
	if bool(row_a.call("is_t3_claim_waiting")) or (row_a.call("get_claim_zone") as Control).visible:
		return _fail("after the claim the row must stop waiting")
	if not fx.visible or not fx.is_processing() or bool(fx.call("is_wobbling")):
		return _fail("the burst should play after the tap (and the wobble stop)")
	if not _heard.has("gift") or not _heard.has("seed_pick"):
		return _fail("the claim must be heard like a harvest: seed_pick + gift (heard %s)" % str(_heard))
	var burst: Node = _hub.call("get_harvest_burst")
	var pieces := int(burst.call("active_pieces")) if burst != null else 0
	# Konstanta kroz load (ne ime klase): SceneTree skripta se kompajlira prije autoloada (#46).
	var per_burst := int((load("res://scripts/visual/scatter_burst.gd") as GDScript).get_script_constant_map()["MAX_PER_BURST"])
	if pieces != per_burst or _flyers(row_a) != 0:
		return _fail("coins should scatter like the Home harvest: %d pieces (want %d), own flyers %d" % [pieces, per_burst, _flyers(row_a)])
	var coins_label: Label = _hub.get("coins_label")
	var mid := coins_label.text.replace(",", "").replace(".", "").replace(" ", "")
	if mid == str(100 + want_a):
		return _fail("the header should count up as coins land, not jump at the tap ('%s')" % coins_label.text)
	# Stanje, ne vrijeme (#115): od builda 23 (F4) header se poslije zadnjeg novčića još odbrojava
	# 0,25–0,6 s, pa „1,2 s pa provjeri" pod opterećenjem vidi 129 od 130 (integracija build 23).
	var t_head := Time.get_ticks_msec()
	await SmokeWait.until(func() -> bool:
		return coins_label.text.replace(",", "").replace(".", "").replace(" ", "") == str(100 + want_a), 10.0)
	if SmokeWait.since(t_head) > 1200:
		print("journal_claim_smoke: header reached the wallet after %d ms" % SmokeWait.since(t_head))
	var shown := coins_label.text.replace(",", "").replace(".", "").replace(" ", "")
	if shown != str(100 + want_a):
		return _fail("header coins should reach the wallet after the flight ('%s', want %d)" % [coins_label.text, 100 + want_a])
	if not _heard.has("reward_tick"):
		return _fail("each landing coin should tick like the harvest (heard %s)" % str(_heard))
	await SmokeWait.until(func() -> bool:
		return int(burst.call("active_pieces")) == 0 and not fx.visible and absf(slot.rotation) <= 0.0001, 5.0)
	if int(burst.call("active_pieces")) != 0 or fx.visible or absf(slot.rotation) > 0.0001:
		return _fail("after the burst: no pieces in the air, effect hidden, crystal still")
	await _tap(_zone_center(row_a))
	if _claims != 1 or int(_gs.get("wallet_coins")) != 100 + want_a:
		return _fail("a second tap must not pay again")
	if int(_gs.call("count_collection_journal_news")) != 1:
		return _fail("badge should drop to 1 (t_b), got %d" % int(_gs.call("count_collection_journal_news")))
	await _leave_journal()
	await _open_journal()
	await _frames(8)
	var back := await _await_row(t_a)
	if back == null:
		return _fail("row for %s missing after coming back" % t_a)
	if bool(back.call("is_t3_claim_waiting")):
		return _fail("leaving and coming back must not bring the claim back")

	# 6 · save
	var text := str(_gs.call("_build_save_text"))
	var data: Dictionary = JSON.parse_string(text)
	var claimed: Dictionary = data.get("journal_t3_claimed", {})
	if not bool(claimed.get(t_a, false)) or claimed.has(t_b):
		return _fail("save should hold journal_t3_claimed = {%s} (got %s)" % [t_a, str(claimed)])
	var old := data.duplicate(true)
	old.erase("journal_t3_claimed")
	_gs.call("_apply_save_dict", old)
	if not bool(_gs.call("is_journal_t3_claimable", t_a)):
		return _fail("an old save without the key should make every ★3 claimable")
	_gs.call("_apply_save_dict", data)
	if bool(_gs.call("is_journal_t3_claimable", t_a)) or not bool(_gs.call("is_journal_t3_claimable", t_b)):
		return _fail("loading the save should keep t_a claimed and t_b waiting")
	_gs.set("wallet_coins", 100 + want_a)

	# 7 · Reduce motion
	var row_b := _row(t_b)
	var fx_b: Control = row_b.call("get_claim_fx")
	if not bool(fx_b.call("is_animating")):
		return _fail("t_b effect should animate before Reduce motion")
	_gs.set("reduce_motion", true)
	# Settings preko huba: Journal se ne napušta, redovi se usklade pri sljedećoj primjeni.
	_journal.call("refresh_for_meta_hub")
	await _frames(4)
	await SmokeWait.until(func() -> bool:
		return not bool(fx_b.call("is_animating")) and not bool(fx_b.call("is_wobbling")) and not fx_b.is_processing(), 5.0)
	if bool(fx_b.call("is_animating")) or bool(fx_b.call("is_wobbling")) or fx_b.is_processing() or not fx_b.visible or not bool(row_b.call("is_t3_claim_waiting")):
		return _fail("Reduce motion: calm gold edge + Tap!, no loop")
	if absf((fx_b.get("slot") as Control).rotation) > 0.0001:
		return _fail("Reduce motion: the crystal must not wobble")
	_claims = 0
	row_b.connect("t3_claimed", func(_id: String, _c: int) -> void: _claims += 1)
	# Odmah poslije puštanja (#115): jedan novčić ravno leti samo 0,35 s.
	_tap_now(_zone_center(row_b))
	if _claims != 1 or int(_gs.get("wallet_coins")) != 100 + want_a + want_b:
		return _fail("Reduce motion: tap should still claim (wallet %d)" % int(_gs.get("wallet_coins")))
	if int(burst.call("active_pieces")) != 1 or _flyers(row_b) != 0:
		return _fail("Reduce motion: one coin flies straight (like the harvest), got %d pieces, %d own" % [int(burst.call("active_pieces")), _flyers(row_b)])
	if fx_b.visible or fx_b.is_processing():
		return _fail("Reduce motion: no burst ring")
	if _heard.count("gift") < 2:
		return _fail("Reduce motion: the claim is still heard (heard %s)" % str(_heard))
	await SmokeWait.until(func() -> bool: return int(_gs.call("count_collection_journal_news")) == 0, 5.0)
	if int(_gs.call("count_collection_journal_news")) != 0:
		return _fail("badge should be 0 after both claims")
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	print("journal_claim_smoke OK")
	quit(0)
