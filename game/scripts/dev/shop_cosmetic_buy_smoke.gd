extends SceneTree

## Shop › Looks v3 (U2-a): coin kupovina u dva tapa na ISTOM dugmetu (coins.buy → coins.confirm →
## kupljeno), 3 s bez tapa vraća nazad, nema dovoljno coina → coins.short (tap ne troši ništa).
## Poslije kupovine „Wear" (spec § 3: igrač bira kad obući; Pip nosi ono što je nosio), kartica
## `#FFF6D6`; Wear → „✓ Wearing"; stanje isto kao u Ormaru.

var _backup := ""


## `-s` test se kompajlira prije autoloada: UiShopV2 (GameState / IAPManager) učitava se tek u _run().
var _V2: GDScript
var _UCP: GDScript

func _initialize() -> void:
	call_deferred("_run")


func _gs() -> Node:
	return get_root().get_node_or_null("GameState")


func _fail(msg: String) -> void:
	push_error("shop_cosmetic_buy_smoke: %s" % msg)
	CampSmokeUtil.restore_save(self, _backup)
	quit(1)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_V2 = load("res://scripts/visual/ui_shop_v2.gd") as GDScript
	_UCP = load("res://scripts/visual/ui_coin_price.gd") as GDScript
	_backup = CampSmokeUtil.backup_save()
	var err := change_scene_to_file("res://scenes/ui/shop_screen.tscn")
	if err != OK:
		_fail("shop load failed %d" % err)
		return
	await _frames(20)
	var shop := current_scene as Control
	var gs := _gs()
	if shop == null or gs == null:
		_fail("shop/GameState missing")
		return
	# Dovoljno za Sunset Meadow, a poslije kupovine premalo za Pip Blossom (cosmetics.json).
	var price := CosmeticCatalog.get_coin_cost("meadow_sunset")
	var start := price * 2
	gs.set("wallet_coins", start)
	var cosmetics: Object = gs.get("cosmetics")
	cosmetics.set("owned", {})
	cosmetics.set("equipped", {})
	shop.call("refresh_shop")
	await _frames(4)

	var card: Node = shop.call("get_cosmetic_card", "meadow_sunset")
	if card == null:
		_fail("meadow_sunset card missing")
		return
	var btn: Node = card.call("get_buy_button")
	if str(card.call("get_state")) != "coins.buy" or str(btn.get("price")) != UiChrome.format_count(price):
		_fail("expected coins.buy %d, got %s %s" % [price, card.call("get_state"), btn.get("price")])
		return

	# Prvi tap: potvrda na istom dugmetu, coini netaknuti.
	btn.emit_signal("clicked")
	await _frames(3)
	if str(shop.call("get_confirm_id")) != "meadow_sunset" or str(card.call("get_state")) != "coins.confirm":
		_fail("first tap should arm the confirm state")
		return
	if int(gs.get("wallet_coins")) != start:
		_fail("first tap must not spend coins")
		return
	# 3 s bez tapa → nazad na coins.buy.
	await create_timer(3.3).timeout
	if str(card.call("get_state")) != "coins.buy":
		_fail("confirm should time out back to coins.buy")
		return

	# Dva tapa: kupi (ne obuče — dugme kaže Wear).
	btn.emit_signal("clicked")
	await _frames(2)
	btn.emit_signal("clicked")
	await _frames(4)
	if int(gs.get("wallet_coins")) != start - price:
		_fail("wallet expected %d got %s" % [start - price, str(gs.get("wallet_coins"))])
		return
	if not bool(gs.call("owns_cosmetic", "meadow_sunset")):
		_fail("meadow_sunset should be owned")
		return
	if not str(gs.call("get_equipped_cosmetic", "meadow_bg")).is_empty():
		_fail("buying should not change what the meadow wears (spec: Wear after purchase)")
		return
	if str(card.call("get_state")) != _V2.WEAR_STATE or bool(card.call("is_worn")):
		_fail("card should offer Wear after purchase, got %s" % str(card.call("get_state")))
		return
	if not bool(card.get("yours")):
		_fail("bought card should use the yours fill")
		return

	# Nema dovoljno coina: coins.short, tap ne troši i ne potvrđuje.
	var sky: Node = shop.call("get_cosmetic_card", "pip_blossom")
	if str(sky.call("get_state")) != "coins.short":
		_fail("pip_blossom with %d coins should be coins.short, got %s" % [start - price, str(sky.call("get_state"))])
		return
	var short_btn: Node = sky.call("get_buy_button")
	short_btn.emit_signal("short_tapped")
	await _frames(3)
	if int(gs.get("wallet_coins")) != start - price or str(shop.call("get_confirm_id")) != "":
		_fail("short tap must not spend or arm confirm")
		return

	# Wear na kartici → nošeno, „✓ Wearing".
	await create_timer(float(_UCP.T_BUYING) + 0.1).timeout
	btn.emit_signal("clicked")
	await _frames(3)
	if str(gs.call("get_equipped_cosmetic", "meadow_bg")) != "meadow_sunset":
		_fail("Wear should put Sunset on the meadow")
		return
	if str(card.call("get_state")) != _V2.WEARING_STATE or not bool(card.call("is_worn")) or str(btn.get("owned_label")) != _V2.S_WEARING:
		_fail("card should show Wearing after Wear, got %s" % str(card.call("get_state")))
		return

	# Ormar skine (Default) → Shop opet nudi Wear.
	gs.call("apply_wardrobe", {"meadow_bg": ""})
	shop.call("refresh_shop")
	await _frames(3)
	if bool(card.call("is_worn")) or str(card.call("get_state")) != _V2.WEAR_STATE:
		_fail("after Default in the Wardrobe the Shop should offer Wear")
		return
	CampSmokeUtil.restore_save(self, _backup)
	print("shop_cosmetic_buy_smoke OK")
	quit(0)
