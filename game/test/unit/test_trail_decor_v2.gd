## Trail v2 (docs/06-production/sljedeci-build/trail-ukrasi-v2.md): više uključenih ukrasa, vreća bez
## ponavljanja, filter sezone, migracija savea, povrat izbačenih ukrasa tačno jednom, API za UI.
extends "res://test/unit/game_state_test_base.gd"

const A := "trail_flower_arch"
const B := "trail_windmill"
const C := "trail_crystal_post"
const SCARE := "trail_scarecrow"     # Country Bloom
const ICE := "trail_iceberg"         # Frost Orchard
const MUSH := "trail_mushroom_ring"  # izbačen
const BUNT := "trail_bunting"        # izbačen

var _snap: Dictionary = {}
var _wallet: int = 0
var _unlocked: Array[String] = []
var _owned_paid: Array[String] = []
var _rm_before: bool = false
var _lh_before: bool = false
var _signals: Array = []


func before_each() -> void:
	super.before_each()
	CosmeticCatalog.reload()
	_snap = _gs.cosmetics.to_save_dict()
	_wallet = int(_gs.wallet_coins)
	_unlocked = _gs.seasons_domain.unlocked.duplicate()
	_owned_paid = _gs.seasons_domain.owned_paid.duplicate()
	_rm_before = bool(_gs.reduce_motion)
	_lh_before = bool(_gs.left_handed)
	_signals = []
	_gs.trail_enabled_changed.connect(_on_trail)
	_load({})


func after_each() -> void:
	_gs.trail_enabled_changed.disconnect(_on_trail)
	_gs.cosmetics.apply_from_save(_snap)
	_gs.wallet_coins = _wallet
	_gs.seasons_domain.unlocked = _unlocked
	_gs.seasons_domain.owned_paid = _owned_paid
	_gs.reduce_motion = _rm_before
	_gs.left_handed = _lh_before
	CosmeticCatalog.reload()
	super.after_each()


func _on_trail(ids: Array) -> void:
	var plain: Array = []
	for iid in ids:
		plain.append(str(iid))
	_signals.append(plain)


func _load(data: Dictionary) -> void:
	_gs.cosmetics.apply_from_save(data)


func _own(ids: Array) -> void:
	for iid in ids:
		_gs.cosmetics.owned[str(iid)] = true


# ── Vreća (TrailDecorBag) ─────────────────────────────────────────────────────

func test_bag_brings_each_once_per_round_and_never_twice_in_a_row() -> void:
	var ids := [A, B, C, SCARE]
	var repeats := 0
	var bad_rounds := 0
	for seed in [1, 2, 3, 99, 2026]:
		var bag := TrailDecorBag.new(ids, seed)
		var prev := ""
		for _round in 60:
			var seen := {}
			for _i in ids.size():
				var got := bag.next()
				if got == prev:
					repeats += 1
				prev = got
				seen[got] = true
			if seen.size() != ids.size():
				bad_rounds += 1
	assert_eq(repeats, 0, "the same decor never comes twice in a row, also across bags")
	assert_eq(bad_rounds, 0, "every bag holds each decor exactly once")


func test_bag_two_decors_alternate() -> void:
	var bag := TrailDecorBag.new([A, B], 5)
	var prev := bag.next()
	var repeats := 0
	for _i in 200:
		var got := bag.next()
		if got == prev:
			repeats += 1
		prev = got
	assert_eq(repeats, 0, "two decors simply alternate")


func test_bag_is_repeatable_with_a_seed() -> void:
	var a := TrailDecorBag.new([A, B, C, SCARE], 42)
	var b := TrailDecorBag.new([A, B, C, SCARE], 42)
	var c := TrailDecorBag.new([A, B, C, SCARE], 43)
	var sa: Array = []
	var sb: Array = []
	var sc: Array = []
	for _i in 40:
		sa.append(a.next())
		sb.append(b.next())
		sc.append(c.next())
	assert_eq(sa, sb, "same seed, same order")
	assert_ne(sa, sc, "another seed, another order")


func test_bag_order_is_random() -> void:
	var first := {}
	for seed in 400:
		var got := TrailDecorBag.new([A, B, C, SCARE], seed).next()
		first[got] = int(first.get(got, 0)) + 1
	for iid in [A, B, C, SCARE]:
		assert_between(int(first.get(iid, 0)), 60, 140, "%s opens the run about a quarter of the time" % iid)


func test_bag_one_or_none() -> void:
	var one := TrailDecorBag.new([A, A, ""], 1)
	assert_eq(one.size(), 1, "duplicates and empty ids drop out")
	for _i in 5:
		assert_eq(one.next(), A, "one decor = always that one")
	assert_eq(TrailDecorBag.new([], 1).next(), "", "no decor = nothing")


# ── Filter sezone ─────────────────────────────────────────────────────────────

func test_seasonal_decor_only_in_its_season() -> void:
	var on := [A, SCARE, ICE, "pip_blossom", "nope", A]
	assert_eq(RunTrailDecor.eligible_ids(on, "country_bloom"), [A, SCARE] as Array[String], "Country Bloom")
	assert_eq(RunTrailDecor.eligible_ids(on, "frost_orchard"), [A, ICE] as Array[String], "Frost Orchard")
	assert_eq(RunTrailDecor.eligible_ids(on, "ember_fen"), [A] as Array[String], "general decor shows everywhere")
	assert_eq(RunTrailDecor.eligible_ids(on, ""), [A, SCARE, ICE] as Array[String], "no season = no filter")


func test_run_ids_follow_season_and_enabled_list() -> void:
	_own([A, B, SCARE, ICE])
	for iid in [A, SCARE, ICE]:
		_gs.set_trail_enabled(iid, true)
	assert_eq(_gs.trail_ids_for_run("frost_orchard"), [A, ICE] as Array[String])
	var d := RunTrailDecor.new()
	add_child_autofree(d)
	d.setup(_gs.get_enabled_trail_ids(), 7, "country_bloom")
	assert_eq(d.run_ids(), [A, SCARE] as Array[String], "run loads only the decors it can show")
	for _i in 4000:
		d.add_scroll(16.0)
	var seen := {}
	var prev := ""
	var repeats := 0
	for i in d.spawned_ids.size():
		seen[d.spawned_ids[i]] = true
		if d.spawned_ids[i] == prev:
			repeats += 1
		prev = d.spawned_ids[i]
	assert_gt(d.spawned_ids.size(), 8, "decors keep coming")
	assert_eq(seen.keys().size(), 2, "both decors show")
	assert_false(seen.has(ICE), "Frost decor stays out of Country Bloom")
	assert_eq(repeats, 0, "never the same twice in a row")


func test_spacing_is_the_same_with_many_decors() -> void:
	var d := RunTrailDecor.new()
	add_child_autofree(d)
	d.setup([A, B, C], 11, "")
	var marks: Array[float] = []
	var dist := 0.0
	var seen := 0
	while dist < 60000.0:
		d.add_scroll(16.0)
		dist += 16.0
		if d.spawn_count != seen:
			seen = d.spawn_count
			marks.append(dist)
	assert_between(marks[0], RunTrailDecor.FIRST_MIN, RunTrailDecor.FIRST_MAX + 16.0, "first decor")
	for i in range(1, marks.size()):
		# Razmak se mjeri od pojave do pojave, a sljedeći ne izlazi dok je prethodni na ekranu.
		assert_gte(marks[i] - marks[i - 1], RunTrailDecor.GAP_MIN - 0.01, "gap %d" % i)


func test_left_handed_and_reduce_motion_with_many_decors() -> void:
	_gs.left_handed = true
	_gs.reduce_motion = true
	var d := RunTrailDecor.new()
	add_child_autofree(d)
	d.setup([B, C, SCARE], 3, "country_bloom")
	var animated_seen := 0
	for _i in 6000:
		d.add_scroll(16.0)
		if d.is_active():
			var r := d.decor_rect_base()
			assert_true(r.end.x <= UiRun.lane_rect(0).position.x, "left-handed: %s left of the lanes" % d.item_id)
			assert_false(d.is_processing(), "Reduce motion: %s does not animate" % d.item_id)
			if TrailDecorArt.is_animated(CosmeticCatalog.get_trail_decor(d.item_id)):
				animated_seen += 1
			while d.is_active():
				d.add_scroll(16.0)
	assert_gt(animated_seen, 0, "animated decors were checked")


func test_nothing_enabled_draws_nothing() -> void:
	var d := RunTrailDecor.new()
	add_child_autofree(d)
	d.setup([], 1, "country_bloom")
	for _i in 500:
		d.add_scroll(16.0)
	assert_false(d.has_decor())
	assert_eq(d.spawn_count, 0)


# ── Save: migracija i model ───────────────────────────────────────────────────

func test_migration_old_equipped_becomes_the_only_enabled() -> void:
	_load({"owned_cosmetics": {A: true, B: true}, "equipped_cosmetics": {"trail": B}})
	assert_eq(_gs.get_enabled_trail_ids(), [B] as Array[String], "the old worn decor is the only one on")
	assert_eq(_gs.get_equipped_cosmetic("trail"), B)
	assert_true(_gs.is_cosmetic_equipped(B))
	assert_false(_gs.is_cosmetic_equipped(A))
	var out: Dictionary = _gs.cosmetics.to_save_dict()
	assert_eq(out.get("trail_enabled", []), [B] as Array[String], "saved as the new list")
	assert_eq((out.get("equipped_cosmetics", {}) as Dictionary).get("trail", ""), B, "old key mirrors the last one")


func test_migration_without_trail_is_empty() -> void:
	_load({"owned_cosmetics": {A: true}, "equipped_cosmetics": {"pip_skin": "pip_blossom"}})
	assert_eq(_gs.get_enabled_trail_ids(), [] as Array[String])
	assert_eq(_gs.get_equipped_cosmetic("trail"), "")


func test_saved_list_wins_and_drops_unknown_ids() -> void:
	_load({
		"owned_cosmetics": {A: true, B: true}, "equipped_cosmetics": {"trail": A},
		"trail_enabled": [A, "ghost", B, A, C],
	})
	assert_eq(_gs.get_enabled_trail_ids(), [A, B] as Array[String], "not owned / unknown / repeated ids drop out")
	assert_eq(_gs.get_equipped_cosmetic("trail"), B, "last enabled is the old 'equipped'")
	_load({"owned_cosmetics": {A: true}, "equipped_cosmetics": {"trail": A}, "trail_enabled": []})
	assert_eq(_gs.get_enabled_trail_ids(), [] as Array[String], "an empty saved list means all off (no migration)")


func test_toggle_api_and_signal() -> void:
	_own([A, B, C])
	assert_true(_gs.set_trail_enabled(A, true))
	assert_true(_gs.set_trail_enabled(C, true))
	assert_false(_gs.set_trail_enabled(A, true), "already on")
	assert_false(_gs.set_trail_enabled(ICE, true), "not owned")
	_own(["pip_blossom"])
	assert_false(_gs.set_trail_enabled("pip_blossom", true), "not a Trail look")
	assert_eq(_gs.get_enabled_trail_ids(), [A, C] as Array[String])
	assert_true(_gs.is_trail_enabled(C))
	assert_true(_gs.set_trail_enabled(A, false))
	assert_eq(_gs.get_enabled_trail_ids(), [C] as Array[String])
	assert_eq(_signals, [[A], [A, C], [C]], "one signal per change, with the enabled list")


func test_buying_turns_the_new_decor_on_next_to_the_others() -> void:
	_own([A])
	_gs.set_trail_enabled(A, true)
	_gs.wallet_coins = 10000
	var msg: String = _gs.buy_cosmetic_with_coins(B)
	assert_string_contains(msg, "Purchased")
	assert_eq(_gs.get_enabled_trail_ids(), [A, B] as Array[String], "bought decor joins, nothing turns off")
	assert_eq(int(_gs.wallet_coins), 10000 - CosmeticCatalog.get_coin_cost(B))


func test_seasonal_decor_needs_its_season() -> void:
	_gs.wallet_coins = 10000
	_gs.seasons_domain.unlocked = ["country_bloom"] as Array[String]
	_gs.seasons_domain.owned_paid = [] as Array[String]
	assert_eq(_gs.cosmetic_locked_reason(ICE), "Unlock Frost Orchard first.")
	assert_false(_gs.is_cosmetic_for_sale(ICE), "Looks shows the lock, not the price")
	assert_eq(_gs.buy_cosmetic_with_coins(ICE), "Unlock Frost Orchard first.")
	assert_false(_gs.owns_cosmetic(ICE))
	assert_eq(int(_gs.wallet_coins), 10000, "no coins spent on a decor you cannot see")
	assert_eq(_gs.cosmetic_locked_reason(SCARE), "", "home season decor is for sale")
	assert_true(_gs.is_cosmetic_for_sale(SCARE))
	assert_eq(_gs.cosmetic_locked_reason(A), "", "general decor is for sale")
	assert_string_contains(_gs.cosmetic_locked_reason("trail_ember_brazier"), "Ember Fen", "paid season: owners only")
	assert_eq(_gs.cosmetic_locked_reason("pip_blossom"), "", "non-seasonal looks never lock")
	var entry := {}
	for e: Dictionary in _gs.get_cosmetic_shop_entries():
		if e["id"] == ICE:
			entry = e
	assert_eq(entry.get("locked", "?"), "Unlock Frost Orchard first.", "shop entries carry the lock")
	_gs.seasons_domain.unlocked = ["country_bloom", "frost_orchard"] as Array[String]
	assert_eq(_gs.cosmetic_locked_reason(ICE), "")
	assert_true(_gs.is_cosmetic_for_sale(ICE))
	assert_string_contains(_gs.buy_cosmetic_with_coins(ICE), "Purchased")
	assert_false(_gs.is_cosmetic_for_sale(ICE), "owned = not for sale")
	assert_eq(_gs.trail_season_of(ICE), "frost_orchard")


func test_old_wardrobe_picks_one_and_take_off_clears() -> void:
	_own([A, B, C])
	_gs.set_trail_enabled(A, true)
	_gs.set_trail_enabled(B, true)
	var same: Array = _gs.apply_wardrobe({"trail": B})
	assert_false(same.has("trail"), "picking the shown one changes nothing")
	assert_eq(_gs.get_enabled_trail_ids(), [A, B] as Array[String])
	_gs.apply_wardrobe({"trail": C})
	assert_eq(_gs.get_enabled_trail_ids(), [C] as Array[String], "old Wardrobe: one pick = that one only")
	_gs.apply_wardrobe({})
	assert_eq(_gs.get_enabled_trail_ids(), [] as Array[String], "No decor = all off")
	_gs.equip_cosmetic(A)
	_gs.equip_cosmetic(B)
	assert_eq(_gs.get_enabled_trail_ids(), [A, B] as Array[String], "equip adds")
	assert_true(_gs.unequip_cosmetic("trail"))
	assert_eq(_gs.get_enabled_trail_ids(), [] as Array[String], "unequip turns all off")


# ── Izbačeni ukrasi: povrat tačno jednom ─────────────────────────────────────

func test_retired_decor_refunds_once_and_leaves_cleanly() -> void:
	_gs.wallet_coins = 100
	_load({
		"owned_cosmetics": {MUSH: true, BUNT: true, A: true},
		"equipped_cosmetics": {"trail": MUSH, "pip_skin": "pip_blossom"},
	})
	assert_true(_gs.cosmetics.retire_removed(), "something to retire")
	assert_eq(int(_gs.wallet_coins), 100 + 2500 + 2500, "full price back for both")
	assert_false(_gs.owns_cosmetic(MUSH))
	assert_false(_gs.owns_cosmetic(BUNT))
	assert_true(_gs.owns_cosmetic(A), "other looks stay")
	assert_eq(_gs.get_enabled_trail_ids(), [] as Array[String], "the worn one just falls off")
	assert_eq(_gs.get_equipped_cosmetic("trail"), "")
	assert_false(_gs.cosmetics.equipped.has("trail"), "no dangling id")
	assert_false(_gs.cosmetics.retire_removed(), "second pass: nothing")
	assert_eq(int(_gs.wallet_coins), 5100, "no second refund")
	# Snimi i učitaj (kao sljedeće pokretanje), pa i kad bi se stvar nekako vratila — nema novog povrata.
	var saved: Dictionary = _gs.cosmetics.to_save_dict()
	(saved["owned_cosmetics"] as Dictionary)[MUSH] = true
	_load(saved)
	_gs.cosmetics.retire_removed()
	assert_false(_gs.owns_cosmetic(MUSH))
	assert_eq(int(_gs.wallet_coins), 5100, "refunded once, ever")
	# Poruka jednom.
	var text: String = _gs.poll_trail_refund_notice()
	assert_eq(text, "2 trail looks: +5,000 coins back")
	assert_eq(_gs.poll_trail_refund_notice(), "", "the notice shows once")


func test_retired_enabled_decor_leaves_the_others_on() -> void:
	_gs.wallet_coins = 0
	_load({"owned_cosmetics": {MUSH: true, A: true}, "trail_enabled": [A, MUSH]})
	_gs.cosmetics.retire_removed()
	assert_eq(_gs.get_enabled_trail_ids(), [A] as Array[String])
	assert_eq(_gs.get_equipped_cosmetic("trail"), A)
	assert_eq(int(_gs.wallet_coins), 2500)
	assert_eq(_gs.poll_trail_refund_notice(), "Mushroom Rings: +2,500 coins back")


func test_no_retired_items_no_refund_no_notice() -> void:
	_gs.wallet_coins = 300
	_load({"owned_cosmetics": {A: true}, "equipped_cosmetics": {"trail": A}})
	assert_false(_gs.cosmetics.retire_removed())
	assert_eq(int(_gs.wallet_coins), 300)
	assert_eq(_gs.poll_trail_refund_notice(), "")


func test_refund_notice_fits_one_toast_line() -> void:
	for notice in [
		{"titles": ["Mushroom Rings"], "coins": 2500},
		{"titles": ["Mushroom Rings", "Bunting Flags"], "coins": 5000},
	]:
		var text := Cosmetics.refund_notice_text(notice)
		assert_lte(PopupToast.pill_width(text, true), 1000.0, "'%s' fits the 1080 screen" % text)
