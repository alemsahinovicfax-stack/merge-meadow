## Build 24 (J2, docs/06-production/build-24/rewarded-mjesta.md): dva nova rewarded mjesta —
## „Free coins" u Shopu i „×2 coins" na sanduku Level Patha. Prekidač isključen = ništa se ne vidi
## i AdManager odbije mjesto; dnevni limit i novi dan; nagrada samo kad je reklama odgledana;
## reklama nije stigla = poruka i Claim radi; dupli tap; analitika po mjestu. Lažni AdMob backend.
extends "res://test/unit/game_state_test_base.gd"

const AD_SCRIPT := preload("res://scripts/monetization/ad_manager.gd")
const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const SID := "country_bloom"
const CHEST := 5


## Isti API kao admob_backend.gd (kao u test_ad_manager.gd); test sam zove callbackove.
class FakeAds:
	extends RefCounted

	var rewarded_ready: bool = true
	var rewarded_load_ok: bool = true
	var loads: int = 0
	var shows: int = 0
	var on_earned: Callable
	var on_closed: Callable
	var on_failed: Callable
	var form_open: bool = false
	var starting: bool = false
	var last_error: Dictionary = {}
	## N-13: učitavanje traje (do 8 s na telefonu) — test sam javi ishod preko `finish_load`.
	var defer_load: bool = false
	var pending_load: Callable

	func start(_debug_eea: bool, _on_done: Callable) -> void:
		pass

	func consent_label() -> String:
		return "OK"

	func can_request_ads() -> bool:
		return true

	func has_rewarded() -> bool:
		return rewarded_ready

	func load_rewarded(_unit_id: String, on_done: Callable) -> void:
		loads += 1
		if defer_load:
			pending_load = on_done
			return
		rewarded_ready = rewarded_load_ok
		on_done.call(rewarded_load_ok)

	func finish_load(ok: bool) -> void:
		rewarded_ready = ok
		var cb := pending_load
		pending_load = Callable()
		cb.call(ok)

	func show_rewarded(earned: Callable, closed: Callable, failed: Callable) -> void:
		shows += 1
		rewarded_ready = false
		on_earned = earned
		on_closed = closed
		on_failed = failed

	func has_interstitial() -> bool:
		return false

	func load_interstitial(_unit_id: String, _on_done: Callable) -> void:
		pass

	func privacy_options_required() -> bool:
		return false


var _ads: Node
var _fake: FakeAds
var _events: Array[String] = []
var _ad_fails: Array[String] = []
var _tutorial_before: bool
var _popup: LevelPathRewardPopup
## N-13: stranica huba ispod popupa i loot ekran (oslobađa after_each).
var _page: Control
var _loot: Node


func before_each() -> void:
	super.before_each()
	_ads = get_node("/root/AdManager")
	_tutorial_before = _gs.tutorial_complete
	_gs.tutorial_complete = true
	_events.clear()
	_ad_fails.clear()
	_fake = FakeAds.new()
	_ads.attach_ads_backend(_fake)
	_ads._can_request_ads = true
	_ads._force_android = true
	_ads.rewarded_completed.connect(_on_done)
	_ads.rewarded_failed.connect(_on_fail)
	_ads.ad_failed.connect(_on_ad_failed)
	_gs.rewarded_spots.set_switches(true, true)
	_gs.rewarded_spots.free_day = ""
	_gs.rewarded_spots.free_count = 0


func after_each() -> void:
	if _popup != null and is_instance_valid(_popup):
		_popup.free()
	_popup = null
	for n in [_page, _loot]:
		if n != null and is_instance_valid(n):
			(n as Node).free()
	_page = null
	_loot = null
	_ads.rewarded_completed.disconnect(_on_done)
	_ads.rewarded_failed.disconnect(_on_fail)
	_ads.ad_failed.disconnect(_on_ad_failed)
	for kind in ["rewarded", "interstitial"]:
		_ads._retry_attempt[kind] = 0
		_ads._retry_serial[kind] = int(_ads._retry_serial[kind]) + 1
	_ads._ads = null
	_ads.backend = AD_SCRIPT.Backend.STUB
	_ads.backend_name = "stub"
	_ads._can_request_ads = false
	_ads._force_android = false
	_ads._busy = false
	_ads._pending_placement = ""
	_ads._reward_serial += 1
	_ads._ad_on_screen = false
	_ads._shown_placement = {"rewarded": "", "interstitial": ""}
	_gs.rewarded_spots.load_config()
	_gs.tutorial_complete = _tutorial_before
	super.after_each()
	_gs.load_player_save()


func _on_done(placement: String) -> void:
	_events.append("done:" + placement)


func _on_fail(placement: String, reason: String) -> void:
	_events.append("fail:%s:%s" % [placement, reason])


func _on_ad_failed(placement: String, reason: String) -> void:
	_ad_fails.append("%s:%s" % [placement, reason])


func _chest_ready() -> void:
	_gs.level_path_domain.set_level(SID, CHEST + 1)
	_gs.level_path_domain.claimed[SID] = []


func _open_popup() -> LevelPathRewardPopup:
	_chest_ready()
	_popup = LevelPathRewardPopup.new()
	_popup.size = Vector2(1080, 1920)
	add_child(_popup)
	_popup.open_for(SID, CHEST)
	return _popup


func _chest_coins() -> int:
	return int(LevelPathDomain.REWARDS[CHEST][1])


func _chest_flowers() -> int:
	return int(LevelPathDomain.REWARDS[CHEST][0])


# --- prekidač ---

func test_switches_are_off_in_the_data() -> void:
	var spots := RewardedSpots.new()
	assert_false(spots.free_coins_on, "Free coins ships OFF (data/ads/rewarded_spots.json)")
	assert_false(spots.chest_double_on, "×2 coins ships OFF")
	assert_eq(spots.free_coins_amount, 40)
	assert_eq(spots.free_coins_daily, 3)


func test_off_means_nothing_shows_and_nothing_is_given() -> void:
	_gs.rewarded_spots.set_switches(false, false)
	assert_false(_gs.free_coins_shown(), "no Free coins row")
	assert_false(_gs.chest_double_shown(), "no ×2 button")
	assert_false(_ads.placement_open(CONFIG.PLACEMENT_FREE_COINS))
	assert_false(_ads.placement_open(CONFIG.PLACEMENT_CHEST_DOUBLE))
	assert_true(_ads.placement_open(CONFIG.PLACEMENT_DOUBLE_LOOT), "old spots stay open")
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)
	_ads.request_rewarded(CONFIG.PLACEMENT_CHEST_DOUBLE)
	assert_eq(_events, ["fail:free_coins:invalid_placement", "fail:chest_double:invalid_placement"])
	assert_eq(_fake.shows, 0, "a closed spot never shows an ad")
	var before := int(_gs.wallet_coins)
	assert_eq(_gs.grant_free_coins(), 0)
	_chest_ready()
	var got: Dictionary = _gs.claim_level_reward(SID, CHEST, true)
	assert_eq(int(got.get("coins", 0)), _chest_coins(), "switch off: a chest is never doubled")
	assert_eq(int(_gs.wallet_coins), before + _chest_coins())
	# Popup bez dugmeta.
	_gs.level_path_domain.claimed[SID] = []
	var p := _open_popup()
	assert_eq(p.double_state, "")
	assert_null(p.double_button().get_parent(), "no ×2 button in the popup")


func test_chest_double_only_on_listed_chests() -> void:
	var spots := RewardedSpots.new()
	assert_eq(spots.chest_double_levels, RewardedSpots.ALL_CHESTS, "data ships with all five chests")
	_gs.rewarded_spots.chest_double_levels = [5, 10, 15] as Array[int]
	assert_true(_gs.chest_double_shown(5))
	assert_false(_gs.chest_double_shown(20), "chest 20 is not in the list")
	assert_true(_gs.chest_double_shown(), "-1 = any chest")
	_gs.level_path_domain.set_level(SID, 21)
	_gs.level_path_domain.claimed[SID] = []
	var before := int(_gs.wallet_coins)
	var got: Dictionary = _gs.claim_level_reward(SID, 20, true)
	assert_eq(int(got.get("coins", 0)), int(LevelPathDomain.REWARDS[20][1]), "a chest off the list is never doubled")
	assert_eq(int(_gs.wallet_coins), before + int(LevelPathDomain.REWARDS[20][1]))
	_popup = LevelPathRewardPopup.new()
	_popup.size = Vector2(1080, 1920)
	add_child(_popup)
	_popup.open_for(SID, 25)
	assert_eq(_popup.double_state, "", "no ×2 button on chest 25")


func test_free_coins_hidden_before_the_tutorial() -> void:
	_gs.tutorial_complete = false
	assert_false(_gs.free_coins_shown())
	assert_false(_gs.chest_double_shown())
	assert_eq(_gs.grant_free_coins(), 0)


# --- dnevni limit ---

func test_daily_limit_and_new_day() -> void:
	var spots := RewardedSpots.new()
	spots.set_switches(true, false)
	var day1 := "2026-12-25"
	assert_eq(spots.free_coins_left(day1), 3)
	for i in 3:
		assert_eq(spots.take_free_coins(day1), 40, "watch %d" % (i + 1))
	assert_eq(spots.free_coins_left(day1), 0)
	assert_eq(spots.take_free_coins(day1), 0, "fourth on the same day gives nothing")
	assert_eq(spots.free_coins_left("2026-12-26"), 3, "next local day starts full")
	assert_eq(spots.take_free_coins("2026-12-26"), 40)
	assert_eq(spots.free_coins_left("2026-12-26"), 2)
	spots.set_switches(false, false)
	assert_eq(spots.take_free_coins("2026-12-27"), 0, "switch off: nothing")


func test_grant_free_coins_adds_to_the_wallet_three_times_a_day() -> void:
	var before := int(_gs.wallet_coins)
	for i in 3:
		assert_eq(_gs.grant_free_coins(), 40)
	assert_eq(_gs.grant_free_coins(), 0)
	assert_eq(int(_gs.wallet_coins), before + 120)
	assert_eq(_gs.free_coins_left(), 0)
	_gs.rewarded_spots.free_day = "2000-01-01"
	assert_eq(_gs.free_coins_left(), 3, "yesterday's count does not carry over")


func test_save_round_trip_and_old_save() -> void:
	var spots := RewardedSpots.new()
	spots.set_switches(true, true)
	spots.take_free_coins("2026-12-25")
	spots.take_free_coins("2026-12-25")
	var data := spots.to_save_dict()
	var back := RewardedSpots.new()
	back.apply_from_save(JSON.parse_string(JSON.stringify(data)))
	assert_eq(back.free_day, "2026-12-25")
	assert_eq(back.free_count, 2)
	back.apply_from_save({})
	assert_eq(back.free_count, 0, "old save (before build 24) starts at zero")
	back.apply_from_save({"free_coins": "broken"})
	assert_eq(back.free_count, 0)
	back.apply_from_save({"free_coins": {"day": "2026-12-25", "count": -4}})
	assert_eq(back.free_count, 0, "a broken row is dropped")


# --- reklama: nagrada samo kad je odgledana ---

func test_free_coins_reward_only_when_the_ad_completes() -> void:
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)
	assert_eq(_fake.shows, 1)
	_fake.on_closed.call()
	await wait_seconds(AD_SCRIPT.REWARD_GRACE_SEC + 0.2)
	assert_eq(_events, ["fail:free_coins:not_earned"], "closed early: no reward")
	assert_eq(_ad_fails, [], "closing early is the player's choice, not ad_fail")
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)
	_fake.on_earned.call()
	_fake.on_closed.call()
	assert_eq(_events.back(), "done:free_coins")


func test_chest_double_after_the_ad() -> void:
	var p := _open_popup()
	assert_eq(p.double_state, "ready")
	assert_not_null(p.double_button().get_parent(), "×2 button is under Claim")
	assert_eq(str(p.double_button().label), LevelPathKit.S_CHEST_DOUBLE)
	assert_eq(str(p.claim_button().kind), "primary", "Claim stays the main button")
	var coins := int(_gs.wallet_coins)
	var flowers := int(_gs.get_garden_crystal_total())
	p.double_button().emit_signal("clicked")
	assert_eq(p.double_state, "loading")
	assert_eq(str(p.claim_button().kind), "disabled", "Claim waits while the ad plays")
	p.claim()
	assert_eq(_gs.level_path_domain.reward_state(SID, CHEST), LevelPathDomain.REWARD_READY,
		"Claim during the ad does nothing (the reward must not be lost)")
	_fake.on_earned.call()
	_fake.on_closed.call()
	assert_eq(p.double_state, "done")
	assert_eq(p.shown_coins(), _chest_coins() * 2, "chip shows the doubled number")
	await wait_seconds(LevelPathRewardPopup.DOUBLE_HOLD_SEC + 0.3)
	assert_eq(_gs.level_path_domain.reward_state(SID, CHEST), LevelPathDomain.REWARD_CLAIMED)
	assert_eq(int(_gs.wallet_coins), coins + _chest_coins() * 2, "coins ×2")
	assert_eq(int(_gs.get_garden_crystal_total()), flowers + _chest_flowers(), "flowers ×1")
	assert_eq(_gs.claim_level_reward(SID, CHEST, true), {}, "a chest is doubled once — it is claimed once")
	assert_eq(int(_gs.wallet_coins), coins + _chest_coins() * 2)


func test_chest_ad_closed_early_keeps_claim() -> void:
	var p := _open_popup()
	var coins := int(_gs.wallet_coins)
	p.double_button().emit_signal("clicked")
	_fake.on_closed.call()
	await wait_seconds(AD_SCRIPT.REWARD_GRACE_SEC + 0.2)
	# Igrač je sam zatvorio reklamu: sljedeća se učita unaprijed → dugme opet „×2 coins" (kao plijen).
	assert_eq(p.double_state, "ready", "next ad preloaded: offer is back, no 'No ad'")
	assert_eq(str(p.double_button().label), LevelPathKit.S_CHEST_DOUBLE)
	assert_eq(p.shown_coins(), _chest_coins(), "closed early: chip not doubled")
	assert_eq(str(p.claim_button().kind), "primary", "Claim works again")
	p.claim()
	assert_eq(int(_gs.wallet_coins), coins + _chest_coins(), "plain Claim = as before")


func test_chest_ad_closed_early_and_next_ad_missing() -> void:
	var p := _open_popup()
	p.double_button().emit_signal("clicked")
	_fake.rewarded_load_ok = false
	_fake.on_closed.call()
	await wait_seconds(AD_SCRIPT.REWARD_GRACE_SEC + 0.2)
	assert_eq(p.double_state, "none")
	assert_eq(str(p.double_button().label), UiPopups.S_AD_RETRY)
	assert_eq(str(p.claim_button().kind), "primary", "Claim never waits on a missing ad")


func test_no_ad_shows_a_message_and_claim_still_works() -> void:
	_fake.rewarded_ready = false
	_fake.rewarded_load_ok = false
	var p := _open_popup()
	p.double_button().emit_signal("clicked")
	assert_eq(_events, ["fail:chest_double:no_fill"])
	assert_eq(_ad_fails, ["chest_double:no_fill"], "ad_fail carries the new placement")
	assert_eq(p.double_state, "none")
	assert_eq(str(p.double_button().label), UiPopups.S_AD_RETRY, "the player is told: No ad · Retry")
	assert_false(p.double_button().disabled, "Retry is live")
	var coins := int(_gs.wallet_coins)
	p.claim()
	assert_eq(int(_gs.wallet_coins), coins + _chest_coins(), "no ad = no double, Claim as before")
	# Reklama stigne unaprijed na drugom sanduku: dugme se vrati.
	_gs.level_path_domain.claimed[SID] = []
	_popup.free()
	var p2 := _open_popup()
	p2.double_state = "none"
	_ads.rewarded_ready.emit()
	assert_eq(p2.double_state, "ready")


func test_double_tap_is_one_ad_and_one_reward() -> void:
	var p := _open_popup()
	var coins := int(_gs.wallet_coins)
	p.double_button().emit_signal("clicked")
	p.double_button().emit_signal("clicked")
	p.call("_on_double_pressed")
	assert_eq(_fake.shows, 1, "one ad for a double tap")
	# Ako drugi zahtjev ipak stigne do AdManagera: „busy" ne gasi reklamu koja traje.
	_ads.request_rewarded(CONFIG.PLACEMENT_CHEST_DOUBLE)
	assert_eq(_events, ["fail:chest_double:busy"])
	assert_eq(p.double_state, "loading", "busy from a double tap keeps the running ad")
	_fake.on_earned.call()
	_fake.on_closed.call()
	_fake.on_closed.call()
	await wait_seconds(LevelPathRewardPopup.DOUBLE_HOLD_SEC + 0.3)
	assert_eq(int(_gs.wallet_coins), coins + _chest_coins() * 2, "doubled once, not more")
	assert_eq(_events.count("done:chest_double"), 1)


func test_free_coins_double_tap_at_the_ad_manager() -> void:
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)
	assert_eq(_fake.shows, 1)
	assert_eq(_ads.busy_placement(), CONFIG.PLACEMENT_FREE_COINS)
	_fake.on_earned.call()
	_fake.on_closed.call()
	assert_eq(_events, ["fail:free_coins:busy", "done:free_coins"])
	assert_eq(_ads.busy_placement(), "")


# --- analitika po mjestu ---

func test_rewarded_tallies_per_placement() -> void:
	var ev := AnalyticsEvents.new()
	assert_true(ev.note_rewarded("q", "free_coins", 3))
	assert_true(ev.note_rewarded("x", "free_coins", 3))
	assert_true(ev.note_rewarded("q", "free_coins", 3))
	assert_true(ev.note_rewarded("w", "free_coins", 3))
	assert_true(ev.note_rewarded("o", "chest_double", 3))
	assert_true(ev.note_rewarded("q", "double_loot", 3))
	assert_false(ev.note_rewarded("q", "rewarded", 3), "preload is not a player request")
	assert_false(ev.note_rewarded("q", "loot_retry", 3), "interstitial is not counted here")
	assert_false(ev.note_rewarded("z", "free_coins", 3))
	assert_false(ev.note_rewarded("q", "free_coins", -1))
	assert_eq(int(ev.tally.get("q_free_coins", 0)), 2)
	assert_eq(int(ev.tally.get("x_free_coins", 0)), 1)
	assert_eq(int(ev.tally.get("w_free_coins", 0)), 1)
	assert_eq(int(ev.tally.get("o_chest_double", 0)), 1)
	for k in ev.tally:
		assert_true(AnalyticsEvents.summary_key_ok(str(k)), "summary key %s" % k)
	assert_false(AnalyticsEvents.summary_key_ok("q_loot_retry"))
	assert_false(AnalyticsEvents.summary_key_ok("q_other"))
	assert_true(AnalyticsEvents.summary_key_ok("r_free_coins"), "revenue per new spot")
	assert_true(AnalyticsEvents.summary_key_ok("n_chest_double"))


func test_ad_manager_reports_requests() -> void:
	var asked: Array[String] = []
	var cb := func(p: String) -> void: asked.append(p)
	_ads.rewarded_requested.connect(cb)
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)
	_ads.request_rewarded(CONFIG.PLACEMENT_CHEST_DOUBLE)
	_gs.rewarded_spots.set_switches(false, false)
	_ads._busy = false
	_ads._pending_placement = ""
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)
	_ads.rewarded_requested.disconnect(cb)
	assert_eq(asked, ["free_coins"], "busy and closed spots are not requests")


# --- Review N-13: reklama koja se učitava ---------------------------------------------

## Loot ekran: tap Double, reklama se učitava (do 8 s), igrač tapne Camp / Retry → ekran izlazi iz
## stabla. Kasna reklama ne smije iskočiti preko Campa ili novog runa (bez slušaoca nagrada bi
## nestala), a AdManager ne smije ostati „busy".
func test_loot_double_loading_is_cancelled_when_the_screen_leaves() -> void:
	_fake.rewarded_ready = false
	_fake.defer_load = true
	_gs.last_run_coins = 12
	_gs.loot_doubled = false
	_loot = load(_gs.SCENE_LOOT).instantiate()
	add_child(_loot)
	_loot.call("_on_double_pressed")
	assert_eq(_fake.loads, 1, "the ad is loading")
	assert_eq(str(_loot.get("double_state")), "loading")
	remove_child(_loot)
	_loot.free()
	_loot = null
	assert_eq(_ads.busy_placement(), "", "leaving the screen cancels the loading ad")
	_fake.finish_load(true)
	assert_eq(_fake.shows, 0, "the late ad does not pop up on the next screen")
	assert_eq(_events, ["fail:double_loot:cancelled"])
	assert_eq(_ad_fails, [], "a cancel is not an ad failure")
	assert_true(_ads.can_request_rewarded(), "the loaded ad waits for the next tap")


## ×2 na sanduku: igrač pređe na drugi tab huba dok se reklama učitava (stranica stane,
## PROCESS_MODE_DISABLED). Reklama se ne prikaže na drugoj stranici; ponuda ostaje za povratak.
func test_chest_double_loading_is_cancelled_when_the_page_leaves() -> void:
	_fake.rewarded_ready = false
	_fake.defer_load = true
	_page = Control.new()
	add_child(_page)
	_chest_ready()
	_popup = LevelPathRewardPopup.new()
	_popup.size = Vector2(1080, 1920)
	_page.add_child(_popup)
	_popup.open_for(SID, CHEST)
	_popup.double_button().emit_signal("clicked")
	assert_eq(_popup.double_state, "loading")
	_page.process_mode = Node.PROCESS_MODE_DISABLED
	_fake.finish_load(true)
	assert_eq(_fake.shows, 0, "the ad does not pop over another hub page")
	assert_eq(_ads.busy_placement(), "")
	assert_eq(_events, ["fail:chest_double:cancelled"])
	assert_eq(_popup.double_state, "ready", "back on the page the offer is still there")
	assert_eq(_gs.level_path_domain.reward_state(SID, CHEST), LevelPathDomain.REWARD_READY, "nothing claimed")
	_page.process_mode = Node.PROCESS_MODE_INHERIT
	_popup.double_button().emit_signal("clicked")
	assert_eq(_fake.shows, 1, "the loaded ad shows at once on the next tap")


## ×2 se upiše čim se odgledana reklama zatvori, ne tek poslije hold tweena: stranica van ekrana
## zaustavi tween, a ubijena aplikacija tada ne smije progutati nagradu.
func test_chest_double_is_paid_when_the_ad_closes() -> void:
	var p := _open_popup()
	var coins := int(_gs.wallet_coins)
	p.double_button().emit_signal("clicked")
	_fake.on_earned.call()
	_fake.on_closed.call()
	assert_eq(_gs.level_path_domain.reward_state(SID, CHEST), LevelPathDomain.REWARD_CLAIMED, "paid before the hold")
	assert_eq(int(_gs.wallet_coins), coins + _chest_coins() * 2)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_seconds(LevelPathRewardPopup.DOUBLE_HOLD_SEC + 0.3)
	assert_true(p.modal.visible, "the hold waits while the page is away")
	p.process_mode = Node.PROCESS_MODE_INHERIT
	await wait_seconds(LevelPathRewardPopup.DOUBLE_HOLD_SEC + 0.3)
	assert_eq(int(_gs.wallet_coins), coins + _chest_coins() * 2, "paid once")
	assert_eq(_events.count("done:chest_double"), 1)


## Free coins (Shop): isti ugovor — ekran koji traži daje sebe. shop_screen.gd mijenja paket U0a,
## pa ga on prebacuje na `request_rewarded(PLACEMENT_FREE_COINS, self)`; do tada promjena scene
## (SceneRouter.change_to → cancel_rewarded) otkaže reklamu koja se učitava.
func test_free_coins_loading_is_cancelled_when_the_requester_leaves() -> void:
	_fake.rewarded_ready = false
	_fake.defer_load = true
	var shop := Control.new()
	add_child(shop)
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS, shop)
	shop.free()
	assert_eq(_ads.busy_placement(), "")
	_fake.finish_load(true)
	assert_eq(_fake.shows, 0)
	assert_eq(_events, ["fail:free_coins:cancelled"])
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)
	assert_eq(_fake.shows, 1, "no requester: shows as before")
	_ads._busy = false
	_ads._pending_placement = ""
	_ads._ad_on_screen = false
	_fake.rewarded_ready = false
	_ads.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)
	assert_true(_ads.cancel_rewarded(), "scene change cancels a loading ad without a requester")
	_fake.finish_load(true)
	assert_eq(_fake.shows, 1, "still one ad")
