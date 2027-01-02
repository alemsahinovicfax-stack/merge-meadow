extends SceneTree

## v1 samo s reklamama (2026-10-26): kupovina za coine u UI-u — dva tapa svuda; bez dovoljno coina
## „Need N more coins" i ništa se ne daje.
##  1. Shop · Seasons: coins.buy → ✓ potvrda → kupljeno (▶ Play), wallet umanjen tačno za cijenu;
##  2. Shop · Boosters: Merge Hint → Yours; Loot Burst dva puta → toast „+5 …", ★3 +10;
##  3. Shop · Looks: Sir Pip → Wearing; short tap (i na običnom izgledu) → pilula „Need N more
##     coins", bez potvrde i bez trošenja; pilula nestane kad coina ima dovoljno;
##  4. Home · Premium: prvi tap = potvrda, drugi = kupljeno + toast „Yours"; bez coina toast;
##  5. Camp kartica plaćene sezone: price → confirm → burst; bez coina short + toast.
## Prekidač ide kroz MonetizationConfig.iap_override = 0 (konstanta ostaje netaknuta).
## Build 23 (#115): kratki znaci (toast 1,4–2 s, „burst" 0,87 s, pilula „Need…" 1,6 s) se gledaju
## odmah poslije kupovine / tapa — STANJE (kupljeno, tekst postavljen), ne „3–4 frejma".

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
## Shop kartice samo kroz sonde (U0a, plan-ugradnje § 5.3): paket koji mijenja tab mijenja svoju sondu.
const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")
const SeasonsProbe := preload("res://scripts/dev/shop_probes/seasons_probe.gd")
const LooksProbe := preload("res://scripts/dev/shop_probes/looks_probe.gd")
const BoostersProbe := preload("res://scripts/dev/shop_probes/boosters_probe.gd")
const MOONLIT := "season_pack_moonlit_warren"
const CORAL := "season_pack_coral_tide"
const STARFALL := "season_pack_starfall_glade"
const KNIGHT := "pip_knight"
const NEED := "Need %s more coins"

var _backup := ""
var _failed := false
var _gs: Node
var _iap: Node


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("coin_offers_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _price(sku: String) -> int:
	return int(_iap.call("get_coin_price", sku))


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	_iap = get_root().get_node("IAPManager")
	MonetizationConfig.iap_override = 0
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_reset()
	await _check_shop()
	if not _failed:
		await _check_home()
	if not _failed:
		await _check_camp()
	MonetizationConfig.iap_override = -1
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("coin_offers_smoke OK")
	quit(0)


## Igrač bez ijedne stvari koja se prodavala pravim novcem, na prvoj sezoni.
func _reset() -> void:
	_gs.call("reset_seasons_to_s1")
	_gs.call("clear_owned_paid_seasons")
	_gs.call("revoke_iap_cosmetics")
	_gs.set("merge_hint_owned", false)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {})
	cos.set("equipped", {})


func _tap(btn: Node, frames: int = 3) -> void:
	btn.emit_signal("clicked")
	await _frames(frames)


# --- 1–3 Shop ---

func _check_shop() -> void:
	if change_scene_to_file("res://scenes/ui/shop_screen.tscn") != OK:
		_fail("shop scene failed")
		return
	await _frames(20)
	var shop := current_scene as Control
	# Sezona: dva tapa.
	var price := _price(MOONLIT)
	_gs.set("wallet_coins", price + 5)
	ShopProbe.refresh(shop)
	await _frames(3)
	if SeasonsProbe.card(shop, MOONLIT) == null:
		_fail("Moonlit Warren card missing")
		return
	if SeasonsProbe.state(shop, MOONLIT) != "coins.buy" or SeasonsProbe.price_text(shop, MOONLIT) != UiChrome.format_count(price):
		_fail("Moonlit should be coins.buy %d, got %s %s" % [price, SeasonsProbe.state(shop, MOONLIT), SeasonsProbe.price_text(shop, MOONLIT)])
		return
	SeasonsProbe.tap_buy(shop, MOONLIT)
	await _frames(3)
	if SeasonsProbe.state(shop, MOONLIT) != "coins.confirm" or int(_gs.get("wallet_coins")) != price + 5:
		_fail("first tap should only arm the confirm (%s)" % SeasonsProbe.state(shop, MOONLIT))
		return
	SeasonsProbe.tap_buy(shop, MOONLIT)
	await _frames(4)
	if not (_gs.get("owned_paid_seasons") as Array).has("moonlit_warren"):
		_fail("second tap should buy Moonlit Warren")
		return
	if int(_gs.get("wallet_coins")) != 5 or SeasonsProbe.state(shop, MOONLIT) != "play":
		_fail("after buying: wallet 5 and ▶ Play, got %d %s" % [int(_gs.get("wallet_coins")), SeasonsProbe.state(shop, MOONLIT)])
		return
	# Merge Hint.
	_gs.set("wallet_coins", _price("booster_merge_hint"))
	ShopProbe.refresh(shop)
	await _frames(3)
	BoostersProbe.tap_buy(shop, "merge_hint")
	await _frames(3)
	BoostersProbe.tap_buy(shop, "merge_hint")
	await _frames(4)
	if not bool(_gs.get("merge_hint_owned")) or BoostersProbe.state(shop, "merge_hint") != "owned" or int(_gs.get("wallet_coins")) != 0:
		_fail("Merge Hint should be owned for its coin price (%s)" % BoostersProbe.state(shop, "merge_hint"))
		return
	# Loot Burst dva puta (cilj = sljedeća besplatna sezona).
	_gs.call("reset_seasons_to_s1")
	var target: Dictionary = _gs.call("get_loot_burst_target")
	var flower := str(target.get("flower", ""))
	var stash_before := int((_gs.get("garden_crystal_stash") as Dictionary).get(flower, 0))
	_gs.set("wallet_coins", _price("booster_loot_burst") * 2)
	ShopProbe.refresh(shop)
	await _frames(3)
	if not BoostersProbe.is_shown(shop, "loot_burst"):
		_fail("Loot Burst card should be offered while a free season is locked")
		return
	for i in 2:
		BoostersProbe.tap_buy(shop, "loot_burst")
		await _frames(3)
		BoostersProbe.tap_buy(shop, "loot_burst")
		if i == 0:
			await _frames(4)
	await SmokeWait.until(func() -> bool:
		return int((_gs.get("garden_crystal_stash") as Dictionary).get(flower, 0)) == stash_before + 2 * MonetizationConfig.LOOT_BURST_STAR3, 5.0)
	var stash_after := int((_gs.get("garden_crystal_stash") as Dictionary).get(flower, 0))
	if stash_after != stash_before + 2 * MonetizationConfig.LOOT_BURST_STAR3 or int(_gs.get("wallet_coins")) != 0:
		_fail("two Loot Bursts should add %d ★3 (%d → %d)" % [2 * MonetizationConfig.LOOT_BURST_STAR3, stash_before, stash_after])
		return
	await SmokeWait.until(func() -> bool:
		return ShopProbe.toast_text(shop).begins_with("+%d" % MonetizationConfig.LOOT_BURST_STAR3), 3.0)
	if not ShopProbe.toast_text(shop).begins_with("+%d" % MonetizationConfig.LOOT_BURST_STAR3):
		_fail("Loot Burst toast missing (%s)" % ShopProbe.toast_text(shop))
	# Sir Pip.
	_gs.set("wallet_coins", _price(KNIGHT))
	ShopProbe.select_tab(shop, "looks", false)
	ShopProbe.refresh(shop)
	await _frames(3)
	if LooksProbe.premium_card(shop, KNIGHT) == null:
		_fail("Sir Pip card missing in Looks")
		return
	LooksProbe.tap_buy(shop, KNIGHT)
	await _frames(3)
	LooksProbe.tap_buy(shop, KNIGHT)
	await _frames(4)
	if not bool(_gs.call("owns_cosmetic", KNIGHT)) or not LooksProbe.is_worn(shop, KNIGHT):
		_fail("Sir Pip should be bought and worn")
		return
	# Premalo coina: drhtaj + pilula, ništa dato.
	_gs.set("wallet_coins", 10)
	ShopProbe.select_tab(shop, "seasons", false)
	ShopProbe.refresh(shop)
	await _frames(3)
	if SeasonsProbe.state(shop, CORAL) != "coins.short":
		_fail("Coral with 10 coins should be coins.short, got %s" % SeasonsProbe.state(shop, CORAL))
		return
	SeasonsProbe.tap_short(shop, CORAL)
	var want := NEED % UiChrome.format_count(_price(CORAL) - 10)
	await SmokeWait.until(func() -> bool: return ShopProbe.need_text(shop) == want, 3.0)
	if ShopProbe.need_text(shop) != want:
		_fail("short tap should show '%s', got '%s'" % [want, ShopProbe.need_text(shop)])
	if ShopProbe.confirm_id(shop) != "" or int(_gs.get("wallet_coins")) != 10 \
			or (_gs.get("owned_paid_seasons") as Array).has("coral_tide"):
		_fail("short tap must not arm, spend or grant")
	LooksProbe.tap_short(shop, "pip_blossom")
	var want_b := NEED % UiChrome.format_count(CosmeticCatalog.get_coin_cost("pip_blossom") - 10)
	await SmokeWait.until(func() -> bool: return ShopProbe.need_text(shop) == want_b, 3.0)
	if ShopProbe.need_text(shop) != want_b:
		_fail("Looks short tap should show the same bubble, got '%s'" % ShopProbe.need_text(shop))
	_gs.set("wallet_coins", _price(CORAL))
	ShopProbe.refresh(shop)
	await _frames(3)
	if not ShopProbe.need_text(shop).is_empty() or SeasonsProbe.state(shop, CORAL) != "coins.buy":
		_fail("bubble should clear once the coins are there")


# --- 4 Home ---

func _check_home() -> void:
	_reset()
	if change_scene_to_file("res://scenes/ui/season_stage.tscn") != OK:
		_fail("season stage scene failed")
		return
	await _frames(12)
	var stage := current_scene
	var id := "coral_tide"
	var price := _price(CORAL)
	_gs.set("wallet_coins", price + 3)
	stage.call("refresh")
	stage.call("show_season", id, false)
	await _frames(3)
	if str(stage.call("card_status", id)) != "buy":
		_fail("Coral card on Home should be buy, got %s" % stage.call("card_status", id))
		return
	var content: Node = stage.call("get_card_content")
	var data: Dictionary = content.get("data")
	if int(data.get("coin_price", 0)) != price or bool(data.get("confirm", false)):
		_fail("Home card data should carry the coin price (%s)" % str(data))
		return
	stage.call("press_part", "buy")
	await _frames(3)
	data = content.get("data")
	if not bool(data.get("confirm", false)) or int(_gs.get("wallet_coins")) != price + 3:
		_fail("first tap on Home should only arm the confirm")
		return
	stage.call("press_part", "buy")
	await SmokeWait.until(func() -> bool: return (_gs.get("owned_paid_seasons") as Array).has(id), 5.0)
	if not (_gs.get("owned_paid_seasons") as Array).has(id) or int(_gs.get("wallet_coins")) != 3:
		_fail("second tap on Home should buy Coral for %d" % price)
		return
	await SmokeWait.until(func() -> bool: return str(stage.call("get_toast_text")) == "Yours", 3.0)
	if str(stage.call("get_toast_text")) != "Yours":
		_fail("Home should say Yours, got '%s'" % stage.call("get_toast_text"))
	_gs.set("wallet_coins", 3)
	stage.call("show_season", "starfall_glade", false)
	await _frames(3)
	stage.call("press_part", "buy")
	var want := NEED % UiChrome.format_count(_price(STARFALL) - 3)
	await SmokeWait.until(func() -> bool: return str(stage.call("get_need_text")) == want, 3.0)
	if str(stage.call("get_need_text")) != want:
		_fail("Home without coins should show '%s', got '%s'" % [want, stage.call("get_need_text")])
	if (_gs.get("owned_paid_seasons") as Array).has("starfall_glade") or bool((content.get("data") as Dictionary).get("confirm", false)):
		_fail("Home without coins must not buy or arm")


# --- 5 Camp ---

func _check_camp() -> void:
	_reset()
	var unlocked: Array = _gs.get("unlocked_seasons")
	for def in SeasonCatalog.free_defs_sorted():
		if not unlocked.has(def.id):
			unlocked.append(def.id)
	_gs.set("unlocked_seasons", unlocked)
	var price := _price(MOONLIT)
	_gs.set("wallet_coins", price + 1)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return
	await _frames(2)
	# Stanje, ne vrijeme (#115): hub i stranica Kampa se čekaju (pod opterećenjem 20+ s).
	if await SmokeWait.hub_page(MetaHubPages.MAIN) == null:
		_fail("hub never loaded")
		return
	var hub: Node = get_nodes_in_group("meta_hub")[0]
	hub.call("go_to_page", MetaHubPages.CAMP, false)
	var camp: Node = await SmokeWait.hub_page(MetaHubPages.CAMP, 60.0)
	if camp == null:
		_fail("Camp page never loaded")
		return
	await _frames(12)
	var card: Control = camp.get_node("%SeasonLinkCard")
	var btn: Node = camp.get_node("%SeasonLinkUnlock")
	camp.call("refresh_for_meta_hub")
	await _frames(4)
	if not card.visible or not bool(card.call("is_paid")) or str(card.call("get_season_id")) != "moonlit_warren":
		_fail("Camp card should offer Moonlit Warren for coins")
		return
	if str(card.call("get_paid_button_state")) != "price" or str(card.call("get_price_text")) != UiChrome.format_count(price):
		_fail("Camp button should read %d, got %s / %s" % [price, card.call("get_paid_button_state"), card.call("get_price_text")])
		return
	await _tap(btn)
	if str(card.call("get_paid_button_state")) != "confirm" or int(_gs.get("wallet_coins")) != price + 1:
		_fail("first tap in Camp should only arm the confirm")
		return
	await _tap(btn, 0)
	await SmokeWait.until(func() -> bool: return (_gs.get("owned_paid_seasons") as Array).has("moonlit_warren"), 5.0)
	if not (_gs.get("owned_paid_seasons") as Array).has("moonlit_warren") or int(_gs.get("wallet_coins")) != 1:
		_fail("second tap in Camp should buy Moonlit Warren")
		return
	if str(card.call("get_paid_button_state")) != "burst":
		_fail("Camp should play the unlock burst, got %s" % card.call("get_paid_button_state"))
	await create_timer(2.0).timeout
	camp.call("refresh_for_meta_hub")
	await _frames(4)
	_gs.set("wallet_coins", 0)
	card.call("refresh")
	await _frames(2)
	if str(card.call("get_paid_button_state")) != "short":
		_fail("Camp without coins should be short, got %s" % card.call("get_paid_button_state"))
		return
	var next_def: SeasonDef = SeasonCatalog.get_def(str(card.call("get_season_id")))
	await _tap(btn, 0)
	var want := NEED % UiChrome.format_count(_price(next_def.iap_product_id))
	await SmokeWait.until(func() -> bool: return str(card.call("get_need_text")) == want, 3.0)
	if str(card.call("get_need_text")) != want:
		_fail("Camp without coins should show '%s', got '%s'" % [want, card.call("get_need_text")])
	if (_gs.get("owned_paid_seasons") as Array).has(str(card.call("get_season_id"))):
		_fail("Camp without coins must not buy")
