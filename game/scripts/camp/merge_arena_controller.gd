extends Control

const ArenaSeedChip := preload("res://scripts/camp/arena_seed_chip.gd")
## Kraj runde: toast pilule pri vrhu polja (px baze), malo duže od običnog toasta.
const ROUND_END_TOAST_Y := 96.0
const ROUND_END_HOLD_SEC := 2.4
const S_ROUND_OVER := "Round over"
## Build 24 · E3: prvi T3 sjemenke sedmice ove sedmice (naljepnica ispod trake „Round over“).
const S_WEEKLY_BLOOM := "Weekly bloom! +%d"
## Ispod obje pilule kraja runde (96 i 212): zadnji T3 runde je često baš sjemenka sedmice.
const WEEKLY_BLOOM_TOAST_Y := ROUND_END_TOAST_Y + UiPopups.TOAST_STEP * UiPopups.TOAST_MAX
const WEEKLY_BLOOM_HOLD_SEC := 2.4
const S_ROUND_BLOOM_ONE := "%d bloom made"
const S_ROUND_BLOOMS := "%d blooms made"
const S_ROUND_EATEN := "Nibbs ate the rest"
const S_ROUND_EMPTY := "Field cleared"
## Cap runde: vreća više ne dolijeva kad je u ovoj rundi izašlo UiCamp.GATE_MAX sjemenki.
const CUE_ROUND_CAP := "%d seeds this round. Clear the field to start the next one."
## Build 24 · C8: tap na pilulu zaliha objasni broj (NeedCoinsBubble 3 s).
const S_TIP_ROUND := "Up to %d seeds per round."
const S_TIP_ROUND_MORE := "Up to %d seeds per round. %s more wait in your bag."
const S_TIP_GATE := "The Arena opens at %d seeds. You have %d."
const COUNT_TIP_SEC := 3.0
const GATE_PULSE_SEC := 1.3
const GATE_PULSE_SCALE := 1.05
const ArenaSeedBag := preload("res://scripts/camp/arena_seed_bag.gd")
const ArenaVacuumFly := preload("res://scripts/camp/arena_vacuum_fly.gd")
const ArenaPest := preload("res://scripts/camp/arena_pest.gd")
const UI_PALETTE := preload("res://scripts/visual/ui_palette.gd")

## Spacing follows chip size; keepouts are center-based, so each adds the
## chip radius to the edge clearance it had at the original 48px radius.
const CHIP_MIN_DIST := ArenaSeedChip.CHIP_RADIUS * 2.0 + 6.0 * ArenaSeedChip.DISPLAY_SCALE
const CHIP_SEPARATION := CHIP_MIN_DIST
## Rub polja za centre sjemenki (83 px na 1080 — rešetka iz design_handoff_merge_arena).
const FIELD_MARGIN := ArenaSeedChip.CHIP_RADIUS + 16.0
const ARENA_COMBO_WINDOW_SEC := UiArenaV2.COMBO_WINDOW
const COMBO_HUD_MIN := 2
const COMBO_COIN_THRESHOLD := 5
const ARENA_AUTO_REFILL_AT := 12
const ARENA_TINT_T3_CAP := 4
const ARENA_PIP_REACT_SCALE := 1.18
const ARENA_PIP_REACT_SEC := 0.28
## Build 21 · g5: Pip gleda sjemenku koju vučeš — nova tačka najviše svakih PIP_LOOK_EVERY s.
const PIP_LOOK_EVERY := 0.1
const COMBO_RIPPLE_POOL := 3
const COMBO_COIN_SIZE := 56.0
const COMBO_COIN_SEC := 0.5
const COMBO_CHIP_RING_GROW := 6.0
const COMBO_CHIP_RING_SEC := 0.3
const CLEAR_CHIP_SCALE := 1.12
const CLEAR_VFX_SEC := 0.4
const CLEAR_FLASH_COLOR := Color(1.0, 0.96, 0.82, 1.0)
const VACUUM_FLY_SEC := 0.38
const VACUUM_FLY_STAGGER_SEC := 0.05
const VACUUM_FLY_END_SCALE := 0.34
const VACUUM_BAG_PUNCH_SCALE := 1.14
const VACUUM_BAG_PUNCH_UP_SEC := 0.08
const VACUUM_BAG_PUNCH_DOWN_SEC := 0.12
# Tabela animacija (design_handoff_merge_arena).
const POUR_STAGGER_SEC := 0.04
const T3_RING_SIZE := 260.0
const T3_RING_WIDTH := 12
const T3_RING_START := 0.4
const T3_RING_END := 1.9
const T3_RING_SEC := 0.22
const T3_FLY_SEC := 0.52
const T3_FLY_END_SCALE := 0.45

## Jedini tekst koji je ostao u areni — prolazna poruka u oblacicu iznad vrece.
const CUE_PEST_AWAKE := "Nibbs is awake — a T3 freezes him 1s."

@onready var meadow_bg: ArenaMeadowBg = $Bg
@onready var playfield: Control = $RootVBox/Playfield
@onready var arena_pip: Control = $RootVBox/Playfield/ArenaPip
## A3 · „You need more seeds!" (design_handoff_popups): modal s mrežom pločica (HFlowContainer —
## svi tipovi iz korpe vidljivi), linija „Every type needs 4" i jedno dugme Back to Camp.
var need_more_overlay: PopupModal
var need_more_tiles: HFlowContainer
var need_more_line: Label
var need_more_note: Label
var _gate_count: PanelContainer
var _gate_n: Label
var _gate_mark: PanelContainer
var _gate_of: Label
var _gate_last_n: int = -1
var _gate_last_open: bool = false
var _gate_tween: Tween
var _gate_play_run: bool = false
var _gate_pulse: Tween
var _count_tip: NeedCoinsBubble = null
## Koliko je sjemenki izašlo iz vreće u ovoj rundi (najviše UiCamp.GATE_MAX).
var _session_poured: int = 0
var _modal_count: HBoxContainer
var _modal_count_n: Label
var back_to_camp_button: PopupButton

var _chips: Array[ArenaSeedChip] = []
var _chip_data: Dictionary = {}
var _seed_bag: ArenaSeedBag
var _magnet_lock_drag: ArenaSeedChip = null
var _magnet_lock_partner: ArenaSeedChip = null
var _pest: ArenaPest
var _swipe_locked: bool = false
var _page_active: bool = true
var _combo_count: int = 0
var _combo_window_left: float = 0.0
var _combo_coin_granted_this_streak: bool = false
var _auto_pouring: bool = false
var _session_t3_count: int = 0
## Zadnje sjeme s polja je pojeo Nibbs (tekst kraja runde).
var _last_out_by_pest: bool = false
var _round_toast: PopupToast = null
var _bloom_toast: PopupToast = null
## Build 24 · E3 (testovi): koliko je puta u ovoj Areni pao „Weekly bloom“.
var weekly_blooms: int = 0
var _pip_react_tween: Tween = null
var _pip_look_t: float = 0.0
var _pip_looking: bool = false
var _clear_vfx_done_this_pour: bool = false
var _clear_vfx_tween: Tween = null
var _clear_flash: ColorRect = null
var _vacuum_flies: Array[Control] = []
var _vacuum_fly_tweens: Array[Tween] = []
var _vacuum_fly_stagger: int = 0
var _bag_punch_tween: Tween = null
var _cue: ArenaCue = null
var _rng := RandomNumberGenerator.new()
## Sesija traje dok ima sjemenki na polju; kraj je prazno polje (spojeno ili pojedeno).
var _session_open: bool = false
var _combo_bonus: int = 0
var _fx_nodes: Array[Node] = []
var _combo_mark: ArenaComboMark = null
var _combo_mark_tween: Tween = null
var _combo_ripples: Array[Panel] = []
var _combo_ripple_next: int = 0
var _combo_ripple_tweens: Array[Tween] = []
var _hint_mark: MergeHintMark = null
var _geo_frame: int = -1
var _geo_bounds: Rect2 = Rect2()
var _geo_keepouts: Array[Rect2] = []
## Build 22 · boost Auto Merge (boost-auto-merge.md): tajmer + let, značka uz Pipa, vrtlog na spoju.
var _auto: ArenaAutoMerge = null
var _auto_badge: ArenaAutoMergeBadge = null
var _auto_fx: ArenaAutoMergeFx = null
## Build 24 · C4: vibracija kad vučena sjemenka uđe u magnetni krug para; sat = zbir `delta`.
var _pair_buzz: ArenaPairBuzz = null
## Build 24 · C7: iste sjemenke se nagnu prema sjemenci u ruci.
var _seed_lean: ArenaSeedLean = null
var _buzz_clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_pair_buzz = ArenaPairBuzz.new(func(ms: int) -> void: Sfx.haptic(ms))
	_seed_lean = ArenaSeedLean.new()
	_cue = ArenaCue.new(self)
	add_to_group(UiSettings.LEFT_HANDED_GROUP)
	_build_need_more_overlay()
	playfield.resized.connect(_layout_playfield_chrome)
	call_deferred("_deferred_boot")


func _exit_tree() -> void:
	if _auto != null:
		_auto.cancel("exit")
	_kill_vacuum_flies()
	_set_hub_nav_locked(false)


## Back / Esc zatvara samo modal vrata (Camp v3); stari „need seeds" i dalje ide dugmetom.
func _unhandled_input(event: InputEvent) -> void:
	if not _gate_modal_open() or event.is_echo():
		return
	var back := event.is_action_pressed("ui_cancel")
	if not back and event is InputEventKey:
		var k := event as InputEventKey
		back = k.pressed and k.keycode == KEY_ESCAPE
	if back:
		get_viewport().set_input_as_handled()
		_hide_need_more_overlay()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _gate_modal_open() and not SettingsScreen.is_open(get_tree()):
		SceneRouter.note_back_handled()
		_hide_need_more_overlay()


func _gate_modal_open() -> bool:
	return need_more_overlay != null and need_more_overlay.is_open() and need_more_overlay.dismiss_on_scrim


func _deferred_boot() -> void:
	await get_tree().process_frame
	# Hub zatvoren u prva 2 frejma (npr. odmah u run) — Arena je već van stabla.
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	# Osnove sjemenki se iscrtaju u teksture odmah pri učitavanju stranice (8 frejmova), prije
	# prvog sipanja — inače svaka sjemenka crta 4–6 StyleBoxova (perf 2026-10-09).
	ArenaChipBake.ensure(self)
	GameState.apply_debug_leftover_test_bag()
	GameState.flush_bloom_inbox_to_album()
	var legacy := $RootVBox.get_node_or_null("InboxPanel")
	if legacy:
		legacy.visible = false
	_setup_bag()
	_setup_pest()
	_setup_combo_fx()
	_setup_auto_merge()
	need_more_overlay.close(false)
	_layout_playfield_chrome()
	_apply_season_field()
	_apply_meadow_tint()
	_update_tutorial_cue()
	_refresh_bag()


func _setup_bag() -> void:
	if _seed_bag != null:
		return
	_seed_bag = ArenaSeedBag.new()
	_seed_bag.name = "SeedBag"
	playfield.add_child(_seed_bag)
	_seed_bag.bag_clicked.connect(_on_bag_clicked)
	_build_gate_count(playfield)
	_layout_bag()


func _layout_bag() -> void:
	if _seed_bag == null or playfield == null:
		return
	var field := playfield.size
	if field.x < 10.0 or field.y < 10.0:
		return
	var x := (field.x - UiArenaV2.BASKET_HIT.x) * 0.5
	var y := field.y - UiArenaV2.BASKET_BOTTOM_GAP - UiArenaV2.BASKET_HIT.y
	if _seed_bag.get_base_position() != Vector2(x, y):
		_geo_frame = -1
	_seed_bag.set_layout_position(Vector2(x, y))
	if _gate_count != null:
		var gw := _gate_count.get_combined_minimum_size().x
		if gw < 80.0:
			gw = 280.0
		_gate_count.position = Vector2(x + (UiArenaV2.BASKET_HIT.x - gw) * 0.5, y - 88.0)
		_gate_count.size = Vector2(gw, 100.0)


func _layout_playfield_chrome() -> void:
	_geo_frame = -1
	_layout_bag()
	_layout_arena_pip()
	_layout_pest_nest()
	if _cue and playfield:
		_cue.layout(playfield.size)


func _layout_arena_pip() -> void:
	if arena_pip == null or playfield == null:
		return
	var pip_size := Vector2(UiArena.PIP_SIZE, UiArena.PIP_SIZE)
	arena_pip.custom_minimum_size = pip_size
	arena_pip.size = pip_size
	arena_pip.position = UiArena.pip_position(playfield.size, GameState.left_handed)
	arena_pip.pivot_offset = pip_size * 0.5
	arena_pip.z_index = 4
	arena_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _auto_badge != null:
		_auto_badge.place_by_pip(Rect2(arena_pip.position, pip_size), GameState.left_handed)


## Build 24 · K11: Settings → Left-handed dok je Arena otvorena (hub stranica): Pip i značka pređu na
## drugu stranu odmah, a sjemenka koja bi ostala ispod Pipa se izgura (kao iz zone korpe).
func on_left_handed_changed() -> void:
	_geo_frame = -1
	_layout_arena_pip()
	_repel_chips_from_bag()


func _add_session_t3() -> void:
	_session_t3_count += 1
	_apply_meadow_tint(true)
	_react_arena_pip(ARENA_PIP_REACT_SCALE, ARENA_PIP_REACT_SEC, "merge_t3")


func get_session_t3_count() -> int:
	return _session_t3_count


## Livada je mjesto aktivne sezone (UiArenaV2.FIELDS) — mijenja se samo kad nema sesije.
func _apply_season_field() -> void:
	if meadow_bg != null and not _session_open:
		meadow_bg.set_season(GameState.active_season_id)


func _apply_meadow_tint(animated: bool = false) -> void:
	if meadow_bg == null:
		return
	meadow_bg.set_t3_level(float(mini(_session_t3_count, ARENA_TINT_T3_CAP)), animated)


func _react_arena_pip(
	react_scale: float = ARENA_PIP_REACT_SCALE, react_sec: float = ARENA_PIP_REACT_SEC,
	anim: String = ""
) -> void:
	if arena_pip == null:
		return
	if arena_pip.has_method("play_pip"):
		var id := anim
		if id.is_empty():
			id = "combo_big" if react_scale >= 1.24 else "combo_hop"
		arena_pip.call("play_pip", id)
		return
	if _pip_react_tween != null:
		_pip_react_tween.kill()
		_pip_react_tween = null
	arena_pip.pivot_offset = arena_pip.size * 0.5
	arena_pip.scale = Vector2.ONE
	_pip_react_tween = create_tween()
	_pip_react_tween.tween_property(
		arena_pip, "scale", Vector2.ONE * UiMotion.peak(react_scale), react_sec * 0.45
	).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)
	_pip_react_tween.tween_property(arena_pip, "scale", Vector2.ONE, react_sec * 0.55).set_trans(
		UiMotion.trans(Tween.TRANS_BACK)
	).set_ease(Tween.EASE_OUT)


func _reset_session_feel() -> void:
	_session_t3_count = 0
	_apply_meadow_tint()
	if _pip_react_tween != null:
		_pip_react_tween.kill()
		_pip_react_tween = null
	if arena_pip:
		arena_pip.scale = Vector2.ONE
	_clear_vfx_done_this_pour = false
	if _clear_vfx_tween != null:
		_clear_vfx_tween.kill()
		_clear_vfx_tween = null
	if _clear_flash:
		_clear_flash.visible = false
		_clear_flash.modulate.a = 0.0


func is_clear_of_pairs() -> bool:
	var counts: Dictionary = {}
	for chip in _chips:
		if not is_instance_valid(chip):
			continue
		var key := "%s:%d" % [chip.type_id, chip.tier]
		counts[key] = int(counts.get(key, 0)) + 1
	for n in counts.values():
		if int(n) >= 2:
			return false
	return true


func did_play_clear_vfx_this_pour() -> bool:
	return _clear_vfx_done_this_pour


func _maybe_play_clear_vfx() -> void:
	if _clear_vfx_done_this_pour:
		return
	if _chips.is_empty():
		return
	if not is_clear_of_pairs():
		return
	_clear_vfx_done_this_pour = true
	_play_clear_field_vfx()


func _ensure_clear_flash() -> void:
	if _clear_flash != null or playfield == null:
		return
	_clear_flash = ColorRect.new()
	_clear_flash.name = "ClearFlash"
	_clear_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clear_flash.z_index = 8
	_clear_flash.color = CLEAR_FLASH_COLOR
	_clear_flash.modulate.a = 0.0
	_clear_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clear_flash.visible = false
	playfield.add_child(_clear_flash)


func _play_clear_field_vfx() -> void:
	Sfx.play("field_clear")
	_ensure_clear_flash()
	if _clear_vfx_tween != null:
		_clear_vfx_tween.kill()
		_clear_vfx_tween = null
	if _clear_flash:
		_clear_flash.visible = true
		_clear_flash.modulate.a = 0.4
	for chip in _chips:
		if not is_instance_valid(chip) or not UiMotion.fx():
			continue
		# Auto Merge (AM-05): zadnji par može nestati dok prst drži sjemenku — ne diraj njen „lift".
		if chip.is_dragging() or chip.is_auto_flying():
			continue
		chip.pivot_offset = chip.size * 0.5
		chip.scale = Vector2.ONE
		var chip_tw := create_tween()
		chip_tw.tween_property(chip, "scale", Vector2(CLEAR_CHIP_SCALE, CLEAR_CHIP_SCALE), CLEAR_VFX_SEC * 0.45)
		chip_tw.tween_property(chip, "scale", Vector2.ONE, CLEAR_VFX_SEC * 0.55)
	if _clear_flash == null:
		return
	_clear_vfx_tween = create_tween()
	_clear_vfx_tween.tween_property(_clear_flash, "modulate:a", 0.0, CLEAR_VFX_SEC)
	_clear_vfx_tween.tween_callback(func() -> void:
		if _clear_flash:
			_clear_flash.visible = false
	)


func _setup_pest() -> void:
	if _pest != null:
		return
	_pest = ArenaPest.new()
	_pest.name = "MuncherPest"
	playfield.add_child(_pest)
	_pest.setup(
		_get_edible_chips_for_pest,
		_get_bag_keepout_rect,
		_pest_bounds,
		_pest_eat_chip
	)
	call_deferred("_layout_pest_nest")


func _layout_pest_nest() -> void:
	if _pest == null or playfield == null:
		return
	_pest.set_nest_position(UiArena.nest_center(playfield.size))
	_pest.reset_to_nest()


func _get_edible_chips_for_pest() -> Array:
	var out: Array = []
	for chip in _chips:
		if not is_instance_valid(chip):
			continue
		if chip.is_dragging():
			continue
		# Auto Merge pravilo 3: sjemenka koja leti prema paru nije jestiva.
		if chip.is_auto_flying():
			continue
		if chip.tier <= 2:
			out.append(chip)
	return out


func _pest_eat_chip(chip: ArenaSeedChip) -> void:
	# Q11 (build 24): sjemenka u prstu se nikad ne briše, ni kad bi Nibbs završio jelo.
	if not _chips.has(chip) or chip.is_dragging():
		return
	_last_out_by_pest = true
	_remove_chip(chip)
	_resolve_t3_starved_types()
	_resolve_stranded_t2()
	_update_tutorial_cue()
	_refresh_bag()
	_try_auto_refill()
	_resolve_t3_starved_types()
	_maybe_play_clear_vfx()
	call_deferred("_end_session_if_settled")


func _notify_meta_swipe_lock(locked: bool) -> void:
	_set_hub_nav_locked(locked)


func _set_hub_nav_locked(locked: bool) -> void:
	if not GameState.meta_hub_active:
		_swipe_locked = false
		return
	if _swipe_locked == locked:
		return
	_swipe_locked = locked
	for hub in get_tree().get_nodes_in_group("meta_hub"):
		if hub.has_method("set_nav_locked"):
			hub.set_nav_locked(locked)
		elif hub.has_method("set_swipe_enabled"):
			hub.set_swipe_enabled(not locked)


func _is_session_active() -> bool:
	if _chips.size() > 0:
		return true
	if _pest != null and _pest.is_active():
		return true
	return false


func _sync_hub_nav_lock() -> void:
	_set_hub_nav_locked(_is_session_active())


func set_arena_page_active(active: bool) -> void:
	_page_active = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if active:
		if playfield:
			_layout_playfield_chrome()
		_apply_season_field()
		_refresh_bag()
		_sync_hub_nav_lock()
	else:
		# P12: par u letu sleti odmah (spoj), ne poništava se.
		if _auto != null:
			_auto.finish_now("hidden")
		_hide_need_more_overlay()
		_clear_merge_hint()
		if _pest and not _session_open:
			_pest.reset_to_nest()
		# Stay locked only while session lives; tabs should already block leave.
		_sync_hub_nav_lock()


func set_meta_hub_mode(_enabled: bool) -> void:
	# Arena vise nema Back ni naslov — izlaz je Done, a hub tab nosi ime stranice.
	pass


func refresh_for_meta_hub() -> void:
	_refresh_bag()
	_update_tutorial_cue()
	_sync_hub_nav_lock()


## `at` = mjesto spajanja u koordinatama Playfielda (INF = bez efekta na polju, npr. smoke).
## `t3` = T3 merge: T3 burst zamjenjuje combo talas (jedan prsten, ne dva).
func register_arena_combo_merge(at: Vector2 = Vector2.INF, t3: bool = false) -> void:
	if _combo_window_left > 0.0:
		_combo_count += 1
	else:
		_combo_count = 1
	_combo_window_left = ARENA_COMBO_WINDOW_SEC
	var coin_now := false
	if _combo_count == COMBO_COIN_THRESHOLD and not _combo_coin_granted_this_streak:
		_combo_bonus = GameState.try_grant_arena_combo_coins()
		_combo_coin_granted_this_streak = true
		if _combo_bonus > 0 and GameState.meta_hub_active and is_inside_tree():
			get_tree().call_group("meta_hub", "refresh_top_bar")
			coin_now = true
	if _combo_count >= COMBO_COIN_THRESHOLD:
		GameState.note_arena_daily_event("combo_5")
	_play_combo_feedback(at, t3)
	if coin_now and not _fly_combo_coin(at, _combo_bonus):
		get_tree().call_group("meta_hub", "show_coin_earn_pop", _combo_bonus)


## Combo zivi na polju (design_handoff_arena_v2 § Combo): „×N" na mjestu spajanja, talas ispod
## sjemenki, svjetlo sezone preko livade, od 4 naklon elemenata, Pip skok (na 5 veci).
func _play_combo_feedback(at: Vector2, t3: bool) -> void:
	var step := UiArenaV2.combo_step(_combo_count)
	if step.is_empty():
		return
	if meadow_bg != null:
		meadow_bg.set_combo_light(float(step["light"]))
	var pip: Array = UiArenaV2.COMBO_PIP[str(step["pip"])]
	_react_arena_pip(float(pip[0]), float(pip[1]))
	if at == Vector2.INF or playfield == null or not is_inside_tree():
		return
	_show_combo_mark(at, bool(step["gold"]), int(step["mark"]))
	# FIX-TEL-6b: Reduce motion — „×N" ostaje (informacija), prstenovi i luk ne.
	if not t3 and UiMotion.fx():
		_play_combo_ripple(at, float(step["ring"]))
	if bool(step["bow"]) and meadow_bg != null and UiMotion.fx():
		var bg_at := at + playfield.global_position - meadow_bg.global_position
		meadow_bg.play_bow(bg_at, float(step["ring"]))


## „×N" i prstenovi se prave pri pokretanju Arene (ne u frejmu prvog comboa), a slova svih
## combo velicina se iscrtaju jednom nevidljivo — prvi puls ne steka.
func _setup_combo_fx() -> void:
	if _combo_mark == null:
		_combo_mark = ArenaComboMark.new()
		_combo_mark.name = "ComboMark"
		_combo_mark.z_index = 60
		playfield.add_child(_combo_mark)
		_combo_mark.prewarm()
	if _combo_ripples.is_empty():
		var width := float(UiArenaV2.COMBO_RIPPLE["width"])
		for i in COMBO_RIPPLE_POOL:
			var ring := Panel.new()
			ring.name = "ComboRipple%d" % i
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ring.visible = false
			ring.add_theme_stylebox_override("panel", UiArena.ring_style(999.0, width, UiPalette.WARM_WHITE))
			playfield.add_child(ring)
			playfield.move_child(ring, 0)
			_combo_ripples.append(ring)


func _show_combo_mark(at: Vector2, gold: bool, font_size: int) -> void:
	var cfg := UiArenaV2.COMBO_MARK
	_setup_combo_fx()
	if _combo_mark_tween != null and _combo_mark_tween.is_valid():
		_combo_mark_tween.kill()
	_combo_mark.show_mark("×%d" % _combo_count, font_size, UiArenaV2.col(str(cfg["gold" if gold else "fill"])))
	var from_y := at.y + float(cfg["rise_from"]) - _combo_mark.size.y * 0.5
	var to_y := at.y + float(cfg["rise_to"]) - _combo_mark.size.y * 0.5
	if UiMotion.on():
		# Reduce motion: oznaka stoji na mjestu i samo se ugasi.
		from_y = to_y
	_combo_mark.position = Vector2(at.x - _combo_mark.size.x * 0.5, from_y)
	_combo_mark.scale = Vector2.ONE * UiMotion.from_scale(0.0)
	_combo_mark.modulate.a = 1.0
	_combo_mark.visible = true
	var pop := float(cfg["pop_in"])
	var hold := float(cfg["hold"])
	var fade := float(cfg["fade"])
	_combo_mark_tween = _combo_mark.create_tween().set_parallel(true)
	_combo_mark_tween.tween_property(_combo_mark, "scale", Vector2.ONE, pop).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(
		Tween.EASE_OUT
	)
	_combo_mark_tween.tween_property(_combo_mark, "position:y", to_y, pop + hold + fade).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_OUT)
	_combo_mark_tween.tween_property(_combo_mark, "modulate:a", 0.0, fade).set_delay(pop + hold)


func get_combo_mark() -> ArenaComboMark:
	return _combo_mark


## Prsten (10 px) od mjesta spajanja, r 90 → R, alpha 0,55 → 0, 0,5 s — crta se ispod sjemenki.
func _play_combo_ripple(at: Vector2, radius: float) -> void:
	var cfg := UiArenaV2.COMBO_RIPPLE
	_setup_combo_fx()
	var slot := _combo_ripple_next % _combo_ripples.size()
	var ring := _combo_ripples[slot]
	_combo_ripple_next += 1
	# Brz combo moze vratiti isti prsten dok mu stari tween jos traje — ugasi ga prvo.
	if slot < _combo_ripple_tweens.size() and _combo_ripple_tweens[slot] != null \
			and _combo_ripple_tweens[slot].is_valid():
		_combo_ripple_tweens[slot].kill()
	if meadow_bg != null:
		var ring_color := UiArenaV2.col(str(UiArenaV2.field(meadow_bg.get_season_id())["combo"]["ring"]))
		(ring.get_theme_stylebox("panel") as StyleBoxFlat).border_color = ring_color
	ring.size = Vector2(radius, radius) * 2.0
	ring.pivot_offset = ring.size * 0.5
	ring.position = at - ring.size * 0.5
	ring.scale = Vector2.ONE * (float(cfg["from_r"]) / radius)
	ring.modulate.a = float(cfg["alpha"])
	ring.visible = true
	var tw := ring.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector2.ONE, float(cfg["sec"]))
	tw.tween_property(ring, "modulate:a", 0.0, float(cfg["sec"]))
	tw.chain().tween_callback(ring.hide)
	while _combo_ripple_tweens.size() <= slot:
		_combo_ripple_tweens.append(null)
	_combo_ripple_tweens[slot] = tw


## Na combo 5 novcic 56 px leti od spajanja do coin chipa (0,5 s), pa postojeci „+N" pop.
## Vraca false ako nema huba / mjesta (pozivalac tad odmah zove pop).
func _fly_combo_coin(at: Vector2, amount: int) -> bool:
	if at == Vector2.INF or playfield == null or not is_inside_tree():
		return false
	var hub := get_tree().get_first_node_in_group("meta_hub")
	if hub == null:
		return false
	var chip := hub.get("coin_chip") as Control
	if chip == null or not is_instance_valid(chip):
		return false
	var coin := TextureRect.new()
	coin.name = "ComboCoin"
	coin.texture = UiAssets.get_chrome_icon("icon_coin")
	coin.custom_minimum_size = Vector2(COMBO_COIN_SIZE, COMBO_COIN_SIZE)
	coin.size = coin.custom_minimum_size
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.top_level = true
	coin.z_index = 100
	add_child(coin)
	_fx_nodes.append(coin)
	coin.global_position = playfield.global_position + at - coin.size * 0.5
	var to := chip.global_position + chip.size * 0.5 - coin.size * 0.5
	var tw := coin.create_tween()
	tw.tween_property(coin, "global_position", to, COMBO_COIN_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_IN
	)
	tw.tween_callback(_on_combo_coin_arrived.bind(coin, chip, amount))
	return true


func _on_combo_coin_arrived(coin: Node, chip: Control, amount: int) -> void:
	_free_fx(coin)
	if not is_inside_tree():
		return
	Sfx.play("coin")
	get_tree().call_group("meta_hub", "show_coin_earn_pop", amount)
	if chip == null or not is_instance_valid(chip):
		return
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.top_level = true
	ring.z_index = 100
	# FIX-TEL-8d: krem bljesak, ne coin gold — zlatni prsten oko sjemenke se čitao kao raritet 3.
	ring.add_theme_stylebox_override("panel", UiArena.ring_style(999.0, 4.0, UiArena.FLASH))
	add_child(ring)
	_fx_nodes.append(ring)
	ring.size = chip.size + Vector2.ONE * COMBO_CHIP_RING_GROW * 2.0
	ring.global_position = chip.global_position - Vector2.ONE * COMBO_CHIP_RING_GROW
	var tw := ring.create_tween()
	tw.tween_property(ring, "modulate:a", 0.0, COMBO_CHIP_RING_SEC)
	tw.tween_callback(_free_fx.bind(ring))


func get_combo_count() -> int:
	return _combo_count


## Build 24 · E3: prvi T3 sjemenke sedmice ove sedmice (bilo koja sezona; ručni spoj ili Auto Merge)
## → +150 C jednom sedmično ukupno, naljepnica „Weekly bloom! +150“ i let coina u header.
func _try_weekly_bloom(type_id: String, at: Vector2) -> void:
	var coins := GameState.try_weekly_bloom(type_id)
	if coins <= 0:
		return
	weekly_blooms += 1
	if not is_inside_tree():
		return
	if GameState.meta_hub_active:
		get_tree().call_group("meta_hub", "refresh_top_bar")
	_show_weekly_bloom_toast(coins)
	if not _fly_combo_coin(at, coins):
		get_tree().call_group("meta_hub", "show_coin_earn_pop", coins)


func _show_weekly_bloom_toast(coins: int) -> void:
	if playfield == null:
		return
	if _bloom_toast == null or not is_instance_valid(_bloom_toast):
		_bloom_toast = PopupToast.new()
		_bloom_toast.name = "WeeklyBloomToast"
		_bloom_toast.z_index = 30
		playfield.add_child(_bloom_toast)
	_bloom_toast.setup(WEEKLY_BLOOM_TOAST_Y, WEEKLY_BLOOM_HOLD_SEC, playfield.size.x * 0.5)
	_bloom_toast.clear()
	_bloom_toast.show_text(S_WEEKLY_BLOOM % coins, UiAssets.get_chrome_icon("icon_coin"))


## Build 24 · E3 (testovi): tekst naljepnice „Weekly bloom“ dok je vidljiva ("" inače).
func get_weekly_bloom_text() -> String:
	if _bloom_toast == null or not is_instance_valid(_bloom_toast) or not _bloom_toast.visible:
		return ""
	for c in _bloom_toast.get_children():
		if "text" in c and is_instance_valid(c) and not (c as Node).is_queued_for_deletion():
			return str(c.get("text"))
	return ""


## Smoke/hub: sesija traje dok ima sjemenki na polju — dotle je swipe zakljucan.
func is_session_open() -> bool:
	return _session_open


func _clear_combo() -> void:
	var had_combo := _combo_count >= COMBO_HUD_MIN
	_combo_count = 0
	_combo_window_left = 0.0
	_combo_coin_granted_this_streak = false
	_combo_bonus = 0
	if had_combo and meadow_bg != null:
		meadow_bg.clear_combo_light()


func _on_chip_drag_started(chip: ArenaSeedChip) -> void:
	# Auto Merge (build 22 P12): hvatanje druge sjemenke više ne poništava let u toku — let se uvijek
	# završi. Grupa koju igrač drži se samo ne bira za NOVI let (pravilo 1h).
	Sfx.play("seed_pick")
	_stamp_touch(chip)
	_set_pair_pulses(chip)
	_update_merge_hint()
	if _pair_buzz != null:
		_pair_buzz.begin_drag()
	if _seed_lean != null:
		_seed_lean.enabled = UiMotion.fx()
		_seed_lean.begin(chip, _chips)


## Merge Hint (kupljen jednom, Shop v2): dok igrač drži sjemenku, najbliža ista sjemenka
## dobije MergeHintMark; histereza 24 px u UiShopV2.merge_hint_target.
func _update_merge_hint() -> void:
	var held := _get_dragging_chip()
	if held == null or not GameState.merge_hint_owned:
		if _hint_mark != null:
			_hint_mark.set_target(null)
		return
	if _hint_mark == null:
		_hint_mark = MergeHintMark.new()
		_hint_mark.name = "MergeHintMark"
		_hint_mark.z_index = 5
		playfield.add_child(_hint_mark)
	_hint_mark.set_target(UiShopV2.merge_hint_target(held, _chips, _hint_mark.get_target()))


func get_merge_hint_target() -> Node:
	return _hint_mark.get_target() if _hint_mark != null and _hint_mark.is_shown() else null


func is_merge_hint_visible() -> bool:
	return _hint_mark != null and _hint_mark.visible


## Kraj sesije / stranica se gasi (_process staje): zagrade ne smiju ostati na polju.
func _clear_merge_hint() -> void:
	if _hint_mark != null:
		_hint_mark.clear_now()


func _set_pair_pulses(held: ArenaSeedChip) -> void:
	if not is_instance_valid(held):
		_clear_pair_pulses()
		return
	for other in _chips:
		if not is_instance_valid(other) or other == held:
			continue
		# Par u letu se spaja sam (P12) — ne nudi ga kao metu držanoj sjemenci.
		other.pulse_highlight = (
			other.type_id == held.type_id and other.tier == held.tier and not other.is_auto_flying()
		)


func _clear_pair_pulses() -> void:
	for chip in _chips:
		if is_instance_valid(chip):
			chip.pulse_highlight = false


func _process(delta: float) -> void:
	_buzz_clock += delta
	_apply_magnet_pull()
	if _seed_lean != null and _seed_lean.is_active():
		_seed_lean.tick(delta, _chips)
	_sync_pip_look(delta)
	if _hint_mark != null or GameState.merge_hint_owned:
		_update_merge_hint()
	if _pest:
		_pest.tick(delta)
	_tick_auto_merge(delta)
	if _combo_window_left > 0.0:
		_combo_window_left -= delta
		if _combo_window_left <= 0.0:
			_clear_combo()
	_sync_hub_nav_lock()


func _apply_magnet_pull() -> void:
	var active := _get_dragging_chip()
	if active == null:
		_clear_magnet_lock()
		return
	if _magnet_lock_drag != active:
		_clear_magnet_lock()
		_magnet_lock_drag = active
	var partner := _get_magnet_lock_partner(active)
	_mark_magnet_partner(partner)
	if partner == null:
		return
	# Build 24 · C4: sjemenka je u magnetnom krugu para — 12 ms, jednom po partneru u potezu.
	if _pair_buzz != null:
		_pair_buzz.on_partner(partner.get_instance_id(), _buzz_clock)
	var dist := active.get_center().distance_to(partner.get_center())
	if dist >= GameState.ARENA_MAGNET_RADIUS or dist < ArenaSeedChip.CHIP_RADIUS * 0.35:
		return
	var pull_strength := (GameState.ARENA_MAGNET_RADIUS - dist) / GameState.ARENA_MAGNET_RADIUS
	var dir := (active.get_center() - partner.get_center()).normalized()
	var next_center := partner.get_center() + dir * pull_strength * 6.5 * ArenaSeedChip.DISPLAY_SCALE
	if _get_bag_keepout_rect().has_point(next_center):
		return
	partner.set_center(next_center)
	_sync_chip_pos(partner)


func _clear_magnet_lock() -> void:
	_mark_magnet_partner(null)
	_magnet_lock_drag = null
	_magnet_lock_partner = null


func _mark_magnet_partner(partner: ArenaSeedChip) -> void:
	for chip in _chips:
		if is_instance_valid(chip):
			chip.magnet_partner = chip == partner


func _get_magnet_lock_partner(active: ArenaSeedChip) -> ArenaSeedChip:
	# P13: zapamćena meta može nestati (spojena / pojedena) dok igrač drži sjemenku; obrisan objekat
	# u tipiziranom parametru je SCRIPT ERROR (touch smoke, 1 od 3 pokretanja i na P12 kodu).
	if not is_instance_valid(_magnet_lock_partner):
		_magnet_lock_partner = null
	if _is_valid_magnet_partner(active, _magnet_lock_partner):
		return _magnet_lock_partner
	var found := _find_closest_magnet_partner(active)
	if found != null:
		_magnet_lock_partner = found
	return found


func _is_valid_magnet_partner(active: ArenaSeedChip, partner: ArenaSeedChip) -> bool:
	if partner == null or not is_instance_valid(partner):
		return false
	if partner == active or not _chips.has(partner):
		return false
	if partner.is_dragging() or partner.is_auto_flying() or not _can_merge_chips(active, partner):
		return false
	if _get_bag_keepout_rect().has_point(partner.get_center()):
		return false
	if _get_bag_keepout_rect().has_point(active.get_center()):
		return false
	return active.get_center().distance_to(partner.get_center()) <= GameState.ARENA_MAGNET_RADIUS


func _find_closest_magnet_partner(active: ArenaSeedChip) -> ArenaSeedChip:
	var best: ArenaSeedChip = null
	var best_dist := GameState.ARENA_MAGNET_RADIUS
	for other in _chips:
		if other == active or other.is_dragging() or other.is_auto_flying():
			continue
		if not _can_merge_chips(active, other):
			continue
		if _get_bag_keepout_rect().has_point(other.get_center()):
			continue
		var dist := active.get_center().distance_to(other.get_center())
		if dist < best_dist:
			best_dist = dist
			best = other
	return best


## Build 21 · g5: dok držiš sjemenku Pip je gleda (glava ±7°, oči — arena.look_at u
## behaviors.json); pusti → pogled nazad. Ne za Mochija (crtež) ni s Reduce motion (ukras).
func _sync_pip_look(delta: float) -> void:
	var actor := _arena_pip_actor()
	var held := _get_dragging_chip()
	if held == null or actor == null or not UiMotion.fx():
		if _pip_looking:
			_pip_looking = false
			if actor != null:
				actor.look_at_point(null)
		return
	_pip_look_t -= delta
	if _pip_looking and _pip_look_t > 0.0:
		return
	_pip_look_t = PIP_LOOK_EVERY
	_pip_looking = true
	actor.look_at_point(held.get_global_rect().get_center())


func _arena_pip_actor() -> UiPip:
	if arena_pip == null:
		return null
	var a: Variant = arena_pip.get("actor")
	if a is UiPip and (a as UiPip).visible:
		return a as UiPip
	return null


## Za smoke testove: gleda li Pip trenutno sjemenku.
func is_pip_looking() -> bool:
	return _pip_looking


func _get_dragging_chip() -> ArenaSeedChip:
	for chip in _chips:
		if chip.is_dragging():
			return chip
	return null


## Bez trake s porukama odbijen tap javlja sama vreca (punch), ne tekst.
func _on_bag_clicked() -> void:
	var slots := _arena_slots_available()
	if slots <= 0:
		Sfx.play("ui_denied")
		_punch_seed_bag()
		_refresh_bag()
		return
	var bag_count := GameState.sum_seed_bag_only()
	# Prag od 50 vrijedi samo za prvi tap nove sesije. Dolijevanje usred sesije ostaje.
	if not _session_open and _chips.is_empty() and not GameState.arena_gate_open():
		_show_arena_gate()
		_refresh_bag()
		return
	if bag_count <= 0:
		_punch_seed_bag()
		_refresh_bag()
		return
	_start_session_if_needed()
	if round_cap_left() <= 0:
		# Cap runde: vreća se trzne i oblačić kaže zašto (nije „You need more seeds").
		Sfx.play("ui_denied")
		_punch_seed_bag()
		if _cue:
			_cue.show_message(CUE_ROUND_CAP % UiCamp.GATE_MAX)
		_refresh_bag()
		return
	var poured := _pour_available_seeds()
	if poured <= 0:
		if _bag_has_pourable_set():
			_punch_seed_bag()
		else:
			_show_need_more_seeds_overlay()
		_refresh_bag()
		return
	Sfx.play("pour")


## Prvi pour na prazno polje otvara sesiju: hub se zakljuca, lockovi i livada se resetuju.
func _start_session_if_needed() -> void:
	if _session_open or not _chips.is_empty():
		return
	_session_open = true
	_session_poured = 0
	GameState.clear_arena_pour_locks()
	_reset_session_feel()
	if _auto != null:
		_auto.reset_round()
	if _pest:
		_pest.reset_to_nest()


## Sesija se ne prekida rucno — gasi se sama kad polje ostane prazno (sve spojeno ili
## pojedeno). Tek tada `_is_session_active()` pusti swipe po hubu.
func _end_session_if_settled() -> void:
	if not _session_open or _auto_pouring:
		return
	if not _chips.is_empty() or not _vacuum_flies.is_empty():
		return
	_session_open = false
	if _auto != null:
		_auto.cancel("round")
	GameState.commit_arena_chips_to_bag(_chip_data)
	_show_round_end()
	_clear_combo()
	_clear_pair_pulses()
	_clear_merge_hint()
	_update_tutorial_cue()
	_refresh_bag()
	_sync_hub_nav_lock()


## Kraj runde (polje prazno): jasna oznaka umjesto tihog povratka na vreću (FIX-TEL 2026-11 —
## „merge run nema oznake za kraj kad muncher sve pojede"). Dvije toast pilule: „Round over" i
## ishod — koliko je ★3 cvjetova napravljeno, ili da je Nibbs pojeo ostatak.
func _show_round_end() -> void:
	if playfield == null or not is_inside_tree():
		return
	if _round_toast == null or not is_instance_valid(_round_toast):
		_round_toast = PopupToast.new()
		_round_toast.name = "RoundEndToast"
		_round_toast.z_index = 30
		playfield.add_child(_round_toast)
	_round_toast.setup(ROUND_END_TOAST_Y, ROUND_END_HOLD_SEC, playfield.size.x * 0.5)
	_round_toast.clear()
	_round_toast.show_text(S_ROUND_OVER, null, "check")
	_round_toast.show_text(get_round_end_text())


func get_round_end_text() -> String:
	if _session_t3_count > 0:
		return (S_ROUND_BLOOM_ONE if _session_t3_count == 1 else S_ROUND_BLOOMS) % _session_t3_count
	return S_ROUND_EATEN if _last_out_by_pest else S_ROUND_EMPTY


func get_round_end_toast() -> PopupToast:
	return _round_toast


func _bag_has_pourable_set() -> bool:
	var bag: Dictionary = GameState.active_season_bag()
	for type_id in bag:
		if int(bag[type_id]) >= 4 and not GameState.is_arena_pour_locked(str(type_id)):
			return true
	return false


func _show_need_more_seeds_overlay() -> void:
	_gate_play_run = false
	need_more_overlay.dismiss_on_scrim = false
	need_more_overlay.set_title(UiPopups.S_NEED_TITLE)
	if need_more_line:
		need_more_line.text = UiPopups.S_NEED_LINE
		need_more_line.visible = true
	if _modal_count:
		_modal_count.visible = false
	if need_more_note:
		need_more_note.visible = false
	if back_to_camp_button:
		back_to_camp_button.configure("primary", UiPopups.S_BACK_TO_CAMP, false, UiAssets.get_chrome_icon("tab_camp"))
	_rebuild_need_more_list(null)
	need_more_overlay.open(true)


func _show_arena_gate() -> void:
	var n := GameState.mergeable_seed_count()
	var small := _small_seed_entries()
	_gate_play_run = GameState.sum_seed_bag_only() <= 0
	# Camp v3: modal vrata se zatvara tapom van, dugmetom ili Back (ostaje se u Areni).
	need_more_overlay.dismiss_on_scrim = true
	need_more_overlay.set_title(UiPopups.S_GATE_TITLE)
	# ModalCount (camp v3): ikona sjemena 84 · N 96/900 · „/ 50" 56 — umjesto obične linije.
	if need_more_line:
		need_more_line.text = UiPopups.S_GATE_COUNT % [n, GameState.arena_gate_min()]
		need_more_line.visible = _modal_count == null
	if _modal_count:
		_modal_count.visible = true
		_modal_count_n.text = str(n)
		var of := _modal_count.get_node_or_null("Of") as Label
		if of != null:
			of.text = "/ %d" % GameState.arena_gate_min()
	if need_more_note:
		need_more_note.visible = not small.is_empty()
		need_more_note.text = UiPopups.S_NEED_LINE
	if back_to_camp_button:
		var label := "Play a run" if _gate_play_run else UiPopups.S_BACK_TO_CAMP
		back_to_camp_button.configure("primary", label, false, UiAssets.get_chrome_icon("tab_camp" if not _gate_play_run else "icon_seed"))
	_rebuild_need_more_list(small)
	need_more_overlay.open(true)


func _hide_need_more_overlay() -> void:
	if need_more_overlay:
		need_more_overlay.close(false)
	if need_more_tiles == null:
		return
	for child in need_more_tiles.get_children():
		need_more_tiles.remove_child(child)
		child.queue_free()


func _build_need_more_overlay() -> void:
	need_more_overlay = PopupModal.new()
	need_more_overlay.name = "NeedMoreSeedsOverlay"
	# Iznad brojača „N / 50" (z 60) i combo oznake (60): modal i scrim pokrivaju cijelu
	# Arenu (playtest 2026-10-08: modal je bio iza brojača). Leteći coini (100) su prolazni.
	need_more_overlay.z_index = 90
	need_more_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(need_more_overlay)
	need_more_overlay.setup(UiPopups.S_NEED_TITLE, "decision")
	var line := Label.new()
	line.name = "ModalLine"
	line.text = UiPopups.S_NEED_LINE
	need_more_line = line
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_override("font", UiPopups.font(900, 44))
	line.add_theme_font_size_override("font_size", 44)
	line.add_theme_color_override("font_color", UiPopups.OUTLINE)
	need_more_overlay.content.add_child(line)
	_build_modal_count(need_more_overlay.content)
	need_more_note = Label.new()
	need_more_note.name = "ModalNote"
	need_more_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	need_more_note.add_theme_font_override("font", UiPopups.font(800, 36))
	need_more_note.add_theme_font_size_override("font_size", 36)
	need_more_note.add_theme_color_override("font_color", UiPopups.INK_SOFT)
	need_more_overlay.content.add_child(need_more_note)
	need_more_tiles = HFlowContainer.new()
	need_more_tiles.name = "NeedSeedTiles"
	need_more_tiles.alignment = FlowContainer.ALIGNMENT_CENTER
	need_more_tiles.add_theme_constant_override("h_separation", 24)
	need_more_tiles.add_theme_constant_override("v_separation", 24)
	need_more_tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	need_more_overlay.content.add_child(need_more_tiles)
	back_to_camp_button = PopupButton.new()
	back_to_camp_button.name = "BackToCampButton"
	back_to_camp_button.configure("primary", UiPopups.S_BACK_TO_CAMP, false, UiAssets.get_chrome_icon("tab_camp"))
	back_to_camp_button.clicked.connect(_on_back_to_camp_pressed)
	need_more_overlay.content.add_child(back_to_camp_button)


func _build_modal_count(host: Control) -> void:
	_modal_count = HBoxContainer.new()
	_modal_count.name = "ModalCount"
	_modal_count.visible = false
	_modal_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_count.alignment = BoxContainer.ALIGNMENT_CENTER
	_modal_count.add_theme_constant_override("separation", 16)
	host.add_child(_modal_count)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(84, 84)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.texture = UiAssets.get_chrome_icon("icon_seed")
	_modal_count.add_child(icon)
	_modal_count_n = Label.new()
	_modal_count_n.name = "N"
	_modal_count_n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_modal_count_n.add_theme_font_override("font", UiPopups.font(900, 96))
	_modal_count_n.add_theme_font_size_override("font_size", 96)
	_modal_count_n.add_theme_color_override("font_color", UiPopups.OUTLINE)
	_modal_count.add_child(_modal_count_n)
	var of := Label.new()
	of.name = "Of"
	of.text = "/ %d" % GameState.arena_gate_min()
	of.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	of.add_theme_font_override("font", UiPopups.font(800, 56))
	of.add_theme_font_size_override("font_size", 56)
	of.add_theme_color_override("font_color", UiPopups.INK_SOFT)
	_modal_count.add_child(of)


func _small_seed_entries() -> Array:
	var out: Array = []
	for entry in GameState.get_seed_bag_entries():
		var count := int(entry.get("count", 0))
		if count > 0 and count < UiCamp.MERGE_MIN:
			out.append(entry)
	return out


func _rebuild_need_more_list(only: Variant = null) -> void:
	for child in need_more_tiles.get_children():
		need_more_tiles.remove_child(child)
		child.queue_free()
	var rows: Array = GameState.get_seed_bag_entries() if only == null else only
	for entry in rows:
		var tile := NeedSeedTile.new().setup(str(entry.get("type_id", "")), int(entry.get("count", 0)))
		need_more_tiles.add_child(tile)


func get_need_title() -> String:
	return need_more_overlay.title if need_more_overlay else ""


func get_need_tiles() -> Array:
	return need_more_tiles.get_children() if need_more_tiles else []


## Dugme modala: „Back to Camp" (ili „Play a run" kad je vreća prazna). Modal vrata se
## zatvara i tapom van / Back; stari „need seeds" samo ovim dugmetom.
func _on_back_to_camp_pressed() -> void:
	if _gate_play_run:
		_gate_play_run = false
		_hide_need_more_overlay()
		# Standalone main_menu has no hub header or tab bar, and the open field
		# blocks swipe — the player cannot leave. Stay in the hub, on Home.
		GameState.go_to_meta_home()
		return
	_end_session_to_camp()


func _build_gate_count(playfield: Node) -> void:
	_gate_count = PanelContainer.new()
	_gate_count.name = "GateCount"
	# Build 24 · C8: pilula prima tap (objašnjenje), djeca je ne kradu.
	_gate_count.mouse_filter = Control.MOUSE_FILTER_STOP
	_gate_count.z_index = 60
	_gate_count.gui_input.connect(_on_gate_count_input)
	playfield.add_child(_gate_count)
	_gate_count.resized.connect(func() -> void: _gate_count.pivot_offset = _gate_count.size * 0.5)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	_gate_count.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(60, 60)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = UiAssets.get_chrome_icon("icon_seed")
	row.add_child(icon)
	_gate_n = Label.new()
	_gate_n.name = "N"
	_gate_n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_gate_n)
	# „/ 50" je sitniji i siv (40 · #555C5E) — broj N nosi pilulu.
	_gate_of = Label.new()
	_gate_of.name = "Of"
	_gate_of.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gate_of.text = "/ %d" % GameState.arena_gate_min()
	UiCamp.style_label(_gate_of, 40, UiCamp.SUB_INK)
	row.add_child(_gate_of)
	_gate_mark = PanelContainer.new()
	_gate_mark.custom_minimum_size = UiCamp.MERGE_MARK
	_gate_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gate_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_gate_mark)
	var mark_icon := TextureRect.new()
	mark_icon.custom_minimum_size = Vector2(UiCamp.MERGE_MARK_ICON, UiCamp.MERGE_MARK_ICON)
	mark_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark_icon.texture = UiAssets.get_camp_icon("icon_mergeable")
	_gate_mark.add_child(mark_icon)


func _apply_gate_count(show: bool) -> void:
	if _gate_count == null:
		return
	_gate_count.visible = show
	if not show:
		_stop_gate_pulse()
		if _count_tip != null:
			_count_tip.hide_now()
	# Oblačić tutoriala stoji iznad pilule kad je vidljiva (ArenaCue._bag_tip).
	if _cue != null and playfield != null:
		_cue.call_deferred("layout", playfield.size)
	if not show:
		return
	var n := GameState.mergeable_seed_count()
	var gate_min := GameState.arena_gate_min()
	var open := n >= gate_min
	# Ispod praga „N / 50" (koliko fali). Od praga naviše „N / 200": toliko staje u jednu rundu
	# (više od 200 ostaje u vreći), pilula je mint, s oznakom i blagim pulsom = možeš igrati.
	_gate_n.text = str(mini(n, UiCamp.GATE_MAX) if open else n)
	_gate_of.text = "/ %d" % (UiCamp.GATE_MAX if open else gate_min)
	UiCamp.style_label(_gate_n, 60, UiCamp.INK)
	var plate := StyleBoxFlat.new()
	plate.bg_color = UiCamp.MINT if open else Color("#FFF8F0")
	plate.border_color = UiCamp.INK
	plate.set_border_width_all(4)
	plate.set_corner_radius_all(50)
	plate.content_margin_left = 16.0
	plate.content_margin_right = 22.0
	plate.content_margin_top = 16.0
	plate.content_margin_bottom = 16.0
	# Tvrda sjena 0 8 0 rgba(26,26,20,.28) iz paketa; shadow_size 0 je Godot uopšte ne crta.
	plate.shadow_color = UiPopups.DROP
	plate.shadow_offset = Vector2(0, 8)
	plate.shadow_size = 1
	_gate_count.add_theme_stylebox_override("panel", plate)
	_gate_mark.add_theme_stylebox_override("panel", UiCamp.merge_mark_style(false))
	_gate_mark.modulate.a = 1.0 if open else 0.28
	_pop_gate(n, open, plate)
	_sync_gate_pulse(open)


## Otvorena vrata dišu (1 → 1,05 → 1 svakih 1,3 s) dok igrač ne krene; bez Reduce motion.
func _sync_gate_pulse(open: bool) -> void:
	if not open or GameState.reduce_motion or not _gate_count.is_inside_tree():
		_stop_gate_pulse()
		return
	_gate_count.pivot_offset = _gate_count.size * 0.5
	if _gate_pulse != null and _gate_pulse.is_valid():
		return
	_gate_pulse = _gate_count.create_tween().set_loops()
	_gate_pulse.tween_property(_gate_count, "scale", Vector2.ONE * UiMotion.peak(GATE_PULSE_SCALE), GATE_PULSE_SEC * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_gate_pulse.tween_property(_gate_count, "scale", Vector2.ONE, GATE_PULSE_SEC * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_gate_pulse() -> void:
	if _gate_pulse != null and _gate_pulse.is_valid():
		_gate_pulse.kill()
	_gate_pulse = null
	if _gate_count != null:
		_gate_count.scale = Vector2.ONE


func is_gate_pulsing() -> bool:
	return _gate_pulse != null and _gate_pulse.is_valid()


func get_gate_text() -> String:
	return "%s %s" % [_gate_n.text, _gate_of.text] if _gate_count != null and _gate_count.visible else ""


## Build 24 · C8: pilula „N / 200" (ili „N / 50") na tap objasni broj; ne sipa i ne otvara modal.
## Tap ide na puštanje prsta; emulirani miš s telefona se proguta (isto kao korpa).
func _on_gate_count_input(event: InputEvent) -> void:
	if SceneRouter.is_input_blocked():
		return
	var released := false
	if event is InputEventScreenTouch:
		released = not (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.device != InputEvent.DEVICE_ID_EMULATION:
			released = mouse.button_index == MOUSE_BUTTON_LEFT and not mouse.pressed
	else:
		return
	_gate_count.accept_event()
	if released:
		_show_count_tip()


func _show_count_tip() -> void:
	if _gate_count == null or not _gate_count.visible or playfield == null:
		return
	if _count_tip == null:
		_count_tip = NeedCoinsBubble.new()
		_count_tip.name = "CountTip"
		_count_tip.z_index = _gate_count.z_index + 5
		_count_tip.life_sec = COUNT_TIP_SEC
		playfield.add_child(_count_tip)
	Sfx.play("ui_tap")
	_count_tip.show_need(get_count_tip_text(), Rect2(_gate_count.position, _gate_count.size))


## Iznad kapije: limit runde i koliko čeka u vreći (isti broj kao pilula: sjemenke spremne za Arenu).
## Ispod kapije: prag i koliko igrač ima.
func get_count_tip_text() -> String:
	var n := GameState.mergeable_seed_count()
	var gate_min := GameState.arena_gate_min()
	if n < gate_min:
		return S_TIP_GATE % [gate_min, n]
	var more := n - UiCamp.GATE_MAX
	if more > 0:
		return S_TIP_ROUND_MORE % [UiCamp.GATE_MAX, _group_digits(more)]
	return S_TIP_ROUND % UiCamp.GATE_MAX


func get_count_tip() -> NeedCoinsBubble:
	return _count_tip


## 1240 → „1,240" (engleski tekst igre).
static func _group_digits(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out


## GateCount: novi broj = pop 1 → 1,08 → 1 (0,09 s); prelaz na 50 = krem → mint i oznaka
## 0,6 → 1,08 → 1 (0,18 s).
func _pop_gate(n: int, open: bool, plate: StyleBoxFlat) -> void:
	var first := _gate_last_n < 0
	var n_changed := n != _gate_last_n
	var opened := open and not _gate_last_open
	_gate_last_n = n
	_gate_last_open = open
	if first or not _gate_count.is_inside_tree() or GameState.reduce_motion:
		return
	if not n_changed and not opened:
		return
	if _gate_tween != null and _gate_tween.is_valid():
		_gate_tween.kill()
	_gate_tween = create_tween().set_parallel()
	if n_changed:
		_gate_n.pivot_offset = _gate_n.size * 0.5
		_gate_n.scale = Vector2.ONE
		_gate_tween.tween_property(_gate_n, "scale", Vector2.ONE * UiMotion.peak(1.08), 0.045)
		_gate_tween.chain().tween_property(_gate_n, "scale", Vector2.ONE, 0.045)
	if opened:
		Sfx.play("gate_open")
		plate.bg_color = Color("#FFF8F0")
		_gate_tween.tween_property(plate, "bg_color", UiCamp.MINT, 0.18)
		_gate_mark.pivot_offset = _gate_mark.size * 0.5
		_gate_mark.scale = Vector2.ONE * UiMotion.from_scale(0.6)
		var mk := create_tween()
		mk.tween_property(_gate_mark, "scale", Vector2.ONE * UiMotion.peak(1.08), 0.12).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)
		mk.tween_property(_gate_mark, "scale", Vector2.ONE, 0.06)


## Koliko sjemenki ova runda još smije dobiti iz vreće (cap UiCamp.GATE_MAX po rundi).
func round_cap_left() -> int:
	return maxi(0, UiCamp.GATE_MAX - _session_poured)


func get_session_poured() -> int:
	return _session_poured


func _arena_slots_available() -> int:
	return maxi(0, GameState.ARENA_MAX_CHIPS - _chips.size())


func _field_type_counts() -> Dictionary:
	var counts: Dictionary = {}
	for chip in _chips:
		if not is_instance_valid(chip):
			continue
		var type_id := chip.type_id
		counts[type_id] = int(counts.get(type_id, 0)) + 1
	return counts


func _pour_available_seeds() -> int:
	var slots := _arena_slots_available()
	if slots <= 0:
		return 0
	var bag_count := GameState.sum_seed_bag_only()
	if bag_count <= 0:
		return 0
	var to_pour := mini(mini(slots, bag_count), round_cap_left())
	if to_pour <= 0:
		return 0
	var pulled: Array = GameState.pull_seeds_to_arena(to_pour, _field_type_counts())
	if pulled.is_empty():
		return 0
	_session_poured += pulled.size()
	var spawned := _spawn_poured_chips(pulled)
	_animate_pour(spawned)
	_repel_chips_from_bag()
	_wake_pest()
	_resolve_t3_starved_types()
	_resolve_stranded_t2()
	_update_tutorial_cue()
	_refresh_bag()
	return pulled.size()


## Build 21 (10h T2): Muncher (Nibbs) spava dok prvi spoj u Areni nije urađen — igrač uči spajanje na
## miru (ranije ga je sipanje budilo usred lekcije „Merge" i jeo je sjeme). Prvi spoj ga probudi.
## Prvo buđenje ikad: oblačić „Nibbs is awake …" (baner bi bio isti tekst dvaput).
func _wake_pest() -> void:
	if _pest == null or not GameState.has_first_merge():
		return
	_pest.on_seeds_poured(not _chips.is_empty())
	if _pest.is_active() and GameState.should_show_arena_pest_tutorial():
		if _cue:
			_cue.show_message(CUE_PEST_AWAKE)
		GameState.mark_arena_pest_tutorial_shown()
		_pest.hide_awake_banner()


func _try_auto_refill() -> void:
	if _auto_pouring:
		return
	if _chips.size() <= 0 or _chips.size() > ARENA_AUTO_REFILL_AT:
		return
	if GameState.sum_seed_bag_only() <= 0:
		return
	if _arena_slots_available() <= 0 or round_cap_left() <= 0:
		return
	_auto_pouring = true
	var poured := _pour_available_seeds()
	_auto_pouring = false
	if poured <= 0:
		return
	if (
		_chips.size() > 0
		and _chips.size() <= ARENA_AUTO_REFILL_AT
		and GameState.sum_seed_bag_only() > 0
		and _arena_slots_available() > 0
		and round_cap_left() > 0
	):
		call_deferred("_try_auto_refill")


func _get_bag_keepout_rect() -> Rect2:
	if _seed_bag == null:
		return Rect2()
	var anchor := _seed_bag.get_base_position() + Vector2(UiArena.BAG_HIT.x * 0.5, UiArena.BAG_HIT.y)
	return Rect2(anchor + UiArena.BAG_KEEPOUT.position, UiArena.BAG_KEEPOUT.size)


func _get_pip_keepout_rect() -> Rect2:
	if arena_pip == null:
		return Rect2()
	return Rect2(arena_pip.position - UiArena.PIP_KEEPOUT_GROW, arena_pip.size + UiArena.PIP_KEEPOUT_GROW * 2.0)


## Zone kroz koje sjemenka ne prolazi ni kad se vuce (vreca, Pip).
func _physical_keepouts() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for zone in [_get_bag_keepout_rect(), _get_pip_keepout_rect()]:
		if zone.size.x > 1.0:
			out.append(zone)
	return out


## Spawn izbjegava gnijezdo (overlay, ne prepreka) — combo keepout je otpao s pilulom.
func _spawn_keepouts() -> Array[Rect2]:
	var out := _physical_keepouts()
	out.append(UiArena.nest_keepout(playfield.size))
	return out


func _pest_bounds() -> Rect2:
	return Rect2(Vector2.ZERO, playfield.size)


## Najbliza ivica zone koja ostaje u polju — manje "skakanja" nego radijalni guranje.
func _push_out_of(zone: Rect2, center: Vector2, bounds: Rect2) -> Vector2:
	var options: Array[Vector2] = [
		Vector2(zone.position.x - 1.0, center.y),
		Vector2(zone.end.x + 1.0, center.y),
		Vector2(center.x, zone.position.y - 1.0),
		Vector2(center.x, zone.end.y + 1.0),
	]
	var best := center
	var best_d := INF
	for p in options:
		if not bounds.grow(0.5).has_point(p):
			continue
		var d := center.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best


func _repel_chips_from_bag() -> void:
	var zones := _physical_keepouts()
	if zones.is_empty():
		return
	var bounds := _playfield_bounds()
	for chip in _chips:
		if not is_instance_valid(chip) or chip.is_dragging() or chip.is_auto_flying():
			continue
		var center := chip.get_center()
		var moved := false
		for zone in zones:
			if zone.has_point(center):
				center = _push_out_of(zone, center, bounds)
				moved = true
		if moved:
			chip.set_center(center)
			_sync_chip_pos(chip)


## Rešetkasti spawn (UiArena.spawn_slots) — slucajni puca iznad ~22 sjemenke na polju.
func _spawn_poured_chips(entries: Array) -> Array[ArenaSeedChip]:
	_clear_vfx_done_this_pour = false
	var existing: Array[Vector2] = []
	for chip in _chips:
		existing.append(chip.get_center())
	var bounds := _playfield_bounds()
	var slots := UiArena.spawn_slots(
		_chips.size() + entries.size(), bounds, _spawn_keepouts(), existing, CHIP_MIN_DIST, _rng
	)
	var spawned: Array[ArenaSeedChip] = []
	# Crtež sjemenke nastaje u letu (ArenaSeedChip.play_pour_in) — samo kad leta ima.
	var lazy_art := _seed_bag != null and is_inside_tree()
	for entry in entries:
		var chip_id := int(entry.get("chip_id", 0))
		var type_id := str(entry.get("type_id", ""))
		var tier := int(entry.get("tier", 1))
		var pos: Vector2 = slots.pop_back() if not slots.is_empty() else _random_chip_position(existing, bounds)
		existing.append(pos)
		var chip := ArenaSeedChip.new()
		chip.setup(chip_id, type_id, pos, tier, lazy_art)
		chip.drag_started.connect(_on_chip_drag_started)
		chip.drag_released.connect(_on_chip_released)
		playfield.add_child(chip)
		_chips.append(chip)
		spawned.append(chip)
		_chip_data[chip_id] = {"chip_id": chip_id, "type_id": type_id, "tier": tier, "pos": pos}
	var moved_any := false
	for chip in spawned:
		moved_any = _resolve_overlaps_any(chip) or moved_any
	# Pushes can shove older chips into each other — settle the whole field (najviše 3
	# prolaza; prolaz u kojem se ništa ne pomjeri ne mijenja ništa, pa se tu staje).
	var sweeps := 0
	while moved_any and sweeps < 3:
		moved_any = false
		for chip in _chips:
			moved_any = _resolve_overlaps_any(chip) or moved_any
		sweeps += 1
	return spawned


## Pour: vreca se nagne, sjemenke izlijecu iz vrata s razmakom 0,04 s.
func _animate_pour(spawned: Array[ArenaSeedChip]) -> void:
	if _seed_bag == null:
		return
	_seed_bag.play_pour()
	var mouth := _bag_mouth_local()
	for i in spawned.size():
		if is_instance_valid(spawned[i]):
			spawned[i].play_pour_in(mouth, float(i) * POUR_STAGGER_SEC)


## Granice centara sjemenki; vreca i Pip su keepout zone unutar njih.
func _playfield_bounds() -> Rect2:
	var field := playfield.size
	if field.x < 10.0:
		field = Vector2(1000.0, 900.0)
	return Rect2(FIELD_MARGIN, FIELD_MARGIN, field.x - FIELD_MARGIN * 2.0, field.y - FIELD_MARGIN * 2.0)


func _random_chip_position(existing: Array[Vector2], bounds: Rect2) -> Vector2:
	# On a crowded field, fall back to the roomiest candidate instead of a
	# blind random spot — big chips otherwise land stacked on each other.
	var best := Vector2.ZERO
	var best_gap := -1.0
	for _attempt in 48:
		var p := Vector2(
			randf_range(bounds.position.x, bounds.position.x + bounds.size.x),
			randf_range(bounds.position.y, bounds.position.y + bounds.size.y)
		)
		var gap := INF
		for other in existing:
			gap = minf(gap, p.distance_to(other))
		if gap >= CHIP_MIN_DIST:
			return p
		if gap > best_gap:
			best_gap = gap
			best = p
	return best


## Granice i zone se u jednom frejmu ne mijenjaju, a razmicanje pri sipanju zove ovo stotinama
## puta (svaki poziv je ranije gradio dva niza) — računaju se jednom po frejmu.
func _sync_chip_pos(chip: ArenaSeedChip) -> void:
	var frame := Engine.get_process_frames()
	if frame != _geo_frame:
		_geo_frame = frame
		_geo_bounds = _playfield_bounds()
		_geo_keepouts = _physical_keepouts()
	var bounds := _geo_bounds
	var center := chip.get_center()
	center.x = clampf(center.x, bounds.position.x, bounds.end.x)
	center.y = clampf(center.y, bounds.position.y, bounds.end.y)
	for zone in _geo_keepouts:
		if zone.has_point(center):
			center = _push_out_of(zone, center, bounds)
	chip.set_center(center)
	if _chip_data.has(chip.chip_id):
		_chip_data[chip.chip_id]["pos"] = center


func _can_merge_chips(a: ArenaSeedChip, b: ArenaSeedChip) -> bool:
	return a.type_id == b.type_id and a.tier == b.tier


func _resolve_overlaps(moved: ArenaSeedChip) -> void:
	_resolve_overlaps_any(moved)
	_repel_chips_from_bag()


## Razmakne `moved` od ostalih; vraća true ako je išta pomjereno (spawn zna kad da stane).
## Bez guranja iz vreće — to radi pozivalac jednom (spawn: _pour_available_seeds).
func _resolve_overlaps_any(moved: ArenaSeedChip) -> bool:
	# Auto Merge pravilo 4: razmicanje ne dira sjemenke u letu ni sjemenku u prstu (ni kao „moved" ni
	# kao „other"). Bug-hunt AM-03 / AM-04: auto spoj sleti (ili stane) tik uz sjemenku koju igrač drži
	# mirno — razmicanje ju je gurnulo do ~40 px ispod prsta. Držana se razmakne kad je pusti.
	if not is_instance_valid(moved) or moved.is_auto_flying() or moved.is_dragging():
		return false
	var moved_any := false
	var sep_sq := (CHIP_SEPARATION - 0.5) * (CHIP_SEPARATION - 0.5)
	for _pass in 14:
		var moved_center := moved.get_center()
		var fixed_any := false
		for other in _chips:
			if other == moved or not is_instance_valid(other) or other.is_auto_flying() or other.is_dragging():
				continue
			var other_center := other.get_center()
			# Kvadrat udaljenosti prvo — većina parova je daleko, bez korijena.
			if moved_center.distance_squared_to(other_center) >= sep_sq:
				continue
			var dist := moved_center.distance_to(other_center)
			fixed_any = true
			var overlap := CHIP_SEPARATION - maxf(dist, 0.001)
			var dir: Vector2
			if dist < 6.0:
				dir = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
			else:
				dir = (moved_center - other_center).normalized()
			var mismatch := not _can_merge_chips(moved, other)
			# Soft repulsion — blaže za različit tip/tier.
			var repulse := 0.32 if mismatch else 0.44
			var push := overlap * repulse
			moved.set_center(moved_center + dir * push)
			other.set_center(other_center - dir * push * 0.85)
			_sync_chip_pos(moved)
			_sync_chip_pos(other)
			moved_center = moved.get_center()
		if not fixed_any:
			break
		moved_any = true
	return moved_any


func _on_chip_released(chip: ArenaSeedChip) -> void:
	_stamp_touch(chip)
	_last_out_by_pest = false
	_clear_magnet_lock()
	_clear_pair_pulses()
	# Q-14: nagib prati zadnju uhvaćenu sjemenku; puštanje druge (drugi prst) ga ne gasi.
	if _seed_lean != null and _seed_lean.holds(chip):
		_seed_lean.end()
	_sync_chip_pos(chip)
	var partner := _find_snap_partner(chip)
	if partner != null:
		if _apply_merge(chip, partner, (chip.get_center() + partner.get_center()) * 0.5, false):
			return
	elif _has_near_miss(chip):
		Sfx.play("seed_wobble")
		chip.play_wobble()
	else:
		Sfx.play("seed_drop")
	_resolve_overlaps(chip)
	_repel_chips_from_bag()
	_resolve_t3_starved_types()
	_resolve_stranded_t2()
	_refresh_bag()
	call_deferred("_end_session_if_settled")


## Spoj para: `keep` ostaje (novi tier na `merged_center`), `gone` nestaje. Isti put za ručni spoj
## (puštena sjemenka) i Auto Merge (`auto` = true): Journal, ★3 u stash, T3 trenutak, dnevni zadatak,
## vacuum pravila. Auto spoj ne broji combo (ni coine comboa) i ne ulazi u statistiku aktivnosti
## (boost-auto-merge.md § pravilo 7). Vraća false ako domena odbije spoj (ništa se ne mijenja).
func _apply_merge(keep: ArenaSeedChip, gone: ArenaSeedChip, merged_center: Vector2, auto: bool) -> bool:
	var first_merge := not GameState.has_first_merge()
	var result := GameState.try_merge_arena_chips(keep.chip_id, gone.chip_id, _chip_data, not auto)
	if not bool(result.get("ok", false)):
		return false
	_last_out_by_pest = false
	_remove_chip(gone)
	if first_merge:
		_wake_pest()
	var new_tier := int(result.get("new_tier", 2))
	var t3 := new_tier >= GameState.MAX_MERGE_TIER
	keep.set_center(merged_center)
	keep.set_tier(new_tier)
	_chip_data[keep.chip_id] = {
		"chip_id": keep.chip_id,
		"type_id": keep.type_id,
		"tier": new_tier,
		"pos": merged_center,
	}
	if not auto:
		register_arena_combo_merge(merged_center, t3)
	if t3:
		Sfx.play("merge_t3")
		Sfx.haptic(40)
	elif auto:
		Sfx.play("merge")
	else:
		# Combo penje ton spajanja (pola tona po koraku iz kataloga).
		Sfx.play("merge", maxi(0, _combo_count - 1))
	if new_tier == 2:
		GameState.note_arena_daily_event("merge_t2")
	elif t3:
		GameState.note_arena_daily_event("make_t3")
	if t3:
		_add_session_t3()
		if _pest:
			_pest.on_t3_created()
		GameState.stash_garden_crystal(keep.type_id)
		_play_t3_moment(keep.type_id, merged_center)
		_try_weekly_bloom(keep.type_id, merged_center)
		_remove_chip(keep)
	else:
		keep.play_merge_pop()
		_resolve_overlaps(keep)
	_resolve_t3_starved_types()
	_resolve_stranded_t2()
	_update_tutorial_cue()
	_refresh_bag()
	_try_auto_refill()
	_resolve_t3_starved_types()
	_maybe_play_clear_vfx()
	call_deferred("_end_session_if_settled")
	return true


## Pusten blizu sjemenke s kojom ne moze (drugi tip ili tier) — wobble kao feedback.
func _has_near_miss(chip: ArenaSeedChip) -> bool:
	for other in _chips:
		if other == chip or not is_instance_valid(other):
			continue
		if chip.get_center().distance_to(other.get_center()) < GameState.ARENA_SNAP_DISTANCE:
			return true
	return false


## T3 trenutak (0,74 s): burst prsten, pa kristal odleti u gornji desni ugao polja
## (gdje je stajao stash brojac) i nestane. Tweenovi su vezani za ring/ghost.
func _play_t3_moment(type_id: String, at_local: Vector2) -> void:
	var origin := at_local + playfield.global_position - global_position
	if not UiMotion.fx():
		# Reduce motion: bez prstena — cvijet odmah leti u kut (to je informacija gdje je otišao).
		_fly_t3_ghost(type_id, origin, 0.0)
		return
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.z_index = 70
	ring.add_theme_stylebox_override("panel", UiArena.ring_style(999.0, T3_RING_WIDTH, UiArena.FLASH))
	ring.size = Vector2(T3_RING_SIZE, T3_RING_SIZE)
	ring.pivot_offset = ring.size * 0.5
	ring.position = origin - ring.size * 0.5
	ring.scale = Vector2.ONE * T3_RING_START
	ring.modulate.a = 0.75
	add_child(ring)
	_fx_nodes.append(ring)
	var ring_tw := ring.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ring_tw.tween_property(ring, "scale", Vector2.ONE * UiMotion.peak(T3_RING_END), T3_RING_SEC)
	ring_tw.tween_property(ring, "modulate:a", 0.0, T3_RING_SEC)
	ring_tw.chain().tween_callback(_free_fx.bind(ring))
	_fly_t3_ghost(type_id, origin, T3_RING_SEC)


func _fly_t3_ghost(type_id: String, origin: Vector2, delay: float) -> void:
	var ghost := ArenaVacuumFly.new()
	add_child(ghost)
	ghost.setup(type_id, GameState.MAX_MERGE_TIER, origin)
	ghost.z_index = 71
	_fx_nodes.append(ghost)
	var target := playfield.position + Vector2(
		playfield.size.x - UiArena.CRYSTAL_EXIT_INSET.x, UiArena.CRYSTAL_EXIT_INSET.y
	)
	var fly := ghost.create_tween()
	fly.tween_interval(maxf(0.001, delay))
	fly.tween_property(ghost, "position", target - ghost.size * 0.5, T3_FLY_SEC).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(ghost, "scale", Vector2.ONE * T3_FLY_END_SCALE, T3_FLY_SEC).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(ghost, "modulate:a", 0.0, T3_FLY_SEC * 0.5).set_delay(T3_FLY_SEC * 0.5)
	fly.tween_callback(_on_t3_crystal_arrived.bind(ghost))
	var whoosh := ghost.create_tween()
	whoosh.tween_interval(maxf(0.001, delay))
	whoosh.tween_callback(func() -> void: Sfx.play("crystal_fly"))


func _on_t3_crystal_arrived(ghost: Node) -> void:
	_free_fx(ghost)


func _free_fx(node: Node) -> void:
	_fx_nodes.erase(node)
	if is_instance_valid(node):
		node.queue_free()


func _find_snap_partner(chip: ArenaSeedChip) -> ArenaSeedChip:
	var best: ArenaSeedChip = null
	var best_dist := GameState.ARENA_SNAP_DISTANCE
	for other in _chips:
		if other == chip or other.is_auto_flying():
			continue
		if other.type_id != chip.type_id or other.tier != chip.tier:
			continue
		var dist := chip.get_center().distance_to(other.get_center())
		if dist < best_dist:
			best_dist = dist
			best = other
	return best


func _remove_chip(chip: ArenaSeedChip) -> void:
	if _auto != null:
		_auto.forget(chip)
	_chips.erase(chip)
	_chip_data.erase(chip.chip_id)
	chip.queue_free()
	if _pest:
		_pest.on_field_chip_count_changed(_chips.size())


func _bag_mouth_local() -> Vector2:
	if playfield == null:
		return Vector2.ZERO
	if _seed_bag == null:
		return Vector2(playfield.size.x * 0.5, playfield.size.y - 24.0)
	return _seed_bag.get_mouth_position()


func _vacuum_fly_chip(chip: ArenaSeedChip) -> void:
	if not is_instance_valid(chip) or playfield == null:
		return
	var seed_type := chip.type_id
	var seed_tier := chip.tier
	var center := chip.get_center()
	_remove_chip(chip)
	var ghost := ArenaVacuumFly.new()
	playfield.add_child(ghost)
	ghost.setup(seed_type, seed_tier, center)
	_vacuum_flies.append(ghost)
	var delay := float(_vacuum_fly_stagger) * VACUUM_FLY_STAGGER_SEC
	_vacuum_fly_stagger += 1
	var end_pos := _bag_mouth_local() - ghost.size * 0.5
	var tw := create_tween()
	_vacuum_fly_tweens.append(tw)
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void: Sfx.play("vacuum"))
	tw.tween_property(ghost, "position", end_pos, VACUUM_FLY_SEC).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(
		ghost, "scale", Vector2(VACUUM_FLY_END_SCALE, VACUUM_FLY_END_SCALE), VACUUM_FLY_SEC
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(_on_vacuum_fly_arrived.bind(ghost, tw))


func _on_vacuum_fly_arrived(ghost: Control, tw: Tween) -> void:
	_vacuum_fly_tweens.erase(tw)
	_vacuum_flies.erase(ghost)
	if is_instance_valid(ghost):
		ghost.queue_free()
	_punch_seed_bag()
	call_deferred("_end_session_if_settled")


func _punch_seed_bag() -> void:
	if _seed_bag == null:
		return
	if _bag_punch_tween != null:
		_bag_punch_tween.kill()
		_bag_punch_tween = null
	_seed_bag.pivot_offset = _seed_bag.size * 0.5
	_seed_bag.scale = Vector2.ONE
	_bag_punch_tween = create_tween()
	_bag_punch_tween.tween_property(
		_seed_bag, "scale", Vector2.ONE * UiMotion.peak(VACUUM_BAG_PUNCH_SCALE), VACUUM_BAG_PUNCH_UP_SEC
	)
	_bag_punch_tween.tween_property(_seed_bag, "scale", Vector2.ONE, VACUUM_BAG_PUNCH_DOWN_SEC)


func _kill_vacuum_flies() -> void:
	for tw in _vacuum_fly_tweens:
		if tw != null:
			tw.kill()
	_vacuum_fly_tweens.clear()
	for ghost in _vacuum_flies:
		if is_instance_valid(ghost):
			ghost.queue_free()
	_vacuum_flies.clear()
	_vacuum_fly_stagger = 0
	if _bag_punch_tween != null:
		_bag_punch_tween.kill()
		_bag_punch_tween = null
	if _seed_bag != null:
		_seed_bag.scale = Vector2.ONE
	for node in _fx_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_fx_nodes.clear()


func _type_t1_eq(type_id: String) -> int:
	var field_t1 := 0
	var field_t2 := 0
	for chip in _chips:
		if not is_instance_valid(chip):
			continue
		if chip.type_id != type_id:
			continue
		if chip.tier == 1:
			field_t1 += 1
		elif chip.tier == 2:
			field_t2 += 1
	return field_t1 + field_t2 * 2 + _pourable_bag_t1(type_id)


func _pourable_bag_t1(type_id: String) -> int:
	if GameState.is_arena_pour_locked(type_id):
		return 0
	# Cap runde: iz vreće može doći samo ono što runda još smije dobiti.
	var bag_n := mini(int(GameState.seed_bag.get(type_id, 0)), round_cap_left())
	if bag_n < 4:
		return 0
	return bag_n


func _resolve_t3_starved_types() -> void:
	_vacuum_fly_stagger = 0
	var type_ids: Dictionary = {}
	for chip in _chips:
		if not is_instance_valid(chip):
			continue
		if chip.tier != 1 and chip.tier != 2:
			continue
		type_ids[chip.type_id] = true
	var vacuumed_any := false
	var leftover_became_pourable := false
	for type_id in type_ids:
		var id := str(type_id)
		if _type_t1_eq(id) >= 4:
			continue
		var idle: Array[ArenaSeedChip] = []
		var needed := 0
		for chip in _chips:
			if not is_instance_valid(chip) or not _chips.has(chip):
				continue
			if chip.type_id != id:
				continue
			if chip.is_dragging() or chip.is_auto_flying():
				continue
			if chip.tier == 1:
				idle.append(chip)
				needed += 1
			elif chip.tier == 2:
				idle.append(chip)
				needed += 2
		if idle.is_empty() or needed <= 0:
			continue
		var added := GameState.add_seeds_to_bag_unbounded(id, needed)
		if added < needed:
			continue
		for chip in idle:
			if is_instance_valid(chip) and _chips.has(chip):
				_vacuum_fly_chip(chip)
		if int(GameState.seed_bag.get(id, 0)) >= 4:
			GameState.unlock_arena_pour_type(id)
			leftover_became_pourable = true
		else:
			GameState.lock_arena_pour_type(id)
		vacuumed_any = true
	if vacuumed_any:
		GameState.save_player_save_soon()
		# S32 — empty field after leftover that now makes a T3 set; do not dump other bag types.
		if leftover_became_pourable and _chips.is_empty() and not _auto_pouring:
			_auto_pouring = true
			_pour_available_seeds()
			_auto_pouring = false


func _t2_has_pair_chance(chip: ArenaSeedChip) -> bool:
	var type_id := chip.type_id
	var other_t2 := 0
	var field_t1 := 0
	for other in _chips:
		if not is_instance_valid(other) or other == chip:
			continue
		if other.type_id != type_id:
			continue
		if other.tier == 2:
			other_t2 += 1
		elif other.tier == 1:
			field_t1 += 1
	if other_t2 > 0:
		return true
	if int(GameState.seed_bag.get(type_id, 0)) > 0 and round_cap_left() > 0:
		return true
	return field_t1 >= 2


func _resolve_stranded_t2() -> void:
	_vacuum_fly_stagger = 0
	var snapshot: Array[ArenaSeedChip] = []
	for chip in _chips:
		if is_instance_valid(chip) and chip.tier == 2 and not chip.is_auto_flying():
			snapshot.append(chip)
	var recycled_any := false
	for chip in snapshot:
		if not is_instance_valid(chip) or not _chips.has(chip):
			continue
		if chip.tier != 2:
			continue
		if _t2_has_pair_chance(chip):
			continue
		var added := GameState.add_seeds_to_bag(chip.type_id, 2)
		if added < 2:
			continue
		_vacuum_fly_chip(chip)
		recycled_any = true
	if recycled_any:
		GameState.save_player_save_soon()
		_try_auto_refill()


func _refresh_bag() -> void:
	if _seed_bag == null:
		return
	var bag_count := GameState.sum_seed_bag_only()
	var slots := _arena_slots_available()
	var gate_open := _session_open or not _chips.is_empty() or GameState.arena_gate_open()
	# U rundi brojač vreće pokazuje koliko OVA runda još može dobiti (cap 200), ne cijelu vreću.
	var cap_left := round_cap_left() if _session_open else UiCamp.GATE_MAX
	var can_pour := bag_count > 0 and slots > 0 and gate_open and cap_left > 0
	_seed_bag.set_state(mini(bag_count, cap_left), can_pour, GameState.get_bag_preview_types())
	var show_gate := not _session_open and _chips.is_empty()
	_seed_bag.set_counter_visible(not show_gate)
	_apply_gate_count(show_gate)
	_layout_bag()
	_repel_chips_from_bag()


## Jedini rucni izlaz koji je ostao — "Back to Camp" iz "You need more seeds" overlaya.
func _end_session_to_camp() -> void:
	# P12: par u letu prvo sleti (spoj), pa tek onda sjemenke polja idu u vreću.
	if _auto != null:
		_auto.finish_now("camp")
	_session_open = false
	_hide_need_more_overlay()
	_reset_session_feel()
	_clear_combo()
	_clear_pair_pulses()
	_clear_merge_hint()
	GameState.commit_arena_chips_to_bag(_chip_data)
	_clear_field_chips()
	GameState.clear_arena_pour_locks()
	if _pest:
		_pest.reset_to_nest()
	_set_hub_nav_locked(false)
	GameState.go_to_camp_hub()


func _clear_field_chips() -> void:
	if _auto != null:
		_auto.cancel("round")
	if _seed_lean != null:
		_seed_lean.reset()
	_kill_vacuum_flies()
	for chip in _chips:
		if is_instance_valid(chip):
			chip.queue_free()
	_chips.clear()
	_chip_data.clear()


## Oblacic iznad vrece stoji samo dok tutorial traje i polje je prazno.
func _update_tutorial_cue() -> void:
	if _cue == null:
		return
	# FIX-TEL-6e: kad igra ima vodič (lekcije arena_pour / arena_merge), stari oblačić šuti.
	_cue.set_tutorial_visible(GameState.should_prompt_merge_tutorial() and _chips.is_empty() and not Guide.enabled())


# ── Build 22 · boost Auto Merge (docs/06-production/build-22/boost-auto-merge.md) ──────────────

func _setup_auto_merge() -> void:
	if _auto != null or playfield == null:
		return
	_auto = ArenaAutoMerge.new()
	add_child(_auto)
	_auto.setup(self)
	_auto.flight_started.connect(_on_auto_flight_started)
	_auto_badge = ArenaAutoMergeBadge.new()
	playfield.add_child(_auto_badge)
	_auto_fx = ArenaAutoMergeFx.new()
	playfield.add_child(_auto_fx)
	_layout_arena_pip()


func _tick_auto_merge(delta: float) -> void:
	if _auto == null:
		return
	_auto.tick(delta)
	if _auto_badge == null:
		return
	var reason := _auto.last_pause_reason()
	var show := reason != "off" and reason != "no_round"
	_auto_badge.set_state(show, _auto.progress(), not reason.is_empty())


## Build 24 · C4 (testovi): pravilo i brojač vibracija para.
func get_pair_buzz() -> ArenaPairBuzz:
	return _pair_buzz


## Build 24 · C7 (smoke, bench): nagib istih sjemenki prema sjemenci u ruci.
func get_seed_lean() -> ArenaSeedLean:
	return _seed_lean


func get_auto_merge() -> ArenaAutoMerge:
	return _auto


func get_auto_merge_badge() -> ArenaAutoMergeBadge:
	return _auto_badge


func get_auto_merge_fx() -> ArenaAutoMergeFx:
	return _auto_fx


## Pravilo 1: smije li Auto Merge uzeti ovu sjemenku (isključenja 1a–1h).
func auto_merge_eligible(chip: ArenaSeedChip, held: ArenaSeedChip = null) -> bool:
	if chip == null or not is_instance_valid(chip) or not _chips.has(chip):
		return false
	var pest_target: ArenaSeedChip = _pest.get_target_chip() if _pest != null else null
	return _auto_merge_chip_ok(chip, _held_group_keys(held), pest_target, get_merge_hint_target())


## Lista kandidata: zajedničke stvari (držane grupe, meta Nibbsa, meta Hinta) jednom, ne po
## sjemenci — 30 sjemenki je ranije koštalo ~0,6 ms po izboru para (bench, § 6a).
func auto_merge_candidates() -> Array:
	var held := _held_group_keys()
	var pest_target: ArenaSeedChip = _pest.get_target_chip() if _pest != null else null
	var hint := get_merge_hint_target()
	var out: Array = []
	for chip in _chips:
		if is_instance_valid(chip) and _auto_merge_chip_ok(chip, held, pest_target, hint):
			out.append(chip)
	return out


## Pravilo 1h za SVE prste (bug-hunt AM-01): grupe „vrsta:tier" svih sjemenki koje igrač drži.
## Ranije se gledala samo prva držana (`_get_dragging_chip`), pa je par grupe koju drži drugi prst
## mogao odletjeti ispred njega.
func _held_group_keys(extra: ArenaSeedChip = null) -> Dictionary:
	var keys := {}
	for chip in _chips:
		if is_instance_valid(chip) and chip.is_dragging():
			keys[ArenaAutoMerge.group_key(chip)] = true
	if extra != null and is_instance_valid(extra):
		keys[ArenaAutoMerge.group_key(extra)] = true
	return keys


func _auto_merge_chip_ok(chip: ArenaSeedChip, held: Dictionary, pest_target: ArenaSeedChip, hint: Node) -> bool:
	if chip.tier >= GameState.MAX_MERGE_TIER or chip.is_queued_for_deletion():
		return false
	if chip == pest_target or chip == hint or chip.magnet_partner:
		return false
	if chip.is_being_eaten() or chip.is_pouring_in():
		return false
	# Držana, upravo puštena (P13), grupa koju igrač drži, u letu — ArenaAutoMerge.chip_free.
	return ArenaAutoMerge.chip_free(chip, held, _auto.clock if _auto != null else 0.0)


## P13 · pravilo 4b: trenutak dodira na satu Auto Mergea (upravo puštena = još „u ruci").
func _stamp_touch(chip: ArenaSeedChip) -> void:
	if _auto != null and is_instance_valid(chip):
		chip.last_touch_t = _auto.clock


## P13: drži li igrač ijednu sjemenku (razlog odbačenog nišana: "grab").
func auto_merge_player_holds() -> bool:
	return _get_dragging_chip() != null


func auto_merge_level() -> int:
	return GameState.get_auto_merge_level()


func auto_merge_round_live() -> bool:
	return _session_open and not _chips.is_empty()


func auto_merge_page_visible() -> bool:
	return _page_active and is_visible_in_tree()


## Tutorijal: prvi spoj je uvijek igračev; nijedna lekcija vodiča ne smije biti na ekranu.
func auto_merge_tutorial_blocks() -> bool:
	return not GameState.has_first_merge() or Guide.is_running()


func auto_merge_popup_open() -> bool:
	if need_more_overlay != null and need_more_overlay.is_open():
		return true
	return PopupModal.any_open(get_tree()) or SettingsScreen.is_open(get_tree())


## Centar budnog Nibbsa (lovi / jede / budi se) ili null kad spava ili je zaleđen.
func auto_merge_pest_center() -> Variant:
	if _pest == null or not _pest.is_awake_hungry():
		return null
	return _pest.get_center_point()


## Tačka susreta: unutar polja, van korpe i Pipa (isto pravilo kao za spuštenu sjemenku).
func auto_merge_settle_point(mid: Vector2) -> Vector2:
	var bounds := _playfield_bounds()
	var p := Vector2(clampf(mid.x, bounds.position.x, bounds.end.x), clampf(mid.y, bounds.position.y, bounds.end.y))
	for zone in _physical_keepouts():
		if zone.has_point(p):
			p = _push_out_of(zone, p, bounds)
	return p


func auto_merge_sync_pos(chip: ArenaSeedChip) -> void:
	if _chip_data.has(chip.chip_id):
		_chip_data[chip.chip_id]["pos"] = chip.get_center()


func auto_merge_has_chip(chip: ArenaSeedChip) -> bool:
	return _chips.has(chip)


func auto_merge_land(a: ArenaSeedChip, b: ArenaSeedChip, meet: Vector2) -> void:
	if _apply_merge(a, b, meet, true):
		if _auto_fx != null:
			_auto_fx.play(meet)
		return
	# Domena odbila (ne bi smjelo): sjemenke ostaju, samo se razmaknu.
	for chip in [a, b]:
		if is_instance_valid(chip) and _chips.has(chip):
			_resolve_overlaps(chip)


## Poništen let: sjemenke ostaju gdje jesu (stegnute u polje), razmaknu se od susjeda.
func auto_merge_cancelled(chips: Array, _reason: String) -> void:
	for raw in chips:
		var chip := raw as ArenaSeedChip
		if chip == null or not is_instance_valid(chip) or not _chips.has(chip) or chip.is_dragging():
			continue
		_sync_chip_pos(chip)
		_resolve_overlaps_any(chip)


func _on_auto_flight_started(a: ArenaSeedChip, b: ArenaSeedChip, _meet: Vector2) -> void:
	_raise_chips_for_touch([a, b])
	Sfx.play("auto_merge")
	if _auto_badge != null:
		_auto_badge.pop()


## Bug-hunt AM-02: sjemenka u letu je nacrtana iznad ostalih (z 9), ali Godot dodir daje kontroli
## po redoslijedu u stablu, ne po z_index — prst na sjemenku u letu je hvatao sjemenku ISPOD nje.
## Par se pomjeri iza zadnje sjemenke u stablu (ne iza ostalih čvorova polja: modal, toast, vodič
## ostaju iznad), pa dodir ide onome što igrač vidi na vrhu. P12: sjemenka u letu dodir proguta
## (ArenaSeedChip._gui_input) — ne hvata se i ne propada na sjemenku ispod.
func _raise_chips_for_touch(chips: Array) -> void:
	if playfield == null:
		return
	for raw in chips:
		var chip := raw as ArenaSeedChip
		if chip == null or not is_instance_valid(chip) or chip.get_parent() != playfield:
			continue
		var top := -1
		for other in _chips:
			if is_instance_valid(other) and other.get_parent() == playfield:
				top = maxi(top, other.get_index())
		if top > chip.get_index():
			playfield.move_child(chip, top)
