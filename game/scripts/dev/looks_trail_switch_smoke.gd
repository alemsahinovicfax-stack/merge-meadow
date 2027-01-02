extends SceneTree

## Shop › Looks · Trail v2 (više ukrasa odjednom, trail-ukrasi-v2.md § 4; review N-71) — pravi hub, pravi
## InputEventScreenTouch. Kupljeni ukrasi imaju prekidač „Wear ○" / „Wearing ●" na kartici i u pop-upu:
##  1. uključi A, pa B → get_enabled_trail_ids() == [A, B]; obje kartice „Wearing" (značka), C ne;
##  2. isključi A → [B]; toast kaže da je A otišao iz runova;
##  3. kupi D (dva tapa na cijenu) → [B, D]: kupovina uključi D uz ostale (T4), ništa se ne gasi;
##  4. pop-up B: jedan prekidač pune širine (bez „Take off"), uključen → tap → [D]; kartica B „Wear";
##  5. Wear Pip skina (drugi slot, apply_wardrobe) ne dira uključene ukrase → i dalje [D];
##  6. save: učitan iznova daje iste uključene.
##  7. N-70: sezonski ukras zaključane sezone (Iceberg, Frost Orchard) — kartica katanac + ime sezone umjesto
##     cijene, tap kaže „Unlock Frost Orchard first." (ne „Need N more coins"), ne kupi i ne naoruža; pop-up
##     pokaže cijeli razlog na dugmetu (tap: bez oblačića); ukras otvorene sezone (Scarecrow, Country Bloom)
##     ima cijenu; poslije otključavanja sezone Iceberg ima cijenu.
## Pokretanje: godot --headless --path game -s res://scripts/dev/looks_trail_switch_smoke.gd

const COINS := 20000
const A := "trail_flower_arch"
const B := "trail_windmill"
const C := "trail_crystal_post"
const D := "trail_paper_lanterns"
const PIP := "pip_blossom"
## N-70: sezonski ukrasi (Trail v2) — zaključana i otvorena sezona.
const LOCKED_DECOR := "trail_iceberg"
const LOCKED_SEASON := "frost_orchard"
const OPEN_DECOR := "trail_scarecrow"

var _backup := ""
var _failed := false
var _gs: Node
var _hub: Control
var _shop: Node
var _looks: Node
var _page: ScrollContainer
var _flow: Object

## `-s` test se kompajlira prije autoloada: konstante UiShopV2 / UiShopLooks čitaju se u _run().
var _UV2: Dictionary = {}
var _UL: Dictionary = {}


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("looks_trail_switch_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _tap(c: Control) -> void:
	await TouchDrive.tap(self, c.get_global_rect().get_center(), 3)


func _find_shop(n: Node) -> Node:
	if n.has_method("get_tab_bar") and n.has_method("page_node"):
		return n
	for ch in n.get_children():
		var f := _find_shop(ch)
		if f != null:
			return f
	return null


func _run() -> void:
	_UV2 = (load("res://scripts/visual/ui_shop_v2.gd") as GDScript).get_script_constant_map()
	_UL = (load("res://scripts/visual/ui_shop_looks.gd") as GDScript).get_script_constant_map()
	_gs = root.get_node("GameState")
	await process_frame
	if not _gs.has_method("set_trail_enabled"):
		_fail("GameState has no Trail v2 API (set_trail_enabled)")
		return _finish()
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", COINS)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {A: true, B: true, C: true, PIP: true})
	cos.set("equipped", {})
	var none: Array[String] = []
	cos.set("trail_on", none)
	cos.set("looks_seen", CosmeticCatalog.catalog_version())
	# N-70: otvorena samo prva sezona (Country Bloom).
	var dom: Object = _gs.get("seasons_domain")
	dom.set("unlocked", ["country_bloom"] as Array[String])
	dom.set("owned_paid", [] as Array[String])
	var page_script := load("res://scripts/ui/shop/shop_page_looks.gd") as Script
	page_script.call("reset_session_category")
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
		_fail("main scene did not load")
		return _finish()
	var t_hub := Time.get_ticks_msec()
	while _hub == null and Time.get_ticks_msec() - t_hub < 20000:
		await process_frame
		_hub = get_first_node_in_group("meta_hub") as Control
	if _hub == null:
		_fail("no hub")
		return _finish()
	await _wait(2.0)
	TouchDrive.reset()
	TouchDrive.phone = TouchDrive.phone_supported(self)
	await _tap(_hub.find_child("Tab_Shop", true, false) as Control)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 15000:
		_shop = _find_shop(_hub)
		if _shop != null:
			_looks = _shop.call("_page", "looks") as Node
			if _looks != null and _looks.call("get_sheet") != null and _looks.call("get_rail") != null:
				break
		await process_frame
	if _looks == null or _looks.call("get_sheet") == null:
		_fail("Shop › Looks did not build in 15 s")
		return _finish()
	await _wait(1.0)
	_page = _shop.call("page_node", "looks") as ScrollContainer
	_flow = _looks.get("flow")
	var rail := _looks.call("get_rail") as Control
	await _tap(rail.call("get_pill", "trail") as Control)
	await _wait(0.6)
	if str(_looks.call("get_category")) != "trail":
		_fail("Trail pill should show the Trail category, got %s" % _looks.call("get_category"))
		return _finish()
	await _check_locked_season_decor()
	await _check_two_on_one_off()
	await _check_buy_keeps_others()
	await _check_sheet_switch()
	await _check_other_slot_keeps_trails()
	_check_save_round_trip()
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("looks_trail_switch_smoke OK")
	quit(0)


# --- pomoćne ---


func _enabled() -> Array:
	return Array(_gs.call("get_enabled_trail_ids"))


func _card(iid: String) -> Control:
	return _looks.call("get_card", iid) as Control


func _state(iid: String) -> String:
	return str(_card(iid).call("get_state"))


## Kartica cijela u prozoru stranice, ispod zalijepljenog menija.
func _scroll_to(c: Control) -> void:
	var box := _page.get_child(0) as Control
	_page.scroll_vertical = int(maxf(0.0, c.get_global_rect().position.y - box.get_global_rect().position.y - 420.0))
	await _frames(4)


func _tap_switch(iid: String) -> void:
	var c := _card(iid)
	await _scroll_to(c)
	await _tap(c.get("buy") as Control)
	await _wait(0.3)


func _sheet() -> Node:
	return _looks.call("get_sheet") as Node


## Otvaranje: čeka da pop-up potpuno stane (ShopSheet.is_fully_open) — na sporom FPS-u klizanje traje duže
## od fiksnog čekanja, a X i dugmad dotle još putuju (tap na staro mjesto pogodi binu).
func _wait_sheet(open: bool) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000:
		var s := _sheet()
		var now_open := bool(s.call("is_fully_open"))
		if now_open == open and (open or not bool(s.call("is_open"))):
			break
		await process_frame
	await _wait(0.3)


func _expect(want: Array, what: String) -> void:
	var got := _enabled()
	if got != want:
		_fail("%s: enabled trail ids %s, want %s" % [what, got, want])


func _expect_card(iid: String, on: bool, what: String) -> void:
	var c := _card(iid)
	if c == null:
		_fail("%s: no card for %s" % [what, iid])
		return
	var want := str(_UV2["SWITCH_ON_STATE"] if on else _UV2["SWITCH_OFF_STATE"])
	if _state(iid) != want or bool(c.call("is_worn")) != on:
		_fail("%s: card %s state %s worn %s, want %s" % [what, iid, _state(iid), c.call("is_worn"), want])
	var knob := float((c.get("buy") as Object).call("knob_k"))
	if absf(knob - (1.0 if on else 0.0)) > 0.01:
		_fail("%s: card %s switch knob at %.2f" % [what, iid, knob])


# --- 7 (N-70): zaključan sezonski ukras ---


func _check_locked_season_decor() -> void:
	var reason := str(_gs.call("cosmetic_locked_reason", LOCKED_DECOR))
	var cat := load("res://scripts/seasons/season_catalog.gd") as GDScript
	var season_name := str((cat.call("get_def", LOCKED_SEASON) as Object).get("display_name"))
	if reason != "Unlock %s first." % season_name:
		_fail("N-70: %s lock reason '%s'" % [LOCKED_DECOR, reason])
		return
	var lc := _card(LOCKED_DECOR)
	var oc := _card(OPEN_DECOR)
	if lc == null or oc == null:
		_fail("N-70: no card for %s or %s" % [LOCKED_DECOR, OPEN_DECOR])
		return
	if _state(LOCKED_DECOR) != str(_UV2["LOCKED_STATE"]):
		_fail("N-70: %s (season locked) state %s, want locked" % [LOCKED_DECOR, _state(LOCKED_DECOR)])
	var lbtn := lc.get("buy") as Object
	var card_label := str(lbtn.get("owned_label"))
	if card_label != season_name:
		_fail("N-70: locked card should name the season, label '%s'" % lbtn.get("owned_label"))
	if _state(OPEN_DECOR) != str(_UV2["COINS_BUY"]):
		_fail("N-70: %s (season open) state %s, want the price" % [OPEN_DECOR, _state(OPEN_DECOR)])
	var coins := int(_gs.get("wallet_coins"))
	for i in 2:
		await _tap_switch(LOCKED_DECOR)
		var note := str(_flow.call("need_text"))
		if note != reason:
			_fail("N-70: tap %d on the locked card shows '%s', want '%s'" % [i + 1, note, reason])
		if not str(_flow.get("confirm_id")).is_empty():
			_fail("N-70: tap on the locked card armed a confirm (%s)" % _flow.get("confirm_id"))
	if bool(_gs.call("owns_cosmetic", LOCKED_DECOR)) or int(_gs.get("wallet_coins")) != coins:
		_fail("N-70: locked decor bought or coins spent (%d → %d)" % [coins, _gs.get("wallet_coins")])
	# pop-up: cijeli razlog na dugmetu pune širine, tap kaže isto
	await _scroll_to(lc)
	await _tap(lc.get("window") as Control)
	await _wait_sheet(true)
	var s := _sheet()
	var holder := s.get("holder") as Node
	var btn := holder.call("get_buy_button") as Control
	if str(s.get("item_id")) != LOCKED_DECOR or str(holder.call("get_state")) != str(_UV2["LOCKED_STATE"]):
		_fail("N-70: pop-up %s state %s, want locked" % [s.get("item_id"), holder.call("get_state")])
	elif str(btn.get("owned_label")) != reason:
		_fail("N-70: pop-up button '%s', want '%s'" % [btn.get("owned_label"), reason])
	await _tap(btn)
	await _wait(0.3)
	# pop-up: razlog već piše na dugmetu — tap samo drhti, bez oblačića preko teksta pop-upa
	if not str(_flow.call("need_text")).is_empty() or bool(_gs.call("owns_cosmetic", LOCKED_DECOR)):
		_fail("N-70: pop-up tap shows a bubble '%s' (owned %s)" % [_flow.call("need_text"), _gs.call("owns_cosmetic", LOCKED_DECOR)])
	if not str(_flow.get("confirm_id")).is_empty():
		_fail("N-70: pop-up tap armed a confirm (%s)" % _flow.get("confirm_id"))
	await _tap(s.get("close_button") as Control)
	await _wait_sheet(false)
	# sezona otključana → cijena
	var dom: Object = _gs.get("seasons_domain")
	var unl: Array[String] = (dom.get("unlocked") as Array[String]).duplicate()
	unl.append(LOCKED_SEASON)
	dom.set("unlocked", unl)
	_shop.call("refresh_shop")
	await _frames(2)
	if _state(LOCKED_DECOR) != str(_UV2["COINS_BUY"]):
		_fail("N-70: after unlocking %s the card state is %s, want the price" % [LOCKED_SEASON, _state(LOCKED_DECOR)])
	print("N-70 %s: '%s' on the card, '%s' on tap; after the unlock: %s" % [
		LOCKED_DECOR, card_label, reason, _state(LOCKED_DECOR)])


# --- 1–2: uključi dva, isključi jedan ---


func _check_two_on_one_off() -> void:
	for iid in [A, B, C]:
		_expect_card(iid, false, "start")
	await _tap_switch(A)
	_expect([A], "switch A on")
	await _tap_switch(B)
	_expect([A, B], "switch B on")
	_expect_card(A, true, "A and B on")
	_expect_card(B, true, "A and B on")
	_expect_card(C, false, "A and B on")
	await _tap_switch(A)
	_expect([B], "switch A off")
	_expect_card(A, false, "A off")
	_expect_card(B, true, "A off")
	var toast := str((_flow.get("toast") as Object).call("get_text"))
	if toast.find(CosmeticCatalog.get_title(A)) < 0:
		_fail("switch A off: toast '%s' should name %s" % [toast, CosmeticCatalog.get_title(A)])


# --- 3: kupovina uključi uz ostale (T4) ---


func _check_buy_keeps_others() -> void:
	var c := _card(D)
	if c == null:
		_fail("buy: no card for %s" % D)
		return
	var before := int(_gs.get("wallet_coins"))
	await _scroll_to(c)
	await _tap(c.get("buy") as Control)
	await _wait(0.2)
	await _tap(c.get("buy") as Control)
	await _wait(1.0)
	if not bool(_gs.call("owns_cosmetic", D)):
		_fail("buy: two taps on the price should buy %s" % D)
		return
	if int(_gs.get("wallet_coins")) != before - CosmeticCatalog.get_coin_cost(D):
		_fail("buy: coins %d, want %d" % [_gs.get("wallet_coins"), before - CosmeticCatalog.get_coin_cost(D)])
	_expect([B, D], "buy D")
	_expect_card(D, true, "buy D")
	_expect_card(B, true, "buy D")


# --- 4: pop-up ---


func _check_sheet_switch() -> void:
	var c := _card(B)
	await _scroll_to(c)
	await _tap(c.get("window") as Control)
	await _wait_sheet(true)
	var s := _sheet()
	if str(s.get("item_id")) != B:
		_fail("sheet: window tap should open %s, got %s" % [B, s.get("item_id")])
		return
	var holder := s.get("holder") as Node
	var btn := holder.call("get_buy_button") as Control
	if str(holder.call("get_state")) != str(_UV2["SWITCH_ON_STATE"]):
		_fail("sheet: %s should show the switch on, state %s" % [B, holder.call("get_state")])
	if (holder.call("get_take_off_button") as Control).visible:
		_fail("sheet: a trail decor has one switch, no Take off button")
	if str(btn.get("size_key")) != str(_UL["SHEET_BUTTON_KEY"]):
		_fail("sheet: switch should be full width (%s), got %s" % [_UL["SHEET_BUTTON_KEY"], btn.get("size_key")])
	await _tap(btn)
	await _wait(0.4)
	_expect([D], "sheet switch B off")
	if str(holder.call("get_state")) != str(_UV2["SWITCH_OFF_STATE"]):
		_fail("sheet: after the tap the switch should be off, state %s" % holder.call("get_state"))
	await _tap(s.get("close_button") as Control)
	await _wait_sheet(false)
	_expect_card(B, false, "after sheet")
	_expect_card(D, true, "after sheet")


# --- 5: drugi slot ne gasi ukrase (N-71) ---


func _check_other_slot_keeps_trails() -> void:
	var rail := _looks.call("get_rail") as Control
	await _tap(rail.call("get_pill", "pip_skin") as Control)
	await _wait(0.6)
	var c := _card(PIP)
	if c == null:
		_fail("pip: no card for %s" % PIP)
		return
	await _scroll_to(c)
	await _tap(c.get("buy") as Control)
	await _wait(0.4)
	if str(_gs.call("get_equipped_cosmetic", "pip_skin")) != PIP:
		_fail("pip: Wear should put %s on Pip" % PIP)
	_expect([D], "wear a Pip skin")


# --- 6: save ---


func _check_save_round_trip() -> void:
	var cos: Object = _gs.get("cosmetics")
	var d: Dictionary = cos.call("to_save_dict")
	var fresh: Object = (cos.get_script() as GDScript).new(_gs)
	fresh.call("apply_from_save", d)
	var got := Array(fresh.call("enabled_trail_ids"))
	if got != [D]:
		_fail("save: enabled after reload %s, want %s" % [got, [D]])
