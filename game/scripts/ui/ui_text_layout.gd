class_name UiTextLayout
extends RefCounted

const TYPO := preload("res://scripts/ui/ui_typography.gd")
const READABILITY := preload("res://scripts/ui/ui_readability.gd")
const UI_PALETTE := preload("res://scripts/visual/ui_palette.gd")
const UI_CHROME := preload("res://scripts/visual/ui_chrome.gd")


## Jednoredni tekst koji ne stane dobije „…" — nikad clip_text. Godot 4 Labelu s overrunom već
## daje min. širinu 1 (raspored isti kao s clip_text), a clip_text reže crtež na rect Labela: s
## tijesnim fontovima (UiCamp.tight_font, UiStage.font, UiPopups.font — negativan spacing_top /
## bottom) to odsiječe repove g j p q y i kvačice velikih slova (build 22 P12, greske-katalog).
static func ellipsize(label: Label, overrun: TextServer.OverrunBehavior = TextServer.OVERRUN_TRIM_ELLIPSIS) -> void:
	if label == null:
		return
	label.clip_text = false
	label.text_overrun_behavior = overrun


static func ink(label: Label) -> void:
	if label == null:
		return
	label.add_theme_color_override("font_color", UI_PALETTE.UI_TEXT)


static func _apply_scroll_wrap(label: Label, font_px: int) -> void:
	label.add_theme_font_size_override("font_size", font_px)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ink(label)


static func screen_title(label: Label) -> void:
	label.add_theme_font_size_override("font_size", TYPO.SCREEN_TITLE)
	ellipsize(label)


static func section_title(label: Label) -> void:
	label.add_theme_font_size_override("font_size", TYPO.SECTION_TITLE)
	ellipsize(label)
	ink(label)


static func section_title_scroll(label: Label) -> void:
	_apply_scroll_wrap(label, TYPO.SECTION_TITLE)


static func card_title(label: Label) -> void:
	label.add_theme_font_size_override("font_size", TYPO.CARD_TITLE)
	ellipsize(label)
	ink(label)


static func card_title_scroll(label: Label) -> void:
	_apply_scroll_wrap(label, TYPO.CARD_TITLE)


static func body_label(label: Label) -> void:
	_apply_scroll_wrap(label, TYPO.BODY)


static func body_label_scroll(label: Label) -> void:
	_apply_scroll_wrap(label, TYPO.BODY)


static func caption_label(label: Label) -> void:
	_apply_scroll_wrap(label, TYPO.CAPTION)


static func caption_label_scroll(label: Label) -> void:
	_apply_scroll_wrap(label, TYPO.CAPTION)


static func header_label(label: Label, max_lines: int = 2) -> void:
	label.add_theme_font_size_override("font_size", TYPO.SECTION_TITLE)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ink(label)
	if max_lines > 0:
		label.max_lines_visible = max_lines


static func stat_label(label: Label) -> void:
	label.add_theme_font_size_override("font_size", TYPO.STAT_NUMBER)
	ellipsize(label)
	# Stats live on dark top bars — keep light ink.
	label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88, 1.0))


static func header_chip_count(label: Label) -> void:
	## Hub chrome chip — 48 px heavy, krem ink na tamnom wellu, desno poravnat; bez clip/ellipsis.
	if label == null:
		return
	label.add_theme_font_size_override("font_size", UI_CHROME.NUMBER_FONT_SIZE)
	label.add_theme_font_override("font", UI_CHROME.heavy_font(UI_CHROME.EMBOLDEN_800))
	label.add_theme_color_override("font_color", UI_CHROME.NUMBER_INK)
	label.clip_text = false
	label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


static func body_label_readable(label: Label) -> void:
	_apply_scroll_wrap(label, READABILITY.font(TYPO.BODY))


static func card_title_scroll_readable(label: Label) -> void:
	_apply_scroll_wrap(label, READABILITY.font(TYPO.CARD_TITLE))


static func caption_label_scroll_readable(label: Label) -> void:
	_apply_scroll_wrap(label, READABILITY.font(TYPO.CAPTION))
