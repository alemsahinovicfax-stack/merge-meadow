class_name CampSectionHeader
extends PanelContainer

## Build 21 (P10 / 10b): zaglavlje sekcije u listi Campa — puna širina liste, skrola s čipovima.
## Tri vrste (UiCamp.HEAD_*): „extra" = Recommended to sell (mint, novčić, dugme Sell all extra),
## „kept" = Not recommended to sell (tinta sezone, katanac), „seeds" = Not recommended to sell
## na tabu Seeds (krem, oznaka mergeable). Ravna boja, rub 2, bez sjene (ne liči na čip ni dugme).

signal sell_all_pressed

var kind: String = UiCamp.HEAD_EXTRA
var _built: bool = false
var _style_key: String = ""
var _disc: PanelContainer
var _disc_icon: TextureRect
var _title: Label
var _sub: Label
var _button: CampButton
var _coins: int = 0


func _init(p_kind: String = UiCamp.HEAD_EXTRA) -> void:
	kind = p_kind
	name = "Head_%s" % p_kind
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, UiCamp.HEAD_MIN_H)


func _ready() -> void:
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	set_tint("", false)
	var row := HBoxContainer.new()
	row.name = "HeadRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiCamp.HEAD_GAP)
	add_child(row)
	_disc = PanelContainer.new()
	_disc.name = "HeadDisc"
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disc.custom_minimum_size = Vector2(UiCamp.HEAD_DISC, UiCamp.HEAD_DISC)
	_disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_disc.add_theme_stylebox_override("panel", UiCamp.head_disc_style(kind))
	row.add_child(_disc)
	_disc_icon = TextureRect.new()
	_disc_icon.name = "HeadIcon"
	_disc_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disc_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_disc_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_disc_icon.custom_minimum_size = Vector2(UiCamp.HEAD_DISC_ICON, UiCamp.HEAD_DISC_ICON)
	_disc_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_disc_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_disc_icon.texture = _icon_texture()
	_disc.add_child(_disc_icon)
	var col := VBoxContainer.new()
	col.name = "HeadText"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", UiCamp.HEAD_TEXT_GAP)
	row.add_child(col)
	_title = Label.new()
	_title.name = "HeadTitle"
	_title.text = UiCamp.S_EXTRA_TITLE if kind == UiCamp.HEAD_EXTRA else UiCamp.S_KEPT_TITLE
	UiCamp.style_label(_title, UiCamp.FONT_HEAD_TITLE, UiCamp.INK, UiCamp.HEAVY, 1.05)
	col.add_child(_title)
	_sub = Label.new()
	_sub.name = "HeadSub"
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.custom_minimum_size = Vector2(1, 0)
	match kind:
		UiCamp.HEAD_EXTRA:
			_sub.text = UiCamp.S_EXTRA_SUB
		UiCamp.HEAD_KEPT:
			_sub.text = UiCamp.S_KEPT_SUB
		_:
			_sub.text = UiCamp.S_SEEDS_SUB
	UiCamp.style_label(_sub, UiCamp.FONT_HEAD_SUB, UiCamp.SUB_INK, UiCamp.SEMI, 1.1)
	col.add_child(_sub)
	if kind != UiCamp.HEAD_EXTRA:
		return
	_button = CampButton.new()
	_button.name = "SellAllButton"
	_button.custom_minimum_size = UiCamp.SELL_ALL_BTN
	_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_button.tap_sfx = "ui_tab"
	row.add_child(_button)
	_button.set_styles(UiCamp.sell_all_style(false), UiCamp.sell_all_style(true))
	_button.set_fonts(UiCamp.FONT_SELL_ALL, UiCamp.FONT_SELL_ALL_SUB)
	_button.set_ink(UiCamp.INK)
	_button.clicked.connect(func() -> void: sell_all_pressed.emit())
	_apply_button()


func _icon_texture() -> Texture2D:
	match kind:
		UiCamp.HEAD_EXTRA:
			return UiAssets.get_chrome_icon("icon_coin")
		UiCamp.HEAD_KEPT:
			return UiAssets.get_camp_icon("icon_reserved")
	return UiAssets.get_camp_icon("icon_mergeable")


## Rezerva: tinta sezone koja čuva cvijeće (boost = sezona tog boosta).
func set_tint(season_id: String, boost: bool) -> void:
	var key := "%s|%s|%s" % [kind, season_id, boost]
	if key == _style_key:
		return
	_style_key = key
	add_theme_stylebox_override("panel", UiCamp.head_style(kind, season_id, boost))


## Zbir za Sell all extra; 0 = dugme se ne crta (prazno stanje ima svoj red ispod zaglavlja).
func set_coins(coins: int) -> void:
	_coins = maxi(coins, 0)
	_apply_button()


func _apply_button() -> void:
	if _button == null:
		return
	_button.visible = _coins > 0
	_button.set_text(UiCamp.S_SELL_ALL, UiCamp.S_SELL_ALL_COINS % UiChrome.format_count(_coins))
	_button.set_sub_icon(UiAssets.get_chrome_icon("icon_coin"), UiCamp.SELL_ALL_COIN)


func get_title() -> String:
	return _title.text if _title else ""


func get_sub() -> String:
	return _sub.text if _sub else ""


func sell_all_button() -> CampButton:
	return _button


func is_sell_all_visible() -> bool:
	return _button != null and _button.visible


func get_sell_all_sub() -> String:
	return _button.get_sub() if _button != null else ""
