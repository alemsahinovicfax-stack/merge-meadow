extends RefCounted

## Dev (redesign bench) · efekat 4: Shop › Boosters › Merge Hint — sheet s pravom mini-Arenom
## (shop-boosters/spec.md § 2 „Merge Hint — pozornica", petlja 10 s): ArenaMeadowBg (livada Arene),
## 13 sjemenki ArenaSeedChip (pravi crtež ArenaChipDraw + ArenaChipBake), MergeHintMark (prava
## oznaka), prst s talasom dodira, dva spajanja (T1+T1 → T2 s 8 iskri, T2+T2 → T3 s krugom svjetla
## i 12 iskri), T3 odleti u ugao, Pip (UiPip merge_t2 / merge_t3), Muncher (MuncherRig) hoda
## 110,5 px/s i jede druge sjemenke (0,5 s), zaledi se 1 s na T3; veo na kraju petlje, traka
## napretka, tri koraka ispod pozornice.
## Varijante: real (pravi čvorovi kao u Areni) · one_draw (sjemenke u JEDNOM _draw iz modela svaki
## frejm, ArenaChipDraw.draw_chip) · no_muncher (real bez Munchera — koliko košta rig).
## Reduce motion (real): 3 mirne slike (drži / označeno / spojeno), smjena svake 2,4 s.
## hint_open — PRVO otvaranje (keš Arene hladan, svaka varijanta u svom procesu: MM_HINT_COLD=1,
## MM_VARIANTS=<jedna>): cold_tap (na tap se gradi sve: Muncher atlas sinhrono na glavnom threadu,
## pečenje sjemenki 12 frejmova poslije otvaranja) · warm_tap (od ulaska u Shop: atlas Munchera u
## WorkerThreadPool + upload u jednom frejmu, pečenje sjemenki 12 frejmova; na tap gradnja sheeta)
## · prebuilt (isto + sheet se gradi skriven, jedan komad po frejmu; na tap samo visible = true)
## · prebuilt_drawn_split (isto, ali ispod pokrova se otkriva jedan dio sheeta po frejmu — koji dio
##   je skup pri prvom crtanju i da li se taj trošak može razdvojiti po frejmovima)
## · prebuilt_drawn_lift (krug 3: kao prebuilt_drawn_split, a poslije dijelova sheeta se ispod pokrova
##   nacrta i prvi trenutak petlje, jedan po frejmu: oznaka MergeHintMark VIDLJIVA (alfa 1 — sa
##   alfom 0 je Godot ne crta, pa je predraw kruga 2 nije zagrijao), sjemenka u ruci (_begin_drag),
##   prsten para (pulse_highlight → novi _Ring čvor), u fazi 2 prsten T3 + kristal (ArenaVacuumFly);
##   pa se sve vrati — prvo podizanje sjemenke na 1,00 s je bilo zadnji frejm od 57–73 ms)
## · prebuilt_drawn (isto + sheet se JEDNOM iscrta ispod neprozirnog pokrova pa sakrije — prvo
## crtanje: shaderi, glifovi, upload — prije tapa).
## Tap je OPEN_AT s poslije gradnje case-a; bilježi se vrijeme komada i frejmova prije / poslije.
## Faza 2 (MM_PHASE, podrazumijevano; shop-boosters.md § Pokret, zvuk i FPS — pokreti Arene):
## nema iskri (8 + 12) ni bljeska T3; T3 čip odmah ode, prsten 260 px (0,4 → 1,9, alfa 0,75 → 0,
## 0,22 s CUBIC OUT, UiArena.ring_style), kristal (ArenaVacuumFly) čeka 0,22 s pa leti 0,52 s CUBIC IN
## u (širina − 120, 90), skala → 0,45, blijedi u drugoj polovini (merge_arena_controller
## _play_t3_moment). Veo izbačen: 0,9 s prije kraja petlje usisavanje (ArenaVacuumFly, 0,38 s CUBIC IN,
## razmak 0,05 s, skala → 0,34), na početku petlje usipanje (ArenaSeedChip.play_pour_in, 0,42 s BACK,
## razmak 0,04 s), oboje iz sredine dna. Muncher na šavu blijedi 0,3 s; zalogaj koji ne bi stigao
## prije usisavanja ne počinje (m_doze). Prst ulazi 0,55 s.

const KIT := preload("res://scripts/dev/redesign_bench_kit.gd")

const STAGE := Rect2(48, 760, 984, 880)
const LOOP := 10.0
const MUNCH_SPEED := 110.5
const EAT_SEC := 0.5
const SPARKS := 12
# Faza 2: konstante Arene (merge_arena_controller.gd, arena_seed_chip.gd).
const POUR_STAGGER := 0.04
const VACUUM_LEAD := 0.9
const VACUUM_SEC := 0.38
const VACUUM_STAGGER := 0.05
const VACUUM_END_SCALE := 0.34
const T3_RING_SIZE := 260.0
const T3_RING_WIDTH := 12.0
const T3_RING_START := 0.4
const T3_RING_END := 1.9
const T3_RING_SEC := 0.22
const T3_FLY_SEC := 0.52
const T3_FLY_END_SCALE := 0.45
const OPEN_AT := 2.5
## Krug 4, MM_HINT_TAP_EXP: hold = nacrtan ispod pokrova još HOLD_S poslije pred-crtanja;
## rewarm = ponovo nacrtan ispod pokrova REWARM_S prije tapa.
const HOLD_S := 0.3
const REWARM_S := 0.3
const OPEN_WINDOW := 1.5
## Krug 4: vremenska linija frejmova poslije tapa (info: „poslije tapa …").
const TL_WINDOW := 0.5

var _host: Control
var _root: Control
var _stage: Control
var _case := ""
var _variant := ""
var _rm := false
var _size := Vector2.ZERO
var _info := ""
var _time := 0.0
var _tick: Node
var _bg: ArenaMeadowBg
var _mark: MergeHintMark
var _muncher: MuncherRig
var _pip: UiPip
var _finger: Control
var _wave: Control
var _light: Control
var _veil: ColorRect
var _bar: ColorRect
var _steps: Array[Panel] = []
var _sparks: Array[Sprite2D] = []
var _spark_t := 9.0
var _spark_n := 8
var _spark_at := Vector2.ZERO
var _canvas: Control
# Model sjemenki: {type, tier, home, center, scale, rot, alpha, visible, drag, eaten, chip}
var _seeds: Array = []
var _cycle := -1
var _events: Dictionary = {}
var _m_pos := Vector2(820, 720)
var _m_target := -1
var _m_eat := 0.0
var _m_state := ""
var _m_frozen_until := -1.0
var _rm_shot := -1
# hint_open
var _bake_host: Node
var _build_us := 0
var _step_t := 0.0
var _opened := false
var _last_us := 0
var _cold_muncher := false
var _cold_bake := false
var _pw_state := 0
var _pw_steps: Array[Callable] = []
var _pw_ms := 0.0
var _pw_piece_max := 0.0
var _pw_piece_name := ""
var _pw_upload_ms := -1.0
var _pw_done_s := -1.0
var _pre_max := 0.0
var _pre_slow := 0
var _open_ms := 0.0
var _open_frame := -1.0
var _open_max := 0.0
var _open_slow := 0
var _open_ready := ""
var _pre_by: Dictionary = {}
var _frame_label := ""
var _cover: ColorRect
var _predraw_hidden: Array[CanvasItem] = []
var _open_slow_at: Array[String] = []
var _predraw_queue: Array[CanvasItem] = []
var _predraw_orig: Dictionary = {}
var _predraw_names: Dictionary = {}
# Faza 2: čvorovi efekata (prsten T3, kristal, usisane sjemenke) — oslobode se sami ili na šavu.
var _fx_nodes: Array[Node] = []
var _m_doze := false
var _lift_step := 0
var _lift_nodes: Array[Node] = []
var _t3_count := 0
var _vac_count := 0
# Krug 4: vremenska linija poslije tapa (frejm, vrijeme skripte, GPU, događaji tog frejma).
var _ev: Array[String] = []
var _open_tl: Array[String] = []
var _tick_ms_prev := 0.0
var _st_proc := 0
var _st_pre := 0
var _st_post := 0
var _seg_prev := Vector3(-1, -1, -1)
var _vis_prev := -1
var _m_seen := false
var _f_seen := false
var _lift_left: Array[String] = ["nije provjereno"]
var _cover_free_at := -1.0
var _hold_until := -1.0
var _rewarmed := false
var _boot_line_ms := -1.0
var _prefetch_s := -1.0
## Krug 4: po trenutku pred-crtanja vrijeme samog poziva (skripta) i dijelovi njegovog frejma.
var _moment_ms: Dictionary = {}
var _moment_detail: Array[String] = []


func cases() -> Array:
	return [
		{"id": "hint_loop", "variants": ["real", "one_draw", "no_muncher"], "rm": [false], "secs": 10.0},
		{"id": "hint_loop_rm", "variants": ["real"], "rm": [true], "secs": 7.2},
		{"id": "hint_open", "variants": ["cold_tap", "warm_tap", "prebuilt", "prebuilt_drawn", "prebuilt_drawn_split", "prebuilt_drawn_lift"], "rm": [false], "secs": 4.0},
	]


func info() -> String:
	if _case != "hint_open":
		return _info
	var pw := "bez prewarma"
	if _variant != "cold_tap":
		pw = "prewarm: glavni thread %.1f ms ukupno, najveći komad %.1f ms (%s), upload atlasa Munchera %.1f ms, gotov za %.2f s" % [
			_pw_ms, _pw_piece_max, _pw_piece_name, _pw_upload_ms, _pw_done_s]
	var by: Array[String] = []
	for k in _pre_by:
		var raw: Array = _pre_by[k]
		var l: Array = raw.duplicate()
		l.sort()
		var at := raw.find(l[l.size() - 1]) + 1
		by.append("%s %.1f / %.1f (×%d%s)" % [k, l[l.size() / 2], l[l.size() - 1], l.size(),
			", max u #%d" % at if l.size() > 1 else ""])
	return "hladno na startu: Muncher atlas %s, sjemenke %s; %s; frejm prije tapa max %.1f ms (>33 ms: %d) [frejm po fazi medijan / max: %s]; tap: %.1f ms na glavnom threadu (%s), frejm tapa %.1f ms, max u %.1f s poslije %.1f ms (>33 ms: %d; > 25 ms: %s)" % [
		"da" if _cold_muncher else "ne", "da" if _cold_bake else "ne", pw, _pre_max, _pre_slow, "; ".join(by),
		_open_ms, _open_ready, _open_frame, OPEN_WINDOW, _open_max, _open_slow,
		", ".join(_open_slow_at) if not _open_slow_at.is_empty() else "nema"] + (
		"; prekidači: %s" % ", ".join(_switches()) if not _switches().is_empty() else "") + (
		"; debela linija pri startu: frejm %.1f ms" % _boot_line_ms if _boot_line_ms >= 0.0 else "") + (
		"; trenuci (frejm ms (poziv; proces / crtanje + swap)): %s" % " | ".join(_moment_detail) if not _moment_detail.is_empty() else "") + (
		"; T3 cvijeće unaprijed (prefetch_rosters) gotovo za %.2f s" % _prefetch_s if _prefetch_s >= 0.0 else "") + (
		"; vraćanje poslije pred-crtanja: %s" % ("čisto" if _lift_left.is_empty() else ", ".join(_lift_left))
		if _variant == "prebuilt_drawn_lift" else "") + (
		"; poslije tapa (≤ %.1f s; početak frejma s, trajanje ms (skripta bencha; proces / crtanje + swap / ostalo; GPU) [događaji]): %s" % [
			TL_WINDOW, " | ".join(_open_tl)] if not _open_tl.is_empty() else "")


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func prepare(size: Vector2) -> void:
	_size = size
	if OS.get_environment("MM_HINT_LINE_BOOT") == "1":
		# Krug 4 (pravilo 17): prva debela linija u procesu se plati ovdje, kao ispod splash ekrana igre.
		var pd := _ProbeDraw.new()
		pd.kind = _ProbeDraw.LINE
		pd.position = Vector2(10, 10)
		pd.size = Vector2(240, 120)
		_tree().root.add_child(pd)
		var tl := Time.get_ticks_usec()
		if DisplayServer.get_name() == "headless":
			await _tree().process_frame   # headless provjera ne crta: frame_post_draw ne dolazi
		else:
			await RenderingServer.frame_post_draw
		_boot_line_ms = (Time.get_ticks_usec() - tl) / 1000.0
		await _tree().process_frame
		pd.queue_free()
	if OS.get_environment("MM_HINT_PREFETCH") == "1":
		# Kao `MetaHubController._finish_boot`: T3 cvijeće svih sezona u pozadini, frejm poslije starta.
		var tp := Time.get_ticks_usec()
		FlowerAssets.prefetch_rosters()
		var pg := 0
		while BackgroundLoad.in_progress() > 0 and pg < 600:
			await _tree().process_frame
			pg += 1
		_prefetch_s = (Time.get_ticks_usec() - tp) / 1000000.0
	var guard := 0
	if OS.get_environment("MM_HINT_COLD") == "1":
		# Kao u hubu prije Arene: Pip classic je već tu (Home), Muncher atlas i sjemenke nisu.
		while not UiPip.atlas_ready("classic") and guard < 900:
			UiPip.request_atlas("classic")
			await _tree().process_frame
			guard += 1
		return
	while (not UiPip.atlas_ready("classic") or not MuncherRig.atlas_ready()) and guard < 900:
		UiPip.request_atlas("classic")
		MuncherRig.request_atlas()
		await _tree().process_frame
		guard += 1
	# Osnove sjemenki se peku kao u Areni (12 varijanti, jedna po frejmu).
	var tmp := Node.new()
	_tree().root.add_child(tmp)
	ArenaChipBake.ensure(tmp)
	guard = 0
	while not ArenaChipBake.is_ready() and guard < 300:
		await _tree().process_frame
		guard += 1
	tmp.queue_free()


func build(case_id: String, variant: String, rm: bool, host: Control, size: Vector2) -> void:
	_case = case_id
	_variant = variant
	_rm = rm
	_host = host
	_size = size
	_time = 0.0
	_cycle = -1
	_events = {}
	_seeds.clear()
	_sparks.clear()
	_steps.clear()
	_spark_t = 9.0
	_m_pos = Vector2(820, 720)
	_m_target = -1
	_m_eat = 0.0
	_m_state = ""
	_m_frozen_until = -1.0
	_rm_shot = -1
	_muncher = null
	_canvas = null
	_light = null
	_veil = null
	_fx_nodes.clear()
	_m_doze = false
	_t3_count = 0
	_vac_count = 0
	_lift_step = 0
	_lift_nodes.clear()
	var t0 := Time.get_ticks_usec()
	_root = Control.new()
	_root.name = "HintBench"
	_root.size = size
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_root)
	if case_id == "hint_open":
		_begin_open_case()
	else:
		for st in _sheet_steps():
			st.call()
	_tick = _Ticker.new()
	_tick.owner_ref = self
	_root.add_child(_tick)
	_info = "13 sjemenki (%s), Muncher %s, %s, gradnja %.1f ms" % [
		"ArenaSeedChip" if variant != "one_draw" else "jedan _draw", "da" if _muncher != null else "ne",
		"faza 2: prsten T3 + let kristala, usipanje / usisavanje" if KIT.p2() else "faza 1: iskre, bljesak, veo",
		(Time.get_ticks_usec() - t0) / 1000.0]


## Sheet u komadima (isti redoslijed kao ranije u build): prebuilt ih gradi po jedan u frejmu.
func _sheet_steps() -> Array[Callable]:
	var steps: Array[Callable] = [_build_sheet, _build_stage_bg, _build_seeds, _build_fx]
	if _variant != "no_muncher":
		steps.append(_build_muncher)
	steps.append(_build_pip)
	steps.append(_build_overlay)
	return steps


func _build_stage_bg() -> void:
	_stage = Control.new()
	_stage.name = "ArenaStage"
	_stage.position = STAGE.position
	_stage.size = STAGE.size
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	_bg = ArenaMeadowBg.new()
	_bg.size = STAGE.size
	_stage.add_child(_bg)
	_bg.set_season("country_bloom")


func _build_fx() -> void:
	_mark = MergeHintMark.new()
	_stage.add_child(_mark)
	if KIT.p2():
		return
	_light = _Light.new()
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.visible = false
	_stage.add_child(_light)
	var spark_tex := ImageTexture.create_from_image(KIT.sparkle_image(36))
	for i in SPARKS:
		var s := Sprite2D.new()
		s.texture = spark_tex
		s.visible = false
		_stage.add_child(s)
		_sparks.append(s)


func _build_muncher() -> void:
	_muncher = MuncherRig.new()
	_muncher.position = _m_pos
	_muncher.scale = Vector2.ONE * 0.9
	_stage.add_child(_muncher)
	_muncher.play("m_hunt_front")


func _build_pip() -> void:
	_pip = UiPip.new()
	_pip.view = "front"
	_pip.skin = "classic"
	_pip.follow_equipped = false
	_pip.box_px = 220.0
	_pip.position = Vector2(110, STAGE.size.y - 40)
	_stage.add_child(_pip)
	_pip.set_loop("idle")


func _build_overlay() -> void:
	_wave = _Wave.new()
	_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave.visible = false
	_stage.add_child(_wave)
	_finger = _Finger.new()
	_finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finger.size = Vector2(90, 90)
	_finger.position = Vector2(STAGE.size.x + 100, STAGE.size.y + 100)
	_stage.add_child(_finger)
	if not KIT.p2():
		_veil = ColorRect.new()
		_veil.color = Color(0.165, 0.133, 0.2, 0.48)
		_veil.size = STAGE.size
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(_veil)
	_bar = ColorRect.new()
	_bar.color = Color("ffb88c")
	_bar.position = Vector2(0, STAGE.size.y - 10)
	_bar.size = Vector2(0, 10)
	_stage.add_child(_bar)
	var frame := KIT.box(Color(0, 0, 0, 0), 32, 6)
	frame.draw_center = false
	_root.add_child(KIT.panel(frame, STAGE))


# ── hint_open: prvo otvaranje ────────────────────────────────────────────────

func _begin_open_case() -> void:
	_build_us = Time.get_ticks_usec()
	_step_t = 0.0
	_opened = false
	_last_us = 0
	_cold_muncher = MuncherRig._atlas.is_empty() and MuncherRig._job.is_empty()
	_cold_bake = not ArenaChipBake.is_ready()
	_pw_state = 0
	_pw_steps.clear()
	if _variant.begins_with("prebuilt"):
		_pw_steps = _sheet_steps()
	_pw_ms = 0.0
	_pw_piece_max = 0.0
	_pw_piece_name = ""
	_pw_upload_ms = -1.0
	_pw_done_s = -1.0
	_pre_max = 0.0
	_pre_slow = 0
	_open_ms = 0.0
	_open_frame = -1.0
	_open_max = 0.0
	_open_slow = 0
	_open_ready = ""
	_open_slow_at.clear()
	_ev.clear()
	_open_tl.clear()
	_tick_ms_prev = 0.0
	_st_proc = 0
	_st_pre = 0
	_st_post = 0
	_seg_prev = Vector3(-1, -1, -1)
	_seg_connect(true)
	_vis_prev = -1
	_m_seen = false
	_f_seen = false
	_lift_left = ["nije provjereno"]
	_cover_free_at = -1.0
	_hold_until = -1.0
	_rewarmed = false
	_moment_ms = {}
	_moment_detail = []
	_pre_by = {}
	_frame_label = "prazno"
	_cover = null
	# Pečenje ide pod vidljivi čvor domaćina (kao Arena), ne pod skriveni sheet.
	_bake_host = Node.new()
	_bake_host.name = "HintBakeHost"
	_host.add_child(_bake_host)
	if _variant.begins_with("prebuilt"):
		_root.visible = false


## Pravo vrijeme od gradnje; headless provjera skače step(t) po 0,25 s pa ide ispred njega.
func _since_build() -> float:
	return maxf((Time.get_ticks_usec() - _build_us) / 1000000.0, _step_t)


func _pw_piece(name: String, fn: Callable) -> void:
	var tb := Time.get_ticks_usec()
	fn.call()
	var ms := (Time.get_ticks_usec() - tb) / 1000.0
	_pw_ms += ms
	if name.begins_with("trenutak: "):
		_moment_ms[name] = ms
	if ms > _pw_piece_max:
		_pw_piece_max = ms
		_pw_piece_name = name


## Jedan korak prewarma u frejmu: atlas Munchera (worker) → upload → pečenje sjemenki (12 frejmova,
## ArenaChipBake) → [prebuilt] komadi sheeta.
func _prewarm_step() -> void:
	match _pw_state:
		0:
			_pw_piece("request atlasa", func() -> void: MuncherRig.request_atlas())
			_pw_state = 1
		1:
			var tb := Time.get_ticks_usec()
			var ready := MuncherRig.atlas_ready()
			var ms := (Time.get_ticks_usec() - tb) / 1000.0
			_pw_ms += ms
			if ready:
				_pw_upload_ms = ms
				if ms > _pw_piece_max:
					_pw_piece_max = ms
					_pw_piece_name = "upload atlasa"
				_pw_state = 2
		2:
			_pw_piece("start pečenja", func() -> void: ArenaChipBake.ensure(_bake_host))
			_pw_state = 3
		3:
			if ArenaChipBake.is_ready():
				_pw_state = 4
		4:
			if _pw_steps.is_empty():
				if _variant == "prebuilt_drawn_split" or _variant == "prebuilt_drawn_lift":
					_pw_piece("pokrov", _predraw_split_begin)
					_frame_label = "crtanje: osnova sheeta"
					_pw_state = 7
					return
				if _variant == "prebuilt_drawn":
					_pw_piece("crtanje ispod pokrova", func() -> void:
						_cover = ColorRect.new()
						_cover.color = Color("fff8f0")
						_cover.size = _size
						_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
						_root.add_child(_cover)
						# I skriveni elementi petlje (iskre, svjetlo, talas) jednom u istom frejmu.
						_predraw_hidden.clear()
						for n in _stage.find_children("*", "CanvasItem", true, false):
							var ci := n as CanvasItem
							if not ci.visible:
								ci.visible = true
								_predraw_hidden.append(ci)
						_root.visible = true)
					_frame_label = "crtanje ispod pokrova"
					_pw_state = 6
					return
				_pw_state = 5
				_pw_done_s = _since_build()
				return
			var st: Callable = _pw_steps.pop_front()
			_pw_piece("komad sheeta %s" % st.get_method(), st)
		7:
			if _predraw_queue.is_empty():
				if _variant == "prebuilt_drawn_lift":
					_pw_state = 8
					_lift_step = 0
					_prewarm_step()
					return
				_frame_label = "sakrij poslije crtanja"
				_pw_state = 6
				_prewarm_step()
				return
			var ci: CanvasItem = _predraw_queue.pop_front()
			_frame_label = "crtanje: %s" % _predraw_name(ci)
			_pw_piece(_frame_label, func() -> void: ci.visible = true)
		8:
			var moments := _lift_moments()
			if _lift_step >= moments.size():
				_pw_piece("vrati trenutke", _lift_restore)
				_frame_label = "sakrij poslije crtanja"
				_pw_state = 6
				_prewarm_step()
				return
			var mo: Array = moments[_lift_step]
			_lift_step += 1
			_frame_label = "trenutak: %s" % mo[0]
			_pw_piece(_frame_label, mo[1])
		6:
			var keep := _tap_exp() == "keepdrawn" or _tap_exp() == "hold"
			if _tap_exp() == "hold":
				_hold_until = _since_build() + HOLD_S
			if not keep:
				_root.visible = false
			_predraw_restore()
			for ci in _predraw_hidden:
				if is_instance_valid(ci):
					ci.visible = false
			_predraw_hidden.clear()
			if _cover != null and not keep:
				_cover.queue_free()
				_cover = null
			if keep and _cover != null:
				_root.move_child(_cover, -1)
			_pw_state = 5
			_pw_done_s = _since_build()


## Pokrov + svi dijelovi sheeta skriveni; state 7 ih otkriva jedan po frejmu (i one koje petlja
## inače skriva: iskre, svjetlo, talas), pa state 6 vraća prvobitnu vidljivost.
func _predraw_split_begin() -> void:
	_cover = ColorRect.new()
	_cover.color = Color("fff8f0")
	_cover.size = _size
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_predraw_orig.clear()
	_predraw_queue.clear()
	_predraw_names.clear()
	for pair in [[_bg, "ArenaMeadowBg"], [_mark, "MergeHintMark"], [_light, "svjetlo T3"], [_wave, "talas"],
			[_finger, "prst"], [_veil, "veo"], [_bar, "traka"], [_muncher, "MuncherRig"], [_pip, "UiPip"]]:
		if pair[0] != null:
			_predraw_names[pair[0]] = pair[1]
	for sp in _sparks:
		_predraw_names[sp] = "iskra"
	for parent in [_root, _stage]:
		for c in (parent as Node).get_children():
			var ci := c as CanvasItem
			if ci == null or ci == _stage:
				continue
			_predraw_orig[ci] = ci.visible
			ci.visible = false
			_predraw_queue.append(ci)
	_stage.visible = true
	_root.add_child(_cover)
	_root.visible = true


## prebuilt_drawn_lift: prvi trenuci petlje ispod pokrova (svaki svoj frejm), pa _lift_restore.
func _lift_moments() -> Array:
	var a: Dictionary = _seeds[0]
	var b: Dictionary = _seeds[1]
	var d: Dictionary = _seeds[2]
	var out: Array = []
	var probe := OS.get_environment("MM_HINT_PROBE")
	if probe == "1" or probe == "2":
		# Proba (krug 3): šta u prvom crtanju oznake košta. 1 = AA linija, linija bez AA, krug;
		# 2 = obrnuto (krug prvi), da se vidi je li trošak u AA liniji ili u prvom poligonu uopšte.
		var probes: Array = [["proba: AA linija 18 px", _ProbeDraw.LINE_AA], ["proba: linija bez AA", _ProbeDraw.LINE],
				["proba: krug", _ProbeDraw.CIRCLE]]
		if probe == "2":
			probes.reverse()
		for pr in probes:
			var kind: int = pr[1]
			out.append([pr[0], func() -> void:
				var pd := _ProbeDraw.new()
				pd.kind = kind
				pd.mouse_filter = Control.MOUSE_FILTER_IGNORE
				pd.position = Vector2(300, 300)
				pd.size = Vector2(240, 120)
				_stage.add_child(pd)
				_lift_nodes.append(pd)])
	out.append_array([
		["oznaka MergeHintMark", func() -> void:
			_mark.position = (b["center"] as Vector2) - _mark.size * 0.5
			_mark.scale = Vector2.ONE
			_mark.modulate.a = 1.0
			_mark.visible = true
			_mark.queue_redraw()],
		["sjemenka u ruci", func() -> void:
			var ca: ArenaSeedChip = a["chip"]
			if ca != null:
				ca._begin_drag(ca.size * 0.5)],
		["prsten para", func() -> void:
			var cb: ArenaSeedChip = b["chip"]
			if cb != null:
				cb.pulse_highlight = true],
	])
	if KIT.p2():
		var ring_fn := func() -> void:
			var ring := Panel.new()
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ring.z_index = 70
			ring.add_theme_stylebox_override("panel", UiArena.ring_style(999.0, T3_RING_WIDTH, UiArena.FLASH))
			ring.size = Vector2(T3_RING_SIZE, T3_RING_SIZE)
			ring.position = (d["center"] as Vector2) - ring.size * 0.5
			ring.modulate.a = 0.75
			_stage.add_child(ring)
			_lift_nodes.append(ring)
		var crystal_fn := func() -> void:
			var ghost := ArenaVacuumFly.new()
			_stage.add_child(ghost)
			ghost.setup(str(d["type"]), 3, d["center"])
			_lift_nodes.append(ghost)
			var ghost2 := ArenaVacuumFly.new()
			_stage.add_child(ghost2)
			ghost2.setup(str(a["type"]), 1, a["center"])
			_lift_nodes.append(ghost2)
		if _t3_split():
			# Krug 4: prsten i kristal (+ usisana sjemenka) svaki u svom frejmu — zajedno su 10–13 ms.
			out.append(["prsten T3", ring_fn])
			if OS.get_environment("MM_HINT_T3_SPLIT") == "2":
				# Učitavanje teksture cvijeta T3 (prvi put) odvojeno od crteža kristala.
				out.append(["tekstura cvijeta T3", func() -> void:
					FlowerAssets.get_texture(str(d["type"]), 3)])
			out.append(["kristal T3 + usisana sjemenka", crystal_fn])
		else:
			out.append(["prsten T3 + kristal", func() -> void:
				ring_fn.call()
				crystal_fn.call()])
	return out


static func _switches() -> Array[String]:
	var out: Array[String] = []
	for k in ["MM_HINT_T3_SPLIT", "MM_HINT_PROBE", "MM_HINT_TAP_EXP", "MM_HINT_LINE_BOOT", "MM_HINT_PREFETCH"]:
		var v := OS.get_environment(k)
		if not v.is_empty() and v != "0":
			out.append("%s=%s" % [k, v])
	return out


static func _tap_exp() -> String:
	return OS.get_environment("MM_HINT_TAP_EXP")


static func _t3_split() -> bool:
	return OS.get_environment("MM_HINT_T3_SPLIT") in ["1", "2"]


## Krug 4: poslije vraćanja trenutaka ništa od pred-crtanja ne smije ostati vidljivo.
func _lift_leftovers() -> Array[String]:
	var out: Array[String] = []
	var ca: ArenaSeedChip = (_seeds[0] as Dictionary)["chip"]
	if ca != null and ca.is_dragging():
		out.append("sjemenka A i dalje u ruci")
	var cb: ArenaSeedChip = (_seeds[1] as Dictionary)["chip"]
	if cb != null and cb.pulse_highlight:
		out.append("prsten para B i dalje upaljen")
	if _mark != null and _mark.visible and _mark.modulate.a > 0.01:
		out.append("oznaka i dalje vidljiva")
	for n in _stage.get_children():
		if n.is_queued_for_deletion() or _fx_nodes.has(n):
			continue
		if n is ArenaVacuumFly or (n is Panel and (n as Panel).z_index == 70) or n is _ProbeDraw:
			out.append("čvor %s ostao na pozornici" % n.get_class())
	return out


func _lift_restore() -> void:
	var ca: ArenaSeedChip = (_seeds[0] as Dictionary)["chip"]
	if ca != null and ca.is_dragging():
		ca._end_drag()
	var cb: ArenaSeedChip = (_seeds[1] as Dictionary)["chip"]
	if cb != null:
		cb.pulse_highlight = false
	_mark.clear_now()
	for n in _lift_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_lift_nodes.clear()


func _predraw_name(ci: CanvasItem) -> String:
	if _predraw_names.has(ci):
		return str(_predraw_names[ci])
	if ci is Label:
		return "tekst %d px" % (ci as Label).get_theme_font_size("font_size")
	if ci is ArenaSeedChip:
		return "ArenaSeedChip"
	if ci.get_child_count() > 0 and ci.get_child(0) is Label:
		return "panel + tekst"
	return ci.get_class()


func _predraw_restore() -> void:
	for ci in _predraw_orig:
		if is_instance_valid(ci):
			(ci as CanvasItem).visible = bool(_predraw_orig[ci])
	_predraw_orig.clear()
	_predraw_queue.clear()


func _open() -> void:
	_opened = true
	_ev.append("tap")
	_open_ready = "atlas %s, sjemenke %s" % [
		"gotov" if not MuncherRig._atlas.is_empty() else "NIJE", "pečene" if ArenaChipBake.is_ready() else "NISU"]
	var tb := Time.get_ticks_usec()
	if _variant.begins_with("prebuilt"):
		while not _pw_steps.is_empty():
			(_pw_steps.pop_front() as Callable).call()
		if _pw_state == 8:
			_lift_restore()
		if _variant == "prebuilt_drawn_lift":
			_lift_left = _lift_leftovers()
		_predraw_restore()
		if _tap_exp() == "keepcover":
			# Kontrola: pokrov preko sheeta još 0,15 s poslije tapa (sheet se crta ispod), pa se skine.
			if _cover == null:
				_cover = ColorRect.new()
				_cover.color = Color("fff8f0")
				_cover.size = _size
				_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_root.add_child(_cover)
			_root.move_child(_cover, -1)
			_cover_free_at = 0.15
		elif _cover != null:
			_cover.queue_free()
			_cover = null
		_root.visible = true
		if _tap_exp() == "noreset":
			_cycle = 0
	else:
		for st in _sheet_steps():
			st.call()
		if not ArenaChipBake.is_ready():
			ArenaChipBake.ensure(_bake_host)
	_open_ms = (Time.get_ticks_usec() - tb) / 1000.0


## Svaki frejm prije `tick` petlje: vrijeme frejma, prewarm, tap u OPEN_AT.
func _tick_open() -> void:
	var now := Time.get_ticks_usec()
	var t := _since_build()
	if _last_us > 0:
		var ft := (now - _last_us) / 1000.0
		if not _opened:
			_pre_max = maxf(_pre_max, ft)
			if ft > 33.4:
				_pre_slow += 1
			if not _pre_by.has(_frame_label):
				_pre_by[_frame_label] = []
			(_pre_by[_frame_label] as Array).append(ft)
			if _frame_label.begins_with("trenutak: ") and _moment_ms.has(_frame_label):
				_moment_detail.append("%s %.1f (%.1f; %.1f / %.1f)" % [_frame_label.substr(10), ft,
					float(_moment_ms[_frame_label]), _seg_prev.x, _seg_prev.y])
		elif t - OPEN_AT <= OPEN_WINDOW:
			if _open_frame < 0.0:
				_open_frame = ft
			_open_max = maxf(_open_max, ft)
			if ft > 33.4:
				_open_slow += 1
			if ft > 25.0:
				# Frejm je završio sada; njegov korak petlje je bio ~ft ranije.
				_open_slow_at.append("%.0f ms u %.2f s" % [ft, t - OPEN_AT - ft / 1000.0])
			var start := t - OPEN_AT - ft / 1000.0
			if start <= TL_WINDOW and (ft > 12.0 or not _ev.is_empty()):
				var vp := _host.get_viewport().get_viewport_rid()
				_open_tl.append("%.3f %.1f (%.1f; %.1f / %.1f / %.1f; %.1f)%s" % [start, ft, _tick_ms_prev,
					_seg_prev.x, _seg_prev.y, _seg_prev.z,
					RenderingServer.viewport_get_measured_render_time_gpu(vp),
					" [" + ", ".join(_ev) + "]" if not _ev.is_empty() else ""])
	_ev.clear()
	_last_us = now
	if _opened:
		_time = t - OPEN_AT
		return
	_frame_label = "prazno"
	if _variant != "cold_tap" and _pw_state != 5:
		_frame_label = ["atlas", "atlas", "pečenje", "pečenje", "komad sheeta", "", "sakrij poslije crtanja", "crtanje dijela", "trenutak petlje"][_pw_state]
		_prewarm_step()
	if _pw_state == 5 and _hold_until >= 0.0 and t >= _hold_until:
		_hold_until = -1.0
		_frame_label = "sakrij poslije zadrške"
		_root.visible = false
		if _cover != null:
			_cover.queue_free()
			_cover = null
	if _pw_state == 5 and _tap_exp() == "rewarm" and not _rewarmed and t >= OPEN_AT - REWARM_S:
		_rewarmed = true
		_frame_label = "ponovo ispod pokrova"
		_cover = ColorRect.new()
		_cover.color = Color("fff8f0")
		_cover.size = _size
		_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_cover)
		_root.visible = true
	if _frame_label == "prazno":
		if _rewarmed:
			_frame_label = "ispod pokrova prije tapa"
		elif _hold_until >= 0.0 or (_pw_state == 5 and _cover != null and _root.visible):
			_frame_label = "nacrtan ispod pokrova"
	if t >= OPEN_AT:
		_open()
		_time = 0.0


## Headless provjera (redesign_bench_check.gd): šta faza 2 ne smije imati. Prazno = u redu.
## Petlja prođe T3 (4,15 s) i usisavanje (9,1 s) tek kad check vrti ≥ 40 frejmova po 0,25 s.
func phase_check() -> Array[String]:
	var out: Array[String] = []
	if not KIT.p2():
		return out
	if not _sparks.is_empty() or _light != null or _veil != null:
		out.append("faza 2: iskre %d, bljesak %s, veo %s" % [_sparks.size(), _light != null, _veil != null])
	var t_end := _time
	if not _rm and t_end >= 4.5 and _t3_count == 0:
		out.append("faza 2: T3 prsten + kristal nisu pokrenuti (t %.1f s)" % t_end)
	if not _rm and t_end >= 9.5 and _vac_count == 0:
		out.append("faza 2: usisavanje nije pokrenuto (t %.1f s)" % t_end)
	return out


func teardown() -> void:
	_seg_connect(false)
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	if _bake_host != null and is_instance_valid(_bake_host):
		_bake_host.queue_free()
	_bake_host = null
	_seeds.clear()
	_fx_nodes.clear()


func _build_sheet() -> void:
	var scrim := ColorRect.new()
	scrim.color = Color(0.165, 0.133, 0.2, 0.48)
	scrim.size = _size
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(scrim)
	var sb := KIT.box(Color("fff8f0"), 64, 6)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	_root.add_child(KIT.panel(sb, Rect2(0, 420, _size.x, _size.y - 420)))
	_root.add_child(KIT.panel(KIT.box(Color("2d3436"), 7), Rect2(_size.x * 0.5 - 70, 440, 140, 14)))
	_root.add_child(KIT.panel(KIT.box(Color("fff8f0"), 44, 5), Rect2(_size.x - 140, 450, 88, 88)))
	_root.add_child(KIT.panel(KIT.box(Color("ffe9a8"), 30, 5), Rect2(48, 480, 124, 124)))
	var t := KIT.label("Merge Hint", 64, 900)
	t.position = Vector2(200, 480)
	_root.add_child(t)
	var d := KIT.label("Marks the closest match while you hold a seed", 38, 650)
	d.position = Vector2(200, 570)
	_root.add_child(d)
	var y := STAGE.end.y + 30.0
	var names := ["Hold a seed", "Closest match is marked", "Drop to merge"]
	for i in 3:
		var p := KIT.panel(KIT.box(Color("fff8f0"), 30, 4), Rect2(48 + i * 332, y, 316, 110))
		p.add_child(KIT.label(names[i], 30, 800))
		_root.add_child(p)
		_steps.append(p)
	var btn := KIT.panel(KIT.box(Color("e8c44a"), 44, 7, Color("2d3436"), 11), Rect2(48, _size.y - 220, _size.x - 96, 140))
	btn.add_child(KIT.label("  1,500", 50, 900))
	_root.add_child(btn)


## 13 sjemenki: A, B (tratinčice T1), D (tratinčica T2) + 10 drugih (Muncher ih jede).
func _build_seeds() -> void:
	var roster := KIT.roster("country_bloom")
	var main_type: String = "daisy" if roster.has("daisy") else (roster[1] if roster.size() > 1 else "clover")
	var others: Array[String] = []
	for r in roster:
		if r != main_type:
			others.append(r)
	if others.is_empty():
		others.append("clover")
	var spots := [
		[main_type, 1, Vector2(230, 560)], [main_type, 1, Vector2(430, 470)], [main_type, 2, Vector2(700, 560)],
	]
	var free := [
		Vector2(140, 200), Vector2(330, 160), Vector2(540, 220), Vector2(760, 170), Vector2(880, 330),
		Vector2(150, 380), Vector2(610, 360), Vector2(850, 540), Vector2(480, 700), Vector2(300, 730),
	]
	for i in free.size():
		spots.append([others[i % others.size()], 1 + int(i % 4 == 3), free[i]])
	if _variant == "one_draw":
		_canvas = _SeedCanvas.new()
		_canvas.owner_ref = self
		_canvas.size = STAGE.size
		_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(_canvas)
	for i in spots.size():
		var sp: Array = spots[i]
		var m := {
			"type": str(sp[0]), "tier": int(sp[1]), "tier0": int(sp[1]), "home": sp[2], "center": sp[2],
			"scale": 1.0, "rot": 0.0, "alpha": 1.0, "visible": true, "drag": false, "eaten": false,
			"rarity": GameState.get_seed_rarity(str(sp[0])), "chip": null, "gone_t": -1.0,
		}
		if _variant != "one_draw":
			var chip := ArenaSeedChip.new()
			chip.setup(i, m["type"], m["home"], m["tier"])
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_stage.add_child(chip)
			m["chip"] = chip
		_seeds.append(m)


# ── Petlja ───────────────────────────────────────────────────────────────────

func step(t: float) -> void:
	# hint_open broji svoje vrijeme od gradnje (runner kreće t ispočetka poslije zagrijavanja).
	if _case != "hint_open":
		_time = t
	else:
		_step_t = t


func _once(key: String) -> bool:
	if _events.has(key):
		return false
	_events[key] = true
	return true


func tick(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_tick_body(delta)
	_tick_ms_prev = (Time.get_ticks_usec() - t0) / 1000.0


## Krug 4: dijelovi frejma (samo hint_open). Proces = process_frame → frame_pre_draw (svi `_process`,
## tweenovi, AnimationPlayer), crtanje = frame_pre_draw → frame_post_draw, ostalo = do sljedećeg frejma.
func _seg_connect(on: bool) -> void:
	var tree := _tree()
	if tree == null:
		return
	var pairs := [[tree.process_frame, _seg_proc], [RenderingServer.frame_pre_draw, _seg_pre],
		[RenderingServer.frame_post_draw, _seg_post]]
	for pr in pairs:
		var sig: Signal = pr[0]
		var cb: Callable = pr[1]
		if on and _case == "hint_open" and not sig.is_connected(cb):
			sig.connect(cb)
		elif not on and sig.is_connected(cb):
			sig.disconnect(cb)


func _seg_proc() -> void:
	var now := Time.get_ticks_usec()
	if _st_proc > 0 and _st_pre > _st_proc and _st_post > _st_pre:
		_seg_prev = Vector3((_st_pre - _st_proc) / 1000.0, (_st_post - _st_pre) / 1000.0, (now - _st_post) / 1000.0)
	else:
		_seg_prev = Vector3(-1, -1, -1)
	_st_proc = now


func _seg_pre() -> void:
	_st_pre = Time.get_ticks_usec()


func _seg_post() -> void:
	_st_post = Time.get_ticks_usec()


## Krug 4: šta se u ovom frejmu promijenilo na pozornici (vremenska linija poslije tapa).
func _note_open_frame(fp: Vector2) -> void:
	var vis := 0
	for m in _seeds:
		var c: ArenaSeedChip = m["chip"]
		if c != null and c.visible and c._art != null and c._art.visible:
			vis += 1
	if vis != _vis_prev:
		_ev.append("sjemenki vidljivo %d" % vis)
		_vis_prev = vis
	if _muncher != null and not _m_seen and _muncher.modulate.a > 0.0:
		_m_seen = true
		_ev.append("Muncher alfa %.2f" % _muncher.modulate.a)
	if not _f_seen and fp.x < STAGE.size.x:
		_f_seen = true
		_ev.append("prst")


func _tick_body(delta: float) -> void:
	if _case == "hint_open" and _root != null:
		_tick_open()
		if not _opened:
			return
		if _cover_free_at >= 0.0 and _time >= _cover_free_at and _cover != null:
			_cover.queue_free()
			_cover = null
			_cover_free_at = -1.0
			_ev.append("pokrov skinut")
	# Teardown je već počistio model (Ticker živi još do kraja frejma — queue_free).
	if _seeds.size() < 3 or _root == null:
		return
	if _rm:
		_tick_rm()
		return
	var p2 := KIT.p2()
	var t := fposmod(_time, LOOP)
	var n := int(_time / LOOP)
	if n != _cycle:
		_cycle = n
		_events = {}
		var tr := Time.get_ticks_usec()
		_reset_seeds(p2)
		if _case == "hint_open" and _time < TL_WINDOW:
			_ev.append("reset%s %.1f ms" % [" + usipanje" if p2 else "", (Time.get_ticks_usec() - tr) / 1000.0])
	var a: Dictionary = _seeds[0]
	var b: Dictionary = _seeds[1]
	var d: Dictionary = _seeds[2]
	# Veo (faza 1) ili usipanje / usisavanje (faza 2) i traka.
	if _veil != null:
		_veil.visible = t < 0.35 or t > 9.65
		_veil.modulate.a = (1.0 - t / 0.35) if t < 0.35 else ((t - 9.65) / 0.35 if t > 9.65 else 0.0)
	if p2:
		_tick_seam(t)
	_bar.size.x = STAGE.size.x * t / LOOP
	_set_step(0 if t < 1.0 else (1 if t < 2.2 else 2) if t < 5.0 else -1)
	# Prst.
	var fp := Vector2(STAGE.size.x + 100, STAGE.size.y + 100)
	var f_in := 0.35 if p2 else 0.5
	if t >= f_in and t < 0.9:
		fp = (Vector2(STAGE.size.x, STAGE.size.y) * 0.9).lerp(a["home"], KIT.ease_out((t - f_in) / (0.9 - f_in)))
	elif t >= 0.9 and t < 2.3:
		fp = a["center"]
	elif t >= 2.3 and t < 2.55:
		fp = (b["center"] as Vector2) + Vector2(60, 40)
	elif t >= 2.55 and t < 2.95:
		fp = ((b["center"] as Vector2) + Vector2(60, 40)).lerp(b["center"], KIT.ease_out((t - 2.55) / 0.4))
	elif t >= 2.95 and t < 4.25:
		fp = b["center"]
	_finger.position = fp + Vector2(4, 10)
	if _case == "hint_open" and _time < TL_WINDOW:
		_note_open_frame(fp)
	if t >= 0.9 and _once("press"):
		_wave.position = a["center"]
		_wave.visible = true
		_wave.set_meta("t0", _time)
	if _wave.visible:
		var wt := _time - float(_wave.get_meta("t0", _time))
		_wave.scale = Vector2.ONE * (0.4 + wt * 2.0)
		_wave.modulate.a = clampf(1.0 - wt / 0.45, 0.0, 1.0)
		_wave.visible = wt < 0.45
	# Spajanje 1: A → B (T2).
	if t >= 1.0 and _once("lift_a"):
		_lift(a, true)
		_pulse(b, true)
		_mark.set_target(b["chip"] if b["chip"] != null else null)
		if b["chip"] == null:
			_mark_at(b)
	if t >= 1.4 and t < 2.2:
		var u := KIT.ease_out((t - 1.4) / 0.8)
		_move(a, (a["home"] as Vector2).lerp(b["center"], u) + Vector2(0, -60.0 * sin(PI * u)))
	if t >= 2.2 and _once("merge_1"):
		_merge(a, b, 2)
		if not p2:
			_burst(b["center"], 8)
		_pip.play("merge_t2")
	# Spajanje 2: B (T2) → D (T2) → T3.
	if t >= 3.05 and _once("lift_b"):
		_lift(b, true)
		_pulse(d, true)
		_mark.set_target(d["chip"] if d["chip"] != null else null)
		if d["chip"] == null:
			_mark_at(d)
	if t >= 3.4 and t < 4.15:
		var u2 := KIT.ease_out((t - 3.4) / 0.75)
		_move(b, (b["home"] as Vector2).lerp(d["center"], u2) + Vector2(0, -50.0 * sin(PI * u2)))
	if t >= 4.15 and _once("merge_2"):
		if p2:
			# Arena: T3 čip odmah ode (bez popa i set_tier), prsten + kristal.
			_lift(b, false)
			_hide(b)
			_pulse(d, false)
			_mark.set_target(null)
			_mark.clear_now()
			_hide(d)
			_t3_moment(d)
		else:
			_merge(b, d, 3)
			_burst(d["center"], 12)
			_light.position = d["center"]
			_light.visible = true
			_light.set_meta("t0", _time)
		_pip.play("merge_t3")
		_m_frozen_until = _time + 1.0
		if _muncher != null:
			_muncher.play("m_freeze")
	if _light != null and _light.visible:
		var lt := (_time - float(_light.get_meta("t0", _time))) / 0.6
		_light.scale = Vector2.ONE * lerpf(70.0, 170.0, KIT.ease_out(lt)) / 100.0
		_light.modulate.a = clampf(1.0 - lt, 0.0, 1.0)
		_light.visible = lt < 1.0
	if not p2 and t >= 4.95 and t < 5.55:
		var u3 := KIT.ease_out((t - 4.95) / 0.6)
		_move(d, (d["home"] as Vector2).lerp(Vector2(STAGE.size.x - 60, 60), u3))
		_scale(d, lerpf(1.0, 0.4, u3))
	if not p2 and t >= 5.55 and _once("t3_gone"):
		_hide(d)
	_tick_sparks(delta)
	_tick_muncher(delta)
	_mark.follow()
	if _canvas != null:
		_canvas.queue_redraw()


func _reset_seeds(pour: bool = false) -> void:
	for fx in _fx_nodes:
		if is_instance_valid(fx):
			fx.queue_free()
	_fx_nodes.clear()
	_m_doze = false
	for i in _seeds.size():
		var m: Dictionary = _seeds[i]
		m["tier"] = m["tier0"]
		m["center"] = m["home"]
		m["scale"] = 1.0
		m["rot"] = 0.0
		m["alpha"] = 1.0
		m["drag"] = false
		m["eaten"] = false
		m["visible"] = true
		m["gone_t"] = -1.0
		m.erase("pour_t0")
		m.erase("vac_t0")
		m.erase("vac_from")
		var chip: ArenaSeedChip = m["chip"]
		if chip != null:
			chip.visible = true
			chip.modulate.a = 1.0
			chip.scale = Vector2.ONE
			chip.rotation = 0.0
			chip.pulse_highlight = false
			chip.set_being_eaten(false)
			if chip.is_dragging():
				chip._end_drag()
			chip.set_tier(m["tier0"])
			chip.set_center(m["home"])
	if pour:
		# Faza 2: početak petlje = usipanje iz sredine dna (ArenaSeedChip.play_pour_in, razmak 0,04 s).
		var mouth := _mouth()
		for i in _seeds.size():
			var m2: Dictionary = _seeds[i]
			m2["pour_t0"] = _time + i * POUR_STAGGER
			var chip2: ArenaSeedChip = m2["chip"]
			if chip2 != null:
				chip2.play_pour_in(mouth, i * POUR_STAGGER)
	_mark.clear_now()
	if _muncher != null:
		_m_target = -1
		_muncher.play("m_hunt_front")


func _lift(m: Dictionary, on: bool) -> void:
	m["drag"] = on
	m["scale"] = ArenaSeedChip.DRAG_SCALE if on else 1.0
	m["rot"] = ArenaSeedChip.DRAG_ROT if on else 0.0
	var chip: ArenaSeedChip = m["chip"]
	if chip != null:
		if on:
			chip._begin_drag(chip.size * 0.5)
		else:
			chip._end_drag()


func _pulse(m: Dictionary, on: bool) -> void:
	var chip: ArenaSeedChip = m["chip"]
	if chip != null:
		chip.pulse_highlight = on


func _move(m: Dictionary, c: Vector2) -> void:
	m["center"] = c
	var chip: ArenaSeedChip = m["chip"]
	if chip != null:
		chip.set_center(c)


func _scale(m: Dictionary, s: float) -> void:
	m["scale"] = s
	var chip: ArenaSeedChip = m["chip"]
	if chip != null:
		chip.scale = Vector2.ONE * s


func _hide(m: Dictionary) -> void:
	m["visible"] = false
	var chip: ArenaSeedChip = m["chip"]
	if chip != null:
		chip.visible = false


func _merge(from: Dictionary, into: Dictionary, tier: int) -> void:
	_lift(from, false)
	_hide(from)
	_pulse(into, false)
	into["tier"] = tier
	into["scale"] = 1.0
	_mark.set_target(null)
	_mark.clear_now()
	var chip: ArenaSeedChip = into["chip"]
	if chip != null:
		chip.set_tier(tier)
		chip.play_merge_pop()


func _mark_at(m: Dictionary) -> void:
	# one_draw: oznaka prati model (MergeHintMark traži čvor s get_center).
	var proxy := _Proxy.new()
	proxy.center = m["center"]
	_stage.add_child(proxy)
	_mark.set_target(proxy)
	proxy.queue_free.call_deferred()


func _burst(at: Vector2, n: int) -> void:
	_spark_t = 0.0
	_spark_n = n
	_spark_at = at
	for i in _sparks.size():
		_sparks[i].visible = i < n


func _tick_sparks(delta: float) -> void:
	if _spark_t > 0.5:
		return
	_spark_t += delta
	var u := clampf(_spark_t / 0.45, 0.0, 1.0)
	for i in _spark_n:
		var dir := Vector2.from_angle(TAU * float(i) / _spark_n + 0.3)
		_sparks[i].position = _spark_at + dir * (40.0 + 120.0 * KIT.ease_out(u))
		_sparks[i].modulate.a = 1.0 - u
		_sparks[i].scale = Vector2.ONE * (1.0 - 0.5 * u)
		_sparks[i].visible = u < 1.0


func _tick_muncher(delta: float) -> void:
	if _muncher == null:
		return
	if _time < _m_frozen_until:
		return
	if _m_frozen_until > 0.0:
		# Zaleđen 1 s (T3 spajanje, pravilo igre) → odmrzavanje, pa lov dalje.
		_m_frozen_until = -1.0
		_m_state = ""
		_muncher.play("m_thaw")
	if _m_eat > 0.0:
		_m_eat -= delta
		if _m_eat <= 0.0 and _m_target >= 0:
			var m: Dictionary = _seeds[_m_target]
			_hide(m)
			m["gone_t"] = _time
			_m_target = -1
			_muncher.play("m_hunt_front")
		return
	# Pojedene sjemenke se vrate (sipanje iz korpe) poslije 2 s.
	for i in range(3, _seeds.size()):
		var s: Dictionary = _seeds[i]
		if not bool(s["visible"]) and float(s["gone_t"]) > 0.0 and _time - float(s["gone_t"]) > 2.0 \
				and (not KIT.p2() or fposmod(_time, LOOP) < LOOP - VACUUM_LEAD - ArenaSeedChip.POUR_SEC):
			s["visible"] = true
			s["eaten"] = false
			s["gone_t"] = -1.0
			s["alpha"] = 1.0
			s["scale"] = 1.0
			var chip: ArenaSeedChip = s["chip"]
			if chip != null:
				chip.set_being_eaten(false)
				chip.visible = true
				chip.modulate.a = 1.0
				chip.play_pour_in(s["center"] + Vector2(0, 300), 0.0)
	if _m_target < 0:
		var best := -1
		var bd := 1e9
		for i in range(3, _seeds.size()):
			var s2: Dictionary = _seeds[i]
			if not bool(s2["visible"]):
				continue
			var dd := _m_pos.distance_to(s2["center"])
			if dd < bd:
				bd = dd
				best = i
		_m_target = best
		if best < 0:
			return
	var tgt: Dictionary = _seeds[_m_target]
	var to: Vector2 = tgt["center"]
	var dv := to - _m_pos
	if KIT.p2() and fposmod(_time, LOOP) + EAT_SEC > LOOP - VACUUM_LEAD:
		# Zalogaj ne bi završio prije usisavanja → zadrijema (faza 2).
		if not _m_doze:
			_m_doze = true
			_m_state = "m_doze"
			_muncher.play("m_doze")
		return
	if dv.length() < 30.0:
		_m_eat = EAT_SEC
		tgt["eaten"] = true
		tgt["scale"] = ArenaSeedChip.EATEN_SCALE
		tgt["alpha"] = ArenaSeedChip.EATEN_ALPHA
		var chip2: ArenaSeedChip = tgt["chip"]
		if chip2 != null:
			chip2.set_being_eaten(true)
		_muncher.play("m_eat_side", dv.x < 0.0)
		return
	_m_pos += dv.normalized() * minf(dv.length(), MUNCH_SPEED * delta)
	_muncher.position = _m_pos + Vector2(0, 20)
	var view := "m_hunt_side" if absf(dv.x) > absf(dv.y) else ("m_hunt_front" if dv.y > 0.0 else "m_hunt_back")
	if view != _m_state:
		_m_state = view
		_muncher.play(view, dv.x < 0.0)


## Sredina dna pozornice (igra uzima nju kad vreće nema: merge_arena_controller._bag_mouth_local).
func _mouth() -> Vector2:
	return Vector2(STAGE.size.x * 0.5, STAGE.size.y - 24.0)


## Faza 2, šav petlje: one_draw usipanje iz modela; 0,9 s prije kraja usisavanje; Muncher blijedi 0,3 s.
func _tick_seam(t: float) -> void:
	if _canvas != null:
		for m in _seeds:
			var pu := (_time - float(m.get("pour_t0", -9.0))) / ArenaSeedChip.POUR_SEC
			if pu >= 0.0 and pu < 1.0:
				m["center"] = _mouth().lerp(m["home"], KIT.back_out(pu))
				m["scale"] = lerpf(ArenaSeedChip.POUR_START_SCALE, 1.0, KIT.back_out(pu))
			elif pu >= 1.0 and m.has("pour_t0"):
				m.erase("pour_t0")
				m["center"] = m["home"]
				m["scale"] = 1.0
			var vu := (_time - float(m.get("vac_t0", 1e9))) / VACUUM_SEC
			if vu >= 0.0 and bool(m["visible"]):
				if vu >= 1.0:
					m["visible"] = false
				else:
					m["center"] = (m["vac_from"] as Vector2).lerp(_mouth(), KIT.ease_in(vu))
					m["scale"] = lerpf(1.0, VACUUM_END_SCALE, KIT.ease_in(vu))
	if t >= LOOP - VACUUM_LEAD and _once("vacuum"):
		_vac_count += 1
		var k := 0
		for m in _seeds:
			if not bool(m["visible"]) or bool(m["eaten"]):
				continue
			var chip: ArenaSeedChip = m["chip"]
			if chip == null:
				m["vac_t0"] = _time + k * VACUUM_STAGGER
				m["vac_from"] = m["center"]
			else:
				_vacuum_fly(m, k * VACUUM_STAGGER)
			k += 1
	if _muncher != null:
		var fade_out := clampf((t - (LOOP - VACUUM_LEAD)) / 0.3, 0.0, 1.0)
		var fade_in := clampf(t / 0.3, 0.0, 1.0)
		_muncher.modulate.a = minf(fade_in, 1.0 - fade_out)


## Arena: sjemenka postane ArenaVacuumFly i uleti u vreću (merge_arena_controller._vacuum_fly_chip).
func _vacuum_fly(m: Dictionary, delay: float) -> void:
	var chip: ArenaSeedChip = m["chip"]
	var ghost := ArenaVacuumFly.new()
	_stage.add_child(ghost)
	ghost.setup(str(m["type"]), int(m["tier"]), chip.get_center())
	_fx_nodes.append(ghost)
	_hide(m)
	var tw := ghost.create_tween()
	tw.tween_interval(maxf(0.001, delay))
	tw.tween_property(ghost, "position", _mouth() - ghost.size * 0.5, VACUUM_SEC).set_trans(
		Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(ghost, "scale", Vector2.ONE * VACUUM_END_SCALE, VACUUM_SEC).set_trans(
		Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(_free_fx.bind(ghost))


## Arena T3 (merge_arena_controller._play_t3_moment + _fly_t3_ghost): prsten pa kristal u ugao.
func _t3_moment(m: Dictionary) -> void:
	_t3_count += 1
	var origin: Vector2 = m["center"]
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.z_index = 70
	ring.add_theme_stylebox_override("panel", UiArena.ring_style(999.0, T3_RING_WIDTH, UiArena.FLASH))
	ring.size = Vector2(T3_RING_SIZE, T3_RING_SIZE)
	ring.pivot_offset = ring.size * 0.5
	ring.position = origin - ring.size * 0.5
	ring.scale = Vector2.ONE * T3_RING_START
	ring.modulate.a = 0.75
	_stage.add_child(ring)
	_fx_nodes.append(ring)
	var ring_tw := ring.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ring_tw.tween_property(ring, "scale", Vector2.ONE * UiMotion.peak(T3_RING_END), T3_RING_SEC)
	ring_tw.tween_property(ring, "modulate:a", 0.0, T3_RING_SEC)
	ring_tw.chain().tween_callback(_free_fx.bind(ring))
	var ghost := ArenaVacuumFly.new()
	_stage.add_child(ghost)
	ghost.setup(str(m["type"]), 3, origin)
	ghost.z_index = 71
	_fx_nodes.append(ghost)
	var target := Vector2(STAGE.size.x - UiArena.CRYSTAL_EXIT_INSET.x, UiArena.CRYSTAL_EXIT_INSET.y)
	var fly := ghost.create_tween()
	fly.tween_interval(T3_RING_SEC)
	fly.tween_property(ghost, "position", target - ghost.size * 0.5, T3_FLY_SEC).set_trans(
		Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(ghost, "scale", Vector2.ONE * T3_FLY_END_SCALE, T3_FLY_SEC).set_trans(
		Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(ghost, "modulate:a", 0.0, T3_FLY_SEC * 0.5).set_delay(T3_FLY_SEC * 0.5)
	fly.tween_callback(_free_fx.bind(ghost))


func _free_fx(node: Node) -> void:
	_fx_nodes.erase(node)
	if is_instance_valid(node):
		node.queue_free()


func _set_step(i: int) -> void:
	for k in _steps.size():
		_steps[k].self_modulate = Color("ffcfae") if k == i else Color.WHITE


## Reduce motion: 3 mirne slike, smjena svake 2,4 s, ništa se ne pomjera između.
func _tick_rm() -> void:
	var shot := int(_time / 2.4) % 3
	if shot == _rm_shot:
		return
	_rm_shot = shot
	_reset_seeds()
	if _veil != null:
		_veil.visible = false
	var a: Dictionary = _seeds[0]
	var b: Dictionary = _seeds[1]
	_finger.position = (a["home"] as Vector2) + Vector2(4, 10)
	_set_step(shot)
	match shot:
		0:
			_lift(a, true)
		1:
			_lift(a, true)
			_pulse(b, true)
			_mark.set_target(b["chip"])
		2:
			_merge(a, b, 2)
			_finger.position = (b["center"] as Vector2) + Vector2(4, 10)
	_pip.pose("merge_t2" if shot == 2 else "idle")


# ── Pomoćni čvorovi ──────────────────────────────────────────────────────────

class _Proxy:
	extends Control
	var center := Vector2.ZERO

	func get_center() -> Vector2:
		return center


class _SeedCanvas:
	extends Control
	var owner_ref: Object

	func _draw() -> void:
		var seeds: Array = owner_ref.get("_seeds")
		for m in seeds:
			if not bool(m["visible"]):
				continue
			var c: Vector2 = m["center"]
			draw_set_transform(c, float(m["rot"]), Vector2.ONE * float(m["scale"]))
			ArenaChipDraw.draw_chip(self, Vector2.ZERO, str(m["type"]), int(m["tier"]), int(m["rarity"]),
				ArenaChipDraw.Ring.NONE, 1.0, bool(m["drag"]), bool(m["eaten"]))
		draw_set_transform_matrix(Transform2D.IDENTITY)


## Proba prvog crtanja (MM_HINT_PROBE=1 ili 2): ono od čega je MergeHintMark (UiShopV2.draw_merge_hint).
class _ProbeDraw:
	extends Control
	const LINE_AA := 0
	const LINE := 1
	const CIRCLE := 2
	var kind := 0

	func _draw() -> void:
		match kind:
			LINE_AA:
				draw_line(Vector2(10, 10), Vector2(200, 40), Color("2d3436"), 18.0, true)
			LINE:
				draw_line(Vector2(10, 60), Vector2(200, 90), Color("2d3436"), 18.0, false)
			CIRCLE:
				draw_circle(Vector2(60, 60), 9.0, Color("2d3436"))


class _Finger:
	extends Control

	func _draw() -> void:
		draw_circle(Vector2(45, 45), 40.0, Color(1, 1, 1, 0.85))
		draw_arc(Vector2(45, 45), 40.0, 0.0, TAU, 32, Color("2d3436"), 5.0, true)


class _Wave:
	extends Control

	func _draw() -> void:
		draw_arc(Vector2.ZERO, 60.0, 0.0, TAU, 40, Color(1, 1, 1, 0.9), 6.0, true)


class _Light:
	extends Control

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 100.0, Color(1, 0.97, 0.8, 0.45))
		draw_arc(Vector2.ZERO, 100.0, 0.0, TAU, 48, Color(1, 1, 1, 0.8), 8.0, true)


class _Ticker:
	extends Node
	var owner_ref: Object

	func _process(delta: float) -> void:
		if owner_ref != null:
			owner_ref.call("tick", delta)
