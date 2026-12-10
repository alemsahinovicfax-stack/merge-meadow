extends SceneTree

## Dev (FIX-TEL-8d-1): slike ekrana gdje se raritet pokazuje bojom — Camp Seeds / Flowers
## (r1 / r2 / r3), Trade bar s odabirom, Season link (besplatna + plaćena), Arena sa sjemenkama
## r1 / r2 / r3 u T1 i T2 (+ puls i partner prsten), „You need more seeds!" i Shop Merge Hint.
## Pokretanje BEZ --headless (treba renderer):
##   godot --path game --rendering-driver opengl3 -s scripts/dev/rarity_8d1_capture.gd -- prije
## Argument iza „--" je prefiks (prije / poslije); PNG ide u $MM_OUT ili
## docs/06-production/fix-tel-8-slike/8d1_<prefiks>_<ime>.png.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _svp: SubViewport
var _out := ""
var _prefix := "prije"
## Drugi argument „shop" = samo kartica Merge Hint (brzo).
var _only := ""
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _capture(shot: String, crop: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if crop.size.x > 0:
		img = img.get_region(crop)
	img.save_png(_out.path_join("8d1_%s_%s.png" % [_prefix, shot]))
	print("captured ", shot)


func _page(hub: Node, index: int) -> Node:
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_prefix = str(args[0])
	if args.size() > 1:
		_only = str(args[1])
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/06-production/fix-tel-8-slike").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("wallet_coins", 30)
	_gs.set("garden_crystal_stash", {"clover": 3, "tulip": 2, "pumpkin": 5})
	_gs.set("seed_bag", {"clover": 13, "daisy": 3, "tulip": 6, "sunflower": 2, "pumpkin": 9})
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	var hub := (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(hub)
	await _frames(30)
	if _only == "shop":
		await _shop_card()
		CampSmokeUtil.restore_save(self, _backup)
		quit(0)
		return

	# --- Camp ---
	hub.call("go_to_page", MetaHubPages.CAMP, false)
	await create_timer(0.8).timeout
	var camp := _page(hub, MetaHubPages.CAMP)
	camp.call("refresh_for_meta_hub")
	await _frames(12)
	await _capture("camp_seeds")
	camp.call("_on_seed_chip_pressed", "tulip")
	await create_timer(0.4).timeout
	await _capture("camp_trade_bar")
	camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	await create_timer(0.6).timeout
	await _capture("camp_flowers")
	camp.call("_on_crystal_chip_pressed", "pumpkin")
	await create_timer(0.4).timeout
	await _capture("camp_flowers_trade")
	# Plaćena sezona: sve besplatne otključane.
	var unlocked: Array = _gs.get("unlocked_seasons")
	for def in SeasonCatalog.free_defs_sorted():
		if not unlocked.has(def.id):
			unlocked.append(def.id)
	_gs.set("unlocked_seasons", unlocked)
	_gs.call("clear_owned_paid_seasons")
	camp.call("refresh_for_meta_hub")
	await create_timer(0.6).timeout
	await _capture("camp_season_paid")
	_gs.call("reset_seasons_to_s1")
	_gs.set("garden_crystal_stash", {"clover": 3, "tulip": 2, "pumpkin": 5})
	camp.call("refresh_for_meta_hub")
	await create_timer(0.4).timeout

	# --- Arena ---
	hub.call("go_to_page", MetaHubPages.ARENA, false)
	await create_timer(1.0).timeout
	var arena := _page(hub, MetaHubPages.ARENA)
	var ctrl: Node = arena
	if not ctrl.has_method("_on_bag_clicked"):
		for n in arena.find_children("*", "", true, false):
			if n.has_method("_on_bag_clicked"):
				ctrl = n
				break
	# „You need more seeds!" — u vreći nijedna vrsta nema 4.
	_gs.set("seed_bag", {"clover": 2, "tulip": 3, "pumpkin": 1})
	ctrl.call("_show_need_more_seeds_overlay")
	await create_timer(0.6).timeout
	await _capture("arena_need_seeds")
	ctrl.call("_hide_need_more_overlay")
	await _frames(4)
	# Polje: r1 / r2 / r3 u T1 i T2 (ručno, bez sipanja).
	var entries := []
	var id := 9000
	for t in ["clover", "tulip", "pumpkin"]:
		for tier in [1, 1, 2]:
			id += 1
			entries.append({"chip_id": id, "type_id": t, "tier": tier})
	_gs.set("seed_bag", {"clover": 20, "tulip": 20, "pumpkin": 20})
	ctrl.set("_session_open", true)
	var spawned: Array = ctrl.call("_spawn_poured_chips", entries)
	for c in spawned:
		(c as Control).visible = true
		if c.has_method("_ensure_art"):
			c.call("_ensure_art")
	await create_timer(0.8).timeout
	if spawned.size() >= 6:
		spawned[3].set("pulse_highlight", true)
		spawned[4].set("pulse_highlight", true)
		spawned[0].set("magnet_partner", true)
	await create_timer(0.3).timeout
	await _capture("arena_chips")
	ctrl.call("_clear_field_chips")
	await _frames(4)

	await _shop_card()
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


## Shop Merge Hint — sama kartica na tamnoj podlozi.
func _shop_card() -> void:
	for n in _svp.get_children():
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	var holder := Control.new()
	holder.size = Vector2(1080, 1920)
	_svp.add_child(holder)
	var bg := ColorRect.new()
	bg.color = Color("#4E3F5A")
	bg.size = holder.size
	holder.add_child(bg)
	# load() u toku rada: skripta kartice vidi autoloade tek kad je stablo podignuto.
	var card: Control = (load("res://scripts/ui/shop_booster_card.gd") as GDScript).new()
	card.position = Vector2(24, 200)
	card.size = Vector2(1032, 560)
	holder.add_child(card)
	card.call("setup", MonetizationConfig.BOOSTER_MERGE_HINT)
	await _frames(10)
	await _capture("shop_merge_hint", Rect2i(0, 160, 1080, 640))
	holder.queue_free()
