extends SceneTree

## Build 24 · § 8.5 (D2): slike za pod-plan docs/06-production/build-24/pip-polje.md — Pip na Home
## polju usred sezonske interakcije (po jedna za 7 puštenih sezona), idle varijanta, kihanje,
## divljenje novom cvijetu i Reduce motion (samo lice, bez rekvizita). Klip se zaustavi na trenutku
## kad se rekvizit vidi. Uz svaku sliku i 3× uvećanje oko Pipa (`_zoom`).
## Treba pravo crtanje (ne headless): prozor van ekrana, --audio-driver Dummy, APPDATA = kopija.
## PNG ide u $MM_OUT/<MM_TAG>_<slika>.png.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PAID := ["moonlit_warren", "coral_tide", "starfall_glade"]
const ZOOM := 3.0
## [slika, sezona, klip, trenutak (s)]
const SHOTS := [
	["1_cb_butterfly", "country_bloom", "cb_butterfly", 1.28],
	["2_fo_snowflake", "frost_orchard", "fo_snowflake", 0.9],
	["3_lm_firefly", "lantern_meadow", "lm_firefly", 2.2],
	["4_ac_leafhat", "amber_canopy", "ac_leafhat", 2.0],
	["5_mw_moon", "moonlit_warren", "mw_moon", 1.6],
	["6_ct_shell", "coral_tide", "ct_shell", 1.8],
	["7_sg_petal", "starfall_glade", "sg_petal", 1.5],
	["8_idle_periscope", "country_bloom", "periscope", 1.2],
	["9_sneeze", "country_bloom", "sneeze", 0.8],
]

var _out := ""
var _tag := "shot"
var _gs: Node
var _stage: Node
var _field: Control
var _pip: Control


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := _out.path_join("%s_%s.png" % [_tag, shot])
	img.save_png(path)
	# Uvećanje: platno 3× oko Pipa u punoj rezoluciji prozora (ne razvučen isječak) — prozor ne
	# može biti viši od ekrana, a rekvizit (leptir 33 × 27) je u prozoru od 900 px tek par piksela.
	var keep := root.canvas_transform
	var r := _pip.get_global_rect()
	var c := r.get_center() + Vector2(0.0, -r.size.y * 0.25)
	var v := root.get_visible_rect().size * 0.5
	root.canvas_transform = Transform2D(0.0, Vector2(ZOOM, ZOOM), 0.0, v - c * ZOOM)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_%s_zoom.png" % [_tag, shot]))
	root.canvas_transform = keep
	await process_frame
	print("captured %s" % path)


func _open(sid: String) -> void:
	_stage.call("close_season_field", false)
	await _frames(3)
	_gs.call("set_active_season", sid)
	_stage.call("open_season_field", sid, false)
	await _wait(1.6)
	_field = _stage.get_node("%SeasonField")
	_pip = _field.get("meadow_pip")


## Pip stane (FSM bez tajmera), odigra klip i zaustavi se na trenutku t.
func _freeze(anim: String, t: float) -> void:
	_field.call("_stop_wander")
	_pip.call("play_life", anim, -80.0)
	var actor: UiPip = _pip.get("actor")
	# Ne seek(): klip ima dva ključa `visible` u t = 0 (0 pa 1) i skok uzme prvi — rekvizit bi
	# ostao skriven. Malim koracima kao u igri, bez frejma između, pa stani.
	var done := 0.0
	while done < t:
		var dt := minf(1.0 / 60.0, t - done)
		actor.body.advance(dt)
		done += dt
	actor.body.pause()
	await _frames(3)
	print("  %s @ %.1f s: clip %s props %s" % [anim, t, str(_pip.call("current_clip")), str(_pip.call("visible_props"))])


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_user_data_dir()
	_tag = OS.get_environment("MM_TAG") if not OS.get_environment("MM_TAG").is_empty() else "shot"
	print("  @ window %s viewport %s" % [str(DisplayServer.window_get_size()), str(root.get_visible_rect().size)])
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("mark_tutorial_complete")
	_gs.set("reduce_motion", false)
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	var dom: Object = _gs.get("seasons_domain")
	for id in ["frost_orchard", "lantern_meadow", "amber_canopy"]:
		(dom.get("unlocked") as Array).append(id)
	for id in PAID:
		(dom.get("owned_paid") as Array).append(id)
	var grown: Dictionary = _gs.get("crystal_stash_domain").get("grown")
	for row in SHOTS:
		var def = _gs.call("get_season_def", str(row[1]))
		for t in def.seed_type_ids:
			grown[str(t)] = 2
	_gs.call("set_active_season", "country_bloom")
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	var hub: Node = get_nodes_in_group("meta_hub")[0]
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.6)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_stage = host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	var open_sid := ""
	for row in SHOTS:
		if str(row[1]) != open_sid:
			open_sid = str(row[1])
			await _open(open_sid)
		await _freeze(str(row[2]), float(row[3]))
		await _shot(str(row[0]))
	# Divljenje: Pip stoji uz cvijet u prednjem redu.
	await _open("country_bloom")
	var fl: SeasonFieldFlower = null
	for c in _field.get_children():
		if c is SeasonFieldFlower and not c.is_queued_for_deletion():
			fl = c
	if fl != null:
		_field.call("_stop_wander")
		_field.call("_set_pip_feet", _field.call("_slot_for_flower", fl, _field.call("pip_feet")))
		await _freeze("admire", 0.7)
		await _shot("10_admire")
	# Reduce motion: isti leptir — samo lice, rekvizita nema.
	_gs.set("reduce_motion", true)
	_field.call("_place_pip_home")
	await _freeze("cb_butterfly", 1.28)
	await _shot("11_rm_butterfly")
	_gs.set("reduce_motion", false)
	quit(0)
