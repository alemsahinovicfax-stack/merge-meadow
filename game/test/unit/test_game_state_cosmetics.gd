## Ormar (design_handoff_wardrobe): Cosmetics.apply_wardrobe / unequip / "new".
## Save format se ne mijenja — Default = nema ključa u equipped_cosmetics.
extends "res://test/unit/game_state_test_base.gd"

var _owned_before: Dictionary
var _equipped_before: Dictionary
var _seen_before: int
var _looks_before: int
var _signals: Array = []


func before_each() -> void:
	super.before_each()
	_owned_before = _gs.cosmetics.owned.duplicate()
	_equipped_before = _gs.cosmetics.equipped.duplicate()
	_seen_before = _gs.cosmetics.wardrobe_seen
	_looks_before = _gs.cosmetics.looks_seen
	_gs.cosmetics.owned = {"pip_blossom": true, "meadow_sunset": true}
	_gs.cosmetics.equipped = {}
	_signals = []
	_gs.cosmetics_changed.connect(_on_changed)


func after_each() -> void:
	_gs.cosmetics_changed.disconnect(_on_changed)
	_gs.cosmetics.owned = _owned_before
	_gs.cosmetics.equipped = _equipped_before
	_gs.cosmetics.wardrobe_seen = _seen_before
	_gs.cosmetics.looks_seen = _looks_before
	CosmeticCatalog.reload()
	super.after_each()


func _on_changed(slots: Array) -> void:
	_signals.append(slots)


func test_apply_wardrobe_changes_slots_and_emits_once() -> void:
	var changed: Array = _gs.apply_wardrobe({"pip_skin": "pip_blossom", "meadow_bg": "meadow_sunset"})
	assert_eq(changed.size(), 2, "both slots changed")
	assert_eq(_gs.get_equipped_cosmetic("pip_skin"), "pip_blossom")
	assert_eq(_signals.size(), 1, "one cosmetics_changed for the whole wardrobe")


func test_apply_wardrobe_default_erases_key() -> void:
	_gs.cosmetics.equipped = {"pip_skin": "pip_blossom"}
	var changed: Array = _gs.apply_wardrobe({})
	assert_eq(changed, ["pip_skin"], "only pip_skin changed")
	assert_false(_gs.cosmetics.equipped.has("pip_skin"), "Default = missing key")


func test_apply_wardrobe_ignores_unowned_and_wrong_slot() -> void:
	var changed: Array = _gs.apply_wardrobe({"pip_skin": "pip_sky", "meadow_bg": "pip_blossom"})
	assert_eq(changed.size(), 0, "nothing the player does not own, nothing in the wrong slot")
	assert_eq(_signals.size(), 0, "no signal when nothing changed")


func test_unequip_returns_to_default() -> void:
	_gs.cosmetics.equipped = {"meadow_bg": "meadow_sunset"}
	assert_true(_gs.unequip_cosmetic("meadow_bg"))
	assert_eq(_gs.get_equipped_cosmetic("meadow_bg"), "")
	assert_false(_gs.unequip_cosmetic("meadow_bg"), "second unequip is a no-op")


func test_new_flag_follows_catalog_version() -> void:
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CosmeticCatalog.PATH))
	cat["catalog_version"] = 2
	for it in cat["items"]:
		if it["id"] == "pip_blossom":
			it["new_since"] = 2
	CosmeticCatalog.load_from_dict(cat)
	_gs.cosmetics.wardrobe_seen = 1
	assert_true(_gs.cosmetics.is_new("pip_blossom"))
	assert_true(_gs.cosmetics.has_new())
	_gs.cosmetics.mark_wardrobe_seen()
	assert_false(_gs.cosmetics.has_new(), "seen after the wardrobe closes")


func test_save_keeps_old_format() -> void:
	_gs.cosmetics.equipped = {"pip_skin": "pip_blossom"}
	var d: Dictionary = _gs.cosmetics.to_save_dict()
	assert_eq(d["owned_cosmetics"], {"pip_blossom": true, "meadow_sunset": true})
	assert_eq(d["equipped_cosmetics"], {"pip_skin": "pip_blossom"})


# --- Build 24 · kozmetika paket 2: NEW u Shopu (looks_seen) i analitika kupovine ---


class _FakeOwner:
	extends RefCounted
	var coins: int = 100000
	var saves: int = 0
	var notes: Array = []

	func _try_spend_coins(amount: int, _sink: String = "") -> bool:
		if coins < amount:
			return false
		coins -= amount
		return true

	func save_player_save() -> void:
		saves += 1

	func note_analytics(kind: String, data: Dictionary) -> void:
		notes.append([kind, data])


func test_looks_seen_is_saved_and_optional() -> void:
	_gs.cosmetics.looks_seen = 2
	assert_eq(_gs.cosmetics.to_save_dict()["looks_seen"], 2)
	_gs.cosmetics.apply_from_save({"owned_cosmetics": {}, "equipped_cosmetics": {}})
	assert_eq(_gs.cosmetics.looks_seen, 0, "old save without the key = never visited Looks")
	_gs.cosmetics.apply_from_save({"looks_seen": 2})
	assert_eq(_gs.cosmetics.looks_seen, 2)


func test_pack_2_is_new_in_shop_until_looks_is_seen() -> void:
	_gs.cosmetics.looks_seen = 1
	assert_true(_gs.cosmetics.is_new_in_shop("pip_frost"), "new and not owned")
	assert_false(_gs.cosmetics.is_new_in_shop("pip_blossom"), "old look is never new")
	assert_false(_gs.cosmetics.is_new_in_shop("pip_knight"), "real-money look is not a Shop NEW")
	_gs.cosmetics.owned["pip_frost"] = true
	assert_false(_gs.cosmetics.is_new_in_shop("pip_frost"), "bought = not NEW")
	assert_true(_gs.cosmetics.has_new_in_shop(), "other pack 2 looks are still new")
	assert_true(_gs.cosmetics.mark_looks_seen(), "first Looks visit writes the version")
	assert_eq(_gs.cosmetics.looks_seen, CosmeticCatalog.catalog_version())
	assert_false(_gs.cosmetics.has_new_in_shop(), "nothing new after Looks")
	assert_false(_gs.cosmetics.mark_looks_seen(), "second visit changes nothing")


func test_new_in_shop_does_not_light_the_wardrobe() -> void:
	_gs.cosmetics.wardrobe_seen = 1
	_gs.cosmetics.looks_seen = 1
	assert_false(_gs.cosmetics.has_new(), "wardrobe NEW is only for looks you own")


func test_buy_notes_look_buy_for_analytics() -> void:
	var owner := _FakeOwner.new()
	var cos := Cosmetics.new(owner)
	var msg := cos.buy_with_coins("pip_honey")
	assert_eq(msg, "Purchased Honey Pip!")
	assert_eq(owner.coins, 100000 - 3000, "coins only")
	assert_eq(owner.notes, [["look_buy", {"it": "pip_honey", "c": 3000}]], "one purchase note")
	cos.buy_with_coins("pip_honey")
	assert_eq(owner.notes.size(), 1, "wearing an owned look is not a purchase")


func test_buy_without_analytics_owner_still_works() -> void:
	var wallet_before: int = _gs.wallet_coins
	_gs.wallet_coins = 5000
	_gs.cosmetics.owned = {}
	var msg: String = _gs.cosmetics.buy_with_coins("meadow_mint")
	var wallet_after: int = _gs.wallet_coins
	_gs.wallet_coins = wallet_before
	assert_eq(msg, "Purchased Mint Morning!")
	assert_eq(wallet_after, 5000 - 1200)
	assert_true(_gs.owns_cosmetic("meadow_mint"))
	assert_eq(_gs.get_equipped_cosmetic("meadow_bg"), "meadow_mint", "bought look is worn")
