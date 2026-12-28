extends RefCounted

## Dev (redesign bench) · efekat 2: pop-up sezone u Shopu (shop-seasons/spec.md § 5).
## Livada je PRAVI kod Homea: SeasonField iz scenes/ui/season_stage.tscn (recept SeasonBackdrop,
## 13 mjesta, SeasonAmbient, njihanje, Pip FSM s hodom, njuškanjem i tap reakcijama), u rectu
## pop-upa (ekran − ladica + 26 dp). Preko: zaglavlje pop-upa, 9 latica preko polja, prsten koji
## pulsira ispod mjesta izabranog cvijeta. Ladica: 6 čipova, bina cvijeta (ui-art flower_bg tog
## cvijeta i tiera, dvije u pretapanju, zrake koje se vrte, prsten zvjezdica, ≤ 15 iskrica,
## latice), veliki cvijet koji se niže T1 → T3, dugmad tierova, veliko dugme.
## Varijante bine / latica:
##   nodes  — TextureRect / Sprite2D čvorovi, GDScript piše rotaciju / alpha / poziciju svaki frejm
##   shader — bina = jedan ColorRect sa shaderom (pozadine, zrake, prsten, iskrice iz TIME);
##            latice preko polja = mreža čestica iz kita (vertex shader), CPU 0 po frejmu
## Case-ovi: popup_idle, popup_play (tap na Pipa / cvijet / čip svakih 1,1 s), popup_open
## (ulaz/izlaz svakih 1,6 s pravim prelazom SeasonField.apply_reveal(u, rect kartice), talas rasta,
## ladica; build_on_open = livada se gradi pri svakom otvaranju, prebuilt = jednom),
## popup_over_list (lista ispod: skrivena / vidljiva s ambijentom / vidljiva mirna).
## Faza 2 (MM_PHASE, podrazumijevano; shop-seasons.md § Pokret, zvuk i FPS): pop-up = ambijent +
## njihanje + Pip. Izbačene latice preko polja, puls prstena (prsten stoji), zrake, prsten zvjezdica,
## iskrice i latice bine (bina = samo pretapanje dvije pozadine 0,22 s CUBIC IN-OUT i rast cvijeta
## 0,42 s BACK). Ulaz kao Home kartica → polje: 0,56 s CUBIC IN-OUT, izlaz 0,44 s, ladica i natpisi
## u 0,60–0,92 ulaza (+16 px); Reduce motion = isti put × 0,55 (faza 1: odmah).

const KIT := preload("res://scripts/dev/redesign_bench_kit.gd")
const LIST := preload("res://scripts/dev/redesign_bench_seasons_list.gd")
const STAGE_SCENE := preload("res://scenes/ui/season_stage.tscn")

const SEASON := "coral_tide"
const DP := 2.6667
const DRAWER_H := 880.0
const STAGE_PX := 309.0
const OPEN_SEC := 0.38
const CLOSE_SEC := 0.26
const OPEN_SEC_P2 := 0.56
const CLOSE_SEC_P2 := 0.44
const LOOP_SEC := 1.6
const PETALS := 9
const SPARKS := 15

var _host: Control
var _root: Control
var _clip: Control
var _content: Control
var _field: Control
var _card_art: Control
var _drawer: Control
var _stage: Control
var _variant := ""
var _case := ""
var _rm := false
var _size := Vector2.ZERO
var _field_rect := Rect2()
var _card_rect := Rect2()
var _info := ""
var _list: RefCounted
var _tick: Node
var _time := 0.0
var _sel := 3
var _tier := 3
var _tier_t := 0.0
var _bg_a: TextureRect
var _bg_b: TextureRect
var _mix := 1.0
var _rays: Array[Sprite2D] = []
var _sparks: Array[Sprite2D] = []
var _stage_petals: Array[Sprite2D] = []
var _field_petals: Array = []
var _stage_mat: ShaderMaterial
var _rings: Array[Sprite2D] = []
var _over: Control
var _big: TextureRect
var _big_grow := 1.0
var _flower_bg: Dictionary = {}
var _ray_tex: Texture2D
var _spark_tex: Texture2D
var _ring_tex: Texture2D
var _petal_tex: Texture2D
var _next_act := 0.0
var _act := 0
var _cycle := -1
var _was_open := false
var _rebuilds := 0
var _rebuild_ms := 0.0


func cases() -> Array:
	return [
		{"id": "popup_idle", "variants": ["nodes", "shader"], "rm": [false, true], "secs": 4.0},
		{"id": "popup_play", "variants": ["nodes", "shader"], "rm": [false], "secs": 6.0},
		{"id": "popup_open", "variants": ["build_on_open", "prebuilt"], "rm": [false, true], "secs": 6.4},
		{"id": "popup_over_list", "variants": ["list_hidden", "list_visible_anim", "list_visible_still"], "rm": [false], "secs": 4.0},
	]


func info() -> String:
	var extra := ""
	if _rebuilds > 0:
		extra = ", gradnja livade pri otvaranju %.1f ms (×%d)" % [_rebuild_ms / _rebuilds, _rebuilds]
	return _info + extra


func prepare(size: Vector2) -> void:
	_size = size
	for f in KIT.roster(SEASON):
		for tier in [1, 2, 3]:
			KIT.flower_tex(f, tier)
			_bg_tex(f, tier)
	_make_textures()
	var l: RefCounted = LIST.new()
	l.call("prepare", size)


func _bg_tex(flower: String, tier: int) -> Texture2D:
	var key := "%s_%d" % [flower, tier]
	if _flower_bg.has(key):
		return _flower_bg[key]
	var img := KIT.cached_image("fbg_%s_%s_t%d_%d" % [SEASON, flower, tier, int(STAGE_PX)], func() -> Image:
		var svg := ""
		if KIT.has_art():
			svg = KIT.read_text(KIT.art_dir().path_join("flower_bg/%s/%s_t%d.svg" % [SEASON, flower, tier]))
		var im := KIT.raster(svg, STAGE_PX / 960.0)
		if im == null:
			im = Image.create(int(STAGE_PX), int(STAGE_PX), false, Image.FORMAT_RGBA8)
			im.fill(Color.from_hsv(float(tier) * 0.1, 0.3, 0.95))
		return im)
	var tex := ImageTexture.create_from_image(img)
	_flower_bg[key] = tex
	return tex


func _make_textures() -> void:
	if _ray_tex != null:
		return
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n, n) * 0.5
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5, y + 0.5) - c
			var ray := pow(0.5 + 0.5 * cos(atan2(d.y, d.x) * 12.0), 6.0)
			var fall := clampf(1.0 - d.length() / c.x, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 0.92, ray * fall * 0.55))
	_ray_tex = ImageTexture.create_from_image(img)
	_spark_tex = ImageTexture.create_from_image(KIT.sparkle_image(40))
	var ring := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 128:
			var e := Vector2((x + 0.5 - 64.0) / 60.0, (y + 0.5 - 32.0) / 28.0).length()
			ring.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - absf(e - 0.85) * 8.0, 0.0, 1.0)))
	_ring_tex = ImageTexture.create_from_image(ring)
	var pimg := Image.create(36, 24, false, Image.FORMAT_RGBA8)
	for y in 24:
		for x in 36:
			var e2 := Vector2((x + 0.5 - 18.0) / 17.0, (y + 0.5 - 12.0) / 10.0).length()
			pimg.set_pixel(x, y, Color(1.0, 0.8, 0.84, clampf((1.0 - e2) * 4.0, 0.0, 1.0)))
	_petal_tex = ImageTexture.create_from_image(pimg)


func build(case_id: String, variant: String, rm: bool, host: Control, size: Vector2) -> void:
	_case = case_id
	_variant = variant
	_rm = rm
	_host = host
	_size = size
	_time = 0.0
	_next_act = 0.8
	_act = 0
	_sel = 3
	_tier = 3
	_mix = 1.0
	_big_grow = 1.0
	_cycle = -1
	_was_open = true
	_rebuilds = 0
	_rebuild_ms = 0.0
	_rays.clear()
	_sparks.clear()
	_stage_petals.clear()
	_field_petals.clear()
	_rings.clear()
	_over = null
	_stage_mat = null
	_bg_a = null
	_bg_b = null
	_make_textures()
	_root = Control.new()
	_root.name = "PopupBench"
	_root.size = size
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_root)
	_list = null
	if case_id == "popup_over_list" and variant != "list_hidden":
		_list = LIST.new()
		_list.call("build", "list_idle", "shader" if variant == "list_visible_anim" else "static", rm, _root, size)
		var scrim := ColorRect.new()
		scrim.color = Color(0.1, 0.08, 0.12, 0.35)
		scrim.size = size
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(scrim)
	_field_rect = Rect2(0, 0, size.x, size.y - DRAWER_H + 26.0 * DP)
	_card_rect = Rect2(32, 346, size.x - 64, 591)
	_clip = Control.new()
	_clip.name = "PopupClip"
	_clip.clip_contents = true
	_clip.size = size
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_clip)
	_content = Control.new()
	_content.name = "Content"
	_content.size = size
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_content)
	var stage_variant := "shader" if variant == "shader" else "nodes"
	var t0 := Time.get_ticks_usec()
	_field = _make_field()
	_content.add_child(_field)
	_open_field(_field)
	var field_ms := (Time.get_ticks_usec() - t0) / 1000.0
	_build_card_art()
	_build_overlay(stage_variant)
	_build_drawer(stage_variant)
	_tick = _Ticker.new()
	_tick.owner_ref = self
	_root.add_child(_tick)
	_info = "SeasonField %s %.1f ms (%d mjesta), %s %s, polje %dx%d" % [
		SEASON, field_ms, _count_flowers(), "mirna bina (faza 2)" if KIT.p2() else "bina+latice", stage_variant,
		int(_field_rect.size.x), int(_field_rect.size.y)]


func _count_flowers() -> int:
	var n := 0
	if _field != null:
		for c in _field.get_children():
			if c is SeasonFieldFlower:
				n += 1
	return n


## SeasonField iz prave scene (bez ostatka SeasonStagea).
func _make_field() -> Control:
	var stage := STAGE_SCENE.instantiate()
	var field: Control = stage.get_node("FieldClip/SeasonField")
	field.get_parent().remove_child(field)
	_clear_owner(field)
	stage.free()
	field.position = _field_rect.position
	field.size = _field_rect.size
	return field


func _clear_owner(n: Node) -> void:
	n.owner = null
	for c in n.get_children():
		_clear_owner(c)


func _open_field(field: Control) -> void:
	field.call("hold_pip")
	field.call("apply_season", SEASON)
	field.call("apply_reveal", 1.0)
	field.call("release_pip")


## Headless provjera (redesign_bench_check.gd): šta faza 2 ne smije imati. Prazno = u redu.
func phase_check() -> Array[String]:
	var out: Array[String] = []
	if not KIT.p2():
		return out
	var extra := _rays.size() + _sparks.size() + _stage_petals.size() + _field_petals.size()
	if extra > 0:
		out.append("faza 2: bina / latice imaju %d dijelova (zrake, iskrice, latice)" % extra)
	if _over != null and not _over.find_children("*", "MeshInstance2D", true, false).is_empty():
		out.append("faza 2: latice preko polja (MeshInstance2D) postoje")
	if _stage_mat != null and str(_stage_mat.shader.code).contains("TIME"):
		out.append("faza 2: shader bine koristi TIME (bina mora biti mirna)")
	for r in _rings:
		if absf(r.scale.x - 1.6) > 0.001:
			out.append("faza 2: prsten izabranog cvijeta pulsira")
			break
	return out


func teardown() -> void:
	if _list != null:
		_list.call("teardown")
		_list = null
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_field = null


## Kartica iz liste (za rast pop-upa iz kartice): pečeni slojevi coral_tide.
func _build_card_art() -> void:
	_card_art = Control.new()
	_card_art.name = "CardArt"
	_card_art.clip_contents = true
	_card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_art.visible = false
	_content.add_child(_card_art)
	var k := _card_rect.size.x / 1080.0
	var layers: Dictionary = KIT.card_layers(SEASON, k, "full")
	for g in ["back", "mid", "fx", "rim"]:
		if not layers.has(g):
			continue
		var tr := TextureRect.new()
		tr.texture = layers[g]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		_card_art.add_child(tr)


# ── Preko polja: zaglavlje, latice, prsten ───────────────────────────────────

func _petal_part(i: int) -> Dictionary:
	return {
		"kind": KIT.K.DRIFT, "id": "fx-petal-%d" % i, "sec": 9.0, "a": 900.0, "b": 380.0, "sway": 40.0, "rot": 260.0,
		"cx": fposmod(float(i) * 0.754877 * 1240.0, 1100.0) - 60.0, "cy": 120.0 + fposmod(float(i) * 0.569840 * 500.0, 500.0),
		"w": 36.0, "h": 24.0, "ph": fposmod(float(i) * 0.618, 1.0), "i": i, "n": i, "img": _petal_tex.get_image(),
	}


func _build_overlay(stage_variant: String) -> void:
	var over := Control.new()
	over.name = "Overlay"
	over.size = _field_rect.size
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(over)
	_over = over
	over.add_child(KIT.panel(KIT.box(Color("fff8f0"), 40, 5, Color("2d3436"), 6), Rect2(32, 40, 300, 100)))
	over.add_child(KIT.panel(KIT.box(Color("fff8f0"), 64, 5, Color("2d3436"), 6), Rect2(_size.x - 160, 32, 128, 128)))
	var badge := KIT.panel(KIT.box(Color("d4a5ff"), 30, 5), Rect2(32, 170, 360, 72))
	badge.add_child(KIT.label("Premium season", 35, 800))
	over.add_child(badge)
	var nm := KIT.label("Coral Tide Garden", 80, 900)
	nm.position = Vector2(32, 250)
	over.add_child(nm)
	var tg := KIT.label("Shells, bubbles and a slow warm tide", 38, 650)
	tg.position = Vector2(32, 350)
	over.add_child(tg)
	# Prsten ispod mjesta izabranog cvijeta (cvijet se javlja na 2 mjesta).
	var spots := 0
	for c in _field.get_children():
		if c is SeasonFieldFlower and spots < 2:
			var fc := c as Control
			var r := Sprite2D.new()
			r.texture = _ring_tex
			r.position = fc.position + Vector2(fc.size.x * 0.5, fc.size.y)
			r.scale = Vector2(1.6, 1.6)
			over.add_child(r)
			_rings.append(r)
			spots += 1
	# 9 latica u boji cvijeta preko polja (9 s) — faza 1; u fazi 2 izbačene.
	if KIT.p2():
		return
	if stage_variant == "shader":
		var parts: Array = []
		for i in PETALS:
			parts.append(_petal_part(i))
		var at := KIT.pack_atlas(parts)
		var pm := KIT.particle_mesh(parts, at["regions"], at["size"], 1.0, Vector2.ZERO)
		var mi := MeshInstance2D.new()
		mi.mesh = pm["mesh"]
		mi.texture = at["tex"]
		mi.scale = Vector2(_size.x / 1240.0, _size.x / 1240.0)
		var mat := ShaderMaterial.new()
		mat.shader = KIT.particle_shader()
		mat.set_shader_parameter("params", pm["params"])
		mat.set_shader_parameter("k", 1.0)
		mat.set_shader_parameter("still", 1.0 if _rm else 0.0)
		mi.material = mat
		over.add_child(mi)
	else:
		for i in PETALS:
			var s := Sprite2D.new()
			s.texture = _petal_tex
			over.add_child(s)
			_field_petals.append({"s": s, "p": _petal_part(i)})


# ── Ladica ───────────────────────────────────────────────────────────────────

func _build_drawer(stage_variant: String) -> void:
	_drawer = Control.new()
	_drawer.name = "Drawer"
	_drawer.position = Vector2(0, _size.y - DRAWER_H)
	_drawer.size = Vector2(_size.x, DRAWER_H)
	_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_drawer)
	var sb := KIT.box(Color("fdf0e4"), 69, 7)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	_drawer.add_child(KIT.panel(sb, Rect2(Vector2.ZERO, _drawer.size)))
	var ids := KIT.roster(SEASON)
	for i in mini(6, ids.size()):
		var chip := KIT.panel(KIT.box(Color("dbe9ff") if i != 3 else Color("ffe9a8"), 64, 13 if i == _sel else 5), Rect2(48 + i * 168, 40, 128, 128))
		var ft := TextureRect.new()
		ft.texture = KIT.flower_tex(ids[i], 3)
		ft.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ft.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ft.position = Vector2(14, 10)
		ft.size = Vector2(100, 100)
		ft.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(ft)
		_drawer.add_child(chip)
	_stage = Control.new()
	_stage.name = "FlowerStage"
	_stage.position = Vector2(48, 210)
	_stage.size = Vector2(STAGE_PX, STAGE_PX)
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawer.add_child(_stage)
	var f: String = ids[_sel % ids.size()] if not ids.is_empty() else "clover"
	if stage_variant == "shader":
		var cr := ColorRect.new()
		cr.size = _stage.size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage_mat = ShaderMaterial.new()
		_stage_mat.shader = _stage_shader_calm() if KIT.p2() else _stage_shader()
		_stage_mat.set_shader_parameter("bg_a", _bg_tex(f, 2))
		_stage_mat.set_shader_parameter("bg_b", _bg_tex(f, 3))
		_stage_mat.set_shader_parameter("mixv", 1.0)
		_stage_mat.set_shader_parameter("still", 1.0 if _rm else 0.0)
		cr.material = _stage_mat
		_stage.add_child(cr)
	else:
		_bg_a = TextureRect.new()
		_bg_a.texture = _bg_tex(f, 2)
		_bg_a.size = _stage.size
		_bg_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(_bg_a)
		_bg_b = TextureRect.new()
		_bg_b.texture = _bg_tex(f, 3)
		_bg_b.size = _stage.size
		_bg_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(_bg_b)
	if stage_variant != "shader" and not KIT.p2():
		for r in 2:
			var s := Sprite2D.new()
			s.texture = _ray_tex
			s.position = _stage.size * 0.5
			s.scale = Vector2.ONE * (STAGE_PX / 256.0) * (1.4 - 0.25 * r)
			s.modulate.a = 0.55 - 0.15 * r
			_stage.add_child(s)
			_rays.append(s)
		var ring := Sprite2D.new()
		ring.texture = _ring_tex
		ring.position = _stage.size * 0.5
		ring.scale = Vector2(2.2, 4.4)
		_stage.add_child(ring)
		_rays.append(ring)
		for i in SPARKS:
			var s := Sprite2D.new()
			s.texture = _spark_tex
			s.position = _stage.size * 0.5 + Vector2.from_angle(i * 2.4) * (60.0 + fposmod(i * 37.0, 80.0))
			_stage.add_child(s)
			_sparks.append(s)
		for i in 5:
			var s := Sprite2D.new()
			s.texture = _petal_tex
			_stage.add_child(s)
			_stage_petals.append(s)
	_big = TextureRect.new()
	_big.texture = KIT.flower_tex(f, _tier)
	_big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_big.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_big.size = _stage.size * 0.76
	_big.position = _stage.size * 0.12
	_big.pivot_offset = Vector2(_big.size.x * 0.5, _big.size.y)
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_big)
	var frame_sb := KIT.box(Color(0, 0, 0, 0), 26, 7)
	frame_sb.draw_center = false
	_stage.add_child(KIT.panel(frame_sb, Rect2(Vector2.ZERO, _stage.size)))
	var nm := KIT.label(SeedCatalog.display_name(f), 56, 900)
	nm.position = Vector2(400, 216)
	_drawer.add_child(nm)
	var rr := KIT.label("Epic", 40, 800, Color("aa84cc"))
	rr.position = Vector2(400, 290)
	_drawer.add_child(rr)
	for t in 3:
		var tb := KIT.panel(KIT.box(Color("fff8f0"), 30, 7 if t == 2 else 4), Rect2(400 + t * 150, 360, 128, 90))
		tb.add_child(KIT.label("T%d" % (t + 1), 40, 900))
		_drawer.add_child(tb)
	var meta := KIT.label("6 flowers · Home meadow · Run path · Pip moments", 35, 650)
	meta.position = Vector2(48, 560)
	_drawer.add_child(meta)
	var btn := KIT.panel(KIT.box(Color("e8c44a"), 44, 7, Color("2d3436"), 11), Rect2(48, 640, _size.x - 96, 144))
	var bl := KIT.label("10,000", 50, 900)
	bl.position = Vector2(_size.x * 0.5 - 120, 38)
	btn.add_child(bl)
	_drawer.add_child(btn)


static var _ssh: Shader
static var _ssh_calm: Shader


## Faza 2: mirna bina — samo pretapanje dvije pozadine (bez TIME, nema posla po frejmu).
static func _stage_shader_calm() -> Shader:
	if _ssh_calm == null:
		_ssh_calm = Shader.new()
		_ssh_calm.code = """
shader_type canvas_item;
uniform sampler2D bg_a : filter_linear;
uniform sampler2D bg_b : filter_linear;
uniform float mixv = 1.0;
uniform float still = 0.0;
void fragment() {
	COLOR = mix(texture(bg_a, UV), texture(bg_b, UV), mixv);
}
"""
	return _ssh_calm


static func _stage_shader() -> Shader:
	if _ssh == null:
		_ssh = Shader.new()
		_ssh.code = """
shader_type canvas_item;
uniform sampler2D bg_a : filter_linear;
uniform sampler2D bg_b : filter_linear;
uniform float mixv = 1.0;
uniform float still = 0.0;
float rays(vec2 d, float t, float n, float speed) {
	float a = atan(d.y, d.x) + radians(speed) * t;
	return pow(0.5 + 0.5 * cos(a * n), 6.0) * clamp(1.0 - length(d) * 1.4, 0.0, 1.0);
}
void fragment() {
	float t = still > 0.5 ? 0.0 : TIME;
	vec4 c = mix(texture(bg_a, UV), texture(bg_b, UV), mixv);
	vec2 d = UV - vec2(0.5);
	float r = rays(d, t, 12.0, 4.0) * 0.30 + rays(d * 1.2, t, 9.0, -2.6) * 0.22;
	c.rgb = mix(c.rgb, vec3(1.0, 1.0, 0.92), r);
	// prsten zvjezdica (2,4 °/s) i 15 iskrica (2,2 s)
	float ang = atan(d.y, d.x) + radians(2.4) * t;
	float ring = smoothstep(0.012, 0.0, abs(length(d) - 0.36)) * (0.6 + 0.4 * cos(ang * 10.0));
	c.rgb = mix(c.rgb, vec3(1.0, 0.95, 0.7), ring * 0.7);
	for (int i = 0; i < 15; i++) {
		float fi = float(i);
		vec2 p = vec2(0.5) + vec2(cos(fi * 2.4), sin(fi * 2.4)) * (0.2 + mod(fi * 0.12, 0.26));
		float tw = 0.5 + 0.5 * sin(6.2831 * (t / 2.2 + fi * 0.37));
		float s = smoothstep(0.03 * (0.6 + 0.5 * tw), 0.0, length(UV - p));
		c.rgb = mix(c.rgb, vec3(1.0), s * tw);
	}
	COLOR = c;
}
"""
	return _ssh


# ── Petlja ───────────────────────────────────────────────────────────────────

func step(t: float) -> void:
	_time = t
	if _case == "popup_play" and t >= _next_act:
		_next_act = t + 1.1
		_act += 1
		_do_action(_act)
	if _case == "popup_open":
		_open_loop(t)


func _do_action(n: int) -> void:
	if _field == null:
		return
	var flowers: Array = _field.get_children().filter(func(c: Node) -> bool: return c is SeasonFieldFlower)
	match n % 3:
		0:
			_field.call("_tap_pip")
		1:
			if not flowers.is_empty():
				var f: SeasonFieldFlower = flowers[n % flowers.size()]
				_field.call("_pip_visit", f)
				f.play_nudge()
		2:
			_select_chip((_sel + 1) % 6)


func _select_chip(i: int) -> void:
	_sel = i
	_tier = 1
	_tier_t = _time
	var ids := KIT.roster(SEASON)
	if ids.is_empty():
		return
	var f: String = ids[i % ids.size()]
	if _stage_mat != null:
		_stage_mat.set_shader_parameter("bg_a", _bg_tex(f, 3))
		_stage_mat.set_shader_parameter("bg_b", _bg_tex(f, 1))
	elif _bg_a != null:
		_bg_a.texture = _bg_tex(f, 3)
		_bg_b.texture = _bg_tex(f, 1)
	_mix = 0.0
	_big.texture = KIT.flower_tex(f, 1)
	_big_grow = 0.0


## Ulaz/izlaz: pravi prelaz SeasonField.apply_reveal(u, rect) (isti kao Home kartica → livada),
## clip raste iz kartice liste do punog ekrana (0,38 s), ladica izlazi odozdo, zatvaranje 0,26 s.
func _open_loop(t: float) -> void:
	var n := int(t / LOOP_SEC)
	var cyc := fposmod(t, LOOP_SEC)
	if n != _cycle:
		_cycle = n
		if _variant == "build_on_open":
			var tb := Time.get_ticks_usec()
			if _field != null and is_instance_valid(_field):
				_field.queue_free()
			_field = _make_field()
			_content.add_child(_field)
			_content.move_child(_field, 0)
			_field.call("hold_pip")
			_field.call("apply_season", SEASON)
			_rebuild_ms += (Time.get_ticks_usec() - tb) / 1000.0
			_rebuilds += 1
		else:
			_field.call("hold_pip")
		_was_open = false
	var p2 := KIT.p2()
	var k_rm := 0.55 if p2 and _rm else 1.0
	var open_sec := (OPEN_SEC_P2 if p2 else OPEN_SEC) * k_rm
	var close_sec := (CLOSE_SEC_P2 if p2 else CLOSE_SEC) * k_rm
	var hold_end := LOOP_SEC - close_sec - 0.1
	var u := 0.0
	if cyc < open_sec:
		u = KIT.ease_in_out(cyc / open_sec) if p2 else KIT.ease_out(cyc / open_sec)
	elif cyc < hold_end:
		u = 1.0
	elif cyc < LOOP_SEC - 0.1:
		var c2 := (cyc - hold_end) / close_sec
		u = 1.0 - (KIT.ease_in_out(c2) if p2 else c2 * c2)
	if _rm and not p2:
		# Reduce motion (faza 1): bez rasta, kratko pretapanje (ovdje odmah).
		u = 1.0 if cyc < LOOP_SEC - 0.1 else 0.0
	var full := Rect2(Vector2.ZERO, _size)
	var r := Rect2(_card_rect.position.lerp(full.position, u), _card_rect.size.lerp(full.size, u))
	_clip.position = r.position
	_clip.size = r.size
	_clip.visible = u > 0.001
	_content.position = -r.position
	_card_art.visible = u < 1.0 and u > 0.001
	if _card_art.visible:
		_card_art.position = r.position
		_card_art.size = Vector2(r.size.x, minf(r.size.y, _field_rect.size.y))
		_card_art.modulate.a = 1.0 - u
	_field.call("apply_reveal", u, Rect2() if u >= 1.0 else r)
	if u >= 1.0 and not _was_open:
		_was_open = true
		_field.call("release_pip")
		var k := 0
		for c in _field.get_children():
			if c is SeasonFieldFlower:
				(c as SeasonFieldFlower).play_grow(0.055 * k)
				k += 1
	elif u < 1.0 and _was_open:
		_was_open = false
		_field.call("hold_pip")
	var du := clampf((cyc - 0.10) / 0.42, 0.0, 1.0) if cyc < hold_end else u
	if p2:
		# Ladica i natpisi u 0,60–0,92 ulaza (+16 px), izlaz istim putem.
		var w := clampf((cyc / open_sec - 0.60) / 0.32, 0.0, 1.0) if cyc < hold_end else u
		du = w
		if _over != null:
			_over.modulate.a = w
			_over.position.y = 16.0 * (1.0 - KIT.ease_out(w))
	elif _rm:
		du = u
	_drawer.position.y = _size.y - DRAWER_H * KIT.ease_out(du)


func tick(delta: float) -> void:
	var t := _time
	# Pretapanje bine i rast velikog cvijeta (stanje, ne ukras: s Reduce motion odmah).
	var p2 := KIT.p2()
	if _mix < 1.0:
		_mix = 1.0 if _rm else minf(1.0, _mix + delta / (0.22 if p2 else 0.3))
		var mv := KIT.ease_in_out(_mix) if p2 else _mix
		if _stage_mat != null:
			_stage_mat.set_shader_parameter("mixv", mv)
		elif _bg_b != null:
			_bg_b.modulate.a = mv
	if _tier < 3 and t - _tier_t >= 0.45:
		_tier += 1
		_tier_t = t
		var ids := KIT.roster(SEASON)
		_big.texture = KIT.flower_tex(ids[_sel % ids.size()], _tier)
		_big_grow = 0.0
	if _big_grow < 1.0 and _big != null:
		_big_grow = 1.0 if _rm else minf(1.0, _big_grow + delta / 0.42)
		_big.scale = Vector2.ONE * lerpf(0.6, 1.0, KIT.back_out(_big_grow) if p2 else KIT.ease_out(_big_grow))
	if _rm:
		return
	for i in _rays.size():
		var spd: float = [4.0, -2.6, 2.4][mini(i, 2)]
		_rays[i].rotation_degrees = spd * t
	for i in _sparks.size():
		var w := 0.5 + 0.5 * sin(TAU * (t / 2.2 + i * 0.37))
		_sparks[i].modulate.a = 0.25 + 0.75 * w
		_sparks[i].scale = Vector2.ONE * (0.6 + 0.5 * w)
	for i in _stage_petals.size():
		var sec := 3.6 + 0.35 * i
		var u := fposmod(t / sec + i * 0.27, 1.0)
		_stage_petals[i].position = Vector2(STAGE_PX * (0.1 + 0.8 * fposmod(i * 0.61, 1.0)) + 20.0 * sin(TAU * u * 2.0), STAGE_PX * (1.0 - u))
		_stage_petals[i].rotation = u * 4.0
		_stage_petals[i].modulate.a = minf(1.0, minf(u / 0.15, (1.0 - u) / 0.15))
	var ks := _size.x / 1240.0
	for e in _field_petals:
		var p: Dictionary = e["p"]
		var st := KIT.anim_state(p, t, false)
		var s2: Sprite2D = e["s"]
		s2.position = Vector2(float(p["cx"]) - KIT.ART_X0 + st[0], float(p["cy"]) + st[1]) * ks
		s2.rotation_degrees = st[2]
		s2.modulate.a = st[5]
	if p2:
		return
	for r in _rings:
		var w2 := 0.5 + 0.5 * sin(TAU * t / 1.6)
		r.modulate.a = 0.35 + 0.65 * w2
		r.scale = Vector2.ONE * (1.5 + 0.2 * w2)


class _Ticker:
	extends Node
	var owner_ref: Object

	func _process(delta: float) -> void:
		if owner_ref != null:
			owner_ref.call("tick", delta)
