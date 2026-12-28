extends SceneTree

## Build 23 · G2 / G3 / G4 — dnevni pokloni na pravom hubu, pravim dodirom (InputEventScreenTouch):
##  G2 · 1. pločica Gift (spremna) → prozor „Daily gift" s trakom od 7 dana na danu niza, coini i
##          sjeme po DailyGiftDomain.LADDER, sjeme aktivne sezone; niz pomjeren za jedan;
##       2. drugi tap → „Tomorrow: Day N+1" (bez „Back in Nh"), traka i dalje na današnjem danu;
##       3. 7. dan → 150 C i rijetko (★2 / ★3) sjeme; sljedeći dan niza je opet 1.
##  G4 · 4. Pip na polju drži poklon (oblačić s kutijom, razlog pip_gift) → dodir na Pipa: binky,
##          +PIP_COINS i PIP_SEEDS sjemena aktivne sezone, oblačić „A gift from Pip!", kutija nestane;
##       5. sljedeći dodir → stari niz (tap_giggle), bez coina;
##       6. sutra (pip_day jučer) → kutija opet; dodir na samu kutiju (iznad glave) je isto predaja;
##       7. tutorijal → nema kutije; polje zatvoreno → nema kutije.
##  G3 · 8. zadnji viđeni dan prije 5 dana → Pip drži zlatnu kutiju („comeback", i kad je mali
##          poklon danas već uzet) → dodir: greet, pa prozor „Welcome back!" · „Pip saved this for
##          you" s glavom Pipa, +COMEBACK_COINS i rijetko sjeme; Collect (pravi dodir) zatvori;
##          poslije toga danas ništa više; sljedeći prozor poklona nema glavu Pipa.
## Plan: docs/06-production/build-23/G2-G4-dnevni-pokloni.md.
## Čekanja su na stanje (greske-katalog #115, #145): dodir na Pipa je pritisak i puštanje u istom
## frejmu, a reakcija se provjerava u tom frejmu (krene sinhrono; pod opterećenjem bi kasnije bila gotova).
## Pokretanje: godot --headless --path game -s res://scripts/dev/daily_gift_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const ST_TAP := 4
## Rok za prozor / polje / kraj reakcije — gornja granica za opterećen laptop, ne očekivano trajanje.
const UI_SEC := 15.0
const SEASON := "country_bloom"

var _backup := ""
var _failed := false
var _gs: Node
var _menu: Node
var _stage: Node
var _field: Control
var _pip: Control


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("daily_gift_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Pravi dodir prstom: pritisak i puštanje na istoj tački (kao telefon). `hold` frejmova između;
## dodir na polje (Pip, kutija) je 0 — polje broji tap samo do TAP_MS (650 ms po satu), a pod
## opterećenjem 2 frejma držanja postanu „držanje" (#115). Poslije puštanja ne čeka.
func _touch(pos: Vector2, hold: int = 1) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = pos
	root.push_input(down, true)
	await _frames(hold)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = pos
	root.push_input(up, true)


## Polje otvoreno do kraja: prima tapove (otkrivanje gotovo) i Pip stoji na njemu s rigom.
func _field_live() -> bool:
	var f := _stage.get_node("%SeasonField") as Control
	var p := f.get("meadow_pip") as Control
	return bool(f.call("is_harvest_on")) and p != null and p.visible and p.get("actor") != null


## Prozor poklona otvoren i animacija otvaranja gotova (dugmad stoje na mjestu).
func _gift_settled() -> bool:
	if not bool(_menu.call("is_gift_open")):
		return false
	var tw: Variant = (_menu.get("reward_overlay") as Object).get("_tween")
	return not (tw is Tween and (tw as Tween).is_valid() and (tw as Tween).is_running())


## Kraj Pipove reakcije (FSM krenuo dalje), u vremenu igre.
func _reaction_done() -> void:
	await SmokeWait.until_game(func() -> bool: return int(_field.get("_pip_state")) != ST_TAP, UI_SEC)


func _wallet() -> int:
	return int(_gs.get("wallet_coins"))


func _bag_total() -> int:
	var n := 0
	var bag: Dictionary = _gs.get("seed_bag")
	for k in bag:
		n += int(bag[k])
	return n


## Sjeme koje je poraslo od `before` (vrsta → koliko).
func _bag_gain(before: Dictionary) -> Dictionary:
	var out := {}
	var bag: Dictionary = _gs.get("seed_bag")
	for k in bag:
		var d := int(bag[k]) - int(before.get(k, 0))
		if d > 0:
			out[str(k)] = d
	return out


func _close_gift() -> void:
	var modal: Variant = _menu.get("reward_overlay")
	if modal != null and bool(modal.call("is_open")):
		modal.call("close", false)
	await _frames(4)


func _open_field() -> void:
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	_menu = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if _menu == null:
		_fail("hub did not load")
		return
	_stage = _menu.get_node("%SeasonStage")
	_gs.call("set_active_season", SEASON)
	_stage.call("show_season", SEASON, false)
	await SmokeWait.settle(0.4)
	_stage.call("open_season_field", SEASON, false)
	await SmokeWait.until(_field_live, 30.0)


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("last_daily_chest_day", "")
	_gs.set("wallet_coins", 1000)
	var gift_domain: Variant = _gs.get("daily_gift")
	gift_domain.call("reset")
	gift_domain.set("step", 2)
	await _open_field()
	if _menu == null:
		_done()
		return
	await _part_chest(gift_domain)
	await _part_new_day(gift_domain)
	await _part_pip(gift_domain)
	await _part_comeback(gift_domain)
	await _part_comeback_waits()
	_done()


# --- G2 · niz dana na pločici Gift ---

func _part_chest(gift_domain: Variant) -> void:
	var gift: Control = _menu.get("gift_chest")
	if gift == null or not gift.is_visible_in_tree():
		_fail("G2: the Gift tile should be visible on the open field")
		return
	if str(gift.call("chest_state")) != "ready":
		_fail("G2: the chest should be ready (got %s)" % gift.call("chest_state"))
	var want: Dictionary = DailyGiftDomain.ladder_reward(2)
	var coins0 := _wallet()
	var bag0: Dictionary = (_gs.get("seed_bag") as Dictionary).duplicate()
	await _frames(10)
	await _touch(gift.get_global_rect().get_center())
	await SmokeWait.until(func() -> bool:
		return str(_gs.get("last_daily_chest_day")) == str(_gs.call("today_key")) and bool(_menu.call("is_gift_open")), UI_SEC)
	if str(_gs.get("last_daily_chest_day")) != str(_gs.call("today_key")):
		_fail("G2: a finger tap on the ready chest should open today's gift")
		return
	if _wallet() - coins0 != int(want.coins):
		_fail("G2: day 3 should pay %d coins, got %d" % [int(want.coins), _wallet() - coins0])
	var gain := _bag_gain(bag0)
	if gain.size() != 1 or int(gain.values()[0]) != int(want.seeds):
		_fail("G2: day 3 should add %d seeds of one type, got %s" % [int(want.seeds), gain])
	elif str(_gs.call("season_of_type", str(gain.keys()[0]))) != SEASON:
		_fail("G2: gift seeds should belong to the active season (%s)" % gain.keys()[0])
	if not bool(_menu.call("is_gift_open")):
		_fail("G2: the gift window should open")
	if int(_menu.call("get_gift_streak_day")) != 3:
		_fail("G2: the 7-day strip should highlight day 3 (got %d)" % int(_menu.call("get_gift_streak_day")))
	if int(gift_domain.get("step")) != 3:
		_fail("G2: the streak should move to day 4 (step %d)" % int(gift_domain.get("step")))
	await _close_gift()

	# 2 — već uzet: „Tomorrow: Day 4", bez odbrojavanja.
	await _touch(gift.get_global_rect().get_center())
	await SmokeWait.until(func() -> bool: return bool(_menu.call("is_gift_open")), UI_SEC)
	var text := str(_menu.call("get_gift_text"))
	if not text.contains("Tomorrow: Day 4"):
		_fail("G2: an opened chest should say 'Tomorrow: Day 4' (got '%s')" % text)
	if text.contains("Back in"):
		_fail("G2: no countdown in the gift window (got '%s')" % text)
	if int(_menu.call("get_gift_streak_day")) != 3:
		_fail("G2: the strip in the 'tomorrow' window shows today's day 3")
	if str(_menu.call("get_gift_streak_cell", 3)) != "taken" or str(_menu.call("get_gift_streak_cell", 4)) != "up_next":
		_fail("G2: 'tomorrow' strip: day 3 taken, day 4 up next (got %s / %s)" % [
			_menu.call("get_gift_streak_cell", 3), _menu.call("get_gift_streak_cell", 4)])
	await _close_gift()

	# 3 — 7. dan: 150 C i rijetko sjeme (vrste sezone otključane), pa opet dan 1.
	_gs.set("seed_unlock_index", 4)
	gift_domain.set("step", 6)
	_gs.set("last_daily_chest_day", "")
	_menu.call("_refresh_chest_card")
	await _frames(6)
	coins0 = _wallet()
	bag0 = (_gs.get("seed_bag") as Dictionary).duplicate()
	await _touch(gift.get_global_rect().get_center())
	await SmokeWait.until(func() -> bool:
		return str(_gs.get("last_daily_chest_day")) == str(_gs.call("today_key")) and bool(_menu.call("is_gift_open")), UI_SEC)
	if _wallet() - coins0 != int(DailyGiftDomain.ladder_reward(6).coins):
		_fail("G2: day 7 should pay %d coins (got %d)" % [int(DailyGiftDomain.ladder_reward(6).coins), _wallet() - coins0])
	gain = _bag_gain(bag0)
	for t in gain:
		if int(_gs.call("get_seed_rarity", str(t))) < 2:
			_fail("G2: day 7 seeds should be a rare type, got %s" % t)
	if int(_menu.call("get_gift_streak_day")) != 7:
		_fail("G2: the strip should highlight day 7")
	if int(gift_domain.get("step")) != 0:
		_fail("G2: after day 7 the next gift is day 1 (step %d)" % int(gift_domain.get("step")))
	await _close_gift()
	print("daily_gift_smoke: G2 chest day 3 → day 4 tomorrow, day 7 rare → day 1")


# --- G2 · novi dan dok je igra otvorena ili u pozadini (greske-katalog #231) ---

## Sanduk je danas uzet, pa dođe novi dan (ponoć uz otvorenu igru ili jutro poslije noći u
## pozadini) — bez promjene stranice. Povratak u igru upali tačku na pločici, a tap otvori poklon
## (ranije: „Tomorrow: Day N+1" i traka s današnjim danom kao uzetim, poklon tek poslije promjene stranice).
func _part_new_day(gift_domain: Variant) -> void:
	var gift: Control = _menu.get("gift_chest")
	var yesterday := DailyGiftDomain.days_ago(str(_gs.call("today_key")), 1)
	# a) povratak u igru: tačka na pločici se upali bez promjene stranice.
	_gs.set("last_daily_chest_day", yesterday)
	_menu.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _frames(3)
	if not bool(_menu.call("is_gift_claimable")):
		_fail("new day: after resume the Gift tile should show its dot (chest ready)")
	# b) tap na „staru" pločicu (stanje još uzeto) poslije ponoći: poklon se otvori.
	await _touch(gift.get_global_rect().get_center())
	await SmokeWait.until(func() -> bool:
		return str(_gs.get("last_daily_chest_day")) == str(_gs.call("today_key")) and bool(_menu.call("is_gift_open")), UI_SEC)
	await _close_gift()
	if str(_gs.get("last_daily_chest_day")) != str(_gs.call("today_key")):
		_fail("new day: after resume a tap should open today's gift (got '%s')" % _menu.call("get_gift_text"))
		return
	_gs.set("last_daily_chest_day", yesterday)
	var day := int(gift_domain.call("step_for", str(_gs.call("today_key"))))
	var coins0 := _wallet()
	var want: Dictionary = DailyGiftDomain.ladder_reward(day)
	await _touch(gift.get_global_rect().get_center())
	await SmokeWait.until(func() -> bool:
		return str(_gs.get("last_daily_chest_day")) == str(_gs.call("today_key")) and bool(_menu.call("is_gift_open")), UI_SEC)
	var text := str(_menu.call("get_gift_text"))
	if text.contains("Tomorrow"):
		_fail("new day: a tap on the Gift tile after midnight should open the gift, not '%s'" % text)
	if str(_gs.call("today_key")) != str(_gs.get("last_daily_chest_day")):
		_fail("new day: the tap should claim today's chest")
	elif _wallet() - coins0 != int(want.coins):
		_fail("new day: day %d should pay %d coins (got %d)" % [day + 1, int(want.coins), _wallet() - coins0])
	await _close_gift()
	print("daily_gift_smoke: G2 new day without a page change — dot on resume, tap opens the gift")


# --- G4 · Pipov mali poklon na polju ---

func _anim() -> String:
	var actor: Variant = _pip.get("actor")
	if actor == null:
		return ""
	var body: AnimationPlayer = actor.get("body")
	return str(body.current_animation) if body != null else ""


## Tačka na tijelu Pipa koju ne pokriva spreman cvijet (inače bi tap brao).
func _pip_point() -> Vector2:
	var r := _pip.get_global_rect()
	var c: Dictionary = _field.get_script().get_script_constant_map()
	var body := r.grow_individual(-r.size.x * float(c["PIP_HIT_SIDE"]), -r.size.y * float(c["PIP_HIT_TOP"]), -r.size.x * float(c["PIP_HIT_SIDE"]), 0.0)
	for fy in [0.55, 0.4, 0.7, 0.25, 0.85]:
		for fx in [0.5, 0.35, 0.65, 0.2, 0.8]:
			var p := body.position + body.size * Vector2(fx, fy)
			if not _ready_flower_at(p):
				return p
	return Vector2(-1, -1)


func _ready_flower_at(p: Vector2) -> bool:
	var hit: Variant = _field.call("_spot_at", p)
	return hit != null and hit is SeasonFieldFlower and (hit as SeasonFieldFlower).is_ready_to_pick()


## Pip stoji (bez šetnje) da tačka dodira ostane na njemu.
func _hold_pip() -> void:
	_field.call("_restart_wander")
	_field.call("_stop_wander")
	await _frames(3)


func _part_pip(gift_domain: Variant) -> void:
	_field = _stage.get_node("%SeasonField") as Control
	_pip = _field.get("meadow_pip") as Control
	if _pip == null or not _pip.visible or _pip.get("actor") == null:
		_fail("G4: meadow Pip missing")
		return
	var today := str(_gs.call("today_key"))

	# 4 — Pip drži poklon; dodir ga preda.
	gift_domain.set("pip_day", "")
	_field.call("sync_pip_gift")
	await _frames(3)
	if str(_gs.call("pip_gift_kind")) != "daily":
		_fail("G4: Pip should hold today's small gift (kind '%s')" % _gs.call("pip_gift_kind"))
	if str(_field.call("pip_gift_shown")) != "daily":
		_fail("G4: the gift box above Pip should show (got '%s')" % _field.call("pip_gift_shown"))
	var bubble: Control = _field.call("pip_gift_bubble")
	if bubble == null or not bubble.is_visible_in_tree():
		_fail("G4: the gift bubble should be visible above Pip")
	elif bubble.get_global_rect().get_center().y > _pip.get_global_rect().position.y + _pip.size.y * 0.4:
		_fail("G4: the gift bubble should sit above Pip's head")
	await _hold_pip()
	var at := _pip_point()
	if at.x < 0.0:
		_fail("G4: no free point on Pip's body (ready flowers cover it)")
		return
	var coins0 := _wallet()
	var bag0: Dictionary = (_gs.get("seed_bag") as Dictionary).duplicate()
	await _touch(at, 0)
	if _anim() != "binky":
		_fail("G4: Pip should do a binky when he gives the gift (got '%s')" % _anim())
	if _wallet() - coins0 != DailyGiftDomain.PIP_COINS:
		_fail("G4: Pip's gift should pay %d coins (got %d)" % [DailyGiftDomain.PIP_COINS, _wallet() - coins0])
	var gain := _bag_gain(bag0)
	if gain.size() != 1 or int(gain.values()[0]) != DailyGiftDomain.PIP_SEEDS:
		_fail("G4: Pip's gift should add %d seed (got %s)" % [DailyGiftDomain.PIP_SEEDS, gain])
	elif str(_gs.call("season_of_type", str(gain.keys()[0]))) != SEASON:
		_fail("G4: Pip's seed should belong to the active season (%s)" % gain.keys()[0])
	if str(gift_domain.get("pip_day")) != today or str(_gs.call("pip_gift_kind")) != "":
		_fail("G4: the gift is taken for today")
	if str(_field.call("get_bubble_text")) != UiPopups.S_PIP_GIFT:
		_fail("G4: Pip should say '%s' (got '%s')" % [UiPopups.S_PIP_GIFT, _field.call("get_bubble_text")])
	if bool(_menu.call("is_gift_open")):
		_fail("G4: the small gift has no window")
	# Kutija iskoči i nestane (0,22 s).
	await SmokeWait.until(func() -> bool: return bubble == null or not bubble.visible, UI_SEC)
	if str(_field.call("pip_gift_shown")) != "" or (bubble != null and bubble.visible):
		_fail("G4: the gift box should be gone after the tap")
	await _reaction_done()

	# 5 — sljedeći dodir: stari niz, bez coina.
	_field.set("_pip_tap_ms", -1)
	await _hold_pip()
	at = _pip_point()
	coins0 = _wallet()
	await _touch(at, 0)
	if _anim() != "tap_giggle":
		_fail("G4: after the gift a tap starts the old chain (got '%s')" % _anim())
	if _wallet() != coins0:
		_fail("G4: only one Pip gift a day (wallet moved by %d)" % (_wallet() - coins0))
	await _reaction_done()

	# 6 — novi dan: kutija opet, dodir na samu kutiju je predaja.
	gift_domain.set("pip_day", DailyGiftDomain.days_ago(today, 1))
	_field.call("sync_pip_gift")
	await _hold_pip()
	if str(_field.call("pip_gift_shown")) != "daily":
		_fail("G4: next day Pip holds a new gift")
	elif bubble != null:
		var on_box := bubble.get_global_rect().get_center()
		if _ready_flower_at(on_box):
			print("daily_gift_smoke: G4 box tap skipped (a ready flower under the box)")
		else:
			coins0 = _wallet()
			await _touch(on_box, 0)
			if _wallet() - coins0 != DailyGiftDomain.PIP_COINS:
				_fail("G4: a tap on the gift box above Pip should hand it over")
			await _reaction_done()

	# 7 — tutorijal i zatvoreno polje: nema kutije.
	gift_domain.set("pip_day", "")
	_gs.set("tutorial_complete", false)
	_field.call("sync_pip_gift")
	await _frames(2)
	if str(_field.call("pip_gift_shown")) != "":
		_fail("G4: no gift box during the tutorial")
	_gs.set("tutorial_complete", true)
	_stage.call("close_season_field", false)
	await SmokeWait.until(func() -> bool: return not bool(_field.call("is_harvest_on")), UI_SEC)
	_field.call("sync_pip_gift")
	if str(_field.call("pip_gift_shown")) != "":
		_fail("G4: no gift box while the field is closed")
	if str(_gs.call("pip_gift_kind")) != "daily":
		_fail("G4: the gift still waits for the open field")
	gift_domain.set("pip_day", today)
	print("daily_gift_smoke: G4 Pip gift +%d C +%d seed, then tap_giggle; box tap; tutorial / closed field" % [
		DailyGiftDomain.PIP_COINS, DailyGiftDomain.PIP_SEEDS])


# --- G3 · „Pip te čeka" ---

func _part_comeback(gift_domain: Variant) -> void:
	var today := str(_gs.call("today_key"))
	_stage.call("open_season_field", SEASON, false)
	await SmokeWait.until(_field_live, 30.0)
	# Povratak se otkrije prvi put kad igra u danu pita za poklone; ovdje je mali poklon već uzet
	# (G4 dio) — povratak ipak čeka i ima prednost.
	gift_domain.set("pip_day", today)
	gift_domain.set("comeback_days", 0)
	gift_domain.set("last_seen_day", DailyGiftDomain.days_ago(today, 5))
	if str(_gs.call("pip_gift_kind")) != "comeback":
		_fail("G3: 5 days away → Pip should wait with a comeback gift (kind '%s')" % _gs.call("pip_gift_kind"))
		return
	if int(gift_domain.get("comeback_days")) != 5 or str(gift_domain.get("last_seen_day")) != today:
		_fail("G3: the pause should be 5 days and today is now seen")
	_field.call("sync_pip_gift")
	await _hold_pip()
	if str(_field.call("pip_gift_shown")) != "comeback":
		_fail("G3: Pip should hold the gold comeback box (got '%s')" % _field.call("pip_gift_shown"))
	var at := _pip_point()
	if at.x < 0.0:
		_fail("G3: no free point on Pip's body")
		return
	var coins0 := _wallet()
	var bag0: Dictionary = (_gs.get("seed_bag") as Dictionary).duplicate()
	await _touch(at, 0)
	if _anim() != "greet":
		_fail("G3: Pip should wave hello (greet), got '%s'" % _anim())
	if _wallet() - coins0 != DailyGiftDomain.COMEBACK_COINS:
		_fail("G3: the comeback gift pays %d coins (got %d)" % [DailyGiftDomain.COMEBACK_COINS, _wallet() - coins0])
	var gain := _bag_gain(bag0)
	if gain.size() != 1 or int(gain.values()[0]) != DailyGiftDomain.COMEBACK_SEEDS:
		_fail("G3: the comeback gift adds %d seeds of one type (got %s)" % [DailyGiftDomain.COMEBACK_SEEDS, gain])
	else:
		var t := str(gain.keys()[0])
		if int(_gs.call("get_seed_rarity", t)) < 2 or str(_gs.call("season_of_type", t)) != SEASON:
			_fail("G3: comeback seeds are a rare type of the active season (got %s)" % t)
	# Prozor se otvori tajmerom poslije Pipovog mahanja (main_menu._on_pip_gift_given).
	await SmokeWait.until(_gift_settled, UI_SEC)
	if not bool(_menu.call("is_gift_open")):
		_fail("G3: the 'Welcome back!' window should open after Pip's wave")
		return
	var text := str(_menu.call("get_gift_text"))
	if not text.contains(UiPopups.S_PIP_WELCOME_TITLE) or not text.contains(UiPopups.S_PIP_WELCOME_LINE):
		_fail("G3: window text should be 'Welcome back!' + 'Pip saved this for you' (got '%s')" % text)
	var modal: Object = _menu.get("reward_overlay")
	if modal.get("plate_icon") == null:
		_fail("G3: the window plate should carry Pip's head")
	var btn := _menu.get("_gift_button") as Control
	if btn == null or not btn.is_visible_in_tree():
		_fail("G3: Collect button missing")
	else:
		await SmokeWait.until(_gift_settled, UI_SEC)
		await _touch(btn.get_global_rect().get_center())
		await SmokeWait.until(func() -> bool: return not bool(_menu.call("is_gift_open")), UI_SEC)
		if bool(_menu.call("is_gift_open")):
			_fail("G3: Collect (finger tap) should close the window")
	if str(_gs.call("pip_gift_kind")) != "" or int(gift_domain.get("comeback_days")) != 0:
		_fail("G3: nothing more from Pip today (kind '%s')" % _gs.call("pip_gift_kind"))
	await _reaction_done()
	_menu.call("show_gift_tomorrow")
	await SmokeWait.until(_gift_settled, UI_SEC)
	if modal.get("plate_icon") != null:
		_fail("G3: Pip's head belongs only to the 'Welcome back!' window")
	await _close_gift()
	print("daily_gift_smoke: G3 comeback after 5 days → greet, Welcome back! +%d C, Collect" % DailyGiftDomain.COMEBACK_COINS)


## greske-katalog #233: Pip preda poklon za povratak, a igrač u tih 0,6 s otvori prozor poklona
## (tap na Gift). „Welcome back!" ranije je prebrisao taj prozor (isti PopupModal, novi sadržaj);
## sada čeka da se prozor zatvori, pa se pokaže.
func _part_comeback_waits() -> void:
	var got := {"kind": DailyGiftDomain.KIND_COMEBACK, "coins": DailyGiftDomain.COMEBACK_COINS,
		"seed_type": "", "added": 0, "seeds": 0, "rare": true, "days": 4}
	_menu.call("_on_pip_gift_given", got)
	_menu.call("show_gift_tomorrow")
	# Negativna provjera: „Welcome back!" kreće tajmerom od 0,6 s u vremenu igre, pa se i ovdje čeka
	# vrijeme igre (pod opterećenjem pravo vrijeme ne prati tajmer, #145).
	await SmokeWait.until_game(func() -> bool: return false, UiMotion.dur(0.6) + 0.8)
	var text := str(_menu.call("get_gift_text"))
	if not text.contains("Tomorrow"):
		_fail("G3 race: the open gift window must not be replaced by 'Welcome back!' (got '%s')" % text)
	await _close_gift()
	await SmokeWait.until(func() -> bool:
		return bool(_menu.call("is_gift_open")) and str(_menu.call("get_gift_text")).contains(UiPopups.S_PIP_WELCOME_TITLE), UI_SEC)
	if not bool(_menu.call("is_gift_open")) or not str(_menu.call("get_gift_text")).contains(UiPopups.S_PIP_WELCOME_TITLE):
		_fail("G3 race: 'Welcome back!' should open once the gift window is closed (got '%s')" % _menu.call("get_gift_text"))
	await _close_gift()
	print("daily_gift_smoke: G3 comeback waits for the open gift window")


func _done() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("daily_gift_smoke FAILED")
		quit(1)
		return
	print("daily_gift_smoke OK")
	quit(0)
