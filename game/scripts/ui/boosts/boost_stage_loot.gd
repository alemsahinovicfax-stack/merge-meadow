class_name BoostStageLoot
extends BoostStageRun

## U3b · pregled Loot Boosta (spec § 2, run.js lootScript): kratka trka skupi 12 novčića i 4
## sjemenke (pravilo skupljanja iz igre, Magnet Lv 0), trka stane (6,35 s), ekran se zatamni i
## dođe ladica nagrade kao na kraju trke (loot_screen.gd: RewardTray + zlatna pločica „Loot Boost
## ×1.5"): pod svakim pojačanim brojem „from N", ispod red „This run: …". Brojevi su iz igre:
## GameState.scale_loot_coins / scale_loot_seeds (najveći ostatak), 12 → 15 / 18 / 21 / 24,
## 4 → 5 / 6 / 7 / 8. Odluka 16: Magnet Lv 0, bez parova.
## Ladica se gradi u pripremi za svih 5 nivoa (nivo samo pokaže svoju); pojavljivanje i „pop"
## čipova (0,6 → 1 back out, 0,24 s, razmak 0,09 — UiPopups ANIM) vodi `_render` — NE
## RewardTray.reveal(), jer on pušta „loot_reveal" (pregled je tih).

const LOOP := 10.6
const STILLS: Array[float] = [2.0, 4.0, 7.6]
## Vinjeta kartice: ladica sa zlatnom pločicom, Pip ispod nje.
const CARD_T := 8.0
const RUN_END := 6.35
const TRAY_AT := 6.55
const TRAY_FADE := 0.2
const SWIPE_A := 3.05
const SWIPE_B := 4.55
## Zatamnjenje kraja trke (run.js: 0,5 · seg(end + 0,05, end + 0,35)).
const DIM_COLOR := Color("#1A161E")
const DIM_ALPHA := 0.5
const DIM_FROM := 0.05
const DIM_TO := 0.35
## UiPopups.ANIM chip_in / chip_stagger, skala od 0,6.
const CHIP_IN := 0.24
const CHIP_STAGGER := 0.09
const CHIP_FROM := 0.6
const Z_TRAY := Z_HUD + 1
## Ladica u isječku (shop.css .rtray: lijevo / desno 60, gore 330; kartica: 230, ispod vrha vinjete).
const TRAY_X := 60.0
const TRAY_TOP := 330.0
const CARD_TRAY_X := 230.0
const CARD_TRAY_SCALE := 0.8
## Vrh ploče ladice ispod vrha vinjete (px pozornice; mockup boosters-run.png).
const CARD_TRAY_TOP := 60.0
## Vinjeta: Pip je ovoliko px pozornice ispod vrha isječka (ispod ladice se vidi glava).
const CARD_PIP_DOWN := 262.0

var _dim: Node2D = null
var _trays: Array[LootTray] = []
var _tray_lv: int = 0
var _tray: LootTray = null


## Ladica nagrade kraja trke (shop.css .rtray; loot_screen.gd RewardTray): ploča #FFF8F0 s ink rubom
## 6 i tvrdom sjenom, zlatna pločica gore desno (UiPopups.boost_stamp), red čipova, red s brojevima.
class LootTray:
	extends Control

	const BORDER := 6
	const RADIUS := 40
	const SHADOW_Y := 10
	const PILL_RIGHT := 28.0
	const PILL_TOP := -29.0
	const PILL_PAD_L := 22.0
	const PILL_PAD_R := 26.0
	const PILL_PX := 38
	const CHIP_GAP := 18.0
	const NOTE_GAP := 22.0
	const NOTE_PAD := Vector2(26, 22)
	const NOTE_BORDER := 4
	const NOTE_RADIUS := 28
	const NOTE_PX := 32
	const NOTE_LINE := 1.3
	const NOTE_RUN_GAP := 20.0

	var card: bool = false
	var pill: String = ""
	var note: Array = []
	var chips: Array[LootChip] = []
	var _plate: StyleBoxFlat
	var _pill_box: StyleBoxFlat
	var _note_box: StyleBoxFlat
	var _note_rect := Rect2()
	var _note_px: float = NOTE_PX

	## rows: [[ikona, novčić?, broj, skupljeno], …]; note: [[tekst, masno], …] (prazno u kartici).
	func setup(width: float, p_card: bool, p_pill: String, rows: Array, p_note: Array) -> LootTray:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		card = p_card
		pill = p_pill
		note = p_note
		_plate = UiShopV2.hard_shadow(UiShopV2.box(UiShopV2.DISC, RADIUS, BORDER), UiShopV2.SHADOW_BUTTON, SHADOW_Y)
		_pill_box = UiPopups.boost_stamp()
		_note_box = UiShopV2.box(UiShopV2.DISC, NOTE_RADIUS, NOTE_BORDER)
		var pad := Vector3(34, 20, 16) if card else Vector3(60, 30, 26)
		var inner := width - 2.0 * (BORDER + pad.y)
		var n := rows.size()
		var full := LootChip.SIZE_CARD if card else LootChip.SIZE
		var cw := minf(full.x, (inner - CHIP_GAP * float(maxi(0, n - 1))) / float(maxi(1, n)))
		var row_w := cw * n + CHIP_GAP * float(maxi(0, n - 1))
		var x := (width - row_w) * 0.5
		var y := BORDER + pad.x
		for r: Array in rows:
			var c := LootChip.new()
			c.setup(r[0], bool(r[1]), int(r[2]), int(r[3]), Vector2(cw, full.y), card)
			c.position = Vector2(x, y)
			add_child(c)
			chips.append(c)
			x += cw + CHIP_GAP
		y += full.y
		if not card and not note.is_empty():
			y += NOTE_GAP
			var nw := inner
			var text_w := _note_text_w(NOTE_PX)
			var room := nw - 2.0 * (NOTE_PAD.x + NOTE_BORDER)
			_note_px = NOTE_PX if text_w <= room else floorf(NOTE_PX * room / text_w)
			var nh := 2.0 * (NOTE_PAD.y + NOTE_BORDER) + NOTE_PX * NOTE_LINE
			_note_rect = Rect2(BORDER + pad.y, y, nw, nh)
			y += nh
		size = Vector2(width, y + pad.z + BORDER)
		custom_minimum_size = size
		pivot_offset = Vector2(width * 0.5, 0.0)
		if card:
			scale = Vector2.ONE * CARD_TRAY_SCALE
		queue_redraw()
		return self

	func _note_text_w(px: float) -> float:
		var w := 0.0
		for i in note.size():
			var run: Array = note[i]
			w += UiPopups.text_w(900 if bool(run[1]) else 800, px, str(run[0]).strip_edges())
			if i > 0:
				w += NOTE_RUN_GAP
		return w

	func _draw() -> void:
		draw_style_box(_plate, Rect2(Vector2.ZERO, size))
		if not pill.is_empty():
			var pw := PILL_PAD_L + UiPopups.text_w(900, PILL_PX, pill) + PILL_PAD_R
			var pr := Rect2(size.x - PILL_RIGHT - pw, PILL_TOP, pw, UiPopups.STAMP_H)
			draw_style_box(_pill_box, pr)
			UiPopups.draw_text(self, 900, PILL_PX, pill, Vector2(pr.position.x + PILL_PAD_L, pr.get_center().y - PILL_PX * 0.5), UiPopups.OUTLINE)
		if _note_rect.size.x <= 0.0:
			return
		draw_style_box(_note_box, _note_rect)
		var line := float(NOTE_PX) * NOTE_LINE
		var x := _note_rect.position.x + NOTE_BORDER + NOTE_PAD.x
		var y := _note_rect.position.y + NOTE_BORDER + NOTE_PAD.y + (line - _note_px) * 0.5
		for i in note.size():
			var run: Array = note[i]
			var bold := bool(run[1])
			var txt := str(run[0]).strip_edges()
			if i > 0:
				x += NOTE_RUN_GAP * _note_px / NOTE_PX
			UiPopups.draw_text(self, 900 if bold else 800, _note_px, txt, Vector2(x, y), UiShopV2.INK if bold else UiShopV2.INK_SUB)
			x += UiPopups.text_w(900 if bold else 800, _note_px, txt)


## Čip ladice (shop.css .rc): bijeli, ink rub 4; ikona, pojačan broj, „from N" ispod kad se razlikuje.
class LootChip:
	extends Control

	const SIZE := Vector2(196, 220)
	const SIZE_CARD := Vector2(150, 160)
	const BORDER := 4
	const RADIUS := 30
	const GAP := 2.0
	const FROM_PX := 28
	const FROM_LINE := 1.2

	var count: int = 0
	var raw: int = 0
	var _icon: Texture2D = null
	var _coin: bool = true
	var _card: bool = false
	var _box: StyleBoxFlat

	func setup(icon: Texture2D, coin: bool, n: int, p_raw: int, p_size: Vector2, p_card: bool) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon = icon
		_coin = coin
		count = n
		raw = p_raw
		_card = p_card
		_box = UiShopV2.box(Color.WHITE, RADIUS, BORDER)
		size = p_size
		custom_minimum_size = p_size
		pivot_offset = p_size * 0.5

	func from_text() -> String:
		return "" if raw == count else UiBoosts.S_LOOT_FROM % raw

	func _draw() -> void:
		draw_style_box(_box, Rect2(Vector2.ZERO, size))
		var icon_h := 64.0 if _card else 84.0
		var num_px := 48 if _card else 60
		var from_h := FROM_PX * FROM_LINE
		var col_h := icon_h + GAP + num_px + GAP + from_h
		var y := (size.y - col_h) * 0.5
		var cx := size.x * 0.5
		if _icon != null:
			if _coin:
				UiPopups.draw_icon(self, _icon, Vector2(cx, y + icon_h * 0.5), 58.0 if _card else 76.0)
			else:
				var ts := _icon.get_size()
				var k := icon_h / maxf(1.0, ts.y)
				var sz := ts * k
				draw_texture_rect(_icon, Rect2(Vector2(cx - sz.x * 0.5, y), sz), false)
		y += icon_h + GAP
		var txt := str(count)
		UiPopups.draw_text(self, 900, num_px, txt, Vector2(cx - UiPopups.text_w(900, num_px, txt) * 0.5, y), UiShopV2.INK)
		y += num_px + GAP
		var f := from_text()
		if not f.is_empty():
			UiPopups.draw_text(self, 800, FROM_PX, f, Vector2(cx - UiPopups.text_w(800, FROM_PX, f) * 0.5, y + (from_h - FROM_PX) * 0.5), UiShopV2.INK_SUB)


## Zatamnjenje kraja trke preko staze, Pipa i leta (ispod HUD-a i ladice).
class Dim:
	extends Node2D

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, BoostStageRun.CROP), BoostStageLoot.DIM_COLOR, true)


# --- BoostStage ---


func loop_sec() -> float:
	return LOOP


func still_times() -> Array[float]:
	return STILLS.duplicate()


func vignette_time() -> float:
	return CARD_T


func vignette_offset() -> Vector2:
	return _vignette_at(CARD_PIP_DOWN)


func result() -> Dictionary:
	var run := level_run()
	if run == null:
		return {}
	var m := GameState.get_loot_multiplier_for_level(level)
	var seeds := GameState.scale_loot_seeds(run.seeds_by_type, m)
	var total := 0
	for k in seeds:
		total += int(seeds[k])
	return {
		"coins_from": run.coins, "coins": GameState.scale_loot_coins(run.coins, m),
		"seeds_from": run.seeds, "seeds": total, "mult": m,
	}


# --- BoostStageRun ---


func _script() -> Array:
	var out: Array = []
	for k in 6:
		out.append({"kind": "coin", "lane": 1, "ta": 1.3 + 0.24 * k})
	out.append({"kind": "seed", "type": "clover", "lane": 1, "ta": 2.85})
	out.append({"kind": "seed", "type": "tulip", "lane": 2, "ta": 3.4})
	for k in 4:
		out.append({"kind": "coin", "lane": 2, "ta": 3.7 + 0.24 * k})
	out.append({"kind": "seed", "type": "daisy", "lane": 1, "ta": 4.85})
	out.append({"kind": "seed", "type": "clover", "lane": 1, "ta": 5.1})
	out.append({"kind": "coin", "lane": 1, "ta": 5.35})
	out.append({"kind": "coin", "lane": 1, "ta": 5.59})
	return out


func _swipes() -> Array:
	return [[SWIPE_A, 2], [SWIPE_B, 1]]


func _run_end() -> float:
	return RUN_END


func _extra_jobs() -> Array:
	return [["dim", _job_dim, false], ["trays", _job_trays, false]]


func _season_reset() -> void:
	for tr in _trays:
		if is_instance_valid(tr):
			tr.queue_free()
	_trays.clear()
	_tray = null


func _after_level() -> void:
	var lv := clampi(level, 0, _trays.size() - 1)
	for i in _trays.size():
		if i != lv and _trays[i].visible:
			_trays[i].visible = false
	_tray = _trays[lv] if lv >= 0 and lv < _trays.size() else null


func _render_extra(at: float) -> void:
	if _dim != null:
		var a := DIM_ALPHA * _seg(at, RUN_END + DIM_FROM, RUN_END + DIM_TO)
		var on := a > 0.001
		if _dim.visible != on:
			_dim.visible = on
		if on:
			_dim.modulate.a = a
	if _tray == null:
		return
	var shown := at >= TRAY_AT - TRAY_FADE
	if _tray.visible != shown:
		_tray.visible = shown
	if not shown:
		return
	_tray.modulate.a = _seg(at, TRAY_AT - TRAY_FADE, TRAY_AT)
	# Mirna slika (Reduce motion, vinjeta): čipovi već stoje.
	var pop := not is_rm_active() and not vignette_mode
	for i in _tray.chips.size():
		var c := _tray.chips[i]
		var u := 1.0
		if pop:
			u = _seg(at, TRAY_AT + i * CHIP_STAGGER, TRAY_AT + i * CHIP_STAGGER + CHIP_IN)
		var s := lerpf(CHIP_FROM, 1.0, _back_out(u))
		if not is_equal_approx(c.scale.x, s):
			c.scale = Vector2(s, s)
		if not is_equal_approx(c.modulate.a, u):
			c.modulate.a = u


# --- priprema ---


func _job_dim() -> int:
	if _dim == null:
		_dim = Dim.new()
		_dim.name = "RunEndDim"
		_dim.z_index = Z_DIM
		_dim.visible = false
		_crop.add_child(_dim)
	return JOB_DONE


## Jedna ladica po pozivu (nivo 0 … 4), od simuliranog plijena i množitelja nivoa.
func _job_trays() -> int:
	var lv := _trays.size()
	if lv > UiCamp.UP_LEVELS or lv >= _runs.size():
		_after_level()
		return JOB_DONE
	var tr := _build_tray(_runs[lv], GameState.get_loot_multiplier_for_level(lv))
	tr.visible = false
	_crop.add_child(tr)
	_trays.append(tr)
	return JOB_MORE


func _build_tray(run: BoostStageRun.LevelRun, m: float) -> LootTray:
	var coins := GameState.scale_loot_coins(run.coins, m)
	var seeds := GameState.scale_loot_seeds(run.seeds_by_type, m)
	var rows: Array = [[_icon_coin, true, coins, run.coins]]
	var raw_total := 0
	var total := 0
	for type_id in run.seeds_by_type:
		var raw := int(run.seeds_by_type[type_id])
		var n := int(seeds.get(type_id, raw))
		rows.append([PickupArt.plant(str(type_id), 1), false, n, raw])
		raw_total += raw
		total += n
	var mult := String.num(m, 2)
	var note: Array = []
	if not vignette_mode:
		note = fmt_runs(UiBoosts.S_LOOT_LINE, [run.coins, raw_total, "×" + mult, coins, total])
	var x := CARD_TRAY_X if vignette_mode else TRAY_X
	var tr := LootTray.new()
	tr.name = "LootTray"
	tr.z_index = Z_TRAY
	tr.setup(CROP.x - 2.0 * x, vignette_mode, UiPopups.S_LOOT_BOOST % mult, rows, note)
	var y := TRAY_TOP
	if vignette_mode:
		y = (vignette_offset().y + CARD_TRAY_TOP - crop_origin().y) / crop_k()
	tr.position = Vector2(x, y)
	return tr
