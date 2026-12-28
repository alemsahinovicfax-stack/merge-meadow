extends RefCounted

## Dev (redesign bench) · efekat 1: Shop › Seasons lista — tri kartice na ekranu, ambijent kartica
## (ui-art fx sloj + imenovani elementi: oblaci, fenjeri, padalice, mjesec…), 6 cvjetova T3 koji se
## njišu, paralaksa slojeva pri skrolu, lijepljenje po kartici (0,36 s). Spec:
## design/ui-redesign/shop-seasons/spec.md § 2–4, 10. Varijante crtanja animiranih dijelova:
##   static        — pečeni slojevi + mirni fx sloj, bez petlje (§ 9 vizuelnog jezika)
##   nodes_tex     — svaki dio svoj Sprite2D sa svojom teksturom, GDScript piše transform svaki frejm
##   nodes_atlas   — isto, ali svi dijelovi kartice iz jednog atlasa (AtlasTexture)
##   draw          — jedan čvor po kartici, _draw() gradi mrežu iz vremena (SeasonAmbient obrazac)
##   multimesh     — MultiMeshInstance2D po kartici, CPU puni buffer svaki frejm
##   shader        — statična mreža četvorouglova, pokret u vertex shaderu (CPU 0 po frejmu)
##   cpu_particles — fx-* dijelovi kao CPUParticles2D (po vrsti), imenovani kroz shader
##   gpu_particles — isto s GPUParticles2D (§ 10 kaže izbjegavati — provjera)
## Cvijeće: static/nodes_* = rotacija čvora iz GDScripta, draw = u istom _draw, ostali = sway shader.
## Ugao kartice: maska uglova u boji stranice (4 sprite-a) + rub preko umjetnosti; case `list_clip`
## poredi s clip_children (CanvasGroup-like render u teksturu po kartici).
## Case `list_focus` = budžet iz shop-seasons/spec.md § 3: kreće se SAMO kartica u fokusu (najbliža
## sredini), na njoj ≤ 24 dijela (višak se uzima od najbrojnije vrste) + njihanje cvijeća; ostale
## vidljive kartice stoje (draw_focus: bez queue_redraw — stari crtež ostaje; shader_focus: uniform
## `still` po kartici). U istom case-u draw / shader (sve tri kartice, svi dijelovi) za A/B.

const KIT := preload("res://scripts/dev/redesign_bench_kit.gd")

const DP := 2.6667
const PARALLAX := {"back": 24.0, "mid": 4.0, "fx": 4.0, "rim": 0.0}
const CARD_X := 32.0
const GAP := 24.0
const PAD_TOP := 43.0
const PAD_BOTTOM := 32.0
const RADIUS := 53
const SNAP_SEC := 0.36
const STEP_SEC := 0.9
const INERTIA_K := 4.5
const CARD_COUNT := 9

var _host: Control
var _root: Control
var _variant := ""
var _case := ""
var _rm := false
var _list_rect := Rect2()
var _card_h := 0.0
var _card_w := 0.0
var _k := 1.0
var _cards: Array = []
var _scroll := 0.0
var _time := 0.0
var _scrolling := false
var _sway_mat: ShaderMaterial
var _corner_tex: Texture2D
var _page_bg: ColorRect
var _info := ""
var _ticker: Node
var _focus_only := false
var _parallax_writes := 0
var _focus := -1
const FOCUS_MAX := 24


func cases() -> Array:
	var all := ["static", "nodes_tex", "nodes_atlas", "draw", "multimesh", "shader", "cpu_particles", "gpu_particles"]
	return [
		{"id": "list_idle", "variants": all, "rm": [false], "secs": 4.0},
		{"id": "list_scroll", "variants": all, "rm": [false], "secs": 5.0},
		{"id": "list_scroll_rm", "variants": ["static", "nodes_atlas", "draw", "shader"], "rm": [true], "secs": 4.0},
		{"id": "list_clip", "variants": ["shader", "shader_clip_children", "shader_square"], "rm": [false], "secs": 4.0},
		{"id": "list_focus", "variants": ["static", "draw_focus", "shader_focus", "draw", "shader"], "rm": [false], "secs": 5.0},
	]


func info() -> String:
	return _info


## Umjetnost svih kartica unaprijed (rasterizacija + keš), da prvi build ne mjeri ThorVG.
func prepare(size: Vector2) -> void:
	_layout(size)
	for s in KIT.SEASONS:
		KIT.card_layers(s, _k, "cut")
		KIT.card_layers(s, _k, "full")
		KIT.card_parts(s, _k)
		for f in KIT.roster(s):
			KIT.flower_tex(f, 3)


func _layout(size: Vector2) -> void:
	var top := 143.0 + 160.0
	var bottom := size.y - 200.0
	_list_rect = Rect2(0.0, top, size.x, bottom - top)
	_card_w = size.x - 2.0 * CARD_X
	_card_h = floorf((_list_rect.size.y - PAD_TOP - PAD_BOTTOM - 2.0 * GAP) / 3.0)
	_k = _card_w / 1080.0


func build(case_id: String, variant: String, rm: bool, host: Control, size: Vector2) -> void:
	_case = case_id
	_focus_only = variant.ends_with("_focus")
	_variant = variant.trim_suffix("_focus")
	_focus = -1
	_rm = rm
	_host = host
	_time = 0.0
	_scroll = 0.0
	_scrolling = case_id.begins_with("list_scroll") or case_id == "list_focus"
	_layout(size)
	_root = Control.new()
	_root.name = "SeasonsList"
	_root.size = size
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_root)
	_page_bg = ColorRect.new()
	_page_bg.color = Color("fbedd7") if KIT.p2() else Color("f6edff")
	_page_bg.size = size
	_root.add_child(_page_bg)
	# Chrome: zaglavlje, tenda, navigacija (statično, kao u igri).
	_root.add_child(KIT.panel(KIT.box(Color("fff8f0"), 0, 0), Rect2(0, 0, size.x, 143)))
	var tent := KIT.panel(KIT.box(Color("ffe3cf"), 0, 0), Rect2(0, 143, size.x, 160))
	_root.add_child(tent)
	for i in 3:
		var tab := KIT.panel(KIT.box(Color("ffb88c") if i == 0 else Color("fff8f0"), 36, 7, Color("2d3436"), 8), Rect2(40 + i * 340, 160, 320, 120))
		tab.add_child(KIT.label(["Seasons", "Looks", "Boosters"][i], 44, 900))
		tent.add_child(tab)
	_root.add_child(KIT.panel(KIT.box(Color("fff8f0"), 0, 0), Rect2(0, size.y - 200, size.x, 200)))
	var clip := Control.new()
	clip.name = "ListClip"
	clip.clip_contents = true
	clip.position = _list_rect.position
	clip.size = _list_rect.size
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(clip)
	_sway_mat = ShaderMaterial.new()
	_sway_mat.shader = KIT.sway_shader()
	_sway_mat.set_shader_parameter("still", 1.0 if rm else 0.0)
	_corner_tex = _make_corner_tex()
	_cards.clear()
	var t0 := Time.get_ticks_usec()
	var parts_total := 0
	for i in CARD_COUNT:
		var sid: String = KIT.SEASONS[i] if i < KIT.SEASONS.size() else "rainpetal"
		var c := _build_card(sid, i, clip)
		parts_total += int(c["parts_n"])
		_cards.append(c)
	_ticker = _Ticker.new()
	_ticker.owner_ref = self
	_root.add_child(_ticker)
	_apply_scroll()
	_info = "cards %d, card %dx%d px, k %.3f, parts %d (vidljive 3: %d)%s, build %.1f ms, art %s" % [
		CARD_COUNT, int(_card_w), int(_card_h), _k, parts_total, _visible_parts(),
		", kreće se samo kartica u fokusu (≤ %d dijelova + cvijeće)" % FOCUS_MAX if _focus_only else "",
		(Time.get_ticks_usec() - t0) / 1000.0, "ui-art" if KIT.has_art() else "rezerva"]


func _visible_parts() -> int:
	var n := 0
	for i in mini(3, _cards.size()):
		n += int(_cards[i]["parts_n"])
	return n


## Headless provjera (redesign_bench_check.gd): šta faza 2 ne smije imati. Prazno = u redu.
func phase_check() -> Array[String]:
	var out: Array[String] = []
	if KIT.p2() and _parallax_writes > 0:
		out.append("faza 2: paralaksa kartica je pisana %d puta" % _parallax_writes)
	return out


func teardown() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_cards.clear()


## Skrol: svakih 0,9 s jedna kartica, na krajevima nazad.
## Faza 1: lijepljenje po kartici (0,36 s ease-out). Faza 2: inercija kao `TouchScroller` igre
## (v·e^(−4,5t), bez lijepljenja) — lista klizi cijelih 0,9 s i usporava (više frejmova u pokretu).
func step(t: float) -> void:
	_time = t
	if _scrolling:
		var pitch := _card_h + GAP
		var steps := CARD_COUNT - 3
		var n := int(floor(t / STEP_SEC))
		var tau := t - n * STEP_SEC
		var f := KIT.ease_out(tau / SNAP_SEC)
		if KIT.p2():
			f = (1.0 - exp(-INERTIA_K * tau)) / (1.0 - exp(-INERTIA_K * STEP_SEC))
		var cyc := steps * 2
		var a := n % cyc
		var b := (n + 1) % cyc
		var pa := float(a if a <= steps else cyc - a)
		var pb := float(b if b <= steps else cyc - b)
		_scroll = lerpf(pa, pb, 1.0 if _rm and not KIT.p2() else f) * pitch
		_apply_scroll()


func _apply_scroll() -> void:
	var pitch := _card_h + GAP
	var view := Rect2(Vector2.ZERO, _list_rect.size)
	var mid := _list_rect.size.y * 0.5
	var best := 1e9
	var best_i := -1
	var page := Color("f6edff")
	for i in _cards.size():
		var c: Dictionary = _cards[i]
		var node: Control = c["node"]
		var y := PAD_TOP + i * pitch - _scroll
		node.position.y = y
		var r := Rect2(Vector2(CARD_X, y), Vector2(_card_w, _card_h))
		var vis := r.intersects(view)
		if node.visible != vis:
			node.visible = vis
			_set_card_running(c, vis)
		if not vis:
			continue
		var rel := (y + _card_h * 0.5 - mid) / _list_rect.size.y
		if not _rm and not KIT.p2():
			for ln in c["layers"]:
				var tr: TextureRect = c["layers"][ln]
				tr.position.y = float(c["layer_y"]) - rel * float(PARALLAX.get(ln, 0.0)) * _k
				_parallax_writes += 1
		var d := absf(rel)
		if d < best:
			best = d
			page = c["page"]
			best_i = i
	if not KIT.p2():
		_page_bg.color = page
	if _focus_only and best_i != _focus:
		_set_focus(best_i)


## Fokus prelazi na karticu best_i: samo ona se kreće (shader: uniform still; draw: queue_redraw).
func _set_focus(best_i: int) -> void:
	_focus = best_i
	for i in _cards.size():
		var c: Dictionary = _cards[i]
		var run := i == best_i and not _rm
		for key in ["mesh_mat", "sway_mat"]:
			if c.has(key):
				(c[key] as ShaderMaterial).set_shader_parameter("still", 0.0 if run else 1.0)


func _set_card_running(c: Dictionary, on: bool) -> void:
	for p in c.get("particles", []):
		if p is CPUParticles2D:
			(p as CPUParticles2D).emitting = on
		elif p is GPUParticles2D:
			(p as GPUParticles2D).emitting = on


# ── Kartica ──────────────────────────────────────────────────────────────────

func _build_card(sid: String, index: int, parent: Control) -> Dictionary:
	var c := {"sid": sid, "parts_n": 0, "layers": {}, "page": Color.from_hsv(float(index) / 9.0, 0.08, 0.98)}
	# Sjena kartice (ispod) + kartica.
	var shadow := KIT.panel(KIT.box(Color(0.102, 0.102, 0.078, 0.22), RADIUS), Rect2(CARD_X, 16, _card_w, _card_h))
	var node := Control.new()
	node.name = "Card_%s" % sid
	node.position = Vector2(CARD_X, 0)
	node.size = Vector2(_card_w, _card_h)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	shadow.position = Vector2(0, 16)
	node.add_child(shadow)
	var art := Control.new()
	art.name = "Art"
	art.size = node.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match _variant:
		"shader_clip_children":
			var mask := KIT.panel(KIT.box(Color.WHITE, RADIUS), Rect2(Vector2.ZERO, node.size))
			mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
			node.add_child(mask)
			mask.add_child(art)
		_:
			art.clip_contents = true
			node.add_child(art)
	c["node"] = node
	var real := KIT.SEASONS.has(sid)
	var season_for_art := sid if real else "coral_tide"
	var static_mode := _variant == "static"
	var layers := KIT.card_layers(season_for_art, _k, "full" if static_mode else "cut")
	var layer_y := _card_h - KIT.ART_H * _k
	c["layer_y"] = layer_y
	var order := ["back", "mid"]
	if static_mode:
		order.append("fx")
	for ln in order:
		if not layers.has(ln):
			continue
		var tr := TextureRect.new()
		tr.texture = layers[ln]
		tr.position = Vector2(KIT.ART_X0 * _k, layer_y)
		tr.size = Vector2(KIT.ART_W * _k, KIT.ART_H * _k)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(tr)
		c["layers"][ln] = tr
	if not static_mode:
		var parts := KIT.card_parts(season_for_art, _k)
		if _focus_only:
			parts = _cap_parts(parts, FOCUS_MAX)
		c["parts_n"] = parts.size()
		_build_parts(c, parts, art, Vector2(0.0, layer_y))
	if layers.has("rim"):
		var rim := TextureRect.new()
		rim.texture = layers["rim"]
		rim.position = Vector2(KIT.ART_X0 * _k, layer_y)
		rim.size = Vector2(KIT.ART_W * _k, KIT.ART_H * _k)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(rim)
		c["layers"]["rim"] = rim
	_build_flowers(c, sid, art)
	if _variant != "shader_clip_children" and _variant != "shader_square":
		for q in 4:
			var cr := TextureRect.new()
			cr.texture = _corner_tex
			cr.modulate = c["page"]
			cr.flip_h = q == 1 or q == 2
			cr.flip_v = q >= 2
			cr.position = Vector2(_card_w - RADIUS if cr.flip_h else 0.0, _card_h - RADIUS if cr.flip_v else 0.0)
			cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			node.add_child(cr)
	var rim_sb := KIT.box(Color(0, 0, 0, 0), RADIUS, 7)
	rim_sb.draw_center = false
	node.add_child(KIT.panel(rim_sb, Rect2(Vector2.ZERO, node.size)))
	_build_chrome(c, sid, node)
	return c


## Najviše n dijelova: višak se skida s najbrojnije vrste (spec § 3), rijetke vrste ostaju.
func _cap_parts(parts: Array, n: int) -> Array:
	var by_kind := {}
	for p in parts:
		var kind := str(p["id"]).get_slice("-", 1) if str(p["id"]).begins_with("fx-") else str(p["id"])
		if not by_kind.has(kind):
			by_kind[kind] = []
		by_kind[kind].append(p)
	var total := parts.size()
	while total > n:
		var big := ""
		for kind in by_kind:
			if big == "" or (by_kind[kind] as Array).size() > (by_kind[big] as Array).size():
				big = kind
		(by_kind[big] as Array).pop_back()
		total -= 1
	return parts.filter(func(p: Dictionary) -> bool:
		var kind := str(p["id"]).get_slice("-", 1) if str(p["id"]).begins_with("fx-") else str(p["id"])
		return (by_kind[kind] as Array).has(p))


func _build_chrome(_c: Dictionary, sid: String, node: Control) -> void:
	var dark := ["lantern_meadow", "moonlit_warren", "starfall_glade", "ember_fen"].has(sid)
	var ink := Color("fff8f0") if dark else Color("2d3436")
	var def: SeasonDef = SeasonCatalog.get_def(sid)
	var nm := KIT.label(def.display_name if def != null else "Rainpetal Hollow", 56, 900, ink)
	nm.position = Vector2(48, 40)
	node.add_child(nm)
	var tg := KIT.label(def.tagline if def != null else "A gentle season of rain", 35, 650, ink)
	tg.position = Vector2(48, 112)
	node.add_child(tg)
	var chip := KIT.panel(KIT.box(Color("ffb88c"), 30, 5), Rect2(_card_w - 330, 36, 290, 72))
	chip.add_child(KIT.label("Playing now", 35, 800))
	node.add_child(chip)
	var info := KIT.panel(KIT.box(Color("fff8f0"), 26, 5, Color("2d3436"), 6), Rect2(32, _card_h - 150, 470, 112))
	var il := KIT.label("6 flowers · 1 Epic", 37, 800)
	il.position = Vector2(24, 30)
	info.add_child(il)
	node.add_child(info)
	var btn := KIT.panel(KIT.box(Color("e8c44a"), 40, 7, Color("2d3436"), 11), Rect2(_card_w - 330, _card_h - 156, 298, 123))
	var bl := KIT.label("10,000", 45, 900)
	bl.position = Vector2(96, 30)
	btn.add_child(bl)
	node.add_child(btn)


func _build_flowers(c: Dictionary, sid: String, parent: Control) -> void:
	var ids := KIT.roster(sid) if KIT.SEASONS.has(sid) else KIT.roster("coral_tide")
	var fl: Array = []
	var base_y := _card_h - 168.0
	var drawn := _variant == "draw"
	for i in mini(6, ids.size()):
		var tex := KIT.flower_tex(ids[i], 3)
		if tex == null:
			continue
		var sz := 112.0 * (1.24 if i == 3 else 1.0)
		var x := _card_w * (0.40 + 0.095 * i)
		if drawn:
			fl.append({"tex": tex, "pos": Vector2(x, base_y), "size": sz, "i": i})
			continue
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		var sc := sz / maxf(1.0, float(tex.get_height()))
		s.scale = Vector2.ONE * sc
		if _variant.begins_with("static") or _variant.begins_with("nodes"):
			# Pivot = dno-sredina (rotacija čvora iz GDScripta).
			s.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
			s.position = Vector2(x, base_y)
			fl.append({"node": s, "i": i})
		else:
			# Sway shader: pivot iz TEXTURE_PIXEL_SIZE, faza iz x (skrol mijenja samo y).
			if _focus_only:
				if not c.has("sway_mat"):
					var sm := ShaderMaterial.new()
					sm.shader = KIT.sway_shader()
					sm.set_shader_parameter("still", 1.0)
					c["sway_mat"] = sm
				s.material = c["sway_mat"]
			else:
				s.material = _sway_mat
			s.position = Vector2(x - tex.get_width() * sc * 0.5, base_y - tex.get_height() * sc)
		parent.add_child(s)
	if drawn and not fl.is_empty():
		var fd := _FlowerDraw.new()
		fd.flowers = fl
		fd.still = _rm
		parent.add_child(fd)
		c["flower_drawer"] = fd
	c["flowers"] = fl


func _make_corner_tex() -> Texture2D:
	var img := Image.create(RADIUS, RADIUS, false, Image.FORMAT_RGBA8)
	for y in RADIUS:
		for x in RADIUS:
			var d := Vector2(RADIUS - x - 0.5, RADIUS - y - 0.5).length()
			img.set_pixel(x, y, Color(1, 1, 1, clampf(d - RADIUS + 1.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


# ── Animirani dijelovi po varijanti ──────────────────────────────────────────

func _build_parts(c: Dictionary, parts: Array, art: Control, origin: Vector2) -> void:
	var v := _variant
	if v.begins_with("shader") or v == "cpu_particles" or v == "gpu_particles":
		var sel: Array = parts
		if v == "cpu_particles" or v == "gpu_particles":
			sel = parts.filter(func(p: Dictionary) -> bool: return not str(p["id"]).begins_with("fx-"))
			_build_particle_systems(c, parts.filter(func(p: Dictionary) -> bool: return str(p["id"]).begins_with("fx-")), art, origin)
		if not sel.is_empty():
			var at := KIT.pack_atlas(sel)
			var pm := KIT.particle_mesh(sel, at["regions"], at["size"], _k, origin)
			var mi := MeshInstance2D.new()
			mi.mesh = pm["mesh"]
			mi.texture = at["tex"]
			var mat := ShaderMaterial.new()
			mat.shader = _particle_shader()
			mat.set_shader_parameter("params", pm["params"])
			mat.set_shader_parameter("k", _k)
			mat.set_shader_parameter("still", 1.0 if _rm else 0.0)
			mi.material = mat
			art.add_child(mi)
			c["mesh"] = mi
			c["mesh_mat"] = mat
			if _focus_only:
				mat.set_shader_parameter("still", 1.0)
		return
	match v:
		"nodes_tex", "nodes_atlas":
			var at := KIT.pack_atlas(parts) if v == "nodes_atlas" else {}
			var sprites: Array = []
			for pi in parts.size():
				var p: Dictionary = parts[pi]
				var s := Sprite2D.new()
				if v == "nodes_atlas":
					var a := AtlasTexture.new()
					a.atlas = at["tex"]
					a.region = at["regions"][pi]
					s.texture = a
				else:
					s.texture = ImageTexture.create_from_image(p["img"]) if p["img"] != null else null
				s.position = origin + Vector2(float(p["cx"]) - KIT.ART_X0, float(p["cy"])) * _k
				art.add_child(s)
				sprites.append({"s": s, "p": p, "base": s.position})
			c["sprites"] = sprites
		"draw":
			var at := KIT.pack_atlas(parts)
			var d := _CardDraw.new()
			d.parts = parts
			d.regions = at["regions"]
			d.atlas = at["tex"]
			d.k = _k
			d.origin = origin
			d.still = _rm
			art.add_child(d)
			c["drawer"] = d
		"multimesh":
			var at := KIT.pack_atlas(parts)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_2D
			mm.use_colors = true
			mm.use_custom_data = true
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			mm.mesh = q
			mm.instance_count = parts.size()
			var mmi := MultiMeshInstance2D.new()
			mmi.multimesh = mm
			mmi.texture = at["tex"]
			var mat := ShaderMaterial.new()
			mat.shader = _mm_shader()
			mmi.material = mat
			art.add_child(mmi)
			var sz := Vector2(at["size"])
			var custom := PackedFloat32Array()
			for pi in parts.size():
				var rg: Rect2 = at["regions"][pi]
				custom.append_array([rg.position.x / sz.x, rg.position.y / sz.y, rg.size.x / sz.x, rg.size.y / sz.y])
			c["mm"] = {"mm": mm, "parts": parts, "origin": origin, "custom": custom, "sizes": parts.map(func(p: Dictionary) -> Vector2:
				var img: Image = p["img"]
				return Vector2(img.get_size()) if img != null else Vector2(4, 4))}


static var _psh: Shader
static var _mmsh: Shader


func _particle_shader() -> Shader:
	if _psh == null:
		_psh = KIT.particle_shader()
	return _psh


func _mm_shader() -> Shader:
	if _mmsh == null:
		_mmsh = Shader.new()
		_mmsh.code = """
shader_type canvas_item;
varying vec4 v_reg;
void vertex() {
	v_reg = INSTANCE_CUSTOM;
}
void fragment() {
	COLOR = texture(TEXTURE, v_reg.xy + UV * v_reg.zw) * COLOR;
}
"""
	return _mmsh


func _build_particle_systems(c: Dictionary, parts: Array, art: Control, origin: Vector2) -> void:
	var by_kind := {}
	for p in parts:
		var kind := str(p["id"]).split("-")[1]
		if not by_kind.has(kind):
			by_kind[kind] = []
		by_kind[kind].append(p)
	var systems: Array = []
	for kind in by_kind:
		var list: Array = by_kind[kind]
		var p0: Dictionary = list[0]
		var tex: Texture2D = ImageTexture.create_from_image(p0["img"]) if p0["img"] != null else null
		var fx: Dictionary = KIT.FX[kind]
		var sec := float(fx["sec"])
		var box := Rect2(origin + Vector2(0, 40) * _k, Vector2(KIT.ART_W, 600) * _k)
		var vel := Vector2(float(fx["a"]) / sec, float(fx["b"]) / sec) * _k
		match int(fx["k"]):
			KIT.K.FALL:
				vel = Vector2(float(fx["a"]) / sec, 760.0 / sec) * _k
			KIT.K.FLOAT, KIT.K.TWINKLE, KIT.K.FLUTTER:
				vel = Vector2(float(fx["a"]), float(fx["b"])) * 0.1 * _k
		if _variant == "cpu_particles":
			var cp := CPUParticles2D.new()
			cp.amount = list.size()
			cp.lifetime = sec
			cp.preprocess = sec
			cp.texture = tex
			cp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			cp.emission_rect_extents = box.size * 0.5
			cp.position = box.get_center()
			cp.direction = vel.normalized() if vel.length() > 0.01 else Vector2.DOWN
			cp.spread = 12.0
			cp.gravity = Vector2.ZERO
			cp.initial_velocity_min = vel.length() * 0.8
			cp.initial_velocity_max = vel.length() * 1.2
			cp.angular_velocity_min = -float(fx["rot"]) / sec
			cp.angular_velocity_max = float(fx["rot"]) / sec
			cp.local_coords = true
			var grad := Gradient.new()
			grad.set_color(0, Color(1, 1, 1, 0))
			grad.set_color(1, Color(1, 1, 1, 0))
			grad.add_point(0.15, Color(1, 1, 1, 1))
			grad.add_point(0.85, Color(1, 1, 1, 1))
			cp.color_ramp = grad
			if _rm:
				cp.speed_scale = 0.0
			art.add_child(cp)
			systems.append(cp)
		else:
			var gp := GPUParticles2D.new()
			gp.amount = list.size()
			gp.lifetime = sec
			gp.preprocess = sec
			gp.texture = tex
			gp.local_coords = true
			gp.position = box.get_center()
			gp.visibility_rect = Rect2(-box.size, box.size * 2.0)
			var m := ParticleProcessMaterial.new()
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			m.emission_box_extents = Vector3(box.size.x * 0.5, box.size.y * 0.5, 1)
			var dir := vel.normalized() if vel.length() > 0.01 else Vector2.DOWN
			m.direction = Vector3(dir.x, dir.y, 0)
			m.spread = 12.0
			m.gravity = Vector3.ZERO
			m.initial_velocity_min = vel.length() * 0.8
			m.initial_velocity_max = vel.length() * 1.2
			m.angular_velocity_min = -float(fx["rot"]) / sec
			m.angular_velocity_max = float(fx["rot"]) / sec
			m.particle_flag_disable_z = true
			var grad := Gradient.new()
			grad.set_color(0, Color(1, 1, 1, 0))
			grad.set_color(1, Color(1, 1, 1, 0))
			grad.add_point(0.15, Color(1, 1, 1, 1))
			grad.add_point(0.85, Color(1, 1, 1, 1))
			var gt := GradientTexture1D.new()
			gt.gradient = grad
			m.color_ramp = gt
			gp.process_material = m
			if _rm:
				gp.speed_scale = 0.0
			art.add_child(gp)
			systems.append(gp)
	c["particles"] = systems


# ── Petlja (jedna za cijelu listu) ───────────────────────────────────────────

func tick(delta: float) -> void:
	var t := _time
	for ci in _cards.size():
		var c: Dictionary = _cards[ci]
		var node: Control = c["node"]
		if not node.visible:
			continue
		if c.has("sprites"):
			var k := _k
			for e in c["sprites"]:
				var st := KIT.anim_state(e["p"], t, _rm)
				var s: Sprite2D = e["s"]
				s.position = (e["base"] as Vector2) + Vector2(st[0], st[1]) * k
				s.rotation_degrees = st[2]
				s.scale = Vector2(st[3], st[4])
				s.modulate.a = st[5]
		# Fokus: ostale kartice zadržavaju zadnji crtež (bez queue_redraw = CPU 0).
		var moving := not _focus_only or ci == _focus
		if c.has("drawer") and moving:
			var d: Node2D = c["drawer"]
			d.set("time", t)
			if not _rm:
				d.queue_redraw()
		if c.has("flower_drawer") and moving:
			var fd: Node2D = c["flower_drawer"]
			fd.set("time", t)
			if not _rm:
				fd.queue_redraw()
		if c.has("mm"):
			_fill_mm(c["mm"], t)
		if _variant.begins_with("nodes") and not _rm:
			for f in c.get("flowers", []):
				var i := int(f["i"])
				var period := UiSeasons.SWAY_SEC + float(i % 5) * UiSeasons.SWAY_STEP
				(f["node"] as Sprite2D).rotation_degrees = UiSeasons.SWAY_DEG * sin(TAU * (t - 0.37 * i) / period)


func _fill_mm(m: Dictionary, t: float) -> void:
	var mm: MultiMesh = m["mm"]
	var parts: Array = m["parts"]
	var origin: Vector2 = m["origin"]
	var custom: PackedFloat32Array = m["custom"]
	var sizes: Array = m["sizes"]
	var buf := PackedFloat32Array()
	buf.resize(parts.size() * 16)
	var k := _k
	for i in parts.size():
		var p: Dictionary = parts[i]
		var st := KIT.anim_state(p, t, _rm)
		var sz: Vector2 = sizes[i]
		var pos := origin + Vector2(float(p["cx"]) - KIT.ART_X0 + st[0], float(p["cy"]) + st[1]) * k
		var xf := Transform2D(deg_to_rad(st[2]), Vector2(sz.x * st[3], sz.y * st[4]), 0.0, pos)
		var o := i * 16
		buf[o] = xf.x.x
		buf[o + 1] = xf.y.x
		buf[o + 2] = 0.0
		buf[o + 3] = xf.origin.x
		buf[o + 4] = xf.x.y
		buf[o + 5] = xf.y.y
		buf[o + 6] = 0.0
		buf[o + 7] = xf.origin.y
		buf[o + 8] = 1.0
		buf[o + 9] = 1.0
		buf[o + 10] = 1.0
		buf[o + 11] = st[5]
		buf[o + 12] = custom[i * 4]
		buf[o + 13] = custom[i * 4 + 1]
		buf[o + 14] = custom[i * 4 + 2]
		buf[o + 15] = custom[i * 4 + 3]
	mm.buffer = buf


class _Ticker:
	extends Node
	var owner_ref: Object

	func _process(delta: float) -> void:
		if owner_ref != null:
			owner_ref.call("tick", delta)


## Cvijeće kartice u jednom _draw (varijanta draw): rotacija oko dna, iz vremena.
class _FlowerDraw:
	extends Node2D
	var flowers: Array = []
	var time := 0.0
	var still := false

	func _draw() -> void:
		for f in flowers:
			var tex: Texture2D = f["tex"]
			var i := int(f["i"])
			var period := UiSeasons.SWAY_SEC + float(i % 5) * UiSeasons.SWAY_STEP
			var a := 0.0 if still else deg_to_rad(UiSeasons.SWAY_DEG * sin(TAU * (time - 0.37 * i) / period))
			var sc := float(f["size"]) / maxf(1.0, float(tex.get_height()))
			draw_set_transform(f["pos"], a, Vector2(sc, sc))
			draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height()))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Jedan _draw po kartici: svi dijelovi u jednu mrežu iz atlasa (jedan draw poziv), iz vremena.
class _CardDraw:
	extends Node2D
	const KITC := preload("res://scripts/dev/redesign_bench_kit.gd")
	var parts: Array = []
	var regions: Array = []
	var atlas: Texture2D
	var k := 1.0
	var origin := Vector2.ZERO
	var time := 0.0
	var still := false

	func _draw() -> void:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		var asz := Vector2(atlas.get_size())
		for i in parts.size():
			var p: Dictionary = parts[i]
			var st := KITC.anim_state(p, time, still)
			if st[5] <= 0.003:
				continue
			var rg: Rect2 = regions[i]
			var c := origin + Vector2(float(p["cx"]) - KITC.ART_X0 + st[0], float(p["cy"]) + st[1]) * k
			var hw := rg.size * 0.5
			var piv := Vector2(0.0, st[6] * k)
			var xf := Transform2D(deg_to_rad(st[2]), Vector2(st[3], st[4]), 0.0, c + piv)
			var base := pts.size()
			pts.append(xf * (Vector2(-hw.x, -hw.y) - piv))
			pts.append(xf * (Vector2(hw.x, -hw.y) - piv))
			pts.append(xf * (Vector2(hw.x, hw.y) - piv))
			pts.append(xf * (Vector2(-hw.x, hw.y) - piv))
			var u0 := rg.position / asz
			var u1 := rg.end / asz
			uvs.append_array([u0, Vector2(u1.x, u0.y), u1, Vector2(u0.x, u1.y)])
			var col := Color(1, 1, 1, st[5])
			cols.append_array([col, col, col, col])
			idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), atlas.get_rid())
