extends Control

## Camp (design_handoff_camp · smjer 1b): hero sljedece besplatne sezone gore,
## sekcija Seeds | Flowers s jednim Trade barom dolje. Pravila: tap = 1 komad,
## drzanje = 10/s s auto prelazom na sljedeci tip; drzanje staje na granici
## ★3 cvijeca koje sljedeca sezona trazi (tap prodaje dalje).

const PICKUP_ASSETS := preload("res://scripts/visual/pickup_assets.gd")
const SAFE_AREA := preload("res://scripts/ui/safe_area_helper.gd")
const TEXT_LAYOUT := preload("res://scripts/ui/ui_text_layout.gd")
const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")

const TRADE_HOLD_RATE := 10.0
## Save ide na otpuštanje, plus periodično da dug hold ne izgubi puno.
## FIX-TEL-2: save usred držanja je 20+ ms zastoja svake 3 s — sada tek na 150 trejdova (15 s);
## puštanje dugmeta snima odgođeno (GameState.save_player_save_soon), izlazak iz Campa odmah.
const TRADE_SAVE_EVERY := 150

@onready var root_vbox: VBoxContainer = %RootVBox
@onready var header_panel: PanelContainer = %HeaderPanel
@onready var home_button: UiClickButton = %HomeButton
@onready var collection_button: UiClickButton = %CollectionButton
@onready var collection_badge: Label = %CollectionBadge
@onready var settings_button: UiClickButton = %SettingsButton
@onready var resource_bar: HBoxContainer = %ResourceBar
@onready var wallet_icon: TextureRect = %WalletIcon
@onready var seeds_icon: TextureRect = %SeedsIcon
@onready var coins_label: Label = %CoinsLabel
@onready var seeds_label: Label = %SeedsLabel
@onready var season_link_card: PanelContainer = %SeasonLinkCard
@onready var stash_section: PanelContainer = %StashSection
@onready var seeds_tab: CampStashTab = %SeedsTab
@onready var flowers_tab: CampStashTab = %FlowersTab
@onready var stash_scroll: ScrollContainer = %StashScroll
@onready var seed_bag_grid: GridContainer = %SeedBagGrid
@onready var crystal_grid: GridContainer = %CrystalGrid
@onready var empty_state: VBoxContainer = %EmptyState
@onready var empty_art: PanelContainer = %EmptyArt
@onready var empty_icon: TextureRect = %EmptyIcon
@onready var empty_title: Label = %EmptyTitle
@onready var empty_cta: CampButton = %EmptyCta
@onready var exchange_bar: CampTradeBar = %ExchangeBar
@onready var exchange_button: CampButton = %ExchangeButton
@onready var footer_bar: MarginContainer = %FooterBar
@onready var merge_button: UiClickButton = %MergeButton
@onready var play_button: UiClickButton = %PlayButton

var _meta_hub_embedded: bool = false
var _active_tab: String = UiCamp.TAB_SEEDS
var _selected_trade_type: String = ""
var _selected_crystal_type: String = ""
var _force_default_trade_select: bool = false
var _force_default_crystal_select: bool = false
## Potpis zadnje izgrađenih gridova (_rebuild_*): isti sadržaj = bez novih čipova.
var _seed_grid_sig: String = ""
var _crystal_grid_sig: String = ""
var _pending_trade_save: bool = false
var _trades_since_save: int = 0
var _hold_repeating: bool = false
var _hold_sold: int = 0
var _tab_tween: Tween
## FIX-TEL-9d · boost bez resursa: šta fali (GameState.upgrade_shortfall), duh čip, oblačić.
var _missing_req: Dictionary = {}
var _missing_on: bool = false
var _missing_token: int = 0
var _missing_ghost: CampGhostChip = null
var _missing_bubble: CoachBubble = null
## Build 21 (P10 / 10b + g4): Flowers = Recommended to sell (CrystalGrid = višak) + Not recommended
## to sell (KeptGrid = rezerva). Ista vrsta može biti u obje — izbor pamti i sekciju.
var _selected_crystal_kept: bool = false
var kept_grid: GridContainer
var _seeds_head: CampSectionHeader
var _extra_head: CampSectionHeader
var _kept_head: CampSectionHeader
var _extra_empty: Label
var _kept_split: Control
var _head_gaps: Dictionary = {}
var _sell_modal: PopupModal = null
var _sell_totals: Dictionary = {}
var _jump_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_apply_stash_layout)
	_meta_hub_embedded = bool(get_meta("meta_hub_embedded", false))
	GameState.ensure_loot_in_camp_bag()
	_setup_stash()
	_setup_trade_button()
	home_button.clicked.connect(_on_main_menu_pressed)
	collection_button.clicked.connect(_on_collection_pressed)
	settings_button.clicked.connect(_on_settings_pressed)
	play_button.clicked.connect(_on_play_pressed)
	merge_button.clicked.connect(_on_merge_pressed)
	_setup_resource_icons()
	_setup_typography()
	_setup_safe_area()
	_apply_hub_chrome()
	_force_default_trade_select = true
	_force_default_crystal_select = true
	if _meta_hub_embedded:
		call_deferred("_refresh_ui")
	else:
		_refresh_ui()
	if (
		not _meta_hub_embedded
		and GameState.should_offer_merge_arena()
		and GameState.should_prompt_merge_tutorial()
	):
		call_deferred("_on_merge_pressed")


func _setup_stash() -> void:
	var meadow := get_node_or_null("MeadowBg") as ColorRect
	if meadow:
		meadow.color = UiCamp.PAGE_BG
	stash_section.add_theme_stylebox_override("panel", UiCamp.section_style())
	seeds_tab.setup(UiCamp.TAB_SEEDS)
	flowers_tab.setup(UiCamp.TAB_FLOWERS)
	seeds_tab.tab_pressed.connect(_on_tab_pressed)
	flowers_tab.tab_pressed.connect(_on_tab_pressed)
	empty_cta.set_styles(UiCamp.empty_cta_style(), UiCamp.empty_cta_style(true))
	empty_cta.set_fonts(UiCamp.FONT_EMPTY_CTA)
	empty_cta.set_ink(UiCamp.INK)
	empty_cta.custom_minimum_size.y = UiCamp.EMPTY_CTA_H
	empty_cta.clicked.connect(_on_empty_cta_pressed)
	UiCamp.style_label(empty_title, UiCamp.FONT_EMPTY_TITLE, UiCamp.INK)
	_ensure_grid_top_pad()
	_build_sections()
	stash_scroll.gui_input.connect(_on_scroll_gui_input)


func _setup_trade_button() -> void:
	# Prodaja pušta coin (penje ton dok se drži) — bez tapa ispod njega.
	exchange_button.tap_sfx = ""
	exchange_button.auto_repeat = true
	exchange_button.auto_repeat_rate = TRADE_HOLD_RATE
	exchange_button.ghost_when_disabled = false
	exchange_button.repeat_guard = _can_repeat_trade
	exchange_button.clicked.connect(_on_exchange_pressed)
	exchange_button.press_ended.connect(_on_trade_press_ended)
	exchange_button.repeat_blocked.connect(_on_trade_repeat_blocked)


func _on_scroll_gui_input(event: InputEvent) -> void:
	var dy := DRAG_SCROLL.drag_delta(event)
	if is_zero_approx(dy):
		return
	DRAG_SCROLL.apply(stash_scroll, dy)
	stash_scroll.accept_event()


func _exit_tree() -> void:
	_flush_trade_save()


func _flush_trade_save() -> void:
	if not _pending_trade_save:
		return
	_pending_trade_save = false
	_trades_since_save = 0
	GameState.save_player_save()


func _save_trade_soon() -> void:
	if not _pending_trade_save:
		return
	_pending_trade_save = false
	_trades_since_save = 0
	GameState.save_player_save_soon()


func _mark_trade_save() -> void:
	_pending_trade_save = true
	_trades_since_save += 1
	if _trades_since_save >= TRADE_SAVE_EVERY:
		_flush_trade_save()


func _setup_resource_icons() -> void:
	var coin_tex := PICKUP_ASSETS.get_coin_texture()
	if wallet_icon and coin_tex:
		wallet_icon.texture = coin_tex
	var seed_tex := PICKUP_ASSETS.get_seed_texture()
	if seeds_icon and seed_tex:
		seeds_icon.texture = seed_tex


func _setup_typography() -> void:
	if coins_label:
		TEXT_LAYOUT.stat_label(coins_label)
	if seeds_label:
		TEXT_LAYOUT.stat_label(seeds_label)


func _setup_safe_area() -> void:
	if header_panel and not _meta_hub_embedded:
		SAFE_AREA.apply_top_margin(header_panel, 8.0)
		SAFE_AREA.apply_horizontal_margins(header_panel)
	if footer_bar:
		SAFE_AREA.apply_bottom_margin(footer_bar, 4.0 if _meta_hub_embedded else 8.0)


func _apply_hub_chrome() -> void:
	var show_local_chrome := not _meta_hub_embedded
	for node in [header_panel, home_button, settings_button, collection_button, resource_bar, footer_bar]:
		if node:
			(node as Control).visible = show_local_chrome
	if root_vbox:
		root_vbox.offset_bottom = 0.0 if _meta_hub_embedded else -72.0
		if footer_bar and not _meta_hub_embedded:
			footer_bar.offset_top = -72.0


func set_meta_hub_mode(enabled: bool) -> void:
	_meta_hub_embedded = enabled
	_apply_hub_chrome()


func refresh_for_meta_hub() -> void:
	_force_default_trade_select = true
	_force_default_crystal_select = true
	# Camp se otvara s već otvorenim Flowers: igrač vidi višak — tačka se gasi.
	if _on_flowers():
		GameState.mark_flower_extra_seen()
	_refresh_ui()


func _notify_hub_chrome() -> void:
	if not _meta_hub_embedded or not is_inside_tree():
		return
	get_tree().call_group("meta_hub", "refresh_top_bar")


func _refresh_ui(_status: String = "") -> void:
	_refresh_wallet_labels()
	if season_link_card and season_link_card.has_method("refresh"):
		season_link_card.call("refresh")
	_rebuild_seed_bag_grid()
	_rebuild_crystal_grid()
	_refresh_stash_view()
	_refresh_collection_badge()
	_notify_hub_chrome()


func _refresh_garden_card() -> void:
	_rebuild_seed_bag_grid()
	_refresh_stash_view()


func _refresh_crystal_card() -> void:
	_rebuild_crystal_grid()
	_refresh_stash_view()


# --- Tabovi i raspored ---

func _on_flowers() -> bool:
	return _active_tab == UiCamp.TAB_FLOWERS


func _selected_type() -> String:
	return _selected_crystal_type if _on_flowers() else _selected_trade_type


func _count_of(type_id: String) -> int:
	var source: Dictionary = GameState.garden_crystal_stash if _on_flowers() else GameState.seed_bag
	return int(source.get(type_id, 0))


func _on_tab_pressed(kind: String) -> void:
	if kind == _active_tab:
		return
	if exchange_button.is_holding():
		exchange_button.end_press()
	_active_tab = kind
	stash_scroll.scroll_vertical = 0
	if _on_flowers():
		GameState.mark_flower_extra_seen()
		_notify_hub_chrome()
	_refresh_stash_view()
	_play_tab_change()


func _play_tab_change() -> void:
	if not is_inside_tree():
		return
	if _tab_tween:
		_tab_tween.kill()
	var nodes := _tab_nodes(_on_flowers())
	# Reduce motion (audit b24): prelaz taba ~55 % vremena (UiMotion.dur), kao stranice huba.
	var sec := UiMotion.dur(UiCamp.T_TAB_CHANGE)
	_tab_tween = create_tween()
	_tab_tween.set_parallel(true)
	_tab_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for n in nodes:
		var c := n as Control
		c.modulate.a = 0.0
		c.position.x = UiCamp.TAB_SLIDE_PX
		_tab_tween.tween_property(c, "modulate:a", 1.0, sec)
		_tab_tween.tween_property(c, "position:x", 0.0, sec)


## Čvorovi liste jednog taba (zaglavlja, gridovi) — prelaz taba ih pomjera zajedno.
func _tab_nodes(flowers: bool) -> Array:
	var out: Array = []
	var list: Array = (
		[_extra_head, _head_gaps.get(UiCamp.HEAD_EXTRA), _extra_empty, crystal_grid, _kept_split,
			_kept_head, _head_gaps.get(UiCamp.HEAD_KEPT), kept_grid]
		if flowers
		else [_seeds_head, _head_gaps.get(UiCamp.HEAD_SEEDS), seed_bag_grid]
	)
	for n in list:
		if n != null:
			out.append(n)
	return out


## Tabovi, prazno stanje, Trade bar i visina grida — bez rebuilda chipova.
func _refresh_stash_view() -> void:
	var flowers := _on_flowers()
	var seed_types := seed_bag_grid.get_child_count()
	var flower_types := _flower_type_count()
	seeds_tab.set_active(not flowers)
	flowers_tab.set_active(flowers)
	seeds_tab.set_count(seed_types)
	flowers_tab.set_count(flower_types)
	# Build 21 (P10): tačka na tabu Flowers — novi višak koji igrač još nije vidio.
	flowers_tab.set_notify(GameState.has_new_flower_extra())
	var empty := (flower_types if flowers else seed_types) == 0
	# FIX-TEL-9d: duh čip (cvijeta nema) stoji u listi i kad je tab inače prazan.
	var ghost := _missing_ghost_row()
	var ghost_on := ghost != null and flowers
	if ghost != null:
		ghost.visible = ghost_on
	var show_flowers := flowers and (not empty or ghost_on)
	var extra_n := crystal_grid.get_child_count()
	var kept_on := show_flowers and (kept_grid.get_child_count() > 0 or ghost_on)
	_set_head_visible(_seeds_head, UiCamp.HEAD_SEEDS, not flowers and not empty)
	seed_bag_grid.visible = not flowers
	_set_head_visible(_extra_head, UiCamp.HEAD_EXTRA, show_flowers)
	_extra_empty.visible = show_flowers and extra_n == 0
	crystal_grid.visible = flowers and extra_n > 0
	_kept_split.visible = kept_on
	_set_head_visible(_kept_head, UiCamp.HEAD_KEPT, kept_on)
	kept_grid.visible = kept_on
	if show_flowers:
		_sync_section_heads()
	empty_state.visible = empty and not ghost_on
	stash_scroll.visible = not empty or ghost_on
	# Nema sta prodati — traka ne stoji prazna ispod praznog taba.
	exchange_bar.visible = not empty
	if empty and not ghost_on:
		_apply_empty_state(flowers)
	elif not empty:
		_refresh_trade_bar()
	_apply_stash_layout()


func _set_head_visible(head: CampSectionHeader, kind: String, on: bool) -> void:
	head.visible = on
	var gap := _head_gaps.get(kind) as Control
	if gap != null:
		gap.visible = on


## Broj vrsta cvijeća (vrsta u obje sekcije se broji jednom).
func _flower_type_count() -> int:
	var n := 0
	var stash := GameState.active_season_stash()
	for type_id in stash:
		if int(stash[type_id]) > 0:
			n += 1
	return n


## Zbir na Sell all extra i tinta zaglavlja rezerve (sezona prvog čipa rezerve).
func _sync_section_heads() -> void:
	var totals := GameState.flower_extra_totals()
	_extra_head.set_coins(int(totals.get("coins", 0)))
	var tint := ""
	var boost := false
	for chip in kept_grid.get_children():
		var info: Dictionary = _reserve_map().get((chip as CampStashChip).get_type_id(), {})
		if info.is_empty():
			continue
		boost = int(info.get("season_need", 0)) <= 0
		tint = str(info.get("sheet_season_id", "")) if boost else str(info.get("season_id", ""))
		break
	if tint.is_empty():
		var next_id := GameState.next_locked_free_id()
		tint = next_id if not next_id.is_empty() else GameState.active_season_id
		boost = next_id.is_empty()
	_kept_head.set_tint(tint, boost)


func _apply_empty_state(flowers: bool) -> void:
	empty_art.add_theme_stylebox_override("panel", UiCamp.empty_art_style(not flowers))
	empty_icon.texture = (
		UiAssets.get_chrome_icon("icon_flower") if flowers else UiAssets.get_chrome_icon("icon_seed")
	)
	# Bez rečenice ispod naslova — CTA vec kaze odakle stvari dolaze (v2).
	empty_title.text = "No flowers yet" if flowers else "Your bag is empty"
	# Strelica je SVG ikona (icon_external), ne znak „↗" u tekstu: font igre ga nema, pa ga je
	# telefon crtao svojim sistemskim fontom (druga, „stara" ikona — FIX-TEL 2026-11).
	empty_cta.set_text("Merge in Arena" if flowers else "Open meadow")
	empty_cta.set_icon(UiAssets.get_chrome_icon("icon_external"), UiCamp.EMPTY_CTA_ICON, true)


## v2: sekcija je uvijek iste visine (1253 s karticom sezone, 1549 bez nje), pa
## nema rupe u sredini stranice. Lista uzima ostatak i skrola kad ima vise redova.
func _apply_stash_layout() -> void:
	var hero := season_link_card.visible
	# Visok telefon: stranica je viša od 1633 — sekcija (lista + Trade bar) ide do dna.
	# Samo u hubu: tamo je visina stranice zadana izvana (samostalna scena je cijeli ekran).
	var extra := maxf(0.0, size.y - float(UiCamp.PAGE_H)) if _meta_hub_embedded else 0.0
	var want := float(UiCamp.section_height(hero)) + extra
	if not is_equal_approx(stash_section.custom_minimum_size.y, want):
		stash_section.custom_minimum_size.y = want
	stash_section.size_flags_vertical = Control.SIZE_FILL


# --- Chipovi ---

func _clear_grid(grid: GridContainer) -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()


func _validate_trade_selection() -> void:
	if _selected_trade_type.is_empty():
		return
	if int(GameState.seed_bag.get(_selected_trade_type, 0)) >= 1:
		return
	# Depleted type — fall back to next remaining in ASC order (first entry).
	_selected_trade_type = GameState.first_exchangeable_type_in_bag()


func _validate_crystal_selection() -> void:
	var type_id := _selected_crystal_type
	if type_id.is_empty():
		return
	var have := int(GameState.garden_crystal_stash.get(type_id, 0))
	if have >= 1:
		var extra := GameState.flower_extra(type_id)
		if extra > 0:
			# Tap na rezervu dok te vrste ima viška: prodaja prvo troši višak.
			_selected_crystal_kept = false
			return
		if _selected_crystal_kept:
			return
		# Build 22 (izmjena 5): višak ove vrste je potrošen → sljedeći višak, rezerva tek kad viška nema.
		var pick := _first_crystal_pick()
		_selected_crystal_type = str(pick[0])
		_selected_crystal_kept = bool(pick[1])
		return
	var first := _first_crystal_pick()
	_selected_crystal_type = str(first[0])
	_selected_crystal_kept = bool(first[1])


## [type_id, kept] prvog čipa: prvi višak, pa prva rezerva; ["", false] kad cvijeća nema.
func _first_crystal_pick() -> Array:
	var entries := _crystal_entries()
	if entries.is_empty():
		return ["", false]
	return [str(entries[0].get("type_id", "")), bool(entries[0].get("kept", false))]


func _next_type_after(entries_before: Array, depleted_type: String, source: Dictionary) -> String:
	var idx := -1
	for i in entries_before.size():
		if str(entries_before[i].get("type_id", "")) == depleted_type:
			idx = i
			break
	for i in range(idx + 1, entries_before.size()):
		var tid := str(entries_before[i].get("type_id", ""))
		if int(source.get(tid, 0)) >= 1:
			return tid
	for i in range(0, maxi(idx, 0)):
		var tid := str(entries_before[i].get("type_id", ""))
		if int(source.get(tid, 0)) >= 1:
			return tid
	return ""


## Grid se gradi iznova samo kad se stavke promijene (perf 2026-10-09: svaki ulaz u Camp je
## brisao i pravio sve čipove — 18 ms + 10 ms prvog frejma, pa je swipe na Camp štekao).
## Isti sadržaj = samo nova selekcija.
func _rebuild_seed_bag_grid() -> void:
	var entries := GameState.get_seed_bag_entries()
	if _force_default_trade_select:
		_force_default_trade_select = false
		_selected_trade_type = str(entries[0].get("type_id", "")) if not entries.is_empty() else ""
	else:
		_validate_trade_selection()
	var sig := var_to_str(entries)
	if sig == _seed_grid_sig and seed_bag_grid.get_child_count() == entries.size():
		for chip in seed_bag_grid.get_children():
			(chip as CampStashChip).set_selected(chip.get_type_id() == _selected_trade_type)
		return
	_seed_grid_sig = sig
	_clear_grid(seed_bag_grid)
	for entry in entries:
		var type_id := str(entry.get("type_id", ""))
		var chip := CampStashChip.new()
		seed_bag_grid.add_child(chip)
		chip.setup(
			"seed", type_id, int(entry.get("count", 0)), str(entry.get("display_name", "")),
			int(entry.get("rarity", 1)), GameState.seed_exchange_coins_per_seed(type_id)
		)
		chip.chip_pressed.connect(_on_seed_chip_pressed)
		chip.set_selected(type_id == _selected_trade_type)


func _rebuild_crystal_grid() -> void:
	var extra := GameState.flower_extra_entries()
	var kept := GameState.flower_kept_entries()
	if _force_default_crystal_select:
		_force_default_crystal_select = false
		var first := _first_crystal_pick()
		_selected_crystal_type = str(first[0])
		_selected_crystal_kept = bool(first[1])
	else:
		_validate_crystal_selection()
	# Potpis nosi i rezerve (sezona + boostovi): novi level boosta ili nova sezona = rebuild.
	var sig := var_to_str([extra, kept])
	if (
		sig == _crystal_grid_sig
		and crystal_grid.get_child_count() == extra.size()
		and kept_grid.get_child_count() == kept.size()
	):
		_refresh_chip_selection()
		return
	_crystal_grid_sig = sig
	_clear_grid(crystal_grid)
	_clear_grid(kept_grid)
	var reserve := _reserve_map()
	for entry in extra:
		var chip := _make_flower_chip(crystal_grid, entry)
		chip.chip_pressed.connect(_on_crystal_chip_pressed)
		chip.set_reserved(false)
	for entry in kept:
		var chip := _make_flower_chip(kept_grid, entry)
		chip.chip_pressed.connect(_on_kept_chip_pressed)
		var info: Dictionary = reserve.get(str(entry.get("type_id", "")), {})
		chip.set_kept(true, str(info.get("target", "")))
		_apply_reserve_to_chip(chip, reserve)
	_refresh_chip_selection()


func _make_flower_chip(grid: GridContainer, entry: Dictionary) -> CampStashChip:
	var type_id := str(entry.get("type_id", ""))
	var chip := CampStashChip.new()
	grid.add_child(chip)
	chip.setup(
		"flower", type_id, int(entry.get("count", 0)), str(entry.get("display_name", "")),
		int(entry.get("rarity", 1)), GameState.crystal_exchange_coins_for_type(type_id)
	)
	return chip


func _on_seed_chip_pressed(type_id: String) -> void:
	if int(GameState.seed_bag.get(type_id, 0)) < 1:
		return
	_selected_trade_type = type_id
	_refresh_chip_selection()
	_refresh_trade_bar()
	_apply_stash_layout()


func _on_crystal_chip_pressed(type_id: String) -> void:
	if GameState.flower_extra(type_id) < 1:
		return
	_select_crystal(type_id, false)


## Čip rezerve: dok gore ima viška iste vrste, izbor skoči na gornji čip (prodaja prvo troši višak).
func _on_kept_chip_pressed(type_id: String) -> void:
	if int(GameState.garden_crystal_stash.get(type_id, 0)) < 1:
		return
	if GameState.flower_extra(type_id) > 0:
		_select_crystal(type_id, false)
		_jump_to_extra(type_id)
		return
	_select_crystal(type_id, true)


func _select_crystal(type_id: String, kept: bool) -> void:
	_selected_crystal_type = type_id
	_selected_crystal_kept = kept
	_refresh_chip_selection()
	_refresh_trade_bar()
	_apply_stash_layout()


func _flower_chip(type_id: String, kept: bool) -> CampStashChip:
	var grid := kept_grid if kept else crystal_grid
	if grid == null:
		return null
	for chip in grid.get_children():
		if not chip.is_queued_for_deletion() and (chip as CampStashChip).get_type_id() == type_id:
			return chip as CampStashChip
	return null


## Skok izbora: lista se pomakne do gornjeg čipa (0,18 s), čip skoči i bljesne (0,24 s).
## Reduce motion: samo izbor i pomak liste.
func _jump_to_extra(type_id: String) -> void:
	var chip := _flower_chip(type_id, false)
	if chip == null:
		return
	var lists := crystal_grid.get_parent() as Control
	var top := chip.get_global_rect().position.y - lists.get_global_rect().position.y
	var view := stash_scroll.size.y
	var cur := float(stash_scroll.scroll_vertical)
	var want := cur
	if top < cur + UiCamp.GRID_TOP_PAD:
		want = top - UiCamp.GRID_TOP_PAD
	elif top + chip.size.y > cur + view - UiCamp.GRID_TOP_PAD:
		want = top + chip.size.y - view + UiCamp.GRID_TOP_PAD
	var max_scroll := maxf(0.0, lists.size.y - view)
	want = clampf(want, 0.0, max_scroll)
	if _jump_tween:
		_jump_tween.kill()
	if is_equal_approx(want, cur) or not UiMotion.fx() or not is_inside_tree():
		stash_scroll.scroll_vertical = int(want)
		chip.play_jump()
		return
	_jump_tween = create_tween()
	_jump_tween.tween_property(stash_scroll, "scroll_vertical", int(want), UiCamp.T_JUMP_SCROLL) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_jump_tween.tween_callback(chip.play_jump)


func _refresh_chip_selection() -> void:
	for chip in seed_bag_grid.get_children():
		(chip as CampStashChip).set_selected(chip.get_type_id() == _selected_trade_type)
	for chip in crystal_grid.get_children():
		(chip as CampStashChip).set_selected(
			not _selected_crystal_kept and chip.get_type_id() == _selected_crystal_type
		)
	if kept_grid != null:
		for chip in kept_grid.get_children():
			(chip as CampStashChip).set_selected(
				_selected_crystal_kept and chip.get_type_id() == _selected_crystal_type
			)


## Build 21 (P10): poslije trejda — višak / rezerva svakog čipa iz stasha; prazan čip izlazi.
## Novi čipovi ne nastaju (prodaja samo smanjuje), pa nema rebuilda.
func _sync_crystal_chips() -> void:
	var reserve := _reserve_map()
	for child in crystal_grid.get_children():
		var chip := child as CampStashChip
		var n := GameState.flower_extra(chip.get_type_id())
		if n < 1:
			crystal_grid.remove_child(chip)
			chip.queue_free()
		else:
			chip.set_count(n)
	for child in kept_grid.get_children():
		var chip := child as CampStashChip
		var n := GameState.flower_kept(chip.get_type_id())
		if n < 1:
			kept_grid.remove_child(chip)
			chip.queue_free()
		else:
			chip.set_count(n)
			_apply_reserve_to_chip(chip, reserve)
	_validate_crystal_selection()


## Tokom trgovanja broj chipova može samo padati — rebuild nije potreban.
func _sync_chip_counts(grid: GridContainer, source: Dictionary) -> void:
	for child in grid.get_children():
		var chip := child as CampStashChip
		var count := int(source.get(chip.get_type_id(), 0))
		if count < 1:
			grid.remove_child(chip)
			chip.queue_free()
		else:
			chip.set_count(count)


# --- Rezervisano ★3 cvijece ---

## Build 21 (P10): lista čipova Flowers — prvo višak (Recommended to sell, vrijednost pa ime),
## pa rezerva (Not recommended to sell: boostovi, pa ★3 sljedeće sezone). `kept` kaže sekciju.
func _crystal_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in GameState.flower_extra_entries():
		var d: Dictionary = e.duplicate()
		d["kept"] = false
		out.append(d)
	for e in GameState.flower_kept_entries():
		var d: Dictionary = e.duplicate()
		d["kept"] = true
		out.append(d)
	return out


## Rezerve po vrsti — GameState (FlowerExtraDomain): sljedeći nivo boostova svih otključanih
## sezona + ★3 sljedeće besplatne sezone. Ranije je ovo bilo ovdje, samo za sezonu sheeta.
func _reserve_map() -> Dictionary:
	return GameState.flower_reserve_map()


func _reserve_for(type_id: String) -> Dictionary:
	if not _on_flowers() or type_id.is_empty():
		return {}
	return _reserve_map().get(type_id, {})


func _apply_reserve_to_chip(chip: CampStashChip, reserves: Dictionary) -> void:
	var type_id := chip.get_type_id()
	var info: Dictionary = reserves.get(type_id, {})
	if info.is_empty():
		chip.set_reserved(false)
		return
	if not chip.is_kept_chip():
		chip.set_reserved(false)
		return
	var have := int(GameState.garden_crystal_stash.get(type_id, 0))
	var need := int(info.get("need", 0))
	var boost_only := int(info.get("season_need", 0)) <= 0
	var tint_id := str(info.get("sheet_season_id", "")) if boost_only else str(info.get("season_id", ""))
	chip.set_reserved(true, have, need, tint_id, have == need, boost_only)


## Guard prije svakog auto-tika: drzanje ne smije odvesti rezervisani tip ispod granice.
func _can_repeat_trade() -> bool:
	var type_id := _selected_type()
	if type_id.is_empty():
		return false
	var reserve := _reserve_for(type_id)
	if reserve.is_empty():
		return true
	return _count_of(type_id) - 1 >= int(reserve.get("need", 0))


# --- Trade ---

func _trade_state() -> String:
	var type_id := _selected_type()
	if type_id.is_empty() or _count_of(type_id) < 1:
		return UiCamp.TRADE_DISABLED
	var reserve := _reserve_for(type_id)
	if not reserve.is_empty():
		var have := _count_of(type_id)
		var need := int(reserve.get("need", 0))
		if have == need:
			return UiCamp.TRADE_HOLD_STOP
		if have < need:
			return UiCamp.TRADE_WARN
	if _hold_repeating and exchange_button.is_holding():
		return UiCamp.TRADE_HOLD
	return UiCamp.TRADE_IDLE


func _refresh_trade_bar() -> void:
	var state := _trade_state()
	var type_id := _selected_type()
	var info := {}
	if not type_id.is_empty():
		var flowers := _on_flowers()
		info = {
			"kind": "flower" if flowers else "seed",
			"type_id": type_id,
			"label": GameState.get_seed_display_name(type_id),
			"rarity": GameState.get_seed_rarity(type_id),
			"price": (
				GameState.crystal_exchange_coins_for_type(type_id)
				if flowers
				else GameState.seed_exchange_coins_per_seed(type_id)
			),
			"count": _count_of(type_id),
		}
		var reserve := _reserve_for(type_id)
		if not reserve.is_empty():
			var need := int(reserve.get("need", 0))
			info["need"] = need
			# FIX-TEL-9e: ime onoga ko čuva — sezona, boost(ovi) ili oboje.
			info["season_name"] = str(reserve.get("who", reserve.get("season_name", "")))
			info["plural"] = bool(reserve.get("plural", false))
			info["left"] = maxi(need - _count_of(type_id), 0)
	exchange_bar.apply_state(state, info)


## Jedan komad; kad se tip isprazni, selekcija prelazi na sljedeći (za hold).
func _trade_step() -> bool:
	if _selected_trade_type.is_empty():
		return false
	var type_id := _selected_trade_type
	if GameState.seed_exchange_take_count(int(GameState.seed_bag.get(type_id, 0))) <= 0:
		_selected_trade_type = GameState.first_exchangeable_type_in_bag()
		return false
	var entries_before: Array = GameState.get_seed_bag_entries()
	if not GameState.exchange_seeds_from_bag(type_id, false):
		return false
	if int(GameState.seed_bag.get(type_id, 0)) < 1:
		_selected_trade_type = _next_type_after(entries_before, type_id, GameState.seed_bag)
	_mark_trade_save()
	return true


func _crystal_step() -> bool:
	if _selected_crystal_type.is_empty():
		return false
	var crystal_type := _selected_crystal_type
	if int(GameState.garden_crystal_stash.get(crystal_type, 0)) < 1:
		var first := _first_crystal_pick()
		_selected_crystal_type = str(first[0])
		_selected_crystal_kept = bool(first[1])
		return false
	var entries_before := _crystal_entries()
	var idx := -1
	for i in entries_before.size():
		if (
			str(entries_before[i].get("type_id", "")) == crystal_type
			and bool(entries_before[i].get("kept", false)) == _selected_crystal_kept
		):
			idx = i
			break
	if not GameState.exchange_garden_crystal(crystal_type, false):
		return false
	var have := int(GameState.garden_crystal_stash.get(crystal_type, 0))
	if have < 1:
		var nxt := _next_crystal_after(entries_before, idx)
		_selected_crystal_type = str(nxt[0])
		_selected_crystal_kept = bool(nxt[1])
	elif not _selected_crystal_kept and GameState.flower_extra(crystal_type) < 1:
		# Build 22 (izmjena 5): višak ove vrste potrošen → sljedeći čip viška (dolje); rezerva
		# (gore) tek kad viška više nema nigdje.
		var nxt := _next_crystal_after(entries_before, idx)
		_selected_crystal_type = str(nxt[0])
		_selected_crystal_kept = bool(nxt[1])
	_mark_trade_save()
	return true


## Sljedeći čip poslije ispražnjenog (kao _next_type_after, ali po paru vrsta + sekcija).
## Build 22 (izmjena 5): prvo sljedeći čip VIŠKA (poslije idx, pa ukrug); tek kad viška nema
## nigdje, rezerva — sljedeća poslije idx (redom: višak pa rezerva, pa je prva rezerva odmah iza viška).
func _next_crystal_after(entries_before: Array, idx: int) -> Array:
	var n := entries_before.size()
	for want_kept in [false, true]:
		for k in range(1, n + 1):
			var e: Dictionary = entries_before[(maxi(idx, -1) + k) % n]
			var kept := bool(e.get("kept", false))
			if kept != want_kept:
				continue
			var tid := str(e.get("type_id", ""))
			if (GameState.flower_kept(tid) if kept else GameState.flower_extra(tid)) >= 1:
				return [tid, kept]
	return ["", false]


func _on_exchange_pressed() -> void:
	var repeat := exchange_button.last_click_was_repeat
	var coins_before := GameState.wallet_coins
	var type_before := _selected_type()
	var traded := _crystal_step() if _on_flowers() else _trade_step()
	if not traded:
		Sfx.play("ui_denied")
		_refresh_stash_view()
		return
	if repeat:
		_hold_repeating = true
	_hold_sold += 1
	# Prodaja: coin penje ton dok se drži (lanac po vremenu u katalogu).
	Sfx.play("coin")
	exchange_bar.add_gain(GameState.wallet_coins - coins_before)
	var switched := _selected_type() != type_before and not _selected_type().is_empty()
	_refresh_trade_light()
	# Fill je prodani dio gomile; tap ga kratko pokaze, drzanje ga puni.
	if repeat:
		exchange_bar.on_hold_tick(_hold_sold, _sellable_left())
	else:
		exchange_bar.on_tap_hint(_hold_sold, _sellable_left())
	if switched:
		exchange_bar.flash_switch()


## Koliko se jos komada odabranog tipa smije prodati (rezervisano cvijece ne racuna).
func _sellable_left() -> int:
	var type_id := _selected_type()
	if type_id.is_empty():
		return 0
	var have := _count_of(type_id)
	var reserve := _reserve_for(type_id)
	if reserve.is_empty():
		return have
	return maxi(have - int(reserve.get("need", 0)), 0)


## FIX-TEL-2 (2026-11-12): ranije je SVAKO puštanje dugmeta (i običan tap) odmah snimalo save i
## rušilo pa gradilo obje liste chipova (_refresh_ui) — to je bio trzaj pri kliktanju Trade dok
## novčić leti. Lista je već tačna (svaki trejd uskladi brojeve i izbaci prazan chip), pa ovdje
## ide samo lagano osvježavanje, a save pola sekunde kasnije (više tapova = jedan save).
func _on_trade_press_ended() -> void:
	_hold_repeating = false
	_hold_sold = 0
	exchange_bar.release_gain()
	exchange_bar.on_press_ended()
	_save_trade_soon()
	_refresh_trade_light()


func _on_trade_repeat_blocked() -> void:
	_hold_repeating = false
	_refresh_trade_bar()
	_apply_stash_layout()


## Hold radi 10/s — pun rebuild grida bi 10× u sekundi rušio i gradio sve chipove.
func _refresh_trade_light() -> void:
	_refresh_wallet_labels()
	var flowers := _on_flowers()
	if not flowers:
		_sync_chip_counts(seed_bag_grid, GameState.seed_bag)
	if flowers:
		_sync_crystal_chips()
	_refresh_chip_selection()
	_refresh_stash_view()
	_refresh_live_chrome()


## Header i link-season prate svaki pojedini trade, ne tek otpuštanje dugmeta.
## U hub-u je vidljiv hub-ov top bar, a ne Campova ResourceBar.
func _refresh_live_chrome() -> void:
	_notify_hub_chrome()
	if season_link_card and season_link_card.has_method("refresh"):
		season_link_card.call("refresh")


func _refresh_wallet_labels() -> void:
	if coins_label:
		coins_label.text = "%d" % GameState.wallet_coins
	if seeds_label:
		seeds_label.text = "%d" % GameState.sum_seed_bag_only()


func _refresh_collection_badge() -> void:
	if collection_badge == null:
		return
	collection_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var news := GameState.count_collection_journal_news()
	collection_badge.visible = news > 0 and not _meta_hub_embedded
	collection_badge.text = "!" if news == 1 else str(mini(news, 9))


# --- Navigacija ---

func _on_empty_cta_pressed() -> void:
	if _on_flowers():
		_on_merge_pressed()
	else:
		_open_current_season_field()


## Prazna vreca ne pali run. Otvara polje aktivne sezone; Play je tamo.
func _open_current_season_field() -> void:
	var id := GameState.active_season_id
	if id.is_empty() or not GameState.is_season_playable(id):
		id = SeasonCatalog.DEFAULT_SEASON_ID
	if not GameState.set_active_season(id):
		return
	var def: SeasonDef = GameState.get_season_def(id)
	GameState.set_home_band("paid" if def != null and def.is_paid() else "free")
	if not GameState.open_home_season_field():
		GameState.go_to_meta_home()
		return
	GameState.go_to_meta_home()


func _ensure_grid_top_pad() -> void:
	var lists := seed_bag_grid.get_parent() as VBoxContainer
	if lists == null or lists.get_node_or_null("ScrollTopPad") != null:
		return
	var pad := Control.new()
	pad.name = "ScrollTopPad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.custom_minimum_size = Vector2(0, UiCamp.GRID_TOP_PAD)
	lists.add_child(pad)
	lists.move_child(pad, 0)


## Build 21 (P10): zaglavlja sekcija, prazan red viška, linija između sekcija i grid rezerve.
## Sve u StashLists (skrola s čipovima); gridovi iz scene ostaju na mjestu.
func _build_sections() -> void:
	var lists := seed_bag_grid.get_parent() as VBoxContainer
	if lists == null or _extra_head != null:
		return
	_seeds_head = CampSectionHeader.new(UiCamp.HEAD_SEEDS)
	_insert_before(lists, _seeds_head, seed_bag_grid)
	_insert_before(lists, _head_gap(UiCamp.HEAD_SEEDS), seed_bag_grid)
	_extra_head = CampSectionHeader.new(UiCamp.HEAD_EXTRA)
	_extra_head.sell_all_pressed.connect(open_sell_all_confirm)
	_insert_before(lists, _extra_head, crystal_grid)
	_insert_before(lists, _head_gap(UiCamp.HEAD_EXTRA), crystal_grid)
	_extra_empty = Label.new()
	_extra_empty.name = "ExtraEmpty"
	_extra_empty.text = UiCamp.S_EXTRA_EMPTY
	_extra_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_extra_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_extra_empty.custom_minimum_size = Vector2(0, UiCamp.EXTRA_EMPTY_H)
	_extra_empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiCamp.style_label(_extra_empty, UiCamp.FONT_EXTRA_EMPTY, UiCamp.SUB_INK, UiCamp.SEMI)
	_insert_before(lists, _extra_empty, crystal_grid)
	_kept_split = Control.new()
	_kept_split.name = "KeptSplit"
	_kept_split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kept_split.custom_minimum_size = Vector2(0, UiCamp.SPLIT_GAP * 2 + UiCamp.SPLIT_LINE)
	var line := Panel.new()
	line.name = "SplitLine"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_stylebox_override("panel", UiCamp.split_style())
	line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	line.offset_top = UiCamp.SPLIT_GAP
	line.offset_bottom = UiCamp.SPLIT_GAP + UiCamp.SPLIT_LINE
	_kept_split.add_child(line)
	lists.add_child(_kept_split)
	lists.move_child(_kept_split, crystal_grid.get_index() + 1)
	_kept_head = CampSectionHeader.new(UiCamp.HEAD_KEPT)
	lists.add_child(_kept_head)
	lists.move_child(_kept_head, _kept_split.get_index() + 1)
	var kept_gap := _head_gap(UiCamp.HEAD_KEPT)
	lists.add_child(kept_gap)
	lists.move_child(kept_gap, _kept_head.get_index() + 1)
	kept_grid = GridContainer.new()
	kept_grid.name = "KeptGrid"
	kept_grid.columns = UiCamp.GRID_COLS
	kept_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kept_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kept_grid.add_theme_constant_override("h_separation", UiCamp.GRID_GAP)
	kept_grid.add_theme_constant_override("v_separation", UiCamp.GRID_GAP)
	kept_grid.visible = false
	lists.add_child(kept_grid)
	lists.move_child(kept_grid, kept_gap.get_index() + 1)
	# Build 22 (izmjena 5): rezerva (Not recommended) GORE, višak (Recommended + Sell all) DOLJE.
	var at := _extra_head.get_index()
	for n in [_kept_head, kept_gap, kept_grid, _kept_split]:
		lists.move_child(n, at)
		at += 1
	for n in [_extra_head, _head_gaps[UiCamp.HEAD_EXTRA], _extra_empty, _kept_split, _kept_head, kept_gap]:
		(n as Control).visible = false
	# Dno liste: zadnji red čipova ne lijepi se uz Trade bar kad je lista skrolana do kraja.
	var bottom := Control.new()
	bottom.name = "ListBottomPad"
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.custom_minimum_size = Vector2(0, UiCamp.GRID_TOP_PAD)
	lists.add_child(bottom)


func _head_gap(kind: String) -> Control:
	var gap := Control.new()
	gap.name = "HeadGap_%s" % kind
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(0, UiCamp.GRID_GAP)
	_head_gaps[kind] = gap
	return gap


func _insert_before(lists: VBoxContainer, node: Control, before: Control) -> void:
	lists.add_child(node)
	lists.move_child(node, before.get_index())


func _on_merge_pressed() -> void:
	GameState.go_to_merge_arena()


func _on_collection_pressed() -> void:
	GameState.go_to_collection_journal()


func _on_main_menu_pressed() -> void:
	GameState.go_to_meta_home()


func _on_settings_pressed() -> void:
	_refresh_ui()


func _on_play_pressed() -> void:
	GameState.begin_campaign_run()
	SceneRouter.change_to(GameState.SCENE_RUN)


# --- FIX-TEL-9d · boost bez resursa: Camp pokaže šta fali ---
# Hub (show_missing_resources) zove prepare_missing_focus odmah pri prelazu (pravi tab, odabran
# čip / duh čip), pa play_missing_highlight kad pager stane. Gasi se dodirom, odlaskom ili sam.

## Pravi tab bez animacije, odabran cvijet koji fali (Trade bar ga odmah pokaže s rezervom) ili
## duh čip kad ga nema nijednog. Samo coini → tab Seeds (odatle se najlakše prave coini).
func prepare_missing_focus(req: Dictionary) -> void:
	clear_missing_highlight(false)
	_missing_req = req.duplicate()
	if exchange_button.is_holding():
		exchange_button.end_press()
	var flower := str(req.get("flower_type", ""))
	var need_flower := int(req.get("flower_need", 0)) > 0 and not flower.is_empty()
	_active_tab = UiCamp.TAB_FLOWERS if need_flower else UiCamp.TAB_SEEDS
	# Prelaz stranice je već potrošio „default" odabir (refresh_for_meta_hub) — ovaj ostaje.
	_force_default_trade_select = false
	_force_default_crystal_select = false
	var have := int(GameState.garden_crystal_stash.get(flower, 0))
	if need_flower and have >= 1:
		_selected_crystal_type = flower
		_selected_crystal_kept = GameState.flower_extra(flower) < 1
	if need_flower:
		GameState.mark_flower_extra_seen()
	if _tab_tween:
		_tab_tween.kill()
	# Prekinut prelaz taba ne smije ostaviti zaglavlje ili grid providne.
	for n in _tab_nodes(true) + _tab_nodes(false):
		(n as Control).modulate.a = 1.0
	_rebuild_crystal_grid()
	_refresh_chip_selection()
	if need_flower and have < 1:
		_add_missing_ghost(flower, int(req.get("flower_cost", 0)))
	stash_scroll.scroll_vertical = 0
	_refresh_stash_view()


## Oznaka: skrol do čipa, prsten + shake, oblačić „Need N more <ime>". Coin čip gore radi hub.
func play_missing_highlight(req: Dictionary = {}) -> void:
	if _missing_req.is_empty() and not req.is_empty():
		prepare_missing_focus(req)
	_missing_token += 1
	var token := _missing_token
	_missing_on = true
	var target := _missing_target()
	if target == null:
		return
	_scroll_missing_into_view(target)
	# Skrol pomjera listu tek na sljedećem rasporedu — oblačić se mjeri poslije njega.
	await get_tree().process_frame
	if token != _missing_token or not is_inside_tree():
		return
	target = _missing_target()
	if target == null:
		return
	target.call("play_attention")
	_show_missing_bubble(target)


func clear_missing_highlight(animated: bool = false) -> void:
	_missing_token += 1
	var was_on := _missing_on or _missing_ghost != null or _missing_bubble != null
	_missing_on = false
	_missing_req = {}
	if not was_on:
		return
	for grid in [crystal_grid, kept_grid]:
		for chip in (grid as GridContainer).get_children():
			(chip as CampStashChip).stop_attention(animated)
	if _missing_bubble != null and is_instance_valid(_missing_bubble):
		_fade_free(_missing_bubble, animated)
	_missing_bubble = null
	var row := _missing_ghost_row()
	_missing_ghost = null
	if row != null:
		row.name = "GhostRowGone"
		if animated and is_inside_tree():
			var tw := row.create_tween()
			tw.tween_property(row, "modulate:a", 0.0, UiCamp.T_MISSING_OUT)
			tw.tween_callback(func() -> void:
				row.queue_free()
				if is_inside_tree():
					_refresh_stash_view.call_deferred()
			)
		else:
			row.get_parent().remove_child(row)
			row.queue_free()
			_refresh_stash_view()


func is_missing_highlight_on() -> bool:
	return _missing_on


## Za testove / slike: šta oznaka trenutno pokazuje.
func missing_highlight_state() -> Dictionary:
	var target := _missing_target()
	var ghost := _missing_ghost if _missing_ghost != null and is_instance_valid(_missing_ghost) else null
	var bubble := _missing_bubble if _missing_bubble != null and is_instance_valid(_missing_bubble) else null
	var xf := get_global_transform().affine_inverse()
	return {
		"active": _missing_on,
		"tab": _active_tab,
		"selected": _selected_type(),
		"target_type": str(target.call("get_type_id")) if target != null else "",
		"target_is_ghost": target != null and target == ghost,
		"target_rect": xf * target.get_global_rect() if target != null else Rect2(),
		"ring": target != null and bool(target.call("has_attention")),
		"shaking": target != null and CampMissingFx.is_shaking(target),
		"ghost": ghost != null,
		"ghost_pill": ghost.get_pill_text() if ghost != null else "",
		"ghost_note": ghost.get_note_text() if ghost != null else "",
		"bubble_text": bubble.text() if bubble != null else "",
		"bubble_dir": bubble.dir if bubble != null else "",
		"bubble_rect": Rect2(bubble.position, bubble.size) if bubble != null else Rect2(),
		"tab_count": (flowers_tab if _on_flowers() else seeds_tab).get_count_text(),
	}


func _missing_ghost_row() -> Control:
	var lists := crystal_grid.get_parent()
	if lists == null:
		return null
	return lists.get_node_or_null("GhostRow") as Control


func _add_missing_ghost(flower: String, need: int) -> void:
	var lists := crystal_grid.get_parent() as VBoxContainer
	if lists == null:
		return
	# Red ispod se odmiče kao red grida (GRID_GAP); duh je širok jedan čip.
	var row := MarginContainer.new()
	row.name = "GhostRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("margin_bottom", UiCamp.GRID_GAP)
	var ghost := CampGhostChip.new()
	ghost.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ghost.setup(flower, GameState.get_seed_display_name(flower), need)
	row.add_child(ghost)
	lists.add_child(row)
	# Build 21 (P10): duh čip je cvijeće koje boost čuva — vrh sekcije Not recommended to sell.
	lists.move_child(row, kept_grid.get_index())
	_missing_ghost = ghost


func _missing_target() -> Control:
	if not _on_flowers():
		return null
	if _missing_ghost != null and is_instance_valid(_missing_ghost) and _missing_ghost.is_inside_tree():
		return _missing_ghost
	var flower := str(_missing_req.get("flower_type", ""))
	if flower.is_empty() or int(_missing_req.get("flower_need", 0)) <= 0:
		return null
	var chip := _flower_chip(flower, true)
	if chip == null:
		chip = _flower_chip(flower, false)
	return chip


## Čip ide pri vrh vidljive liste (ispod njega ima mjesta za oblačić); kratka lista se ne skrola.
func _scroll_missing_into_view(target: Control) -> void:
	var lists := crystal_grid.get_parent() as Control
	if lists == null:
		return
	var y := target.get_global_rect().position.y - lists.get_global_rect().position.y
	var max_scroll := maxi(0, int(lists.size.y - stash_scroll.size.y))
	stash_scroll.scroll_vertical = clampi(int(y) - UiCamp.GRID_TOP_PAD, 0, max_scroll)


func _show_missing_bubble(target: Control) -> void:
	var flower := str(_missing_req.get("flower_type", ""))
	var flower_name := GameState.get_seed_display_name(flower)
	var have := int(_missing_req.get("flower_have", 0))
	var need := int(_missing_req.get("flower_need", 0))
	var rows: Array = [{
		"text": UiCamp.need_flower_text(need, have, flower_name),
		"art": flower,
		"tier": 3,
		"disc": UiPalette.rarity_bg_color(GameState.get_seed_rarity(flower)),
	}]
	if target == _missing_ghost:
		var has_seeds := int(GameState.seed_bag.get(flower, 0)) > 0
		rows.append({
			"text": UiCamp.S_HINT_MERGE if has_seeds else UiCamp.S_HINT_CATCH,
			"icon": UiAssets.get_chrome_icon("tab_arena" if has_seeds else "icon_seed"),
		})
	var bubble := CoachBubble.new()
	bubble.name = "MissingBubble"
	add_child(bubble)
	var xf := get_global_transform().affine_inverse()
	var r: Rect2 = xf * target.get_global_rect()
	var list_r: Rect2 = xf * stash_scroll.get_global_rect()
	var bounds := Rect2(Vector2.ZERO, size).grow(-24.0)
	var gap := 8.0
	bubble.setup(rows, "up")
	var below := r.end.y + gap + float(UiPopups.COACH_TAIL.y) + bubble.size.y <= list_r.end.y
	if below:
		bubble.point_at(Vector2(r.get_center().x, r.end.y + gap), 0.5, bounds)
	else:
		bubble.setup(rows, "down")
		bubble.point_at(Vector2(r.get_center().x, r.position.y - gap), 0.5, bounds)
	bubble.pop_in()
	_missing_bubble = bubble


func _fade_free(node: CanvasItem, animated: bool) -> void:
	if not animated or not node.is_inside_tree():
		node.queue_free()
		return
	var tw := node.create_tween()
	tw.tween_property(node, "modulate:a", 0.0, UiCamp.T_MISSING_OUT)
	tw.tween_callback(node.queue_free)


# --- Build 21 (P10 / g4) · Sell all extra ---
# Dugme u zaglavlju Recommended to sell → potvrda (PopupModal, decision) → sav višak u coine,
# let novčića u header, gornja sekcija prazna. Nikad ne dira rezervu ni Seeds.

func open_sell_all_confirm() -> void:
	if exchange_button.is_holding():
		exchange_button.end_press()
	var totals := GameState.flower_extra_totals()
	if int(totals.get("coins", 0)) <= 0:
		return
	_sell_totals = totals
	if _sell_modal == null:
		_build_sell_modal()
	_sell_modal.set_meta("line", UiCamp.sell_all_line(int(totals.get("flowers", 0)), int(totals.get("kinds", 0))))
	(_sell_modal.content.get_node("SellAllLine") as Label).text = str(_sell_modal.get_meta("line"))
	(_sell_modal.content.get_node("SellAllCoins/Amount") as Label).text = "+%s" % UiChrome.format_count(int(totals.get("coins", 0)))
	_sell_modal.open(true)


func is_sell_all_open() -> bool:
	return _sell_modal != null and _sell_modal.is_open()


func sell_all_modal() -> PopupModal:
	return _sell_modal


func _build_sell_modal() -> void:
	_sell_modal = PopupModal.new()
	_sell_modal.name = "SellAllConfirm"
	_sell_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sell_modal.z_index = 60
	_sell_modal.dismiss_on_scrim = true
	add_child(_sell_modal)
	_sell_modal.setup(UiCamp.S_SELL_ALL_TITLE, "decision")
	var line := Label.new()
	line.name = "SellAllLine"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_override("font", UiPopups.font(800, 44))
	line.add_theme_font_size_override("font_size", 44)
	line.add_theme_color_override("font_color", UiPopups.OUTLINE)
	_sell_modal.content.add_child(line)
	var coins := HBoxContainer.new()
	coins.name = "SellAllCoins"
	coins.alignment = BoxContainer.ALIGNMENT_CENTER
	coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins.add_theme_constant_override("separation", 16)
	_sell_modal.content.add_child(coins)
	var icon := TextureRect.new()
	icon.name = "Coin"
	icon.custom_minimum_size = Vector2(84, 84)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = UiAssets.get_chrome_icon("icon_coin")
	coins.add_child(icon)
	var amount := Label.new()
	amount.name = "Amount"
	amount.add_theme_font_override("font", UiPopups.font(900, 72))
	amount.add_theme_font_size_override("font_size", 72)
	amount.add_theme_color_override("font_color", UiPopups.OUTLINE)
	coins.add_child(amount)
	var note := Label.new()
	note.name = "SellAllNote"
	note.text = UiCamp.S_SELL_ALL_NOTE
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_override("font", UiPopups.font(800, 36))
	note.add_theme_font_size_override("font_size", 36)
	note.add_theme_color_override("font_color", UiPopups.INK_SOFT)
	_sell_modal.content.add_child(note)
	var cancel := PopupButton.new()
	cancel.name = "SellAllCancel"
	cancel.configure("secondary", UiCamp.S_CANCEL)
	cancel.clicked.connect(cancel_sell_all)
	var sell := PopupButton.new()
	sell.name = "SellAllSell"
	sell.configure("primary", UiCamp.S_SELL, false, UiAssets.get_chrome_icon("icon_coin"))
	sell.clicked.connect(confirm_sell_all)
	var row := PopupModal.button_row([cancel, sell])
	row.name = "SellAllButtons"
	_sell_modal.content.add_child(row)


func cancel_sell_all() -> void:
	if _sell_modal != null and _sell_modal.is_open():
		_sell_modal.close(true)


## Sell: sav višak u coine (GameState), modal se zatvara, novčići lete u header, lista se gradi.
func confirm_sell_all() -> Dictionary:
	var from := _sell_all_origin()
	var res := GameState.sell_all_flower_extra()
	if _sell_modal != null and _sell_modal.is_open():
		_sell_modal.close(true)
	var flowers := int(res.get("flowers", 0))
	if flowers <= 0:
		return res
	Sfx.play("coin")
	_fly_sell_all_coins(from, mini(flowers, UiCamp.SELL_ALL_COINS_MAX))
	# Gore više nema ničega: izbor ide na prvi čip rezerve (Trade bar ostaje upotrebljiv).
	_force_default_crystal_select = true
	_refresh_ui()
	return res


func _sell_all_origin() -> Vector2:
	var btn := _extra_head.sell_all_button() if _extra_head != null else null
	if btn != null and btn.is_inside_tree() and btn.visible:
		return btn.get_global_rect().get_center()
	return exchange_button.get_global_rect().get_center()


## Reduce motion (audit b24): let je jedan komad (UiMotion.count), kao nagrada puta.
func _fly_sell_all_coins(from: Vector2, count: int) -> void:
	count = UiMotion.count(count)
	if not is_inside_tree() or count <= 0:
		return
	var hubs := get_tree().get_nodes_in_group("meta_hub")
	if hubs.is_empty():
		return
	var hub: Node = hubs[0]
	var chip := hub.get("coin_chip") as Control
	if chip == null or not is_instance_valid(chip):
		return
	var stream := CoinStreamFx.on(hub, UiAssets.get_chrome_icon("icon_coin"))
	stream.launch(from, chip)
	if count <= 1:
		return
	var tw := create_tween()
	for i in range(1, count):
		tw.tween_interval(UiCamp.SELL_ALL_COIN_GAP)
		tw.tween_callback(func() -> void:
			if is_instance_valid(stream) and is_instance_valid(chip):
				stream.launch(from + Vector2(randf_range(-24.0, 24.0), randf_range(-12.0, 12.0)), chip)
		)


## Za testove / slike: sekcije i njihov sadržaj.
func sections_state() -> Dictionary:
	var extra: Array = []
	for chip in crystal_grid.get_children():
		extra.append([(chip as CampStashChip).get_type_id(), (chip as CampStashChip).get_count()])
	var kept: Array = []
	for chip in kept_grid.get_children():
		var c := chip as CampStashChip
		kept.append([c.get_type_id(), c.get_count(), c.get_badge_text(), c.get_target_text()])
	return {
		"tab": _active_tab,
		"extra": extra,
		"kept": kept,
		"extra_head": _extra_head.visible,
		"extra_empty": _extra_empty.visible,
		"sell_all": _extra_head.is_sell_all_visible(),
		"sell_all_sub": _extra_head.get_sell_all_sub(),
		"kept_head": _kept_head.visible,
		"seeds_head": _seeds_head.visible,
		"selected": _selected_crystal_type,
		"selected_kept": _selected_crystal_kept,
		"flowers_dot": flowers_tab.is_notify_on(),
		"flowers_shimmer": flowers_tab.is_shimmer_on(),
	}


func section_head(kind: String) -> CampSectionHeader:
	match kind:
		UiCamp.HEAD_EXTRA:
			return _extra_head
		UiCamp.HEAD_KEPT:
			return _kept_head
	return _seeds_head


func flower_chip(type_id: String, kept: bool) -> CampStashChip:
	return _flower_chip(type_id, kept)
