extends SceneTree

## U3b · slike pozornice „Auto Merge" za poređenje s mockupom (shop-boosters/png/auto-*.png):
## pozornica 984 × 880 u SubViewportu (sa oznakom i okvirom), Lv 2 u trenucima mockupa (čekanje,
## nišan, let, spoj), Reduce motion mirne slike i vinjete kartice (980 × 300, Lv 1 i Lv 4).
## Treba prozor (renderer), ne --headless:
##   powershell -File u3b-godot.ps1 -Script res://scripts/dev/boost_stage_arena_capture.gd -Window -Env "MM_PNG_DIR=C:/…/arena_png"

## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
var K_UiShopV2: GDScript

var K_UiBoosts: GDScript

const STAGE_PATH := "res://scripts/ui/boosts/boost_stage_automerge.gd"

var _dir := ""
var _gs: Node


func _initialize() -> void:
	K_UiShopV2 = load("res://scripts/visual/ui_shop_v2.gd")
	K_UiBoosts = load("res://scripts/visual/ui_boosts.gd")
	call_deferred("_run")


func _run() -> void:
	_dir = OS.get_environment("MM_PNG_DIR")
	if _dir.is_empty():
		_dir = OS.get_user_data_dir().path_join("arena_png")
	DirAccess.make_dir_recursive_absolute(_dir)
	_gs = root.get_node_or_null("GameState")
	_gs.reduce_motion = false
	var vp = _viewport(Vector2i(K_UiBoosts.STAGE))
	var stage := await _stage(vp, 2, false)
	for shot: Array in [["wait", 4.5], ["aim", 6.12], ["flight", 6.466], ["merge", 6.75], ["pour", 0.3], ["vacuum", 13.25]]:
		stage.seek(float(shot[1]))
		await _save(vp, "auto_%s" % str(shot[0]))
	# Reduce motion: tri mirne slike
	_gs.reduce_motion = true
	stage.play()
	var timer := stage.get_node("StillTimer") as Timer
	for i in 3:
		stage.overlay.queue_redraw()
		await _save(vp, "auto_rm_%d" % i)
		timer.timeout.emit()
	stage.stop()
	_gs.reduce_motion = false
	# vinjete kartice (kao boost_track_card._Bake)
	for lv in [1, 4]:
		var cvp = _viewport(Vector2i(K_UiBoosts.VIGNETTE))
		var card := await _stage(cvp, lv, true)
		card.seek(card.vignette_time())
		card.position = -card.vignette_offset()
		await _save(cvp, "auto_vignette_lv%d" % lv)
	print("boost_stage_arena_capture OK -> %s" % _dir)
	quit(0)


func _viewport(px: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = px
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = K_UiShopV2.CREAM
	bg.size = Vector2(px)
	vp.add_child(bg)
	return vp


func _stage(vp: SubViewport, lv: int, vignette: bool) -> Control:
	var stage := (load(STAGE_PATH) as Script).new() as Control
	stage.track = "automerge"
	stage.level = lv
	stage.vignette_mode = vignette
	vp.add_child(stage)
	var frames := 0
	while not stage.prepare_tick() and frames < 3000:
		frames += 1
		await process_frame
	stage.set_level(lv)
	return stage


func _save(vp: SubViewport, file: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var path := _dir.path_join(file + ".png")
	img.save_png(path)
	print("  %s" % path)
