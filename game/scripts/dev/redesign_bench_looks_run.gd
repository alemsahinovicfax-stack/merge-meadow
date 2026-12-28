extends RefCounted

## Dev (redesign bench) · efekat 3: Shop › Looks pop-up — „snimak runa" (shop-looks/spec.md § 5.4,
## 5.4a, 10) i bina skina Pip Blossom (§ 5.3, najteža bina).
## Snimak runa: bina 377 × 529 dp, pejzaž sezone (ui-art season_cards) u dva krila (lijevi i desni
## rub umjetnine), kadar 279 × 401 dp (krem + tinta okvir, uglovi tražila, vinjeta), u kadru PRAVI
## run kod: LaneBackground (Season Kit staza, slojevi nacrtani jednom, skrol pomjera), UiPip `top`
## `run_gallop` (box 150 kao u runu), 4 coina (coin_visual.gd), 2 prepreke (obstacle_visual.gd);
## kamera 500 px igre prati Pipa (0,6 · pomak, glatko), staza 520 px/s, Pip sam mijenja trake (swish
## iz ui-art lane_swish.svg), smjena sezone svakih 3,2 s (granica dolazi odozgo sa stazom, pejzaž se
## pretopi 0,5 s), ≤ 30 živih čestica pejzaža, parallax krila pri pomaku kamere.
## Faza 2 (MM_PHASE, podrazumijevano; shop-looks.md § Pokret, zvuk i FPS, clip.js): swish izbačen;
## pejzaž dobija 24 − ambijent staze te sezone (UiSeasons.AMBIENT_MAX), naizmjenično lijevo / desno
## krilo; novi pejzaž se pretopi 0,22 s (UiHomeV3.SWAP_SEC), a stari dotle stoji (alfa 1, ništa se
## ne animira), pa se skloni. Parallax krila ostaje (tako je i u fazi 2).
## Varijante (looks_run): layers_nodes (5 slojeva × 2 krila, čestice Sprite2D + GDScript),
## layers_shader (5 × 2, čestice u vertex shaderu), baked_shader (pečeno: iza kadra 1 + ispred 1
## tekstura po krilu), subvp_baked_shader (kadar kroz SubViewport 1080 × 718 + isječak kamere).
## looks_switch: smjena sezone — rebuild_sync (apply_theme + učitavanje pejzaža u frejmu smjene),
## prepared (sljedeća sezona se sprema unaprijed: slike u WorkerThreadPool, tekstura po frejmu,
## apply_theme rezervne staze 1 s prije), prebuilt8 (svih 8 unaprijed — memorija), prepared_split
## (kao prepared, a pejzaž se gradi po komad u frejmu prije smjene: ljuska, jedna tekstura krila,
## čestice krila; i apply_theme rezervne staze ide u 4 frejma — isti koraci kao
## LaneBackground._build_kit: daleki sloj, bliski sloj, pločica staze, ambijent + slojevi);
## prepared_fine (kao prepared_split, a daleki i bliski sloj i pločica staze se grade red po red,
## spajanje mreže je svoj komad, počinje 1,6 s prije smjene — emulacija postepenog API-ja u
## LaneBackground).
## looks_stage: bina Pip Blossom (6 slojeva ui-art skin_stages/blossom, UiPip blossom stage_idle,
## 18 latica) — latice nodes vs shader; baked2 = sky + back + ground + side pečeni u JEDAN sloj iza
## Pipa, front ostaje ispred (latice shader); baked2_crop = isto, a front isječen na svoj vidljivi
## pravougaonik (get_used_rect).

const KIT := preload("res://scripts/dev/redesign_bench_kit.gd")
const LANE_SCRIPT := preload("res://scripts/visual/lane_background.gd")
const COIN_SCRIPT := preload("res://scripts/run/coin_visual.gd")
const OBSTACLE_SCRIPT := preload("res://scripts/run/obstacle_visual.gd")

const DP := 2.6667
const STAGE := Rect2(37, 235, 1005, 1411)
const FRAME := Rect2(117, 107, 771, 1096)
const FRAME_INSET := 13.0
const CAM_W := 500.0
const SPEED := 520.0
const SWITCH_SEC := 3.2
const LANE_SEC := 1.1
const PIP_BOX := 150.0
const WING_MARGIN := 32.0
const PARALLAX := {"sky": 0.12, "far": 0.3, "mid": 0.55, "near": 0.8, "rim": 1.0}
const WING_LIVE := 15
const LIVE_MAX := 24
const SWAP_SEC := 0.22

var _host: Control
var _root: Control
var _stage: Control
var _case := ""
var _variant := ""
var _rm := false
var _size := Vector2.ZERO
var _info := ""
var _time := 0.0
var _tick: Node
var _ka := 1.0
var _k := 1.0
var _view := Vector2.ZERO
var _orig_season := ""
# Kadar
var _screen: Control
var _world: Node2D
var _svp: SubViewport
var _svp_view: TextureRect
var _svp_atlas: AtlasTexture
var _lanes: Array = []
var _lane_cur: Sprite2D
var _lane_next: Sprite2D
var _next_clip: Control
var _boundary := -1.0
var _pip: UiPip
var _pip_lane := 1
var _pip_x := 540.0
var _pip_from := 540.0
var _pip_t := 1.0
var _swish: Sprite2D
var _swish_t := 9.0
var _cam := 540.0
var _coins: Array[Node2D] = []
var _obstacles: Array[Node2D] = []
var _next_lane_t := 0.6
var _season_i := 0
var _next_switch := SWITCH_SEC
var _chip: Label
var _pill: Control
# Pejzaž
var _land_back: Control
var _land_front: Control
var _lands: Dictionary = {}
var _land_cur: Dictionary = {}
var _land_old: Dictionary = {}
var _fade := 1.0
var _parts_nodes: Array = []
var _prep: Dictionary = {}
var _hitch_ms: Array[float] = []
var _piece_ms: Array[float] = []
var _theme_ms: Array[float] = []
var _theme_piece_ms: Array[float] = []
var _theme_by: Dictionary = {}
var _frame_by: Dictionary = {}
var _mark := ""
var _prev_tick_us := 0
var _split_late := 0
var _stage_layers := 0
var _tex_bytes := 0
# Bina skina
var _stage_petals: Array = []


func cases() -> Array:
	return [
		{"id": "looks_run", "variants": ["layers_nodes", "layers_shader", "baked_shader", "subvp_baked_shader"], "rm": [false, true], "secs": 6.4},
		{"id": "looks_switch", "variants": ["rebuild_sync", "prepared", "prebuilt8", "prepared_split", "prepared_fine"], "rm": [false], "secs": 9.6},
		{"id": "looks_stage", "variants": ["nodes", "shader", "baked2", "baked2_crop"], "rm": [false, true], "secs": 4.0},
	]


func info() -> String:
	var hitch := ""
	if not _hitch_ms.is_empty():
		var mx := 0.0
		var sum := 0.0
		for h in _hitch_ms:
			mx = maxf(mx, h)
			sum += h
		hitch = ", smjena sezone u frejmu %.1f ms prosj. / %.1f ms max (×%d)" % [sum / _hitch_ms.size(), mx, _hitch_ms.size()]
	hitch += _ms_stats("komad pripreme", _piece_ms) + _ms_stats("apply_theme staze", _theme_ms)
	hitch += _ms_stats("komad apply_theme", _theme_piece_ms)
	if not _theme_by.is_empty():
		var parts: Array[String] = []
		for n in _theme_by:
			var l: Array = _theme_by[n]
			var mx := 0.0
			for v in l:
				mx = maxf(mx, float(v))
			parts.append("%s %.1f" % [n, mx])
		hitch += " [max po komadu: %s]" % ", ".join(parts)
	if not _frame_by.is_empty():
		var fr: Array[String] = []
		for n in _frame_by:
			var l: Array = _frame_by[n]
			l.sort()
			fr.append("%s %.1f / %.1f (×%d)" % [n, l[l.size() / 2], l[l.size() - 1], l.size()])
		hitch += ", trajanje frejma medijan / max: %s" % ", ".join(fr)
	if _split_late > 0:
		hitch += ", %d× pejzaž nije stigao (ostatak u frejmu smjene)" % _split_late
	if _case == "looks_stage":
		hitch += ", slojeva bine %d" % _stage_layers
	return "%s, teksture pejzaža %.1f MB%s" % [_info, _tex_bytes / 1048576.0, hitch]


func _ms_stats(label: String, list: Array[float]) -> String:
	if list.is_empty():
		return ""
	var mx := 0.0
	var sum := 0.0
	for v in list:
		mx = maxf(mx, v)
		sum += v
	return ", %s %.2f ms prosj. / %.2f max (×%d)" % [label, sum / list.size(), mx, list.size()]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func prepare(size: Vector2) -> void:
	_size = size
	_ka = STAGE.size.y / KIT.ART_H
	for key in ["classic", "blossom"]:
		var guard := 0
		while not UiPip.atlas_ready(key) and guard < 600:
			UiPip.request_atlas(key)
			await _tree().process_frame
			guard += 1
	for s in KIT.SEASONS:
		for mode in ["layers", "baked"]:
			_wing_images(s, mode)
		_live_parts(s)
	if not KIT.p2():
		_swish_image()
	_blossom_images()
	_blossom_behind()
	# Budžet čestica po sezoni (staza + pejzaž) — u log, za dokument.
	var parts_log: Array[String] = []
	for s in KIT.SEASONS:
		var lp: Array = _live_parts(s)
		parts_log.append("%s %d+%d/%d" % [s, lane_ambient_count(s), (lp[0] as Array).size(), (lp[1] as Array).size()])
	print("looks čestice (faza %d, staza + pejzaž lijevo / desno): %s" % [KIT.phase(), ", ".join(parts_log)])


# ── Pejzaž: slike krila (keš PNG) ────────────────────────────────────────────

func _groups(mode: String) -> Dictionary:
	if mode == "baked":
		return {"back": ["sky", "far", "mid", "near"], "front": ["rim"]}
	return {"sky": ["sky"], "far": ["far"], "mid": ["mid"], "near": ["near"], "rim": ["rim"]}


## {group: [Image lijevo, Image desno]} — krila su isječci umjetnine u skali bine (+ margina za parallax).
func _wing_images(season: String, mode: String) -> Dictionary:
	var out := {}
	var wing_w := int(STAGE.size.x * 0.5 + WING_MARGIN)
	var groups := _groups(mode)
	for g in groups:
		var full: Array = []
		var names: Array = groups[g]
		var make_full := func() -> Image:
			if full.is_empty():
				full.append(KIT._compose_layers(season, names, _ka, "full"))
			return full[0]
		var left := KIT.cached_image("land_%s_%s_L_%d" % [season, g, int(_ka * 1000.0)], func() -> Image:
			var im: Image = make_full.call()
			return im.get_region(Rect2i(0, 0, wing_w, im.get_height())))
		var right := KIT.cached_image("land_%s_%s_R_%d" % [season, g, int(_ka * 1000.0)], func() -> Image:
			var im: Image = make_full.call()
			return im.get_region(Rect2i(im.get_width() - wing_w, 0, wing_w, im.get_height())))
		out[g] = [left, right]
	return out


## Živi dijelovi pejzaža: fx-* iz season_cards koji padaju u vidljiva krila.
## Faza 1: ≤ 15 po krilu. Faza 2: ukupno 24 − ambijent staze, naizmjenično lijevo / desno (clip.js).
func _live_parts(season: String) -> Array:
	var all: Array = KIT.card_parts(season, _ka)
	var wing_art := (STAGE.size.x * 0.5 + WING_MARGIN) / _ka
	var left: Array = []
	var right: Array = []
	var p2 := KIT.p2()
	for p in all:
		var kind := int(p["kind"])
		if kind > KIT.K.STREAK:
			continue
		var cx := float(p["cx"])
		if cx < KIT.ART_X0 + wing_art and (p2 or left.size() < WING_LIVE):
			left.append(p)
		elif cx > KIT.ART_X0 + KIT.ART_W - wing_art and (p2 or right.size() < WING_LIVE):
			right.append(p)
	if not p2:
		return [left, right]
	var budget := maxi(0, LIVE_MAX - lane_ambient_count(season))
	var keep: Array = [[], []]
	var lists := [left, right]
	var i := 0
	while budget > 0:
		var any := false
		for w in 2:
			if i < (lists[w] as Array).size() and budget > 0:
				(keep[w] as Array).append(lists[w][i])
				budget -= 1
				any = true
		if not any:
			break
		i += 1
	return keep


static var _amb_count: Dictionary = {}


## Broj čestica ambijenta staze u sezoni (SeasonAmbient na LaneBackgroundu, ≤ AMBIENT_MAX).
static func lane_ambient_count(season: String) -> int:
	if _amb_count.has(season):
		return int(_amb_count[season])
	var n := 0
	var run: Dictionary = UiSeasons.run_def(season)
	if not run.is_empty():
		for entry in UiSeasons.ambient_layers(run.get("ambient", {})):
			n += (entry["parts"] as Array).size()
	_amb_count[season] = n
	return n


var _swish_tex: Texture2D


func _swish_image() -> Texture2D:
	if _swish_tex != null:
		return _swish_tex
	var img := KIT.cached_image("lane_swish_300", func() -> Image:
		var svg := KIT.read_text(KIT.art_dir().path_join("meadow_tint/motifs/lane_swish.svg")) if KIT.has_art() else ""
		var im := KIT.raster(svg, 1.0)
		if im == null:
			im = Image.create(300, 160, false, Image.FORMAT_RGBA8)
			im.fill_rect(Rect2i(40, 70, 210, 12), Color(1, 1, 1, 0.8))
		return im)
	_swish_tex = ImageTexture.create_from_image(img)
	return _swish_tex


# ── Gradnja ──────────────────────────────────────────────────────────────────

func build(case_id: String, variant: String, rm: bool, host: Control, size: Vector2) -> void:
	_case = case_id
	_variant = variant
	_rm = rm
	_host = host
	_size = size
	_time = 0.0
	_ka = STAGE.size.y / KIT.ART_H
	_k = (FRAME.size.x - 2.0 * FRAME_INSET) / CAM_W
	_view = Vector2(CAM_W, (FRAME.size.y - 2.0 * FRAME_INSET) / _k)
	_orig_season = GameState.active_season_id
	_lanes.clear()
	_coins.clear()
	_obstacles.clear()
	_parts_nodes.clear()
	_stage_petals.clear()
	_lands.clear()
	_land_cur = {}
	_land_old = {}
	_prep = {}
	_hitch_ms.clear()
	_piece_ms.clear()
	_theme_ms.clear()
	_theme_piece_ms.clear()
	_theme_by = {}
	_frame_by = {}
	_mark = ""
	_prev_tick_us = 0
	_split_late = 0
	_stage_layers = 0
	_tex_bytes = 0
	_fade = 1.0
	_season_i = 0
	_next_switch = SWITCH_SEC
	_boundary = -1.0
	_pip_lane = 1
	_pip_x = UiRun.lane_x(1, 1080.0)
	_pip_from = _pip_x
	_pip_t = 1.0
	_swish_t = 9.0
	_swish = null
	_cam = 540.0
	_next_lane_t = 0.6
	_svp = null
	_root = Control.new()
	_root.name = "LooksBench"
	_root.size = size
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_root)
	_build_sheet()
	var t0 := Time.get_ticks_usec()
	if case_id == "looks_stage":
		_build_skin_stage()
	else:
		_build_run()
	_tick = _Ticker.new()
	_tick.owner_ref = self
	_root.add_child(_tick)
	_info = "bina %dx%d, kadar %dx%d (pogled %dx%d px igre, k %.3f), gradnja %.1f ms (pejzaž %.1f ms)" % [
		int(STAGE.size.x), int(STAGE.size.y), int(FRAME.size.x), int(FRAME.size.y), int(_view.x), int(_view.y), _k,
		(Time.get_ticks_usec() - t0) / 1000.0, _info_land_ms]


## Headless provjera (redesign_bench_check.gd): šta faza 2 ne smije imati. Prazno = u redu.
func phase_check() -> Array[String]:
	var out: Array[String] = []
	if not KIT.p2():
		return out
	if _swish != null:
		out.append("faza 2: swish postoji")
	for s in KIT.SEASONS:
		var lp: Array = _live_parts(s)
		var n: int = (lp[0] as Array).size() + (lp[1] as Array).size()
		var amb := lane_ambient_count(s)
		if n + amb > LIVE_MAX:
			out.append("faza 2: %s pejzaž %d + staza %d > %d" % [s, n, amb, LIVE_MAX])
	return out


func teardown() -> void:
	GameState.active_season_id = _orig_season
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_lanes.clear()
	_lands.clear()


## Ostatak sheeta (zastor, papir, kontrole, ime, opis, dugme) — statično, kao u igri.
func _build_sheet() -> void:
	var scrim := ColorRect.new()
	scrim.color = Color(0.24, 0.13, 0.26, 0.48)
	scrim.size = _size
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(scrim)
	var sb := KIT.box(Color("fff8f0"), 75, 7)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	_root.add_child(KIT.panel(sb, Rect2(0, 75, _size.x, _size.y - 75)))
	_root.add_child(KIT.panel(KIT.box(Color("2d3436"), 7), Rect2(_size.x * 0.5 - 59, 110, 118, 13)))
	_root.add_child(KIT.panel(KIT.box(Color("fff8f0"), 64, 5), Rect2(_size.x - 160, 95, 128, 128)))
	var y := STAGE.end.y + 32.0
	for i in 8:
		_root.add_child(KIT.panel(KIT.box(Color.from_hsv(i / 8.0, 0.35, 0.8), 27, 5 if i != 0 else 9, Color("e8c44a") if i == 0 else Color("2d3436")), Rect2(150 + i * 112, y + 10, 75, 75)))
	var nm := KIT.label("Moonbeam lanes", 69, 900)
	nm.position = Vector2(48, y + 130)
	_root.add_child(nm)
	var ds := KIT.label("Tints the run lanes · every season", 40, 650)
	ds.position = Vector2(48, y + 230)
	_root.add_child(ds)
	var btn := KIT.panel(KIT.box(Color("e8c44a"), 44, 7, Color("2d3436"), 11), Rect2(48, _size.y - 230, _size.x - 96, 139))
	btn.add_child(KIT.label("  1,200", 50, 900))
	_root.add_child(btn)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.position = STAGE.position
	_stage.size = STAGE.size
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)


func _build_run() -> void:
	var land_mode := "baked" if _variant.contains("baked") or _case == "looks_switch" else "layers"
	var parts_mode := "nodes" if _variant.ends_with("nodes") else "shader"
	# Iza kadra: krila pejzaža.
	_land_back = Control.new()
	_land_back.name = "LandBack"
	_land_back.size = STAGE.size
	_land_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_land_back)
	# Kadar.
	var frame_sb := KIT.box(Color("fff8f0"), 59, 0, Color("2d3436"), 24)
	_stage.add_child(KIT.panel(frame_sb, FRAME))
	_screen = Control.new()
	_screen.name = "Screen"
	_screen.position = FRAME.position + Vector2(FRAME_INSET, FRAME_INSET)
	_screen.size = FRAME.size - Vector2(FRAME_INSET, FRAME_INSET) * 2.0
	_screen.clip_contents = true
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_screen)
	_world = Node2D.new()
	_world.name = "World"
	if _variant.begins_with("subvp"):
		_svp = SubViewport.new()
		_svp.size = Vector2i(1080, int(ceilf(_view.y)))
		_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_svp.transparent_bg = false
		_screen.add_child(_svp)
		_svp.add_child(_world)
		_svp_atlas = AtlasTexture.new()
		_svp_atlas.atlas = _svp.get_texture()
		_svp_view = TextureRect.new()
		_svp_view.texture = _svp_atlas
		_svp_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_svp_view.stretch_mode = TextureRect.STRETCH_SCALE
		_svp_view.size = _screen.size
		_svp_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_screen.add_child(_svp_view)
	else:
		_world.scale = Vector2(_k, _k)
		_screen.add_child(_world)
	# Staze: tekuća + sljedeća (u clipu koji raste odozgo) ili svih 8. Kit se gradi u _ready iz
	# GameState.active_season_id, pa se svaka staza doda u stablo odmah poslije postavljanja sezone.
	var seasons := KIT.SEASONS
	var all_ready := _variant == "prebuilt8" or _case == "looks_run"
	var count := 8 if all_ready else 2
	_next_clip = Control.new()
	_next_clip.name = "NextClip"
	_next_clip.clip_contents = true
	_next_clip.size = Vector2(1080, 0)
	_next_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in count:
		GameState.active_season_id = seasons[i % seasons.size()]
		var lane: Sprite2D = LANE_SCRIPT.new()
		lane.name = "Lane_%d" % i
		# Bez gotove staze (rebuild_sync / prepared) rezervna nema sezonu: gradi se pri smjeni.
		lane.set_meta("season", GameState.active_season_id if (i == 0 or all_ready) else "")
		lane.visible = i == 0
		lane.process_mode = Node.PROCESS_MODE_INHERIT if i == 0 else Node.PROCESS_MODE_DISABLED
		_lanes.append(lane)
		if i == 0:
			_world.add_child(lane)
			_world.add_child(_next_clip)
		else:
			_next_clip.add_child(lane)
	GameState.active_season_id = seasons[0]
	# LaneBackground u _ready stavlja z_index = −10 (u runu je ispod svega). Ovdje je unutar
	# Control-a pop-upa: −10 bi je spustilo ispod papira sheeta (nevidljiva, a i dalje se crta).
	for l in _lanes:
		l.z_index = 0
	_lane_cur = _lanes[0]
	# Prepreke, coini, swish, Pip.
	for i in 2:
		var holder := _ObsHolder.new()
		holder.kind = "stone" if i == 0 else "stump"
		holder.add_child(OBSTACLE_SCRIPT.new())
		holder.position = Vector2(UiRun.lane_x(i * 2, 1080.0), -120.0 - i * 380.0)
		_world.add_child(holder)
		_obstacles.append(holder)
	for i in 4:
		var c: Node2D = COIN_SCRIPT.new()
		c.position = Vector2(UiRun.lane_x((i + 1) % 3, 1080.0), -40.0 - i * 190.0)
		_world.add_child(c)
		_coins.append(c)
	if not KIT.p2():
		_swish = Sprite2D.new()
		_swish.texture = _swish_image()
		_swish.modulate.a = 0.0
		_world.add_child(_swish)
	_pip = UiPip.new()
	_pip.view = "top"
	_pip.skin = "classic"
	_pip.follow_equipped = false
	_pip.box_px = PIP_BOX
	_pip.position = Vector2(_pip_x, _view.y - 150.0)
	_world.add_child(_pip)
	_pip.set_loop("run_gallop")
	# Ispred kadra: ivica pejzaža (rim) i živi dijelovi; čip sezone i pilula granice.
	_land_front = Control.new()
	_land_front.name = "LandFront"
	_land_front.size = STAGE.size
	_land_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border := KIT.box(Color(0, 0, 0, 0), 59, 13, Color("fff8f0"))
	border.draw_center = false
	_stage.add_child(KIT.panel(border, FRAME))
	_stage.add_child(_corners())
	_stage.add_child(_land_front)
	_chip = KIT.label(SeasonCatalog.get_def(seasons[0]).display_name if SeasonCatalog.get_def(seasons[0]) != null else seasons[0], 35, 800)
	var chip_bg := KIT.panel(KIT.box(Color(1, 1, 1, 0.85), 30, 4), Rect2(_screen.size.x * 0.5 - 200, 20, 400, 70))
	chip_bg.add_child(_chip)
	_screen.add_child(chip_bg)
	_pill = KIT.panel(KIT.box(Color("fff8f0"), 30, 4), Rect2(_screen.size.x * 0.5 - 180, -100, 360, 64))
	_pill.add_child(KIT.label("Next season", 32, 800))
	_screen.add_child(_pill)
	# Pejzaži.
	var t0 := Time.get_ticks_usec()
	if _variant == "prebuilt8":
		for s in seasons:
			_lands[s] = _make_land(s, land_mode, parts_mode)
	else:
		_lands[seasons[0]] = _make_land(seasons[0], land_mode, parts_mode)
		if _case == "looks_run":
			_lands[seasons[1]] = _make_land(seasons[1], land_mode, parts_mode)
	_land_cur = _lands[seasons[0]]
	_show_land(_land_cur, 1.0)
	_info_land_ms = (Time.get_ticks_usec() - t0) / 1000.0


var _info_land_ms := 0.0


func _corners() -> Control:
	var c := _Corners.new()
	c.position = FRAME.position
	c.size = FRAME.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Pejzaž sezone: {back: Control (krila iza kadra), front: Control (rim + čestice), layers: [[TextureRect, faktor]], parts: […]}.
func _make_land(season: String, land_mode: String, parts_mode: String, images: Dictionary = {}) -> Dictionary:
	var job := _land_job(season, land_mode, parts_mode, images)
	for st in job["steps"]:
		(st as Callable).call()
	return job["land"]


## Pejzaž kao niz koraka (ljuska + isječci, jedna tekstura krila po koraku, čestice krila):
## _make_land ih izvrši odmah, prepared_split po jedan u frejmu prije smjene.
func _land_job(season: String, land_mode: String, parts_mode: String, images: Dictionary = {}) -> Dictionary:
	if images.is_empty():
		images = _wing_images(season, land_mode)
	var land := {"season": season, "layers": [], "parts": [], "mats": [], "clips": []}
	var steps: Array[Callable] = []
	steps.append(func() -> void: _land_shell(land, season))
	for side in 2:
		for g in images:
			var pair: Array = images[g]
			var img: Image = pair[side]
			var group := str(g)
			steps.append(func() -> void: _land_layer(land, side, group, img))
		steps.append(func() -> void: _land_parts(land, season, side, parts_mode))
	return {"land": land, "steps": steps, "next": 0}


## Jedan korak posla pejzaža (prepared_split); vrijeme koraka ide u _piece_ms.
func _land_step(job: Dictionary) -> void:
	var steps: Array = job["steps"]
	var i: int = job["next"]
	if i >= steps.size():
		return
	var tb := Time.get_ticks_usec()
	(steps[i] as Callable).call()
	_piece_ms.append((Time.get_ticks_usec() - tb) / 1000.0)
	job["next"] = i + 1


func _land_done(job: Dictionary) -> bool:
	return int(job["next"]) >= (job["steps"] as Array).size()


func _land_shell(land: Dictionary, season: String) -> void:
	var back := Control.new()
	back.name = "Land_%s" % season
	back.size = STAGE.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.visible = false
	_land_back.add_child(back)
	var front := Control.new()
	front.name = "LandFront_%s" % season
	front.size = STAGE.size
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.visible = false
	_land_front.add_child(front)
	land["back"] = back
	land["front"] = front
	var half := STAGE.size.x * 0.5
	for side in 2:
		var bclip := _wing_clip(side, half)
		back.add_child(bclip)
		var fclip := _wing_clip(side, half)
		front.add_child(fclip)
		land["clips"].append([bclip, fclip])


func _land_layer(land: Dictionary, side: int, g: String, img: Image) -> void:
	var half := STAGE.size.x * 0.5
	var wing_w := half + WING_MARGIN
	var tex := ImageTexture.create_from_image(img)
	_tex_bytes += img.get_width() * img.get_height() * 4
	var tr := TextureRect.new()
	tr.texture = tex
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_x := -WING_MARGIN * 0.5 if side == 0 else -(wing_w - half) + WING_MARGIN * 0.5
	tr.position = Vector2(base_x, 0)
	var is_front: bool = g == "rim" or g == "front"
	var clips: Array = land["clips"][side]
	((clips[1] if is_front else clips[0]) as Control).add_child(tr)
	var fac: float = PARALLAX.get(g, 0.4 if g == "back" else 1.0)
	land["layers"].append([tr, fac, base_x])


## Živi dijelovi u jednom krilu.
func _land_parts(land: Dictionary, season: String, side: int, parts_mode: String) -> void:
	var half := STAGE.size.x * 0.5
	var parts: Array = _live_parts(season)[side]
	if parts.is_empty():
		return
	var fclip: Control = (land["clips"][side] as Array)[1]
	var origin := Vector2.ZERO if side == 0 else Vector2(-(KIT.ART_W * _ka - half), 0)
	var at := KIT.pack_atlas(parts)
	if parts_mode == "shader":
		var pm := KIT.particle_mesh(parts, at["regions"], at["size"], _ka, origin)
		var mi := MeshInstance2D.new()
		mi.mesh = pm["mesh"]
		mi.texture = at["tex"]
		var mat := ShaderMaterial.new()
		mat.shader = _particle_shader()
		mat.set_shader_parameter("params", pm["params"])
		mat.set_shader_parameter("k", _ka)
		mat.set_shader_parameter("still", 1.0 if _rm else 0.0)
		mi.material = mat
		fclip.add_child(mi)
		land["mats"].append(mat)
		land["layers"].append([mi, 1.0, 0.0])
	else:
		var regions: Array = at["regions"]
		for pi in parts.size():
			var p: Dictionary = parts[pi]
			var s := Sprite2D.new()
			var atex := AtlasTexture.new()
			atex.atlas = at["tex"]
			atex.region = regions[pi]
			s.texture = atex
			fclip.add_child(s)
			land["parts"].append({"s": s, "p": p, "base": origin + Vector2(float(p["cx"]) - KIT.ART_X0, float(p["cy"])) * _ka})


static var _psh: Shader


static func _particle_shader() -> Shader:
	if _psh == null:
		_psh = KIT.particle_shader()
	return _psh


func _wing_clip(side: int, half: float) -> Control:
	var c := Control.new()
	c.clip_contents = true
	c.position = Vector2(0 if side == 0 else half, 0)
	c.size = Vector2(half, STAGE.size.y)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Faza 2: stari pejzaž stane dok se novi pretapa (čestice ne idu dalje, ne broje se dvaput).
func _freeze_land(land: Dictionary) -> void:
	if land.is_empty():
		return
	land["frozen"] = true
	for mat in land["mats"]:
		(mat as ShaderMaterial).set_shader_parameter("still", 1.0)


func _show_land(land: Dictionary, alpha: float) -> void:
	if land.is_empty():
		return
	for key in ["back", "front"]:
		var c: Control = land[key]
		c.visible = alpha > 0.001
		c.modulate.a = alpha
	for p in land["parts"]:
		(p["s"] as Sprite2D).visible = alpha > 0.001


func _free_land(land: Dictionary) -> void:
	if land.is_empty():
		return
	for key in ["back", "front"]:
		var c: Control = land[key]
		if is_instance_valid(c):
			c.queue_free()


# ── Bina skina Pip Blossom ───────────────────────────────────────────────────

func _blossom_images() -> Dictionary:
	var out := {}
	var kb := STAGE.size.y / 1080.0
	for layer in ["sky", "back", "ground", "side", "front"]:
		out[layer] = KIT.cached_image("blossom_%s_%d" % [layer, int(kb * 1000.0)], func() -> Image:
			var svg := ""
			if KIT.has_art():
				svg = KIT.read_text(KIT.art_dir().path_join("skin_stages/blossom/layers/%s.svg" % layer))
			var im := KIT.raster(svg, kb)
			if im == null:
				im = KIT.fallback_layer("country_bloom", "sky" if layer == "sky" else "near", kb)
			return im)
	return out


## sky + back + ground + side u jednoj slici (u igri: jedan PNG po bini, pečen pri izradi umjetnosti).
func _blossom_behind() -> Image:
	var kb := STAGE.size.y / 1080.0
	return KIT.cached_image("blossom_behind_%d" % int(kb * 1000.0), func() -> Image:
		var imgs := _blossom_images()
		var base: Image = (imgs["sky"] as Image).duplicate() as Image
		base.convert(Image.FORMAT_RGBA8)
		for layer in ["back", "ground", "side"]:
			var im: Image = (imgs[layer] as Image).duplicate() as Image
			im.convert(Image.FORMAT_RGBA8)
			base.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
		return base)


func _blossom_parts(kb: float) -> Array:
	var parts: Array = []
	if KIT.has_art():
		var svg := KIT.read_text(KIT.art_dir().path_join("skin_stages/blossom/layers/fx.svg"))
		var i := 0
		for e in KIT.find_elements(svg, "fx-petal-\\d+"):
			var bb := KIT.element_bbox(str(e["text"]))
			var p := KIT._part(KIT.FX["petal"], str(e["id"]), bb, i, KIT.element_image(str(e["text"]), bb, kb))
			parts.append(p)
			i += 1
	if parts.is_empty():
		for i in 18:
			var bb := Rect2(Vector2(100 + i * 50, 600 + (i % 4) * 60), Vector2(20, 14))
			parts.append(KIT._part(KIT.FX["petal"], "fx-petal-%d" % i, bb, i, KIT.sparkle_image(int(20 * kb))))
	return parts


func _build_skin_stage() -> void:
	var kb := STAGE.size.y / 1080.0
	var imgs := _blossom_images()
	var x0 := (STAGE.size.x - 1080.0 * kb) * 0.5
	var baked := _variant.begins_with("baked2")
	var behind: Array = [_blossom_behind()] if baked else [imgs["sky"], imgs["back"], imgs["ground"], imgs["side"]]
	for im in behind:
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(im)
		_tex_bytes += (im as Image).get_width() * (im as Image).get_height() * 4
		tr.position = Vector2(x0, 0)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(tr)
		_stage_layers += 1
	_pip = UiPip.new()
	_pip.view = "front"
	_pip.skin = "blossom"
	_pip.follow_equipped = false
	_pip.box_px = 410.0 * kb
	_pip.position = Vector2(x0 + (480.0 + 60.0) * kb, 880.0 * kb)
	_stage.add_child(_pip)
	_pip.set_loop("stage_idle")
	var front := TextureRect.new()
	var front_img: Image = imgs["front"]
	var front_at := Vector2(x0, 0)
	if _variant == "baked2_crop":
		var used := front_img.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			front_img = front_img.get_region(used)
			front_at += Vector2(used.position)
	front.texture = ImageTexture.create_from_image(front_img)
	_tex_bytes += front_img.get_width() * front_img.get_height() * 4
	front.position = front_at
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(front)
	_stage_layers += 1
	var parts := _blossom_parts(kb)
	var at := KIT.pack_atlas(parts)
	# Bina ima −60 preklop (viewBox −60): x umjetnosti 0 je na x0 + 60·kb; kit računa od −80.
	var origin := Vector2(x0 + (60.0 - 80.0) * kb, 0)
	if _variant != "nodes":
		var pm := KIT.particle_mesh(parts, at["regions"], at["size"], kb, origin)
		var mi := MeshInstance2D.new()
		mi.mesh = pm["mesh"]
		mi.texture = at["tex"]
		var mat := ShaderMaterial.new()
		mat.shader = _particle_shader()
		mat.set_shader_parameter("params", pm["params"])
		mat.set_shader_parameter("k", kb)
		mat.set_shader_parameter("still", 1.0 if _rm else 0.0)
		mi.material = mat
		_stage.add_child(mi)
	else:
		var regions: Array = at["regions"]
		for pi in parts.size():
			var p: Dictionary = parts[pi]
			var s := Sprite2D.new()
			var atex := AtlasTexture.new()
			atex.atlas = at["tex"]
			atex.region = regions[pi]
			s.texture = atex
			_stage.add_child(s)
			_stage_petals.append({"s": s, "p": p, "base": origin + Vector2(float(p["cx"]) - KIT.ART_X0, float(p["cy"])) * kb, "k": kb})
	_info_land_ms = 0.0


# ── Petlja ───────────────────────────────────────────────────────────────────

func step(t: float) -> void:
	_time = t


func tick(delta: float) -> void:
	if _case == "looks_stage":
		_tick_parts(_stage_petals, 0.0)
		return
	# Teardown je već očistio staze (Ticker živi do kraja frejma — queue_free).
	if _world == null or _lanes.is_empty():
		return
	var now_us := Time.get_ticks_usec()
	if _mark != "" and _prev_tick_us > 0:
		if not _frame_by.has(_mark):
			_frame_by[_mark] = []
		(_frame_by[_mark] as Array).append((now_us - _prev_tick_us) / 1000.0)
	_mark = ""
	_prev_tick_us = now_us
	var dt := 0.0 if _rm else delta
	_tick_lanes(dt)
	_tick_pip(delta)
	_tick_camera(delta)
	_tick_seasons(delta)
	var par := 0.0 if _rm else clampf((_cam - 540.0) / 162.0, -1.0, 1.0) * 11.0 * DP
	for land in [_land_cur, _land_old]:
		if land.is_empty():
			continue
		for l in land["layers"]:
			var node: CanvasItem = l[0]
			if node is Control:
				(node as Control).position.x = float(l[2]) - par * float(l[1])
			else:
				(node as Node2D).position.x = -par * float(l[1])
		if not bool(land.get("frozen", false)):
			_tick_parts(land["parts"], -par)


func _tick_parts(list: Array, dx: float) -> void:
	for e in list:
		var p: Dictionary = e["p"]
		var st := KIT.anim_state(p, _time, _rm)
		var s: Sprite2D = e["s"]
		var k: float = e.get("k", _ka)
		var piv := Vector2(0.0, st[6]) * k
		s.position = e["base"] + Vector2(st[0], st[1]) * k + Vector2(dx, 0)
		s.rotation_degrees = st[2]
		s.scale = Vector2(st[3], st[4])
		s.offset = -piv / Vector2(maxf(0.01, st[3]), maxf(0.01, st[4])) if st[6] != 0.0 else Vector2.ZERO
		s.modulate.a = st[5]


func _tick_lanes(dt: float) -> void:
	var d := SPEED * dt
	if d > 0.0:
		for lane in _lanes:
			if (lane as Node).process_mode != Node.PROCESS_MODE_DISABLED:
				lane.add_scroll(d)
	var pip_y := _pip.position.y
	for c in _coins:
		c.position.y += d
		if c.position.y > _view.y + 60.0:
			c.position.y -= 4.0 * 190.0
			c.position.x = UiRun.lane_x(int(absf(c.position.y * 7.0 + _time * 13.0)) % 3, 1080.0)
			c.visible = true
		elif c.visible and absf(c.position.y - pip_y) < 40.0 and absf(c.position.x - _pip_x) < 60.0:
			c.visible = false
	for o in _obstacles:
		o.position.y += d
		if o.position.y > _view.y + 140.0:
			o.position.y -= 760.0
			o.position.x = UiRun.lane_x(int(absf(o.position.y * 3.0 + _time * 5.0)) % 3, 1080.0)


func _tick_pip(delta: float) -> void:
	if not _rm and _time >= _next_lane_t:
		_next_lane_t = _time + LANE_SEC
		var target := _choose_lane()
		if target != _pip_lane:
			_pip_from = _pip_x
			_pip_lane = target
			_pip_t = 0.0
			if _swish != null:
				_swish_t = 0.0
				_swish.flip_h = UiRun.lane_x(target, 1080.0) < _pip_from
	if _pip_t < 1.0:
		_pip_t = minf(1.0, _pip_t + delta / 0.12)
		_pip_x = lerpf(_pip_from, UiRun.lane_x(_pip_lane, 1080.0), KIT.ease_out(_pip_t))
	_pip.position.x = _pip_x
	if _swish == null:
		return
	if _swish_t < 0.42:
		_swish_t += delta
		_swish.position = Vector2(_pip_x + (60.0 if _swish.flip_h else -60.0), _pip.position.y + 40.0)
		_swish.modulate.a = clampf(_swish_t / 0.06, 0.0, 1.0) * clampf(1.0 - (_swish_t - 0.06) / 0.36, 0.0, 1.0)
	elif _swish.modulate.a > 0.0:
		_swish.modulate.a = 0.0


func _choose_lane() -> int:
	var pip_y := _pip.position.y
	var blocked := [false, false, false]
	for o in _obstacles:
		if o.position.y > pip_y - 420.0 and o.position.y < pip_y + 60.0:
			for li in 3:
				if absf(o.position.x - UiRun.lane_x(li, 1080.0)) < 40.0:
					blocked[li] = true
	var opts: Array[int] = []
	for li in 3:
		if not blocked[li] and absi(li - _pip_lane) == 1:
			opts.append(li)
	if blocked[_pip_lane] and not opts.is_empty():
		return opts[0]
	if opts.is_empty():
		return _pip_lane
	return opts[int(_time * 10.0) % opts.size()]


func _tick_camera(delta: float) -> void:
	var target := 540.0 + (_pip_x - 540.0) * 0.6
	if _rm:
		_cam = target
	else:
		_cam = lerpf(_cam, target, minf(1.0, delta / 0.15))
	var lo := _pip_x - CAM_W * 0.5 + 105.0
	var hi := _pip_x + CAM_W * 0.5 - 105.0
	_cam = clampf(_cam, lo, hi)
	if _svp != null:
		_svp_atlas.region = Rect2(_cam - CAM_W * 0.5, 0, CAM_W, _view.y)
	else:
		_world.position = Vector2(_screen.size.x * 0.5 - _cam * _k, 0.0)


func _tick_seasons(delta: float) -> void:
	if _rm:
		return
	var seasons := KIT.SEASONS
	var nxt := (_season_i + 1) % seasons.size()
	# „prepared": sljedeća sezona se sprema unaprijed, po komad po frejmu.
	if _variant.begins_with("prepared"):
		_tick_prepare(seasons[nxt])
	if _boundary < 0.0 and _time >= _next_switch:
		var tb := Time.get_ticks_usec()
		_begin_switch(seasons[nxt])
		_hitch_ms.append((Time.get_ticks_usec() - tb) / 1000.0)
		_mark = "smjena"
		_boundary = 0.0
		_fade = 0.0
	if _boundary >= 0.0:
		_boundary += SPEED * delta
		_next_clip.size = Vector2(1080, minf(_boundary, _view.y + 200.0))
		_pill.position.y = _boundary * _k * (1.0 if _svp == null else _screen.size.y / _view.y) - 32.0
		if _boundary >= _view.y * 0.66 and _fade <= 0.0:
			_fade = 0.0001
			if KIT.p2():
				_freeze_land(_land_old)
		if _boundary >= _view.y + 200.0:
			_end_switch(nxt)
	if _fade > 0.0 and _fade < 1.0:
		var p2 := KIT.p2()
		_fade = minf(1.0, _fade + delta / (SWAP_SEC if p2 else 0.5))
		_show_land(_land_cur, _fade)
		# Faza 2: stari pejzaž stoji (alfa 1) dok se novi pretapa preko njega.
		_show_land(_land_old, 1.0 if p2 else 1.0 - _fade)
		if _fade >= 1.0:
			_show_land(_land_old, 0.0)
			if _variant != "prebuilt8":
				_free_land(_land_old)
				_lands.erase(_land_old.get("season", ""))
			_land_old = {}


func _lane_for(season: String) -> Sprite2D:
	for lane in _lanes:
		if str((lane as Node).get_meta("season", "")) == season:
			return lane
	return null


func _begin_switch(season: String) -> void:
	var lane := _lane_for(season)
	if lane == null:
		# rebuild_sync / prepared bez gotove staze: rezervna staza dobija novi kit sada.
		lane = _lanes[1] if _lanes[0] == _lane_cur else _lanes[0]
		GameState.active_season_id = season
		lane.set_meta("season", season)
		lane.call("apply_theme")
	if lane.get_parent() != _next_clip:
		lane.get_parent().remove_child(lane)
		_next_clip.add_child(lane)
	lane.visible = true
	lane.process_mode = Node.PROCESS_MODE_INHERIT
	GameState.active_season_id = season
	for o in _obstacles:
		(o.get_child(0) as CanvasItem).queue_redraw()
	if _prep.has("job") and str(_prep.get("season", "")) == season:
		# prepared_split nije stigao do kraja: ostatak sada (ulazi u zastoj smjene).
		var job: Dictionary = _prep["job"]
		while not _land_done(job):
			_land_step(job)
		_lands[season] = job["land"]
		_prep.erase("job")
		_split_late += 1
	if not _lands.has(season):
		var land_mode := "baked" if _variant.contains("baked") or _case == "looks_switch" else "layers"
		var parts_mode := "nodes" if _variant.ends_with("nodes") else "shader"
		var imgs: Dictionary = _prep.get("images", {}) if str(_prep.get("season", "")) == season else {}
		_lands[season] = _make_land(season, land_mode, parts_mode, imgs)
	_land_old = _land_cur
	_land_cur = _lands[season]
	if bool(_land_cur.get("frozen", false)):
		# prebuilt8: isti pejzaž se vraća — opet živ.
		_land_cur["frozen"] = false
		for mat in _land_cur["mats"]:
			(mat as ShaderMaterial).set_shader_parameter("still", 1.0 if _rm else 0.0)
	_show_land(_land_cur, 0.0)
	_lane_next = lane
	if _chip != null:
		var def: SeasonDef = SeasonCatalog.get_def(season)
		_chip.text = def.display_name if def != null else season


func _end_switch(nxt: int) -> void:
	var old := _lane_cur
	_lane_cur = _lane_next
	_lane_cur.get_parent().remove_child(_lane_cur)
	_world.add_child(_lane_cur)
	_world.move_child(_lane_cur, 0)
	old.visible = false
	old.process_mode = Node.PROCESS_MODE_DISABLED
	if old.get_parent() != _next_clip:
		old.get_parent().remove_child(old)
		_next_clip.add_child(old)
	_next_clip.size = Vector2(1080, 0)
	_boundary = -1.0
	_pill.position.y = -100.0
	_season_i = nxt
	_next_switch = _time + SWITCH_SEC
	_prep = {}


## Priprema sljedeće sezone u pozadini: slike u WorkerThreadPool (keš PNG → Image), staza 1 s prije.
func _tick_prepare(season: String) -> void:
	if str(_prep.get("season", "")) != season:
		_prep = {"season": season, "task": -1, "images": {}, "lane": false, "result": []}
		var result: Array = _prep["result"]
		var mode := "baked"
		_prep["task"] = WorkerThreadPool.add_task(func() -> void:
			result.append(_wing_images(season, mode)))
	var task: int = _prep["task"]
	if task >= 0 and WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		_prep["task"] = -1
		var res: Array = _prep["result"]
		if not res.is_empty():
			_prep["images"] = res[0]
	elif _variant.begins_with("prepared_") and not (_prep["images"] as Dictionary).is_empty() and not _lands.has(season):
		# Pejzaž po komad u frejmu (frejm u kojem su slike stigle ne gradi ništa).
		if not _prep.has("job"):
			_prep["job"] = _land_job(season, "baked", "nodes" if _variant.ends_with("nodes") else "shader", _prep["images"])
		else:
			var job: Dictionary = _prep["job"]
			_land_step(job)
			if _mark == "":
				_mark = "komad"
			if _land_done(job):
				_lands[season] = job["land"]
				_prep.erase("job")
	if _variant == "prepared_split":
		if not bool(_prep["lane"]) and _time >= _next_switch - 1.0:
			_theme_piece(season)
			_mark = "komad"
		return
	if _variant == "prepared_fine":
		if not bool(_prep["lane"]) and _time >= _next_switch - 1.6:
			_theme_fine(season)
			_mark = "komad"
		return
	if not bool(_prep["lane"]) and _time >= _next_switch - 1.0:
		_prep["lane"] = true
		var lane: Sprite2D = _lanes[1] if _lanes[0] == _lane_cur else _lanes[0]
		var keep := GameState.active_season_id
		var tt := Time.get_ticks_usec()
		GameState.active_season_id = season
		lane.set_meta("season", season)
		lane.call("apply_theme")
		GameState.active_season_id = keep
		_theme_ms.append((Time.get_ticks_usec() - tt) / 1000.0)
		_mark = "apply_theme"


## Jedan od 4 komada apply_theme rezervne staze (prepared_split); zadnji označi stazu spremnom.
func _theme_piece(season: String) -> void:
	var lane: Sprite2D = _lanes[1] if _lanes[0] == _lane_cur else _lanes[0]
	var i: int = int(_prep.get("theme_i", 0))
	var keep := GameState.active_season_id
	var tt := Time.get_ticks_usec()
	GameState.active_season_id = season
	match i:
		0:
			lane.texture = null
			lane.centered = false
			lane.position = Vector2.ZERO
			lane.scale = Vector2.ONE
			var run: Dictionary = UiSeasons.run_def(season)
			lane.set("_run", run)
			lane.set("_amb", [])
			lane.set_process(not run.is_empty())
			if not run.is_empty():
				var far: Dictionary = run["far"]
				lane.set("_far", lane.call("_tile_mesh", UiSeasons.run_items(season, "far"), float(far.get("period", LANE_SCRIPT._FAR_PERIOD))))
		1:
			var run: Dictionary = lane.get("_run")
			if not run.is_empty():
				var near: Dictionary = run["near"]
				lane.set("_near", lane.call("_tile_mesh", UiSeasons.run_items(season, "near"), float(near.get("period", LANE_SCRIPT._NEAR_PERIOD))))
		2:
			if not (lane.get("_run") as Dictionary).is_empty():
				lane.set("_lane_tile", LANE_SCRIPT._lane_mesh(UiSeasons.lane_tile(season)))
		3:
			var run: Dictionary = lane.get("_run")
			if not run.is_empty():
				lane.set("_amb", SeasonAmbient.build_parts(run.get("ambient", {})))
			lane.call("_apply_meadow_cosmetic")
			lane.call("_ensure_layers")
			lane.call("_redraw_all")
			lane.set_meta("season", season)
			_prep["lane"] = true
	GameState.active_season_id = keep
	var ms := (Time.get_ticks_usec() - tt) / 1000.0
	_theme_piece_ms.append(ms)
	_theme_note(["daleki sloj", "bliski sloj", "staza", "ambijent + slojevi"][mini(i, 3)], ms)
	_prep["theme_i"] = i + 1


func _theme_note(name: String, ms: float) -> void:
	if not _theme_by.has(name):
		_theme_by[name] = []
	(_theme_by[name] as Array).append(ms)


## prepared_fine: isti posao kao _theme_piece, a daleki / bliski sloj red po red pločica
## (kao LaneBackground._tile_mesh), spajanje mreže svoj komad. Red poslova se pravi u prvom komadu.
func _theme_fine(season: String) -> void:
	var lane: Sprite2D = _lanes[1] if _lanes[0] == _lane_cur else _lanes[0]
	var keep := GameState.active_season_id
	GameState.active_season_id = season
	var tt := Time.get_ticks_usec()
	var name := ""
	if not _prep.has("fine"):
		name = "plan"
		lane.texture = null
		lane.centered = false
		lane.position = Vector2.ZERO
		lane.scale = Vector2.ONE
		var run: Dictionary = UiSeasons.run_def(season)
		lane.set("_run", run)
		lane.set("_amb", [])
		lane.set_process(not run.is_empty())
		var q: Array = []
		var acc := {"far": [], "near": [], "lane": []}
		if not run.is_empty():
			for which in ["far", "near"]:
				var def: Dictionary = run[which]
				var period := float(def.get("period", LANE_SCRIPT._FAR_PERIOD if which == "far" else LANE_SCRIPT._NEAR_PERIOD))
				var items := UiSeasons.run_items(season, which)
				var t := -1
				while float(t) * period < LANE_SCRIPT._COVER_H + period:
					q.append(["red", which, items, period, t])
					t += 1
				q.append(["spoj", which, period])
			var tile: Dictionary = UiSeasons.lane_tile(season)
			var titems: Array = tile.get("items", [])
			var tper := float(tile.get("period", 0.0))
			if titems.is_empty() or tper < 1.0:
				q.append(["staza prazna"])
			else:
				var y0 := -tper
				while y0 < LANE_SCRIPT._COVER_H + tper:
					q.append(["staza red", titems, y0])
					y0 += tper
				q.append(["staza spoj", tper])
			q.append(["ambijent"])
		q.append(["slojevi"])
		_prep["fine"] = {"q": q, "acc": acc}
	else:
		var fine: Dictionary = _prep["fine"]
		var q: Array = fine["q"]
		var job: Array = q.pop_front()
		var acc: Dictionary = fine["acc"]
		match str(job[0]):
			"red":
				name = "red %s" % job[1]
				var meshes: Array = acc[job[1]]
				var period: float = job[3]
				var t: int = job[4]
				for it in job[2]:
					for a in it["at"]:
						var rot := float(a[3]) if (a as Array).size() > 3 else 0.0
						meshes.append(SeasonBackdrop.shape_at(str(it["shape"]), it["pal"], Vector2(float(a[0]), float(a[1]) + float(t) * period), float(a[2]), rot))
			"spoj":
				name = "spoj %s" % job[1]
				var m := SeasonBackdrop.merge_meshes(acc[job[1]])
				m["period"] = job[2]
				lane.set("_" + str(job[1]), m)
			"staza red":
				name = "staza red"
				var meshes: Array = acc["lane"]
				var y0: float = job[2]
				for it in job[1]:
					var c := UiSeasons.col(str(it["f"]))
					var x := LANE_SCRIPT._LANE_EDGE + float(it["x"])
					var pts: PackedVector2Array
					if str(it["k"]) == "circle":
						pts = SeasonBackdrop._ellipse(Vector2(x, y0 + float(it["y"])), float(it["r"]), float(it["r"]))
					else:
						pts = SeasonBackdrop._rect_points(
							x, y0 + float(it["y"]), float(it["w"]), float(it["h"]),
							float(it.get("r", 0.0)), SeasonBackdrop.RECT_CORNER_STEPS)
					var idx := PackedInt32Array()
					for v in range(1, pts.size() - 1):
						idx.append_array([0, v, v + 1])
					meshes.append({"pts": pts, "idx": idx, "cols": SeasonBackdrop._filled(pts.size(), c)})
			"staza spoj":
				name = "staza spoj"
				var m := SeasonBackdrop.merge_meshes(acc["lane"])
				m["period"] = job[1]
				lane.set("_lane_tile", m)
			"staza prazna":
				name = "staza"
				lane.set("_lane_tile", {})
			"ambijent":
				name = "ambijent"
				lane.set("_amb", SeasonAmbient.build_parts((lane.get("_run") as Dictionary).get("ambient", {})))
			"slojevi":
				name = "slojevi"
				lane.call("_apply_meadow_cosmetic")
				lane.call("_ensure_layers")
				lane.call("_redraw_all")
				lane.set_meta("season", season)
				_prep["lane"] = true
	GameState.active_season_id = keep
	var ms := (Time.get_ticks_usec() - tt) / 1000.0
	_theme_piece_ms.append(ms)
	_theme_note(name, ms)


class _ObsHolder:
	extends Node2D
	var kind := "stone"
	var pair_kind := ""


## Uglovi tražila (18 dp, linija 3, 10 od ruba) — jedan _draw, nacrtan jednom.
class _Corners:
	extends Control

	func _draw() -> void:
		var m := 10.0 * 2.6667 + 13.0
		var l := 18.0 * 2.6667
		var w := 3.0 * 2.6667
		var c := Color(1, 1, 1, 0.9)
		for corner in 4:
			var x := m if corner % 2 == 0 else size.x - m
			var y := m if corner < 2 else size.y - m
			var sx := 1.0 if corner % 2 == 0 else -1.0
			var sy := 1.0 if corner < 2 else -1.0
			draw_line(Vector2(x, y), Vector2(x + l * sx, y), c, w)
			draw_line(Vector2(x, y), Vector2(x, y + l * sy), c, w)


class _Ticker:
	extends Node
	var owner_ref: Object

	func _process(delta: float) -> void:
		if owner_ref != null:
			owner_ref.call("tick", delta)
