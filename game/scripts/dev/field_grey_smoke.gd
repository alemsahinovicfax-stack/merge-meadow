extends SceneTree

## FIX-TEL-8b (2026-12-09): ubrani cvijet mora posiviti ODMAH, bez obzira na Pipa i Arenu.
## Bug s telefona: „nekad cvijet ne posivi dok ne odem s Homea i vratim se". Uzrok: berba
## (play_pick) je postavljala sivi ★1 tek u callbacku na kraju tweena, a Pipovo njuškanje
## (play_sniff → _kill_fx) je ubijalo taj tween → cvijet ostane šaren iako je u GameStateu ubran.
##  A. Pip stoji odmah pored cvijeta → tap → poslije trajanja berbe cvijet je siv (i prikazan siv).
##  B. Tap pa odmah _start_sniff_idle na isti cvijet → i dalje siv.
##  C. Nasumično njuškanje (_pick_sniff_flower) nikad ne bira cvijet koji se upravo bere.
##  D. Arena: nova vrsta uzgojena do ★3 (grown++), pa tap na drugi cvijet PRIJE refresh_growth
##     (berba je prepisivala potpis rostera → nova vrsta se ne izgradi) → refresh_growth → novo
##     mjesto je cvijet; tap na novi (tek izrastao) cvijet s Pipom pored → siv.
##  E. Tap tokom rasta (play_grow) i nudge / grow / sniff tokom berbe ne ostave šaren cvijet.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
## Berba traje naklon + latice (0,8 s) + rast izdanka (0,32 s); čekamo malo duže.
const PICK_WAIT := 1.5

var _backup := ""
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("field_grey_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


## Stanje, ne vrijeme (#115): pritisak i puštanje u istom frejmu — polje broji tap samo do
## TAP_MS = 650 ms po satu, a 2 frejma pod opterećenjem traju i duže. Berba je sinhrona s puštanjem;
## `after` frejmova poslije (0 = provjera odmah, dok berba sigurno još traje).
func _tap(pos: Vector2, after: int = 1) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	root.push_input(down, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	root.push_input(up, true)
	await _frames(after)


func _flower(field: Node, spot: int) -> Control:
	return field.get_node_or_null("MeadowSpot_%d" % spot) as Control


func _spots_of_type(gs: Node, type_id: String) -> Array[int]:
	var out: Array[int] = []
	var spots: Array = load("res://scripts/visual/ui_seasons.gd").spots("country_bloom")
	var roster: Array = (gs.call("get_season_def", "country_bloom")).seed_type_ids
	for i in spots.size():
		if str(roster[int(spots[i][3])]) == type_id:
			out.append(i)
	return out


## Prikazana faza (ono što igrač vidi), ne samo logika.
func _shown_tier(fl: Control) -> int:
	if fl.has_method("get_shown_tier"):
		return int(fl.call("get_shown_tier"))
	return int(fl.get("plant_tier"))


## Čeka kraj animacije cvijeta (stroj zna biti spor kad paralelno rade drugi testovi).
## Stanje, ne vrijeme (#115): rok 10 s (bio 4 s) — gornja granica za zagušen laptop.
func _settle(fl: Control) -> void:
	await SmokeWait.until(func() -> bool:
		return fl == null or not is_instance_valid(fl) or not bool(fl.call("is_fx_playing")), 10.0)


func _check_grey(fl: Control, what: String) -> void:
	if fl == null or not is_instance_valid(fl):
		_fail("%s: flower missing" % what)
		return
	await _settle(fl)
	var logic := int(fl.get("plant_tier")) == 1 and bool(fl.get("grey"))
	var shown := _shown_tier(fl) == 1 and fl.material != null
	if not logic or not shown:
		_fail("%s: picked bloom must be a grey T1 sprout (tier %d grey %s shown tier %d material %s)" % [
			what, int(fl.get("plant_tier")), str(fl.get("grey")), _shown_tier(fl), str(fl.material != null)])


## Pip stoji tačno na mjestu za njuškanje tog cvijeta i „šeta" (FSM nije NONE).
func _pip_next_to(field: Node, fl: Control) -> void:
	field.call("_stop_wander")
	var pip := field.get("meadow_pip") as Control
	pip.visible = true
	pip.position = field.call("_pip_pos_for_flower", fl)
	field.set("_pip_state", 1)


## Pip daleko od cvijeta (dotrčaće — tween), FSM šeta.
func _pip_far_from(field: Node, fl: Control) -> void:
	field.call("_stop_wander")
	var pip := field.get("meadow_pip") as Control
	pip.visible = true
	var near: Vector2 = field.call("_pip_pos_for_flower", fl)
	var bounds: Rect2 = field.call("_pip_bounds")
	pip.position = Vector2(bounds.end.x if near.x < bounds.get_center().x else bounds.position.x, near.y)
	field.set("_pip_state", 1)


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	await process_frame
	gs.set("tutorial_complete", true)
	gs.set("reduce_motion", false)
	gs.set("skip_debug_season_unlock", true)
	gs.call("reset_seasons_to_s1")
	gs.call("set_active_season", "country_bloom")
	var harvest = gs.get("field_harvest")
	harvest.reset()
	if harvest.get("seed_roll") != null:
		# Sjeme uz berbu ne smije mijenjati ovaj test (deterministički: bez sjemena).
		harvest.set("seed_roll", func() -> float: return 1.0)
	var grown: Dictionary = gs.get("crystal_stash_domain").grown
	grown.clear()
	for t in ["clover", "daisy", "buttercup", "tulip", "pumpkin"]:
		grown[t] = 1
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	var menu: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if menu == null:
		_fail("hub never loaded")
		CampSmokeUtil.restore_save(self, _backup)
		quit(1)
		return
	await _frames(2)
	var stage: Node = menu.get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	await _wait(1.5)
	var field: Control = stage.get_node("%SeasonField")
	# Stanje, ne vrijeme (#115): tapovi rade tek kad polje prima dodir (rok 10 s).
	await SmokeWait.until(func() -> bool: return bool(field.call("is_harvest_on")), 10.0)
	if not bool(field.call("has_kit")):
		_fail("country_bloom must have a kit (sniff bows the flower only with a kit)")

	# --- A: Pip odmah pored cvijeta ---
	var a_spot: int = _spots_of_type(gs, "pumpkin")[0]
	var fa := _flower(field, a_spot)
	_pip_next_to(field, fa)
	await _tap(fa.get_global_rect().get_center())
	if int(gs.call("field_spot_stage", "country_bloom", a_spot)) != 0:
		_fail("A: tap must pick the spot")
	await _wait(PICK_WAIT)
	await _check_grey(_flower(field, a_spot), "A (Pip right next to the bloom)")

	# --- B: tap pa odmah njuškanje istog cvijeta ---
	var b_spot: int = _spots_of_type(gs, "tulip")[0]
	var fb := _flower(field, b_spot)
	_pip_far_from(field, fb)
	await _tap(fb.get_global_rect().get_center())
	await _frames(2)
	field.set("_last_sniff_id", fb.get_instance_id())
	field.call("_start_sniff_idle")
	await _wait(0.3)
	field.call("_start_sniff_idle")
	await _wait(PICK_WAIT)
	await _check_grey(_flower(field, b_spot), "B (sniff right after the tap)")

	# --- C: nasumično njuškanje ne bira cvijet koji se bere ---
	var c_spot: int = _spots_of_type(gs, "daisy")[0]
	var fc := _flower(field, c_spot)
	_pip_far_from(field, fc)
	await _tap(fc.get_global_rect().get_center())
	field.call("_stop_wander")
	var hit := 0
	for _i in 80:
		field.set("_last_sniff_id", 0)
		if field.call("_pick_sniff_flower") == fc:
			hit += 1
	if hit > 0:
		_fail("C: random sniff picked the bloom that is being picked (%d / 80)" % hit)
	await _wait(PICK_WAIT)
	await _check_grey(_flower(field, c_spot), "C")

	# --- E: nudge / grow / sniff usred berbe ---
	var e_spot: int = _spots_of_type(gs, "buttercup")[0]
	var fe := _flower(field, e_spot)
	_pip_far_from(field, fe)
	await _tap(fe.get_global_rect().get_center())
	await _wait(0.1)
	fe.call("play_nudge")
	fe.call("play_grow")
	fe.call("play_sniff")
	await _wait(PICK_WAIT)
	await _check_grey(_flower(field, e_spot), "E (nudge / grow / sniff during the pick)")

	# --- D: Arena spoji novu vrstu dok je polje otvoreno ---
	var sun_spots := _spots_of_type(gs, "sunflower")
	if _flower(field, sun_spots[0]) != null:
		_fail("D: sunflower must start as soil")
	grown["sunflower"] = 1
	# Igrač tapne drugi cvijet prije nego polje pročita Arenu (berba je prepisivala potpis).
	var d_spot: int = _spots_of_type(gs, "clover")[0]
	var fd := _flower(field, d_spot)
	_pip_far_from(field, fd)
	# Stanje, ne vrijeme (#115): tap bez frejma poslije, refresh_growth i provjera odmah — berba (0,8 s)
	# pod opterećenjem završi za 2–3 frejma, pa bi „1 + 2 frejma" provjeravalo već gotovu berbu.
	await _tap(fd.get_global_rect().get_center(), 0)
	# Povratak iz Arene usred berbe: nova gradnja čeka kraj berbe (ne briše animaciju) …
	field.call("refresh_growth")
	if not is_instance_valid(fd) or fd.is_queued_for_deletion() or not bool(fd.call("is_picking")):
		_fail("D: a rebuild must not cut a running pick")
	# … pa se izgradi sama (pick_finished), bez novog refresh_growth.
	if is_instance_valid(fd):
		await _settle(fd)
	# Stanje, ne vrijeme (#115): gradnja ide odloženo poslije kraja berbe — čekaj novo mjesto (rok 5 s),
	# ne 0,4 s (anketa polja je tek svakih 15 s, pa ne prikriva grešku).
	await SmokeWait.until(func() -> bool: return _flower(field, sun_spots[0]) != null, 5.0)
	var sun := _flower(field, sun_spots[0])
	if sun == null:
		_fail("D: a bloom merged in the Arena must grow on the field (pick hid the roster change)")
	await _check_grey(_flower(field, d_spot), "D (picked before the Arena refresh)")
	if sun != null:
		# Novi cvijet (možda još raste) + Pip odmah pored → tap → siv.
		_pip_next_to(field, sun)
		await _tap(sun.get_global_rect().get_center())
		if int(gs.call("field_spot_stage", "country_bloom", sun_spots[0])) != 0:
			_fail("D: the new bloom must be pickable")
		await _wait(PICK_WAIT)
		await _check_grey(_flower(field, sun_spots[0]), "D (new Arena bloom, Pip next to it)")

	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("field_grey_smoke FAILED")
		quit(1)
		return
	print("field_grey_smoke OK")
	quit(0)
