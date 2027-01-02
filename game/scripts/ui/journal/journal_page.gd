class_name JournalPage
extends Control

## Stranica sezone u Albumu (spec Journala § 3.3): scena (pečena scena sezone iz U5 + ambijent 12),
## traka sezone, kartice iznad mreže (uslov / tema / festival), mreža 3 × 2, livada, pečat „Complete".
##
## Traka sezone je PRAVI čvor iznad ScrollContainera (b24 pregled #2, #7): y = max(0, scena − skrol),
## MOUSE_FILTER_STOP, pa tap kroz zalijepljenu traku ne pogodi karticu ispod, a traka ima papir okvira.
## Kartice nemaju svoj z_index (N-17): traka je zadnje dijete stranice i uvijek je iznad bedževa.
##
## Gradnja u komadima (FPS pravilo 12): `begin(page)` pa `step() -> bool` dok ne vrati true — scena,
## traka, blokovi, kartice 0–2, kartice 3–5, livada. Svaki komad ≤ ~2,5 ms na laptopu. Teksture scene se
## učitavaju u pozadini (ResourceLoader), komad scene čeka dok nisu spremne.

signal details_requested(type_id: String, card: JournalFlowerCard)
signal mystery_requested(type_id: String, card: JournalFlowerCard)
signal claim_requested(type_id: String, card: JournalFlowerCard)
signal collect_all_requested(season_id: String)
## kind: "unlock" / "see_home" / "wreath" (Home) · "shop" (Shop → Seasons).
signal navigate_requested(kind: String, season_id: String)

const SCENE_DIR := "res://assets/ui/redesign/common/season_scene/%s/"
const BAKE_JSON := "res://assets/ui/redesign/common/_bake.json"
const ORNAMENT := "res://assets/ui/redesign/journal/headers/%s/ornament.png"
const FRAME := Vector2(1016.0, 680.0)
const SCENE_PAD := Vector2(37.0, 29.0)          # 14 × 11 CSS
const SCENE_TEXT_RIGHT := 277.0                 # 104
const FLOWER_RIGHT := 43.0                      # 16
const FLOWER_BOTTOM := 5.0
const AMBIENT_CAP := 12
const STAMP_FONT := 40
const CHIP_H := 85.0                            # 32
const METER := Vector2(155.0, 24.0)             # 58 × 9
const STUCK_SHADOW := 11.0
const BLOCK_GAP := 32.0                         # 12
const GRID_TOP := 32.0
const GRID_BOTTOM := 16.0
const PAGE_END := 69.0                          # 26
const FIELD_SPOT_MIN := 43.0                    # 16 + (s / 168) × 22 CSS
const FIELD_SPOT_K := 59.0
const S_COMPLETE := "Complete"
const S_READY := "Ready"
## Komadi gradnje (pravilo 12, ≤ 2,5 ms): zahtjevi za slike scene, zahtjevi za cvijeće, scena (kad slike
## stignu), traka, blokovi, kartice 1–3, kartice 4–6, livada, raspored (U4 FPS: zahtjevi u begin() su bili
## 5–13 ms u jednom frejmu, livada + raspored 5–10 ms).
const STEPS := 9
## Komad koji čeka slike scene (finish() ih tu uzme blokirajući).
const STEP_SCENE := 2
const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")
## Zahtjev za sliku siguran i u headlessu (#532): tamo je slika odmah tu, bez niti.
const TEX_REQUEST := preload("res://scripts/visual/tex_request.gd")

static var _bake: Dictionary = {}
## N-53: zahtjevi za slike scene koje je begin() (ili brisanje stranice) napustio dok su bili u threadu.
## Svaki load_threaded_request mora dobiti svoj load_threaded_get, inače ResourceLoader drži sliku do
## izlaza iz igre (pravilo Journala: teksture najviše 2 sezone). Preuzmu se čim stignu (process_frame,
## nikad se ne čeka), a pri izlasku sve što je ostalo.
static var _orphans: PackedStringArray = []
static var _veil_light: GradientTexture2D = null
static var _veil_dark: GradientTexture2D = null

var page: Dictionary = {}
var frame_style: JournalFrameStyle = JournalFrameStyle.from_key(JournalFrameStyle.KEY_BASE)

var _scroll: ScrollContainer
var _content: Control
var _scene: _Scene
var _scene_over: _SceneOver
var _ambient: SeasonAmbient
var _bar: _Bar
var _blocks: Array[Control] = []
var _cards: Array[JournalFlowerCard] = []
var _meadow: _Meadow
var _step: int = STEPS
var _short: bool = false
var _active: bool = false
var _loading: PackedStringArray = []
var _tex: Dictionary = {}
var _scroll_tween: Tween = null


func _init() -> void:
	clip_contents = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll = ScrollContainer.new()
	_scroll.name = "PageScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_scroll)
	_content = Control.new()
	_content.name = "PageContent"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_content)
	_scene = _Scene.new()
	_scene.page = self
	_content.add_child(_scene)
	_ambient = SeasonAmbient.new()
	_ambient.name = "PageAmbient"
	_ambient.follow_reduce_motion = true
	_ambient.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(_ambient)
	_scene_over = _SceneOver.new()
	_scene_over.page = self
	_scene.add_child(_scene_over)
	_meadow = _Meadow.new()
	_meadow.page = self
	_meadow.visible = false
	_content.add_child(_meadow)
	_bar = _Bar.new()
	_bar.page = self
	add_child(_bar)
	for i in 6:
		var card := JournalFlowerCard.new()
		card.name = "Card%d" % i
		card.visible = false
		_content.add_child(card)
		card.details_requested.connect(func(id: String) -> void: details_requested.emit(id, card))
		card.mystery_requested.connect(func(id: String) -> void: mystery_requested.emit(id, card))
		card.claim_requested.connect(func(id: String, c: JournalFlowerCard) -> void: claim_requested.emit(id, c))
		_cards.append(card)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and not _loading.is_empty():
		_orphan(_loading)
		_loading = PackedStringArray()


func _ready() -> void:
	TouchScroller.attach(_scroll)
	_scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	resized.connect(_layout)


# --- API (album, školjka, testovi) ---

## Nova sezona na ovoj stranici: podaci odmah, gradnja kroz step(). Teksture prethodne sezone se puste.
func begin(p_page: Dictionary) -> void:
	page = p_page
	_step = 0
	_tex.clear()
	if not _loading.is_empty():
		_orphan(_loading)
	_loading = PackedStringArray()
	_scroll.scroll_vertical = 0
	for c in _cards:
		c.visible = false
	_meadow.visible = false
	for b in _blocks:
		b.queue_free()
	_blocks.clear()
	_scene.visible = false
	_bar.visible = false


## Jedan komad gradnje. true = stranica je gotova.
func step() -> bool:
	if _step >= STEPS:
		return true
	match _step:
		0:
			_request_scene()
		1:
			# Cvijeće kartica u pozadini: koraci 5–6 (_fill_cards) ga onda samo pokupe (brzo listanje).
			UiJournal.prefetch_flowers(page)
		STEP_SCENE:
			if not _poll_textures(false):
				return false
			_build_scene()
		3:
			_bar.apply()
			_bar.visible = true
		4:
			_build_blocks()
		5:
			_fill_cards(0, 3)
		6:
			_fill_cards(3, 6)
		7:
			_build_meadow()
		8:
			_layout()
	_step += 1
	return _step >= STEPS


## Gradnja do kraja u ovom frejmu (test, ili okret koji je došao prije kraja komada).
func finish() -> void:
	while _step < STEPS:
		if _step == STEP_SCENE:
			_poll_textures(true)
		step()


func _request_scene() -> void:
	for path in _scene_paths():
		if UiJournal.res_exists(path):
			if TEX_REQUEST.request(path, "Texture2D") == OK:
				_loading.append(path)
			else:
				_tex[path] = load(path)


func is_built() -> bool:
	return _step >= STEPS


func season_id() -> String:
	return str(page.get("sid", ""))


func scroll() -> ScrollContainer:
	return _scroll


func bar() -> Control:
	return _bar


func scene() -> Control:
	return _scene


func ambient() -> SeasonAmbient:
	return _ambient


func cards() -> Array[JournalFlowerCard]:
	return _cards


func card_for(type_id: String) -> JournalFlowerCard:
	for c in _cards:
		if c.visible and c.get_type_id() == type_id:
			return c
	return null


func block(kind: String) -> Control:
	for b in _blocks:
		if str(b.get_meta("kind", "")) == kind:
			return b
	return null


func meadow() -> Control:
	return _meadow if _meadow.visible else null


func is_complete_stamp_shown() -> bool:
	return _scene_over.stamp


func scene_height() -> float:
	return UiJournal.SCENE_H_SHORT if _short else UiJournal.SCENE_H


## Traka je zalijepljena (skrol prošao scenu).
func is_bar_stuck() -> bool:
	return _scroll.scroll_vertical >= scene_height() - 2.0


## Ambijent i sjaj nagrada rade samo na stranici koja se vidi (najviše 2 petlje po ekranu).
func set_active(on: bool) -> void:
	_active = on
	_ambient.visible = on and is_built()
	for c in _cards:
		var fx := c.get_claim_fx()
		if fx != null:
			fx.visible = on and c.is_t3_claim_waiting()


func scroll_to_top(animated: bool = true) -> void:
	scroll_to(0.0, animated)


func scroll_to(y: float, animated: bool = true) -> void:
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	var target := clampf(y, 0.0, maxf(0.0, _content.custom_minimum_size.y - _scroll.size.y))
	if not animated or not is_inside_tree():
		_scroll.scroll_vertical = int(target)
		return
	_scroll_tween = create_tween()
	_scroll_tween.tween_method(func(v: float) -> void: _scroll.scroll_vertical = int(v),
		float(_scroll.scroll_vertical), target, UiMotion.dur(UiJournal.RAIL_CENTER_SEC)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Kartica pod trakom ide u vidljivi dio (detalj → nazad, Blooms → Album).
func scroll_to_card(type_id: String, animated: bool = true) -> void:
	var c := card_for(type_id)
	if c == null:
		return
	# Traka zalijepljena na vrhu pokriva BAR_H: kartica ide odmah ispod nje.
	scroll_to(maxf(0.0, c.position.y - UiJournal.BAR_H - 24.0), animated)


## Podaci su se promijenili (claim, NEW očišćen, okvir): kartice i traka bez nove gradnje.
func refresh(p_page: Dictionary) -> void:
	var same_layout := str(p_page.get("status", "")) == str(page.get("status", "")) \
		and (int(p_page.get("rewards", 0)) > 0) == (int(page.get("rewards", 0)) > 0)
	page = p_page
	if not is_built():
		return
	if not same_layout:
		for b in _blocks:
			b.queue_free()
		_blocks.clear()
		_build_blocks()
	_fill_cards(0, 6)
	_bar.apply()
	_scene_over.apply()
	_meadow.apply()
	_layout()


func set_frame_style(s: JournalFrameStyle) -> void:
	frame_style = s
	_bar.queue_redraw()
	_scene.queue_redraw()


# --- gradnja ---

func _scene_paths() -> PackedStringArray:
	var out := PackedStringArray()
	var sid := season_id()
	if str(page.get("kind", "")) == UiJournal.KIND_EVENT:
		var header := UiJournal.event_asset("journal_header")
		if not header.is_empty():
			out.append(header)
		return out
	var dir := SCENE_DIR % sid
	out.append(dir + "back.png")
	for key in _bake_items(sid):
		out.append("res://assets/ui/redesign/common/" + str(key))
	out.append(dir + "front.png")
	return out


## Dijelovi scene ove sezone iz _bake.json (U5), redom kako su pečeni.
static func _bake_items(sid: String) -> PackedStringArray:
	if _bake.is_empty() and FileAccess.file_exists(BAKE_JSON):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BAKE_JSON))
		if parsed is Dictionary:
			_bake = (parsed as Dictionary).get("items", {})
	var out := PackedStringArray()
	var prefix := "season_scene/%s/parts/" % sid
	for key in _bake:
		if str(key).begins_with(prefix):
			out.append(str(key))
	return out


static func bake_offset(path: String) -> Vector2:
	var key := path.trim_prefix("res://assets/ui/redesign/common/")
	var row: Dictionary = _bake.get(key, {})
	var off: Array = row.get("offset", [0, 0])
	return Vector2(float(off[0]), float(off[1]))


func _poll_textures(block: bool) -> bool:
	var still := PackedStringArray()
	for path in _loading:
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED or block:
			_tex[path] = ResourceLoader.load_threaded_get(path)
		elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			still.append(path)
		else:
			_tex[path] = load(path)
	_loading = still
	return _loading.is_empty()


func texture(path: String) -> Texture2D:
	return _tex.get(path, null) as Texture2D


## Napušteni zahtjevi (N-53) koji još nisu preuzeti; testovi.
static func orphan_count() -> int:
	return _orphans.size()


static func _orphan(paths: PackedStringArray) -> void:
	_orphans.append_array(paths)
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if not tree.process_frame.is_connected(_sweep_orphans):
		tree.process_frame.connect(_sweep_orphans)
	if tree.root != null and not tree.root.tree_exiting.is_connected(_drain_orphans):
		tree.root.tree_exiting.connect(_drain_orphans)


## Jednom po frejmu dok ih ima: gotovo (ili neuspjelo) se preuzme i pusti; u threadu čeka sljedeći frejm.
static func _sweep_orphans() -> void:
	var still := PackedStringArray()
	for path in _orphans:
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			still.append(path)
		elif st != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	_orphans = still
	if still.is_empty():
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.process_frame.is_connected(_sweep_orphans):
			tree.process_frame.disconnect(_sweep_orphans)


## Izlaz: preuzmi i ono što je još u threadu (čeka se), kao BackgroundLoad._drain.
static func _drain_orphans() -> void:
	for path in _orphans:
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	_orphans = PackedStringArray()


func _build_scene() -> void:
	_short = get_viewport_rect().size.y / maxf(1.0, get_viewport_rect().size.x) < 1.9
	_scene.apply()
	_scene_over.apply()
	_ambient.set_season(season_id() if UiSeasons.has_kit(season_id()) else "", AMBIENT_CAP)
	_ambient.visible = _active
	_scene.visible = true


func _build_blocks() -> void:
	var status := str(page.get("status", "play"))
	var kind := str(page.get("kind", ""))
	if kind == UiJournal.KIND_EVENT:
		_add_block(_FestivalBlock.new(), "festival")
	elif status == "theme":
		_add_block(_ThemeBlock.new(), "theme")
	elif status == "locked" or status == "ready":
		_add_block(_UnlockBlock.new(), "unlock")


func _add_block(b: _Block, kind: String) -> void:
	b.page = self
	b.set_meta("kind", kind)
	_content.add_child(b)
	b.build()
	_blocks.append(b)


func _fill_cards(from: int, to: int) -> void:
	var entries: Array = page.get("entries", [])
	var playable := bool(page.get("playable", true))
	for i in range(from, mini(to, _cards.size())):
		var c := _cards[i]
		if i >= entries.size():
			c.visible = false
			continue
		var e: Dictionary = (entries[i] as Dictionary).duplicate()
		e["_playable"] = playable
		c.apply(e)
		c.visible = true


func _build_meadow() -> void:
	var show := bool(page.get("playable", false)) and str(page.get("kind", "")) != UiJournal.KIND_EVENT
	_meadow.visible = show
	if show:
		_meadow.apply()


func _layout() -> void:
	if size.x < 10.0:
		return
	var w := size.x
	var sh := scene_height()
	_scene.position = Vector2.ZERO
	_scene.size = Vector2(w, sh)
	_ambient.position = Vector2.ZERO
	_ambient.size = _scene.size
	_scene_over.position = Vector2.ZERO
	_scene_over.size = _scene.size
	var y := sh + UiJournal.BAR_H
	for b in _blocks:
		y += BLOCK_GAP
		b.position = Vector2(UiJournal.PAGE_PAD, y)
		b.size = Vector2(w - UiJournal.PAGE_PAD * 2.0, b.call("height_for", w - UiJournal.PAGE_PAD * 2.0))
		y += b.size.y
	y += GRID_TOP
	var cw := (w - UiJournal.PAGE_PAD * 2.0 - UiJournal.GRID_GAP.x * 2.0) / 3.0
	var shown := 0
	for c in _cards:
		if not c.visible:
			continue
		var col := shown % 3
		var row := shown / 3
		c.position = Vector2(UiJournal.PAGE_PAD + col * (cw + UiJournal.GRID_GAP.x), y + row * (UiJournal.CARD_H + UiJournal.GRID_GAP.y))
		c.size = Vector2(cw, UiJournal.CARD_H)
		shown += 1
	var rows := ceili(shown / 3.0)
	y += rows * UiJournal.CARD_H + maxf(0.0, rows - 1) * UiJournal.GRID_GAP.y + GRID_BOTTOM
	if _meadow.visible:
		_meadow.position = Vector2(UiJournal.PAGE_PAD, y)
		_meadow.size = Vector2(w - UiJournal.PAGE_PAD * 2.0, _meadow.height_for(w - UiJournal.PAGE_PAD * 2.0))
		y += _meadow.size.y
	y += PAGE_END
	# Stranica je uvijek bar visine vidljivog dijela + scena: traka se može zalijepiti i na kratkoj stranici.
	_content.custom_minimum_size = Vector2(w, maxf(y, size.y + sh))
	_content.size = _content.custom_minimum_size
	_bar.size = Vector2(w, UiJournal.BAR_H + STUCK_SHADOW)
	_on_scrolled(_scroll.scroll_vertical)


func _on_scrolled(_v: float) -> void:
	var sh := scene_height()
	var y := maxf(0.0, sh - float(_scroll.scroll_vertical))
	if _bar.position.y != y:
		_bar.position = Vector2(0.0, y)
	_bar.set_stuck(is_bar_stuck())


# ══════════════════════════════════════════════════════════════════════════════════════════════
# Scena sezone: pozadina, dijelovi i rub iz U5 (isti kadar kao kartica sezone), veo, ambijent (dijete),
# tekst, cvijet i pečat (_SceneOver). Crta se jednom, bez clip_children (pravilo 4): svaki sloj se
# reže na pravougaonik scene preko izvorne regije.
# ══════════════════════════════════════════════════════════════════════════════════════════════
class _Scene extends Control:
	var page: JournalPage

	func _init() -> void:
		name = "Scene"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func apply() -> void:
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var sid := page.season_id()
		var look := UiJournal.season_look(sid)
		var dark := bool(look.get("dark", false))
		var paths := page._scene_paths()
		var event := str(page.page.get("kind", "")) == UiJournal.KIND_EVENT
		var focus := float(look.get("focus", 0.45))
		var frame := JournalPage.FRAME
		if event and not paths.is_empty():
			var t0 := page.texture(paths[0])
			if t0 != null:
				frame = t0.get_size()
		var s := maxf(size.x / frame.x, size.y / frame.y)
		var o := Vector2((size.x - frame.x * s) * 0.5, (size.y - frame.y * s) * focus)
		# Nebo samo dok se pozadina učitava ili je ne pokriva cijelu (back.png je neprozirna, U4 FPS).
		var back := page.texture(paths[0]) if not paths.is_empty() and not event else null
		if back == null or not Rect2(o, back.get_size() * s).grow(0.5).encloses(r):
			draw_rect(r, UiJournal.scene_sky(sid))
		for path in paths:
			var t := page.texture(path)
			if t == null:
				continue
			var off := Vector2.ZERO if path.ends_with("back.png") or event else JournalPage.bake_offset(path)
			var dest := Rect2(o + off * s, t.get_size() * s)
			var inter := dest.intersection(r)
			if inter.size.x < 1.0 or inter.size.y < 1.0:
				continue
			var src := Rect2((inter.position - dest.position) / s, inter.size / s)
			draw_texture_rect_region(t, inter, src)
		if not bool(page.page.get("playable", true)):
			# Zaključana sezona: blijeda scena (mockup: saturate 0,55). Jedan pravougaonik papira preko.
			draw_rect(r, Color(page.frame_style.paper, 0.32 if not dark else 0.0))
			if dark:
				draw_rect(r, Color(0.0, 0.0, 0.0, 0.2))
		draw_texture_rect(JournalPage.veil(dark), r, false)


class _SceneOver extends Control:
	var page: JournalPage
	var stamp: bool = false
	var _flower: Texture2D = null
	var _lines: PackedStringArray = []

	func _init() -> void:
		name = "SceneText"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func apply() -> void:
		var p := page.page
		var sig := UiJournal.signature_flower(p)
		var playable := bool(p.get("playable", true))
		_flower = FlowerAssets.get_texture(sig, 3) if not sig.is_empty() else null
		stamp = playable and str(p.get("kind", "")) != UiJournal.KIND_EVENT and int(p.get("total", 0)) > 0 \
			and int(p.get("crystals", 0)) >= int(p.get("total", 0))
		queue_redraw()

	func _draw() -> void:
		var p := page.page
		var look := UiJournal.season_look(page.season_id())
		var ink := Color("#FFF8F0") if bool(look.get("dark", false)) else Color("#1A1A14")
		var playable := bool(p.get("playable", true))
		var short := page._short
		var x := JournalPage.SCENE_PAD.x
		var w := size.x - x - JournalPage.SCENE_TEXT_RIGHT
		var cf := UiStage.font(900, UiJournal.CHAPTER_FONT, 1.0, 0.09)
		var chapter := UiJournal.chapter_text(p).to_upper()
		cf.draw_string(get_canvas_item(), Vector2(x, JournalPage.SCENE_PAD.y + UiStage.baseline(cf, UiJournal.CHAPTER_FONT, 0.0)), chapter,
			HORIZONTAL_ALIGNMENT_LEFT, w, UiJournal.CHAPTER_FONT, Color(ink, 0.85))
		var tpx := UiJournal.TAGLINE_FONT - (3 if short else 0)
		var tf := UiStage.font(800, tpx, 1.25)
		var ty := JournalPage.SCENE_PAD.y + UiJournal.CHAPTER_FONT + 8.0
		tf.draw_multiline_string(get_canvas_item(), Vector2(x, ty + UiStage.baseline(tf, tpx, 0.0)), UiJournal.tagline_text(p),
			HORIZONTAL_ALIGNMENT_LEFT, w, tpx, 3, ink)
		if _flower != null:
			var fs := UiJournal.SCENE_FLOWER * (0.82 if short else 1.0)
			var fr := Rect2(Vector2(size.x - JournalPage.FLOWER_RIGHT - fs.x, size.y - JournalPage.FLOWER_BOTTOM - fs.y), fs)
			var ts := _flower.get_size()
			var k := minf(fs.x / ts.x, fs.y / ts.y)
			var d := ts * k
			var at := Vector2(fr.get_center().x - d.x * 0.5, fr.end.y - d.y)
			var mod := Color.WHITE if playable else Color(0.10, 0.10, 0.08, 0.35)
			draw_texture_rect(_flower, Rect2(at, d), false, mod)
		if stamp:
			_draw_stamp()

	## Pečat „Complete" (spec § 3.3): na sceni između teksta i cvijeta, −8°, tih (J2 A).
	func _draw_stamp() -> void:
		var f := UiStage.font(900, JournalPage.STAMP_FONT, 1.0, 0.12)
		var t := JournalPage.S_COMPLETE.to_upper()
		var tw := UiStage.text_w(f, JournalPage.STAMP_FONT, t)
		var box := Vector2(tw + 64.0, JournalPage.STAMP_FONT + 27.0)
		var c := Vector2(size.x * 0.47 + box.x * 0.5, size.y - 27.0 - box.y * 0.5)
		draw_set_transform(c, deg_to_rad(-8.0), Vector2.ONE)
		var r := Rect2(-box * 0.5, box)
		draw_style_box(UiJournal.stamp_style(), r)
		UiStage.draw_text_centered(self, f, JournalPage.STAMP_FONT, t, r, UiJournal.OK_INK)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func veil(dark: bool) -> GradientTexture2D:
	if dark and _veil_dark != null:
		return _veil_dark
	if not dark and _veil_light != null:
		return _veil_light
	var g := Gradient.new()
	var base := Color(0.055, 0.039, 0.11) if dark else Color("#FFF8F0")
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.75, 1.0])
	g.colors = PackedColorArray([Color(base, 0.62 if dark else 0.82), Color(base, 0.38 if dark else 0.55), Color(base, 0.0), Color(base, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 4
	if dark:
		_veil_dark = t
	else:
		_veil_light = t
	return t


# ══════════════════════════════════════════════════════════════════════════════════════════════
# Traka sezone: ime, mjerač, akcija (Collect N / ✓ Complete / ✓ Ready). Iznad skrola, hvata dodir.
# Tap na traku (van dugmeta) = stranica na vrh (ui_tap). Prevlačenje po traci skrola stranicu.
# ══════════════════════════════════════════════════════════════════════════════════════════════
class _Bar extends Control:
	var page: JournalPage
	var stuck: bool = false
	var _collect: JournalButton
	var _chip: String = ""
	var _press: Vector2 = Vector2.INF
	var _press_scroll: int = 0

	func _init() -> void:
		name = "SeasonBar"
		mouse_filter = Control.MOUSE_FILTER_STOP
		_collect = JournalButton.make(JournalButton.KIND_GOLD, "", UiAssets.get_chrome_icon("icon_coin"), 117.0, 40)
		_collect.name = "CollectAll"
		_collect.tap_sfx = ""
		_collect.visible = false
		add_child(_collect)
		_collect.clicked.connect(func() -> void: page.collect_all_requested.emit(page.season_id()))

	func collect_button() -> JournalButton:
		return _collect

	func chip_text() -> String:
		return _chip

	func set_stuck(on: bool) -> void:
		if stuck != on:
			stuck = on
			queue_redraw()

	func apply() -> void:
		var p := page.page
		var rewards := int(p.get("rewards", 0))
		_collect.visible = rewards > 0
		if rewards > 0:
			_collect.text = "Collect %d" % int(p.get("coins", 0))
		_chip = ""
		if rewards <= 0:
			if str(p.get("kind", "")) != UiJournal.KIND_EVENT and bool(p.get("playable", false)) \
					and int(p.get("total", 0)) > 0 and int(p.get("crystals", 0)) >= int(p.get("total", 0)):
				_chip = JournalPage.S_COMPLETE
			elif str(p.get("status", "")) == "ready":
				_chip = JournalPage.S_READY
		_place()
		queue_redraw()

	func _place() -> void:
		_collect.position = Vector2(size.x - 27.0 - _collect.size.x, (UiJournal.BAR_H - _collect.size.y) * 0.5 + 2.0)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED and page != null:
			_place()

	func _draw() -> void:
		var h := UiJournal.BAR_H
		var paper := page.frame_style.paper
		if stuck:
			draw_rect(Rect2(0.0, h, size.x, JournalPage.STUCK_SHADOW), Color(0.102, 0.102, 0.078, 0.07))
		draw_rect(Rect2(0.0, 0.0, size.x, h), paper)
		draw_rect(Rect2(0.0, h - 5.0, size.x, 5.0), Color(0.102, 0.102, 0.078, 0.09))
		var p := page.page
		var x := 32.0
		var right := size.x - 27.0
		if _collect.visible:
			right = _collect.position.x - 27.0
		elif not _chip.is_empty():
			right -= _chip_w() + 16.0
			_draw_chip(Rect2(Vector2(size.x - 27.0 - _chip_w(), (h - JournalPage.CHIP_H) * 0.5), Vector2(_chip_w(), JournalPage.CHIP_H)))
		var nf := UiStage.font(900, UiJournal.BAR_NAME_FONT, 1.1)
		var name_y := 37.0
		nf.draw_string(get_canvas_item(), Vector2(x, name_y + UiStage.baseline(nf, UiJournal.BAR_NAME_FONT, 0.0)), str(p.get("name", "")),
			HORIZONTAL_ALIGNMENT_LEFT, right - x, UiJournal.BAR_NAME_FONT, UiJournal.INK, TextServer.JUSTIFICATION_NONE)
		_draw_sub(Vector2(x, name_y + UiJournal.BAR_NAME_FONT * 1.1 + 11.0), right - x)

	func _draw_sub(at: Vector2, max_w: float) -> void:
		var p := page.page
		var f := UiStage.font(800, UiJournal.BAR_SUB_FONT)
		var ink := UiJournal.SUB_INK
		var cy := at.y + UiJournal.BAR_SUB_FONT * 0.5
		var x := at.x
		var kind := str(p.get("kind", ""))
		var status := str(p.get("status", ""))
		if kind == UiJournal.KIND_EVENT:
			var grown := UiJournal.event_grown()
			x = _meter(Vector2(x, cy), float(grown) / 6.0, UiJournal.PINK_DEEP) + 19.0
			_text(f, x, cy, UiJournal.event_text("progress", "{n} / 6 grown").replace("{n}", str(grown)), ink, max_w)
		elif bool(p.get("playable", false)):
			var total := maxi(1, int(p.get("total", 0)))
			x = _meter(Vector2(x, cy), float(p.get("kept", 0)) / total, UiJournal.MINT_DEEP) + 19.0
			x = _text(f, x, cy, "%d / %d kept" % [int(p.get("kept", 0)), int(p.get("total", 0))], ink, max_w) + 27.0
			var icon := UiAssets.get_chrome_icon("icon_flower")
			if icon != null:
				draw_texture_rect(icon, Rect2(Vector2(x, cy - 23.0), Vector2(45.0, 45.0)), false)
				x += 53.0
			_text(f, x, cy, str(int(p.get("crystals", 0))), ink, max_w)
		elif status == "theme":
			_text(f, x, cy, "Theme pack · %d blooms" % int(p.get("total", 0)), ink, max_w)
		else:
			var lock := UiAssets.get_chrome_icon("icon_lock_ink")
			if lock != null:
				draw_texture_rect(lock, Rect2(Vector2(x, cy - 23.0), Vector2(45.0, 45.0)), false)
				x += 56.0
			_text(f, x, cy, "Locked · %d blooms" % int(p.get("total", 0)), ink, max_w)

	func _text(f: Font, x: float, cy: float, t: String, ink: Color, _max_w: float) -> float:
		var px := UiJournal.BAR_SUB_FONT
		f.draw_string(get_canvas_item(), Vector2(x, cy - px * 0.5 + UiStage.baseline(f, px, 0.0)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
		return x + UiStage.text_w(f, px, t)

	func _meter(at: Vector2, k: float, fill: Color) -> float:
		var r := Rect2(Vector2(at.x, at.y - JournalPage.METER.y * 0.5), JournalPage.METER)
		draw_style_box(UiJournal.meter_style(UiJournal.METER_BG), r)
		if k > 0.0:
			draw_style_box(UiJournal.meter_style(fill), Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * clampf(k, 0.0, 1.0)), r.size.y)))
		return r.end.x

	func _chip_w() -> float:
		return UiStage.text_w(UiStage.font(900, 35), 35, _chip) + 45.0 + 13.0 + 53.0

	func _draw_chip(r: Rect2) -> void:
		draw_style_box(UiJournal.ok_chip_style(), r)
		var c := Vector2(r.position.x + 27.0 + 22.0, r.get_center().y)
		UiJournal.draw_check(self, c, 20.0, UiJournal.OK_INK)
		var f := UiStage.font(900, 35)
		UiStage.draw_text_centered(self, f, 35, _chip, Rect2(Vector2(c.x + 22.0 + 13.0, r.position.y), Vector2(r.end.x - 27.0 - c.x - 35.0, r.size.y)), UiJournal.OK_INK)

	## Tap = stranica na vrh (ui_tap). Potez preko trake skrola stranicu: TouchScroller stranice prati
	## dodir po pravougaoniku skrola (u _input, prije GUI-ja), pa traka samo razlikuje tap od poteza —
	## po pomaku prsta i po tome da li se skrol pomjerio između pritiska i puštanja.
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.index != 0:
				return
			if t.pressed:
				_press_at(t.position)
			else:
				_release_at(t.position)
			accept_event()
		elif event is InputEventScreenDrag:
			accept_event()
		elif event is InputEventMouseButton:
			var m := event as InputEventMouseButton
			# Telefon uz dodir šalje i emulirani miš: tap ide samo kroz touch.
			if m.device != InputEvent.DEVICE_ID_EMULATION and m.button_index == MOUSE_BUTTON_LEFT:
				if m.pressed:
					_press_at(m.position)
				else:
					_release_at(m.position)
			accept_event()

	func _press_at(at: Vector2) -> void:
		_press = at
		_press_scroll = page.scroll().scroll_vertical

	func _release_at(at: Vector2) -> void:
		var tap := _press != Vector2.INF and at.distance_to(_press) <= JournalPage.DRAG_SCROLL.TAP_SLOP \
			and absi(page.scroll().scroll_vertical - _press_scroll) <= 2
		_press = Vector2.INF
		if tap and page.scroll().scroll_vertical > 0:
			Sfx.play("ui_tap")
			page.scroll_to_top(true)


# ══════════════════════════════════════════════════════════════════════════════════════════════
# Kartice iznad mreže: uslov otključavanja, tema, festival. Crtaju se jednom; dugmad su JournalButton.
# ══════════════════════════════════════════════════════════════════════════════════════════════
class _Block extends Control:
	var page: JournalPage
	var button: JournalButton = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func build() -> void:
		pass

	func height_for(_w: float) -> float:
		return 0.0

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_place()
			queue_redraw()

	func _place() -> void:
		if button != null:
			button.size.x = size.x - UiJournal.BLOCK_PAD * 2.0
			button.position = Vector2(UiJournal.BLOCK_PAD, size.y - UiJournal.BLOCK_PAD - button.size.y)

	func _card(title: String, icon: Texture2D, right: String = "") -> float:
		var r := Rect2(Vector2.ZERO, Vector2(size.x, size.y - 11.0))
		draw_style_box(UiJournal.block_shadow_style(), Rect2(r.position + Vector2(0.0, 11.0), r.size))
		draw_style_box(UiJournal.block_style(), r)
		var x := UiJournal.BLOCK_PAD
		var cy := 29.0 + 33.0
		if icon != null:
			var s := icon.get_size()
			var k := minf(91.0 / s.x, 67.0 / s.y)
			draw_texture_rect(icon, Rect2(Vector2(x, cy - s.y * k * 0.5), s * k), false)
			x += s.x * k + 21.0
		var f := UiStage.font(900, UiJournal.BLOCK_TITLE_FONT)
		f.draw_string(get_canvas_item(), Vector2(x, cy - UiJournal.BLOCK_TITLE_FONT * 0.5 + UiStage.baseline(f, UiJournal.BLOCK_TITLE_FONT, 0.0)), title,
			HORIZONTAL_ALIGNMENT_LEFT, size.x - x - UiJournal.BLOCK_PAD, UiJournal.BLOCK_TITLE_FONT, UiJournal.INK)
		if not right.is_empty():
			var rf := UiStage.font(900, 40)
			var rw := UiStage.text_w(rf, 40, right)
			rf.draw_string(get_canvas_item(), Vector2(size.x - UiJournal.BLOCK_PAD - rw, cy - 20.0 + UiStage.baseline(rf, 40, 0.0)), right,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UiJournal.INK)
		return cy + 33.0

	func _para(y: float, t: String) -> float:
		var px := UiJournal.BLOCK_TEXT_FONT
		var f := UiStage.font(750, px, 1.35)
		var w := size.x - UiJournal.BLOCK_PAD * 2.0
		f.draw_multiline_string(get_canvas_item(), Vector2(UiJournal.BLOCK_PAD, y + UiStage.baseline(f, px, 0.0)), t, HORIZONTAL_ALIGNMENT_LEFT, w, px, 4, UiJournal.SUB_INK)
		return y + _para_h(t, w)

	static func _para_h(t: String, w: float) -> float:
		var px := UiJournal.BLOCK_TEXT_FONT
		var f := UiStage.font(750, px, 1.35)
		return f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, px, 4).y


class _UnlockBlock extends _Block:
	func build() -> void:
		var ready := str(page.page.get("status", "")) == "ready"
		button = JournalButton.make(JournalButton.KIND_PEACH if ready else JournalButton.KIND_GHOST, "Unlock on Home" if ready else "See it on Home")
		button.fixed_width = true
		button.name = "UnlockButton"
		add_child(button)
		button.clicked.connect(func() -> void: page.navigate_requested.emit("unlock" if ready else "see_home", page.season_id()))

	func height_for(_w: float) -> float:
		var ready := str(page.page.get("status", "")) == "ready"
		return 29.0 + 67.0 + 27.0 + (37.0 + 16.0 + 27.0 + 27.0) * 2.0 + (112.0 if ready else 0.0) + 27.0 + UiJournal.BTN_H + UiJournal.BLOCK_PAD + 11.0

	func _draw() -> void:
		var sid := page.season_id()
		var def := SeasonCatalog.get_def(sid)
		if def == null:
			return
		var y := _card("To unlock %s" % def.display_name, UiAssets.get_chrome_icon("icon_lock_ink")) + 27.0
		var t3 := int(UiJournal.gs().call("star3_flower_count_for_unlock", sid))
		var need3 := maxi(1, def.t3_flowers_required)
		var prev := SeasonCatalog.previous_free_id(def)
		var prev_def := SeasonCatalog.get_def(prev) if not prev.is_empty() else null
		var prev_name := prev_def.display_name if prev_def != null else "last season"
		y = _req(y, UiAssets.get_chrome_icon("icon_flower"), "★3 from %s" % prev_name, "%d / %d" % [mini(t3, need3), need3], t3 >= need3, float(t3) / need3, UiJournal.MINT_DEEP)
		var coins := int(UiJournal.gs().get("wallet_coins"))
		var needc := maxi(1, def.coins_cost)
		y = _req(y, UiAssets.get_chrome_icon("icon_coin"), "Coins", "%s / %s" % [UiJournal.fmt(mini(coins, needc)), UiJournal.fmt(needc)], coins >= needc, float(coins) / needc, UiJournal.GOLD_EDGE)
		if str(page.page.get("status", "")) == "ready":
			var r := Rect2(Vector2(UiJournal.BLOCK_PAD, y), Vector2(size.x - UiJournal.BLOCK_PAD * 2.0, 96.0))
			draw_style_box(UiJournal.ok_chip_style(12), r)
			UiJournal.draw_check(self, Vector2(r.position.x + 27.0 + 20.0, r.get_center().y), 20.0, UiJournal.OK_INK)
			var f := UiStage.font(900, 40)
			f.draw_string(get_canvas_item(), Vector2(r.position.x + 91.0, r.get_center().y - 20.0 + UiStage.baseline(f, 40, 0.0)), "Ready to unlock!", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UiJournal.OK_INK)

	func _req(y: float, icon: Texture2D, label: String, value: String, ok: bool, k: float, fill: Color) -> float:
		var x := UiJournal.BLOCK_PAD
		var cy := y + 19.0
		if icon != null:
			draw_texture_rect(icon, Rect2(Vector2(x, cy - 29.0), Vector2(59.0, 59.0)), false)
		var f := UiStage.font(800, 37)
		f.draw_string(get_canvas_item(), Vector2(x + 80.0, cy - 18.0 + UiStage.baseline(f, 37, 0.0)), label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 400.0, 37, UiJournal.INK)
		var vf := UiStage.font(900, 37)
		var vw := UiStage.text_w(vf, 37, value)
		vf.draw_string(get_canvas_item(), Vector2(size.x - UiJournal.BLOCK_PAD - vw, cy - 18.0 + UiStage.baseline(vf, 37, 0.0)), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 37, UiJournal.OK_INK if ok else UiJournal.INK)
		var mr := Rect2(Vector2(x, y + 37.0 + 16.0), Vector2(size.x - UiJournal.BLOCK_PAD * 2.0, 27.0))
		draw_style_box(UiJournal.meter_style(UiJournal.METER_BG), mr)
		if k > 0.0:
			draw_style_box(UiJournal.meter_style(fill), Rect2(mr.position, Vector2(maxf(mr.size.y, mr.size.x * clampf(k, 0.0, 1.0)), mr.size.y)))
		return mr.end.y + 27.0


class _ThemeBlock extends _Block:
	const S_BODY := "Six new flowers, a new field and music. Play it any time once it is yours."

	func build() -> void:
		# „See in the Shop" bez cijene (odluka vlasnika 2): cijena živi samo u Shopu.
		button = JournalButton.make(JournalButton.KIND_GHOST, "See in the Shop")
		button.fixed_width = true
		button.name = "ShopButton"
		add_child(button)
		button.clicked.connect(func() -> void: page.navigate_requested.emit("shop", page.season_id()))

	func height_for(w: float) -> float:
		return 29.0 + 67.0 + 21.0 + _para_h(S_BODY, w - UiJournal.BLOCK_PAD * 2.0) + 27.0 + UiJournal.BTN_H + UiJournal.BLOCK_PAD + 11.0

	func _draw() -> void:
		var y := _card("Theme pack", UiAssets.get_chrome_icon("tab_shop")) + 21.0
		_para(y, S_BODY)


## Festival (build 25): traka nagrada iz `GameState.festival.reward_rows()`, tekstovi iz festival.json.
class _FestivalBlock extends _Block:
	func height_for(w: float) -> float:
		return 29.0 + 67.0 + 27.0 + 149.0 + 13.0 + 35.0 + 35.0 + 21.0 + _para_h(_note(), w - UiJournal.BLOCK_PAD * 2.0) + UiJournal.BLOCK_PAD + 11.0

	func _note() -> String:
		return UiJournal.event_text("rewards_note", "")

	func _draw() -> void:
		var grown := UiJournal.event_grown()
		var y := _card(UiJournal.event_text("rewards_title", "Festival rewards"), null, "%d / 6" % grown) + 27.0
		var rows := UiJournal.event_rewards()
		var w := size.x - UiJournal.BLOCK_PAD * 2.0
		var col := w / 3.0
		var line := Rect2(Vector2(UiJournal.BLOCK_PAD + 16.0, y + 67.0 - 11.0), Vector2(w - col * 0.5 - 16.0, 21.0))
		draw_style_box(UiJournal.meter_style(UiJournal.METER_BG), line)
		var k := float(grown) / 2.0 * (1.0 / 6.0) if grown <= 2 else 1.0 / 6.0 + float(grown - 2) / 4.0 * (4.0 / 6.0)
		if k > 0.0:
			draw_style_box(UiJournal.meter_style(UiJournal.PINK_DEEP), Rect2(line.position, Vector2(minf(line.size.x, w * 1.2 * k), line.size.y)))
		for i in mini(rows.size(), 3):
			var row: Dictionary = rows[i]
			var owned := bool(row.get("owned", false))
			var c := Vector2(UiJournal.BLOCK_PAD + col * (i + 0.5), y + 75.0)
			draw_circle(c, 75.0, UiJournal.NEW_PINK if owned else Color("#FFF8F0"))
			draw_arc(c, 71.0, 0.0, TAU, 48, UiJournal.INK if owned else Color(0.176, 0.204, 0.212, 0.3), 8.0, true)
			var icon_path := str(row.get("icon", ""))
			if not icon_path.is_empty():
				# Keš sesije, u pozadini (UiJournal.tex): load() u _draw bi dekodirao ikonu na svako crtanje.
				var t := UiJournal.tex_for_draw(self, icon_path)
				if t != null:
					draw_texture_rect(t, Rect2(c - Vector2(53.0, 53.0), Vector2(107.0, 107.0)), false)
			if owned:
				var cc := c + Vector2(37.0 + 29.0, -67.0)
				draw_circle(cc, 29.0, Color("#A8E6CF"))
				draw_arc(cc, 27.0, 0.0, TAU, 32, UiJournal.INK, 5.0, true)
				UiJournal.draw_check(self, cc, 14.0, UiJournal.INK)
			var tf := UiStage.font(900, 35, 1.12)
			UiStage.draw_text_centered(self, tf, 35, str(row.get("title", "")), Rect2(Vector2(c.x - col * 0.5, y + 149.0 + 13.0), Vector2(col, 35.0)), UiJournal.INK)
			var sub := UiJournal.event_text("reward_owned", "Yours") if owned else UiJournal.event_text("reward_need", "{n} grown").replace("{n}", str(int(row.get("at", 0))))
			UiStage.draw_text_centered(self, UiStage.font(750, 35), 35, sub, Rect2(Vector2(c.x - col * 0.5, y + 149.0 + 13.0 + 35.0), Vector2(col, 35.0)), UiJournal.SUB_INK)
		_para(y + 149.0 + 13.0 + 70.0 + 21.0, _note())


# ══════════════════════════════════════════════════════════════════════════════════════════════
# Livada: ukras naslova sezone + polje od 13 mjesta (isti spots kao Home) + tekst + Wreath dugme.
# ══════════════════════════════════════════════════════════════════════════════════════════════
class _Meadow extends Control:
	const S_FILL := "Every ★3 you grow fills a spot in your meadow on Home."
	const S_DONE := "Meadow complete!"
	const S_DONE_CLAIMED := "Meadow complete. The wreath is yours."
	const HEAD_H := 117.0

	var page: JournalPage
	var button: JournalButton
	var _grown: Vector2i = Vector2i.ZERO
	var _ornament: Texture2D = null
	var _ornament_path: String = ""
	var _spots: Array = []
	var _roster: Array = []

	func _init() -> void:
		name = "Meadow"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		button = JournalButton.make(JournalButton.KIND_PEACH, "Wreath ready on Home")
		button.fixed_width = true
		button.name = "WreathButton"
		button.visible = false
		add_child(button)
		button.clicked.connect(func() -> void: page.navigate_requested.emit("wreath", page.season_id()))

	func apply() -> void:
		var sid := page.season_id()
		_grown = UiJournal.gs().call("meadow_grown", sid) as Vector2i
		var orn := JournalPage.ORNAMENT % sid
		_ornament_path = orn
		_ornament = UiJournal.tex(orn)
		_spots = UiSeasons.spots(sid)
		var def := SeasonCatalog.get_def(sid)
		_roster = def.seed_type_ids if def != null else []
		button.visible = bool(UiJournal.gs().call("meadow_trophy_ready", sid))
		queue_redraw()

	func is_complete() -> bool:
		return _grown.y > 0 and _grown.x >= _grown.y

	func grown() -> Vector2i:
		return _grown

	func _text() -> String:
		if not is_complete():
			return S_FILL
		return S_DONE if bool(UiJournal.gs().call("meadow_trophy_ready", page.season_id())) else S_DONE_CLAIMED

	func height_for(w: float) -> float:
		var inner := w - UiJournal.BLOCK_PAD * 2.0
		var h := HEAD_H + 13.0 + 29.0 + UiJournal.MEADOW_FIELD_H + 21.0 + _Block._para_h(_text(), inner) + UiJournal.BLOCK_PAD + 11.0
		if button.visible:
			h += 27.0 + UiJournal.BTN_H
		return h

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			button.size.x = size.x - UiJournal.BLOCK_PAD * 2.0
			button.position = Vector2(UiJournal.BLOCK_PAD, size.y - 11.0 - UiJournal.BLOCK_PAD - button.size.y)
			queue_redraw()

	func _draw() -> void:
		var head := Rect2(Vector2.ZERO, Vector2(size.x, HEAD_H))
		if _ornament == null and not _ornament_path.is_empty():
			_ornament = UiJournal.tex_for_draw(self, _ornament_path)
		if _ornament != null:
			var s := _ornament.get_size()
			var k := minf(head.size.x / s.x, head.size.y / s.y)
			draw_texture_rect(_ornament, Rect2(head.get_center() - s * k * 0.5, s * k), false)
		var right := "Complete" if is_complete() else "%d / %d grown" % [_grown.x, _grown.y]
		var tf := UiStage.font(900, UiJournal.BLOCK_TITLE_FONT)
		var sf := UiStage.font(800, 35)
		var tw := UiStage.text_w(tf, UiJournal.BLOCK_TITLE_FONT, "Meadow")
		var sw := UiStage.text_w(sf, 35, right)
		var total := tw + 21.0 + sw
		var x := (size.x - total) * 0.5
		var cy := head.get_center().y
		tf.draw_string(get_canvas_item(), Vector2(x, cy - UiJournal.BLOCK_TITLE_FONT * 0.5 + UiStage.baseline(tf, UiJournal.BLOCK_TITLE_FONT, 0.0)), "Meadow", HORIZONTAL_ALIGNMENT_LEFT, -1, UiJournal.BLOCK_TITLE_FONT, UiJournal.INK)
		sf.draw_string(get_canvas_item(), Vector2(x + tw + 21.0, cy - 17.0 + UiStage.baseline(sf, 35, 0.0)), right, HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.SUB_INK)
		var card := Rect2(Vector2(0.0, HEAD_H + 13.0), Vector2(size.x, size.y - HEAD_H - 13.0 - 11.0))
		draw_style_box(UiJournal.block_shadow_style(), Rect2(card.position + Vector2(0.0, 11.0), card.size))
		draw_style_box(UiJournal.block_style(), card)
		var field := Rect2(card.position + Vector2(UiJournal.BLOCK_PAD, 29.0), Vector2(card.size.x - UiJournal.BLOCK_PAD * 2.0, UiJournal.MEADOW_FIELD_H))
		_draw_field(field)
		var y := field.end.y + 21.0
		var px := UiJournal.BLOCK_TEXT_FONT
		var f := UiStage.font(750, px, 1.35)
		f.draw_multiline_string(get_canvas_item(), Vector2(field.position.x, y + UiStage.baseline(f, px, 0.0)), _text(), HORIZONTAL_ALIGNMENT_LEFT, field.size.x, px, 4, UiJournal.SUB_INK)

	## Polje: dno scene sezone (back, fokus 88 %) i 13 mjesta. Izraslo = T3 crtež, prazno = silueta + sjena.
	func _draw_field(r: Rect2) -> void:
		var back := page.texture((JournalPage.SCENE_DIR % page.season_id()) + "back.png")
		draw_rect(r, UiJournal.scene_sky(page.season_id()))
		if back != null:
			var fr := back.get_size()
			var s := maxf(r.size.x / fr.x, r.size.y / fr.y)
			var src_h := r.size.y / s
			var src_w := r.size.x / s
			var src := Rect2(Vector2((fr.x - src_w) * 0.5, (fr.y - src_h) * 0.88), Vector2(src_w, src_h))
			draw_texture_rect_region(back, r, src)
		draw_style_box(UiJournal.field_rim_style(), r)
		if _roster.is_empty():
			return
		var i := 0
		for spec in _spots:
			var row := spec as Array
			var type_id := str(_roster[clampi(int(row[3]), 0, _roster.size() - 1)])
			var grown_now := int(UiJournal.gs().call("star3_grown_count", type_id)) >= int(row[4])
			var sz := (JournalPage.FIELD_SPOT_MIN + float(row[2]) / 168.0 * JournalPage.FIELD_SPOT_K)
			var at := Vector2(r.position.x + r.size.x * float(row[0]) / 100.0, r.position.y + r.size.y * (0.06 + (float(row[1]) - 22.0) / 38.0 * 0.88))
			var tex := FlowerAssets.get_texture(type_id, 3 if grown_now else 1)
			if not grown_now:
				draw_style_box(UiJournal.soil_style(), Rect2(at + Vector2(-sz * 0.38, -6.0), Vector2(sz * 0.76, 19.0)))
			if tex != null:
				var ts := tex.get_size()
				var k := minf(sz / ts.x, sz * 1.05 / ts.y)
				var d := ts * k
				draw_texture_rect(tex, Rect2(at - Vector2(d.x * 0.5, d.y), d), false, Color.WHITE if grown_now else Color(1, 1, 1, 0.3))
			i += 1
