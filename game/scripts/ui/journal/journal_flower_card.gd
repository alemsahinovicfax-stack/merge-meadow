class_name JournalFlowerCard
extends Control

## Kartica cvijeta u Albumu (spec Journala § 3.4): 3 u redu, ≈ 120 × 178 CSS px (× 2,667).
## Zamjenjuje red starog Journala (`collection_journal_row.gd`, 1032 × 200).
##   · ploča u boji rijetkosti, zemlja, cvijet najvišeg tiera (stoji — budžet ≤ 2 petlje po ekranu);
##   · znak rijetkosti gore lijevo (RarityMark, K10), „NEW" gore desno, „Week" dolje lijevo na ploči —
##     nikad u liniji imena, pa ime nikad nije skraćeno zbog bedža (b24 pregled #6);
##   · ime do 2 reda; dno: tačkice T1 · T2 · T3 ili zlatna pilula „+60" kad ★3 nagrada čeka;
##   · nagrada čeka: JournalClaimFx (sjaj, ivica i iskre u shaderu, faza po vrsti — P15);
##   · neotkriven: siva ploča, silueta, „???", prazne tačkice.
## Crta se jednom (`_draw`) i samo kad se podaci promijene. Bedževi nemaju svoj z_index (N-17): traka
## sezone iznad ScrollContainera ih uvijek pokriva.
## Dodir: cijela kartica i pilula su HubPressable s radnjom na puštanje (O2), pa potez koji krene na
## kartici skrola stranicu ili lista knjigu, a ne otvara detalj.

const ClaimFx := preload("res://scripts/ui/journal_claim_fx.gd")

## Tap na otkriven cvijet → detalj; na neotkriven → „Not found yet".
signal details_requested(type_id: String)
signal mystery_requested(type_id: String)
## Tap na „+60": nagrada (karta je već odigrala svoj dio — burst, pilula nestala).
signal claim_requested(type_id: String, card: JournalFlowerCard)

const PAD := 13.0
const BORDER := 7.0
const SHADOW := 11.0
const PLATE_R := 32
const SOIL_W := 0.52
const SOIL_H := 27.0
const ART_BOTTOM := 19.0
const MARK := 45.0
const TAG_H := 56.0
const TAG_FONT := 35
const TAG_PAD := 16.0
const NAME_TOP := 16.0
const NAME_LINE := 44.0
const DOT_SCALE := 2.667
const PILL_MIN_W := 203.0
const PILL_PAD := 27.0
const PILL_COIN := 53.0
## Meta dodira pilule: 31 → 50 CSS px (iste razlike kao `.fc-claim::after`).
const PILL_HIT := Vector4(37.0, 27.0, 37.0, 24.0)
const CREAM := Color("#FFF8F0")
const LOCKED_BG := Color("#F3EFE9")
const LOCKED_PLATE := Color("#E8E5DF")
const TAG_NEW := Color("#FFCCD5")
const TAG_WEEK := Color("#A8E6CF")
const DOT_ON := Color("#5FB98E")
const DOT_OFF := Color(0.176, 0.204, 0.212, 0.35)
const S_NEW := "NEW"
const S_WEEK := "Week"
const S_UNKNOWN := "???"

static var _plate_light: GradientTexture2D = null
static var _styles: Dictionary = {}

var _entry: Dictionary = {}
var _entry_hash: int = 0
var _locked: bool = true
var _rarity: int = 1
var _tier: int = 0
var _claim: bool = false
var _name_lines: PackedStringArray = []
var _art: TextureRect
var _mark: RarityMark
var _fx: Control
var _zone: Control
var _pill: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = UiJournal.CARD_H


func _ready() -> void:
	_build()
	resized.connect(_layout)
	if not _entry.is_empty():
		_refresh()


func apply(entry: Dictionary) -> void:
	var h := entry.hash()
	if _art != null and h == _entry_hash:
		_entry = entry
		if _fx != null:
			_fx.call("sync_motion")
		return
	_entry_hash = h
	_entry = entry
	if _art != null:
		_refresh()


# --- upiti (testovi, Journal) ---

func get_type_id() -> String:
	return str(_entry.get("type_id", ""))


func entry() -> Dictionary:
	return _entry


func get_name_text() -> String:
	return S_UNKNOWN if _locked else str(_entry.get("display_name", ""))


## Ime kako je izlomljeno u kartici (1–2 reda, nikad skraćeno zbog bedža).
func name_lines() -> PackedStringArray:
	return _name_lines


func is_locked() -> bool:
	return _locked


## Tier koji kartica crta (0 = zaključana, 1–3 = najviši uzgojen).
func shown_tier() -> int:
	return _tier


func is_new_visible() -> bool:
	return not _locked and bool(_entry.get("is_new", false))


func is_week_visible() -> bool:
	return not _locked and bool(_entry.get("week_seed", false))


func is_t3_claim_waiting() -> bool:
	return _claim


func get_claim_zone() -> Control:
	return _pill


func get_detail_zone() -> Control:
	return _zone


func get_claim_fx() -> Control:
	return _fx


func get_art() -> Control:
	return _art


func rarity_mark() -> RarityMark:
	return _mark


## Ploča s cvijetom (koordinate kartice) i njene boje — testovi rijetkosti (rarity_marks, rarity_colors).
func plate_rect() -> Rect2:
	return _plate_rect()


func plate_color() -> Color:
	return LOCKED_PLATE if _locked else UiPalette.rarity_bg_color(_rarity).lerp(Color.WHITE, 0.28)


func edge_color() -> Color:
	return UiPalette.rarity_edge_color(_rarity, _locked)


## Pravougaonici bedževa u koordinatama kartice (N-17 test: z i položaj ispod trake).
func badge_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if is_new_visible():
		out.append(_tag_rect(S_NEW, true))
	if is_week_visible():
		out.append(_tag_rect(S_WEEK, false))
	return out


# --- gradnja ---

func _build() -> void:
	_zone = HubPressable.new()
	_zone.name = "DetailZone"
	_zone.set("tap_sfx", "")
	_zone.set("action_on_release", true)
	add_child(_zone)
	_zone.connect("clicked", _on_card_tapped)
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_art)
	var over := _Over.new()
	over.name = "Over"
	over.card = self
	add_child(over)
	_mark = RarityMark.new()
	_mark.mark_size = MARK * 0.62
	add_child(_mark)
	_fx = ClaimFx.new()
	_fx.name = "ClaimFx"
	_fx.set("show_label", false)
	# N-17: sjaj nagrade ostaje u ravni kartice (fx sam traži z 3 za stari red) — traka sezone ga pokriva.
	_fx.z_index = 0
	add_child(_fx)
	_pill = _Pill.new()
	_pill.name = "ClaimPill"
	_pill.visible = false
	add_child(_pill)
	_pill.connect("clicked", _on_claim_tapped)


func _refresh() -> void:
	var state := str(_entry.get("state", "locked"))
	_locked = state == "locked" or not bool(_entry.get("_playable", true))
	_rarity = clampi(int(_entry.get("rarity", 1)), 1, 3)
	_tier = 0 if _locked else UiJournal.filled_tiers(state)
	_claim = not _locked and bool(_entry.get("t3_claimable", false)) and _tier >= 3
	var type_id := get_type_id()
	if _locked:
		_art.texture = FlowerAssets.get_texture(type_id, 3)
		_art.self_modulate = Color(0.10, 0.10, 0.08, 0.28)
	else:
		_art.texture = FlowerAssets.get_texture(type_id, maxi(1, _tier))
		_art.self_modulate = Color.WHITE
		# b24 pregled #11b: viđen (samo T1) cvijet — detalj crta i siluetu T2, pa je tekstura unaprijed.
		if _tier < 2:
			FlowerAssets.prefetch([type_id], 2)
	_mark.rarity = _rarity
	_mark.visible = not _locked
	(_pill as _Pill).coins = int(_entry.get("t3_reward", 0))
	_pill.visible = _claim
	(_pill as _Pill).refit()
	_fx.set("slot", _art)
	_fx.set("radius", float(UiJournal.CARD_RADIUS))
	# P15: dvije nagrade ne trepću zajedno — faza po vrsti, kao red Journala igre.
	_fx.set("phase", float(absi(hash(type_id)) % 997) / 997.0 * 1.9)
	_fx.call("set_waiting", _claim)
	_layout()


func _layout() -> void:
	if _art == null or size.x < 10.0:
		return
	_zone.position = Vector2.ZERO
	_zone.size = size
	var plate := _plate_rect()
	var art_size := UiJournal.CARD_ART * (plate.size.y / UiJournal.CARD_PLATE_H)
	_art.size = art_size
	_art.position = Vector2(plate.get_center().x - art_size.x * 0.5, plate.end.y - ART_BOTTOM - art_size.y)
	_mark.place()
	_mark.position = plate.position + Vector2(PAD, PAD) - Vector2(4.0, 4.0)
	_fx.position = Vector2.ZERO
	_fx.size = Vector2(size.x, size.y - SHADOW)
	var font := UiStage.font(900, UiJournal.CARD_NAME_FONT)
	var max_w := size.x - 2.0 * (PAD + 5.0)
	_name_lines = UiStage.balance_lines(get_name_text(), font, UiJournal.CARD_NAME_FONT, max_w)
	if _name_lines.size() > 2:
		_name_lines = _name_lines.slice(0, 2)
	(_pill as _Pill).refit()
	var foot := _foot_rect()
	_pill.position = Vector2(foot.get_center().x - _pill.size.x * 0.5, foot.get_center().y - _pill.size.y * 0.5)
	queue_redraw()
	(get_node("Over") as CanvasItem).queue_redraw()


func _plate_rect() -> Rect2:
	var inner := Rect2(Vector2(BORDER, BORDER), Vector2(size.x - BORDER * 2.0, size.y - SHADOW - BORDER * 2.0))
	return Rect2(inner.position + Vector2(PAD - BORDER, PAD - BORDER), Vector2(inner.size.x - (PAD - BORDER) * 2.0, UiJournal.CARD_PLATE_H))


func _foot_rect() -> Rect2:
	var plate := _plate_rect()
	var top := plate.end.y + NAME_TOP + NAME_LINE * 2.0
	return Rect2(Vector2(BORDER, top), Vector2(size.x - BORDER * 2.0, size.y - SHADOW - BORDER - top))


func _tag_rect(text: String, right: bool) -> Rect2:
	var plate := _plate_rect()
	var w := UiStage.text_w(UiStage.font(900, TAG_FONT, 1.0, 0.04), TAG_FONT, text) + TAG_PAD * 2.0
	if right:
		return Rect2(Vector2(plate.end.x - PAD - w, plate.position.y + PAD), Vector2(w, TAG_H))
	return Rect2(Vector2(plate.position.x + PAD, plate.end.y - PAD - TAG_H), Vector2(w, TAG_H))


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, Vector2(size.x, size.y - SHADOW))
	var edge := edge_color()
	# Sjena: kartica je neprozirna, pa se vidi samo donjih SHADOW px. Crta se samo traka dna (visina 2 ×
	# radijus + SHADOW, gornji uglovi su ispod kartice) — puna kopija kartice je bila overdraw (U4 FPS).
	var sh := float(UiJournal.CARD_RADIUS) * 2.0 + SHADOW
	draw_style_box(_style("shadow", Color(0.102, 0.102, 0.078, 0.18), 0.0, edge), Rect2(Vector2(0.0, r.end.y + SHADOW - sh), Vector2(r.size.x, sh)))
	draw_style_box(_style("card%d%s" % [_rarity, _locked], LOCKED_BG if _locked else CREAM, BORDER, edge), r)
	var plate := _plate_rect()
	var bg := plate_color()
	draw_style_box(_style("plate%d%s" % [_rarity, _locked], bg, 0.0, bg, PLATE_R), plate)
	draw_texture_rect(_light(), plate, false, Color(1, 1, 1, 0.78 if not _locked else 0.6))
	var sw := plate.size.x * SOIL_W
	var soil := Rect2(Vector2(plate.get_center().x - sw * 0.5, plate.end.y - 13.0 - SOIL_H), Vector2(sw, SOIL_H))
	draw_style_box(_style("soil", Color(0.102, 0.102, 0.078, 0.14), 0.0, Color.TRANSPARENT, int(SOIL_H * 0.5)), soil)
	# Ime: 1–2 reda, centrirano ispod ploče.
	var font := UiStage.font(900, UiJournal.CARD_NAME_FONT)
	var ink := UiJournal.SOFT_INK if _locked else UiJournal.INK
	var y := plate.end.y + NAME_TOP
	if _name_lines.size() == 1:
		y += NAME_LINE * 0.5
	for line in _name_lines:
		UiStage.draw_text_centered(self, font, UiJournal.CARD_NAME_FONT, line, Rect2(Vector2(0.0, y), Vector2(size.x, NAME_LINE)), ink)
		y += NAME_LINE
	if not _claim:
		_draw_dots(_foot_rect().get_center())


## Tačkice T1 · T2 · T3 (art `tier_dots_N`): krug, veći krug, romb; zelene, T3 zlatan.
func _draw_dots(c: Vector2) -> void:
	var k := DOT_SCALE
	var x0 := c.x - 31.0 * k
	var w := 1.8 * k
	var specs := [[7.0, 4.0, 3.4], [25.0, 5.4, 4.8]]
	for i in 2:
		var on := _tier >= i + 1
		var p := Vector2(x0 + float(specs[i][0]) * k, c.y)
		var rad := float(specs[i][1] if on else specs[i][2]) * k
		if on:
			draw_circle(p, rad + w * 0.5, DOT_ON, true, -1.0, true)
		else:
			draw_arc(p, rad, 0.0, TAU, 28, DOT_OFF, w, true)
	var d := Vector2(x0 + 49.0 * k, c.y)
	var hs := 6.8 * k
	var pts := PackedVector2Array([d + Vector2(0, -hs), d + Vector2(hs, 0), d + Vector2(0, hs), d + Vector2(-hs, 0)])
	if _tier >= 3:
		draw_colored_polygon(pts, UiJournal.COIN_GOLD)
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, DOT_ON if _tier >= 3 else DOT_OFF, w, true)


func _on_card_tapped() -> void:
	if _locked:
		mystery_requested.emit(get_type_id())
	else:
		details_requested.emit(get_type_id())


func _on_claim_tapped() -> void:
	if not _claim:
		return
	claim_requested.emit(get_type_id(), self)


## Poslije uzete nagrade (Journal je upisao coine): pilula → tačkice, sjaj nestaje, burst.
func show_claimed() -> void:
	_entry["t3_claimable"] = false
	_entry_hash = _entry.hash()
	_claim = false
	_pill.visible = false
	_fx.call("play_burst")
	queue_redraw()
	if UiMotion.on():
		return
	var peak := UiMotion.peak(1.18)
	_art.pivot_offset = _art.size * 0.5
	var tw := _art.create_tween()
	tw.tween_property(_art, "scale", Vector2.ONE * peak, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_art, "scale", Vector2.ONE, 0.2).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)


## Centar ploče u koordinatama kanvasa — odatle lete coini.
func burst_origin() -> Vector2:
	return get_global_transform_with_canvas() * _plate_rect().get_center()


static func _style(key: String, fill: Color, border: float, edge: Color, radius: int = UiJournal.CARD_RADIUS) -> StyleBoxFlat:
	var k := "%s|%d" % [key, radius]
	if _styles.has(k):
		return _styles[k] as StyleBoxFlat
	var sb := UiStage.box(fill, radius, roundi(border), edge)
	_styles[k] = sb
	return sb


## Meko svjetlo na ploči (radial-gradient 70 % × 58 % u 50 % / 74 %), jedna dijeljena tekstura.
static func _light() -> GradientTexture2D:
	if _plate_light != null:
		return _plate_light
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.set_offset(1, 0.7)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.74)
	t.fill_to = Vector2(0.5 + 0.7, 0.74)
	t.width = 64
	t.height = 64
	_plate_light = t
	return t


## Bedževi iznad crteža (NEW, Week) i mirna iskra T3 bez nagrade. Bez z_index (N-17).
class _Over extends Control:
	var card: JournalFlowerCard

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if card == null:
			return
		if card.is_new_visible():
			_tag(card._tag_rect(S_NEW, true), S_NEW, TAG_NEW)
		if card.is_week_visible():
			_tag(card._tag_rect(S_WEEK, false), S_WEEK, TAG_WEEK)
		if not card._locked and card._tier >= 3 and not card._claim:
			var plate := card._plate_rect()
			_spark(plate.position + Vector2(plate.size.x * 0.16, plate.size.y * 0.34), 16.0, Color(UiJournal.COIN_GOLD, 0.8))

	func _tag(r: Rect2, text: String, fill: Color) -> void:
		draw_style_box(JournalFlowerCard._style("tag" + text, fill, 5.0, UiJournal.INK, int(TAG_H * 0.5)), r)
		UiStage.draw_text_centered(self, UiStage.font(900, TAG_FONT, 1.0, 0.04), TAG_FONT, text, r, UiJournal.INK)

	func _spark(c: Vector2, s: float, col: Color) -> void:
		var w := s * 0.3
		var pts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(w, -w), c + Vector2(s, 0), c + Vector2(w, w),
			c + Vector2(0, s), c + Vector2(-w, w), c + Vector2(-s, 0), c + Vector2(-w, -w)])
		draw_colored_polygon(pts, col)


## Zlatna pilula „+60": lice ide 1,5 CSS px (4 px igre) dolje dok je prst na njoj (kao HubPressable u kitu).
class _Pill extends HubPressable:
	var coins: int = 0
	var _down: bool = false

	func _init() -> void:
		tap_sfx = ""
		action_on_release = true

	func refit() -> void:
		var font := UiStage.font(900, UiJournal.PILL_FONT)
		var w := maxf(PILL_MIN_W, UiStage.text_w(font, UiJournal.PILL_FONT, _text()) + PILL_COIN + 11.0 + PILL_PAD * 2.0)
		size = Vector2(w, UiJournal.PILL_H)
		queue_redraw()

	func _text() -> String:
		return "+%d" % coins

	## Meta dodira veća od pilule (CSS ::after −10 / −14 / −9).
	func _has_point(p: Vector2) -> bool:
		return Rect2(Vector2(-PILL_HIT.x, -PILL_HIT.y), size + Vector2(PILL_HIT.x + PILL_HIT.z, PILL_HIT.y + PILL_HIT.w)).has_point(p)

	func _apply_state() -> void:
		if _down != is_pressing():
			_down = is_pressing()
			queue_redraw()

	func _draw() -> void:
		var dy := 4.0 if _down else 0.0
		var r := Rect2(Vector2(0.0, dy), size)
		if not _down:
			draw_style_box(JournalFlowerCard._style("pillsh", Color(0.102, 0.102, 0.078, 0.28), 0.0, Color.TRANSPARENT, int(size.y * 0.5)), Rect2(Vector2(0.0, 8.0), size))
		draw_style_box(JournalFlowerCard._style("pill", UiJournal.COIN_GOLD, 7.0, UiJournal.GOLD_EDGE, int(size.y * 0.5)), r)
		var font := UiStage.font(900, UiJournal.PILL_FONT)
		var tw := UiStage.text_w(font, UiJournal.PILL_FONT, _text())
		var total := PILL_COIN + 11.0 + tw
		var x := (size.x - total) * 0.5
		var coin := UiAssets.get_chrome_icon("icon_coin")
		if coin != null:
			draw_texture_rect(coin, Rect2(Vector2(x, r.position.y + (size.y - PILL_COIN) * 0.5), Vector2(PILL_COIN, PILL_COIN)), false)
		UiStage.draw_text_centered(self, font, UiJournal.PILL_FONT, _text(), Rect2(Vector2(x + PILL_COIN + 11.0, r.position.y), Vector2(tw, size.y)), UiJournal.INK)
