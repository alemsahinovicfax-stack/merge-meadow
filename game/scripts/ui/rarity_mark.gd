class_name RarityMark
extends Control

## Build 24 · K10 — znak rijetkosti kao čvor, za okvire rijetkosti koji su StyleBox (PanelContainer,
## Panel): korpa na polju (`attach`: gornji lijevi ugao hosta, uvučeno `UiPalette.RARITY_MARK_INSET`)
## i Journal red (`inline`: u redu imena, ispred imena — ugao reda bi pokrio prvo slovo).
## Prekidač Settings → Gameplay „Rarity shapes“ ugasi crtanje (grupa UiPalette.RARITY_MARK_GROUP →
## queue_redraw); inline znak tada ne zauzima ni mjesto.

var rarity: int = 1:
	set(value):
		if rarity != value:
			rarity = value
			queue_redraw()
var mark_size: float = UiPalette.RARITY_MARK_SIZE
## < 0: znak u uglu hosta (`attach`). >= 0: znak u Containeru, s ovoliko razmaka desno (`inline`).
var inline_gap: float = -1.0
var _inline_on: bool = true


func _init() -> void:
	name = "RarityMark"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(UiPalette.RARITY_MARK_GROUP)


## Znak na hostu (zadnje dijete — crta se preko njega). Prati veličinu hosta; u Containeru se
## vrati na svoje mjesto poslije svakog slaganja djece (kao NotifyDot.attach).
static func attach(host: Control, p_rarity: int, p_size: float = UiPalette.RARITY_MARK_SIZE) -> RarityMark:
	var m := RarityMark.new()
	m.rarity = p_rarity
	m.mark_size = p_size
	host.add_child(m)
	var refit := func() -> void:
		m.place()
	refit.call()
	if host is Container:
		(host as Container).sort_children.connect(refit)
	return m


## Znak kao dijete Containera (npr. ispred imena u HBoxu). Mjesto zauzima samo dok je prekidač uključen.
static func inline(p_rarity: int, p_size: float = UiPalette.RARITY_MARK_SIZE, gap: float = 12.0) -> RarityMark:
	var m := RarityMark.new()
	m.rarity = p_rarity
	m.mark_size = p_size
	m.inline_gap = gap
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m._inline_on = UiPalette.rarity_shapes
	return m


func _get_minimum_size() -> Vector2:
	if inline_gap < 0.0 or not _inline_on:
		return Vector2.ZERO
	return Vector2(mark_size + 2.0 + inline_gap, mark_size + 2.0)


func place() -> void:
	var side := mark_size + UiPalette.RARITY_MARK_BORDER * 2.0 + 2.0
	size = Vector2(side, side)
	position = Vector2.ONE * (UiPalette.RARITY_MARK_INSET + mark_size * 0.5) - size * 0.5


## Testovi / smoke: znak se trenutno vidi (prekidač uključen i čvor vidljiv).
func is_shown() -> bool:
	return UiPalette.rarity_shapes and is_visible_in_tree()


func _draw() -> void:
	if inline_gap >= 0.0:
		# Prekidač promijenjen (grupa je pozvala queue_redraw): znak oslobodi ili uzme mjesto.
		if _inline_on != UiPalette.rarity_shapes:
			_inline_on = UiPalette.rarity_shapes
			update_minimum_size()
		UiPalette.draw_rarity_mark(self, Vector2(mark_size * 0.5 + 1.0, size.y * 0.5), rarity, mark_size)
		return
	UiPalette.draw_rarity_mark(self, size * 0.5, rarity, mark_size)
