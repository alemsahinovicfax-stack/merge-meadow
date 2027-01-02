extends Control

const TEXT_LAYOUT := preload("res://scripts/ui/ui_text_layout.gd")
const HomeBasketPickerIcon := preload("res://scripts/ui/home_basket_picker_icon.gd")
## Preload (ne class_name): nova skripta nije u kešu klasa dok editor ne uradi import.
const UpgradeCardScript := preload("res://scripts/ui/popup/upgrade_card.gd")
const UpgradePriceButtonScript := preload("res://scripts/ui/popup/upgrade_price_button.gd")
## Build 23 · G1 Daily Goals: pločica „Goals" i sadržaj modala (preload, bez class_name).
const FieldGoalsButtonScript := preload("res://scripts/ui/field_goals_button.gd")
const DailyGoalsPanelScript := preload("res://scripts/ui/daily_goals_panel.gd")

const BLOCK_HUB_SWIPE_GROUP := "block_hub_swipe"
const SHEET_PAD := Vector4(24, 24, 24, 28)   # lijevo, gore, desno, dolje (design_handoff_popups)
## Zaključan Endless (do pređenog levela 15 sezone): krem dugme s prstenom napretka + toast
## (design_handoff_leveli_endless · B1). Toast na y 1310 stranice, drži 1,6 s.
const ENDLESS_TOAST_Y := 1310.0
const ENDLESS_TOAST_HOLD := 1.6
## Build 22 P7 (izmjena 10): poruke na polju (toast zaključanog Endlessa, „Endless unlocked!",
## toast Ormara) crtaju se IZNAD Pipa. FieldOverlay je z 6, a Pip u polju z 20 + dijelovi rig-a
## do +12 (efektivno ≤ 32) — poruka je bila ispod njegove glave. 6 + 34 = 40: iznad Pipa,
## ispod sheetova (Basket / Upgrades z 45).
const FIELD_MSG_Z := 34
## FIX-TEL-9d · boost bez resursa → Camp: vrijeme i pravila su u BoostMissingRoute (U3b — isti put iz
## Shopa, pregleda i Home Boosts sheeta).
## U3b: priprema pregleda traka počinje kad Boosts sheet uđe (ms poslije otvaranja).
const BOOST_PREWARM_DELAY_MS := 450
## Build 23 · D3: vijenac pune livade — vrh bedža (ime sezone na polju je 36 + 56 px), centar x
## stranice; ulaz čeka da rast cvijeća stane, najviše MEADOW_TROPHY_WAIT s.
const MEADOW_TROPHY_TOP := 104.0
## Integracija build 24: vijenac ide ispod taglinea sezone (§ 8.6) s ovim razmakom.
const MEADOW_TROPHY_TAGLINE_GAP := 10.0
const MEADOW_TROPHY_WAIT := 2.5

enum ChestUiState { LOCKED, READY, OPENING, CLAIMED }

@onready var tutorial_hint_panel: Control = %TutorialHintPanel
@onready var field_overlay: Control = %FieldOverlay
@onready var field_overlay_inner: Control = %FieldOverlayInner
@onready var top_chrome: Control = %TopChrome
@onready var gift_chest: HomeGiftCard = %GiftChest
@onready var field_basket: FieldBasketButton = %BasketButton
## Build 24 · E3: naljepnica „This week“ ispod korpe + oblačić (pravi se u _ready).
var week_sticker: WeeklySeedSticker = null
var _week_bubble: NeedCoinsBubble = null
@onready var upgrades_button: FieldUpgradesButton = %UpgradesButton
@onready var bottom_row: Control = %BottomRow
@onready var upgrades_overlay: Control = %UpgradesOverlay
@onready var upgrades_panel: PanelContainer = %UpgradesPanel
@onready var upgrades_vbox: VBoxContainer = %UpgradesVBox
@onready var upgrades_title: Label = %UpgradesTitle
## U3b krug 8: "x" u zaglavlju Boosts sheeta (boost_sheet_close.gd), isto ime čvora kao prije.
@onready var upgrades_close_button: HubPressable = %UpgradesCloseButton
@onready var seasons_row_button: UiClickButton = %SeasonsRowButton
@onready var endless_play_button: UiClickButton = %EndlessPlayButton
@onready var stage_hint: HomeStageHint = %StageHint
@onready var background: ColorRect = $Background
@onready var basket_picker_overlay: Control = %BasketPickerOverlay
@onready var picker_panel: PanelContainer = %PickerPanel
@onready var picker_subtitle: Label = %PickerSubtitle
@onready var picker_list: GridContainer = %PickerList
@onready var picker_footer: HBoxContainer = %PickerFooter
@onready var picker_clear_button: PopupButton = %PickerClearButton
@onready var picker_close_button: PopupButton = %PickerCloseButton
@onready var season_stage: Control = %SeasonStage

var _chest_ui_state: ChestUiState = ChestUiState.LOCKED
var _transition_blocker: Control
var _basket_locked: bool = false
var _upgrade_flash_kind: String = ""
## FIX-TEL-9d: jedan prelaz u Camp na čekanju (dupli tap na sivo dugme = samo zvuk + shake).
## U3b: stanje drži BoostMissingRoute (jedan prelaz za cijelu igru); ovo ime čita smoke.
var _missing_route_pending: bool:
	get:
		return BoostMissingRoute.is_pending()
## U3b · pregled traka otvoren s Homea (BoostTrackSheet u UpgradesOverlay; gradi se dok je Boosts
## sheet otvoren, kroz _boost_prewarm — jedan komad ≤ 2,5 ms po frejmu).
var _boost_preview: BoostTrackSheet
var _boost_prewarm_on: bool = false
var _boost_prewarm_from_ms: int = 0
## FIX-TEL-8e · kartice boostova (UpgradeCardScript) po vrsti; grade se iz koda u _build_upgrade_cards.
var _upgrade_cards: Dictionary = {}
## FPS b24: labela kojom je donji red polja zadnji put stilizovan ("" = još nije).
var _bottom_row_label: String = ""
var magnet_title: Label
var magnet_button: UpgradePriceButtonScript
var loot_boost_title: Label
var loot_boost_button: UpgradePriceButtonScript
## H3 · poklon (PopupModal „RewardOverlay"), H2 · oblačić na korpi.
var reward_overlay: PopupModal
var _gift_button: PopupButton
var _basket_hint: CoachBubble
var _sheet_drag: Dictionary = {}
## Ormar (design_handoff_wardrobe)
var wardrobe_button: FieldWardrobeButton
var wardrobe_sheet: WardrobeSheet
## Q-04: Ormar se zatvara jer je igrač otišao s Homea (bez zvuka i toasta).
var _wardrobe_quiet: bool = false
var _apply_toast: ApplyToast
## Toast polja / puta (zaključan Endless).
var _field_toast: ApplyToast
## Lice Endless dugmeta (zaključano / otključano / rekord) i oblačić „Endless unlocked!".
var endless_face: EndlessButtonFace
## #18: otvoren izbor Calm / Brisk (null = zatvoren).
var _endless_choice: PopupModal = null
var _unlock_bubble: CoachBubble
## Build 23 · G1 Daily Goals: pločica u TopChrome (ispod Gifta) i modal „Daily goals".
var goals_button: Control
var goals_overlay: PopupModal
var _goals_panel: VBoxContainer
## Build 23 · D3: vijenac pune livade (gore u sredini polja).
var meadow_trophy: MeadowTrophyBadge


func _ready() -> void:
	_build_upgrade_cards()
	_ensure_wardrobe()
	_ensure_goals_button()
	_ensure_meadow_trophy()
	_ensure_transition_blocker()
	if season_stage:
		season_stage.connect("play_run_requested", _start_run)
		season_stage.call("bind_field_chrome", {
			"overlay": field_overlay,
			"inner": field_overlay_inner,
			"top": top_chrome,
			"seasons": seasons_row_button,
			"endless": endless_play_button,
			"hint": tutorial_hint_panel,
		})
	endless_play_button.clicked.connect(_on_endless_play_pressed)
	if seasons_row_button:
		seasons_row_button.clicked.connect(_on_seasons_row_pressed)
	if upgrades_button:
		upgrades_button.clicked.connect(_open_upgrades_sheet)
	if upgrades_close_button:
		upgrades_close_button.clicked.connect(_dismiss_sheet.bind(upgrades_panel, _close_upgrades_sheet))
	if upgrades_overlay:
		var up_dim := upgrades_overlay.get_node_or_null("Dim") as Control
		if up_dim:
			up_dim.gui_input.connect(_on_upgrades_dim_gui_input)
		upgrades_panel.gui_input.connect(_on_sheet_drag.bind(upgrades_panel, _close_upgrades_sheet))
	if gift_chest:
		gift_chest.gui_input.connect(_on_daily_chest_gui_input)
		gift_chest.drop = true
		# Q-12: Home otvoren preko ponoći — pločica se upali kao tačka na Home tabu (hub je provjerava svake 1 s).
		var day_timer := Timer.new()
		day_timer.name = "GiftDayTimer"
		day_timer.wait_time = 1.0
		day_timer.autostart = true
		day_timer.timeout.connect(_check_gift_day)
		add_child(day_timer)
	if season_stage:
		# Build 23 (G3): Pip predao poklon za povratak → prozor „Welcome back!".
		var meadow := season_stage.get_node_or_null("%SeasonField")
		if meadow != null and meadow.has_signal("pip_gift_given"):
			meadow.connect("pip_gift_given", _on_pip_gift_given)
	if picker_clear_button:
		picker_clear_button.clicked.connect(_on_basket_clear_picked)
	if picker_close_button:
		picker_close_button.clicked.connect(_dismiss_sheet.bind(picker_panel, _close_basket_picker))
	if basket_picker_overlay:
		var dim := basket_picker_overlay.get_node_or_null("Dim") as Control
		if dim:
			dim.gui_input.connect(_on_picker_dim_gui_input)
		picker_panel.gui_input.connect(_on_sheet_drag.bind(picker_panel, _close_basket_picker))
	if field_basket:
		field_basket.clicked.connect(_on_basket_pressed)
		_build_week_sticker()
	_setup_typography()
	_setup_safe_area()
	_refresh_menu()
	_refresh_chest_card()
	_refresh_basket_card()


func _setup_typography() -> void:
	_basket_hint = CoachBubble.new()
	_basket_hint.name = "BasketHint"
	tutorial_hint_panel.add_child(_basket_hint)
	_style_sheet(picker_panel, basket_picker_overlay, UiHomeField.SHEET_BASKET_H)
	_style_sheet(upgrades_panel, upgrades_overlay, UiHomeField.SHEET_UPGRADES_H)
	_style_sheet_label(picker_panel.get_node("PickerVBox/PickerTitle") as Label, 900, UiPopups.PLATE_TITLE, UiPopups.OUTLINE)
	_style_boosts_sheet()
	if picker_subtitle:
		_style_sheet_label(picker_subtitle, 800, 32, UiPopups.INK_SOFT)
		picker_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# Prelom bez širine lomi riječ po riječ i rasteže sheet — širina = sadržaj sheeta.
		picker_subtitle.custom_minimum_size.x = 1080.0 - SHEET_PAD.x - SHEET_PAD.z
		picker_subtitle.add_theme_constant_override("line_spacing", 2)
		picker_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	picker_clear_button.configure("secondary", UiPopups.S_BASKET_CLEAR, false, UiPopups.icon("icon_basket"))
	picker_close_button.configure("secondary", UiPopups.S_CLOSE)


## Sheet sistema: krem, rub 4 gore, radius 36, ručka 120 × 12, padding 24 / 24 / 24 / 28.
func _style_sheet(panel: PanelContainer, overlay: Control, h: int) -> void:
	var sb := UiPopups.sheet_panel()
	sb.content_margin_left = SHEET_PAD.x
	sb.content_margin_top = SHEET_PAD.y
	sb.content_margin_right = SHEET_PAD.z
	sb.content_margin_bottom = SHEET_PAD.w
	panel.add_theme_stylebox_override("panel", sb)
	panel.offset_top = -float(h)
	panel.offset_bottom = 0.0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var handle := panel.find_child("SheetHandle", true, false) as Panel
	if handle:
		handle.add_theme_stylebox_override("panel", UiPopups.sheet_handle())
	var dim := overlay.get_node_or_null("Dim") as ColorRect
	if dim:
		dim.color = UiPopups.SCRIM


func _style_sheet_label(label: Label, weight: int, px: int, color: Color) -> void:
	if label == null:
		return
	label.add_theme_font_override("font", UiPopups.font(weight, px))
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)


func _setup_safe_area() -> void:
	pass


func _exit_tree() -> void:
	if field_basket:
		field_basket.stop_attention()


func _refresh_menu() -> void:
	_refresh_tutorial_hint()
	refresh_play_chip()
	_refresh_basket_card()
	_refresh_field_upgrades()
	_refresh_endless_button()
	_refresh_seasons_row_button()
	if season_stage and season_stage.has_method("refresh"):
		season_stage.call("refresh")
	sync_field_backdrop()


## Prva sesija: na biranju sezone oblacic + prsten oko Play (StageHint), u polju
## sezone traka s porukom o korpi.
func _refresh_tutorial_hint() -> void:
	var first := not GameState.tutorial_complete
	var open := GameState.home_season_field_open
	if stage_hint:
		var playable := season_stage != null and season_stage.has_method("shows_play_hint") and bool(season_stage.call("shows_play_hint"))
		stage_hint.visible = first and not open and playable
		var play := get_play_button()
		if play != null and stage_hint.has_method("set_target"):
			stage_hint.set_target(Rect2(play.position, play.size))
	if tutorial_hint_panel:
		var show := first and open
		if show and not tutorial_hint_panel.visible:
			_show_basket_hint(false)
		tutorial_hint_panel.visible = show


## H2 · oblačić s repom desno prema korpi (u HINT_RECT), ikona Arene na mint disku.
func _show_basket_hint(pop: bool) -> void:
	if _basket_hint == null:
		return
	_basket_hint.setup([{
		"text": UiPopups.S_HINT_BASKET, "icon": load(RunProgressRail.FLAG_TEX) as Texture2D, "disc": UiPopups.MINT
	}], "right")
	_basket_hint.max_w = 600.0
	_basket_hint.setup(_basket_hint.rows, "right")
	var basket_c := Vector2(UiHomeField.BASKET_RECT.get_center())
	var tip := Vector2(float(UiHomeField.BASKET_RECT.position.x) - 12.0, basket_c.y) - Vector2(UiHomeField.HINT_RECT.position)
	_basket_hint.point_at(tip, 0.5)
	_basket_hint.visible = true
	if pop:
		_basket_hint.pop_in()


## Home v3: livada (SeasonStage) pokriva stranicu, pa nema tamne pozadine polja;
## chrome polja je u FieldOverlayu koji SeasonStage klipuje na rect kartice.
func sync_field_backdrop() -> void:
	var open := GameState.home_season_field_open
	_apply_mode_layout(open)
	_sync_loadout_to_open_season()
	_refresh_basket_card()
	_refresh_endless_button()
	_refresh_seasons_row_button()
	_refresh_field_upgrades()
	_refresh_meadow_trophy()
	_sync_field_hub_swipe_chrome()
	_show_trail_refund_notice()


func _sync_field_hub_swipe_chrome() -> void:
	var open := GameState.home_season_field_open
	for node in [
		seasons_row_button,
		field_basket,
		gift_chest,
		upgrades_button,
		bottom_row,
		endless_play_button,
		basket_picker_overlay,
		upgrades_overlay,
		wardrobe_button,
		goals_button,
		meadow_trophy,
	]:
		_set_block_hub_swipe(node as Control, open)
	if season_stage:
		var meadow: Control = season_stage.get_node_or_null("%SeasonField") as Control
		_set_block_hub_swipe(meadow, false)


func _set_block_hub_swipe(ctrl: Control, enabled: bool) -> void:
	if ctrl == null:
		return
	if enabled:
		if not ctrl.is_in_group(BLOCK_HUB_SWIPE_GROUP):
			ctrl.add_to_group(BLOCK_HUB_SWIPE_GROUP)
	elif ctrl.is_in_group(BLOCK_HUB_SWIPE_GROUP):
		ctrl.remove_from_group(BLOCK_HUB_SWIPE_GROUP)


func _on_seasons_row_pressed() -> void:
	if season_stage == null:
		return
	# Na putu je lijevo „‹ Field" (isto dugme): nazad na polje, ne na kartice.
	if season_stage.has_method("is_level_path_open") and bool(season_stage.call("is_level_path_open")):
		if not bool(season_stage.call("is_busy")):
			season_stage.call("close_level_path")
		return
	if season_stage.has_method("close_season_field"):
		season_stage.call("close_season_field")


## Level Path · prelaz (SeasonStage): v.x = koliko je chrome polja otišao, v.y = labela
## „Seasons" → „Field" (pretapanje u 0,16 s). Ormar ide s gornjom grupom.
func apply_level_path_chrome(v: Vector2) -> void:
	if wardrobe_button:
		wardrobe_button.modulate.a = 1.0 - v.x
		wardrobe_button.visible = v.x < 1.0 and _wardrobe_allowed()
	if seasons_row_button:
		var want := LevelPathKit.S_BACK if v.y >= 0.5 else "Seasons"
		if seasons_row_button.label_text != want:
			seasons_row_button.label_text = want
		var row := seasons_row_button.get_node_or_null("ContentRow") as Control
		if row:
			row.modulate.a = absf(v.y * 2.0 - 1.0)


## Hub: igrač je otišao s Homea (stranica je već van vida). Otvoren Level Path se gasi —
## povratak na Home pokazuje polje, ne put. Modal Daily goals se zatvori (ne prelazi na drugu stranicu).
func on_meta_page_left() -> void:
	close_daily_goals(false)
	# Q-04: Ormar i sheetovi polja se ne ostavljaju otvoreni iza druge stranice — Shop može obući ili kupiti
	# izgled, a kasnije zatvaranje starog Ormara bi ga skinulo. Zatvaranje Ormara snima izbor (kao Close).
	_close_wardrobe_quietly()
	_close_basket_picker()
	_close_upgrades_sheet()
	if season_stage != null and season_stage.has_method("reset_level_path_for_page_leave"):
		season_stage.call("reset_level_path_for_page_leave")


func on_level_path_transition(_opening: bool) -> void:
	if _transition_blocker:
		_transition_blocker.visible = true
	if field_basket:
		field_basket.stop_attention()
	_close_basket_picker()
	_close_upgrades_sheet()
	_close_wardrobe(false)


func on_level_path_finished(opened: bool) -> void:
	if _transition_blocker:
		_transition_blocker.visible = false
	apply_level_path_chrome(Vector2(1.0, 1.0) if opened else Vector2.ZERO)
	if not opened:
		_refresh_wardrobe_button()


## Endless sezone se otvara kad je level 15 te sezone pređen (balans ciklus 1). Izgled iz
## design_handoff_leveli_endless (B1 / B8): zaključano krem + prsten „9 / 15" + katanac; otvoreno
## lavanda + prstenovi; rekord sezone na pločici ispod. Sadržaj crta EndlessButtonFace.
func _refresh_endless_button() -> void:
	if endless_play_button == null:
		return
	endless_play_button.visible = (
		GameState.tutorial_complete and GameState.home_season_field_open
	)
	_ensure_endless_face()
	var id := _endless_season_id()
	var open := is_endless_unlocked_here()
	if endless_face.is_animating():
		open = false
	var style := UiHomeField.endless_button() if open else UiHomeField.sticker(UiLevels.CREAM, 28)
	endless_play_button.set_panel_styles(style, UiHomeField.pressed_sticker(style))
	endless_play_button.self_modulate.a = 1.0
	var row := endless_play_button.get_node_or_null("ContentRow") as CanvasItem
	if row:
		row.visible = false
	endless_face.apply(open, GameState.endless_progress(id), GameState.endless_best_sec(id))


func _ensure_endless_face() -> void:
	if endless_face != null or endless_play_button == null:
		return
	endless_face = EndlessButtonFace.new()
	endless_play_button.add_child(endless_face)
	endless_face.unlock_bubble_due.connect(_show_unlock_bubble)


## B2 · prvi skok 15 → 16 u sezoni (LevelPathView → SeasonStage): dugme se otključa pred igračem.
func on_endless_unlocked(season_id: String) -> void:
	if endless_play_button == null or season_id != _endless_season_id():
		return
	_ensure_endless_face()
	_refresh_endless_button()
	endless_face.play_unlock(endless_play_button, GameState.endless_best_sec(season_id))
	var t := create_tween()
	t.tween_interval(UiLevels.UNLOCK_DELAY + UiLevels.UNLOCK_BURST.y + 0.05)
	t.tween_callback(_refresh_endless_button)
	Sfx.play("unlock")


## Oblačić „Endless unlocked!" (lavanda disk + prstenovi) iznad dugmeta, drži 2,2 s.
func _show_unlock_bubble() -> void:
	if field_overlay_inner == null or endless_play_button == null:
		return
	if _unlock_bubble == null:
		_unlock_bubble = CoachBubble.new()
		_unlock_bubble.name = "EndlessUnlockBubble"
		_unlock_bubble.z_index = FIELD_MSG_Z
		field_overlay_inner.add_child(_unlock_bubble)
	_unlock_bubble.setup([{
		"text": UiLevels.S_UNLOCKED, "icon": UiLevels.tex("endless/rings.svg"), "disc": UiLevels.LAVENDER
	}], "down")
	var r := endless_play_button.get_global_rect()
	var host := field_overlay_inner.get_global_rect()
	var k := field_overlay_inner.get_global_transform().get_scale().x
	var tip := (Vector2(r.get_center().x, r.position.y - 8.0) - host.position) / maxf(k, 0.001)
	_unlock_bubble.point_at(tip, 0.85, Rect2(24, 0, 1032, 1633))
	_unlock_bubble.visible = true
	_unlock_bubble.pop_in()
	var t := _unlock_bubble.create_tween()
	t.tween_interval(UiLevels.UNLOCK_BUBBLE_HOLD)
	t.tween_property(_unlock_bubble, "modulate:a", 0.0, 0.18)
	t.tween_callback(func() -> void:
		_unlock_bubble.visible = false
		_unlock_bubble.modulate.a = 1.0
	)


func unlock_bubble_text() -> String:
	return _unlock_bubble.text() if _unlock_bubble != null and _unlock_bubble.visible else ""


func is_endless_unlocked_here() -> bool:
	return GameState.is_endless_unlocked(_endless_season_id())


func _endless_season_id() -> String:
	var field_id := GameState.home_season_field_id
	return field_id if not field_id.is_empty() else GameState.active_season_id


func _refresh_seasons_row_button() -> void:
	if seasons_row_button == null:
		return
	seasons_row_button.visible = GameState.home_season_field_open


## Play: tuđa kartica → nazad na sezonu u kojoj se igra ("focus"); ta sezona →
## polje ("field"); polje → run. Jedno dugme (SeasonStage · PlayButton).
func home_play_action() -> String:
	if season_stage == null:
		return "field"
	var a := str(season_stage.call("play_action"))
	return "focus" if a == "back" else a


func get_play_button() -> Control:
	return season_stage.get_node_or_null("%PlayButton") as Control if season_stage else null


func _start_run() -> void:
	if not GameState.home_season_field_open:
		return
	var id := GameState.active_season_id
	if id.is_empty() or not GameState.is_season_playable(id):
		GameState.set_active_season(SeasonCatalog.DEFAULT_SEASON_ID)
	GameState.begin_campaign_run()
	SceneRouter.change_to(GameState.SCENE_RUN)


func refresh_play_chip() -> void:
	_refresh_tutorial_hint()


## Home v3: Play nosi samo „Play" / „Back" — ime sezone je na kartici.
func get_play_chip_text() -> String:
	return ""


## Chrome polja: vidljiv dok je polje otvoreno (i dok traje zatvaranje — stanje
## se zatvara tek kad prelaz stigne do kartice).
func _apply_mode_layout(field_open: bool) -> void:
	if field_overlay:
		field_overlay.visible = field_open
	if not field_open:
		_close_upgrades_sheet()
		_close_wardrobe(false)
	if field_open:
		_style_field_bottom_row()
	_refresh_chest_card()
	_refresh_goals_button()
	_refresh_tutorial_hint()
	_refresh_upgrades_button()
	_refresh_wardrobe_button()


## Donji red: Seasons 236 x 124 · Play 432 x 140 (centar x 540, JE PlayButton
## Homea) · Endless 236 x 124. Naljepnica rub 3 + sjenka 8; sadrzaj kao
## FieldScreen.dc.html: crtani chevron / dva prstena + tekst 38/900.
func _style_field_bottom_row() -> void:
	var back_label := LevelPathKit.S_BACK if GameState.level_path_open else "Seasons"
	# FPS b24: stilovi i fontovi donjeg reda se ne mijenjaju — ponovo se postavljaju samo kad se
	# promijeni labela (1–2 ms u frejmu otvaranja polja). Stanje Endlessa ide uvijek.
	var label_now := seasons_row_button.label_text if seasons_row_button != null else back_label
	if back_label != _bottom_row_label or label_now != back_label:
		_style_sticker_button(seasons_row_button, UiHomeField.SEASONS_BTN.size, UiHomeField.seasons_button(), back_label, "chevron", 14)
		_style_sticker_button(endless_play_button, UiHomeField.ENDLESS_BTN.size, UiHomeField.endless_button(), "Endless", "rings", 12)
		_bottom_row_label = back_label
	_refresh_endless_button()


func _style_sticker_button(btn: UiClickButton, sz: Vector2i, style: StyleBoxFlat, text: String, glyph: String, gap: int) -> void:
	if btn == null:
		return
	btn.custom_minimum_size = Vector2(sz)
	btn.set_panel_styles(style, UiHomeField.pressed_sticker(style))
	btn.label_text = text
	btn.font_size = 38
	var row := btn.get_node_or_null("ContentRow") as HBoxContainer
	if row == null:
		return
	row.add_theme_constant_override("separation", gap)
	var label := row.get_node_or_null("Label") as Label
	if label:
		UiStage.style(label, 900, 38, UiHomeField.OUTLINE)
		label.add_theme_font_size_override("font_size", 38)
	if row.get_node_or_null("Glyph") == null:
		var g := HomeV3Glyph.new(glyph)
		row.add_child(g)
		row.move_child(g, 0)


func _on_endless_play_pressed() -> void:
	if not GameState.home_season_field_open:
		return
	if not is_endless_unlocked_here():
		Sfx.play("ui_denied")
		if endless_face:
			endless_face.play_locked_tap(endless_play_button)
		_show_field_toast(UiLevels.S_LOCKED_TOAST, UiAssets.get_chrome_icon("icon_lock"), "lock",
			ENDLESS_TOAST_Y, ENDLESS_TOAST_HOLD)
		return
	# #18: uz rekord sezone ≥ 4:00 pita Calm / Brisk; inače kreće odmah (Calm), kao i prije.
	if GameState.is_endless_brisk_open(_endless_season_id()):
		open_endless_start_choice()
		return
	_begin_endless(false)


func _begin_endless(brisk: bool) -> void:
	var field_id := GameState.home_season_field_id
	if not field_id.is_empty():
		GameState.set_active_season(field_id)
	GameState.begin_endless_run(brisk)
	SceneRouter.change_to(GameState.SCENE_RUN)


## #18 (B14): modal „Endless" s dva dugmeta — zapamćeni izbor sezone je primary (istaknut), red je
## uvijek Calm pa Brisk; ispod Brisk podnaslov. Tap van modala zatvara (ništa ne kreće).
func open_endless_start_choice() -> void:
	if _endless_choice != null:
		return
	var brisk_first := GameState.endless_brisk_chosen(_endless_season_id())
	var modal := PopupModal.new()
	modal.name = "EndlessStartChoice"
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.z_index = 60
	modal.dismiss_on_scrim = true
	add_child(modal)
	modal.setup(UiLevels.S_ENDLESS, "endless")
	modal.set_plate_icon(UiLevels.tex("endless/rings.svg"), Vector2(64, 36))
	_set_block_hub_swipe(modal, true)
	var col := VBoxContainer.new()
	col.name = "ModalButtons"
	col.add_theme_constant_override("separation", 24)
	var calm := PopupButton.new()
	calm.name = "StartCalm"
	calm.configure("secondary" if brisk_first else "primary", UiLevels.S_START_CALM)
	calm.glyph = "play"
	calm.clicked.connect(_choose_endless_start.bind(false))
	col.add_child(calm)
	var brisk := PopupButton.new()
	brisk.name = "StartBrisk"
	brisk.configure("primary" if brisk_first else "secondary", UiLevels.S_START_BRISK)
	brisk.glyph = "play"
	brisk.clicked.connect(_choose_endless_start.bind(true))
	col.add_child(brisk)
	var sub := Label.new()
	sub.name = "BriskSub"
	sub.text = UiLevels.S_BRISK_SUB
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_override("font", UiPopups.font(800, 36))
	sub.add_theme_font_size_override("font_size", 36)
	sub.add_theme_color_override("font_color", UiPopups.INK_SOFT)
	col.add_child(sub)
	modal.content.add_child(col)
	modal.closed.connect(_on_endless_choice_closed.bind(modal), CONNECT_ONE_SHOT)
	_endless_choice = modal
	modal.open(true)


func get_endless_start_choice() -> PopupModal:
	return _endless_choice


func _choose_endless_start(brisk: bool) -> void:
	if _endless_choice == null:
		return
	GameState.set_endless_brisk_choice(_endless_season_id(), brisk)
	var modal := _endless_choice
	_endless_choice = null
	modal.queue_free()
	_begin_endless(brisk)


func _on_endless_choice_closed(modal: PopupModal) -> void:
	if _endless_choice == modal:
		_endless_choice = null
	modal.queue_free()



## Toast iznad polja i Level Patha (FieldOverlay je iznad puta).
func _show_field_toast(text: String, icon: Texture2D = null, glyph: String = "", y: float = -1.0, hold: float = -1.0) -> void:
	if field_overlay_inner == null:
		return
	if _field_toast == null:
		_field_toast = ApplyToast.new()
		_field_toast.name = "FieldToast"
		_field_toast.z_index = FIELD_MSG_Z
		field_overlay_inner.add_child(_field_toast)
	_field_toast.show_text(text, icon, glyph, y, hold)


func field_toast_text() -> String:
	return _field_toast.text if _field_toast != null and _field_toast.visible else ""


## `even_hidden`: osvježi i skriven sheet (otvaranje sheeta). Inače se skriven sheet ne dira —
## FPS b24: kartice su 2–3 ms u frejmu otvaranja polja, a niko ih ne vidi do otvaranja sheeta.
func _refresh_field_upgrades(even_hidden: bool = false) -> void:
	if upgrades_vbox == null:
		return
	_refresh_upgrades_button()
	if not GameState.home_season_field_open:
		return
	_build_upgrade_cards()
	if not even_hidden and upgrades_overlay != null and not upgrades_overlay.visible:
		return
	_style_upgrade_season_title()
	var season_id := GameState.upgrade_sheet_season_id()
	_refresh_upgrade_kept_note(season_id)
	for kind in UPGRADE_KINDS:
		_apply_upgrade_card(kind, GameState.get_upgrade_level(kind, season_id), season_id)


## Napomena ispod imena sezone (u razmaku TitleGap, bez pomjeranja kartica): kupovina bi
## potrošila ★3 koje čeka sljedeća besplatna sezona — nije zabrana, samo da igrač zna.
func _refresh_upgrade_kept_note(season_id: String) -> void:
	var gap := upgrades_vbox.get_node_or_null("TitleGap") as Control if upgrades_vbox else null
	if gap == null:
		return
	var note := gap.get_node_or_null("KeptNote") as Label
	if note == null:
		note = Label.new()
		note.name = "KeptNote"
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# LEFT, ne CENTER: Label centrira po cijeloj širini i ne poštuje nesimetrične margine stila
		# (katanac lijevo) — pilula je široka koliko sadržaj i sama je centrirana u TitleGap.
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_style_sheet_label(note, 800, 32, UiShopV2.INK_SUB)
		# Krug 8: pilula (kit `.hnote.on`) u sredini TitleGap; kartice se ne pomjeraju.
		var pill := UiShopV2.box(BOOSTS_NOTE_BG, 30, 3, Color(UiShopV2.INK, 0.18))
		pill.content_margin_left = 26.0 + BOOSTS_NOTE_LOCK + 12.0
		pill.content_margin_right = 26.0
		note.add_theme_stylebox_override("normal", pill)
		# Katanac (mockup krug 8): u lijevoj margini pilule, tekst i ime čvora ostaju isti.
		var lock_tex := UiAssets.get_chrome_icon("icon_lock_ink")
		if lock_tex != null:
			var lock := TextureRect.new()
			lock.name = "KeptLock"
			lock.texture = lock_tex
			lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lock.set_anchors_preset(Control.PRESET_CENTER_LEFT)
			lock.offset_left = 26.0
			lock.offset_right = 26.0 + BOOSTS_NOTE_LOCK
			lock.offset_top = -BOOSTS_NOTE_LOCK * 0.5
			lock.offset_bottom = BOOSTS_NOTE_LOCK * 0.5
			note.add_child(lock)
		gap.add_child(note)
		note.set_anchors_preset(Control.PRESET_CENTER_TOP)
		note.grow_horizontal = Control.GROW_DIRECTION_BOTH
		note.offset_left = 0.0
		note.offset_right = 0.0
		note.offset_top = 2.0
		note.offset_bottom = 2.0 + 56.0
	var show := false
	var next_id := GameState.next_locked_free_id()
	if GameState.upgrade_uses_kept_flowers(season_id) and not next_id.is_empty():
		var star3 := GameState.star3_type_id_for_season(season_id)
		for track in GameState.UPGRADE_TRACKS:
			# Samo nadogradnja koja se plaća ★3 cvijetom dira ono što čeka sljedeća sezona.
			var level := GameState.get_upgrade_level(track, season_id)
			if GameState.upgrade_button_state(track, season_id) == UiCamp.UP_CAN \
					and GameState.upgrade_flower_type(season_id, level) == star3:
				show = true
		if show:
			var def: SeasonDef = GameState.get_season_def(next_id)
			note.text = UiHomeField.S_UPGRADE_USES_KEPT % (def.display_name if def != null else next_id)
	note.visible = show


func get_upgrade_kept_note() -> String:
	var gap := upgrades_vbox.get_node_or_null("TitleGap") if upgrades_vbox else null
	var note := gap.get_node_or_null("KeptNote") as Label if gap else null
	return note.text if note != null and note.visible else ""


## FIX-TEL-8e · kartice boostova: jedna funkcija gradi sve tri (UpgradeCardScript), scena drži samo
## kontejner „Cards". Imena čvorova ostaju ona koja testovi traže (%MagnetButton, %LootBoostTitle…).
## Build 22: + Auto Merge (boost-auto-merge.md) — redoslijed = GameState.UPGRADE_TRACKS.
const UPGRADE_KINDS: Array[String] = ["magnet", "loot", "twin", "automerge"]
const UPGRADE_NODE_NAMES := {
	"magnet": ["MagnetRow", "MagnetTitle", "MagnetButton"],
	"loot": ["LootBoostRow", "LootBoostTitle", "LootBoostButton"],
	"twin": ["TwinRow", "TwinTitle", "TwinButton"],
	"automerge": ["AutoMergeRow", "AutoMergeTitle", "AutoMergeButton"],
}


func _build_upgrade_cards() -> void:
	if not _upgrade_cards.is_empty() or upgrades_vbox == null:
		return
	var cards := upgrades_vbox.get_node_or_null("Cards") as VBoxContainer
	if cards == null:
		return
	cards.add_theme_constant_override("separation", 22)
	for kind in UPGRADE_KINDS:
		_build_upgrade_card(kind, cards)
	var magnet: UpgradeCardScript = _upgrade_cards.get("magnet")
	var loot: UpgradeCardScript = _upgrade_cards.get("loot")
	magnet_title = magnet.title
	magnet_button = magnet.button
	loot_boost_title = loot.title
	loot_boost_button = loot.button


func _build_upgrade_card(kind: String, host: Container) -> UpgradeCardScript:
	var names: Array = UPGRADE_NODE_NAMES[kind]
	var card := UpgradeCardScript.new().setup(kind)
	card.name = str(names[0])
	card.title.name = str(names[1])
	card.button.name = str(names[2])
	host.add_child(card)
	# Jedinstvena imena (%MagnetButton …) traže vlasnika — kartica je napravljena u kodu.
	for n: Node in [card.title, card.button]:
		n.owner = self
		n.unique_name_in_owner = true
	card.buy_pressed.connect(_on_upgrade_buy)
	card.preview_requested.connect(_on_upgrade_preview)
	_upgrade_cards[kind] = card
	return card


func get_upgrade_card(kind: String) -> UpgradeCardScript:
	return _upgrade_cards.get(kind) as UpgradeCardScript


func _on_upgrade_buy(kind: String) -> void:
	match kind:
		"magnet":
			_on_field_magnet_pressed()
		"loot":
			_on_field_loot_boost_pressed()
		"automerge":
			_on_field_automerge_pressed()
		_:
			_on_field_twin_pressed()


func _style_upgrade_season_title() -> void:
	if upgrades_title == null:
		return
	var season_id := GameState.upgrade_sheet_season_id()
	var def: SeasonDef = GameState.get_season_def(season_id)
	var season_name := def.display_name if def != null else "Upgrades"
	if upgrades_title.text != season_name:
		upgrades_title.text = season_name


## U3b krug 8 (vlasnik 2026-12-29: „Boosts lista u Homeu kao Shop"): sheet jezikom Shopa — stranica
## PAGE, rub tinte 6, radius 64 gore, ručka 140 × 14; zaglavlje = mint pločica s dvostrukom strelicom,
## „Boosts" 64 i „Levels for <sezona>" (upgrades_title = ime sezone, testovi ga čitaju) + „×"
## (%UpgradesCloseButton) desno. Napomena o čuvanom cvijeću je pilula u TitleGap. Gradi se jednom.
const BOOSTS_HEAD_H := 124
const BOOSTS_ICON := 124.0
const BOOSTS_GAP_H := 64
const BOOSTS_NOTE_BG := Color("#EEF3E4")
const BOOSTS_NOTE_LOCK := 30.0


func _style_boosts_sheet() -> void:
	if upgrades_panel == null or upgrades_vbox == null:
		return
	var sb := UiShopV2.box(UiShopV2.PAGE, UiShopV2.RADIUS_SHEET, UiShopV2.SHEET_EDGE)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.border_width_bottom = 0
	sb.content_margin_left = SHEET_PAD.x
	sb.content_margin_top = 22.0
	sb.content_margin_right = SHEET_PAD.z
	sb.content_margin_bottom = SHEET_PAD.w
	upgrades_panel.add_theme_stylebox_override("panel", sb)
	var handle := upgrades_vbox.get_node_or_null("SheetHandle") as Panel
	if handle != null:
		handle.custom_minimum_size = Vector2(140, 14)
		handle.add_theme_stylebox_override("panel", UiShopV2.box(Color(UiShopV2.INK, 0.3), 7))
	var gap := upgrades_vbox.get_node_or_null("TitleGap") as Control
	if gap != null:
		gap.custom_minimum_size.y = BOOSTS_GAP_H
	if upgrades_vbox.has_node("BoostsHead") or upgrades_title == null:
		return
	var at := upgrades_title.get_index()
	var head_gap := Control.new()
	head_gap.name = "HeadGap"
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_gap.custom_minimum_size = Vector2(0, 14)
	upgrades_vbox.add_child(head_gap)
	upgrades_vbox.move_child(head_gap, at)
	var head := HBoxContainer.new()
	head.name = "BoostsHead"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.custom_minimum_size = Vector2(0, BOOSTS_HEAD_H)
	head.add_theme_constant_override("separation", 28)
	upgrades_vbox.add_child(head)
	upgrades_vbox.move_child(head, at + 1)
	var icon := Control.new()
	icon.name = "BoostsIcon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(BOOSTS_ICON, BOOSTS_ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.draw.connect(_draw_boosts_icon.bind(icon))
	head.add_child(icon)
	var copy := VBoxContainer.new()
	copy.name = "BoostsCopy"
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 2)
	head.add_child(copy)
	var name_label := Label.new()
	name_label.name = "BoostsName"
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text = UiBoosts.S_SHEET_TITLE
	_style_sheet_label(name_label, 900, 64, UiShopV2.INK)
	copy.add_child(name_label)
	var line := HBoxContainer.new()
	line.name = "BoostsFor"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 0)
	copy.add_child(line)
	var lead_label := Label.new()
	lead_label.name = "LevelsFor"
	lead_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lead_label.text = UiBoosts.S_LEVELS_FOR
	_style_sheet_label(lead_label, 800, 38, UiShopV2.INK_SUB)
	line.add_child(lead_label)
	# Ime sezone (%UpgradesTitle) i „×" (%UpgradesCloseButton) sele u zaglavlje — vlasnik ostaje
	# ova scena, pa jedinstvena imena i dalje rade.
	upgrades_title.reparent(line, false)
	upgrades_title.custom_minimum_size = Vector2.ZERO
	upgrades_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	upgrades_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_sheet_label(upgrades_title, 900, 38, UiShopV2.INK)
	if upgrades_close_button != null:
		upgrades_close_button.reparent(head, false)
		upgrades_close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for n: Node in [upgrades_title, upgrades_close_button]:
		if n != null:
			n.owner = self
			n.unique_name_in_owner = true


## Mint pločica 124 (rub 6, tvrda sjena 6) s dvostrukom strelicom nagore — kit `.hic`.
func _draw_boosts_icon(icon: Control) -> void:
	var r := Rect2(Vector2.ZERO, Vector2(BOOSTS_ICON, BOOSTS_ICON - 6.0))
	icon.draw_style_box(UiShopV2.box(UiShopV2.SHADOW_CARD, 34), Rect2(Vector2(0, 6), r.size))
	icon.draw_style_box(UiShopV2.box(UiBoosts.OWNED, 34, UiShopV2.SHEET_EDGE), r)
	var c := r.get_center()
	var k := 96.0 / 74.0
	for dy: float in [-8.0, 8.0]:
		var pts := PackedVector2Array([
			c + Vector2(-19.0, 7.0 + dy) * k, c + Vector2(0.0, -7.0 + dy) * k, c + Vector2(19.0, 7.0 + dy) * k
		])
		icon.draw_polyline(pts, UiShopV2.INK, 7.0 * k, true)
		for pt in pts:
			icon.draw_circle(pt, 3.5 * k, UiShopV2.INK, true, -1.0, true)


## Efekat boosta kao [oznaka, sada, poslije]; poslije = "" na max nivou.
func _effect_parts(kind: String, level: int, max_level: int) -> Array[String]:
	var nxt := level < max_level
	match kind:
		"magnet":
			return ["Reach",
				str(int(GameState.get_magnet_radius_for_level(level))),
				str(int(GameState.get_magnet_radius_for_level(level + 1))) if nxt else ""]
		"automerge":
			return ["Timer",
				_auto_merge_label(level),
				_auto_merge_label(level + 1) if nxt else ""]
		"twin":
			return ["Pairs",
				"%d%%" % int(round(UiCamp.twin_chance(level) * 100.0)),
				"%d%%" % int(round(UiCamp.twin_chance(level + 1) * 100.0)) if nxt else ""]
	return ["Loot",
		"×%s" % str(UiHomeField.loot_multiplier(level)),
		"×%s" % str(UiHomeField.loot_multiplier(level + 1)) if nxt else ""]


## Build 24 #17 (D6): cvjetići plaćene vrste i coin odlete od cijene do tačke novog nivoa.
## Nivo je već kupljen; vrsta i broj cvjetova su cijena prethodnog nivoa (UP_FLOWER_SLOT).
func _play_upgrade_flight(kind: String) -> void:
	var card := get_upgrade_card(kind)
	if card == null:
		return
	var season_id := GameState.upgrade_sheet_season_id()
	var new_level := GameState.get_upgrade_level(kind, season_id)
	if new_level < 1:
		return
	card.play_buy_flight(new_level, GameState.upgrade_flower_type(season_id, new_level - 1),
		UiCamp.upgrade_flower_cost(new_level - 1))


## Kartica boosta: nivo, efekat, dugme cijene. Cvijet cijene prati level (★2 prvi, drugi, pa ★3);
## disk iza njega je boje rariteta tog cvijeta, a dugme je samo peach (može) ili sivo (ne može).
func _apply_upgrade_card(kind: String, level: int, season_id: String) -> void:
	var card := get_upgrade_card(kind)
	if card == null:
		return
	var max_level := UiCamp.UP_LEVELS
	var flash := _upgrade_flash_kind == kind
	var eff := _effect_parts(kind, level, max_level)
	card.set_season(season_id)
	card.apply(level, max_level, flash, eff[0], eff[1], eff[2])
	# Vinjeta novog nivoa / sezone se peče dok je sheet otvoren (isti red i keš kao Shop kartica).
	if not BoostTrackCard.is_vignette_done(kind, level, season_id) and upgrades_overlay != null \
			and upgrades_overlay.visible:
		_start_boost_prewarm()
	var state := GameState.upgrade_button_state(kind, season_id)
	if flash:
		card.button.set_done("Lv %d" % level)
	elif state == UiCamp.UP_MAX:
		card.button.set_max()
	else:
		var flower := GameState.upgrade_flower_type(season_id, level)
		var f_cost := UiCamp.upgrade_flower_cost(level)
		var c_cost := UiCamp.upgrade_coin_cost(level)
		var have := GameState.spendable_upgrade_flowers(season_id, level)
		card.button.set_price(
			flower, GameState.get_seed_rarity(flower), f_cost, c_cost,
			f_cost - have, c_cost - int(GameState.wallet_coins)
		)


func _on_field_magnet_pressed() -> void:
	if not GameState.home_season_field_open:
		return
	if GameState.try_upgrade_magnet(""):
		_flash_upgrade("magnet")
	else:
		_deny_upgrade("magnet")
	_refresh_field_upgrades()
	_notify_hub_chrome()


func _on_field_loot_boost_pressed() -> void:
	if not GameState.home_season_field_open:
		return
	if GameState.try_upgrade_multiplier(""):
		_flash_upgrade("loot")
	else:
		_deny_upgrade("loot")
	_refresh_field_upgrades()
	_notify_hub_chrome()


func _on_field_twin_pressed() -> void:
	if not GameState.home_season_field_open:
		return
	if GameState.try_upgrade_twin():
		_flash_upgrade("twin")
	else:
		_deny_upgrade("twin")
	_refresh_field_upgrades()
	_notify_hub_chrome()


func _on_field_automerge_pressed() -> void:
	if not GameState.home_season_field_open:
		return
	if GameState.try_upgrade_automerge():
		_flash_upgrade("automerge")
	else:
		_deny_upgrade("automerge")
	_refresh_field_upgrades()
	_notify_hub_chrome()


## Auto Merge na kartici: „Off" na nivou 0, inače interval („8s").
static func _auto_merge_label(level: int) -> String:
	var sec := UiCamp.auto_merge_interval(level)
	return "Off" if sec <= 0.0 else "%ds" % int(sec)


## Sivo dugme ne kupuje: „denied" zvuk + shake dugmeta (red „Need …" već stoji ispod).
## FIX-TEL-9d: kad se shake završi, hub prebaci u Camp i pokaže šta fali (nikad Shop — Pillar 2).
func _deny_upgrade(kind: String) -> void:
	Sfx.play("ui_denied")
	var card := get_upgrade_card(kind)
	var shake := 0.0
	if card != null:
		shake = card.button.nudge()
	_route_missing_to_camp(kind, shake)


func _meta_hub() -> Node:
	if not is_inside_tree():
		return null
	var hubs := get_tree().get_nodes_in_group("meta_hub")
	return hubs[0] if not hubs.is_empty() else null


## Prelaz u Camp poslije shakea (BoostMissingRoute). Otkazuje se ako je igrač u međuvremenu zatvorio
## sheet, otišao s Homea ili je hub zaključan; bez huba (samostalna scena) ostaje samo zvuk + shake.
## Sheet je dio Home stranice — klizne s njom; zatvara se kad je van ekrana (bez animacije).
func _route_missing_to_camp(kind: String, shake_sec: float) -> void:
	BoostMissingRoute.start(self, kind, shake_sec, _upgrades_sheet_still_open, _close_upgrades_sheet)


func _upgrades_sheet_still_open() -> bool:
	return is_inside_tree() and upgrades_overlay != null and upgrades_overlay.visible \
		and GameState.home_season_field_open


# --- U3b · pregled traka s Homea ---


## Tap na Home karticu van cijene: isti pregled kao u Shopu (BoostTrackSheet), preko Boosts sheeta.
func _on_upgrade_preview(kind: String) -> void:
	if not GameState.home_season_field_open or upgrades_overlay == null or not upgrades_overlay.visible:
		return
	if BoostMissingRoute.is_pending():
		return
	var sheet := _boost_preview_sheet()
	if sheet == null:
		return
	# Boosts sheet se sakrije samo kad ga pregled cijelog pokriva (niži ekran: pregled je niži).
	sheet.under = upgrades_panel if upgrades_panel != null and sheet.sheet_h >= upgrades_panel.size.y else null
	sheet.open_track(kind)


func _boost_preview_sheet() -> BoostTrackSheet:
	if _boost_preview != null and is_instance_valid(_boost_preview):
		return _boost_preview
	if upgrades_overlay == null:
		return null
	_boost_preview = BoostTrackSheet.for_host(upgrades_overlay, UiBoosts.FROM_HOME)
	_boost_preview.from = UiBoosts.FROM_HOME
	_boost_preview.on_route_close = _close_upgrades_sheet
	_boost_preview.bought.connect(_on_boost_preview_bought)
	return _boost_preview


func get_boost_preview() -> BoostTrackSheet:
	return _boost_preview


## Kupljeno u pregledu: Home kartice (sakrivene ispod pregleda) pokažu novi nivo; coin chip huba
## osvježi pregled sam (BoostTrackSheet.play_bought_feedback).
func _on_boost_preview_bought(_kind: String, _level: int) -> void:
	_refresh_field_upgrades(true)


## Dok je Boosts sheet otvoren: jedan komad pripreme pregleda po frejmu (prvi komad napravi sheet,
## pa pozornice redom) — tap na karticu samo pokaže pripremljeno.
func _start_boost_prewarm() -> void:
	if _boost_prewarm_on or not is_inside_tree():
		return
	_boost_prewarm_on = true
	# Prvi komad tek kad Boosts sheet uđe (SheetSlide: 2 frejma + 0,32 s) — ulaz ostaje gladak.
	_boost_prewarm_from_ms = Time.get_ticks_msec() + BOOST_PREWARM_DELAY_MS
	get_tree().process_frame.connect(_boost_prewarm)


func _stop_boost_prewarm() -> void:
	if not _boost_prewarm_on:
		return
	_boost_prewarm_on = false
	if is_inside_tree() and get_tree().process_frame.is_connected(_boost_prewarm):
		get_tree().process_frame.disconnect(_boost_prewarm)


func _boost_prewarm() -> void:
	if upgrades_overlay == null or not upgrades_overlay.visible:
		_stop_boost_prewarm()
		return
	if Time.get_ticks_msec() < _boost_prewarm_from_ms or not _sheet_drag.is_empty():
		return
	# Krug 8: prvo vinjete Home kartica (vide se), jedan komad po frejmu za sve kartice traka.
	for kind in UPGRADE_KINDS:
		var card := get_upgrade_card(kind)
		if card != null and not card.prewarm_step():
			return
	if _boost_preview == null or not is_instance_valid(_boost_preview):
		_boost_preview_sheet()
		return
	if _boost_preview.is_open():
		return
	if _boost_preview.prewarm_step():
		_stop_boost_prewarm()


func _flash_upgrade(kind: String) -> void:
	Sfx.play("upgrade")
	Sfx.haptic(25)
	_play_upgrade_flight(kind)
	_upgrade_flash_kind = kind
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_callback(func() -> void:
		_upgrade_flash_kind = ""
		_refresh_field_upgrades()
	)


## #231: povratak u igru (npr. ujutro poslije noći u pozadini) — novi dan upali tačku na Giftu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_refresh_chest_card()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_close_sheet_on_back()


## Q-02: Back na polju prvo zatvara otvoren sheet (korpa, Boosts) — polje ostaje. Ranije je Back zatvarao polje
## ispod sheeta (SeasonStage prima Back poslije ovog čvora i vidi da je iskorišten).
func _close_sheet_on_back() -> void:
	if SceneRouter.is_back_handled() or SettingsScreen.is_open(get_tree()) or not is_visible_in_tree():
		return
	var hubs := get_tree().get_nodes_in_group("meta_hub")
	if not hubs.is_empty() and (int(hubs[0].call("current_page_index")) != MetaHubPages.MAIN \
			or bool(hubs[0].call("is_nav_locked"))):
		return
	if _boost_preview != null and is_instance_valid(_boost_preview) and _boost_preview.is_open() \
			and not _boost_preview.is_closing():
		# Katalog #243: U3b pregled traka je dijete Boosts sheeta, pa Back stiže prvo ovdje — zatvara se samo
		# pregled (ShopSheet sam svira ui_close), Boosts sheet ostaje otvoren.
		_boost_preview.close()
		SceneRouter.note_back_handled()
		return
	if basket_picker_overlay != null and basket_picker_overlay.visible:
		_close_basket_picker()
	elif upgrades_overlay != null and upgrades_overlay.visible:
		_close_upgrades_sheet()
	else:
		return
	Sfx.play("ui_close")
	SceneRouter.note_back_handled()


func _refresh_chest_card() -> void:
	if gift_chest == null:
		return
	if _chest_ui_state == ChestUiState.OPENING:
		return
	# Poklon je samo na polju sezone — gornja lijeva plocica iznad korpe.
	gift_chest.visible = GameState.home_season_field_open
	var claimable := false
	if not GameState.tutorial_complete:
		_chest_ui_state = ChestUiState.LOCKED
	elif GameState.can_claim_daily_chest():
		_chest_ui_state = ChestUiState.READY
		claimable = true
	else:
		_chest_ui_state = ChestUiState.CLAIMED
	gift_chest.claimable = claimable
	gift_chest.locked = not GameState.tutorial_complete


## Q-12: novi dan dok je Home otvoren — samo prelaz „uzet danas → čeka"; ostalo radi _refresh_chest_card.
func _check_gift_day() -> void:
	if gift_chest != null and gift_chest.visible and _chest_ui_state == ChestUiState.CLAIMED \
			and GameState.can_claim_daily_chest():
		_refresh_chest_card()


## Roze tacka na Gift kartici = poklon ceka (DailyGiftCard u dizajnu).
func is_gift_claimable() -> bool:
	return gift_chest != null and gift_chest.visible and gift_chest.claimable


func is_basket_attention_active() -> bool:
	return field_basket != null and field_basket.is_attention_running()


func _on_daily_chest_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		# Telefon: emulirani miš prati svaki dodir — tap ide samo kroz touch.
		gift_chest.accept_event()
		return
	var tapped := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		tapped = (event as InputEventScreenTouch).pressed
	if not tapped:
		return
	gift_chest.accept_event()
	_on_daily_chest_pressed()


func _on_daily_chest_pressed() -> void:
	if _chest_ui_state == ChestUiState.OPENING:
		return
	# Stanje pločice se ne osvježava samo od sebe: poslije ponoći (ili noći u pozadini) je i dalje
	# „uzet", pa je tap pokazivao „Tomorrow: Day N+1" umjesto poklona (greske-katalog #231).
	_refresh_chest_card()
	if _chest_ui_state == ChestUiState.LOCKED:
		Sfx.play("ui_denied")
		show_gift_locked()
		return
	if _chest_ui_state == ChestUiState.CLAIMED:
		show_gift_tomorrow()
		return
	_chest_ui_state = ChestUiState.OPENING
	var card: HomeGiftCard = gift_chest
	card.claimable = false
	card.pivot_offset = card.size * 0.5
	var tw := create_tween()
	tw.tween_property(card, "scale", Vector2(UiMotion.peak(1.05), UiMotion.peak(1.05)), 0.15)
	tw.tween_property(card, "scale", Vector2.ONE, 0.2)
	tw.tween_callback(_finish_chest_claim)


func _finish_chest_claim() -> void:
	# Build 23 (G2): sanduk daje dan niza (1…7) — nagrada i dan dolaze iz GameState.
	var got: Dictionary = GameState.claim_daily_gift()
	Sfx.play("gift")
	Sfx.haptic(30)
	_chest_ui_state = ChestUiState.CLAIMED
	_refresh_chest_card()
	_notify_hub_chrome()
	if got.is_empty():
		return
	show_gift_claimed(int(got.get("coins", 0)), str(got.get("seed_type", "")), int(got.get("added", 0)),
		int(got.get("day", 0)), int(got.get("seeds", GameState.DAILY_CHEST_SEEDS)))
	# Build 24 (G5): kad se prozor poklona zatvori, Pip može (jednom, ne prvi dan) ponuditi podsjetnike.
	if not reward_overlay.closed.is_connected(_on_daily_gift_closed):
		reward_overlay.closed.connect(_on_daily_gift_closed, CONNECT_ONE_SHOT)


func _on_daily_gift_closed() -> void:
	if is_inside_tree():
		Reminders.offer_after_gift()


## Build 23 (G3): poklon za povratak — Pip prvo mahne (PIP_WELCOME_DELAY), pa prozor s nagradom.
## Mali dnevni poklon (G4) nema prozor: rasipanje do brojača već leti iz SeasonFielda.
const PIP_WELCOME_DELAY := 0.6


func _on_pip_gift_given(got: Dictionary) -> void:
	if str(got.get("kind", "")) != DailyGiftDomain.KIND_COMEBACK:
		return
	_notify_hub_chrome()
	# Bez `await` na meniju: Play u tih 0,6 s oslobodi meni (veza tajmera tada nestane s njim).
	get_tree().create_timer(UiMotion.dur(PIP_WELCOME_DELAY)).timeout.connect(
		_show_pip_welcome_when_free.bind(got), CONNECT_ONE_SHOT)


## „Welcome back!" kad je ekran slobodan. Prozor poklona ili Daily goals je otvoren (ili se sanduk
## upravo otvara) → čeka da se zatvori. Ranije je prebrisao otvoren prozor poklona: isti PopupModal
## je dobio novi sadržaj (greske-katalog #233). Nagrada je već u novčaniku — ovo je samo prozor.
func _show_pip_welcome_when_free(got: Dictionary) -> void:
	if not is_inside_tree():
		return
	if _chest_ui_state == ChestUiState.OPENING:
		get_tree().create_timer(0.3).timeout.connect(_show_pip_welcome_when_free.bind(got), CONNECT_ONE_SHOT)
		return
	for modal: PopupModal in [reward_overlay, goals_overlay]:
		if modal != null and modal.visible:
			modal.closed.connect(_show_pip_welcome_when_free.bind(got), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
			return
	show_pip_welcome(int(got.get("coins", 0)), str(got.get("seed_type", "")), int(got.get("added", 0)),
		int(got.get("seeds", 0)))


func _notify_hub_chrome() -> void:
	if not GameState.meta_hub_active or not is_inside_tree():
		return
	get_tree().call_group("meta_hub", "refresh_top_bar")


## H3 · poklon (design_handoff_popups): modal sa zlatnom pločicom „Daily gift" i nagradom kao
## chipovima (coin + crtež sjemena). Dobio manje sjemenki → napomena „Bag almost full". Već otvoren
## danas → otvoreni sanduk 200 + „Tomorrow: Day N" i OK. Zatvara se dugmetom ili tapom van.
## Build 23 (G2): `day` > 0 → iznad nagrade traka niza od 7 dana (DailyStreakStrip).
func show_gift_claimed(coins: int, seed_type: String, added: int, day: int = 0, asked: int = -1) -> void:
	var modal := _ensure_gift_modal()
	modal.set_title(UiPopups.S_GIFT_TITLE, "reward")
	_clear_gift_content()
	if day > 0:
		modal.content.add_child(PopupModal.centered(_streak_strip(day)))
	var chips: Array = [RewardChip.new().setup("coin", "", coins)]
	if not seed_type.is_empty() and added > 0:
		chips.append(RewardChip.new().setup("seed", seed_type, added))
	var tray := RewardTray.new().setup(880.0, chips)
	tray.name = "RewardTray"
	modal.content.add_child(PopupModal.centered(tray))
	if added < (asked if asked >= 0 else GameState.DAILY_CHEST_SEEDS):
		modal.content.add_child(_gift_note())
	_attach_gift_button("primary", UiPopups.S_GIFT_COLLECT)
	modal.open(true)
	tray.reveal()


## Build 23 (G3): „Welcome back!" — glava Pipa na pločici, „Pip saved this for you", nagrada kao
## chipovi i Collect (isti prozor kao dnevni poklon).
func show_pip_welcome(coins: int, seed_type: String, added: int, asked: int = -1) -> void:
	var modal := _ensure_gift_modal()
	modal.set_title(UiPopups.S_PIP_WELCOME_TITLE, "reward")
	_clear_gift_content()
	var head := UiPip.hud_texture(UiPip.equipped_skin_key())
	if head != null:
		modal.set_plate_icon(head, Vector2(84, 84))
	var line := Label.new()
	line.name = "WelcomeLine"
	line.text = UiPopups.S_PIP_WELCOME_LINE
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_override("font", UiPopups.font(900, 44))
	line.add_theme_font_size_override("font_size", 44)
	line.add_theme_color_override("font_color", UiPopups.OUTLINE)
	modal.content.add_child(line)
	var chips: Array = [RewardChip.new().setup("coin", "", coins)]
	if not seed_type.is_empty() and added > 0:
		chips.append(RewardChip.new().setup("seed", seed_type, added))
	var tray := RewardTray.new().setup(880.0, chips)
	tray.name = "RewardTray"
	modal.content.add_child(PopupModal.centered(tray))
	if asked >= 0 and added < asked:
		modal.content.add_child(_gift_note())
	_attach_gift_button("primary", UiPopups.S_GIFT_COLLECT)
	modal.open(true)
	tray.reveal()


func show_gift_tomorrow() -> void:
	var modal := _ensure_gift_modal()
	modal.set_title(UiPopups.S_GIFT_TITLE, "decision")
	_clear_gift_content()
	var closed := _GiftClosed.new()
	closed.name = "GiftClosed"
	# Build 23 (G2): bez odbrojavanja („Back in 5h") — sljedeći dan niza; niz čeka i kad preskočiš dan.
	var today_day := GameState.daily_gift_day()
	closed.text = UiPopups.S_GIFT_NEXT % (today_day % DailyGiftDomain.LADDER.size() + 1)
	modal.content.add_child(closed)
	modal.content.add_child(PopupModal.centered(_streak_strip(today_day, true)))
	_attach_gift_button("secondary", UiPopups.S_OK)
	modal.open(true)


## Build 21 (10h T9): zaključan poklon (prvi run još nije odigran) kaže zašto — ranije samo zvuk.
func show_gift_locked() -> void:
	var modal := _ensure_gift_modal()
	modal.set_title(UiPopups.S_GIFT_TITLE, "decision")
	_clear_gift_content()
	var closed := _GiftClosed.new()
	closed.name = "GiftClosed"
	closed.text = UiPopups.S_HINT_BASKET
	modal.content.add_child(closed)
	_attach_gift_button("secondary", UiPopups.S_OK)
	modal.open(true)


func is_gift_open() -> bool:
	return reward_overlay != null and reward_overlay.visible


func get_gift_text() -> String:
	if reward_overlay == null:
		return ""
	var parts: PackedStringArray = [reward_overlay.title]
	var closed := reward_overlay.content.get_node_or_null("GiftClosed")
	if closed:
		parts.append(str(closed.get("text")))
	var welcome := reward_overlay.content.get_node_or_null("WelcomeLine") as Label
	if welcome:
		parts.append(welcome.text)
	if reward_overlay.content.get_node_or_null("ModalNote"):
		parts.append(UiPopups.S_GIFT_BAG_FULL)
	if _gift_button:
		parts.append(_gift_button.label)
	return " | ".join(parts)


func _ensure_gift_modal() -> PopupModal:
	if reward_overlay != null:
		return reward_overlay
	reward_overlay = PopupModal.new()
	reward_overlay.name = "RewardOverlay"
	reward_overlay.z_index = 40
	reward_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	reward_overlay.dismiss_on_scrim = true
	add_child(reward_overlay)
	reward_overlay.setup(UiPopups.S_GIFT_TITLE, "reward")
	_gift_button = PopupButton.new()
	_gift_button.name = "RewardOkButton"
	_gift_button.clicked.connect(_on_reward_ok_pressed)
	return reward_overlay


## Dugme poklona se čuva između otvaranja — skine se prije nego se sadržaj obriše.
func _clear_gift_content() -> void:
	if _gift_button.get_parent() != null:
		_gift_button.get_parent().remove_child(_gift_button)
	reward_overlay.clear_content()
	# Build 23 (G3): glava Pipa je samo na „Welcome back!" — ostali prozori poklona bez ikone.
	if reward_overlay.plate_icon != null:
		reward_overlay.set_plate_icon(null, Vector2.ZERO)


func _attach_gift_button(kind: String, label: String) -> void:
	if _gift_button.get_parent() != null:
		_gift_button.get_parent().remove_child(_gift_button)
	_gift_button.configure(kind, label)
	reward_overlay.content.add_child(_gift_button)


func _streak_strip(day: int, done: bool = false) -> DailyStreakStrip:
	var strip := DailyStreakStrip.new().setup(day, done)
	strip.name = "StreakStrip"
	return strip


## Build 23 (G2): istaknuti dan niza u otvorenom prozoru poklona (0 = nema trake) — testovi.
func get_gift_streak_day() -> int:
	if reward_overlay == null:
		return 0
	var strip := reward_overlay.content.find_child("StreakStrip", true, false) as DailyStreakStrip
	return strip.current if strip != null else 0


## Za smoke: stanje ćelije dana u traci niza ("taken" / "current" / "up_next" / "next", "" = nema).
func get_gift_streak_cell(day: int) -> String:
	if reward_overlay == null:
		return ""
	var strip := reward_overlay.content.find_child("StreakStrip", true, false) as DailyStreakStrip
	return strip.cell_state(day) if strip != null else ""


func _gift_note() -> Control:
	return UiPopups.modal_note(UiPopups.S_GIFT_BAG_FULL)


func _hide_reward_overlay() -> void:
	if reward_overlay:
		reward_overlay.close(false)


func _on_reward_ok_pressed() -> void:
	if reward_overlay:
		reward_overlay.close(true)


## „Sutra opet": otvoreni drveni sanduk 200 (HomeGiftCard.texture_for("open"), isti kao pločica
## Gift; rezerva je stari lavanda poklon 176) + RIM pilula „Tomorrow: Day N" (build 23 · G2; ranije „Back in Nh").
class _GiftClosed extends Control:
	var text: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(880, 304)

	func _draw() -> void:
		var tex := HomeGiftCard.texture_for("open")
		if tex != null:
			# FIX-TEL-8c: isti otvoreni drveni sanduk kao pločica Gift (≈200 × 175, iznad pilule na y 216).
			var w := 200.0
			var h := w * HomeGiftCard.CHEST_ASPECT
			draw_texture_rect(tex, Rect2((size.x - w) * 0.5, 12.0, w, h), false)
		else:
			# Rezerva: stari lavanda poklon 176 s krem krstom.
			var g := Rect2((size.x - 176.0) * 0.5, 12.0, 176.0, 176.0)
			draw_style_box(UiPopups._box(UiPopups.LAVENDER, 40, 4), g)
			draw_rect(Rect2(g.get_center().x - 16.0, g.position.y + 4.0, 32.0, 168.0), UiPopups.WARM_WHITE)
			draw_rect(Rect2(g.position.x + 4.0, g.get_center().y - 16.0, 168.0, 32.0), UiPopups.WARM_WHITE)
		var tw := UiPopups.text_w(900, 52, text)
		var chip := Rect2((size.x - tw - 70.0) * 0.5, 216.0, tw + 70.0, 84.0)
		draw_style_box(UiPopups._box(UiPopups.ACTIVE_RIM, 42, 3, UiPopups.TRAY_EDGE), chip)
		UiPopups.draw_text_centered(self, 900, 52, text, chip, UiPopups.OUTLINE)


func refresh_for_meta_hub() -> void:
	_refresh_menu()
	_refresh_chest_card()
	_refresh_goals_button()
	_refresh_basket_card()
	_show_trail_refund_notice()


## Trail v2 (trail-ukrasi-v2.md § 3): izbačeni ukras → povrat coina; poruka jednom, kad se polje vidi
## (ulazak na Home ili otvaranje polja — sync_field_backdrop; dotad čeka u saveu).
func _show_trail_refund_notice() -> void:
	if not GameState.home_season_field_open or field_overlay_inner == null:
		return
	var text := GameState.poll_trail_refund_notice()
	if text.is_empty():
		return
	var icon_path := str(CosmeticCatalog.get_slot_def(CosmeticCatalog.SLOT_TRAIL).get("icon", ""))
	_show_field_toast(text, UiWardrobe.icon(icon_path) if not icon_path.is_empty() else null, "", -1.0, 3.2)


## ── Daily Goals (build 23 · G1, docs/06-production/build-23/daily-goals.md) ─────
## Pločica „Goals" u TopChrome (UiHomeField.GOALS_RECT, lijevo ispod Gifta) prati prelaze polja
## i Level Patha s gornjom grupom. Tap → modal „Daily goals" (PopupModal, ton reward, tap van zatvara).

func _ensure_goals_button() -> void:
	if goals_button != null or top_chrome == null:
		return
	goals_button = FieldGoalsButtonScript.new()
	top_chrome.add_child(goals_button)
	goals_button.position = Vector2(UiHomeField.GOALS_RECT.position)
	goals_button.size = Vector2(UiHomeField.GOALS_RECT.size)
	goals_button.connect("clicked", _open_daily_goals)
	_refresh_goals_button()


## Vidljiva na polju sezone, tek poslije tutorijala (prvi run).
func _refresh_goals_button() -> void:
	if goals_button == null:
		return
	goals_button.visible = GameState.home_season_field_open and GameState.daily_goals_active()
	if goals_button.visible:
		goals_button.call("refresh")


func _ensure_goals_modal() -> PopupModal:
	if goals_overlay != null:
		return goals_overlay
	goals_overlay = PopupModal.new()
	goals_overlay.name = "GoalsOverlay"
	goals_overlay.z_index = 40
	goals_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	goals_overlay.dismiss_on_scrim = true
	add_child(goals_overlay)
	goals_overlay.setup(DailyGoalsPanelScript.S_TITLE, "reward")
	_goals_panel = DailyGoalsPanelScript.new()
	goals_overlay.content.add_child(_goals_panel)
	_goals_panel.connect("close_requested", close_daily_goals.bind(true))
	_goals_panel.connect("claimed", _on_daily_goal_claimed)
	goals_overlay.closed.connect(_refresh_goals_button)
	return goals_overlay


func _open_daily_goals() -> void:
	if not GameState.home_season_field_open or not GameState.daily_goals_active():
		return
	if _stage_transitioning():
		return
	_close_basket_picker()
	_close_upgrades_sheet()
	var modal := _ensure_goals_modal()
	_goals_panel.call("rebuild")
	modal.open(true)
	GameState.mark_daily_goals_opened()


func close_daily_goals(animated: bool = true) -> void:
	if goals_overlay != null and goals_overlay.visible:
		goals_overlay.close(animated)


func is_daily_goals_open() -> bool:
	return goals_overlay != null and goals_overlay.visible


func get_goals_panel() -> VBoxContainer:
	return _goals_panel


func _on_daily_goal_claimed(_slot: int, _coins: int, _seeds: int) -> void:
	_refresh_goals_button()


func _sync_loadout_to_open_season() -> void:
	if not GameState.home_season_field_open:
		return
	var loadout := GameState.get_loadout_type()
	if loadout.is_empty():
		return
	var pool: Array[String] = SeedCatalog.types_for_season(GameState.home_season_field_id)
	if not pool.has(loadout):
		GameState.clear_loadout()


## Build 24 · E3: naljepnica sjemenke sedmice ispod dugmeta korpe (isti roditelj, TopChrome).
func _build_week_sticker() -> void:
	var chrome := field_basket.get_parent() as Control
	if chrome == null:
		return
	week_sticker = WeeklySeedSticker.new()
	chrome.add_child(week_sticker)
	week_sticker.position = field_basket.position + Vector2(0.0, float(UiHomeField.TILE) + UiHomeField.WEEK_STICKER_GAP)
	week_sticker.tapped.connect(_on_week_sticker_tapped)
	_week_bubble = NeedCoinsBubble.new()
	_week_bubble.name = "WeekBubble"
	_week_bubble.life_sec = WeeklySeedSticker.TIP_SEC
	_week_bubble.z_index = 40
	chrome.add_child(_week_bubble)


func _refresh_week_sticker() -> void:
	if week_sticker == null:
		return
	week_sticker.apply(GameState.weekly_seed_for(GameState.home_season_field_id), GameState.weekly_bloom_done())
	if not week_sticker.visible and _week_bubble != null:
		_week_bubble.hide_now()


func _on_week_sticker_tapped() -> void:
	if week_sticker == null or _week_bubble == null:
		return
	_week_bubble.show_need(week_sticker.tip_text(), Rect2(week_sticker.position, week_sticker.size), true)


## v2: korpa je plocica 180 ispod Gifta; bonus (+20 %, 9g) stoji na njoj, ne samo u pickeru.
func _refresh_basket_card() -> void:
	_refresh_week_sticker()
	if field_basket == null:
		return
	_basket_locked = not GameState.loadout_enabled()
	var type_id := GameState.get_loadout_type()
	var state := "locked" if _basket_locked else ("empty" if type_id.is_empty() else "chosen")
	field_basket.apply_state(state, type_id)
	# Build 22 P7: tačka kad picker nudi vrjednije sjeme koje još nisi vidio u korpi.
	field_basket.set_dot(state == "chosen" and GameState.has_better_basket_seed(GameState.home_season_field_id))
	# Jedini loop (prsten oko prazne korpe) radi samo na polju, u = 1 — ne u prelazu.
	if not GameState.home_season_field_open or _stage_transitioning():
		field_basket.stop_attention()


func _stage_transitioning() -> bool:
	return season_stage != null and bool(season_stage.call("is_field_transitioning"))


## Dok traje prelaz nijedna kontrola polja ne prima dodir (ni hub swipe).
func _ensure_transition_blocker() -> void:
	if field_overlay_inner == null or _transition_blocker != null:
		return
	_transition_blocker = Control.new()
	_transition_blocker.name = "TransitionBlocker"
	_transition_blocker.visible = false
	_transition_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_transition_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition_blocker.add_to_group(BLOCK_HUB_SWIPE_GROUP)
	field_overlay_inner.add_child(_transition_blocker)


## SeasonStage javlja pocetak i kraj prelaza kartica ↔ livada.
func on_field_transition_started(_opening: bool) -> void:
	if _transition_blocker:
		_transition_blocker.visible = true
	if field_basket:
		field_basket.stop_attention()
	_close_basket_picker()
	_close_upgrades_sheet()
	_close_wardrobe(false)


func on_field_transition_finished(opened: bool) -> void:
	if _transition_blocker:
		_transition_blocker.visible = false
	if opened:
		_refresh_basket_card()
		_prewarm_wardrobe_soon()


## Ormar se izgradi dok igrač gleda polje (pola sekunde poslije otvaranja), pa tap na „Looks"
## zatekne gotove kartice i sheet uđe bez trzaja (FIX-TEL-2).
func _prewarm_wardrobe_soon() -> void:
	if wardrobe_sheet == null or not is_inside_tree():
		return
	await get_tree().create_timer(0.5).timeout
	if not is_instance_valid(self) or not is_inside_tree() or wardrobe_sheet == null:
		return
	if not GameState.home_season_field_open or _stage_transitioning() or wardrobe_sheet.is_open():
		return
	wardrobe_sheet.prewarm(GameState.home_season_field_id)


func _sync_basket_attention() -> void:
	if field_basket == null:
		return
	if not GameState.home_season_field_open:
		field_basket.stop_attention()


func _on_basket_pressed() -> void:
	if _basket_locked or not GameState.loadout_enabled():
		if field_basket:
			field_basket.shake()
		if tutorial_hint_panel:
			tutorial_hint_panel.visible = true
			_show_basket_hint(true)
		return
	_open_basket_picker()


func _on_picker_dim_gui_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# Telefon: emulirani miš prati svaki dodir — tap ide samo kroz touch.
		tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT \
				and mb.device != InputEvent.DEVICE_ID_EMULATION
	elif event is InputEventScreenTouch:
		tapped = (event as InputEventScreenTouch).pressed
	if tapped:
		_dismiss_sheet(picker_panel, _close_basket_picker)


func _open_basket_picker() -> void:
	if not GameState.home_season_field_open:
		return
	if basket_picker_overlay == null or picker_list == null:
		return
	_rebuild_picker_list()
	_fit_picker_panel()
	_open_sheet(basket_picker_overlay, picker_panel, UiHomeField.SHEET_BASKET_H)
	GameState.mark_basket_seen(GameState.home_season_field_id)
	_refresh_basket_card()


func _close_basket_picker() -> void:
	if basket_picker_overlay:
		basket_picker_overlay.visible = false


func _rebuild_picker_list() -> void:
	if picker_list == null:
		return
	for child in picker_list.get_children():
		picker_list.remove_child(child)
		child.queue_free()
	var current := GameState.get_loadout_type()
	var seen: Array[String] = GameState.get_basket_candidates(GameState.home_season_field_id)
	if not current.is_empty() and not seen.has(current):
		GameState.clear_loadout()
		current = ""
	if picker_clear_button:
		picker_clear_button.configure("disabled" if current.is_empty() else "secondary", UiPopups.S_BASKET_CLEAR, false, UiPopups.icon("icon_basket"))
	_refresh_picker_subtitle()
	if seen.is_empty():
		picker_list.add_child(_basket_empty_card())
		return
	for type_id in seen:
		var tile := SeedTile.new().setup(
			type_id, GameState.get_seed_display_name(type_id), GameState.get_seed_rarity(type_id),
			false, type_id == current, UiHomeField.LOADOUT_SEED_BONUS_PCT
		)
		tile.set_week(GameState.is_weekly_seed(type_id))
		tile.clicked.connect(func() -> void: _on_basket_type_picked(type_id))
		picker_list.add_child(tile)


## FIX-TEL-9g · podnaslov kratko kaže pravilo: izabrana vrsta pada +LOADOUT_SEED_BONUS češće nego
## inače u runovima sezone polja; ostaje dok se ne očisti.
func _refresh_picker_subtitle() -> void:
	if picker_subtitle == null:
		return
	var def: SeasonDef = GameState.get_season_def(GameState.home_season_field_id)
	var season_name := def.display_name if def != null else "this season's"
	picker_subtitle.text = UiPopups.S_BASKET_SUB % [roundi(GameState.LOADOUT_SEED_BONUS * 100.0), season_name]


func picker_subtitle_text() -> String:
	return picker_subtitle.text if picker_subtitle != null else ""


## Prazna korpa: krem kartica preko pune širine (3 kolone mreže) — ikona sjemena + uputa.
## Puna širina sadržaja sheeta, inače natpis s prelomom lomi riječ po riječ (1326 → 1581).
func _basket_empty_card() -> Control:
	var card := PanelContainer.new()
	card.name = "BasketEmpty"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(1080.0 - SHEET_PAD.x - SHEET_PAD.z, 300.0)
	var sb := UiPopups._box(UiPopups.ROW_FILL, 32, 3, UiPopups.TRAY_EDGE)
	sb.content_margin_left = 40.0
	sb.content_margin_right = 40.0
	card.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	card.add_child(col)
	var ico := TextureRect.new()
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ico.texture = UiPopups.icon("icon_seed")
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.custom_minimum_size = Vector2(96, 96)
	ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ico)
	var lab := Label.new()
	lab.name = "EmptyText"
	lab.text = UiPopups.S_BASKET_EMPTY
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.custom_minimum_size.x = 1080.0 - SHEET_PAD.x - SHEET_PAD.z - 86.0
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_sheet_label(lab, 900, 40, UiPopups.OUTLINE)
	col.add_child(lab)
	return card


func _fit_picker_panel() -> void:
	if picker_panel == null:
		return
	picker_panel.offset_top = -float(UiHomeField.SHEET_BASKET_H)
	picker_panel.offset_bottom = 0.0


func _on_basket_clear_picked() -> void:
	GameState.clear_loadout()
	_refresh_basket_card()
	_close_basket_picker()


## ── Polje v2: cip izraslih, ulaz u nadogradnje, sheet ────────────────────────

## Peach tacka = bar jedna nadogradnja se moze kupiti sada (FIX-TEL-8e: ne zlatna — zlatna je raritet 3).
func _refresh_upgrades_button() -> void:
	if upgrades_button == null:
		return
	upgrades_button.visible = GameState.home_season_field_open
	if not upgrades_button.visible:
		return
	var season_id := GameState.upgrade_sheet_season_id()
	var ready := false
	for track in GameState.UPGRADE_TRACKS:
		if GameState.upgrade_button_state(track, season_id) == UiCamp.UP_CAN:
			ready = true
	upgrades_button.set_levels(
		GameState.get_upgrade_level("magnet", season_id),
		GameState.get_upgrade_level("loot", season_id),
		GameState.get_upgrade_level("twin", season_id),
		ready,
		GameState.get_upgrade_level("automerge", season_id)
	)


func _open_upgrades_sheet() -> void:
	if not GameState.home_season_field_open or upgrades_overlay == null:
		return
	_fit_upgrades_panel()
	_refresh_field_upgrades(true)
	_open_sheet(upgrades_overlay, upgrades_panel, UiHomeField.SHEET_UPGRADES_H)
	_start_boost_prewarm()


func _close_upgrades_sheet() -> void:
	if _boost_preview != null and is_instance_valid(_boost_preview) and _boost_preview.is_open():
		_boost_preview.close(false)
	_stop_boost_prewarm()
	if upgrades_overlay:
		upgrades_overlay.visible = false


func _on_upgrades_dim_gui_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# Telefon: emulirani miš prati svaki dodir — tap ide samo kroz touch.
		tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT \
				and mb.device != InputEvent.DEVICE_ID_EMULATION
	elif event is InputEventScreenTouch:
		tapped = (event as InputEventScreenTouch).pressed
	if tapped:
		_dismiss_sheet(upgrades_panel, _close_upgrades_sheet)


func _fit_upgrades_panel() -> void:
	if upgrades_panel == null:
		return
	upgrades_panel.offset_top = -float(UiHomeField.SHEET_UPGRADES_H)
	upgrades_panel.offset_bottom = 0.0


## Sheet sistema: ulaz y +h → 0 (320 ms cubic-out) + scrim fade; izlaz od trenutne pozicije
## nadolje (280 ms cubic-in). `_close_*` zatvara odmah (prelazi, kod); dodir ide kroz `_dismiss_sheet`.
func _open_sheet(overlay: Control, panel: Control, h: int) -> void:
	overlay.visible = true
	Sfx.play("ui_open")
	var dim := overlay.get_node_or_null("Dim") as CanvasItem
	if not is_inside_tree():
		return
	# SheetSlide (FIX-TEL-2): sadržaj se upravo izgradio — ulazak kreće dva frejma kasnije i
	# spor frejm ga uspori umjesto da preskoči put (trzaj Boosts / Basket na telefonu).
	var rest := overlay.size.y - float(h)
	SheetSlide.run(panel, rest + float(h), rest, UiPopups.ANIM.sheet_in, dim, UiPopups.ANIM.modal_in)


func _dismiss_sheet(panel: Control, close_fn: Callable) -> void:
	SheetSlide.stop_on(panel)
	var overlay := panel.get_parent() as Control
	if overlay == null or not overlay.visible or not is_inside_tree():
		close_fn.call()
		return
	var dim := overlay.get_node_or_null("Dim") as CanvasItem
	Sfx.play("ui_close")
	var t := create_tween().set_parallel()
	t.tween_property(panel, "position:y", overlay.size.y, UiMotion.dur(UiPopups.ANIM.sheet_out)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if dim:
		t.tween_property(dim, "modulate:a", 0.0, UiPopups.ANIM.sheet_out)
	t.chain().tween_callback(func() -> void:
		close_fn.call()
		panel.position.y = overlay.size.y - panel.size.y
		if dim:
			dim.modulate.a = 1.0
	)


## Povlačenje sheeta nadolje > 160 px zatvara; manje vraća na mjesto.
func _on_sheet_drag(event: InputEvent, panel: Control, close_fn: Callable) -> void:
	var overlay := panel.get_parent() as Control
	if overlay == null:
		return
	var rest := overlay.size.y - panel.size.y
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		var pressed: bool = event.pressed
		if (event is InputEventMouseButton) and (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
			return
		if pressed:
			_sheet_drag = {"panel": panel, "y0": event.position.y + panel.position.y, "start": panel.position.y}
		elif _sheet_drag.get("panel") == panel:
			var moved := panel.position.y - rest
			_sheet_drag = {}
			if moved > UiPopups.DRAG_CLOSE_PX:
				_dismiss_sheet(panel, close_fn)
			elif moved > 0.5:
				create_tween().tween_property(panel, "position:y", rest, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and _sheet_drag.get("panel") == panel:
		var y_abs: float = event.position.y + panel.position.y
		panel.position.y = maxf(rest, float(_sheet_drag.start) + y_abs - float(_sheet_drag.y0))


func _on_basket_type_picked(type_id: String) -> void:
	if GameState.set_loadout(type_id):
		Sfx.play("ui_toggle_on")
		_refresh_basket_card()
		_close_basket_picker()


## ── Ormar (design_handoff_wardrobe) ──────────────────────────────────────────
## Pločica „Looks" (876, 1265) u desnoj koloni, sheet 1326 iste porodice kao korpa,
## ApplyMoment poslije zatvaranja: Pip skok + prsten (slot vidljiv na polju) ili
## toast (slot koji se na polju ne vidi).

func _ensure_wardrobe() -> void:
	if wardrobe_button != null or field_overlay_inner == null:
		return
	wardrobe_button = FieldWardrobeButton.new()
	field_overlay_inner.add_child(wardrobe_button)
	wardrobe_button.size = Vector2(UiHomeField.WARDROBE_RECT.size)
	_place_wardrobe_button()
	field_overlay_inner.resized.connect(_place_wardrobe_button)
	wardrobe_button.clicked.connect(_open_wardrobe)
	_apply_toast = ApplyToast.new()
	_apply_toast.name = "ApplyToast"
	_apply_toast.z_index = FIELD_MSG_Z
	field_overlay_inner.add_child(_apply_toast)
	wardrobe_sheet = WardrobeSheet.new()
	add_child(wardrobe_sheet)
	wardrobe_sheet.close_finished.connect(_on_wardrobe_closed)
	wardrobe_sheet.shop_requested.connect(_on_wardrobe_shop)


## Pločica „Looks" drži razmak od donjeg reda: na stranici višoj od 1633 (visok telefon)
## spušta se s njim, inače ostane na sredini ekrana (FIX-TEL).
func _place_wardrobe_button() -> void:
	if wardrobe_button == null or field_overlay_inner == null:
		return
	var extra := maxf(0.0, field_overlay_inner.size.y - float(UiHomeField.PAGE.y))
	wardrobe_button.position = Vector2(UiHomeField.WARDROBE_RECT.position) + Vector2(0.0, extra)


func _refresh_wardrobe_button() -> void:
	if wardrobe_button == null:
		return
	_place_wardrobe_button()
	wardrobe_button.visible = _wardrobe_allowed() and not GameState.level_path_open
	wardrobe_button.modulate.a = 0.0 if GameState.level_path_open else 1.0
	wardrobe_button.set_dot(GameState.cosmetics.has_new())


func _wardrobe_allowed() -> bool:
	return GameState.home_season_field_open


# --- Build 23 · D3: vijenac pune livade (build-23/ember-fen-trofej.md) ---

func _ensure_meadow_trophy() -> void:
	if meadow_trophy != null or top_chrome == null:
		return
	meadow_trophy = MeadowTrophyBadge.new()
	meadow_trophy.name = "MeadowTrophy"
	meadow_trophy.visible = false
	top_chrome.add_child(meadow_trophy)
	meadow_trophy.clicked.connect(_on_meadow_trophy_clicked)
	var meadow := _season_field_node()
	if meadow != null and meadow.has_signal("grown_changed"):
		meadow.connect("grown_changed", _on_meadow_grown_changed)


func _season_field_node() -> Control:
	if season_stage == null:
		return null
	return season_stage.get_node_or_null("%SeasonField") as Control


## Livada je javila broj izraslih mjesta (gradnja polja, povratak iz Arene).
func _on_meadow_grown_changed(_grown: int, _total: int) -> void:
	_refresh_meadow_trophy()


## Vijenac stoji dok je polje sezone otvoreno i svih 13 mjesta izraslo. Ulaz (pop) jednom po
## sezoni u sesiji, samo dok nagrada čeka i samo na mirnom polju (u = 1, bez prelaza) — kad polje
## tek ulazi, vijenac ulazi s chromeom (alpha prelaza).
func _refresh_meadow_trophy() -> void:
	if meadow_trophy == null:
		return
	var sid := GameState.home_season_field_id
	var show := GameState.home_season_field_open and not sid.is_empty() and GameState.is_meadow_complete(sid)
	if not show:
		meadow_trophy.visible = false
		return
	var ready := GameState.meadow_trophy_ready(sid)
	if meadow_trophy.is_animating() and meadow_trophy.season_id == sid:
		return
	var was_shown := meadow_trophy.visible and meadow_trophy.season_id == sid
	meadow_trophy.setup(sid, ready)
	var trophy_top := MEADOW_TROPHY_TOP
	if season_stage != null and season_stage.has_method("tagline_bottom_in"):
		var tag_bottom := float(season_stage.call("tagline_bottom_in", top_chrome, sid))
		if is_finite(tag_bottom):
			trophy_top = maxf(trophy_top, tag_bottom + MEADOW_TROPHY_TAGLINE_GAP)
	meadow_trophy.position = Vector2((top_chrome.size.x - meadow_trophy.size.x) * 0.5, trophy_top)
	meadow_trophy.visible = true
	if not ready or was_shown or MeadowTrophyBadge.was_presented(sid):
		return
	var settled := not _stage_transitioning() and season_stage != null \
		and float(season_stage.call("transition_u")) >= 1.0
	if not settled:
		MeadowTrophyBadge.mark_presented(sid)
		return
	_pop_meadow_trophy_when_settled(sid)


## Novo izraslo cvijeće prvo izraste (0,08 s razmaka), pa vijenac uđe.
func _pop_meadow_trophy_when_settled(sid: String) -> void:
	MeadowTrophyBadge.mark_presented(sid)
	meadow_trophy.prepare_pop()
	var meadow := _season_field_node()
	var waited := 0.0
	await get_tree().create_timer(0.12).timeout
	while is_instance_valid(meadow) and meadow.has_method("is_any_flower_growing") \
			and bool(meadow.call("is_any_flower_growing")) and waited < MEADOW_TROPHY_WAIT:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	if not is_instance_valid(self) or meadow_trophy == null or meadow_trophy.season_id != sid:
		return
	meadow_trophy.pop_in()


func _on_meadow_trophy_clicked() -> void:
	if meadow_trophy == null or not GameState.home_season_field_open or _stage_transitioning():
		return
	var sid := GameState.home_season_field_id
	var coins := GameState.claim_meadow_trophy(sid)
	if coins <= 0:
		return
	Sfx.play("gift")
	Sfx.haptic(24)
	var at := meadow_trophy.get_global_transform_with_canvas() * meadow_trophy.pill_center()
	get_tree().call_group("meta_hub", "show_harvest_from", at, coins)
	meadow_trophy.play_claimed()
	if season_stage and season_stage.has_method("refresh"):
		season_stage.call("refresh")


## `slot` = kategorija Ormara (link iz Shop › Looksa otvara istu kategoriju); "" = NEW, inače Pip.
func _open_wardrobe(slot: String = "") -> void:
	if not GameState.home_season_field_open or wardrobe_sheet == null:
		return
	if _stage_transitioning():
		return
	_close_basket_picker()
	_close_upgrades_sheet()
	wardrobe_sheet.open(GameState.home_season_field_id, true, slot)


## Shop v2 · Looks → „Wardrobe": otvori polje aktivne sezone (bez prelaza) i Ormar na kategoriji Looksa.
func open_wardrobe_from_shop(slot: String = "") -> void:
	if not GameState.home_season_field_open and season_stage != null:
		season_stage.call("open_season_field", GameState.active_season_id, false)
	# Polje i prelaz stranice moraju stati (ranije fiksno 4 frejma: dok se polje još otvaralo,
	# _open_wardrobe je tiho odustao i link iz Looksa nije otvorio Ormar). Najviše ~2 s.
	for _i in 120:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if GameState.home_season_field_open and not _stage_transitioning():
			break
	_open_wardrobe(slot)


func _close_wardrobe(animated: bool = true) -> void:
	if wardrobe_sheet != null and wardrobe_sheet.is_open():
		wardrobe_sheet.close(animated)


## Zatvaranje van ekrana (igrač je na drugoj stranici): bez zvuka, toasta i animacije na polju.
func _close_wardrobe_quietly() -> void:
	_wardrobe_quiet = true
	_close_wardrobe(false)
	_wardrobe_quiet = false


func is_wardrobe_open() -> bool:
	return wardrobe_sheet != null and wardrobe_sheet.is_open()


## Redizajn 2027-01: Ormar oblači na tap (zvuk i poruka su bili u Ormaru) — ovdje samo Pip na polju
## pokaže novi izgled (ApplyMoment), ako se promijenilo nešto što se vidi na polju.
func _on_wardrobe_closed(changed: Array) -> void:
	_refresh_wardrobe_button()
	if changed.is_empty() or not GameState.home_season_field_open or _wardrobe_quiet:
		return
	var slots := {}
	for sd in CosmeticCatalog.slots():
		slots[str(sd.get("id", ""))] = sd
	if UiWardrobe.changed_on_field(changed, slots):
		var meadow := season_stage.get_node_or_null("%SeasonField") if season_stage else null
		if meadow != null and meadow.has_method("play_apply_moment"):
			meadow.call("play_apply_moment")


## ShopLink: zatvori (= snimi) i otvori Shop · Looks na istom slotu.
func _on_wardrobe_shop(slot_id: String, item_id: String = "") -> void:
	_close_wardrobe(false)
	var hubs := get_tree().get_nodes_in_group("meta_hub")
	if hubs.is_empty():
		SceneRouter.change_to(GameState.SCENE_SHOP)
		return
	var hub := hubs[0]
	hub.call("go_to_page", MetaHubPages.SHOP)
	for _i in 30:
		await get_tree().process_frame
		var swipe := hub.get_node_or_null("RootVBox/SwipePager")
		var host: Node = swipe.call("get_pages_host") if swipe and swipe.has_method("get_pages_host") else null
		var shop := host.get_node_or_null("Page_%d" % MetaHubPages.SHOP) if host else null
		if shop != null and shop.has_method("show_cosmetic_slot"):
			shop.call("show_cosmetic_slot", slot_id, item_id)
			return


## ApplyToast: centar x 540, y 1110, h 100 · 44/900 krem na TOAST_BG · 2,6 s.
class ApplyToast extends Control:
	var text: String = ""
	var icon: Texture2D = null
	## "lock" = zlatni disk (zaključano), "check" = mint; "" = krem.
	var glyph: String = ""
	var _tween: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	## H7 · toast sistema (design_handoff_popups): pilula s ikonom slota na kremastom disku.
	## `y` / `hold` < 0 = Ormar (1110, 2,6 s).
	func show_text(t: String, p_icon: Texture2D = null, p_glyph: String = "", y: float = -1.0, hold: float = -1.0) -> void:
		text = t
		icon = p_icon
		glyph = p_glyph
		size = Vector2(PopupToast.pill_width(text, icon != null or not glyph.is_empty()), UiPopups.TOAST_H)
		position = Vector2(540.0 - size.x * 0.5, float(UiWardrobe.TOAST_Y) if y < 0.0 else y)
		visible = true
		modulate.a = 0.0
		if _tween != null and _tween.is_valid():
			_tween.kill()
		UiPopups.tween_toast_in(self)
		_tween = create_tween()
		_tween.tween_interval(UiPopups.ANIM.toast_in + (UiWardrobe.T_TOAST_HOLD if hold < 0.0 else hold))
		_tween.tween_property(self, "modulate:a", 0.0, UiPopups.ANIM.toast_out)
		_tween.tween_callback(func() -> void: visible = false)
		queue_redraw()

	func _draw() -> void:
		PopupToast.draw_pill(self, Rect2(Vector2.ZERO, size), text, icon, glyph)
