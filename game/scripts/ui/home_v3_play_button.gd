class_name HomeV3PlayButton
extends Control

## PlayButton (HomeScreen.dc.html) — JEDAN objekat za sva tri koraka:
## biranje 520 x 180 (rub 4, sjenka 10, tekst 76), u prelazu interpolira sve
## mjere, a na polju JESTE FieldPlayButton 432 x 140 (rub 3, sjenka 8, tekst 64).
## Mod "back" (FIX-TEL-7b, 2026-12-09 — zamijenio disk ★3 + „‹ Back"): samo na zaključanoj /
## nekupljenoj kartici; dva reda „Back to" / ime aktivne sezone s chevronom ‹ lijevo, na blagoj
## nijansi boje te sezone. Vraca karticu na sezonu u kojoj se igra, ne pali run. Cvor je tacno rect dugmeta (mijenja se
## svaki frame prelaza), pa dodir ide direktno njemu.

signal pressed

const MODE_PLAY := "play"
const MODE_BACK := "back"

var mode: String = MODE_PLAY
var back_ground := Color.WHITE
## Ime sezone u kojoj se igra („Back to <ime>").
var back_name: String = ""
var enabled: bool = true
var _p: Dictionary = UiHomeV3.PLAY_CARD.duplicate()
var _down: bool = false


func _init() -> void:
	name = "PlayButton"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_progress(0.0)


func set_progress(e: float) -> void:
	_p = UiHomeV3.play_params(e)
	var r := button_rect()
	position = r.position
	size = r.size
	queue_redraw()


## Rect dugmeta u koordinatama stranice.
func button_rect() -> Rect2:
	return _p.get("rect", UiHomeV3.PLAY_CARD.rect) as Rect2


func set_mode(m: String, ground: Color = Color.WHITE, season_name: String = "") -> void:
	if mode == m and back_ground == ground and back_name == season_name:
		return
	mode = m
	back_ground = ground
	back_name = season_name
	queue_redraw()


## Blaga nijansa boje livade aktivne sezone (tamni kit se posvijetli dok ink tekst ne čita).
static func back_fill(ground: Color) -> Color:
	var c := ground.lerp(UiHomeV3.CREAM, 0.45)
	var t := 0.45
	while c.get_luminance() < 0.62 and t < 0.9:
		t += 0.05
		c = ground.lerp(UiHomeV3.CREAM, t)
	return c


## Redovi „Back to" dugmeta: [veličina imena px, tekst imena] — ime se smanji do 44 px,
## pa skrati s „…" da stane u dugme.
static func back_label(season_name: String, max_w: float) -> Array:
	var px := UiHomeV3.PLAY_BACK_NAME
	while px > UiHomeV3.PLAY_BACK_NAME_MIN and UiHomeV3.text_w(900, px, season_name) > max_w:
		px -= 1.0
	var text := season_name
	if UiHomeV3.text_w(900, px, text) > max_w:
		while text.length() > 1 and UiHomeV3.text_w(900, px, text.strip_edges() + "…") > max_w:
			text = text.substr(0, text.length() - 1)
		text = text.strip_edges() + "…"
	return [px, text]


## Najveća širina imena u back modu (dugme na kartici 520 − rubovi − chevron).
static func back_name_max_w() -> float:
	var r: Rect2 = UiHomeV3.PLAY_CARD.rect
	return r.size.x - UiHomeV3.PLAY_BACK_PAD * 2.0 - _chev_w() - UiHomeV3.PLAY_BACK_CHEV_GAP


static func _chev_w() -> float:
	return UiHomeV3.PLAY_BACK_CHEV + UiHomeV3.PLAY_BACK_CHEV_W


## Tekst koji dugme sada kaže (testovi): „Play" ili „Back to <ime>".
func label_text() -> String:
	if mode != MODE_BACK:
		return "Play"
	return "%s %s" % [UiHomeV3.S_BACK_TO, str(back_label(back_name, back_name_max_w())[1])]


## Ime u back modu stane u dugme (testovi): širina nacrtanog imena ≤ dozvoljene.
func back_name_fits() -> bool:
	var lab := back_label(back_name, back_name_max_w())
	return UiHomeV3.text_w(900, float(lab[0]), str(lab[1])) <= back_name_max_w() + 0.5


func _gui_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var is_press := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		pos = mb.position
		is_press = mb.pressed
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		pos = st.position
		is_press = st.pressed
	else:
		return
	accept_event()
	var inside := Rect2(Vector2.ZERO, size).has_point(pos)
	if is_press:
		_set_down(inside and enabled)
		return
	var fire := _down and inside and enabled
	_set_down(false)
	if fire:
		Sfx.play("ui_play" if mode == MODE_PLAY else "ui_back")
		pressed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_set_down(false)


func cancel_press() -> void:
	_set_down(false)


func is_down() -> bool:
	return _down


func _set_down(v: bool) -> void:
	if _down == v:
		return
	_down = v
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var bw := float(_p.border)
	var sy := float(_p.shadow_y)
	if _down:
		var push := minf(4.0, sy * 0.5)
		r = Rect2(r.position + Vector2(0.0, push), r.size)
		sy -= push
	var shadow := Color(0.102, 0.102, 0.078, float(_p.shadow_a))
	var fill := back_fill(back_ground) if mode == MODE_BACK else UiHomeV3.PEACH
	UiHomeV3.draw_panel(self, r, fill, r.size.y * 0.5, bw, UiHomeV3.INK, sy, shadow)
	if mode == MODE_BACK:
		_draw_back(r)
	else:
		_draw_play(r)


func _draw_play(r: Rect2) -> void:
	var fs := float(_p.text)
	var th := float(_p.tri_h)
	var tw := float(_p.tri_w)
	var gap := float(_p.gap)
	var ml := float(_p.margin)
	var text_w := UiHomeV3.text_w(900, fs, "Play")
	var row := ml + tw + gap + text_w
	var x := r.get_center().x - row * 0.5
	var cy := r.get_center().y
	x += ml
	draw_colored_polygon(PackedVector2Array([
		Vector2(x, cy - th), Vector2(x + tw, cy), Vector2(x, cy + th)
	]), UiHomeV3.INK)
	x += tw + gap
	UiHomeV3.draw_text(self, 900, fs, "Play", Vector2(x, cy - fs * 0.5), UiHomeV3.INK)


func _draw_back(r: Rect2) -> void:
	var small := UiHomeV3.PLAY_BACK_SMALL
	var lab := back_label(back_name, back_name_max_w())
	var name_px := float(lab[0])
	var name_text := str(lab[1])
	var text_w := maxf(UiHomeV3.text_w(900, small, UiHomeV3.S_BACK_TO), UiHomeV3.text_w(900, name_px, name_text))
	var chev := _chev_w()
	var row := chev + UiHomeV3.PLAY_BACK_CHEV_GAP + text_w
	var x := r.get_center().x - row * 0.5
	var cy := r.get_center().y
	UiHomeV3.draw_chevron(self, Vector2(x + chev * 0.5, cy), UiHomeV3.PLAY_BACK_CHEV, UiHomeV3.PLAY_BACK_CHEV_W, true, UiHomeV3.INK)
	x += chev + UiHomeV3.PLAY_BACK_CHEV_GAP
	var block := small + UiHomeV3.PLAY_BACK_LINE_GAP + name_px
	var top := cy - block * 0.5
	UiHomeV3.draw_text(self, 800, small, UiHomeV3.S_BACK_TO, Vector2(x, top), Color(UiHomeV3.INK, 0.78))
	UiHomeV3.draw_text(self, 900, name_px, name_text, Vector2(x, top + small + UiHomeV3.PLAY_BACK_LINE_GAP), UiHomeV3.INK)
