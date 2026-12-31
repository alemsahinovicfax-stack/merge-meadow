class_name BoostStageRun
extends BoostStage

## U3b · zajednička pozornica staze za Magnet, Twin Seeds i Loot Boost (984 × 880).
## Izvor: shop-boosters/spec.md § 2 „Staza (krug 7)" i js/run.js (`RunStage`). Pozornica je isječak
## prave trke: donjih 966 px ekrana 1080 × 1920, pa Pip stoji gdje ga igra stavlja (y 0,82 · visine =
## 620 u isječku) i 1 px isječka = 1 px igre; isječak se skalira na pozornicu („xMidYMax slice").
## Šta nivo radi NIJE nacrtano rukom: scenarij je lista pickupa, a pravilo skupljanja iz igre
## (player.gd: pickup koji dodirne krug magneta ili tijelo Pipa je skupljen odmah) odluči po nivou
## koga Pip uzme i kad. Simulacija ide u `prepare_step` (po komadima), za svaki nivo jednom.
## Crtanje kao u igri:
##   · staza = LaneBackground (tlo, daljina ×0,35, trake, materijal, rubovi, blizina): statične
##     mreže istim graditeljima (SeasonBackdrop / UiSeasons), nacrtane JEDNOM; skrol je samo
##     `position.y` slojeva (fposmod po periodu). Bez ambijenta (fps-budzet § 9: 0 čestica);
##   · pickupi = coin_visual / seed_visual (iste teksture i parametri iz pickup_fx.json) u sloju
##     `_world` koji se pomjera skrolom — po frejmu samo njihanje VIDLJIVIH;
##   · Pip = UiPip „top", 150 px (PipVisual): run_gallop + lane_left/right + reakcija na dodir;
##     poza = seek na t (tih: `still` + sfx_budget 0 — emit_event ne pušta Sfx);
##   · let i dodir = PickupFx (luk do tačke C, događaji coin_nN / seed_rN[_twin]) iz bazena
##     sprite-ova; komadi lete u HUD čip (ScatterBurst let 0,35 s, sine in, skala → 0,7), bazen;
##   · HUD = 2 naljepnice 180 × 128 kao u trci (UiRun.sticker_style), broj skoči kad komad stigne.
## `_render(t)` je čista funkcija vremena: ništa se ne gradi ni briše, samo transformi i vidljivost.
## Podklasa daje: _script(), _swipes(), _run_end(), _reach_for(), _twins_for(), _extra_jobs(),
## _after_level(), _render_extra(), loop_sec(), still_times(), result().

const LANE_BG := preload("res://scripts/visual/lane_background.gd")
const PIP_VISUAL := preload("res://scripts/visual/pip_visual.gd")

## Isječak trke (px igre) i Pip u njemu (run.js: W 1080, H 966, pipY 620).
const CROP := Vector2(1080.0, 966.0)
const PIP_Y := 620.0
## BASE_SCROLL_SPEED 400 × Level 1 scroll_speed_mult 1,14 (run_controller.gd:33, levels.json).
const SPEED := 456.0
## run_gallop speed_bind: scroll_speed / 400 (UiPip.set_scroll_speed).
const GALLOP_K := SPEED / 400.0
## player.gd LANE_TWEEN_DURATION, QUAD OUT.
const LANE_SEC := 0.12
## coin.tscn / seed_pickup.tscn: poluprečnik kolizije.
const PICK_R_COIN := 36.0
const PICK_R_SEED := 26.0
## run_scene.tscn: tijelo Pipa 56 × 92 na (0, −18).
const BODY_HW := 28.0
const BODY_CY := -18.0
const BODY_HH := 46.0
## Pickup postoji od y −80 (run_controller SPAWN_Y; run.js ga mjeri u isječku).
const SPAWN_Y := -80.0
## Simulacija skupljanja (run.js): korak 1/240 s, od ta − 2,2 do ta + 1,2.
const SIM_DT := 1.0 / 240.0
const SIM_FROM := 2.2
const SIM_TO := 1.2
## Kraj trke (Loot): skrol se zaustavi za 0,3 s (ease out).
const STOP_SEC := 0.3
## Vinjeta kartice: Pip je ovoliko px pozornice ispod vrha isječka 980 × 300 (boosters-run.png).
const VIGNETTE_PIP_DOWN := 200.0
## Pickup na stazi se crta dok je u isječku ± ovoliko.
const DRAW_MARGIN := 140.0
## HUD trke u isječku (run.js .rhud: desno 16, gore 24; čip 180 × 128, razmak 12).
const HUD_TOP := 24.0
const HUD_RIGHT := 16.0
const HUD_CHIP := Vector2(180, 128)
const HUD_GAP := 12.0
const HUD_FONT := 56
const HUD_ICON := 52.0
const HUD_ICON_GAP := 10.0
## Odskok čipa (run_controller._bump_chip): gore 0,06 s quad out, nazad 0,14 s back out.
const BUMP_UP := 0.06
const BUMP_DOWN := 0.14
## Z kao u trci: PipVisual 10, PickupFx Z_ABOVE_PIP 40, komadi (ScatterBurst) 40 + 1; zatamnjenje,
## HUD i ladica iznad; oznake i okvir pozornice (BoostStage.overlay) iznad svega.
const Z_PIP := 10
const Z_SEED := 1
const Z_FX := 40
const Z_PIECES := 41
const Z_DIM := 45
const Z_HUD := 50
const Z_STAGE_OVERLAY := 60
## Sprite-ova u jednom mjestu bazena dodira (najveći događaj: coin_n5 = 8).
const FX_SPRITES := 10
## Komadi idu iz tačke C − BURST_LIFT (PickupFx).
const BURST_LIFT := 40.0
## Priprema: koliko jedan prepare_step smije raditi (µs) i do kad smije početi težak posao.
const STEP_USEC := 1500
const HEAVY_START_USEC := 200
const JOB_MORE := 0
const JOB_DONE := 1
const JOB_WAIT := 2
## Događaji dodira koje scenariji koriste (pickup_fx.json → events).
const EVENT_IDS: Array[String] = [
	"coin_n1", "coin_n2", "coin_n3", "coin_n4", "coin_n5",
	"seed_r1", "seed_r2", "seed_r3", "seed_r1_twin", "seed_r2_twin", "seed_r3_twin",
]
## Klipovi Pipa u stazi.
const PIP_CLIPS: Array[String] = [
	"run_gallop", "lane_left", "lane_right", "pickup_coin", "pickup_seed", "pickup_twin", "pickup_seed_rare",
]
## Redoslijed sjemenki Country Bloom (scenarij je pisan za nju; druga sezona dobija isto mjesto).
const CB_TYPES: Array[String] = ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin"]
const TRACK_DEF := [0.0, 0.0, 1.0, 1.0, 1.0, 0.0, 1.0]

## Simulirano: koliko je pickupa (po nivou) Pip uzeo — za testove i izvještaj.
var prep_max_usec: int = 0
var prep_max_job: String = ""
var _pick_json_ready: bool = false
## Puna priprema (čvorovi, Pip, klipovi) je jednom gotova; dotad promjena sezone čeka (_season_pending).
var _queue_full: bool = false
var _full_done: bool = false
var _season_pending: bool = false
var prep_steps: int = 0
## Najsporiji _render (µs) od zadnjeg reset_render_stats().
var render_max_usec: int = 0
var render_sum_usec: int = 0
var render_count: int = 0

var _jobs: Array = []
var _jobs_queued: bool = false
var _prep_done: bool = false
var _rebuild_pending: bool = false

var _picks: Array[Pick] = []
var _swipe_t := PackedFloat32Array()
var _swipe_lane := PackedInt32Array()
var _types: Array[String] = []
var _plant_i: int = 0
var _events: Dictionary = {}
var _runs: Array[LevelRun] = []
var _run: LevelRun = null
var _tc_by_reach: Dictionary = {}
var _sim_reaches: Array[float] = []
var _sim_r: int = 0
var _sim_i: int = 0
var _sim_k: int = -1
var _sim_tc := PackedFloat32Array()

var _anchor_c := Vector2(0, -46)
var _anchor_b := Vector2(0, 12)
var _fly_tmin: float = 0.12
var _fly_tmax: float = 0.2
var _fly_arc: float = 0.22
var _fly_end: float = 0.85
var _streak_window: float = 0.6
var _streak_max: int = 5
var _ring_rot: float = 18.0
var _ring_pull: float = 1.04
var _ring_pull_sec: float = 0.1
var _pip_prio: Dictionary = {}
var _idle: IdleCfg = null
var _icon_coin: Texture2D = null
var _icon_seed: Texture2D = null
var _tex_coin: Texture2D = null
var _tex_soil: Texture2D = null

var _kit: Dictionary = {}
var _mesh_jobs: Array = []
var _mesh_i: int = -1
var _mesh_acc: Dictionary = {}
var _mesh_stage: String = ""
var _far_mesh: Dictionary = {}
var _near_mesh: Dictionary = {}
var _lane_mesh: Dictionary = {}

var _k: float = 1.0
var _crop: Node2D = null
var _layers: Dictionary = {}
var _world: Node2D = null
var _pip_host: Node2D = null
var _ring: Ring = null
var _pip: RunPip = null
var _pip_key: String = ""
var _clip_i: int = 0
var _fx_root: Node2D = null
var _fx: Array[FxSlot] = []
var _pieces_root: Node2D = null
var _pieces: Array[Sprite2D] = []
var _piece_tex: Array = []
var _hud: Node2D = null
var _chip_coin: HudChip = null
var _chip_seed: HudChip = null
var _pick_i: int = 0

var _ov_cur: String = ""
var _pip_setup_pending: bool = false
var _ov_len: float = 0.0
var _gallop_len: float = 0.24


# --- unutrašnje klase ---


## Pickup scenarija: isti na svakom nivou; nivo mijenja samo ko ga i kad uhvati.
class Pick:
	var coin: bool = true
	var base_type: String = ""
	var type_id: String = ""
	var rarity: int = 1
	var lane: int = 1
	var ta: float = 0.0
	var x: float = 0.0
	var ph: float = 0.0
	var node: Node2D = null
	var shown: bool = false


## Sprite događaja dodira (pickup_fx.json → events.*.sprites), preveden jednom; staze se čitaju
## PickupArt.eval_track u vremenu događaja (isto kao ispečeni uzorci PickupFx-a).
class EvSprite:
	var kind: int = 0
	var tex: Texture2D = null
	var frame_t := PackedFloat32Array()
	var frame_kind := PackedInt32Array()
	var frame_tex: Array[Texture2D] = []
	var at_b: bool = false
	var t0: float = 0.0
	var t1: float = 0.0
	var tracks: Array[PackedFloat32Array] = []
	var tint: Color = Color.WHITE


class Ev:
	var id: String = ""
	var length: float = 0.4
	var pip: String = ""
	var hud_t0: float = 0.08
	var bump: float = 1.08
	## z redom (0 … 5); u istom z redom iz paketa (kao slojevi PickupFx-a).
	var sprites: Array[EvSprite] = []


## Jedan dodir: let od tc do te, događaj od te do t_end (PickupFx.Touch).
class Touch:
	var pick: int = 0
	var coin: bool = true
	var twin: bool = false
	var tc: float = 0.0
	var tf: float = 0.15
	var te: float = 0.0
	var t_end: float = 0.0
	var s0: Vector2 = Vector2.ZERO
	var side: float = 1.0
	var ev: Ev = null
	var slot: int = 0
	var sapling: Texture2D = null
	var bloom: Texture2D = null


## Scenarij jednog nivoa: ko je uhvaćen i kad, reakcije Pipa, komadi, dolasci u HUD.
class LevelRun:
	var reach: float = 40.0
	var tc := PackedFloat32Array()
	var touches: Array[Touch] = []
	var fx_slots: int = 1
	var ov_t := PackedFloat32Array()
	var ov_len := PackedFloat32Array()
	var ov_id := PackedStringArray()
	var pc_t := PackedFloat32Array()
	var pc_coin := PackedByteArray()
	var pc_tex: Array[Texture2D] = []
	var pc_base := PackedFloat32Array()
	var pc_slot := PackedInt32Array()
	var piece_slots: int = 1
	var coin_arr := PackedFloat32Array()
	var coin_bump := PackedFloat32Array()
	var seed_arr := PackedFloat32Array()
	var seed_bump := PackedFloat32Array()
	var seed_te := PackedFloat32Array()
	var seed_twin := PackedByteArray()
	var coins: int = 0
	var seeds: int = 0
	var pairs: int = 0
	var seeds_by_type: Dictionary = {}


## Parametri mirovanja pickupa (pickup_fx.json → idle), pročitani jednom.
class IdleCfg:
	var coin_bob_amp: float = 5.0
	var coin_bob_w: float = 2.6
	var coin_period: float = 1.6
	var coin_turn: float = 0.48
	var coin_shadow_at := Vector2(0, 40)
	var g_t0: float = 0.62
	var g_t1: float = 0.92
	var g_at := Vector2(30, -30)
	var g_r0: float = 0.0
	var g_r1: float = 90.0
	var g_s := PackedFloat32Array()
	var seed_cfg: Dictionary = {}
	var tex_shadow: Texture2D = null
	var tex_coin: Texture2D = null
	var tex_edge: Texture2D = null
	var tex_spark: Texture2D = null
	var tex_soil: Texture2D = null
	var tex_dew: Texture2D = null


## Sloj staze: crta ga `paint` jednom (Ground / Far / Lanes / LaneTiles / Edges / Near).
class Paint:
	extends Node2D

	var paint: Callable

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)


## Krug magneta (PipVisual._draw_magnet_dots): krem tačkice s ink rubom, jedna mreža; vrti se i
## trzne samo transformom (poluprečnik se mijenja samo s nivoom).
class Ring:
	extends Node2D

	var radius: float = 40.0

	func _draw() -> void:
		if radius <= 0.0:
			return
		const SEG := 10
		const R_IN := 3.5
		const R_OUT := 5.5
		var a := float(PIP_VISUAL.MAGNET_ALPHA)
		var ink := Color(0.176, 0.204, 0.212, a)
		var cream := Color(1.0, 0.973, 0.941, a)
		var n := maxi(12, roundi(TAU * radius / 30.0))
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for i in n:
			var c := Vector2.from_angle(TAU * float(i) / float(n)) * radius
			var base := points.size()
			points.append(c)
			colors.append(cream)
			for k in SEG:
				var d := Vector2.from_angle(TAU * float(k) / float(SEG))
				points.append(c + d * R_IN)
				colors.append(cream)
				points.append(c + d * R_OUT)
				colors.append(ink)
			for k in SEG:
				var ia := base + 1 + k * 2
				var ib := base + 1 + ((k + 1) % SEG) * 2
				indices.append_array([base, ia, ib])
				indices.append_array([ia, ia + 1, ib, ia + 1, ib + 1, ib])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)


## Novčić na stazi (coin_visual.gd): sjena, novčić koji se povremeno okrene, iskrica. Faza je
## iz scenarija (ne randf), pa je poza ista u svakom prolazu petlje.
class CoinVis:
	extends Node2D

	var cfg: IdleCfg
	var ph: float = 0.0
	var _coin: Sprite2D
	var _glint: Sprite2D
	var _edge: bool = false

	func build(c: IdleCfg, phase: float) -> void:
		cfg = c
		ph = phase
		var sh := _sprite(c.tex_shadow)
		sh.position = c.coin_shadow_at
		_coin = _sprite(c.tex_coin)
		_glint = _sprite(c.tex_spark)
		_glint.visible = false

	func _sprite(tex: Texture2D) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = tex
		add_child(s)
		return s

	func pose(t: float) -> void:
		var dy := cfg.coin_bob_amp * sin(cfg.coin_bob_w * t + ph * TAU)
		var cyc := fposmod(t + ph * cfg.coin_period, cfg.coin_period)
		var u := cyc / cfg.coin_turn
		var sx := 1.0
		var edge := false
		if u < 1.0:
			var c := absf(cos(TAU * u))
			sx = maxf(0.12, c)
			edge = c < 0.25
		if edge != _edge:
			_edge = edge
			_coin.texture = cfg.tex_edge if edge else cfg.tex_coin
		_coin.transform = Transform2D(Vector2(1.0 if edge else sx, 0.0), Vector2(0.0, 1.0), Vector2(0.0, dy))
		var f := cyc / cfg.coin_period
		var on := f >= cfg.g_t0 and f <= cfg.g_t1
		if on != _glint.visible:
			_glint.visible = on
		if on:
			var s := PickupArt.eval_track(cfg.g_s, f, 0.0)
			_glint.transform = Transform2D(
				deg_to_rad(lerpf(cfg.g_r0, cfg.g_r1, (f - cfg.g_t0) / (cfg.g_t1 - cfg.g_t0))), Vector2(s, s), 0.0,
				Vector2(cfg.g_at.x, cfg.g_at.y + dy)
			)


## Sjemenka na stazi (seed_visual.gd): sjena, oreol u boji rariteta (iskrice za 2 i 3), zemlja,
## sadnica koja se njiše, kap rose. Faza iz scenarija.
class SeedVis:
	extends Node2D

	## Sedmična sjemenka: zlatna iskrica iznad sadnice (seed_visual.gd WEEK_GLINT_*).
	const WEEK_GLINT_AT := Vector2(30, -78)
	const WEEK_GLINT_SCALE := 1.15
	const WEEK_GLINT_TINT := Color("#FFD34D")

	var ph: float = 0.0
	var _halo: Sprite2D = null
	var _sapling: Sprite2D
	var _dew: Sprite2D
	var _spin: Node2D = null
	var _sparks: Array[Sprite2D] = []
	var _sapling_base: float = 1.0
	var _bob_amp: float = 3.0
	var _bob_w: float = 2.4
	var _sway_deg: float = 6.0
	var _sway_period: float = 1.6
	var _base_pos := Vector2(0, 20)
	var _dew_at := Vector2(16, -44)
	var _dew_amp: float = 2.0
	var _dew_w: float = 3.1
	var _halo_at := Vector2.ZERO
	var _halo_rot: float = 0.0
	var _halo_s: float = 1.0
	var _pulse_amp: float = 0.0
	var _pulse_period: float = 1.6
	var _spark_deg_s: float = 0.0
	var _spark_s: float = 0.8
	var _sap_scale: float = 1.0

	func build(c: IdleCfg, type_id: String, rarity: int, phase: float) -> void:
		ph = phase
		var idle: Dictionary = c.seed_cfg
		var halo: Dictionary = idle.get("halo", {}).get(str(rarity), {})
		var bob: Dictionary = idle.get("bob", {})
		_bob_amp = float(bob.get("amp", 3))
		_bob_w = float(bob.get("w", 2.4))
		var sway: Dictionary = idle.get("sway", {})
		_sway_deg = float(sway.get("deg", 6))
		_sway_period = float(sway.get("period", 1.6))
		var base: Array = idle.get("sapling_base", [0, 20])
		_base_pos = Vector2(float(base[0]), float(base[1]))
		var dew: Dictionary = idle.get("dew", {})
		var dat: Array = dew.get("at", [16, -44])
		_dew_at = Vector2(float(dat[0]), float(dat[1]))
		_dew_amp = float(dew.get("bob", {}).get("amp", 2))
		_dew_w = float(dew.get("bob", {}).get("w", 3.1))
		var shadow := _sprite(c.tex_shadow)
		var sh: Dictionary = idle.get("shadow", {})
		var sh_at: Array = sh.get("at", [0, 34])
		var sh_s: Array = sh.get("s", [1.6, 1.3])
		shadow.position = Vector2(float(sh_at[0]), float(sh_at[1]))
		shadow.scale = Vector2(float(sh_s[0]), float(sh_s[1]))
		_sap_scale = 1.0
		if not halo.is_empty():
			var sprite_id := str(halo.get("sprite", "halo2"))
			_halo = _sprite(PickupArt.tex(sprite_id))
			var at: Array = halo.get("at", [0, -36])
			_halo_at = Vector2(float(at[0]), float(at[1]))
			_halo.position = _halo_at
			_halo_rot = float(halo.get("rot_deg_s", 40))
			_halo_s = float(halo.get("s", 1.0))
			if str(halo.get("tint", "")) == "rarity":
				_halo.modulate = PickupArt.rarity_tint(sprite_id, rarity)
			_halo.modulate.a = float(halo.get("a", 1.0))
			_pulse_amp = float(halo.get("pulse", {}).get("amp", 0.04))
			_pulse_period = float(halo.get("pulse", {}).get("period", 1.6))
			var sp: Dictionary = halo.get("sparks", {})
			_spark_deg_s = float(sp.get("deg_s", 120))
			_spark_s = float(sp.get("s", 0.8))
			_sap_scale = float(halo.get("sapling_scale", 1.0))
		var soil := _sprite(c.tex_soil)
		var so: Array = idle.get("soil_at", [0, 18])
		soil.position = Vector2(float(so[0]), float(so[1]))
		_sapling = _sprite(PickupArt.plant(type_id, 1))
		_sapling_base = PickupArt.plant_scale(_sapling.texture)
		if _sapling.texture != null:
			_sapling.offset = Vector2(0.0, -_sapling.texture.get_size().y * 0.5)
		_dew = _sprite(c.tex_dew)
		if GameState.is_weekly_seed(type_id):
			var g := _sprite(c.tex_spark)
			g.name = "WeekGlint"
			g.position = WEEK_GLINT_AT
			g.scale = Vector2.ONE * WEEK_GLINT_SCALE
			g.modulate = WEEK_GLINT_TINT
		# Iskrice kruže oko oreola iznad svega (isti redoslijed djece kao seed_visual.gd).
		var n := int(halo.get("sparks", {}).get("n", 0)) if not halo.is_empty() else 0
		if n > 0:
			var orbit := Node2D.new()
			orbit.position = _halo_at
			orbit.scale = Vector2(1.0, 0.8)
			add_child(orbit)
			_spin = Node2D.new()
			orbit.add_child(_spin)
			var r := float(halo["sparks"].get("radius", 62))
			for i in n:
				var s := Sprite2D.new()
				s.texture = c.tex_spark
				var a := TAU * float(i) / float(n)
				s.position = Vector2(cos(a), sin(a)) * r
				s.rotation = a
				_spin.add_child(s)
				_sparks.append(s)

	func _sprite(tex: Texture2D) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = tex
		add_child(s)
		return s

	func pose(t: float) -> void:
		var tt := t + ph * 3.0
		var sway_s := sin(TAU * tt / _sway_period)
		if _halo != null:
			var p := (1.0 + _pulse_amp * sin(TAU * tt / _pulse_period)) * _halo_s
			_halo.transform = Transform2D(deg_to_rad(_halo_rot * tt), Vector2(p, p), 0.0, _halo_at)
			if _spin != null:
				_spin.rotation = deg_to_rad(_spark_deg_s * tt)
				for i in _sparks.size():
					var s := _spark_s * (0.75 + 0.25 * sin(tt * 5.0 + float(i) * 2.0))
					_sparks[i].scale = Vector2(s, s)
		var bob := sin(_bob_w * tt)
		_sapling.transform = Transform2D(
			deg_to_rad(_sway_deg * sway_s),
			Vector2(_sap_scale, _sap_scale * (1.0 + 0.02 * bob)) * _sapling_base,
			0.0,
			Vector2(_base_pos.x, _base_pos.y + minf(0.0, _bob_amp * bob))
		)
		_dew.position = Vector2(_dew_at.x + _sway_deg * 0.9 * sway_s, _dew_at.y + _dew_amp * sin(_dew_w * tt))


## Jedno mjesto bazena dodira: FX_SPRITES sprite-ova; tekstura se mijenja samo kad treba.
class FxSlot:
	extends Node2D

	var spr: Array[Sprite2D] = []
	var _tex: Array[Texture2D] = []
	var _base := PackedFloat32Array()
	var _used: int = 0

	func setup(n: int) -> void:
		for i in n:
			var s := Sprite2D.new()
			s.visible = false
			add_child(s)
			spr.append(s)
			_tex.append(null)
			_base.append(1.0)
		visible = false

	## Sprite `i` nosi `tex` (biljka: sidro dolje, skala sapling_h); vraća osnovnu skalu.
	func put(i: int, tex: Texture2D, plant: bool) -> float:
		if _tex[i] != tex:
			_tex[i] = tex
			var s := spr[i]
			s.texture = tex
			if plant and tex != null:
				s.offset = Vector2(0.0, -tex.get_size().y * 0.5)
				_base[i] = PickupArt.plant_scale(tex)
			else:
				s.offset = Vector2.ZERO
				_base[i] = 1.0
		spr[i].visible = true
		return _base[i]

	func finish(n: int) -> void:
		for i in range(n, _used):
			spr[i].visible = false
		_used = n
		visible = n > 0


## Naljepnica HUD-a trke (run_controller: UiRun.sticker_style, sjaj, ikona 52, broj 900/56).
## Crta se samo kad se broj promijeni; odskok je `scale`.
class HudChip:
	extends Control

	var count: int = 0
	var icon: Texture2D = null
	var _style: StyleBoxFlat

	func setup(fill: Color, tex: Texture2D) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon = tex
		_style = UiRun.sticker_style(fill)
		size = HUD_CHIP
		pivot_offset = HUD_CHIP * 0.5

	func set_count(n: int) -> void:
		if n != count:
			count = n
			queue_redraw()

	func _draw() -> void:
		draw_style_box(_style, Rect2(Vector2.ZERO, size))
		UiRun.draw_sticker_gloss(self, size)
		var txt := str(count)
		var tw := UiPopups.text_w(900, HUD_FONT, txt)
		var x0 := (size.x - (HUD_ICON + HUD_ICON_GAP + tw)) * 0.5
		UiPopups.draw_icon(self, icon, Vector2(x0 + HUD_ICON * 0.5, size.y * 0.5), HUD_ICON)
		UiPopups.draw_text(self, 900, HUD_FONT, txt, Vector2(x0 + HUD_ICON + HUD_ICON_GAP, (size.y - HUD_FONT) * 0.5), UiRun.INK)


## UiPip staze: klipovi se prevode unaprijed, po jedan u komadu pripreme (UiPip ih inače prevodi
## tek pri prvom puštanju, ~0,5–1 ms po klipu).
class RunPip:
	extends UiPip

	func ensure(id: String) -> void:
		_ensure_anim(id)


# --- Godot ---


func _ready() -> void:
	# Oznake i okvir pozornice ostaju iznad Pipa, dodira i HUD-a (oni imaju z kao u trci).
	overlay.z_index = Z_STAGE_OVERLAY


# --- za podklase ---


## Pickupi scenarija: [{kind: "coin" | "seed", type, lane, ta}] (ta = kad bi stigao na liniju Pipa).
func _script() -> Array:
	return []


## Skretanja Pipa: [[t, lane], …] (lane 0 lijevo, 1 sredina, 2 desno).
func _swipes() -> Array:
	return []


## Trka staje u ovom trenutku (Loot); < 0 = ne staje.
func _run_end() -> float:
	return -1.0


## Domet magneta na nivou (odluka 16: pregled drugog boosta drži Magnet na Lv 0).
func _reach_for(_lv: int) -> float:
	return GameState.get_magnet_radius_for_level(0)


## Koje sjemenke padaju kao par na nivou (indeks pickupa → true); odluka 16: samo Twin pregled.
func _twins_for(_lv: int) -> Dictionary:
	return {}


## Dodatni poslovi pripreme podklase: [[ime, Callable() -> int, težak], …].
func _extra_jobs() -> Array:
	return []


## Nivo je izabran (scenarij `_run` već postavljen).
func _after_level() -> void:
	pass


## Dodatni dijelovi pozornice u trenutku t (brojač parova, zatamnjenje, ladica).
func _render_extra(_at: float) -> void:
	pass


## Sezona se promijenila: podklasa obriše svoje dijelove koji zavise od sezone.
func _season_reset() -> void:
	pass


# --- BoostStage ---


func rm_chip_bottom() -> bool:
	return true


func is_prepared() -> bool:
	return _prep_done


## Isječak 980 × 300 oko Pipa (Pip u donjem dijelu, iznad njega krug i let).
func vignette_offset() -> Vector2:
	return _vignette_at(VIGNETTE_PIP_DOWN)


func prepare_step() -> bool:
	if _prep_done:
		return true
	if not _jobs_queued:
		_queue_jobs(true)
	var t0 := Time.get_ticks_usec()
	var last := ""
	while not _jobs.is_empty():
		var job: Array = _jobs[0]
		var heavy := bool(job[2])
		if heavy and Time.get_ticks_usec() - t0 > HEAVY_START_USEC:
			break
		last = str(job[0])
		var r: int = (job[1] as Callable).call()
		if r == JOB_DONE:
			_jobs.pop_front()
		elif r == JOB_WAIT:
			break
		if heavy or Time.get_ticks_usec() - t0 >= STEP_USEC:
			break
	var used := Time.get_ticks_usec() - t0
	prep_steps += 1
	if used > prep_max_usec:
		prep_max_usec = used
		prep_max_job = last
	if not _jobs.is_empty():
		return false
	if _queue_full:
		_queue_full = false
		_full_done = true
		if _season_pending:
			# Sezona se promijenila usred prve pripreme: sad sezonski dijelovi iznova.
			_season_pending = false
			_season_changed()
			return false
	_prep_done = true
	if _rebuild_pending:
		# Ponovna priprema poslije promjene sezone: BoostStage više ne šalje `prepared`.
		_rebuild_pending = false
		_level_changed()
		_render(_t)
	return true


func _level_changed() -> void:
	if not _prep_done or _runs.is_empty():
		return
	_run = _runs[clampi(level, 0, _runs.size() - 1)]
	if _ring != null and not is_equal_approx(_ring.radius, _run.reach):
		_ring.radius = _run.reach
		_ring.queue_redraw()
	_after_level()


func _season_changed() -> void:
	if not _jobs_queued:
		return
	if not _full_done:
		# Prva priprema još traje: kraći sezonski red bi preskočio čvorove (nodes, pools, Pip) —
		# ostatak pune pripreme već čita novu sezonu, a sezonski dijelovi se grade iznova na kraju.
		_season_pending = true
		return
	# Dijelovi koji zavise od sezone se grade iznova kroz prepare_step (staza, sjemenke, ladica).
	for p in _picks:
		if p.node != null:
			p.node.queue_free()
			p.node = null
	_season_reset()
	_far_mesh = {}
	_near_mesh = {}
	_lane_mesh = {}
	_runs.clear()
	_run = null
	_prep_done = false
	_rebuild_pending = true
	_queue_jobs(false)


func _render(at: float) -> void:
	if not _prep_done or _run == null or _crop == null:
		return
	var us0 := Time.get_ticks_usec()
	var t := at
	var scroll := _scroll(t)
	_scroll_layers(scroll)
	_world.position.y = scroll
	var px := _pip_x(t)
	_pip_host.position = Vector2(px, PIP_Y)
	_pose_pip(t)
	var pull := _pose_fx(t, px)
	_ring.transform = Transform2D(deg_to_rad(fmod(t * _ring_rot, 360.0)), Vector2.ONE * lerpf(1.0, _ring_pull, pull), 0.0, Vector2.ZERO)
	_pose_picks(t, scroll)
	_pose_pieces(t, px)
	_pose_hud(t)
	_render_extra(t)
	var used := Time.get_ticks_usec() - us0
	render_max_usec = maxi(render_max_usec, used)
	render_sum_usec += used
	render_count += 1


# --- javno (testovi, alati) ---


## Skala isječka 1080 × 966 → pozornica („xMidYMax slice").
static func crop_k() -> float:
	return maxf(UiBoosts.STAGE.x / CROP.x, UiBoosts.STAGE.y / CROP.y)


## Gornji lijevi ugao isječka na pozornici (dno poravnato, sredina po x).
static func crop_origin() -> Vector2:
	var k := crop_k()
	return Vector2((UiBoosts.STAGE.x - CROP.x * k) * 0.5, UiBoosts.STAGE.y - CROP.y * k)


## Tačka isječka → pozornica.
static func crop_to_stage(p: Vector2) -> Vector2:
	return crop_origin() + p * crop_k()


## Isječak vinjete u kojem je Pip `down` px pozornice ispod vrha.
func _vignette_at(down: float) -> Vector2:
	var pip_y := crop_to_stage(Vector2(0.0, PIP_Y)).y
	return Vector2(2.0, clampf(roundf(pip_y - down), 0.0, UiBoosts.STAGE.y - UiBoosts.VIGNETTE.y))


func reset_render_stats() -> void:
	render_max_usec = 0
	render_sum_usec = 0
	render_count = 0


## Scenarij trenutnog nivoa (testovi).
func level_run() -> LevelRun:
	return _run


## Scenarij nivoa `lv` (testovi, bez promjene prikaza).
func run_for(lv: int) -> LevelRun:
	if _runs.is_empty():
		return null
	return _runs[clampi(lv, 0, _runs.size() - 1)]


func pip_actor() -> UiPip:
	return _pip


func hud_counts() -> Vector2i:
	if _chip_coin == null:
		return Vector2i.ZERO
	return Vector2i(_chip_coin.count, _chip_seed.count)


## Prvi dodir (te) dvostruke sjemenke na trenutnom nivou; < 0 kad ga nema.
func first_twin_touch() -> float:
	if _run == null:
		return -1.0
	for tch in _run.touches:
		if tch.twin:
			return tch.te
	return -1.0


# --- scenarij ---


func _scroll(t: float) -> float:
	var e := _run_end()
	if e < 0.0 or t <= e:
		return SPEED * t
	var u := minf(t - e, STOP_SEC)
	return SPEED * e + SPEED * (u - u * u / (2.0 * STOP_SEC))


func _y_at(p: Pick, t: float) -> float:
	return PIP_Y - (SPEED * p.ta - _scroll(t))


func _lane_x(lane: int) -> float:
	return UiRun.lane_x(lane, CROP.x)


func _pip_x(t: float) -> float:
	var x := _lane_x(1)
	for i in _swipe_t.size():
		var st := _swipe_t[i]
		if t < st:
			break
		var from := x
		var to := _lane_x(_swipe_lane[i])
		var u := clampf((t - st) / LANE_SEC, 0.0, 1.0)
		x = lerpf(from, to, 1.0 - (1.0 - u) * (1.0 - u))
		if u < 1.0:
			return x
		x = to
	return x


## Tip sjemenke u sezoni pozornice: isto mjesto kao u Country Bloom listi.
func _season_type(cb_type: String) -> String:
	if season_id == "country_bloom" or cb_type.is_empty():
		return cb_type
	var list := SeedCatalog.types_for_season(season_id)
	var i := CB_TYPES.find(cb_type)
	if i < 0 or list.is_empty():
		return cb_type
	return list[mini(i, list.size() - 1)]


func _build_picks() -> void:
	var old := _picks
	_picks = []
	_types = []
	for d: Dictionary in _script():
		var p := Pick.new()
		p.coin = str(d.get("kind", "coin")) == "coin"
		p.base_type = str(d.get("type", ""))
		p.type_id = "" if p.coin else _season_type(p.base_type)
		p.rarity = 1 if p.coin else SeedCatalog.rarity(p.type_id)
		p.lane = int(d.get("lane", 1))
		p.ta = float(d.get("ta", 0.0))
		p.x = _lane_x(p.lane)
		p.ph = fposmod(p.ta * 1.7, 1.0)
		_picks.append(p)
		if not p.coin and not _types.has(p.type_id):
			_types.append(p.type_id)
	for p in old:
		if p.node != null:
			p.node.queue_free()


# --- priprema (poslovi) ---


func _add_job(job_name: String, fn: Callable, heavy: bool = false) -> void:
	_jobs.append([job_name, fn, heavy])


func _queue_jobs(full: bool) -> void:
	_jobs.clear()
	_jobs_queued = true
	_prep_done = false
	_queue_full = full
	if full:
		# Hladna učitavanja (JSON pickupa, kit sezone) idu svako u svoj frejm; atlas se učitava u
		# pozadini (load_threaded_request) dok se ostalo priprema (fps-budzet-godot § 9 pravilo 12).
		_add_job("pick_json", _job_pick_json, true)
		_add_job("data", _job_data, true)
		_add_job("kit", _job_kit, true)
		_add_job("art", _job_art, true)
		_add_job("icons", _job_icons, true)
	else:
		_add_job("season", _job_season, true)
	_plant_i = 0
	_add_job("plants", _job_plants, true)
	if full:
		for id in EVENT_IDS:
			_add_job("event:" + id, _job_event.bind(id))
		_add_job("sim", _job_sim)
	_add_job("derive", _job_derive)
	_mesh_stage = ""
	_add_job("mesh", _job_mesh)
	if full:
		_add_job("nodes", _job_nodes)
	_pick_i = 0
	_add_job("picks", _job_picks)
	if full:
		_add_job("pools", _job_pools)
		_add_job("pip_atlas", _job_pip_atlas, true)
		_add_job("pip", _job_pip, true)
		_clip_i = 0
		_add_job("clips", _job_clips, true)
	for j in _extra_jobs():
		_jobs.append(j)


func _job_data() -> int:
	var d := PickupArt.data()
	_anchor_c = PickupArt.anchor("C")
	_anchor_b = PickupArt.anchor("B")
	var fly: Dictionary = d.get("magnet", {}).get("fly", {})
	_fly_tmin = float(fly.get("t_min", 0.12))
	_fly_tmax = float(fly.get("t_max", 0.2))
	_fly_arc = float(fly.get("arc", 0.22))
	_fly_end = float(fly.get("scale_end", 0.85))
	var ring: Dictionary = d.get("magnet", {}).get("ring", {})
	_ring_rot = float(ring.get("rot_deg_s", 18))
	_ring_pull = float(ring.get("pull_pulse", {}).get("s", 1.04))
	_ring_pull_sec = float(ring.get("pull_pulse", {}).get("t", 0.1))
	_streak_window = float(d.get("streak", {}).get("window", 0.6))
	_streak_max = int(d.get("streak", {}).get("max", 5))
	_pip_prio = d.get("pip_priority", {})
	_idle = IdleCfg.new()
	var coin: Dictionary = d["idle"].get("coin", {})
	var bob: Dictionary = coin.get("bob", {})
	_idle.coin_bob_amp = float(bob.get("amp", 5))
	_idle.coin_bob_w = float(bob.get("w", 2.6))
	var spin: Dictionary = coin.get("spin", {})
	_idle.coin_period = float(spin.get("period", 1.6))
	_idle.coin_turn = float(spin.get("turn", 0.48))
	var sh: Array = coin.get("shadow", {}).get("at", [0, 40])
	_idle.coin_shadow_at = Vector2(float(sh[0]), float(sh[1]))
	var g: Dictionary = coin.get("glint", {})
	var gt: Array = g.get("t", [0.62, 0.92])
	_idle.g_t0 = float(gt[0])
	_idle.g_t1 = float(gt[1])
	var gat: Array = g.get("at", [30, -30])
	_idle.g_at = Vector2(float(gat[0]), float(gat[1]))
	var gr: Array = g.get("r", [0, 90])
	_idle.g_r0 = float(gr[0])
	_idle.g_r1 = float(gr[1])
	_idle.g_s = PickupArt.compile_track(g.get("s"))
	_idle.seed_cfg = d["idle"].get("seed", {})
	_build_picks()
	_swipe_t = PackedFloat32Array()
	_swipe_lane = PackedInt32Array()
	var sw := _swipes().duplicate()
	sw.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for s: Array in sw:
		_swipe_t.append(float(s[0]))
		_swipe_lane.append(int(s[1]))
	_pip_key = UiPip.equipped_skin_key()
	UiPip.request_atlas(_pip_key)
	return JOB_DONE


func _atlas_path() -> String:
	return str(PickupArt.data().get("texture", "")) if _pick_json_ready else ""


## JSON efekata pickupa (dijeli ga trka; hladno ~11 ms jednom po sesiji ako trke još nije bilo),
## pa atlas pickupa u pozadini — `_job_art` ga preuzme kad je gotov (load() onda ide iz keša).
func _job_pick_json() -> int:
	PickupArt.data()
	_pick_json_ready = true
	var path := _atlas_path()
	# N-53: BackgroundLoad — ako `_job_art` ne stigne preuzeti zahtjev (pozornica oslobođena usred
	# pripreme), preuzme ga izlaz iz igre. Zahtjev koji je već u toku (druga pozornica) se ne ponavlja.
	if not path.is_empty() and ResourceLoader.exists(path) and not ResourceLoader.has_cached(path) \
			and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		BackgroundLoad.request(path)
	return JOB_DONE


## Kit staze sezone (UiSeasons; Home ga već drži učitanog).
func _job_kit() -> int:
	_kit = UiSeasons.run_def(season_id)
	return JOB_DONE


## Sezona se promijenila: novi tipovi sjemenki i kit staze (simulacija ne zavisi od sezone).
func _job_season() -> int:
	_build_picks()
	_kit = UiSeasons.run_def(season_id)
	return JOB_DONE


## Atlas pickupa (jedna tekstura za sve efekte) i regioni.
func _job_art() -> int:
	var path := _atlas_path()
	# N-53: prvo status zahtjeva, pa tek keš — gotov zahtjev je već u kešu, pa ga je stari kod
	# preskakao i ostavljao nepreuzet. Svaki zahtjev (i tuđi, i neuspio) se preuzme.
	if not path.is_empty():
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return JOB_WAIT
		if st != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	for id in PickupArt.data().get("regions", {}):
		PickupArt.tex(str(id))
	_idle.tex_shadow = PickupArt.tex("shadow")
	_idle.tex_coin = PickupArt.tex("coin")
	_idle.tex_edge = PickupArt.tex("coin_edge")
	_idle.tex_spark = PickupArt.tex("spark")
	_idle.tex_soil = PickupArt.tex("soil")
	_idle.tex_dew = PickupArt.tex("dew")
	_tex_coin = _idle.tex_coin
	_tex_soil = _idle.tex_soil
	return JOB_DONE


func _job_icons() -> int:
	_icon_coin = UiAssets.get_chrome_icon("icon_coin")
	_icon_seed = UiAssets.get_chrome_icon("icon_seed")
	return JOB_DONE


## Odrezane sadnice tipova scenarija (PickupArt.prewarm, jedna vrsta po koraku: učitavanje i rez).
func _job_plants() -> int:
	if _plant_i >= _types.size():
		return JOB_DONE
	PickupArt.plant(_types[_plant_i], 1)
	_plant_i += 1
	return JOB_DONE if _plant_i >= _types.size() else JOB_MORE


func _job_event(id: String) -> int:
	if not _events.has(id):
		_events[id] = _compile_event(id)
	return JOB_DONE


## Isto čitanje kao PickupArt.events() (CEvent / CSpr), bez pečenja svih događaja u jednom pozivu.
static func _compile_event(id: String) -> Ev:
	var src: Dictionary = PickupArt.data().get("events", {}).get(id, {})
	var ev := Ev.new()
	ev.id = id
	ev.length = float(src.get("len", 0.4))
	ev.pip = str(src.get("pip", ""))
	var hud: Dictionary = src.get("hud", {})
	ev.hud_t0 = float(hud.get("t0", 0.08))
	ev.bump = float(hud.get("bump", 1.08))
	var by_z: Array = [[], [], [], [], [], []]
	for sd in src.get("sprites", []):
		var d: Dictionary = sd
		var sp := EvSprite.new()
		var sprite_id := str(d.get("sprite", ""))
		sp.kind = _kind_of(sprite_id)
		sp.tex = PickupArt.tex(sprite_id) if sp.kind == PickupArt.KIND_ATLAS else null
		for fr in d.get("frame", []):
			var f: Array = fr
			var fname := str(f[1])
			sp.frame_t.append(float(f[0]))
			sp.frame_kind.append(_kind_of(fname))
			sp.frame_tex.append(PickupArt.tex(fname) if _kind_of(fname) == PickupArt.KIND_ATLAS else null)
		sp.at_b = str(d.get("at", "C")) == "B"
		sp.t0 = float(d.get("t0", 0.0))
		sp.t1 = float(d.get("t1", 0.0))
		if str(d.get("tint", "")) == "rarity":
			sp.tint = PickupArt.rarity_tint(sprite_id, PickupArt.event_rarity(id))
		var keys: Dictionary = d.get("keys", {})
		for k in PickupArt.TRACK_KEYS:
			sp.tracks.append(PickupArt.compile_track(keys.get(k)))
		(by_z[clampi(int(d.get("z", 0)), 0, 5)] as Array).append(sp)
	for layer: Array in by_z:
		for sp: EvSprite in layer:
			ev.sprites.append(sp)
	return ev


static func _kind_of(sprite_id: String) -> int:
	if sprite_id == "sapling":
		return PickupArt.KIND_SAPLING
	if sprite_id == "bloom":
		return PickupArt.KIND_BLOOM
	return PickupArt.KIND_ATLAS


## Pravilo skupljanja iz igre za svaki domet koji nivoi koriste (run.js buildScenario): prvi trenutak
## kad pickup dodirne krug magneta (R + r pickupa) ili tijelo Pipa. Mreža vremena je ista kao u
## run.js (ta − 2,2 + k / 240); preskače se samo dio gdje dodir nije moguć (pickup daleko iznad ili
## već ispod Pipa — y raste monotono), pa je rezultat isti.
func _job_sim() -> int:
	if _sim_reaches.is_empty() and _sim_r == 0:
		for lv in UiCamp.UP_LEVELS + 1:
			var r := _reach_for(lv)
			if not _sim_reaches.has(r) and not _tc_by_reach.has(r):
				_sim_reaches.append(r)
		_sim_i = 0
		_sim_k = -1
		_sim_tc = PackedFloat32Array()
		_sim_tc.resize(_picks.size())
	var t0 := Time.get_ticks_usec()
	while _sim_r < _sim_reaches.size():
		var reach := _sim_reaches[_sim_r]
		while _sim_i < _picks.size():
			if _sim_pick(reach):
				_sim_i += 1
				_sim_k = -1
			if Time.get_ticks_usec() - t0 >= STEP_USEC / 2:
				return JOB_MORE
		_tc_by_reach[reach] = _sim_tc
		_sim_r += 1
		_sim_i = 0
		_sim_k = -1
		_sim_tc = PackedFloat32Array()
		_sim_tc.resize(_picks.size())
	return JOB_DONE


## Do 48 koraka simulacije pickupa _sim_i; true kad je gotov (uhvaćen ili prošao).
func _sim_pick(reach: float) -> bool:
	var p := _picks[_sim_i]
	var pr := PICK_R_COIN if p.coin else PICK_R_SEED
	var ring_r := reach + pr
	var lo := -maxf(ring_r, BODY_HH + pr - BODY_CY)
	var hi := maxf(ring_r, BODY_CY + BODY_HH + pr)
	var end := _run_end()
	if _sim_k < 0:
		_sim_tc[_sim_i] = -1.0
		_sim_k = maxi(0, int(floor((SIM_FROM + lo / SPEED) / SIM_DT)) - 2)
	for _n in 48:
		var t := (p.ta - SIM_FROM) + float(_sim_k) * SIM_DT
		if t > p.ta + SIM_TO:
			return true
		if end >= 0.0 and t > end:
			return true
		var y := _y_at(p, t)
		if y >= SPAWN_Y:
			var dy := y - PIP_Y
			if dy > hi:
				return true
			var dx := p.x - _pip_x(t)
			var in_ring := sqrt(dx * dx + dy * dy) <= ring_r
			var in_body := absf(dx) <= BODY_HW + pr and absf(dy - BODY_CY) <= BODY_HH + pr
			if in_ring or in_body:
				_sim_tc[_sim_i] = t
				return true
		_sim_k += 1
	return false


## Scenarij svakog nivoa iz simulacije (dodiri, reakcije, komadi, HUD) — jedan nivo po pozivu.
func _job_derive() -> int:
	var lv := _runs.size()
	if lv > UiCamp.UP_LEVELS:
		return JOB_DONE
	_runs.append(_derive(lv))
	return JOB_DONE if _runs.size() > UiCamp.UP_LEVELS else JOB_MORE


func _derive(lv: int) -> LevelRun:
	var run := LevelRun.new()
	run.reach = _reach_for(lv)
	run.tc = _tc_by_reach.get(run.reach, PackedFloat32Array())
	var twins := _twins_for(lv)
	var list: Array[Touch] = []
	for i in _picks.size():
		if i >= run.tc.size() or run.tc[i] < 0.0:
			continue
		var p := _picks[i]
		var tch := Touch.new()
		tch.pick = i
		tch.coin = p.coin
		tch.twin = not p.coin and twins.has(i)
		tch.tc = run.tc[i]
		tch.s0 = Vector2(p.x, _y_at(p, tch.tc)) - Vector2(_pip_x(tch.tc), PIP_Y)
		tch.tf = lerpf(_fly_tmin, _fly_tmax, clampf(tch.s0.distance_to(_anchor_c) / 232.0, 0.0, 1.0))
		tch.te = tch.tc + tch.tf
		if not p.coin:
			tch.sapling = PickupArt.plant(p.type_id, 1)
			# Događaji staze nemaju „bloom" sprite (pickup_fx.json); ista sadnica je rezerva.
			tch.bloom = tch.sapling
		list.append(tch)
	list.sort_custom(func(a: Touch, b: Touch) -> bool: return a.tc < b.tc or (a.tc == b.tc and a.pick < b.pick))
	for i in list.size():
		var tch := list[i]
		tch.side = signf(tch.s0.x) if not is_zero_approx(tch.s0.x) else (1.0 if i % 2 == 0 else -1.0)
	# Serija novčića (PickupFx._begin_event): dodiri ≤ 0,6 s jedan za drugim dižu n (1 … 5).
	var by_te := list.duplicate()
	by_te.sort_custom(func(a: Touch, b: Touch) -> bool: return a.te < b.te or (a.te == b.te and a.pick < b.pick))
	var streak := 0
	var last_coin := -9.0
	for tch: Touch in by_te:
		var id := ""
		if tch.coin:
			streak = mini(streak + 1, _streak_max) if tch.te - last_coin <= _streak_window else 1
			last_coin = tch.te
			id = "coin_n%d" % streak
		else:
			id = "seed_r%d%s" % [_picks[tch.pick].rarity, "_twin" if tch.twin else ""]
		tch.ev = _events.get(id, _events.get("coin_n1" if tch.coin else "seed_r1"))
		tch.t_end = tch.te + tch.ev.length
	run.touches = list
	run.fx_slots = _slots_for(list.map(func(x: Touch) -> float: return x.tc), list.map(func(x: Touch) -> float: return x.t_end))
	for i in list.size():
		list[i].slot = i % run.fx_slots
	_derive_overlays(run, by_te)
	_derive_pieces(run, by_te)
	for tch: Touch in by_te:
		if tch.coin:
			continue
		run.seed_te.append(tch.te)
		run.seed_twin.append(1 if tch.twin else 0)
		run.seeds += 1
		if tch.twin:
			run.pairs += 1
	for i in _picks.size():
		if i >= run.tc.size() or run.tc[i] < 0.0:
			continue
		var p := _picks[i]
		if p.coin:
			run.coins += 1
		else:
			run.seeds_by_type[p.type_id] = int(run.seeds_by_type.get(p.type_id, 0)) + 1
	return run


## Reakcije Pipa (overlay): skretanje (lane_left / right) i dodir. Niža reakcija ne prekida višu
## dok traje (run_controller._pip_pickup: coin < seed < twin < rare); novi klip zamijeni stari.
func _derive_overlays(run: LevelRun, by_te: Array) -> void:
	var rows: Array = []
	var lane := 1
	for i in _swipe_t.size():
		var id := "lane_left" if _swipe_lane[i] < lane else "lane_right"
		lane = _swipe_lane[i]
		rows.append([_swipe_t[i], id, _clip_len(id, 0.22)])
	var until := -9.0
	var prio_now := -1
	for tch: Touch in by_te:
		var id := tch.ev.pip
		var prio := int(_pip_prio.get(id, 0))
		if tch.te < until and prio < prio_now:
			continue
		prio_now = prio
		var guard := float(UiRun.PIP_PICKUP_LEN.get(id, 0.3))
		until = tch.te + guard
		rows.append([tch.te, id, _clip_len(id, guard)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for r: Array in rows:
		run.ov_t.append(float(r[0]))
		run.ov_id.append(str(r[1]))
		run.ov_len.append(float(r[2]))


func _clip_len(id: String, fallback: float) -> float:
	var l := UiPip.anim_length(id)
	return l if l > 0.0 else fallback


## Komadi nagrade (jedan po +1; twin 2 u razmaku STAGGER) lete u čip; broj raste kad komad stigne.
func _derive_pieces(run: LevelRun, by_te: Array) -> void:
	var rows: Array = []
	for tch: Touch in by_te:
		var n := 2 if tch.twin else 1
		var tex: Texture2D = _icon_coin if tch.coin else PickupFx.seed_piece(_picks[tch.pick].type_id)
		var side := PickupFx.PIECE_COIN if tch.coin else PickupFx.PIECE_SEED
		var base := 1.0
		if tex != null:
			base = side / float(maxi(1, maxi(tex.get_width(), tex.get_height())))
		for j in n:
			rows.append([tch.te + tch.ev.hud_t0 + float(j) * ScatterBurst.STAGGER, tch.coin, tex, base, tch.ev.bump])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var starts: Array = []
	var ends: Array = []
	for r: Array in rows:
		run.pc_t.append(float(r[0]))
		run.pc_coin.append(1 if bool(r[1]) else 0)
		run.pc_tex.append(r[2])
		run.pc_base.append(float(r[3]))
		starts.append(float(r[0]))
		ends.append(float(r[0]) + ScatterBurst.FLY_TIME)
		var arrive := float(r[0]) + ScatterBurst.FLY_TIME
		if bool(r[1]):
			run.coin_arr.append(arrive)
			run.coin_bump.append(float(r[4]))
		else:
			run.seed_arr.append(arrive)
			run.seed_bump.append(float(r[4]))
	run.piece_slots = _slots_for(starts, ends)
	for i in run.pc_t.size():
		run.pc_slot.append(i % run.piece_slots)
	_sort_pairs(run, true)
	_sort_pairs(run, false)


func _sort_pairs(run: LevelRun, coin: bool) -> void:
	var t := run.coin_arr if coin else run.seed_arr
	var b := run.coin_bump if coin else run.seed_bump
	var idx: Array = range(t.size())
	idx.sort_custom(func(x: int, y: int) -> bool: return t[x] < t[y])
	var t2 := PackedFloat32Array()
	var b2 := PackedFloat32Array()
	for i: int in idx:
		t2.append(t[i])
		b2.append(b[i])
	if coin:
		run.coin_arr = t2
		run.coin_bump = b2
	else:
		run.seed_arr = t2
		run.seed_bump = b2


## Najmanji K da dodjela „indeks % K" nikad ne da isto mjesto dvama istovremenim (starts sortiran).
static func _slots_for(starts: Array, ends: Array) -> int:
	var k := 1
	for i in starts.size():
		var m := 1
		while i + m < starts.size() and float(starts[i + m]) < float(ends[i]):
			m += 1
		k = maxi(k, m)
	return k


## Mreže daljine, blizine i materijala staze (LaneBackground._tile_shape / _lane_item), oblik po oblik.
func _job_mesh() -> int:
	if _kit.is_empty():
		return JOB_DONE
	if _mesh_stage.is_empty():
		_mesh_begin("far")
	if _mesh_stage == "done":
		return JOB_DONE
	var jobs := _mesh_jobs
	if _mesh_i < jobs.size():
		var job: Array = jobs[_mesh_i]
		var mesh: Dictionary
		if _mesh_stage == "lane":
			mesh = LANE_BG._lane_item(job[1], float(job[0]))
		else:
			var period := float(_mesh_acc.get("period", 480.0))
			mesh = LANE_BG._tile_shape(job[1], job[2], period, int(job[0]))
		SeasonBackdrop.merge_into(_mesh_acc, [mesh])
		_mesh_i += 1
		return JOB_MORE
	match _mesh_stage:
		"far":
			_far_mesh = _mesh_acc
			_mesh_begin("near")
		"near":
			_near_mesh = _mesh_acc
			_mesh_begin("lane")
		"lane":
			_lane_mesh = _mesh_acc
			_mesh_stage = "done"
			for key in _layers:
				(_layers[key] as CanvasItem).queue_redraw()
			return JOB_DONE
	return JOB_MORE


func _mesh_begin(stage: String) -> void:
	_mesh_stage = stage
	_mesh_i = 0
	_mesh_jobs = []
	_mesh_acc = {"pts": PackedVector2Array(), "idx": PackedInt32Array(), "cols": PackedColorArray()}
	if stage == "lane":
		var tile: Dictionary = UiSeasons.lane_tile(season_id)
		var items: Array = tile.get("items", [])
		var period := float(tile.get("period", 0.0))
		_mesh_acc["period"] = period
		if items.is_empty() or period < 1.0:
			return
		var y0 := -period
		while y0 < CROP.y + period:
			for it in items:
				_mesh_jobs.append([y0, it])
			y0 += period
		return
	var def: Dictionary = _kit.get(stage, {})
	var period := float(def.get("period", 720.0 if stage == "far" else 480.0))
	_mesh_acc["period"] = period
	var items: Array = UiSeasons.run_items(season_id, stage)
	var t := -1
	while float(t) * period < CROP.y + period:
		for it in items:
			for a in it["at"]:
				_mesh_jobs.append([t, it, a])
		t += 1


## Korijen isječka, slojevi staze, svijet pickupa, Pip domaćin + krug, bazeni, HUD.
func _job_nodes() -> int:
	_k = crop_k()
	_crop = Node2D.new()
	_crop.name = "RunCrop"
	_crop.scale = Vector2(_k, _k)
	_crop.position = crop_origin()
	content.add_child(_crop)
	var painters := {
		"Ground": _paint_ground, "Far": _paint_far, "Lanes": _paint_lanes,
		"LaneTiles": _paint_lane_tiles, "Edges": _paint_edges, "Near": _paint_near,
	}
	for key: String in painters:
		var layer := Paint.new()
		layer.name = key
		layer.paint = painters[key]
		_crop.add_child(layer)
		_layers[key] = layer
	_world = Node2D.new()
	_world.name = "World"
	_crop.add_child(_world)
	_pip_host = Node2D.new()
	_pip_host.name = "PipHost"
	_pip_host.z_index = Z_PIP
	_crop.add_child(_pip_host)
	_ring = Ring.new()
	_ring.name = "MagnetRing"
	_ring.radius = _reach_for(level)
	_pip_host.add_child(_ring)
	_fx_root = Node2D.new()
	_fx_root.name = "PickupFx"
	_fx_root.z_index = Z_FX
	_crop.add_child(_fx_root)
	_pieces_root = Node2D.new()
	_pieces_root.name = "Pieces"
	_pieces_root.z_index = Z_PIECES
	_crop.add_child(_pieces_root)
	_hud = Node2D.new()
	_hud.name = "RunHud"
	_hud.z_index = Z_HUD
	_crop.add_child(_hud)
	_chip_coin = HudChip.new()
	_chip_coin.name = "CoinChip"
	_chip_coin.setup(UiRun.STICKER_COIN, _icon_coin)
	_chip_coin.position = _chip_pos(true)
	_hud.add_child(_chip_coin)
	_chip_seed = HudChip.new()
	_chip_seed.name = "SeedChip"
	_chip_seed.setup(UiRun.STICKER_SEED, _icon_seed)
	_chip_seed.position = _chip_pos(false)
	_hud.add_child(_chip_seed)
	return JOB_DONE


func _chip_pos(coin: bool) -> Vector2:
	var seed_x := CROP.x - HUD_RIGHT - HUD_CHIP.x
	return Vector2(seed_x - HUD_GAP - HUD_CHIP.x if coin else seed_x, HUD_TOP)


func _chip_center(coin: bool) -> Vector2:
	return _chip_pos(coin) + HUD_CHIP * 0.5


## Vizuali pickupa na stazi (jedan po pozivu).
func _job_picks() -> int:
	if _pick_i >= _picks.size():
		return JOB_DONE
	var p := _picks[_pick_i]
	if p.node == null:
		var n: Node2D
		if p.coin:
			var cv := CoinVis.new()
			cv.build(_idle, p.ph)
			n = cv
		else:
			var sv := SeedVis.new()
			sv.build(_idle, p.type_id, p.rarity, p.ph)
			sv.z_index = Z_SEED
			n = sv
		n.position = Vector2(p.x, PIP_Y - SPEED * p.ta)
		n.visible = false
		p.shown = false
		_world.add_child(n)
		p.node = n
	_pick_i += 1
	return JOB_DONE if _pick_i >= _picks.size() else JOB_MORE


## Bazeni dodira i komada: veličina = najviše istovremenih na bilo kom nivou.
func _job_pools() -> int:
	var need_fx := 1
	var need_pc := 1
	for r in _runs:
		need_fx = maxi(need_fx, r.fx_slots)
		need_pc = maxi(need_pc, r.piece_slots)
	if _fx.size() < need_fx:
		var s := FxSlot.new()
		s.setup(FX_SPRITES)
		_fx_root.add_child(s)
		_fx.append(s)
		return JOB_MORE
	while _pieces.size() < need_pc:
		var sp := Sprite2D.new()
		sp.visible = false
		_pieces_root.add_child(sp)
		_pieces.append(sp)
		_piece_tex.append(null)
	return JOB_DONE


func _job_pip_atlas() -> int:
	if _pip_key.is_empty():
		_pip_key = UiPip.equipped_skin_key()
	return JOB_DONE if UiPip.atlas_ready(_pip_key) else JOB_WAIT


## Pip u stazi (PipVisual: pogled odozgo, 150 px, galop) — gradnja riga je jedan komad.
func _job_pip() -> int:
	_pip = RunPip.new()
	_pip.name = "Pip"
	_pip.view = "top"
	_pip.skin = _pip_key
	_pip.follow_equipped = false
	_pip.box_px = 150.0
	# Tih pregled (B1 A): `still` gasi Sfx iz klipova (emit_event), sfx_budget 0 isto.
	_pip.still = true
	_pip.sfx_budget = 0
	# Rig se gradi u UiPip._ready (pozornica je u stablu dok se priprema: sheet / kartica).
	_pip_host.add_child(_pip)
	return JOB_DONE


func _job_clips() -> int:
	if _pip == null or _pip.body == null:
		# Van stabla (alat): rig nastaje kad pozornica uđe u stablo; klipove sredi prvi _render.
		_pip_setup_pending = true
		return JOB_DONE
	if _clip_i < PIP_CLIPS.size():
		_pip.ensure(PIP_CLIPS[_clip_i])
		_clip_i += 1
		return JOB_MORE
	_setup_pip_players()
	return JOB_DONE


func _setup_pip_players() -> void:
	_pip_setup_pending = false
	for id in PIP_CLIPS:
		_pip.ensure(id)
	# Seek odmah primijeni i ključeve metoda (set_frame): poza je gotova prije crtanja.
	for p: AnimationPlayer in [_pip.body, _pip.overlay]:
		p.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	if _pip.body.has_animation("run_gallop"):
		_pip.body.assigned_animation = "run_gallop"
		_gallop_len = maxf(0.01, _pip.body.get_animation("run_gallop").length)
	_ov_cur = ""


# --- crtanje staze (jednom) ---


func _kit_col(key: String, fallback: Color) -> Color:
	return UiSeasons.col(str(_kit[key])) if _kit.has(key) else fallback


func _paint_ground(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, CROP), _kit_col("ground", UiRun.GROUND), true)


func _paint_mesh(ci: CanvasItem, mesh: Dictionary) -> void:
	if mesh.is_empty() or (mesh["pts"] as PackedVector2Array).is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), mesh["idx"], mesh["pts"], mesh["cols"])


func _paint_far(ci: CanvasItem) -> void:
	_paint_mesh(ci, _far_mesh)


func _paint_near(ci: CanvasItem) -> void:
	_paint_mesh(ci, _near_mesh)


func _paint_lanes(ci: CanvasItem) -> void:
	var lane := _kit_col("lane", UiRun.LANE)
	var w := float(UiRun.LANE_WIDTH)
	for i in 3:
		ci.draw_rect(Rect2(_lane_x(i) - w * 0.5, 0.0, w, CROP.y), lane, true)


func _paint_lane_tiles(ci: CanvasItem) -> void:
	if _lane_mesh.is_empty() or (_lane_mesh["pts"] as PackedVector2Array).is_empty():
		return
	var w := float(UiRun.LANE_WIDTH)
	var rid := ci.get_canvas_item()
	for i in 3:
		ci.draw_set_transform(Vector2(_lane_x(i) - w * 0.5, 0.0), 0.0, Vector2.ONE)
		RenderingServer.canvas_item_add_triangle_array(rid, _lane_mesh["idx"], _lane_mesh["pts"], _lane_mesh["cols"])
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Rubovi staza i isprekidani šavovi (u igri stoje, ne skroluju se — LaneBackground._paint_edges).
func _paint_edges(ci: CanvasItem) -> void:
	var edge := _kit_col("laneEdge", UiRun.LANE_EDGE)
	var w := float(UiRun.LANE_WIDTH)
	var e := float(LANE_BG._LANE_EDGE)
	for i in 3:
		var left := _lane_x(i) - w * 0.5
		ci.draw_rect(Rect2(left, 0.0, e, CROP.y), edge, true)
		ci.draw_rect(Rect2(left + w - e, 0.0, e, CROP.y), edge, true)
	var seam := _kit_col("seam", UiRun.LANE_SEAM)
	var sw := float(LANE_BG._SEAM_W)
	for x: float in [405.0, 675.0]:
		var y := 0.0
		while y < CROP.y:
			ci.draw_rect(Rect2(x - sw * 0.5, y, sw, minf(float(LANE_BG._SEAM_ON), CROP.y - y)), seam, true)
			y += float(LANE_BG._SEAM_ON) + float(LANE_BG._SEAM_OFF)


func _scroll_layers(scroll: float) -> void:
	if _kit.is_empty():
		return
	_set_layer(_layers["Far"], _far_mesh, scroll * float((_kit.get("far", {}) as Dictionary).get("speed", 0.35)))
	_set_layer(_layers["Near"], _near_mesh, scroll * float((_kit.get("near", {}) as Dictionary).get("speed", 1.0)))
	_set_layer(_layers["LaneTiles"], _lane_mesh, scroll)


func _set_layer(layer: Node2D, mesh: Dictionary, scroll: float) -> void:
	if mesh.is_empty():
		return
	layer.position.y = fposmod(scroll, float(mesh.get("period", 480.0)))


# --- poza u trenutku t ---


func _pose_pip(t: float) -> void:
	if _pip == null or _pip.body == null:
		return
	if _pip_setup_pending:
		_setup_pip_players()
	var e := _run_end()
	var g := 0.0 if e >= 0.0 and t > e else fposmod(t * GALLOP_K, _gallop_len)
	_pip.body.seek(g, true)
	var want := ""
	var lt := 0.0
	var clip_s := 0.0
	var idx := -1
	for i in _run.ov_t.size():
		if _run.ov_t[i] <= t:
			idx = i
		else:
			break
	if idx >= 0 and t - _run.ov_t[idx] < _run.ov_len[idx]:
		want = _run.ov_id[idx]
		lt = t - _run.ov_t[idx]
		clip_s = _run.ov_len[idx]
	var ov := _pip.overlay
	if want != _ov_cur:
		# Prethodni klip do kraja (odmor), pa novi od svog trenutka — kao zamjena overlaya u igri.
		if not _ov_cur.is_empty() and ov.has_animation(_ov_cur):
			ov.seek(_ov_len, true)
		_ov_cur = ""
		if not want.is_empty() and ov.has_animation(want):
			ov.assigned_animation = want
			_ov_cur = want
			_ov_len = clip_s
	if not _ov_cur.is_empty():
		ov.seek(minf(lt, _ov_len), true)


## Let i dodir svakog aktivnog pickupa; vraća trzaj kruga (0 … 1).
func _pose_fx(t: float, px: float) -> float:
	var pip := Vector2(px, PIP_Y)
	var pull := 0.0
	var used := PackedByteArray()
	used.resize(_fx.size())
	for tch in _run.touches:
		if t < tch.tc or t >= tch.t_end:
			continue
		var slot := _fx[tch.slot % _fx.size()]
		used[tch.slot % _fx.size()] = 1
		if t < tch.te:
			var el := t - tch.tc
			if el < _ring_pull_sec:
				pull = maxf(pull, 1.0 - el / _ring_pull_sec)
			_pose_flight(slot, tch, el, pip)
		else:
			_pose_event(slot, tch, t - tch.te, pip)
	for i in _fx.size():
		if used[i] == 0:
			_fx[i].finish(0)
	return pull


## PickupFx._update_flight: luk do tačke C (quad in), skala → 0,85, prati Pipa.
func _pose_flight(slot: FxSlot, tch: Touch, el: float, pip: Vector2) -> void:
	var u := clampf(el / tch.tf, 0.0, 1.0)
	u *= u
	var dv := _anchor_c - tch.s0
	var dd := maxf(dv.length(), 1.0)
	var n := Vector2(-dv.y, dv.x) * (tch.side / dd)
	var p := pip + tch.s0 + dv * u + n * (_fly_arc * dd * sin(PI * u))
	var sc := lerpf(1.0, _fly_end, u)
	if tch.coin:
		slot.put(0, _tex_coin, false)
		slot.spr[0].transform = Transform2D(0.0, Vector2(sc, sc), 0.0, p)
		slot.finish(1)
		return
	slot.put(0, _tex_soil, false)
	slot.spr[0].transform = Transform2D(0.0, Vector2(sc, sc), 0.0, p + Vector2(0.0, 18.0 * sc))
	var b := slot.put(1, tch.sapling, true)
	slot.spr[1].transform = Transform2D(deg_to_rad(-8.0 * sin(PI * u)), Vector2(sc, sc) * b, 0.0, p + Vector2(0.0, 20.0 * sc))
	slot.finish(2)


## PickupFx._update: sprite-ovi događaja s ključevima x / y / s / sx / sy / r / a, sidra C i B prate Pipa.
func _pose_event(slot: FxSlot, tch: Touch, e: float, pip: Vector2) -> void:
	var n := 0
	for sp in tch.ev.sprites:
		if e < sp.t0 or e > sp.t1 or n >= FX_SPRITES:
			continue
		var kind := sp.kind
		var tex := sp.tex
		if not sp.frame_t.is_empty():
			var fi := 0
			for f in sp.frame_t.size():
				if e >= sp.frame_t[f]:
					fi = f
			kind = sp.frame_kind[fi]
			tex = sp.frame_tex[fi]
		if kind == PickupArt.KIND_SAPLING:
			tex = tch.sapling
		elif kind == PickupArt.KIND_BLOOM:
			tex = tch.bloom
		var base := slot.put(n, tex, kind != PickupArt.KIND_ATLAS)
		var tr := sp.tracks
		var s := PickupArt.eval_track(tr[PickupArt.T_S], e, 1.0) * base
		var at := pip + (_anchor_b if sp.at_b else _anchor_c) + Vector2(
			PickupArt.eval_track(tr[PickupArt.T_X], e, 0.0), PickupArt.eval_track(tr[PickupArt.T_Y], e, 0.0))
		var node := slot.spr[n]
		node.transform = Transform2D(
			deg_to_rad(PickupArt.eval_track(tr[PickupArt.T_R], e, 0.0)),
			Vector2(s * PickupArt.eval_track(tr[PickupArt.T_SX], e, 1.0), s * PickupArt.eval_track(tr[PickupArt.T_SY], e, 1.0)),
			0.0, at)
		node.modulate = Color(sp.tint.r, sp.tint.g, sp.tint.b, clampf(PickupArt.eval_track(tr[PickupArt.T_A], e, 1.0), 0.0, 1.0))
		n += 1
	slot.finish(n)


## Pickupi na stazi: vidljivi dok ih Pip ne uzme i dok su u isječku; njihanje samo vidljivih.
func _pose_picks(t: float, scroll: float) -> void:
	var tcs := _run.tc
	for i in _picks.size():
		var p := _picks[i]
		if p.node == null:
			continue
		var tc := tcs[i] if i < tcs.size() else -1.0
		var y := PIP_Y - SPEED * p.ta + scroll
		var on := (tc < 0.0 or t < tc) and y > -DRAW_MARGIN and y < CROP.y + DRAW_MARGIN
		if on != p.shown:
			p.shown = on
			p.node.visible = on
		if on:
			if p.coin:
				(p.node as CoinVis).pose(t)
			else:
				(p.node as SeedVis).pose(t)


## Komadi lete iz tačke C − 40 (prati Pipa) ravno u čip, sine in, skala 1 → 0,7 (run.js).
func _pose_pieces(t: float, px: float) -> void:
	var used := PackedByteArray()
	used.resize(_pieces.size())
	var from := Vector2(px, PIP_Y) + _anchor_c - Vector2(0.0, BURST_LIFT)
	var fly := ScatterBurst.FLY_TIME
	for i in _run.pc_t.size():
		var u := (t - _run.pc_t[i]) / fly
		if u < 0.0 or u >= 1.0:
			continue
		var si := _run.pc_slot[i] % _pieces.size()
		used[si] = 1
		var s := _pieces[si]
		var tex := _run.pc_tex[i]
		if _piece_tex[si] != tex:
			_piece_tex[si] = tex
			s.texture = tex
		# ScatterBurst._arc: sine in, luk gore FLY_ARC · (udaljenost / 900), skala → END_SCALE.
		var e := 1.0 - cos(u * PI * 0.5)
		var to := _chip_center(_run.pc_coin[i] == 1)
		var p := from.lerp(to, e)
		p.y -= sin(e * PI) * ScatterBurst.FLY_ARC * clampf(from.distance_to(to) / 900.0, 0.35, 1.0)
		s.transform = Transform2D(0.0, Vector2.ONE * lerpf(1.0, ScatterBurst.END_SCALE, e) * _run.pc_base[i], 0.0, p)
		s.visible = true
	for i in _pieces.size():
		if used[i] == 0 and _pieces[i].visible:
			_pieces[i].visible = false


func _pose_hud(t: float) -> void:
	_hud.visible = not vignette_mode
	if vignette_mode:
		return
	var bumps := not is_rm_active()
	_pose_chip(_chip_coin, _run.coin_arr, _run.coin_bump, t, bumps)
	_pose_chip(_chip_seed, _run.seed_arr, _run.seed_bump, t, bumps)


## Broj = komadi koji su stigli do t; odskok zadnjeg (1 → bump za 0,06 s, nazad za 0,14 s).
func _pose_chip(chip: HudChip, arr: PackedFloat32Array, bump: PackedFloat32Array, t: float, bumps: bool) -> void:
	var n := 0
	var s := 1.0
	for i in arr.size():
		var a := arr[i]
		if a > t:
			break
		n += 1
		var l := t - a
		if bumps and l < BUMP_UP + BUMP_DOWN:
			var b := bump[i]
			s = lerpf(1.0, b, _quad_out(l / BUMP_UP)) if l < BUMP_UP else lerpf(b, 1.0, _back_out((l - BUMP_UP) / BUMP_DOWN))
	chip.set_count(n)
	if not is_equal_approx(chip.scale.x, s):
		chip.scale = Vector2(s, s)


static func _quad_out(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


static func _back_out(u: float) -> float:
	var x := clampf(u, 0.0, 1.0) - 1.0
	return 1.0 + 2.70158 * x * x * x + 1.70158 * x * x


static func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / maxf(1e-6, b - a), 0.0, 1.0)


## Format iz UiBoosts (npr. S_TWIN_COUNT) razbijen na dijelove: brojevi (%d) masno, ostalo obično —
## [[tekst, masno], …]. Tekst ostaje iz tokena, samo težina se mijenja.
static func fmt_runs(fmt: String, values: Array) -> Array:
	var out: Array = []
	var buf := ""
	var vi := 0
	var i := 0
	while i < fmt.length():
		var c := fmt[i]
		if c == "%" and i + 1 < fmt.length() and (fmt[i + 1] == "d" or fmt[i + 1] == "s"):
			var v := str(values[vi]) if vi < values.size() else ""
			vi += 1
			if fmt[i + 1] == "d":
				if not buf.is_empty():
					out.append([buf, false])
					buf = ""
				out.append([v, true])
			else:
				buf += v
			i += 2
			continue
		buf += c
		i += 1
	if not buf.is_empty():
		out.append([buf, false])
	return out
