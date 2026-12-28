extends RefCounted

## Dev (redesign bench) · efekat 5: novi Journal (journal/spec.md § 3.3–3.5, 6, 7, 10, 11).
## Stranica sezone: scena (pečena karta sezone + ≤ 12 čestica + ★3 cvijet koji se njiše), traka,
## mreža 6 kartica 3 u redu (cvijet se njiše, kartica s nagradom ima zlatni sjaj koji diše),
## livada 13 mjesta. Mjeri se:
##   journal_idle   — stranica miruje: shader (njihanje / sjaj u shaderu, čestice u vertex shaderu)
##                    vs process (GDScript svaki frejm piše rotation / modulate na Control — #96)
##   journal_turn   — okret stranice oko hrpta 520 ms svakih 1,3 s: scale_prebuilt (scale.x + sjena,
##                    sljedeća stranica gotova unaprijed) · scale_build_on_turn (gradi se u frejmu
##                    okreta) · snapshot (stara stranica jednom u SubViewport, okreće se jedna tekstura) ·
##                    scale_chunked (sljedeća stranica se gradi po komad u frejmu poslije okreta: ljuska +
##                    scena, traka, 6 kartica, livada — obrazac _build_tick / JournalSkeleton);
##                    Reduce motion: crossfade 160 ms
##   journal_claim  — ★3 claim svakih 1,4 s (bljesak + odskok kartice, prsten, 8 iskri, „+60",
##                    6 coina lepezom pa lukom do brojača, brojač poskoči): pool (ScatterBurst + čvorovi
##                    prstena/iskri iz bazena) vs naive (novi čvorovi i tweenovi za svaki claim);
##                    collect_n = 6 cvjetova po 140 ms, ≤ 12 coina u zraku; Reduce motion: jedan coin
##   journal_detail — detalj cvijeta otvori / zatvori svakih 1,6 s (zastor 220, kartica 46 px + fade
##                    320, FLIP cvijeta 340, 7 stavki stagger, hero s 16 čestica): prebuilt vs
##                    build_on_open; detail_idle = otvoren detalj: sway shader vs process rotacija vs
##                    page_hidden (sway shader, a stranica ispod detalja je visible = false — pravilo 20);
##                    hero_baked = scena hera pečena u JEDAN sloj (back + mid + rim) umjesto 3 · baked_hide =
##                    pečen hero + stranica ispod sakrivena dok je detalj otvoren do kraja · baked_hidden
##                    (detail_idle) = pečen hero + stranica skrivena

##
## Faza 2 (MM_PHASE, podrazumijevano; journal.md § Pokret, zvuk i FPS — „igra je uzor"):
##   stranica — cvijeće na karticama i ★3 cvijet u baneru stoje (njihanje izbačeno); kartica s
##     nagradom ima PRAVI shader igre (JournalClaimFx.SHADER_CODE: sjaj 1,2 s alfa 0,35–0,75, tamnozlatna
##     ivica 0,8–1, 4 iskre na uglovima 1,6 s s pomakom 0,27) i crtež koji zatitra svakih 2,4 s (5°,
##     0,5 s); faza po cvijetu = hash(id) % 997 / 997 · 1,9 s, kao red igre
##   okret — 0,52 s CUBIC IN-OUT; Reduce motion = isti okret × 0,55 (0,29 s), ne pretapanje
##   nagrada — bez bljeska i poskoka kartice i bez „+60"; pilula → tačkice odmah, sjaj nestane;
##     prsten + 8 iskri, crtež 1,18 (0,12 QUAD OUT → 0,2 BACK), 6 coina (ScatterBurst igre);
##     Collect N: razmak 0,09 s, min(6, 24 / 6) = 4 coina po cvijetu; RM: 1 coin, bez prstena i popa
##   detalj — sheet igre (flower_detail_sheet SheetSlide): 2 frejma ispod ekrana, pa odozdo 0,32 s
##     CUBIC OUT, zastor 0,2 s linearno; zatvaranje 0,28 s CUBIC IN. Nema FLIP-a, ulaza blok po blok
##     ni disanja / njihanja cvijeta; hero zadržava 16 čestica. RM: odmah.

const KIT := preload("res://scripts/dev/redesign_bench_kit.gd")

const DP := 2.6667
const PAGE := Rect2(0, 420, 1080, 1780)
const CARD := Vector2(320, 475)
const TURN_SEC := 0.52
const TURN_LOOP := 1.3
const CLAIM_LOOP := 1.4
const DETAIL_LOOP := 1.6
const SEASONS_ORDER := ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy"]
# Faza 2: tokeni igre.
const CLAIM_MARGIN := 36.0
const SHEET_OPEN := 0.32
const SHEET_CLOSE := 0.28
const SHEET_SCRIM := 0.2
const SHEET_FRAMES_BELOW := 2

var _host: Control
var _root: Control
var _book: Control
var _case := ""
var _variant := ""
var _rm := false
var _size := Vector2.ZERO
var _info := ""
var _time := 0.0
var _tick: Node
var _k := 0.941
var _page_cur: Control
var _page_next: Control
var _page_i := 0
var _turn_n := -1
var _turn_t0 := -1.0
var _shade: ColorRect
var _fold: TextureRect
var _snap_vp: SubViewport
var _snap_rect: TextureRect
var _build_ms: Array[float] = []
var _process_nodes: Array = []
var _sway_mat: ShaderMaterial
var _glow_mat: ShaderMaterial
var _counter: Panel
var _counter_label: Label
var _coins := 12500
var _burst: ScatterBurst
var _coin_tex: Texture2D
var _ring_pool: Array[Node2D] = []
var _claim_n := -1
var _detail: Control
var _detail_n := -1
var _detail_flower: CanvasItem
var _turning := false
var _detail_items: Array[Control] = []
var _detail_scrim: ColorRect
var _detail_card: Control
var _detail_open := false
var _job: Dictionary = {}
var _step_ms: Array[float] = []
var _step_by: Dictionary = {}
var _hero_baked := false
var _sheet_wait := -1
var _claim_glows: Array[CanvasItem] = []


func cases() -> Array:
	return [
		{"id": "journal_idle", "variants": ["shader", "process"], "rm": [false, true], "secs": 4.0},
		{"id": "journal_turn", "variants": ["scale_prebuilt", "scale_build_on_turn", "snapshot", "scale_chunked"], "rm": [false, true], "secs": 5.2},
		{"id": "journal_claim", "variants": ["pool", "naive"], "rm": [false, true], "secs": 5.6},
		{"id": "journal_collect_n", "variants": ["pool", "naive"], "rm": [false], "secs": 5.6},
		{"id": "journal_detail", "variants": ["prebuilt", "build_on_open", "hero_baked", "baked_hide"], "rm": [false, true], "secs": 6.4},
		{"id": "journal_detail_idle", "variants": ["sway_shader", "process_rotation", "page_hidden", "baked_hidden"], "rm": [false], "secs": 4.0},
	]


func info() -> String:
	var extra := ""
	if not _build_ms.is_empty():
		var mx := 0.0
		var sum := 0.0
		for b in _build_ms:
			mx = maxf(mx, b)
			sum += b
		extra = ", gradnja u frejmu %.1f ms prosj. / %.1f max (×%d)" % [sum / _build_ms.size(), mx, _build_ms.size()]
	if not _step_ms.is_empty():
		var smx := 0.0
		var ssum := 0.0
		for b in _step_ms:
			smx = maxf(smx, b)
			ssum += b
		extra += ", korak gradnje %.2f ms prosj. / %.2f max (×%d)" % [ssum / _step_ms.size(), smx, _step_ms.size()]
		var parts: Array[String] = []
		for n in ["scena", "traka", "kartica", "livada"]:
			if _step_by.has(n):
				var l: Array = _step_by[n]
				l.sort()
				parts.append("%s %.1f / %.1f" % [n, l[l.size() / 2], l[l.size() - 1]])
		extra += " [medijan / max po komadu: %s]" % ", ".join(parts)
	if _hero_baked:
		extra += ", hero pečen u 1 sloj"
	return _info + extra


func prepare(size: Vector2) -> void:
	_size = size
	for s in SEASONS_ORDER:
		KIT.card_layers(s, _k, "full")
		_fx(s, 12)
		_fx(s, 16)
		for f in KIT.roster(s):
			for tier in [1, 2, 3]:
				KIT.flower_tex(f, tier)
	_hero_tex(SEASONS_ORDER[0])


func build(case_id: String, variant: String, rm: bool, host: Control, size: Vector2) -> void:
	_case = case_id
	_variant = variant
	_rm = rm
	_host = host
	_size = size
	_time = 0.0
	_page_i = 0
	_turn_n = -1
	_turn_t0 = -1.0
	_claim_n = -1
	_detail_n = -1
	_detail_open = false
	_build_ms.clear()
	_process_nodes.clear()
	_ring_pool.clear()
	_detail_items.clear()
	_detail = null
	_job = {}
	_step_ms.clear()
	_step_by.clear()
	_hero_baked = variant in ["hero_baked", "baked_hide", "baked_hidden"]
	_sheet_wait = -1
	_claim_glows.clear()
	_snap_vp = null
	_snap_rect = null
	_page_next = null
	var t0 := Time.get_ticks_usec()
	_root = Control.new()
	_root.name = "JournalBench"
	_root.size = size
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_root)
	_sway_mat = ShaderMaterial.new()
	_sway_mat.shader = _sway_shader()
	_sway_mat.set_shader_parameter("still", 1.0 if rm else 0.0)
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = _glow_shader()
	_glow_mat.set_shader_parameter("still", 1.0 if rm else 0.0)
	var bg := ColorRect.new()
	bg.color = Color("f6edff")
	bg.size = size
	_root.add_child(bg)
	_build_chrome()
	_book = Control.new()
	_book.name = "Book"
	_book.position = PAGE.position
	_book.size = PAGE.size
	_book.clip_contents = true
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_book)
	var proc := variant == "process"
	_page_cur = _make_page(SEASONS_ORDER[0], proc)
	_book.add_child(_page_cur)
	if case_id == "journal_turn" and variant != "scale_build_on_turn":
		_page_next = _make_page(SEASONS_ORDER[1], false)
		_page_next.visible = false
		_book.add_child(_page_next)
		_book.move_child(_page_next, 0)
	if case_id == "journal_turn":
		_shade = ColorRect.new()
		_shade.color = Color(0.1, 0.08, 0.12, 0.9)
		_shade.size = PAGE.size
		_shade.visible = false
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_book.add_child(_shade)
		_fold = TextureRect.new()
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0))
		g.set_color(1, Color(0, 0, 0, 0.55))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 64
		gt.height = 4
		_fold.texture = gt
		_fold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fold.stretch_mode = TextureRect.STRETCH_SCALE
		_fold.size = Vector2(120, PAGE.size.y)
		_fold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fold.visible = false
		if variant == "snapshot":
			_snap_vp = SubViewport.new()
			_snap_vp.size = Vector2i(PAGE.size)
			_snap_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_snap_vp.transparent_bg = false
			_root.add_child(_snap_vp)
			_snap_rect = TextureRect.new()
			_snap_rect.texture = _snap_vp.get_texture()
			_snap_rect.size = PAGE.size
			_snap_rect.visible = false
			_snap_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_book.add_child(_snap_rect)
		# Sjena pregiba ide uz pokretnu ivicu stranice koja se okreće (iznad svih stranica).
		_book.add_child(_fold)
	if case_id.begins_with("journal_claim") or case_id == "journal_collect_n":
		_burst = ScatterBurst.new()
		_root.add_child(_burst)
		if variant == "pool":
			_burst.prewarm(12)
			for i in 6:
				_ring_pool.append(_make_ring_fx())
	if case_id.begins_with("journal_detail") and variant != "build_on_open":
		_detail = _make_detail(variant == "process_rotation", _hero_baked)
		_root.add_child(_detail)
		_detail.visible = case_id == "journal_detail_idle"
		if case_id == "journal_detail_idle":
			_detail_open = true
			# Detalj pokriva stranicu (neprozirna kartica): kad je otvoren do kraja, stranica ispod se ne crta.
			if variant == "page_hidden" or variant == "baked_hidden":
				_page_cur.visible = false
	_tick = _Ticker.new()
	_tick.owner_ref = self
	_root.add_child(_tick)
	_info = "stranica %dx%d (6 kartica %dx%d, scena + ≤12 čestica, livada 13), %s, gradnja %.1f ms" % [
		int(PAGE.size.x), int(PAGE.size.y), int(CARD.x), int(CARD.y),
		"faza 2: cvijeće stoji, sjaj nagrade = shader igre, detalj = sheet" if KIT.p2() else "faza 1: njihanje, sjaj 1,6 s, FLIP",
		(Time.get_ticks_usec() - t0) / 1000.0]


## Headless provjera (redesign_bench_check.gd): šta faza 2 ne smije imati. Prazno = u redu.
func phase_check() -> Array[String]:
	var out: Array[String] = []
	if not KIT.p2() or _root == null:
		return out
	var sway := 0
	for n in _root.find_children("*", "CanvasItem", true, false):
		var m := (n as CanvasItem).material as ShaderMaterial
		if m != null and m.shader == _sway_sh and _sway_sh != null:
			sway += 1
	if sway > 0:
		out.append("faza 2: %d čvorova se njiše (sway shader)" % sway)
	for e in _process_nodes:
		if str(e["kind"]) in ["sway", "glow"]:
			out.append("faza 2: process čvor „%s“ (njihanje / stari sjaj)" % e["kind"])
			break
	if _page_cur != null and is_instance_valid(_page_cur) and _case != "journal_detail_idle":
		var glow := _page_cur.get_node_or_null("Card_1/ClaimGlow") as CanvasItem
		if glow == null:
			out.append("faza 2: kartica s nagradom nema ClaimGlow")
		elif (glow.material as ShaderMaterial).shader.code != JournalClaimFx.SHADER_CODE:
			out.append("faza 2: ClaimGlow nije shader igre")
	return out


func teardown() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_burst = null
	_detail = null


# ── Gradnja ──────────────────────────────────────────────────────────────────

func _build_chrome() -> void:
	_root.add_child(KIT.panel(KIT.box(Color("fff8f0"), 0, 0), Rect2(0, 0, _size.x, 143)))
	_counter = KIT.panel(KIT.box(Color("fff8f0"), 40, 5), Rect2(40, 30, 300, 88))
	_counter_label = KIT.label(str(_coins), 44, 900)
	_counter_label.position = Vector2(90, 14)
	_counter.add_child(_counter_label)
	_root.add_child(_counter)
	var title := KIT.panel(KIT.box(Color("fff8f0"), 36, 5, Color("2d3436"), 6), Rect2(32, 160, _size.x - 64, 120))
	title.add_child(KIT.label("  Bloom Album   13 / 60 blooms kept", 44, 900))
	_root.add_child(title)
	for i in 3:
		var seg := KIT.panel(KIT.box(Color("fff8f0") if i == 0 else Color("efe4f7"), 30, 4), Rect2(32 + i * 340, 296, 330, 110))
		seg.add_child(KIT.label(["  Album", "  Seasons", "  Blooms"][i], 40, 800))
		_root.add_child(seg)
	_root.add_child(KIT.panel(KIT.box(Color("fff8f0"), 0, 0), Rect2(0, _size.y - 200, _size.x, 200)))


func _make_page(season: String, process_anim: bool) -> Control:
	var t0 := Time.get_ticks_usec()
	var job := _page_job(season, process_anim)
	for st in job["steps"]:
		(st as Callable).call()
	var page: Control = job["page"]
	page.set_meta("build_ms", (Time.get_ticks_usec() - t0) / 1000.0)
	return page


## Stranica kao niz koraka (ljuska + scena, traka, 6 kartica, livada): _make_page ih izvrši odmah,
## scale_chunked po jedan u frejmu (obrazac _build_tick + JournalSkeleton u collection_journal.gd).
func _page_job(season: String, process_anim: bool) -> Dictionary:
	var page := Control.new()
	page.name = "Page_%s" % season
	page.size = PAGE.size
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var steps: Array[Callable] = []
	var names: Array[String] = []
	steps.append(func() -> void: _page_scene(page, season, process_anim))
	names.append("scena")
	steps.append(func() -> void: _page_strip(page, season))
	names.append("traka")
	for i in 6:
		steps.append(func() -> void: _page_card(page, season, i, process_anim))
		names.append("kartica")
	steps.append(func() -> void: _page_meadow(page, season))
	names.append("livada")
	return {"page": page, "steps": steps, "names": names, "next": 0}


func _page_scene(page: Control, season: String, process_anim: bool) -> void:
	page.add_child(KIT.panel(KIT.box(Color("fff8f0"), 30, 5), Rect2(16, 0, PAGE.size.x - 32, PAGE.size.y + 40)))
	# Scena 104 dp.
	var scene := Control.new()
	scene.clip_contents = true
	scene.position = Vector2(32, 16)
	scene.size = Vector2(PAGE.size.x - 64, 277)
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(scene)
	var layers: Dictionary = KIT.card_layers(season, _k, "full")
	var cover := scene.size.x / (KIT.ART_W * _k)
	for g in ["back", "mid", "rim"]:
		if not layers.has(g):
			continue
		var tr := TextureRect.new()
		tr.texture = layers[g]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.size = Vector2(KIT.ART_W, KIT.ART_H) * _k * cover
		tr.position = Vector2(0, scene.size.y - tr.size.y)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scene.add_child(tr)
	var fx := _fx(season, 12)
	var parts: Array = fx["parts"]
	if not parts.is_empty():
		var at: Dictionary = fx["at"]
		var origin := Vector2(0, scene.size.y - KIT.ART_H * _k * cover)
		if process_anim:
			var regions: Array = at["regions"]
			for pi in parts.size():
				var p: Dictionary = parts[pi]
				var s := Sprite2D.new()
				var atex := AtlasTexture.new()
				atex.atlas = at["tex"]
				atex.region = regions[pi]
				s.texture = atex
				s.scale = Vector2.ONE * cover
				scene.add_child(s)
				_process_nodes.append({"kind": "part", "n": s, "p": p, "base": origin + Vector2(float(p["cx"]) - KIT.ART_X0, float(p["cy"])) * _k * cover, "k": _k * cover})
		else:
			var pm: Dictionary = fx["pm"]
			var mi := MeshInstance2D.new()
			mi.mesh = pm["mesh"]
			mi.texture = at["tex"]
			mi.position = origin
			mi.scale = Vector2.ONE * cover
			var mat := ShaderMaterial.new()
			mat.shader = KIT.particle_shader()
			mat.set_shader_parameter("params", pm["params"])
			mat.set_shader_parameter("k", _k)
			mat.set_shader_parameter("still", 1.0 if _rm else 0.0)
			mi.material = mat
			scene.add_child(mi)
	var veil := ColorRect.new()
	veil.color = Color(1, 0.97, 0.94, 0.35)
	veil.size = Vector2(scene.size.x * 0.55, scene.size.y)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.add_child(veil)
	var chap := KIT.label("Chapter %d" % (SEASONS_ORDER.find(season) + 1), 34, 800)
	chap.position = Vector2(30, 40)
	scene.add_child(chap)
	var roster := KIT.roster(season)
	var hero_id: String = roster[roster.size() - 1] if not roster.is_empty() else "clover"
	scene.add_child(_flower(hero_id, 3, Rect2(scene.size.x - 250, 30, 220, 230), process_anim and not KIT.p2()))


func _page_strip(page: Control, season: String) -> void:
	# Traka 64 dp.
	var strip := KIT.panel(KIT.box(Color("fff8f0"), 24, 5, Color("2d3436"), 6), Rect2(32, 300, PAGE.size.x - 64, 171))
	var def: SeasonDef = SeasonCatalog.get_def(season)
	strip.add_child(KIT.label("  %s   4 / 6 kept" % (def.display_name if def != null else season), 44, 900))
	strip.add_child(KIT.panel(KIT.box(Color("e8c44a"), 40, 5), Rect2(PAGE.size.x - 64 - 330, 30, 300, 110)))
	page.add_child(strip)


func _page_card(page: Control, season: String, i: int, process_anim: bool) -> void:
	# Mreža 6 kartica 3 u redu.
	var roster := KIT.roster(season)
	var col := i % 3
	var row := i / 3
	var at_pos := Vector2(48 + col * (CARD.x + 16), 500 + row * (CARD.y + 24))
	var card := Control.new()
	card.name = "Card_%d" % i
	card.position = at_pos
	card.size = CARD
	card.pivot_offset = CARD * 0.5
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(card)
	var rarity: Color = [Color("9cc8ff"), Color("c9a8ff"), Color("ffd66b")][i % 3]
	var fid: String = roster[i % roster.size()] if not roster.is_empty() else "clover"
	var p2 := KIT.p2()
	if i == 1 and not p2:
		var glow := Panel.new()
		glow.add_theme_stylebox_override("panel", KIT.box(Color(1, 0.84, 0.3, 1), 40, 0))
		glow.position = Vector2(-14, -14)
		glow.size = CARD + Vector2(28, 28)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if process_anim:
			_process_nodes.append({"kind": "glow", "n": glow})
		else:
			glow.material = _glow_mat
		card.add_child(glow)
	card.add_child(KIT.panel(KIT.box(Color("fff8f0"), 30, 5, Color("2d3436"), 6), Rect2(Vector2.ZERO, CARD)))
	var ph := float(hash(fid) % 997) / 997.0 * 1.9
	if i == 1 and p2:
		card.add_child(_claim_glow(ph, process_anim))
	var plate := KIT.panel(KIT.box(rarity, 24, 4), Rect2(14, 14, CARD.x - 28, 261))
	plate.name = "Plate"
	card.add_child(plate)
	var fl := _flower(fid, 3 if i < 4 else 2, Rect2(40, 40, CARD.x - 80, 230), process_anim and not p2, 0.0,
		ph if (i == 1 and p2) else -1.0, process_anim)
	fl.name = "Flower"
	card.add_child(fl)
	var nm := KIT.label(SeedCatalog.display_name(fid), 37, 800)
	nm.position = Vector2(20, 290)
	nm.size = Vector2(CARD.x - 40, 90)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(nm)
	if i == 1:
		var pill := KIT.panel(KIT.box(Color("e8c44a"), 40, 4), Rect2(CARD.x * 0.5 - 90, CARD.y - 100, 180, 83))
		pill.name = "Pill"
		pill.add_child(KIT.label("  +60", 40, 900))
		card.add_child(pill)
	else:
		for d in 3:
			card.add_child(KIT.panel(KIT.box(Color("7fc9ac") if d < 2 else Color("e8c44a"), 12, 0), Rect2(CARD.x * 0.5 - 60 + d * 44, CARD.y - 70, 28, 28)))


func _page_meadow(page: Control, season: String) -> void:
	# Livada 13 mjesta.
	var roster := KIT.roster(season)
	var meadow := KIT.panel(KIT.box(Color("cfe8b8"), 30, 4), Rect2(32, 1520, PAGE.size.x - 64, 229))
	for i in 13:
		var fid2: String = roster[i % maxi(1, roster.size())] if not roster.is_empty() else "clover"
		var tr2 := TextureRect.new()
		tr2.texture = KIT.flower_tex(fid2, 3)
		tr2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr2.position = Vector2(20 + i * 76, 90 + (i % 2) * 40)
		tr2.size = Vector2(70, 70)
		tr2.modulate.a = 1.0 if i < 8 else 0.3
		tr2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meadow.add_child(tr2)
	page.add_child(meadow)


## Pečen hero detalja: back + mid + rim sezone u JEDNU teksturu (u igri: jedan PNG po sezoni pri
## importu). Statičan keš — gradnja detalja mjeri samo čvorove.
static var _hero_cache: Dictionary = {}


func _hero_tex(season: String) -> Texture2D:
	var key := "%s|%.3f" % [season, _k]
	if _hero_cache.has(key):
		return _hero_cache[key]
	var groups := {"back": ["sky", "far"], "mid": ["mid", "near"], "rim": ["rim"]}
	var base: Image = null
	for g in ["back", "mid", "rim"]:
		var names: Array = groups[g]
		var img := KIT.cached_image("%s_%s_full_%d" % [season, g, int(round(_k * 1000.0))], func() -> Image:
			return KIT._compose_layers(season, names, _k, "full"))
		if img == null or img.is_empty():
			continue
		if base == null:
			base = img.duplicate() as Image
			base.convert(Image.FORMAT_RGBA8)
		else:
			img.convert(Image.FORMAT_RGBA8)
			base.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	var tex: Texture2D = ImageTexture.create_from_image(base) if base != null else null
	_hero_cache[key] = tex
	return tex


func _start_job(season: String) -> void:
	_job = _page_job(season, false)
	var p: Control = _job["page"]
	p.visible = false
	_book.add_child(p)
	_book.move_child(p, 0)


## Jedan korak gradnje sljedeće stranice u frejmu; kad je zadnji gotov, stranica je spremna.
func _job_step() -> void:
	var steps: Array = _job["steps"]
	var i: int = _job["next"]
	if i < steps.size():
		var tb := Time.get_ticks_usec()
		(steps[i] as Callable).call()
		var ms := (Time.get_ticks_usec() - tb) / 1000.0
		_step_ms.append(ms)
		var nm: String = (_job["names"] as Array)[i]
		if not _step_by.has(nm):
			_step_by[nm] = []
		(_step_by[nm] as Array).append(ms)
		i += 1
		_job["next"] = i
	if i >= steps.size():
		_page_next = _job["page"]
		_job = {}


static var _fx_cache: Dictionary = {}


## Dijelovi ambijenta scene (≤ n, samo ambijentalne vrste), njihov atlas i mreža čestica — keš po
## (sezona, n): u igri bi atlas bio pečen pri importu, pa gradnja stranice / detalja mjeri samo čvorove.
func _fx(season: String, n: int) -> Dictionary:
	var key := "%s|%d|%.3f" % [season, n, _k]
	if _fx_cache.has(key):
		return _fx_cache[key]
	var parts: Array = []
	for p in KIT.card_parts(season, _k):
		if int(p["kind"]) <= KIT.K.STREAK and parts.size() < n:
			parts.append(p)
	var out := {"parts": parts, "at": {}, "pm": {}}
	if not parts.is_empty():
		var at := KIT.pack_atlas(parts)
		out["at"] = at
		out["pm"] = KIT.particle_mesh(parts, at["regions"], at["size"], _k, Vector2.ZERO)
	_fx_cache[key] = out
	return out


## Cvijet koji se njiše. process: TextureRect (Control) kojem GDScript svaki frejm piše rotaciju —
## obrazac koji greske-katalog #96 zabranjuje (mjeri se koliko košta). shader: Sprite2D s pivotom
## u dnu (offset), njihanje u vertex shaderu iz TIME, faza iz položaja — CPU 0 po frejmu.
func _flower(type_id: String, tier: int, rect: Rect2, process_anim: bool, breathe: float = 0.0,
		wobble_ph: float = -1.0, wobble_process: bool = false) -> CanvasItem:
	var tex := KIT.flower_tex(type_id, tier)
	if wobble_ph >= 0.0 and wobble_process:
		# Faza 2, varijanta process: titranje nagrade piše GDScript (kao tween igre).
		var tw := TextureRect.new()
		tw.texture = tex
		tw.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tw.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tw.position = rect.position
		tw.size = rect.size
		tw.pivot_offset = Vector2(rect.size.x * 0.5, rect.size.y)
		tw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_process_nodes.append({"kind": "wobble", "n": tw, "ph": wobble_ph})
		return tw
	if process_anim:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = rect.position
		tr.size = rect.size
		tr.pivot_offset = Vector2(rect.size.x * 0.5, rect.size.y)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_process_nodes.append({"kind": "sway", "n": tr, "ph": fposmod(rect.position.x * 0.0137, 1.0)})
		return tr
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	var ts := Vector2(tex.get_size()) if tex != null else Vector2(100, 100)
	s.offset = Vector2(-ts.x * 0.5, -ts.y)
	var k := minf(rect.size.x / ts.x, rect.size.y / ts.y)
	s.scale = Vector2(k, k)
	s.position = rect.position + Vector2(rect.size.x * 0.5, rect.size.y)
	if wobble_ph >= 0.0:
		var wm := ShaderMaterial.new()
		wm.shader = _wobble_shader()
		wm.set_shader_parameter("phase", wobble_ph)
		wm.set_shader_parameter("still", 1.0 if _rm else 0.0)
		s.material = wm
	elif KIT.p2():
		pass
	elif breathe > 0.0:
		var m := ShaderMaterial.new()
		m.shader = _sway_shader()
		m.set_shader_parameter("still", 1.0 if _rm else 0.0)
		m.set_shader_parameter("breathe", breathe)
		s.material = m
	else:
		s.material = _sway_mat
	return s


## Faza 2: sjaj / ivica / 4 iskre nagrade — pravi shader igre (JournalClaimFx), oko cijele kartice.
func _claim_glow(ph: float, process_anim: bool) -> CanvasItem:
	var cr := ColorRect.new()
	cr.name = "ClaimGlow"
	cr.color = Color.WHITE
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.position = Vector2(-CLAIM_MARGIN, -CLAIM_MARGIN)
	cr.size = CARD + Vector2.ONE * CLAIM_MARGIN * 2.0
	var m := ShaderMaterial.new()
	m.shader = _claim_shader()
	m.set_shader_parameter("node_size", cr.size)
	m.set_shader_parameter("box_size", CARD)
	m.set_shader_parameter("margin", CLAIM_MARGIN)
	m.set_shader_parameter("radius", 30.0)
	m.set_shader_parameter("ring_w", JournalClaimFx.RING_W)
	m.set_shader_parameter("glow_w", JournalClaimFx.GLOW_W)
	m.set_shader_parameter("glow_grow", JournalClaimFx.GLOW_GROW)
	m.set_shader_parameter("spark", JournalClaimFx.SPARK)
	m.set_shader_parameter("gold", JournalClaimFx.GOLD)
	m.set_shader_parameter("gold_deep", JournalClaimFx.GOLD_DEEP)
	m.set_shader_parameter("motion", 0.0 if _rm else 1.0)
	m.set_shader_parameter("phase", ph)
	m.set_shader_parameter("glow_period", JournalClaimFx.GLOW_PERIOD)
	m.set_shader_parameter("spark_period", JournalClaimFx.SPARK_PERIOD)
	cr.material = m
	if process_anim:
		# varijanta process: vrijeme piše GDScript svaki frejm (time_override), kao #96 obrazac.
		_process_nodes.append({"kind": "claim_glow", "n": cr, "m": m})
	_claim_glows.append(cr)
	return cr


static var _sway_sh: Shader
static var _glow_sh: Shader
static var _claim_sh: Shader
static var _wobble_sh: Shader


static func _claim_shader() -> Shader:
	if _claim_sh == null:
		_claim_sh = Shader.new()
		_claim_sh.code = JournalClaimFx.SHADER_CODE
	return _claim_sh


## Faza 2: crtež nagrade zatitra svakih 2,4 s (5°, 0,5 s; sin(k·2π·2)·(1 − k), kao
## JournalClaimFx._wobble_at), pivot = dno-sredina (Sprite2D offset −w/2, −h).
static func _wobble_shader() -> Shader:
	if _wobble_sh == null:
		_wobble_sh = Shader.new()
		_wobble_sh.code = """
shader_type canvas_item;
uniform float phase = 0.0;
uniform float still = 0.0;
void vertex() {
	float t = still > 0.5 ? 0.0 : TIME + phase;
	float k = mod(t, 2.4) / 0.5;
	float a = k < 1.0 ? radians(5.0) * sin(k * 6.2831853 * 2.0) * (1.0 - k) : 0.0;
	VERTEX = vec2(VERTEX.x * cos(a) - VERTEX.y * sin(a), VERTEX.x * sin(a) + VERTEX.y * cos(a));
}
"""
	return _wobble_sh


## Njihanje Sprite2D čiji je pivot (0, 0) = dno-sredina (offset −w/2, −h): ±2,6°, period 3–3,8 s,
## faza iz položaja čvora; breathe = disanje veličine (detalj: 1,8 %, 2,3 s).
static func _sway_shader() -> Shader:
	if _sway_sh == null:
		_sway_sh = Shader.new()
		_sway_sh.code = """
shader_type canvas_item;
uniform float deg = 2.6;
uniform float breathe = 0.0;
uniform float still = 0.0;
void vertex() {
	float ox = MODEL_MATRIX[3].x + MODEL_MATRIX[3].y * 0.37;
	float ph = fract(ox * 0.0137);
	float period = 3.0 + floor(ph * 5.0) * 0.2;
	float t = still > 0.5 ? 0.0 : TIME;
	float a = radians(deg) * sin(6.2831 * (t / period + ph));
	float s = 1.0 + breathe * sin(6.2831 * t / 2.3);
	vec2 v = VERTEX * s;
	VERTEX = vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}
"""
	return _sway_sh


static func _glow_shader() -> Shader:
	if _glow_sh == null:
		_glow_sh = Shader.new()
		_glow_sh.code = """
shader_type canvas_item;
uniform float still = 0.0;
void fragment() {
	float t = still > 0.5 ? 0.0 : TIME;
	float a = still > 0.5 ? 0.6 : 0.35 + 0.35 * sin(6.2831 * t / 1.6);
	COLOR = vec4(COLOR.rgb, COLOR.a * a);
}
"""
	return _glow_sh


# ── Prsten + iskre nagrade (Node2D, bazen) ───────────────────────────────────

func _make_ring_fx() -> Node2D:
	var n := _RingFx.new()
	n.visible = false
	_root.add_child(n)
	return n


func _take_ring() -> Node2D:
	if _variant == "pool":
		for r in _ring_pool:
			if not r.visible:
				return r
	var n := _make_ring_fx()
	n.set_meta("naive", true)
	return n


# ── Petlja ───────────────────────────────────────────────────────────────────

func step(t: float) -> void:
	_time = t
	match _case:
		"journal_turn":
			_turn_loop(t)
		"journal_claim":
			_claim_loop(t, false)
		"journal_collect_n":
			_claim_loop(t, true)
		"journal_detail":
			_detail_loop(t)


func tick(_delta: float) -> void:
	if not _job.is_empty():
		_job_step()
	if _sheet_wait >= 0:
		_sheet_wait -= 1
		if _sheet_wait < 0:
			_slide_sheet_in()
	if _process_nodes.is_empty() or _rm:
		return
	for e in _process_nodes:
		var n: CanvasItem = e["n"]
		match str(e["kind"]):
			"sway":
				var c := n as Control
				var ph: float = e["ph"]
				c.rotation_degrees = 2.6 * sin(TAU * (_time / (3.0 + floor(ph * 5.0) * 0.2) + ph))
			"glow":
				n.modulate.a = 0.35 + 0.35 * sin(TAU * _time / 1.6)
			"claim_glow":
				(e["m"] as ShaderMaterial).set_shader_parameter("time_override", _time)
			"wobble":
				var ph2: float = e["ph"]
				var kw := fposmod(_time + ph2, JournalClaimFx.WOBBLE_EVERY) / JournalClaimFx.WOBBLE_SEC
				(n as Control).rotation = deg_to_rad(JournalClaimFx.WOBBLE_DEG) * sin(kw * TAU * 2.0) * (1.0 - kw) if kw < 1.0 else 0.0
			"part":
				var p: Dictionary = e["p"]
				var st := KIT.anim_state(p, _time, false)
				var s := n as Sprite2D
				var k: float = e["k"]
				s.position = e["base"] + Vector2(st[0], st[1]) * k
				s.rotation_degrees = st[2]
				s.modulate.a = st[5]


# Okret stranice ──────────────────────────────────────────────────────────────

func _turn_loop(t: float) -> void:
	var n := int(t / TURN_LOOP)
	var c := fposmod(t, TURN_LOOP)
	if n != _turn_n:
		_turn_n = n
		_begin_turn()
		_turning = true
	if not _turning:
		return
	var p2 := KIT.p2()
	var dur := (TURN_SEC * 0.55 if _rm else TURN_SEC) if p2 else (0.16 if _rm else TURN_SEC)
	var u := clampf(c / dur, 0.0, 1.0)
	var e := KIT.ease_in_out(u) if p2 else u * u * (3.0 - 2.0 * u)
	if _rm and not p2:
		_page_cur.modulate.a = 1.0 - e
		if u >= 1.0:
			_finish_turn()
		return
	var turning: Control = _snap_rect if _snap_rect != null else _page_cur
	if u < 1.0:
		turning.scale = Vector2(maxf(0.001, 1.0 - e), 1.0)
		_fold.visible = true
		_fold.modulate.a = sin(PI * u)
		_fold.position = Vector2(PAGE.size.x * (1.0 - e) - 120.0, 0)
		_shade.visible = true
		_shade.color.a = 0.9 * (1.0 - e)
		_page_next.position.x = 10.0 * (1.0 - e)
	else:
		_finish_turn()


func _begin_turn() -> void:
	var nxt: String = SEASONS_ORDER[(_page_i + 1) % SEASONS_ORDER.size()]
	if not _job.is_empty():
		# Po komadima nije stigla do kraja: ostatak sada (to je zastoj u frejmu okreta).
		var tj := Time.get_ticks_usec()
		while not _job.is_empty():
			_job_step()
		_build_ms.append((Time.get_ticks_usec() - tj) / 1000.0)
	if _page_next == null or _variant == "scale_build_on_turn":
		var tb := Time.get_ticks_usec()
		_page_next = _make_page(nxt, false)
		_book.add_child(_page_next)
		_build_ms.append((Time.get_ticks_usec() - tb) / 1000.0)
	_book.move_child(_page_next, 0)
	_page_next.visible = true
	_page_next.modulate.a = 1.0
	_page_next.position = Vector2.ZERO
	_page_cur.pivot_offset = Vector2.ZERO
	if _snap_rect != null and not _rm:
		# Stara stranica jednom u SubViewport (render u teksturu), okreće se samo tekstura.
		var tb2 := Time.get_ticks_usec()
		_page_cur.reparent(_snap_vp, false)
		_page_cur.position = Vector2.ZERO
		_snap_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_snap_rect.visible = true
		_snap_rect.scale = Vector2.ONE
		_build_ms.append((Time.get_ticks_usec() - tb2) / 1000.0)
	_book.move_child(_shade, _page_next.get_index() + 1)
	_book.move_child(_fold, _book.get_child_count() - 1)


func _finish_turn() -> void:
	_turning = false
	var old := _page_cur
	_page_cur = _page_next
	_page_cur.position = Vector2.ZERO
	_shade.visible = false
	_fold.visible = false
	if _snap_rect != null:
		_snap_rect.visible = false
	old.visible = false
	if _variant == "scale_build_on_turn" or _variant == "scale_chunked":
		old.queue_free()
		_page_next = null
	else:
		# Stara stranica postaje sljedeća (gradnja unaprijed = ovdje već gotova).
		if old.get_parent() != _book:
			old.reparent(_book, false)
		old.scale = Vector2.ONE
		old.modulate.a = 1.0
		old.position = Vector2.ZERO
		_page_next = old
	_page_i += 1
	if _variant == "scale_chunked":
		_start_job(SEASONS_ORDER[(_page_i + 1) % SEASONS_ORDER.size()])


# Claim ───────────────────────────────────────────────────────────────────────

func _claim_loop(t: float, collect_n: bool) -> void:
	var n := int(t / CLAIM_LOOP)
	if n == _claim_n:
		return
	_claim_n = n
	if collect_n and KIT.p2():
		# Faza 2: razmak 0,09 s (modal igre), min(6, 24 / 6) = 4 coina po cvijetu → ≤ 24 u zraku.
		for i in 6:
			_claim_card(i, mini(6, 24 / 6), 0.09 * i)
	elif collect_n:
		# Collect N: 6 cvjetova po 140 ms, po cvijetu max(3, 12 / 6) = 3 coina → ≤ 12 u zraku.
		for i in 6:
			_claim_card(i, 3, 0.14 * i)
	else:
		_claim_card(1, 6, 0.0)


func _card(i: int) -> Control:
	return _page_cur.get_node_or_null("Card_%d" % i) as Control


func _claim_card(i: int, coins: int, delay: float) -> void:
	var card := _card(i)
	if card == null:
		return
	var center := _page_cur.global_position + card.position + card.size * 0.5
	_coins += 60
	if KIT.p2():
		_claim_card_p2(card, center, coins, delay)
		return
	if _rm:
		# Jedan coin kod brojača (300 ms), broj odmah nov.
		var s := Sprite2D.new()
		s.texture = _coin_texture()
		s.position = _counter.position + Vector2(40, 44)
		s.scale = Vector2.ONE * 0.5
		_root.add_child(s)
		var tw0 := s.create_tween()
		tw0.tween_property(s, "modulate:a", 0.0, 0.3)
		tw0.tween_callback(s.queue_free)
		_counter_label.text = str(_coins)
		return
	var tw := card.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(card, "scale", Vector2.ONE * 1.06, 0.17).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var plate := card.get_node_or_null("Plate") as CanvasItem
	if plate != null:
		var tp := plate.create_tween()
		tp.tween_interval(delay + 0.08)
		tp.tween_property(plate, "self_modulate", Color(1.6, 1.5, 1.2), 0.13)
		tp.tween_property(plate, "self_modulate", Color.WHITE, 0.13)
	var ring := _take_ring()
	ring.position = center
	ring.call("play", delay + 0.08)
	var lbl := KIT.label("+60", 44, 900, Color("b8860b"))
	lbl.position = center + Vector2(-50, -CARD.y * 0.5 - 20)
	_root.add_child(lbl)
	var tl := lbl.create_tween()
	tl.tween_interval(delay + 0.1)
	tl.tween_property(lbl, "position:y", lbl.position.y - 80.0, 0.8)
	tl.parallel().tween_property(lbl, "modulate:a", 0.0, 0.8)
	tl.tween_callback(lbl.queue_free)
	var pill := card.get_node_or_null("Pill") as CanvasItem
	if pill != null:
		var tpi := pill.create_tween()
		tpi.tween_interval(delay + 0.22)
		tpi.tween_property(pill, "modulate:a", 0.0, 0.16)
		tpi.tween_interval(0.6)
		tpi.tween_property(pill, "modulate:a", 1.0, 0.1)
	if _variant == "pool":
		var tc := _root.create_tween()
		tc.tween_interval(delay + 0.1)
		tc.tween_callback(func() -> void:
			if _burst != null and is_instance_valid(_burst):
				_burst.play(center, _coin_texture(), coins, _counter, 64.0, null, false))
	else:
		for ci in coins:
			_naive_coin(center, ci, coins, delay + 0.1 + 0.05 * ci)
	var tcount := _root.create_tween()
	tcount.tween_interval(delay + 0.9)
	tcount.tween_callback(func() -> void:
		if is_instance_valid(_counter_label):
			_counter_label.text = str(_coins))


## Faza 2 (journal.md § 7): pilula → tačkice i sjaj nestanu odmah; prsten + 8 iskri; crtež 1,18;
## coini ScatterBurstom igre; broj se odbroji kad stigne zadnji. RM: 1 coin, bez prstena i popa.
func _claim_card_p2(card: Control, center: Vector2, coins: int, delay: float) -> void:
	var pill := card.get_node_or_null("Pill") as CanvasItem
	var glow := card.get_node_or_null("ClaimGlow") as CanvasItem
	var hidden: Array[CanvasItem] = []
	for ci in [pill, glow]:
		if ci != null and ci.visible:
			hidden.append(ci)
	var th := _root.create_tween()
	th.tween_interval(maxf(0.001, delay))
	th.tween_callback(func() -> void:
		for ci in hidden:
			ci.visible = false)
	# Petlja benča: stanje se vrati prije sljedeće nagrade.
	th.tween_interval(1.1)
	th.tween_callback(func() -> void:
		for ci in hidden:
			if is_instance_valid(ci):
				ci.visible = true)
	var n := 1 if _rm else coins
	if not _rm:
		var ring := _take_ring()
		ring.position = center
		ring.call("play", delay)
		var fl := card.get_node_or_null("Flower") as CanvasItem
		if fl != null:
			var base: Vector2 = fl.get_meta("base_scale", fl.get("scale"))
			fl.set_meta("base_scale", base)
			var tf := fl.create_tween()
			tf.tween_interval(maxf(0.001, delay))
			tf.tween_property(fl, "scale", base * 1.18, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tf.tween_property(fl, "scale", base, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _variant == "pool":
		var tc := _root.create_tween()
		tc.tween_interval(maxf(0.001, delay))
		tc.tween_callback(func() -> void:
			if _burst != null and is_instance_valid(_burst):
				_burst.play(center, _coin_texture(), n, _counter, 64.0, null, false))
	else:
		for ci in n:
			_naive_coin(center, ci, n, delay + 0.045 * ci)
	var tcount := _root.create_tween()
	tcount.tween_interval(delay + (0.35 if _rm else 0.75))
	tcount.tween_callback(func() -> void:
		if is_instance_valid(_counter_label):
			_counter_label.text = str(_coins))


func _coin_texture() -> Texture2D:
	if _coin_tex == null:
		_coin_tex = PickupArt.tex("coin")
		if _coin_tex == null:
			_coin_tex = ImageTexture.create_from_image(KIT.sparkle_image(48))
	return _coin_tex


## naive: svaki coin je nov Sprite2D sa svojim tweenovima (lepeza 180 ms, luk 560 ms), pa queue_free.
func _naive_coin(from: Vector2, i: int, n: int, delay: float) -> void:
	var s := Sprite2D.new()
	s.texture = _coin_texture()
	s.position = from
	s.scale = Vector2.ONE * 64.0 / maxf(1.0, float(_coin_texture().get_width()))
	s.visible = false
	_root.add_child(s)
	var fan := from + Vector2.from_angle(deg_to_rad(lerpf(-160.0, -20.0, float(i) / maxf(1.0, n - 1.0)))) * 90.0
	var dst := _counter.position + _counter.size * 0.5
	var tw := s.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void: s.visible = true)
	tw.tween_property(s, "position", fan, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(u: float) -> void:
		s.position = fan.lerp(dst, u) + Vector2(0, -140.0 * sin(PI * u)), 0.0, 1.0, 0.56).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		ScatterBurst.bump_chip(_counter)
		s.queue_free())


# Detalj ──────────────────────────────────────────────────────────────────────

func _make_detail(process_rot: bool, baked: bool = false) -> Control:
	var t0 := Time.get_ticks_usec()
	var d := Control.new()
	d.name = "FlowerDetail"
	d.position = PAGE.position
	d.size = PAGE.size
	d.clip_contents = true
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_scrim = ColorRect.new()
	_detail_scrim.color = Color(0.165, 0.133, 0.2, 0.48)
	_detail_scrim.size = PAGE.size
	_detail_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_child(_detail_scrim)
	_detail_card = Control.new()
	_detail_card.size = PAGE.size - Vector2(0, 40)
	_detail_card.position = Vector2(0, 40)
	_detail_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_child(_detail_card)
	_detail_card.add_child(KIT.panel(KIT.box(Color("fff8f0"), 48, 6, Color("2d3436"), 10), Rect2(Vector2(24, 0), _detail_card.size - Vector2(48, 0))))
	# Hero 238 dp: scena sezone + 16 čestica + sjaj + okvir rijetkosti + veliki cvijet 178 dp.
	var hero := Control.new()
	hero.clip_contents = true
	hero.position = Vector2(48, 24)
	hero.size = Vector2(PAGE.size.x - 96, 635)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_card.add_child(hero)
	var season: String = SEASONS_ORDER[0]
	var layers: Dictionary = KIT.card_layers(season, _k, "full")
	if baked:
		layers = {"back": _hero_tex(season)}
	for g in ["back", "mid", "rim"]:
		if not layers.has(g) or layers[g] == null:
			continue
		var tr := TextureRect.new()
		tr.texture = layers[g]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.size = hero.size
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hero.add_child(tr)
	var fx := _fx(season, 16)
	var parts: Array = fx["parts"]
	if not parts.is_empty():
		var at: Dictionary = fx["at"]
		var pm: Dictionary = fx["pm"]
		var mi := MeshInstance2D.new()
		mi.mesh = pm["mesh"]
		mi.texture = at["tex"]
		var cover := hero.size.y / (KIT.ART_H * _k)
		mi.scale = Vector2.ONE * cover
		mi.position = Vector2((hero.size.x - KIT.ART_W * _k * cover) * 0.5, 0)
		var mat := ShaderMaterial.new()
		mat.shader = KIT.particle_shader()
		mat.set_shader_parameter("params", pm["params"])
		mat.set_shader_parameter("k", _k)
		mat.set_shader_parameter("still", 1.0 if _rm else 0.0)
		mi.material = mat
		hero.add_child(mi)
	var portrait := KIT.panel(KIT.box(Color(1, 1, 1, 0.35), 260, 12, Color("ffd66b")), Rect2(hero.size.x * 0.5 - 260, 60, 520, 520))
	hero.add_child(portrait)
	var roster := KIT.roster(season)
	var fid: String = roster[0] if not roster.is_empty() else "clover"
	var frect := Rect2(48 + hero.size.x * 0.5 - 237, 24 + 90, 475, 475)
	_detail_flower = _flower(fid, 3, frect, process_rot and not KIT.p2(), 0.0 if KIT.p2() else 0.018)
	_detail_flower.set_meta("rest", _detail_flower.get("position"))
	_detail_flower.set_meta("rect", frect)
	_detail_card.add_child(_detail_flower)
	# 7 stavki (ime, pilule, tierovi, bilješka, brojke, gdje, dno).
	_detail_items.clear()
	var y := 700.0
	var texts := ["Daisy", "Common · Country Bloom", "T1   T2   T3", "A sunny little bloom that loves morning dew.", "Grown 12 · ★3 crystals 4", "Found in Country Bloom runs and levels", "Collect 60 coins"]
	for i in texts.size():
		var it: Control
		if i == 6:
			it = KIT.panel(KIT.box(Color("e8c44a"), 40, 6, Color("2d3436"), 8), Rect2(48, PAGE.size.y - 220, PAGE.size.x - 96, 133))
			it.add_child(KIT.label("  " + texts[i], 44, 900))
		else:
			it = KIT.label(texts[i], 56 if i == 0 else 38, 900 if i == 0 else 700)
			it.position = Vector2(64, y)
			y += 110.0 if i == 0 else 100.0
		_detail_card.add_child(it)
		_detail_items.append(it)
		it.set_meta("rest_y", it.position.y)
	d.set_meta("build_ms", (Time.get_ticks_usec() - t0) / 1000.0)
	return d


func _detail_loop(t: float) -> void:
	var n := int(t / DETAIL_LOOP)
	if n == _detail_n:
		return
	_detail_n = n
	if _variant == "build_on_open" or _detail == null:
		if _detail != null and is_instance_valid(_detail):
			_detail.queue_free()
		var tb := Time.get_ticks_usec()
		_detail = _make_detail(false)
		_root.add_child(_detail)
		_build_ms.append((Time.get_ticks_usec() - tb) / 1000.0)
	_open_detail()


func _open_detail() -> void:
	_detail.visible = true
	if KIT.p2():
		_open_sheet_p2()
		return
	var card := _card(0)
	var from := (_page_cur.position + card.position + Vector2(40, 40)) if card != null else Vector2(100, 600)
	var rest: Vector2 = _detail_flower.get_meta("rest")
	var frect: Rect2 = _detail_flower.get_meta("rect")
	# FLIP: cvijet kreće s mjesta u kartici mreže (isti pomak za Control i Sprite2D).
	var start := rest + (from - Vector2(0, 40) - frect.position)
	var hide_page := _variant == "baked_hide"
	if _rm:
		_detail.modulate.a = 0.0
		var tf := _detail.create_tween()
		tf.tween_property(_detail, "modulate:a", 1.0, 0.15)
		if hide_page:
			tf.tween_callback(func() -> void: _page_cur.visible = false)
		tf.tween_interval(DETAIL_LOOP - 0.15 - 0.12 - 0.1)
		if hide_page:
			tf.tween_callback(func() -> void: _page_cur.visible = true)
		tf.tween_property(_detail, "modulate:a", 0.0, 0.12)
		tf.tween_callback(func() -> void: _detail.visible = false)
		return
	_detail.modulate.a = 1.0
	_detail_scrim.modulate.a = 0.0
	var ts := _detail_scrim.create_tween()
	ts.tween_property(_detail_scrim, "modulate:a", 1.0, 0.22)
	_detail_card.position.y = 40.0 + 46.0
	_detail_card.modulate.a = 0.0
	var tc := _detail_card.create_tween().set_parallel(true)
	tc.tween_property(_detail_card, "position:y", 40.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tc.tween_property(_detail_card, "modulate:a", 1.0, 0.32)
	var base_scale: Vector2 = _detail_flower.get_meta("base_scale", _detail_flower.get("scale"))
	_detail_flower.set_meta("base_scale", base_scale)
	_detail_flower.set("position", start)
	_detail_flower.set("scale", base_scale * 0.48)
	var tfl := _detail_flower.create_tween().set_parallel(true)
	tfl.tween_property(_detail_flower, "position", rest, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tfl.tween_property(_detail_flower, "scale", base_scale, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in _detail_items.size():
		var it := _detail_items[i]
		var ry: float = it.get_meta("rest_y")
		it.position.y = ry + 10.0
		it.modulate.a = 0.0
		var ti := it.create_tween().set_parallel(true)
		ti.tween_property(it, "position:y", ry, 0.24).set_delay(0.08 + 0.04 * i)
		ti.tween_property(it, "modulate:a", 1.0, 0.24).set_delay(0.08 + 0.04 * i)
	# Zatvaranje: cvijet nazad u karticu 260 ms, detalj pada 60 px i nestaje 220 ms.
	var tclose := _detail.create_tween()
	if hide_page:
		# Stranica ispod se ne crta dok je detalj otvoren do kraja (poslije ulaza 340 ms, do izlaza).
		tclose.tween_interval(0.34)
		tclose.tween_callback(func() -> void: _page_cur.visible = false)
		tclose.tween_interval(DETAIL_LOOP - 0.3 - 0.34)
	else:
		tclose.tween_interval(DETAIL_LOOP - 0.3)
	tclose.tween_callback(func() -> void:
		_page_cur.visible = true
		var tb := _detail_flower.create_tween().set_parallel(true)
		tb.tween_property(_detail_flower, "position", start, 0.26)
		tb.tween_property(_detail_flower, "scale", base_scale * 0.48, 0.26)
		var td := _detail_card.create_tween().set_parallel(true)
		td.tween_property(_detail_card, "position:y", 100.0, 0.22).set_ease(Tween.EASE_IN)
		td.tween_property(_detail_card, "modulate:a", 0.0, 0.22)
		_detail_scrim.create_tween().tween_property(_detail_scrim, "modulate:a", 0.0, 0.22))


## Faza 2: sheet igre (flower_detail_sheet.gd: SheetSlide T_OPEN 0,32 CUBIC OUT, zastor 0,2 linear,
## T_CLOSE 0,28 CUBIC IN). Sheet stoji 2 frejma ispod ekrana (prvo crtanje), pa klizi gore.
func _open_sheet_p2() -> void:
	var hide_page := _variant == "baked_hide"
	_detail.modulate.a = 1.0
	_detail_flower.set("position", _detail_flower.get_meta("rest"))
	for it in _detail_items:
		it.position.y = float(it.get_meta("rest_y"))
		it.modulate.a = 1.0
	_detail_card.modulate.a = 1.0
	var tclose := _detail.create_tween()
	if _rm:
		_detail_scrim.modulate.a = 1.0
		_detail_card.position.y = 40.0
		if hide_page:
			_page_cur.visible = false
		tclose.tween_interval(DETAIL_LOOP - 0.1)
		tclose.tween_callback(func() -> void:
			_page_cur.visible = true
			_detail.visible = false)
		return
	_detail_scrim.modulate.a = 0.0
	_detail_card.position.y = PAGE.size.y
	_sheet_wait = SHEET_FRAMES_BELOW
	if hide_page:
		tclose.tween_interval(SHEET_OPEN + 0.05)
		tclose.tween_callback(func() -> void: _page_cur.visible = false)
		tclose.tween_interval(DETAIL_LOOP - SHEET_CLOSE - 0.1 - SHEET_OPEN - 0.05)
	else:
		tclose.tween_interval(DETAIL_LOOP - SHEET_CLOSE - 0.1)
	tclose.tween_callback(func() -> void:
		_page_cur.visible = true
		var td := _detail_card.create_tween()
		td.tween_property(_detail_card, "position:y", PAGE.size.y, SHEET_CLOSE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_detail_scrim.create_tween().tween_property(_detail_scrim, "modulate:a", 0.0, SHEET_CLOSE))
	tclose.tween_interval(SHEET_CLOSE)
	tclose.tween_callback(func() -> void: _detail.visible = false)


func _slide_sheet_in() -> void:
	if _detail_card == null or not is_instance_valid(_detail_card):
		return
	var tc := _detail_card.create_tween()
	tc.tween_property(_detail_card, "position:y", 40.0, SHEET_OPEN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_detail_scrim.create_tween().tween_property(_detail_scrim, "modulate:a", 1.0, SHEET_SCRIM)


class _RingFx:
	extends Node2D
	var _t := -1.0
	var _delay := 0.0

	func play(delay: float) -> void:
		_t = 0.0
		_delay = delay
		visible = true
		set_process(true)
		queue_redraw()

	func _process(delta: float) -> void:
		if _t < 0.0:
			return
		_t += delta
		if _t > _delay + 0.5:
			_t = -1.0
			visible = false
			set_process(false)
			if has_meta("naive"):
				queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var u := clampf((_t - _delay) / 0.42, 0.0, 1.0)
		if _t < _delay:
			return
		var r := lerpf(0.5, 1.6, u) * 90.0
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(1.0, 0.84, 0.3, 1.0 - u), 10.0, true)
		var su := clampf((_t - _delay) / 0.46, 0.0, 1.0)
		for i in 8:
			var dir := Vector2.from_angle(TAU * i / 8.0)
			draw_circle(dir * lerpf(14.0, 60.0, su) * 2.0, 8.0 * (1.0 - su), Color(1, 0.95, 0.6, 1.0 - su))


class _Ticker:
	extends Node
	var owner_ref: Object

	func _process(delta: float) -> void:
		if owner_ref != null:
			owner_ref.call("tick", delta)
