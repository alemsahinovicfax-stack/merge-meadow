class_name CampStashChip
extends PanelContainer

## Seeds / Flowers chip (design_handoff_camp_v2 · CampChip). Jedan za oba:
## "seed" = T1 iz vrece (krug), "flower" = T3 iz stasha (zaobljen kvadrat). FIX-TEL-8d: raritet
## je samo boja (podloga chipa + okvir arta iz UiPalette), bez zvjezdica.
## Tap bira tip za Trade; povlacenje skrola listu.

signal chip_pressed(type_id: String)

const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")
## Najmanji font labele badgea „Kept · N / M" (FIX-TEL-9e, veliki brojevi).
const BADGE_MIN_PX := 28

var _kind: String = "seed"
var _type_id: String = ""
var _count: int = 0
var _display_name: String = ""
var _rarity: int = 1
var _price: int = 1
var _state: String = UiCamp.CHIP_IDLE
var _selected: bool = false
var _pressing: bool = false
var _drag_dist: float = 0.0
var _scroll: ScrollContainer

var _reserved: bool = false
var _have: int = 0
var _need: int = 0
var _season_id: String = ""
var _at_floor: bool = false
var _boost_reserve: bool = false

var _art: CampArtFrame
var _name_label: Label
var _merge_mark: PanelContainer
var _merge_icon: TextureRect
var _badge: PanelContainer
var _badge_icon: TextureRect
var _badge_label: Label
var _count_icon: TextureRect
var _count_label: Label
var _price_label: Label
var _count_pill: PanelContainer
var _price_pill: PanelContainer
var _mark: Panel
## Build 21 (P10): čip u sekciji Not recommended to sell — red cilja („for Frost Orchard")
## umjesto pilula broja i cijene (broj je u bedžu, cijena u Trade baru kad se izabere).
var _kept_mode: bool = false
var _target: String = ""
var _pill_row: HBoxContainer
var _target_label: Label
var _flash: Panel
var _jump_tween: Tween
## Koliko je skokova odsvirano (test: provjera bez oslanjanja na tempo frejmova).
var jump_count: int = 0
## Stanje + rijetkost za koje su theme overrideovi zadnji put postavljeni.
var _styled_key: String = ""
var _merge_styled: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ensure_children()
	_apply_all()


func setup(kind: String, type_id: String, count: int, display_name: String, rarity: int, price: int) -> void:
	_kind = kind
	_type_id = type_id
	_count = count
	_display_name = display_name
	_rarity = clampi(rarity, 1, 3)
	_price = price
	_ensure_children()
	_apply_all()


func get_type_id() -> String:
	return _type_id


func get_kind() -> String:
	return _kind


func get_count() -> int:
	return _count


func get_state() -> String:
	return _state


func is_selected() -> bool:
	return _selected


func is_reserved() -> bool:
	return _reserved


func is_kept_chip() -> bool:
	return _kept_mode


func get_target_text() -> String:
	return _target_label.text if _target_label != null and _kept_mode else ""


## Sekcija Not recommended to sell: `target` = ko čuva (sezona, boost ili „Boosts").
func set_kept(on: bool, target: String = "") -> void:
	_kept_mode = on
	_target = target
	_ensure_children()
	_apply_kept()


func _apply_kept() -> void:
	if _pill_row == null:
		return
	_pill_row.visible = not _kept_mode
	_target_label.visible = _kept_mode
	_target_label.text = UiCamp.S_TARGET % _target if _kept_mode else ""


## Skok izbora (rezerva → višak): 1 → 1,06 → 1 i bijeli bljesak, 0,24 s. Reduce motion: ništa.
func play_jump() -> void:
	if not is_inside_tree() or not UiMotion.fx():
		return
	_ensure_children()
	if _jump_tween:
		_jump_tween.kill()
	jump_count += 1
	pivot_offset = size * 0.5
	_flash.visible = true
	_flash.modulate.a = UiCamp.JUMP_FLASH
	_jump_tween = create_tween()
	_jump_tween.set_parallel(true)
	_jump_tween.tween_method(func(u: float) -> void:
		scale = Vector2.ONE * (1.0 + (UiCamp.JUMP_SCALE - 1.0) * sin(PI * u))
	, 0.0, 1.0, UiCamp.T_JUMP).set_trans(Tween.TRANS_SINE)
	_jump_tween.tween_property(_flash, "modulate:a", 0.0, UiCamp.T_JUMP) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_jump_tween.chain().tween_callback(func() -> void:
		scale = Vector2.ONE
		_flash.visible = false
	)


func is_jumping() -> bool:
	return _jump_tween != null and _jump_tween.is_running()


func get_badge_text() -> String:
	return _badge_label.text if _badge_label and _reserved else ""


## Lagani update za hold-trade — bez ponovnog crtanja arta.
## FIX-TEL-2 (2026-11-12): trejd zove set_count na SVIM chipovima (10 puta u sekundi dok se
## drži). Isti broj = ništa; novi broj = samo labela. Stil i oznaka se diraju tek kad se stanje
## stvarno promijeni (ranije: theme override na svakom chipu po trejdu = ~40 ms po trejdu).
func set_count(count: int) -> void:
	if count == _count and _count_label != null and _count_label.text == str(count):
		return
	var was_mergeable := _kind == "seed" and UiCamp.is_mergeable(_count)
	_count = count
	if _count_label:
		_count_label.text = str(count)
	var now_mergeable := _kind == "seed" and UiCamp.is_mergeable(_count)
	if was_mergeable != now_mergeable:
		_apply_merge_mark(true)
	_apply_style()


func set_selected(on: bool, _animate: bool = false) -> void:
	if _selected == on:
		return
	_selected = on
	_apply_style()


## Rezervisano T3 cvijece: za sljedecu besplatnu sezonu i / ili sljedeci level boostova (FIX-TEL-9e).
## `boost` = cuva ga samo boost — badge u tintu sezone sheeta (`season_id` je tada sezona sheeta).
func set_reserved(on: bool, have: int = 0, need: int = 0, season_id: String = "", at_floor: bool = false, boost: bool = false) -> void:
	_reserved = on
	_have = have
	_need = need
	_season_id = season_id
	_at_floor = at_floor and on
	_boost_reserve = boost and on
	_ensure_children()
	_apply_badge()


func _ensure_children() -> void:
	if _art != null:
		return
	var row := HBoxContainer.new()
	row.name = "ChipRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiCamp.CHIP_PAD)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)

	_art = CampArtFrame.new()
	_art.name = "ArtFrame"
	_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_art)

	var body := VBoxContainer.new()
	body.name = "ChipBody"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size.x = UiCamp.CHIP_BODY_W
	body.add_theme_constant_override("separation", 8)
	row.add_child(body)

	var name_block := VBoxContainer.new()
	name_block.name = "NameBlock"
	name_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_block.add_theme_constant_override("separation", 4)
	body.add_child(name_block)

	_name_label = Label.new()
	_name_label.name = "ChipName"
	_name_label.clip_text = true
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.custom_minimum_size = Vector2(1, 0)
	name_block.add_child(_name_label)

	# Red ispod imena nosi samo oznaku „mergeable" (desno); raritet je boja chipa.
	var pips_row := HBoxContainer.new()
	pips_row.name = "PipsRow"
	pips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips_row.add_theme_constant_override("separation", 8)
	pips_row.custom_minimum_size.y = UiCamp.MERGE_MARK.y
	name_block.add_child(pips_row)
	var pips_gap := Control.new()
	pips_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pips_row.add_child(pips_gap)
	_merge_mark = PanelContainer.new()
	_merge_mark.name = "MergeableMark"
	_merge_mark.visible = false
	_merge_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_merge_mark.custom_minimum_size = UiCamp.MERGE_MARK
	_merge_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips_row.add_child(_merge_mark)
	_merge_icon = _make_icon(UiCamp.MERGE_MARK_ICON)
	_merge_icon.texture = UiAssets.get_camp_icon("icon_mergeable")
	_merge_mark.add_child(_merge_icon)

	_badge = PanelContainer.new()
	_badge.name = "ReservedBadge"
	_badge.visible = false
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.custom_minimum_size = Vector2(0, UiCamp.BADGE_H)
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# Badge stoji ispod imena — rezervisan chip je i dalje 176 px visok.
	name_block.add_child(_badge)
	var badge_row := HBoxContainer.new()
	badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_row.add_theme_constant_override("separation", 10)
	_badge.add_child(badge_row)
	_badge_icon = _make_icon(UiCamp.BADGE_ICON)
	badge_row.add_child(_badge_icon)
	_badge_label = Label.new()
	_badge_label.name = "BadgeLabel"
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_badge_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_badge_label.clip_text = true
	_badge_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_badge_label.custom_minimum_size = Vector2(1, 0)
	badge_row.add_child(_badge_label)

	var pill_row := HBoxContainer.new()
	pill_row.name = "PillRow"
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.add_theme_constant_override("separation", UiCamp.PILL_GAP)
	body.add_child(pill_row)
	_pill_row = pill_row
	_target_label = Label.new()
	_target_label.name = "TargetLabel"
	_target_label.visible = false
	_target_label.clip_text = true
	_target_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_target_label.custom_minimum_size = Vector2(1, UiCamp.PILL_H)
	_target_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiCamp.style_label(_target_label, UiCamp.FONT_TARGET, UiCamp.SUB_INK, UiCamp.HEAVY)
	body.add_child(_target_label)

	_count_pill = PanelContainer.new()
	_count_pill.name = "CountPill"
	_count_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count_pill.custom_minimum_size = Vector2(0, UiCamp.PILL_H)
	_count_pill.add_theme_stylebox_override("panel", UiCamp.count_pill_style())
	pill_row.add_child(_count_pill)
	var count_row := HBoxContainer.new()
	count_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_row.add_theme_constant_override("separation", 10)
	_count_pill.add_child(count_row)
	_count_icon = _make_icon(UiCamp.PILL_ICON)
	count_row.add_child(_count_icon)
	_count_label = Label.new()
	_count_label.name = "CountLabel"
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_row.add_child(_count_label)

	_price_pill = PanelContainer.new()
	_price_pill.name = "PricePill"
	_price_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_pill.custom_minimum_size = Vector2(0, UiCamp.PILL_H)
	_price_pill.add_theme_stylebox_override("panel", UiCamp.price_pill_style())
	pill_row.add_child(_price_pill)
	var price_row := HBoxContainer.new()
	price_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_row.add_theme_constant_override("separation", 8)
	_price_pill.add_child(price_row)
	var coin := _make_icon(UiCamp.PRICE_COIN)
	coin.texture = UiAssets.get_chrome_icon("icon_coin")
	price_row.add_child(coin)
	_price_label = Label.new()
	_price_label.name = "PriceLabel"
	_price_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_row.add_child(_price_label)

	_mark = Panel.new()
	_mark.name = "SelectMark"
	_mark.visible = false
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.add_theme_stylebox_override("panel", UiCamp.select_mark_style())
	add_child(_mark)
	_flash = Panel.new()
	_flash.name = "JumpFlash"
	_flash.visible = false
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color.WHITE
	fs.set_corner_radius_all(UiPalette.CORNER_RADIUS_PANEL)
	_flash.add_theme_stylebox_override("panel", fs)
	add_child(_flash)


func _make_icon(side: float) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(side, side)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _apply_all() -> void:
	if _art == null:
		return
	var seed := _kind == "seed"
	_art.configure_frame(
		UiCamp.CHIP_ART_FRAME, UiCamp.CHIP_ART_FRAME_RADIUS, 3, 0.0, 20, 2,
		UiCamp.CHIP_ART_SEED if seed else UiCamp.CHIP_ART_FLOWER
	)
	_art.set_art(seed, _type_id, 1 if seed else 3, _rarity)
	_name_label.text = _display_name
	_count_label.text = str(_count)
	_price_label.text = str(_price)
	_count_icon.texture = (
		UiAssets.get_chrome_icon("icon_seed") if seed else UiAssets.get_chrome_icon("icon_flower")
	)
	UiCamp.style_label(_price_label, UiCamp.FONT_PRICE, UiCamp.INK)
	_apply_kept()
	_apply_badge()
	_apply_merge_mark(false)
	_apply_style()


## Rezervisan chip: badge stoji ispod imena (umjesto reda s oznakom „mergeable"),
## pa kartica ostaje 176 px kao i svaka druga.
func _apply_badge() -> void:
	if _badge == null:
		return
	_badge.visible = _reserved
	(_merge_mark.get_parent() as Control).visible = not _reserved
	if _merge_mark and _reserved:
		_merge_mark.visible = false
	custom_minimum_size = Vector2(0, UiCamp.CHIP_H_RESERVED if _reserved else UiCamp.CHIP_SIZE.y)
	if not _reserved:
		return
	_badge.add_theme_stylebox_override("panel", UiCamp.reserved_badge_style(_season_id, _at_floor, _boost_reserve))
	_badge_icon.texture = UiAssets.get_camp_icon("icon_hold_stop" if _at_floor else "icon_reserved")
	_badge_label.text = UiCamp.reserved_badge_text(_have, _need, _at_floor)
	_fit_badge_label()


## FIX-TEL-9e: labela badgea je imala min. širinu 1 px u badgeu koji se skuplja (SHRINK_BEGIN) —
## vidio se samo katanac, bez „Kept · 6 / 40". Širina = tekst; font pada 34 → 28 dok ne stane u
## tijelo chipa (katanac + razmak + padding badgea).
func _fit_badge_label() -> void:
	var room := float(UiCamp.CHIP_BODY_W) - UiCamp.BADGE_ICON - 10.0 - 32.0
	var px := UiCamp.FONT_BADGE
	var w := 0.0
	while true:
		w = UiCamp.tight_font(px).get_string_size(_badge_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if w <= room or px <= BADGE_MIN_PX:
			break
		px -= 2
	UiCamp.style_label(_badge_label, px, UiCamp.DARK_INK)
	_badge_label.custom_minimum_size.x = ceilf(minf(w, room)) + 2.0


func get_badge_label_width() -> float:
	return _badge_label.size.x if _badge_label != null and _reserved else 0.0


func _apply_merge_mark(animate: bool) -> void:
	if _merge_mark == null:
		return
	var show := _kind == "seed" and not _reserved and UiCamp.is_mergeable(_count)
	if not _merge_styled:
		_merge_styled = true
		_merge_mark.add_theme_stylebox_override("panel", UiCamp.merge_mark_style(false))  # chip je uvijek mint; amber disk samo u liniji ispod Tradea
	if show == _merge_mark.visible and not animate:
		return
	_merge_mark.visible = show
	if not show or not animate or not is_inside_tree():
		_merge_mark.scale = Vector2.ONE
		return
	_merge_mark.pivot_offset = UiCamp.MERGE_MARK * 0.5
	_merge_mark.scale = Vector2.ONE * UiMotion.from_scale(0.6)
	var tw := create_tween()
	tw.tween_property(_merge_mark, "scale", Vector2.ONE, UiCamp.T_MERGE_MARK) \
		.set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)


func _apply_style() -> void:
	if _art == null:
		return
	if _count < 1:
		_state = UiCamp.CHIP_DISABLED
	elif _selected:
		_state = UiCamp.CHIP_SELECTED
	elif _pressing:
		_state = UiCamp.CHIP_PRESSED
	else:
		_state = UiCamp.CHIP_IDLE
	var key := "%s|%d" % [_state, _rarity]
	if key == _styled_key:
		return
	_styled_key = key
	add_theme_stylebox_override("panel", UiCamp.chip_style(_state, _rarity, 0.0))
	var ink := UiCamp.chip_ink(_state)
	UiCamp.style_label(_name_label, UiCamp.FONT_CHIP_NAME, ink, UiCamp.HEAVY, 1.05)
	UiCamp.style_label(_count_label, UiCamp.FONT_COUNT, ink)
	_mark.visible = _state == UiCamp.CHIP_SELECTED or _state == UiCamp.CHIP_PRESSED
	_mark.position = Vector2.ZERO
	queue_sort()


## FIX-TEL-9d: boost traži ovaj cvijet, a nema ga dovoljno — roza prsten (blinka 3×, pa ostaje)
## + shake. Reduce motion: samo upaljen prsten.
func play_attention() -> void:
	_ensure_children()
	CampMissingFx.ensure_ring(self, UiPalette.CORNER_RADIUS_PANEL)
	queue_sort()
	CampMissingFx.blink_in(CampMissingFx.ring_of(self))
	CampMissingFx.shake(self)


func stop_attention(animated: bool = false) -> void:
	CampMissingFx.stop_shake(self)
	CampMissingFx.fade_out(CampMissingFx.ring_of(self), animated)


func has_attention() -> bool:
	return CampMissingFx.has_ring(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN and _mark != null:
		# SelectMark ide preko cijelog chipa (inset 0), ne samo sadrzaja.
		fit_child_in_rect(_mark, Rect2(Vector2.ZERO, size))
		if _flash != null:
			fit_child_in_rect(_flash, Rect2(Vector2.ZERO, size))
		var ring := get_node_or_null(CampMissingFx.RING_NAME) as Control
		if ring != null:
			fit_child_in_rect(ring, Rect2(Vector2.ZERO, size))


func _get_scroll() -> ScrollContainer:
	if _scroll == null or not is_instance_valid(_scroll):
		_scroll = DRAG_SCROLL.find_scroll(self)
	return _scroll


func _gui_input(event: InputEvent) -> void:
	if _count < 1:
		return
	var dy := DRAG_SCROLL.drag_delta(event)
	if not is_zero_approx(dy):
		_drag_dist += absf(dy)
		if _drag_dist >= DRAG_SCROLL.TAP_SLOP and _pressing:
			_pressing = false
			_apply_style()
		DRAG_SCROLL.apply(_get_scroll(), dy)
		accept_event()
		return
	var down := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# Telefon: emulirani miš prati svaki dodir — pritisak ide samo kroz touch.
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			accept_event()
			return
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		down = mb.pressed
	elif event is InputEventScreenTouch:
		down = (event as InputEventScreenTouch).pressed
	else:
		return
	if down:
		_pressing = true
		_drag_dist = 0.0
		# Odmah na pritisak — ne ceka otpustanje ni tween.
		Sfx.play("seed_pick")
		chip_pressed.emit(_type_id)
		_apply_style()
	else:
		_pressing = false
		_apply_style()
	accept_event()
