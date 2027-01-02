extends SceneTree

## Reduce motion audit b24 (2026-12-27): okine svaku animaciju koju je audit popravio i ispiše
## vrijednosti po frejmu (skala, položaj, prsten, broj letača…). Pokreni sa `--fixed-fps 60` —
## tweenovi tada napreduju isto u svakom pokretanju, pa je ispis uporediv prije / poslije izmjene:
##   bez Reduce motiona ispis mora biti identičan (ponašanje se nije promijenilo),
##   s Reduce motion ništa se ne pomjera (samo fade i informacija).
## Env: MM_RM=1 → Reduce motion uključen; MM_OUT=putanja → ispis i u fajl;
##      MM_SHOTS=folder → slike ključnih frejmova (samo s prozorom, ne headless).
## Pravi save se ne dira (CampSmokeUtil backup/restore); pokreći s APPDATA na scratch kopiji.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const S2 := "frost_orchard"

var _gs: Node
var _rm := false
var _lines: PackedStringArray = []
var _shots := ""
var _backup := ""
var _host: Control


## load(): -s skripta ne smije vezati klase koje zavise od autoloada pri parsiranju.
func _new(path: String) -> Object:
	return (load(path) as GDScript).new()


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _out(case_id: String, frame: int, vals: Array) -> void:
	var parts: PackedStringArray = []
	for v in vals:
		parts.append(_fmt(v))
	var line := "RMF|%s|%d|%s" % [case_id, frame, ",".join(parts)]
	_lines.append(line)
	print(line)


func _fmt(v: Variant) -> String:
	if v is float:
		return "%.3f" % float(v)
	if v is Vector2:
		var p := v as Vector2
		return "(%.1f;%.1f)" % [p.x, p.y]
	return str(v)


## Frejmovi 0..n-1 poslije okidača; `shots` = frejmovi za sliku (s prozorom).
func _sample(case_id: String, n: int, getter: Callable, shots: Array = []) -> void:
	for i in n:
		await process_frame
		_out(case_id, i, getter.call())
		if i in shots:
			await _shot("%s_f%02d" % [case_id, i])


func _shot(tag: String) -> void:
	if _shots.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	if img == null or img.is_empty():
		return
	img.save_png("%s/%s_%s.png" % [_shots, tag, "rm" if _rm else "full"])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _page(hub: Node, index: int) -> Node:
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node("Page_%d" % index)


func _run() -> void:
	_rm = OS.get_environment("MM_RM") == "1"
	_shots = OS.get_environment("MM_SHOTS")
	if not _shots.is_empty():
		DirAccess.make_dir_recursive_absolute(_shots)
	_gs = get_root().get_node("GameState")
	_gs.set("reduce_motion", _rm)
	print("reduce_motion_frames rm=%s" % str(_rm))
	await _standalone()
	await _in_hub()
	_gs.set("reduce_motion", false)
	var out_path := OS.get_environment("MM_OUT")
	if not out_path.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string("\n".join(_lines) + "\n")
		f.close()
	CampSmokeUtil.restore_save(self, _backup)
	print("reduce_motion_frames done (%d lines)" % _lines.size())
	quit(0)


# --- bez huba -------------------------------------------------------------------------------

func _standalone() -> void:
	_host = Control.new()
	_host.name = "RmfHost"
	_host.size = Vector2(1080, 1920)
	get_root().add_child(_host)
	await _frames(2)

	# Prsten kupovine na Buy dugmetu (Shop): coins.confirm → play.
	var b: Control = _new("res://scripts/ui/shop_buy_button.gd")
	b.set("size_key", "M")
	_host.add_child(b)
	b.position = Vector2(380, 820)
	b.call("configure", "coins.confirm", "500", "Yours", false)
	await _frames(2)
	b.call("configure", "play", "500", "Yours", true)
	await _sample("buy_ring", 45, func() -> Array:
		return [float(b.get("_ring_k")), b.scale.x, bool(b.call("is_buying"))], [6])
	b.queue_free()

	# „−N" ispod coin čipa.
	var float_pop: GDScript = load("res://scripts/ui/popup/float_pop.gd")
	var pop_ref: WeakRef = weakref(float_pop.call("spend_at", _host, Vector2(540, 300), "−500", null))
	await _sample("spend_pop", 40, func() -> Array:
		var pop := pop_ref.get_ref() as Control
		if pop == null:
			return ["freed"]
		return [pop.position.y, pop.modulate.a], [12])

	# Modal: ulaz pa izlaz.
	var modal: Control = (load("res://scripts/ui/popup/popup_modal.gd") as GDScript).new()
	_host.add_child(modal)
	modal.call("setup", "Test", "decision", true)
	modal.size = Vector2(1080, 1920)
	modal.call("open", true)
	var box_ref: WeakRef = weakref(modal.get("box"))
	var scrim_ref: WeakRef = weakref(modal.get("scrim"))
	var modal_vals := func() -> Array:
		var box := box_ref.get_ref() as Control
		var scrim := scrim_ref.get_ref() as Control
		if box == null or scrim == null:
			return ["freed"]
		return [box.scale.x, box.modulate.a, scrim.modulate.a]
	await _sample("modal_in", 18, modal_vals, [4])
	var modal_ref: WeakRef = weakref(modal)
	modal.call("close", true)
	await _sample("modal_out", 14, modal_vals)
	if modal_ref.get_ref() != null:
		(modal_ref.get_ref() as Node).queue_free()

	# Banner kraja runa.
	var banner: Control = _new("res://scripts/ui/popup/run_banner.gd")
	_host.add_child(banner)
	banner.size = Vector2(1080, 400)
	banner.position = Vector2(0, 700)
	banner.call("setup", true)
	banner.call("pop_in")
	await _sample("run_banner", 18, func() -> Array:
		return [banner.scale.x, banner.modulate.a])
	banner.queue_free()

	# Toast: kad prvi nestane, drugi klizne na njegovo mjesto.
	var toast: Control = _new("res://scripts/ui/popup/popup_toast.gd")
	toast.call("setup", 300.0, 30.0)
	_host.add_child(toast)
	var first: Control = toast.call("show_text", "One")
	var second_ref: WeakRef = weakref(toast.call("show_text", "Two"))
	await _frames(30)
	toast.call("_drop", first)
	await _sample("toast_push", 18, func() -> Array:
		var second := second_ref.get_ref() as Control
		if second == null:
			return ["freed"]
		return [second.position.y])
	toast.queue_free()

	# Najava levela u runu: ploča, pilula, let u čip, trzaj čipa.
	var chip := Control.new()
	chip.size = Vector2(200, 80)
	chip.position = Vector2(60, 60)
	_host.add_child(chip)
	var intro: Control = _new("res://scripts/run/run_level_intro.gd")
	_host.add_child(intro)
	intro.call("play", 14, false, 102.0, chip)
	var sub: Control = intro.get("_sub")
	await _sample("level_intro", 75, func() -> Array:
		return [intro.position, intro.scale.x, sub.position.y, chip.scale.x, intro.modulate.a], [5, 50])
	intro.queue_free()
	chip.queue_free()

	# Pregled izgleda (Ormar / Shop Looks) bez Pipovog riga: ukras staze bez pokreta skoči na tap.
	var prev: Control = _new("res://scripts/ui/item_preview.gd")
	prev.size = Vector2(400, 400)
	prev.position = Vector2(340, 1100)
	_host.add_child(prev)
	prev.call("configure", "trail", {}, {}, "country_bloom")
	await _frames(2)
	prev.call("hop")
	await _sample("preview_hop", 22, func() -> Array:
		return [float(prev.get("_hop_k"))], [8])
	prev.queue_free()
	_host.queue_free()
	await _frames(2)


# --- hub ------------------------------------------------------------------------------------

func _in_hub() -> void:
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 900)
	_gs.set("last_daily_chest_day", "")
	_gs.set("seed_bag", {"clover": 40, "daisy": 30})
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash["pumpkin"] = 3
	stash["tulip"] = 2
	var d: Object = _gs.get("level_path_domain")
	d.call("reset")
	d.call("set_level", "country_bloom", 3)
	CampSmokeUtil.camp_without_arena_jump()
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _frames(240)
	var hub: Node = current_scene
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(20)
	var home := _page(hub, MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")

	# Puls coin čipa (nema coina).
	var coin_chip := hub.get("coin_chip") as Control
	hub.call("pulse_coin_chip")
	await _sample("coin_pulse", 24, func() -> Array:
		var ring := coin_chip.get_node_or_null("CoinPulseRing") as Control
		return [coin_chip.scale.x, ring.modulate.a if ring != null else -1.0], [3])

	# „−N" ispod čipa u hubu.
	hub.call("show_coin_spend_pop", 500)
	var hub_pop: Control = null
	for ch in hub.get_children():
		if ch.get_script() == load("res://scripts/ui/popup/float_pop.gd"):
			hub_pop = ch
	var hub_pop_ref: WeakRef = weakref(hub_pop)
	hub_pop = null
	await _sample("hub_spend_pop", 40, func() -> Array:
		var hp := hub_pop_ref.get_ref() as Control
		if hp == null:
			return ["freed"]
		return [hp.position.y, hp.modulate.a], [10])

	# Prsten kupovine na kartici sezone (Home).
	stage.call("show_season", "country_bloom", false)
	await _frames(10)
	var content: Node = (stage.get("season_card") as Node).get("content")
	content.call("_play_buying")
	await _sample("home_ring", 45, func() -> Array:
		return [float(content.get("_ring_k"))], [6])
	content.call("_stop_buying")

	# Skok Pipa na Level Pathu.
	stage.call("open_season_field", "country_bloom", false)
	await _frames(20)
	stage.call("open_level_path", false)
	await _frames(30)
	var path: Node = stage.get("level_path")
	var slot := path.get("_pip_slot") as Node2D
	path.call("play_hop", 3, 4)
	await _sample("path_hop", 70, func() -> Array:
		return [slot.position, slot.modulate.a, str(path.call("stone_state", 4))], [25])
	await _frames(20)
	stage.call("close_level_path", false)
	stage.call("close_season_field", false)
	await _frames(10)

	# Ormar: zatvaranje sheeta.
	var ws: Node = home.get("wardrobe_sheet")
	if ws != null:
		ws.call("open", "country_bloom", false)
		await _frames(20)
		var sheet := ws.get("_sheet") as Control
		ws.call("close", true)
		await _sample("wardrobe_close", 24, func() -> Array:
			return [sheet.position.y, bool(ws.call("is_open"))])
		await _frames(10)

	# Camp: prelaz taba, Sell all novčići, prasak otključavanja sezone.
	hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(30)
	var camp := _page(hub, MetaHubPages.CAMP)
	camp.call("_on_tab_pressed", "flowers")
	var tab_nodes: Array = camp.call("_tab_nodes", true)
	var tab0 := tab_nodes[0] as Control
	await _sample("camp_tab", 20, func() -> Array:
		return [tab0.position.x, tab0.modulate.a])
	camp.call("_on_tab_pressed", "seeds")
	await _frames(20)
	camp.call("_fly_sell_all_coins", Vector2(540, 1300), 5)
	var stream := hub.get_node_or_null("CoinStream")
	await _sample("camp_sell_all", 36, func() -> Array:
		return [int(stream.get("launched")) if stream != null else -1], [4])
	await _frames(20)
	var frost: Object = _gs.call("get_season_def", S2)
	_gs.set("wallet_coins", int(frost.get("coins_cost")))
	_gs.set("garden_crystal_stash", {"pumpkin": int(frost.get("t3_flowers_required"))})
	camp.call("refresh_for_meta_hub")
	await _frames(6)
	var card := camp.get_node("%SeasonLinkCard") as Control
	card.call("_on_unlock_clicked")
	await _sample("camp_burst", 50, func() -> Array:
		return [float(card.get("_burst")), bool(card.get("_unlocking"))], [8])
	await _frames(20)

	# Shop: prelaz taba i palac trake.
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	await _frames(30)
	var shop := _page(hub, MetaHubPages.SHOP)
	shop.call("select_tab", "looks", false)
	await _frames(4)
	shop.call("select_tab", "boosters", true)
	var page := shop.call("page_node", "boosters") as Control
	var bar := shop.call("get_tab_bar") as Node
	await _sample("shop_tab", 20, func() -> Array:
		return [page.position.x, page.modulate.a, float(bar.get("_thumb_x"))])
