class_name ShopTabBar
extends Control

## Shop v2 · ShopTabBar (1080 x 172): tenda s mint/krem prugama (18 × 60, zaobljeno dno r 30,
## ink rub 4, tvrda sjena 6). Tabovi pune 1032 px tende (design_handoff_ads_only · shop_tabs.json):
## 3 taba 336 x 120 (v1 bez kupovina), 4 taba 249 x 120 (IAP). Neaktivni su bijeli s rubom 3; aktivan je
## peach klizač (rub 4, sjena 6) koji klizne 0,2 s cubic-out.
## U0a: tabove daje školjka (`tabs` — stranice koje kažu da se vide) prije add_child; prazno =
## UiShopV2.visible_tabs(). K6: pritisak skalira samo natpis (ShopTabButton), ne pozadinu.

signal tab_selected(tab_id: String)

const STRIPES := 18
const AWNING_SHADOW := Color(0.102, 0.102, 0.078, 0.16)

var active: String = "seasons"
## Tabovi koji se vide (redom TABS); postavi prije add_child.
var tabs: Array[String] = []
var _thumb_x: float = 0.0
var _thumb_tween: Tween
var _tabs: Array[ShopTabButton] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(1080, UiShopV2.TABBAR_H)
	size = custom_minimum_size
	# Bez kupovina pravim novcem (v1) nema Supporta — 3 taba pune tendu.
	if tabs.is_empty():
		tabs = UiShopV2.visible_tabs()
	var shown := tabs
	if not shown.has(active):
		active = shown[0]
	for tab_id in shown:
		var t := ShopTabButton.new()
		t.name = "ShopTab_%s" % tab_id
		t.tab_id = tab_id
		t.label = UiShopV2.TAB_LABELS[UiShopV2.TABS.find(tab_id)]
		t.position = Vector2(_x_for(tab_id), UiShopV2.TAB_Y)
		t.size = Vector2(UiShopV2.tab_w(shown.size()), UiShopV2.TAB_H)
		add_child(t)
		t.clicked.connect(_on_tab.bind(tab_id))
		_tabs.append(t)
	_thumb_x = _x_for(active)


func get_tabs() -> Array[ShopTabButton]:
	return _tabs


## Build 24 (kozmetika 2): zajednička NotifyDot na tabu (Looks: nove stvari u ovoj posjeti).
func set_dot(tab_id: String, on: bool) -> void:
	for t in _tabs:
		if t.tab_id != tab_id:
			continue
		if t.dot == null:
			if not on:
				return
			t.dot = NotifyDot.attach(t, float(UiShopV2.RADIUS_BUTTON))
		t.dot.set_on(on)


func is_dot_on(tab_id: String) -> bool:
	for t in _tabs:
		if t.tab_id == tab_id:
			return t.dot != null and t.dot.visible
	return false


func set_active(tab_id: String, animated: bool = true) -> void:
	active = tab_id
	if _thumb_tween != null and _thumb_tween.is_valid():
		_thumb_tween.kill()
	var goal := _x_for(tab_id)
	if not animated or not is_inside_tree():
		_set_thumb(goal)
		return
	_thumb_tween = create_tween()
	_thumb_tween.tween_method(_set_thumb, _thumb_x, goal, UiMotion.dur(UiShopV2.T_TAB)).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)


func _on_tab(tab_id: String) -> void:
	tab_selected.emit(tab_id)


func _x_for(tab_id: String) -> float:
	var shown := tabs
	var n := shown.size()
	return float(UiShopV2.tab_x0(n) + maxi(0, shown.find(tab_id)) * UiShopV2.tab_step(n))


func _set_thumb(x: float) -> void:
	_thumb_x = x
	queue_redraw()


func _draw() -> void:
	var h := float(UiShopV2.AWNING_H)
	for pass_i in 3:
		for i in STRIPES:
			var x := float(i * UiShopV2.AWNING_STRIPE_W)
			match pass_i:
				0:
					_stripe(Rect2(x - 4.0, 6.0, 68.0, h + 4.0), 34.0, AWNING_SHADOW)
				1:
					_stripe(Rect2(x - 4.0, 0.0, 68.0, h + 4.0), 34.0, UiShopV2.INK)
				2:
					_stripe(
						Rect2(x, 0.0, float(UiShopV2.AWNING_STRIPE_W), h), 30.0,
						UiShopV2.AWNING_B if i % 2 else UiShopV2.AWNING_A
					)
	# Pozadina samo za tabove koji se vide (v1 bez kupovina: 3).
	var tab_size := Vector2(UiShopV2.tab_w(tabs.size()), UiShopV2.TAB_H)
	for tab_id in tabs:
		draw_style_box(UiShopV2.tab_style(false), Rect2(Vector2(_x_for(tab_id), UiShopV2.TAB_Y), tab_size))
	var thumb := Rect2(Vector2(_thumb_x, UiShopV2.TAB_Y), tab_size)
	draw_style_box(UiShopV2.box(Color(UiShopV2.SHADOW_CARD, 0.24), UiShopV2.RADIUS_BUTTON), Rect2(thumb.position + Vector2(0, 6), thumb.size))
	draw_style_box(UiShopV2.box(UiShopV2.TAB_ACTIVE, UiShopV2.RADIUS_BUTTON, 4), thumb)


## Pruga s ravnim vrhom i polukružnim dnom (CSS border-radius 0 0 r r).
func _stripe(r: Rect2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y)])
	var cy := r.end.y - rad
	for k in 13:
		var a := PI * float(k) / 12.0
		pts.append(Vector2(r.position.x + r.size.x * 0.5 + cos(a) * r.size.x * 0.5, cy + sin(a) * rad))
	draw_colored_polygon(pts, col)


## Tab: samo labela i dodir — pozadinu i klizač crta ShopTabBar.
class ShopTabButton:
	extends HubPressable

	var tab_id: String = ""
	var label: String = ""
	## Build 24: tačka „novo" (ShopTabBar.set_dot); null dok nije potrebna.
	var dot: NotifyDot = null

	func _init() -> void:
		tap_sfx = "ui_tab"

	func _draw() -> void:
		var w := UiHomeV3.text_w(900, 44, label)
		UiHomeV3.draw_text(self, 900, 44, label, Vector2((size.x - w) * 0.5, (size.y - 44.0) * 0.5), UiShopV2.INK)

	## Pritisak: scale 0,97 (CSS style-active) oko centra.
	func _apply_state() -> void:
		pivot_offset = size * 0.5
		scale = Vector2.ONE * (0.97 if is_pressing() else 1.0)
