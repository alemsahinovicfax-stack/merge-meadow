extends Node2D

## Lane runner. Mechanics (lanes, swipe, spawn, magnet, 50/100 loot) stay as in §2.
## Visuals: design_handoff_run direction A.
## Kolizije (FIX-TEL-2 2026-11-12, „glava pređe preko predmeta"): Pip 56 × 92 od vrha glave
## (y −64) do starog donjeg ruba (+28); prepreka 64 × 92 produžena samo prema Pipu (y −32…+60);
## coin r 36 (kao crtež). Zadnji rubovi su isti kao prije — predmet koji je prošao ne kažnjava duže.
## HUD: design_handoff_run_hud_v2 — jedan red (Level · coin · seed · pauza), traka napretka
## lijevo i nagradni grm na šavu staza.
## Balans ciklus 1 (2026-10-21): brzina raste po levelu (speed_ramp), prepreke mogu doći u
## paru (dvije staze, jedna slobodna), sjeme se bira po rijetkosti (RunBalance); Endless nema
## tajmer — stepenica („Pace") svakih RunLevelLibrary.ENDLESS_TIER_SEC s, plijen ostaje cijeli.
## Izgled težine (design_handoff_leveli_endless, 2026-10-22): pločica pojasa u LevelChipu, najava
## levela, nalet na svaku stepenicu brzine, par = jedan predmet preko dvije staze, cilj na kraju
## levela; Endless čip (sat · Pace · Best), pilula nove stepenice, novi rekord, pauza „all yours".

## Build 23 (B9): „New seed!" — vrsta još nije u Journalu (pita se prije upisa pickupa).
const RunNewsScript := preload("res://scripts/run/run_news.gd")
## Build 23 (B15): Endless ciljevi 1:00–5:00 — poruka u feedu kad sat pređe cilj (coini na kraju runa).
const EndlessGoalsScript := preload("res://scripts/economy/endless_goals.gd")
## Build 24 (docs/06-production/build-24/run.md): zlatni grm, niz grmova, „Close!" i niz korpe —
## pravila (RunBonus, bez scene) i efekti (RunBonusFx u FlyLayeru).
const RunBonusScript := preload("res://scripts/run/run_bonus.gd")
const RunBonusFxScript := preload("res://scripts/run/run_bonus_fx.gd")
## Zlatni grm se stvori ovoliko sekundi iznad ekrana; dok ne izađe ispod headera, iskra najavljuje šav.
const GOLDEN_HERALD_SEC := 1.0
const GOLDEN_HERALD_BELOW := 52.0
## Grm je promašen kad mu centar prođe ovoliko ispod Pipa (px × UI skala), nepokupljen.
const BUSH_MISS_PAST := 110.0
## „Close!": ton poteza viši od običnog.
const CLOSE_SFX_PITCH := 1.3

const BASE_SCROLL_SPEED := 400.0
const SPAWN_INTERVAL := 1.2
const SPAWN_CHANCE := 0.7
const OBSTACLE_CHANCE := 0.25
const PICKUP_SEED_CHANCE := 0.30
## Linija spawna (pickup, prepreka, grm) iznad ekrana.
const SPAWN_Y := -80.0
## Tok prepreka (ciklus 1b, levels.json obstacle_rate_mult): razmak redova najmanje toliko px / s
## (dvije promjene staze stanu i na 900+ px/s), slučajno 0,6–1,4 × prosjeka.
const MIN_ROW_GAP_PX := 366.0
const MIN_ROW_GAP_SEC := 0.35
const ROW_GAP_JITTER := Vector2(0.6, 1.4)
## Build 21 (10h T3): mirni početak prvog runa — prvi red prepreka ne prije ovoga (s; lekcija
## „Swipe to move" na 0,6 s zaustavi svijet dok igrač ne proba obje strane) i prvi redovi bez parova.
const CALM_FIRST_ROW_SEC := 8.0
const CALM_SINGLE_ROWS := 3
## Prvi run: jedno sjeme (clover) sigurno izađe u slobodnoj stazi na ovoj sekundi (stari Practice 1).
const GUARANTEED_SEED_SEC := 30.0
## Pickup i prepreka se ne stvaraju jedno na drugom u istoj stazi (±px po y).
const CLEAR_PX := 170.0
## Tutorial runovi (bez levela) — level i Endless nose svoj speed_ramp.
const RAMP_STEP := 0.05
const RAMP_EVERY := RunBalance.RAMP_EVERY
## Build 21 (10k) nastavak poslije Revive: Pip ustane, odbrojavanje 3 → 2 → 1 (staza stoji), pa staza
## ubrzava od REVIVE_K0 × brzine pri padu do pune brzine za REVIVE_WARM_SEC (eksponencijalno,
## k = K0^(1 − t/T)). Dok traje ubrzanje, ne stvaraju se prepreke (sigurna zona; plijen ide normalno).
## Vrijeme runa (elapsed) teče × k — staza pređe tačno onoliko puta koliko vrijeme kaže, pa cilj
## levela (remaining_distance) i Endless rekord ostaju tačni (spori sekundi se ne broje kao puni).
const REVIVE_WARM_SEC := 2.5
const REVIVE_K0 := 0.4
## Build 22 (izmjena 15): Revive vraća gornji dio staze na isto mjesto; donji (od pola ekrana) je
## prazan. Granica ide više kad bi predmet uz brzinu pri padu i ubrzanje stigao do Pipa za manje od
## REVIVE_MIN_REACH_SEC (od kraja odbrojavanja). REVIVE_REACH_PAD: sudarne zone (prepreka 92,
## Pip) i nalet (GUST_JOLT_PX), base px.
const REVIVE_KEEP_RATIO := 0.5
const REVIVE_MIN_REACH_SEC := 1.0
const REVIVE_REACH_PAD := 120.0
## Najveći korak sata odbrojavanja (prvi frejm poslije učitavanja scene zna biti dug).
const COUNTDOWN_MAX_STEP := 0.1

const _STATE_RUNNING := 0
## Build 22: tap ispod HUD-a — ovoliko px razmaka od dna čipova / pauze (prst je širok).
const TAP_HUD_PAD := 40.0
## Run tap: tap za vrijeme lekcije kretanja ne pomjera Pipa na kartici lekcije i ovoliko oko nje (Skip).
const TAP_CARD_PAD := 16.0
## Run tap: lekcije kretanja spominju tap samo kad je uključen (Settings → Tap to move, default uključen).
const GUIDE_MOVE_TEXT := "Swipe left or right to change lanes. Try both ways!"
const GUIDE_MOVE_TAP_TEXT := "Swipe left or right to change lanes, or tap either side. Try both ways!"
const GUIDE_DODGE_TEXT := "Logs and hay end the run. Swipe to a free lane."
const GUIDE_DODGE_TAP_TEXT := "Logs and hay end the run. Swipe or tap to a free lane."
const _STATE_ENDED := 1
const _STATE_PAUSED := 2
## Poslije „Keep running": meni je zatvoren, ide 3 → 2 → 1, staza još stoji.
const _STATE_COUNTDOWN := 3
## FIX-TEL-6e: lekcija vodiča čeka potez igrača (swipe, izbjegni prepreku) — svijet stoji,
## Pip se pomjera po stazama.
const _STATE_GUIDE := 4
## Pojas ispred Pipa u kojem se pokaže lekcija za coin / sjeme / grm / prepreku (px iznad stopala).
const GUIDE_AHEAD := Vector2(260.0, 720.0)

const SAFE_AREA := preload("res://scripts/ui/safe_area_helper.gd")
const LANE_SFX_PITCH_RIGHT := 1.06
const LANE_SFX_PITCH_LEFT := 0.94
const TOKEN_SCRIPT := preload("res://scripts/run/run_token.gd")
const RING_SCRIPT := preload("res://scripts/run/run_ring_fx.gd")

@onready var background: Sprite2D = $Background
## Build 24 (kozmetika 3): ukras pored staze (slot Trail), između Background i World.
@onready var trail_decor: RunTrailDecor = $TrailDecor
@onready var top_hud: Control = $HUD/TopHud
@onready var level_chip: PanelContainer = $HUD/TopHud/LevelChip
@onready var flag_icon: TextureRect = $HUD/TopHud/LevelChip/Row/FlagIcon
@onready var mode_label: Label = $HUD/TopHud/LevelChip/Row/ModeLabel
@onready var pause_button: Control = $HUD/TopHud/PauseButton
@onready var coin_chip: PanelContainer = $HUD/TopHud/CoinChip
@onready var seed_chip: PanelContainer = $HUD/TopHud/SeedChip
@onready var coin_counter_label: Label = $HUD/TopHud/CoinChip/Row/CoinLabel
@onready var seed_counter_label: Label = $HUD/TopHud/SeedChip/Row/SeedLabel
@onready var coin_hud_icon: TextureRect = $HUD/TopHud/CoinChip/Row/CoinIcon
@onready var seed_hud_icon: TextureRect = $HUD/TopHud/SeedChip/Row/SeedIcon
@onready var pickup_feed: Control = $HUD/TopHud/PickupFeed
@onready var fail_flash: ColorRect = $HUD/FailFlash
@onready var fly_layer: Node2D = $HUD/FlyLayer
@onready var world: Node2D = $World
@onready var player: Area2D = $Player

var _coin_scene: PackedScene = preload("res://scenes/run/coin.tscn")
var _seed_scene: PackedScene = preload("res://scenes/run/seed_pickup.tscn")
var _obstacle_scene: PackedScene = preload("res://scenes/run/obstacle.tscn")

var _state: int = _STATE_RUNNING
var _world_ready: bool = false
var lane_x_positions: Array[float] = []
var scroll_speed: float = BASE_SCROLL_SPEED
var elapsed: float = 0.0
var coin_count: int = 0
var seeds_by_type: Dictionary = {}
## Koliko je pokupljenih sjemenki bilo dvostruko (Twin Seeds) — pečat na kraju runa.
var twin_count: int = 0
## Pickupi u letu do čipa (design_handoff_run_pickups): broj na čipu raste tek kad pilula stigne.
var _pending_coins: int = 0
var _pending_seeds: int = 0
var _pickup_fx: PickupFx
var _pip_pick_prio: int = -1
var _pip_pick_until: float = 0.0
var spawn_timer: float = 0.0
var _spawn_interval: float = SPAWN_INTERVAL
var _spawn_chance: float = SPAWN_CHANCE
var _obstacle_chance: float = OBSTACLE_CHANCE
var _pickup_seed_chance: float = PICKUP_SEED_CHANCE
var _scroll_speed_base: float = BASE_SCROLL_SPEED
## Trajanje ovog runa (s), iz configa levela na startu (_apply_run_level_config); Endless = INF.
var _run_duration: float = INF
var _speed_ramp: float = RAMP_STEP
var _pair_chance: float = 0.0
var _rare2: float = RunBalance.BASE_RARE2
var _rare3: float = RunBalance.BASE_RARE3
var _obstacle_rate_mult: float = 1.0
## Build 24: blaža kriva / Second wind — množi samo tok prepreka (1 = kao tabela).
var _obstacle_scale: float = 1.0
var _obstacle_wait: float = 0.0
## Endless: stepenica koja je primijenjena (-1 = još nije) i sekunda prikazana u čipu.
var _endless_tier: int = -1
var _clock_shown: int = -1
## Telemetrija runa (RunTelemetry, samo debug build): šta je izašlo na stazu i šta je Pip uzeo.
var _tele: Dictionary = {}
var _end_reason: String = "finish"
## Build 21 (10h T3): redova prepreka u ovom runu (prvi run: prva CALM_SINGLE_ROWS bez parova).
var _rows_spawned: int = 0
## Prvi run: zagarantovano sjeme (kao stari Practice 1) već izašlo.
var _guaranteed_seed_done: bool = false
var _next_obstacle_stump: bool = false
## Build 21 (10k): sekunde ubrzanja poslije Revive (< 0 = nema ubrzanja).
var _revive_warm_t: float = -1.0
## Puna brzina (bez ubrzanja) u ovom frejmu — testovi i pređeni put.
var _full_speed: float = 0.0

## Pop-upovi runa (design_handoff_popups): R1 oblačić, R3 pauza, R4 banner. Svi žive u
## `_popup_root` (px baze 1080, skaliran na ekran) iznad HUD-a.
var _popup_root: Control
## FIX-TEL-6a: zadnja staza za zvuk poteza (desno = viši ton, lijevo = niži).
var _sfx_lane: int = 1
## FIX-TEL-6e: smjerovi koje je igrač probao u lekciji run_swipe; prepreka iz lekcije run_obstacle.
var _guide_dirs: Dictionary = {}
var _guide_obstacle: Node2D = null
var pause_overlay: PopupModal
var keep_button: PopupButton
var quit_button: PopupButton
## Build 22 (izmjena 2): pauza → zvuk.
var sound_button: PopupButton
var _sound_screen: SettingsScreen
## Q-05: pauza na gubitak fokusa (zavjesa, poziv). Samo telefon — prozor van ekrana (smokeovi) nikad nema fokus.
var pause_on_focus_out: bool = OS.has_feature("mobile")
var finish_banner: RunBanner
var resume_countdown: RunResumeCountdown
var _banner_shown_at: float = -1.0

## Run HUD v2: traka napretka (sakrivena u Endlessu) i nagradni grm.
var progress_rail: RunProgressRail
var bush_fx: RunBushFx
var scatter_fx: ScatterBurst
var _mode_shown: String = ""
var _bush: RewardBush
var _next_bush_at: float = UiRun.BUSH_FIRST_AFTER
var bushes_spawned: int = 0
var bushes_collected: int = 0

## Leveli + Endless (design_handoff_leveli_endless).
var band_tag: TextureRect
var level_intro: RunLevelIntro
var gust_fx: RunGustFx
var endless_chip: RunEndlessChip
var endless_fx: RunEndlessFx
var finish_gate: RunFinishGate
var _gate_tried: bool = false
var _gust_step: int = 0
## Level u čipu = level sa starta runa (finish_run ga pomjeri na sljedeći prije kraja animacije).
var _level_shown: int = 1
var _best_at_start: float = 0.0
var _new_best_shown: bool = false
## Build 23 (B9): nove vrste pokupljene u ovom runu čija poruka još nije iskočila (vrsta → true).
var _new_seed_types: Dictionary = {}
## Build 23 (B15): ciljevi sezone pređeni prije ovog runa ili već javljeni; sljedeći cilj (s).
var _goals_done: Array = []
var _next_goal_sec: float = INF
## Build 24: stanje bonusa runa (Revive ga nosi kroz GameState.carry_run_bonus) i efekti.
var bonus_fx: RunBonusFxScript
var golden_plan: RunBonusScript.GoldenPlan = RunBonusScript.GoldenPlan.new()
var bush_combo: RunBonusScript.BushCombo = RunBonusScript.BushCombo.new()
var near_miss: RunBonusScript.NearMiss = RunBonusScript.NearMiss.new()
var basket_streak: RunBonusScript.BasketStreak = RunBonusScript.BasketStreak.new()
## Vrsta iz korpe koja djeluje u ovom runu („" = nema) — pita se jednom, na startu.
var _basket_type: String = ""
## Grm čiji je promašaj već upisan (instance id; niz se prekida jednom).
var _bush_judged: int = 0
## „Close!": sat runa u stvarnim sekundama (bez Revive usporenja, stoji u pauzi), prepreke iz
## napuštene staze koje se prate od zadnjeg poteza, i potvrda u sljedećem frejmu.
var _bonus_t: float = 0.0
var _close_watch: Array[Node2D] = []
var _close_until: float = -1.0
var _close_pending: bool = false
## Koliko je centar prepreke iznad Pipa kad joj kutija sudara dotakne Pipovu (iz kutija; −1 = nije izračunato).
var _close_dy: float = -1.0


## FIX-TEL-6a: mekan „fwip" na svaki potez; smjer se čuje po visini tona.
func _on_lane_changed(lane: int) -> void:
	Sfx.play("lane", -1, LANE_SFX_PITCH_RIGHT if lane > _sfx_lane else LANE_SFX_PITCH_LEFT)
	if _state == _STATE_GUIDE:
		_guide_dirs["right" if lane > _sfx_lane else "left"] = true
	if _state == _STATE_RUNNING:
		_watch_close(_sfx_lane)
	_sfx_lane = lane


func _ready() -> void:
	# D4 / D2 (LowRamMode): telefon s ≤ 3 GB RAM-a ne nosi u run atlase pregleda iz Shopa (hub je
	# već obrisan; ostaje nošeni skin i skinovi živih Pipova).
	if LowRamMode.on():
		UiPip.release_unused_atlases()
	Sfx.music_level("run")
	player.hit_obstacle.connect(_on_player_hit_obstacle)
	player.lane_changed.connect(_on_lane_changed)
	player.tap_gate = _tap_allowed
	pause_button.clicked.connect(_on_pause_pressed)
	add_to_group(UiSettings.LEFT_HANDED_GROUP)
	_build_popups()
	keep_button.clicked.connect(_on_keep_running)
	quit_button.clicked.connect(_on_quit_to_camp)
	_build_hud_v2()
	_apply_hud_styles()
	_setup_pickup_hud_icons()
	_setup_pickup_fx()
	pause_overlay.close(false)
	fail_flash.visible = false
	finish_banner.visible = false
	await _wait_for_viewport()
	_setup_world()
	# Trail v2: svi uključeni ukrasi, filter sezone runa, redoslijed iz vreće (RunTrailDecor).
	trail_decor.setup(GameState.get_enabled_trail_ids(), -1, GameState.active_season_id)
	if GameState.resume_pending:
		_resume_run()
	else:
		GameState.begin_fresh_run()
		start_run()


func _wait_for_viewport() -> void:
	while get_viewport_rect().size.y < 100.0:
		await get_tree().process_frame


func _setup_world() -> void:
	_calculate_lanes()
	_layout_hud()
	_setup_safe_area()
	_place_player_y()
	_world_ready = true
	if not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	if not _world_ready:
		return
	_calculate_lanes()
	_layout_hud()
	_setup_safe_area()
	_place_player_y()


func _place_player_y() -> void:
	var view := _viewport_size()
	var bottom := SAFE_AREA.get_insets(get_viewport()).z
	# 0.82 of 1920 with no inset is unchanged. A gesture bar lifts the bunny off it.
	var y := view.y * UiRun.PLAYER_Y_RATIO
	var floor_y := view.y - bottom - 96.0
	player.position.y = minf(y, floor_y)


func _setup_safe_area() -> void:
	if top_hud == null:
		return
	var inset := SAFE_AREA.get_insets(get_viewport()).x
	var extra := maxf(0.0, inset - float(UiRun.SAFE_TOP))
	top_hud.offset_top = extra
	top_hud.offset_bottom = extra


func _setup_pickup_hud_icons() -> void:
	_set_icon(coin_hud_icon, UiAssets.get_chrome_icon("icon_coin"))
	_set_icon(seed_hud_icon, UiAssets.get_chrome_icon("icon_seed"))
	if ResourceLoader.exists(RunProgressRail.FLAG_TEX):
		_set_icon(flag_icon, load(RunProgressRail.FLAG_TEX) as Texture2D)


## Traka napretka ide iza čipova u TopHud (pomjera se sa safe area); burst grma u FlyLayer.
func _build_hud_v2() -> void:
	progress_rail = RunProgressRail.new()
	top_hud.add_child(progress_rail)
	top_hud.move_child(progress_rail, 0)
	bush_fx = RunBushFx.new()
	fly_layer.add_child(bush_fx)
	# FIX-TEL-8a: jedno rasipanje nagrade za novčić, sjeme i grm (bazen se grije u _setup_pickup_fx).
	scatter_fx = ScatterBurst.new()
	fly_layer.add_child(scatter_fx)
	bush_fx.bind_scatter(scatter_fx)
	bush_fx.reward_arrived.connect(_on_bush_reward_arrived)
	# Build 24: naljepnice, iskrice i najava iznad leta nagrade (bazen napravljen jednom).
	bonus_fx = RunBonusFxScript.new()
	fly_layer.add_child(bonus_fx)
	# A1: pločica pojasa iza „Level N" (40 h); B3: Endless čip umjesto reda u istom LevelChipu.
	band_tag = TextureRect.new()
	band_tag.name = "BandTag"
	band_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band_tag.visible = false
	_set_icon(band_tag, null)
	mode_label.get_parent().add_child(band_tag)
	endless_chip = RunEndlessChip.new()
	endless_chip.visible = false
	level_chip.add_child(endless_chip)
	# A3: nalet iznad svijeta i Pipa (ispod HUD-a).
	gust_fx = RunGustFx.new()
	add_child(gust_fx)
	move_child(gust_fx, player.get_index() + 1)
	gust_fx.setup(player.get_node_or_null("PipVisual") as Node2D, world)
	# A2 najava i B4/B5 Endless trenuci: px baze, ispod pauze.
	level_intro = RunLevelIntro.new()
	_popup_root.add_child(level_intro)
	_popup_root.move_child(level_intro, 0)
	endless_fx = RunEndlessFx.new()
	_popup_root.add_child(endless_fx)
	_popup_root.move_child(endless_fx, 1)


func _set_icon(rect: TextureRect, tex: Texture2D) -> void:
	if rect == null:
		return
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED


func start_run() -> void:
	_pip_play("run_start")
	Sfx.play("run_go")
	# #18: Brisk Endless kreće od sata 2:00 (težina, Pace, ciljevi i rekord idu po satu).
	elapsed = GameState.run_start_clock()
	coin_count = 0
	seeds_by_type = {}
	twin_count = 0
	_rows_spawned = 0
	_guaranteed_seed_done = false
	_next_obstacle_stump = false
	_next_bush_at = elapsed + UiRun.BUSH_FIRST_AFTER
	_start_run_bonus()
	await _reset_common()
	_play_level_intro()


## A2 · najava levela (samo level mode; replay levela 20 kaže „Replay").
func _play_level_intro() -> void:
	if level_intro == null or GameState.is_endless_mode():
		return
	var replay := GameState.season_level(GameState.active_season_id) > LevelPathDomain.LEVELS
	level_intro.play(GameState.run_level, replay, GameState.get_run_duration(), level_chip,
			GameState.is_second_wind_run())


func _resume_run() -> void:
	GameState.resume_pending = false
	elapsed = GameState.carry_elapsed
	# Sirovi brojevi (bez Loot Boosta) — boost se primijeni jednom, na kraju (2026-10-16).
	coin_count = GameState.carry_raw_coins
	seeds_by_type = GameState.carry_raw_seed_bag.duplicate()
	twin_count = GameState.carry_twins
	_rows_spawned = CALM_SINGLE_ROWS
	_guaranteed_seed_done = true
	_next_bush_at = elapsed + UiRun.BUSH_FIRST_AFTER
	_restore_run_bonus(GameState.carry_run_bonus)
	await _reset_common()
	restore_revive_world(GameState.revive_world)
	GameState.revive_world = []
	_begin_revive()


## Build 21 (10k): Pip ustane, staza stoji dok ide 3 → 2 → 1 (pauza radi i tu), pa ubrzanje.
## Ulaz je isključen do kraja odbrojavanja — prst koji je ostao na ekranu ne pomjera Pipa.
func _begin_revive() -> void:
	_revive_warm_t = 0.0
	_pip_play("revive_getup")
	player.set_input_enabled(false)
	_state = _STATE_COUNTDOWN
	resume_countdown.start()


## Build 21 (10k): faktor brzine staze (1 = puna brzina pri padu).
func revive_warm_factor() -> float:
	if _revive_warm_t < 0.0:
		return 1.0
	var u := clampf(_revive_warm_t / REVIVE_WARM_SEC, 0.0, 1.0)
	return pow(REVIVE_K0, 1.0 - u)


func is_revive_warming() -> bool:
	return _revive_warm_t >= 0.0


## Put staze (px) za prvih `sec` sekundi poslije odbrojavanja, uz ubrzanje k = K0^(1 − t/T).
static func revive_distance(speed: float, sec: float) -> float:
	var d := 0.0
	var steps := 120
	var dt := sec / float(steps)
	for i in steps:
		var u := clampf((float(i) + 0.5) * dt / REVIVE_WARM_SEC, 0.0, 1.0)
		d += speed * pow(REVIVE_K0, 1.0 - u) * dt
	return d


## Build 22: predmeti iznad ove y (manja y) ostaju poslije Revive. Pola ekrana, ili više ako bi
## predmet sa pola stigao do Pipa za < REVIVE_MIN_REACH_SEC.
func revive_keep_y(speed: float) -> float:
	var reach := revive_distance(speed, REVIVE_MIN_REACH_SEC) + REVIVE_REACH_PAD * _ui_scale()
	return minf(_viewport_size().y * REVIVE_KEEP_RATIO, player.position.y - reach)


## Build 22 (izmjena 15): šta je na stazi iznad granice — prepreke (izgled i par), coini, sjeme
## (vrsta), grm (nagrada i izgled). Pokupljeno, cilj levela i sve ispod granice se ne pamti.
func snapshot_revive_world() -> Array:
	var out: Array = []
	if world == null or player == null:
		return out
	var keep_y := revive_keep_y(_full_speed)
	for child in world.get_children():
		if child.is_queued_for_deletion() or not (child is Node2D):
			continue
		var at := (child as Node2D).position
		if at.y > keep_y:
			continue
		var e := {"x": at.x, "y": at.y}
		if child is RewardBush:
			var b := child as RewardBush
			if b.is_collected():
				continue
			e["k"] = "bush"
			e["seam"] = b.seam
			e["reward"] = b.reward_dict()
		elif child.is_in_group("obstacle"):
			e["k"] = "obstacle"
			e["kind"] = str(child.get("kind"))
			e["pair_kind"] = str(child.get("pair_kind"))
			e["pair_dx"] = float(child.get("pair_dx"))
			e["pair_flip"] = bool(child.get("pair_flip"))
		elif child.is_in_group("seed"):
			if bool(child.get("_collected")):
				continue
			e["k"] = "seed"
			e["type_id"] = str(child.get("type_id"))
			e["rarity"] = int(child.get("rarity"))
		elif child.is_in_group("coin"):
			if bool(child.get("_collected")):
				continue
			e["k"] = "coin"
		else:
			continue
		out.append(e)
	return out


## Vrati sačuvani gornji dio staze (poslije _reset_common, prije odbrojavanja). Ne broji se kao
## novi spawn (telemetrija ga je već izbrojala).
func restore_revive_world(items: Array) -> void:
	for e: Dictionary in items:
		var at := Vector2(float(e.get("x", 0.0)), float(e.get("y", 0.0)))
		match str(e.get("k", "")):
			"obstacle":
				var ob := _obstacle_scene.instantiate()
				ob.position = at
				ob.call("set_kind", str(e.get("kind", "stone")))
				ob.call("set_pair", str(e.get("pair_kind", "")), float(e.get("pair_dx", 0.0)), bool(e.get("pair_flip", false)))
				world.add_child(ob)
			"coin":
				var coin := _coin_scene.instantiate()
				coin.position = at
				coin.collected.connect(_on_coin_collected)
				world.add_child(coin)
			"seed":
				var seed := _seed_scene.instantiate()
				seed.position = at
				seed.call("setup", str(e.get("type_id", "clover")), int(e.get("rarity", 1)))
				seed.collected.connect(_on_seed_collected)
				world.add_child(seed)
			"bush":
				var bush := RewardBush.new().setup(int(e.get("seam", 0)), GameState.active_season_id, e.get("reward", {}))
				bush.name = "RewardBush"
				bush.position = at
				bush.collected.connect(_on_bush_collected)
				world.add_child(bush)
				_bush = bush


func full_speed() -> float:
	return _full_speed


func _reset_common() -> void:
	_revive_warm_t = -1.0
	_pending_coins = 0
	_pending_seeds = 0
	_endless_tier = -1
	_clock_shown = -1
	_new_seed_types = {}
	_end_reason = "finish"
	_level_shown = GameState.run_level
	_gust_step = int(elapsed / RAMP_EVERY)
	# Revive: rekord sa starta runa (prvi pad je već upisao ovo vrijeme kao rekord sezone).
	_best_at_start = 0.0
	if GameState.is_endless_mode():
		_best_at_start = GameState.last_endless_prev_best if GameState.revive_used_this_run 			else GameState.endless_best_sec(GameState.active_season_id)
	_new_best_shown = GameState.is_endless_mode() and _best_at_start > 0.0 and elapsed > _best_at_start
	_reset_endless_goals()
	finish_gate = null
	_gate_tried = false
	if gust_fx:
		gust_fx.reset()
	if level_intro:
		level_intro.stop()
	_tele = RunTelemetry.new_counters()
	if not _tele.is_empty():
		# Level i cilj na startu — finish_run poslije pomjeri Level Path na sljedeći level.
		var endless := GameState.is_endless_mode()
		_tele["level"] = 0 if endless else GameState.run_level
		_tele["target_sec"] = 0.0 if endless else GameState.get_run_duration()
	if _pickup_fx != null:
		_pickup_fx.clear()
	if bush_fx != null:
		bush_fx.clear()
	if bonus_fx != null:
		bonus_fx.clear()
		bonus_fx.set_view_width(_viewport_size().x)
	near_miss.reset()
	_close_watch.clear()
	_close_pending = false
	_bush_judged = 0
	_basket_type = GameState.loadout_boost_type()
	_apply_back_basket()
	if not _world_ready:
		await _wait_for_viewport()
		if not _world_ready:
			_setup_world()
	_state = _STATE_RUNNING
	pause_overlay.visible = false
	if resume_countdown:
		resume_countdown.cancel()
	fail_flash.visible = false
	finish_banner.visible = false
	position.x = 0.0
	_apply_run_level_config()
	spawn_timer = 0.0
	_clear_world_entities()
	_bush = null
	player.reset_lane()
	player.set_magnet_radius(GameState.get_magnet_radius())
	player.set_input_enabled(true)
	if progress_rail:
		progress_rail.reset()
	if bush_fx:
		bush_fx.prepare(GameState.active_season_id)
	_update_hud()


func _process(delta: float) -> void:
	if _state == _STATE_COUNTDOWN:
		if resume_countdown.advance(minf(delta, COUNTDOWN_MAX_STEP)):
			_resume_now()
		return
	if _state != _STATE_RUNNING or not _world_ready:
		return

	# Build 24: „Close!" potvrđen frejm poslije dodira visine Pipa — run još traje (nije bilo sudara).
	_bonus_t += delta
	if _close_pending:
		_close_pending = false
		_play_close()
	# Build 21 (10k): poslije Revive svijet ide × k (staza, vrijeme runa, spawn); Pip i ulaz normalno.
	var k := 1.0
	if _revive_warm_t >= 0.0:
		_revive_warm_t += delta
		if _revive_warm_t >= REVIVE_WARM_SEC:
			_revive_warm_t = -1.0
		else:
			k = revive_warm_factor()
	delta *= k
	elapsed += delta
	if elapsed >= _run_duration:
		_end_run(false)
		return

	_update_tutorial_run_events()

	if _endless_ramp_active():
		_update_endless_tier()
		_full_speed = _scroll_speed_base
		_check_new_best()
		_check_endless_goals()
	else:
		var ramp_level := int(elapsed / RAMP_EVERY)
		_full_speed = _scroll_speed_base * pow(1.0 + _speed_ramp, ramp_level)
		# A3: nalet kad brzina pređe na sljedeću stepenicu (svakih 15 s).
		if ramp_level > _gust_step:
			_gust_step = ramp_level
			gust_fx.play(_ui_scale(), _gust_strength())
	# scroll_speed = stvarna brzina staze (Pipov galop, nalet, telemetrija); put = puna × vrijeme svijeta.
	scroll_speed = _full_speed * k
	RunTelemetry.note_speed(_tele, scroll_speed, delta / k)

	spawn_timer += delta
	var open := _spawn_reaches_pip(_run_duration)
	if spawn_timer >= _spawn_interval:
		spawn_timer = 0.0
		if open:
			_try_spawn()
	if open:
		_update_bush_spawn()
		if _obstacle_stream() and not is_revive_warming():
			_update_obstacle_stream(delta)
	else:
		_update_finish_gate(delta, _run_duration)

	_shift_world(delta, _full_speed)
	# A3 nalet: staza skoči prema Pipu (px iz efekta, bez povratka).
	var surge := gust_fx.surge_step()
	if surge > 0.0:
		_shift_world(1.0, surge)
	_update_run_bonus()
	# Brojevi u headeru se mijenjaju samo na pickupu; po frejmu ide samo traka. Endless čip
	# nosi sat — tekst se mijenja jednom u sekundi.
	_update_rail(_run_duration)
	if GameState.is_endless_mode() and int(elapsed) != _clock_shown:
		_update_hud()


## FIX-TEL-6e: lekcije vodiča (reflektor) u runu. Build 21 (10i, vlasnik: „izbaci practice, ostavi
## tutorijal na prvom lvlu"): sve lekcije iz Practice runova (pokret, Dodge, coini, sjeme, grm, cilj) i
## zagarantovano sjeme idu u prvi run — Level 1. Van su samo scenarijska prepreka iz RUN2 (Level 1 ima
## prave, s mirnim početkom) i oblačić „Coins for the shop!" (samo bez vodiča; u igri ga nije bilo).
func _update_tutorial_run_events() -> void:
	if Guide.enabled():
		_guide_run_tick()
	if calm_start() and not _guaranteed_seed_done and elapsed >= GUARANTEED_SEED_SEC:
		_guaranteed_seed_done = true
		_spawn_guaranteed_seed(GameState.SEED_TYPE_CLOVER)


# --- FIX-TEL-6e · lekcije vodiča u runu -----------------------------------------------

## True kad je lekcija upravo krenula (ostatak frejma se preskače).
func _guide_run_tick() -> bool:
	if Guide.is_running():
		return false
	if Guide.should("run_swipe"):
		# Poslije najave levela („Level 1 · Stroll"), da se ne preklapaju.
		if elapsed >= 0.6 and (level_intro == null or not level_intro.is_playing()):
			_guide_begin_swipe()
			return true
		return false
	var feet := player.global_position
	if Guide.should("run_obstacle"):
		var ob := _guide_first_ahead("obstacle", feet, true)
		if ob != null:
			_guide_begin_obstacle(ob)
			return true
	if Guide.should("run_coins"):
		var c := _guide_first_coin(feet)
		if c != null:
			_guide_tip("run_coins", "Grab coins", "Spend them in the Shop on themes, looks and boosters.", c)
			return true
	if Guide.should("run_seeds"):
		var sd := _guide_first_seed(feet)
		if sd != null:
			_guide_tip("run_seeds", "Collect seeds", "Seeds go to your Camp. Merge them into flowers in the Arena.", sd)
			return true
	if Guide.should("run_bush") and _bush != null and is_instance_valid(_bush) and not _bush.is_collected():
		var dy := feet.y - _bush.global_position.y
		if dy > GUIDE_AHEAD.x and dy < GUIDE_AHEAD.y:
			_guide_tip("run_bush", "Bushes", "Run through a bush between two lanes for bonus loot.", _bush)
			return true
	if Guide.should("run_finish") and not GameState.is_endless_mode() and _run_duration - elapsed <= 8.0 \
			and _run_duration > 20.0:
		var g: Control = progress_rail if progress_rail != null and progress_rail.visible else level_chip
		Guide.start(self, "run_finish", [{
			"title": "Reach the gate",
			"text": "Make it to the end to clear the level and move along your path.",
			"target": func() -> Rect2: return Guide.rect_of(g),
			"pause": true,
		}])
		return true
	return false


func _guide_around(n: Node2D, half: Vector2) -> Callable:
	return func() -> Rect2:
		if n == null or not is_instance_valid(n):
			return Rect2()
		var c := n.get_global_transform_with_canvas().origin
		return Rect2(c - half, half * 2.0)


func _guide_begin_swipe() -> void:
	_guide_dirs.clear()
	_state = _STATE_GUIDE
	var o := Guide.start(self, "run_swipe", [{
		"title": "Swipe to move",
		"text": GUIDE_MOVE_TAP_TEXT if GameState.tap_to_move else GUIDE_MOVE_TEXT,
		"target": _guide_around(player, Vector2(170, 150)),
		"round": true,
		"gesture": "swipe",
		"wait": "action",
		"action": func() -> bool: return _guide_dirs.has("left") and _guide_dirs.has("right"),
	}])
	if o == null:
		_state = _STATE_RUNNING
		return
	o.finished.connect(_guide_resume, CONNECT_ONE_SHOT)


func _guide_begin_obstacle(ob: Node2D) -> void:
	_guide_obstacle = ob
	_state = _STATE_GUIDE
	var o := Guide.start(self, "run_obstacle", [{
		"title": "Dodge!",
		"text": GUIDE_DODGE_TAP_TEXT if GameState.tap_to_move else GUIDE_DODGE_TEXT,
		"target": func() -> Rect2:
			var a: Rect2 = _guide_around(ob, Vector2(110, 90)).call()
			var b: Rect2 = _guide_around(player, Vector2(110, 120)).call()
			return Guide.union([a, b]),
		"gesture": "swipe",
		"wait": "action",
		"action": func() -> bool:
			return not is_instance_valid(ob) or _lane_of(ob.global_position.x) != player.lane_index,
	}])
	if o == null:
		_state = _STATE_RUNNING
		return
	o.finished.connect(_guide_resume, CONNECT_ONE_SHOT)


func _guide_resume(_id: String, _skipped: bool) -> void:
	if _state == _STATE_GUIDE:
		_state = _STATE_RUNNING
	_guide_obstacle = null


## Kratka lekcija (Got it): igra stoji (pauzirano stablo) dok igrač čita.
func _guide_tip(id: String, title: String, text: String, at: Node2D) -> void:
	Guide.start(self, id, [{
		"title": title, "text": text,
		"target": _guide_around(at, Vector2(90, 90)),
		"round": true,
		"pause": true,
	}])


## Prva prepreka ispred Pipa; in_lane = samo u Pipovoj stazi.
func _guide_first_ahead(group: String, feet: Vector2, in_lane: bool) -> Node2D:
	for child in world.get_children():
		if not child.is_in_group(group) or not (child is Node2D):
			continue
		var n := child as Node2D
		var dy := feet.y - n.global_position.y
		if dy < GUIDE_AHEAD.x or dy > GUIDE_AHEAD.y:
			continue
		if in_lane and _lane_of(n.global_position.x) != player.lane_index:
			continue
		return n
	return null


func _guide_first_coin(feet: Vector2) -> Node2D:
	for child in world.get_children():
		if not child.is_in_group("pickup") or "type_id" in child or not (child is Node2D):
			continue
		var dy := feet.y - (child as Node2D).global_position.y
		if dy > GUIDE_AHEAD.x and dy < GUIDE_AHEAD.y:
			return child as Node2D
	return null


func _guide_first_seed(feet: Vector2) -> Node2D:
	for child in world.get_children():
		if not child.is_in_group("pickup") or not ("type_id" in child) or not (child is Node2D):
			continue
		var dy := feet.y - (child as Node2D).global_position.y
		if dy > GUIDE_AHEAD.x and dy < GUIDE_AHEAD.y:
			return child as Node2D
	return null


func is_paused() -> bool:
	return _state == _STATE_PAUSED


## Odbrojavanje 3 → 1 poslije pauze još traje (staza stoji, meni je zatvoren).
func is_resuming() -> bool:
	return _state == _STATE_COUNTDOWN


func _end_run(failed: bool) -> void:
	if _state == _STATE_ENDED:
		return
	# Build 22: gornji dio staze za Revive — prije bilo čega što mijenja svijet.
	GameState.revive_world = snapshot_revive_world() if failed else []
	GameState.carry_run_bonus = run_bonus_dict()
	GameState.last_run_golden = golden_plan.taken
	_state = _STATE_ENDED
	player.set_input_enabled(false)
	pause_overlay.close(false)
	# Build 24 pregled #4: najava zlatnog grma i naljepnice ne idu preko banera ni u snimak plijena.
	if bonus_fx != null:
		bonus_fx.clear()
	GameState.finish_run(seeds_by_type.duplicate(), coin_count, failed, elapsed, twin_count, failed and _end_reason == "quit")
	RunTelemetry.log_run(_tele, _telemetry_row(failed))
	_play_end_and_leave(failed)


func _play_end_and_leave(failed: bool) -> void:
	if failed:
		await _play_fail_beat()
	else:
		await _play_finish_beat()
	if not is_instance_valid(self):
		return
	# R4: banner drži ~1 s, pa se snimi zadnji kadar (R5 se crta preko njega).
	var left := finish_banner.hold_sec() - (_now() - _banner_shown_at)
	if _banner_shown_at >= 0.0 and left > 0.0:
		await get_tree().create_timer(left).timeout
	if not is_instance_valid(self):
		return
	finish_banner.visible = false
	fail_flash.visible = false
	await _capture_snapshot()
	if is_instance_valid(self):
		GameState.go_to_scene(GameState.SCENE_LOOT)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _capture_snapshot() -> void:
	GameState.set("last_run_snapshot", null)
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	if not is_instance_valid(self):
		return
	var img := get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		GameState.set("last_run_snapshot", ImageTexture.create_from_image(img))


func _play_fail_beat() -> void:
	_pip_play("fail")
	var tw := create_tween()
	tw.tween_interval(UiRun.FAIL_FREEZE)
	tw.tween_callback(func() -> void:
		_spill_tokens()
		_shake()
		_show_banner(false)
		Sfx.play("run_fail")
	)
	tw.tween_interval(UiRun.FAIL_SHAKE - UiRun.FAIL_FLASH)
	tw.tween_callback(func() -> void:
		fail_flash.visible = true
	)
	await get_tree().create_timer(UiRun.FAIL_TOTAL).timeout
	_pip_play("fail_dizzy")
	fail_flash.visible = false
	position.x = 0.0


func _play_finish_beat() -> void:
	_pip_play("finish")
	Sfx.play("run_finish")
	Sfx.haptic(40)
	# Traka: na 100 % zastavica se podigne i dobije mint prsten, pa „Time!".
	if progress_rail and progress_rail.visible:
		progress_rail.finish()
	# A6: traka pukne, luk poskoči, konfete iz Pipa; „Time!" stiže 0,12 s poslije.
	if finish_gate != null and is_instance_valid(finish_gate):
		finish_gate.pass_through(fly_layer, player.global_position)
		get_tree().create_timer(UiLevels.FINISH_BANNER).timeout.connect(func() -> void:
			if is_instance_valid(self) and _state == _STATE_ENDED:
				_show_banner(true)
		)
	else:
		_show_banner(true)
	_spawn_finish_burst()
	var start_speed := scroll_speed
	var t := 0.0
	while t < UiRun.FINISH_TOTAL:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		if delta <= 0.0:
			delta = 1.0 / 60.0
		t += delta
		if t <= UiRun.FINISH_STOP:
			var k := 1.0 - clampf(t / UiRun.FINISH_STOP, 0.0, 1.0)
			_shift_world(delta, start_speed * k)


func _spill_tokens() -> void:
	if not UiMotion.fx():
		return
	var origin := player.position
	for i in 5:
		var token := Node2D.new()
		token.set_script(TOKEN_SCRIPT)
		token.position = origin
		add_child(token)
		var ang := -PI * 0.9 + float(i) * 0.38
		var dest := origin + Vector2(cos(ang), sin(ang)) * (80.0 + float(i) * 16.0)
		dest.y += 36.0
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(token, "position", dest, 0.28)
		tw.tween_property(token, "modulate:a", 0.0, 0.28)
		tw.chain().tween_callback(token.queue_free)


func _shake() -> void:
	# FIX-TEL-6b: Reduce motion — ekran se ne trese (crveni bljesak i zvuk ostaju).
	if not UiMotion.fx():
		return
	var tw := create_tween()
	var step := UiRun.FAIL_SHAKE / 6.0
	for i in 6:
		var x := UiRun.FAIL_SHAKE_PX if i % 2 == 0 else -UiRun.FAIL_SHAKE_PX
		tw.tween_property(self, "position:x", x, step)
	tw.tween_property(self, "position:x", 0.0, 0.02)


func _spawn_finish_burst() -> void:
	if not UiMotion.fx():
		return
	var ring := Node2D.new()
	ring.set_script(RING_SCRIPT)
	ring.ring_color = Color(UiRun.RAIL_FILL.r, UiRun.RAIL_FILL.g, UiRun.RAIL_FILL.b, 0.9)
	ring.ring_width = 8.0
	ring.scale = Vector2(16, 16)
	var from := level_chip.get_global_rect().get_center()
	if progress_rail and progress_rail.visible:
		from = progress_rail.flag_center()
	ring.position = from
	fly_layer.add_child(ring)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(260, 260), UiRun.FINISH_BURST)
	tw.tween_property(ring, "modulate:a", 0.0, UiRun.FINISH_BURST)
	tw.chain().tween_callback(ring.queue_free)


func _on_pause_pressed() -> void:
	# Pauza usred odbrojavanja ga prekida i vraća meni.
	if _state != _STATE_RUNNING and _state != _STATE_COUNTDOWN:
		return
	resume_countdown.cancel()
	_state = _STATE_PAUSED
	gust_fx.set_paused(true)
	player.set_input_enabled(false)
	# #4: najava i naljepnice (z 45) su iznad menija pauze — sklone se; najava se vrati poslije
	# pauze (_update_run_bonus) dok je zlatni grm još iznad ekrana.
	if bonus_fx != null:
		bonus_fx.clear()
	_fill_pause()
	pause_overlay.open(true)


## „Keep running": meni se skloni, pa 3 → 2 → 1 na sredini; staza krene tek poslije (FIX-TEL-2).
func _on_keep_running() -> void:
	if _state != _STATE_PAUSED:
		return
	pause_overlay.close(true)
	_state = _STATE_COUNTDOWN
	resume_countdown.start()


func _resume_now() -> void:
	if _state != _STATE_COUNTDOWN:
		return
	resume_countdown.cancel()
	_state = _STATE_RUNNING
	gust_fx.set_paused(false)
	player.set_input_enabled(true)
	if progress_rail:
		progress_rail.sync_motion()
	# Build 21 (10k): kraj pripreme poslije Revive — „kreni" kao na startu runa.
	if _revive_warm_t == 0.0:
		Sfx.play("run_go")
		# H6 (build 24): mali Pip na traci se zabrine kad run krene poslije Revivea.
		if progress_rail:
			progress_rail.worry(false)


## Testovi: preskoči odbrojavanje (isto što i kad istekne).
func skip_resume_countdown() -> void:
	_resume_now()


func _on_quit_to_camp() -> void:
	if _state == _STATE_ENDED:
		return
	resume_countdown.cancel()
	pause_overlay.close(false)
	_end_reason = "quit"
	_end_run(true)


## Android back na pauzi = Keep running (README § Sistem · Zatvaranje).
## Build 21 (10k): aplikacija ode u pozadinu (poziv, zaključan ekran, reklama preko igre) usred
## runa ili odbrojavanja → pauza; povratak ide kroz meni i 3 → 2 → 1, ne pravo u stazu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back_request()
	elif what == NOTIFICATION_APPLICATION_PAUSED and _world_ready \
			and (_state == _STATE_RUNNING or _state == _STATE_COUNTDOWN):
		_on_pause_pressed()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and pause_on_focus_out and _world_ready \
			and (_state == _STATE_RUNNING or _state == _STATE_COUNTDOWN):
		# Q-05: zavjesa obavještenja, poziv preko igre, split screen — aplikacija nije u pozadini (nema
		# PAUSED), a run bi išao dalje bez igrača. Kao Arena (arena_auto_merge): samo na telefonu.
		_on_pause_pressed()


## Q-02: Back (i gest „nazad" s ivice, lako se desi pri swipeu) usred runa ili odbrojavanja pauzira — igra se
## više ne gasi (quit_on_go_back = false). Na pauzi = Keep running; dok je otvoren zvuk, Back zatvara samo njega
## (SettingsScreen), run ostaje na pauzi (build 22). Kraj runa i loot: Back ne radi ništa.
func _on_back_request() -> void:
	if _sound_screen != null:
		return
	if _state == _STATE_PAUSED:
		SceneRouter.note_back_handled()
		_on_keep_running()
	elif _world_ready and (_state == _STATE_RUNNING or _state == _STATE_COUNTDOWN):
		SceneRouter.note_back_handled()
		_on_pause_pressed()


# --- pop-upovi ---

## Q-06: pop-upovi (pauza, kraj, odbrojavanje) iznad svega u HUD-u. S popupima na 0 bili su iznad scrima Pip na
## traci (dijelovi riga do z 11, UiPip._part_z), FailFlash (25), let plijena (FlyLayer 10 + 40) i naljepnica
## bonusa koja je upravo na ekranu (FlyLayer 10 + BonusFx 45 + 1 = 56).
const POPUP_Z := 64


func _build_popups() -> void:
	_popup_root = Control.new()
	_popup_root.name = "PopupRoot"
	_popup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_root.z_index = POPUP_Z
	$HUD.add_child(_popup_root)
	$HUD.move_child(_popup_root, fail_flash.get_index() + 1)
	finish_banner = RunBanner.new()
	finish_banner.name = "FinishBanner"
	finish_banner.visible = false
	_popup_root.add_child(finish_banner)
	pause_overlay = PopupModal.new()
	pause_overlay.name = "PauseOverlay"
	pause_overlay.setup(UiPopups.S_PAUSED, "decision", true)
	_popup_root.add_child(pause_overlay)
	keep_button = PopupButton.new()
	keep_button.name = "KeepButton"
	keep_button.configure("primary", UiPopups.S_KEEP_RUNNING)
	keep_button.glyph = "play"
	quit_button = PopupButton.new()
	quit_button.name = "QuitButton"
	quit_button.configure("secondary", UiPopups.S_QUIT_TO_CAMP, false, UiPopups.icon("icon_half"))
	sound_button = PopupButton.new()
	sound_button.name = "SoundButton"
	sound_button.configure("secondary", UiPopups.S_SOUND, false, UiPopups.icon("icon_sound"))
	sound_button.clicked.connect(open_sound_settings)
	resume_countdown = RunResumeCountdown.new()
	_popup_root.add_child(resume_countdown)
	_layout_popup_root()


func _layout_popup_root() -> void:
	if _popup_root == null:
		return
	var s := _ui_scale()
	var base := _viewport_size() / s
	_popup_root.position = Vector2.ZERO
	_popup_root.scale = Vector2(s, s)
	_popup_root.size = base
	pause_overlay.position = Vector2.ZERO
	pause_overlay.size = base
	pause_overlay.area = Rect2(Vector2.ZERO, base)
	if resume_countdown:
		resume_countdown.position = Vector2.ZERO
		resume_countdown.size = base
	finish_banner.position = Vector2(0.0, UiPopups.BANNER_Y * base.y / 1920.0)
	finish_banner.size = Vector2(base.x, 300.0)


## R3 · „If you quit": isti kept/was kao finish_run na padu — prvo × loot multiplier, pa ceil 50 %.
## Endless: izlazak čuva sve (GameState.keeps_full_loot_on_fail).
func _fill_pause() -> void:
	for b in [keep_button, quit_button, sound_button]:
		if b.get_parent() != null:
			b.get_parent().remove_child(b)
	pause_overlay.clear_content()
	var chips: Array = []
	var mult := GameState.get_loot_multiplier()
	var full := GameState.keeps_full_loot_on_fail()
	if coin_count > 0:
		var scaled_coins := GameState.scale_loot_coins(coin_count, mult)
		var kept_coins := scaled_coins if full else int(ceil(float(scaled_coins) * 0.5))
		chips.append(RewardChip.new().setup("coin", "", kept_coins, -1 if full else scaled_coins, false, false))
	# Isti Loot Boost kao finish_run (bonus na ukupno, pa po tipu).
	var scaled_seeds := GameState.scale_loot_seeds(seeds_by_type, mult)
	for type_id in scaled_seeds:
		var scaled_n := int(scaled_seeds[type_id])
		var kept_n := scaled_n if full else int(ceil(float(scaled_n) * 0.5))
		chips.append(RewardChip.new().setup("seed", str(type_id), kept_n, -1 if full else scaled_n, false, false))
	# B7 · Endless: zaglavlje (prstenovi · sat · Pace), mint pečat „all yours", Quit nosi korpu.
	if full and GameState.is_endless_mode():
		var head := RunEndlessChip.PauseHeader.new()
		head.setup(elapsed, maxi(0, _endless_tier))
		pause_overlay.content.add_child(PopupModal.centered(head))
	# Q-07: ništa još skupljeno → bez kutije (prazna žuta ploča s „If you quit"); nema šta zadržati ni izgubiti.
	if not chips.is_empty():
		var stamp := UiLevels.S_QUIT_ALL_YOURS if full else UiPopups.S_IF_YOU_QUIT
		var tray := RewardTray.new().setup(880.0, chips, stamp)
		tray.stamp_full = full
		tray.name = "RewardTray"
		pause_overlay.content.add_child(PopupModal.centered(tray))
	if full:
		quit_button.configure("secondary", UiPopups.S_QUIT_TO_CAMP, false, UiPopups.icon("icon_basket"))
		quit_button.icon_disc = UiLevels.MINT
	else:
		quit_button.configure("secondary", UiPopups.S_QUIT_TO_CAMP, false, UiPopups.icon("icon_half"))
		quit_button.icon_disc = Color(0, 0, 0, 0)
	var col := VBoxContainer.new()
	col.name = "ModalButtons"
	col.add_theme_constant_override("separation", 24)
	col.add_child(keep_button)
	col.add_child(quit_button)
	col.add_child(sound_button)
	pause_overlay.content.add_child(col)


## Build 22 (izmjena 2): pauza → Sound — Settings samo sa sekcijom Sound preko pauze; X stoji na
## mjestu dugmeta pauze. Zatvaranje (X ili Back) vraća na pauzu, run i dalje stoji.
func open_sound_settings() -> void:
	if _state != _STATE_PAUSED or is_sound_settings_open():
		return
	Sfx.play("ui_open")
	var s := _ui_scale()
	var pause_center := pause_button.get_global_rect().get_center() / s
	var at := Rect2(Vector2(pause_center.x - UiSettings.CLOSE.x * 0.5, 0.0), UiSettings.CLOSE)
	_sound_screen = SettingsScreen.open_sound_over(_popup_root, at)
	_sound_screen.closed.connect(func() -> void:
		if is_instance_valid(_sound_screen):
			_sound_screen.queue_free()
		_sound_screen = null)


func is_sound_settings_open() -> bool:
	return _sound_screen != null and is_instance_valid(_sound_screen) and _sound_screen.is_showing()


func _show_banner(time_up: bool) -> void:
	finish_banner.setup(time_up)
	finish_banner.visible = true
	finish_banner.pop_in()
	_banner_shown_at = _now()


func _viewport_size() -> Vector2:
	return get_viewport_rect().size


func _ui_scale() -> float:
	return _viewport_size().x / 1080.0


func _calculate_lanes() -> void:
	var width := _viewport_size().x
	lane_x_positions = [
		UiRun.lane_x(0, width),
		UiRun.lane_x(1, width),
		UiRun.lane_x(2, width),
	]
	player.setup_lanes(lane_x_positions)


## Build 22 (Tap to move): tap pomjera Pipa samo dok run teče, bez vodiča, i ne u pojasu HUD-a
## gore (pauza, čipovi) — Player dobija svaki dodir prije dugmadi (_input).
## Run tap (2026-12-29): i u lekciji koja čeka potez (run_swipe, run_obstacle — tekst kaže „or tap"),
## ali ne na njenoj kartici (Skip). Lekcije s dugmetom pauziraju stablo ili ne čekaju potez.
func _tap_allowed(at: Vector2) -> bool:
	if get_tree().paused:
		return false
	if _state == _STATE_GUIDE:
		if not _guide_takes_tap(at):
			return false
	elif _state != _STATE_RUNNING or Guide.is_running():
		return false
	# Samo header (čipovi, pauza, Endless) — traka napretka je u TopHud, ali nije dugme.
	var hud_bottom := 0.0
	for c: Control in [level_chip, coin_chip, seed_chip, pause_button, endless_chip]:
		if c != null and is_instance_valid(c) and c.is_visible_in_tree():
			hud_bottom = maxf(hud_bottom, c.get_global_rect().end.y)
	return at.y > hud_bottom + TAP_HUD_PAD


## Run tap: lekcija kretanja u toku čeka potez, a tap nije na njenoj kartici.
func _guide_takes_tap(at: Vector2) -> bool:
	if not Guide.is_running():
		return false
	var o: GuideOverlay = Guide.active
	if str(o.current().get("wait", "")) != "action":
		return false
	return not o.card_rect().grow(TAP_CARD_PAD).has_point(at)


func _clear_world_entities() -> void:
	for child in world.get_children():
		child.queue_free()


func _shift_world(delta: float, speed: float) -> void:
	var remove_y := _viewport_size().y + 100.0
	for child in world.get_children():
		child.position.y += speed * delta
		if child.position.y > remove_y and not child.is_queued_for_deletion():
			RunTelemetry.note_left_screen(_tele, child)
			child.queue_free()
	if background and background.has_method("add_scroll"):
		background.add_scroll(speed * delta)
	# Ukras stoji na tlu: isti put kao tlo (kozmetika-paket-3.md § 4).
	if trail_decor != null:
		trail_decor.add_scroll(speed * delta)


## Prvi run: sjeme u stazi bez prepreke i grma u blizini (srednja ako je slobodna).
func _spawn_guaranteed_seed(type_id: String) -> void:
	var lane := 1
	for l in [1, 0, 2]:
		if not _bush_blocks_lane(l, SPAWN_Y) and not _group_near("obstacle", l, SPAWN_Y):
			lane = l
			break
	var seed := _seed_scene.instantiate()
	seed.position = Vector2(lane_x_positions[lane], SPAWN_Y)
	if seed.has_method("setup"):
		seed.setup(type_id, GameState.get_seed_rarity(type_id))
	seed.collected.connect(_on_seed_collected)
	world.add_child(seed)


func _spawn_obstacle_at_lane(lane: int) -> Node:
	var obstacle := _obstacle_scene.instantiate()
	obstacle.position = Vector2(lane_x_positions[lane], -80.0)
	_decorate_obstacle(obstacle)
	world.add_child(obstacle)
	RunTelemetry.count(_tele, "obstacles_spawned")
	return obstacle


## A4 · par kao jedan predmet (obstacle_pairs.json): susjedne staze = široki sprite koji crta
## lijeva prepreka (desni par zrcaljen), druga ne crta ništa; lijevo + desno = dva bočna dijela
## okrenuta ka sredini. Sudar ostaje 2 × 64 × 64.
func _decorate_pair(a: Node, lane_a: int, b: Node, lane_b: int) -> void:
	if not a.has_method("set_pair") or not b.has_method("set_pair"):
		return
	var left := a if lane_a < lane_b else b
	var right := b if lane_a < lane_b else a
	var lo := mini(lane_a, lane_b)
	var hi := maxi(lane_a, lane_b)
	if hi - lo == 1:
		var dx := (lane_x_positions[hi] - lane_x_positions[lo]) * 0.5
		left.set_pair("wide", dx, lo == 1)
		right.set_pair("hidden", 0.0, false)
	else:
		left.set_pair("side", 0.0, false)
		right.set_pair("side", 0.0, true)


func _apply_run_level_config() -> void:
	# Build 24 pregled #12: trajanje se ne mijenja tokom runa (Endless = INF) — jednom ovdje, ne svaki
	# frejm (Second wind bi svaki frejm pravio novu kopiju configa levela).
	_run_duration = GameState.get_run_duration()
	_scroll_speed_base = BASE_SCROLL_SPEED
	_spawn_interval = SPAWN_INTERVAL
	_spawn_chance = SPAWN_CHANCE
	_obstacle_chance = OBSTACLE_CHANCE
	_pickup_seed_chance = PICKUP_SEED_CHANCE
	_speed_ramp = RAMP_STEP
	_pair_chance = 0.0
	_rare2 = RunBalance.BASE_RARE2
	_rare3 = RunBalance.BASE_RARE3
	_obstacle_rate_mult = 1.0
	_obstacle_scale = 1.0
	if _endless_ramp_active():
		# Revive nastavlja na stepenici u kojoj je Pip pao.
		_endless_tier = -1
		_update_endless_tier()
	else:
		_apply_cfg(GameState.get_active_run_level_config())
	_obstacle_wait = _next_row_gap()


func _apply_cfg(cfg) -> void:
	_scroll_speed_base = BASE_SCROLL_SPEED * cfg.scroll_speed_mult
	_speed_ramp = cfg.speed_ramp
	_spawn_interval = cfg.spawn_interval
	_spawn_chance = cfg.spawn_chance
	_obstacle_chance = cfg.obstacle_chance
	_pair_chance = cfg.pair_chance
	_pickup_seed_chance = cfg.pickup_seed_chance
	_rare2 = cfg.rare2_mult
	_rare3 = cfg.rare3_mult
	_obstacle_rate_mult = cfg.obstacle_rate_mult
	_obstacle_scale = cfg.obstacle_scale


## Udio prepreka u odnosu na tabelu (blaža kriva × Second wind; 1 = tabela) — za provjere.
func obstacle_scale() -> float:
	return _obstacle_scale


## Prepreke svojim tokom (levela i Endless kad je obstacle_rate_mult > 1).
func _obstacle_stream() -> bool:
	return _obstacle_rate_mult > 1.0


## Build 21 (10h T3): prvi run (tutorijal, Level 1 težak kao stari 5) počinje mirno — igrač tek uči
## pokret. Ostali runovi kao prije.
func calm_start() -> bool:
	return GameState.is_first_run() and not GameState.is_endless_mode()


## Redova prepreka u sekundi: isto kao stari tick (spawn × udio prepreka) × obstacle_rate_mult
## × obstacle_scale (build 24; pickupi na ticku ostaju isti).
func obstacle_rows_per_sec() -> float:
	return _spawn_chance * _obstacle_chance / maxf(_spawn_interval, 0.1) * _obstacle_rate_mult * _obstacle_scale


func _next_row_gap() -> float:
	var base := 1.0 / maxf(obstacle_rows_per_sec(), 0.01)
	# Vrijeme svijeta: razmak u px / puna brzina (10k: i dok staza ubrzava poslije Revive).
	var v := _full_speed if _full_speed > 0.0 else scroll_speed
	var floor_gap := maxf(MIN_ROW_GAP_SEC, MIN_ROW_GAP_PX / maxf(v, 1.0))
	return maxf(base * randf_range(ROW_GAP_JITTER.x, ROW_GAP_JITTER.y), floor_gap)


func _update_obstacle_stream(delta: float) -> void:
	_obstacle_wait -= delta
	if calm_start() and elapsed < CALM_FIRST_ROW_SEC:
		_obstacle_wait = maxf(_obstacle_wait, CALM_FIRST_ROW_SEC - elapsed)
	if _obstacle_wait > 0.0:
		return
	_obstacle_wait = _next_row_gap() if _spawn_obstacle_row() else 0.1


## Red prepreka na liniji spawna: staza bez grma i bez pickupa u blizini; par ostavlja treću slobodnu.
func _spawn_obstacle_row() -> bool:
	var lanes: Array[int] = []
	for l in 3:
		if not _bush_blocks_lane(l, SPAWN_Y) and not _group_near("pickup", l, SPAWN_Y):
			lanes.append(l)
	if lanes.is_empty():
		return false
	var lane: int = lanes[randi() % lanes.size()]
	var first := _spawn_obstacle_at_lane(lane)
	RunTelemetry.count(_tele, "obstacle_rows")
	_rows_spawned += 1
	if randf() < _pair_chance and not (calm_start() and _rows_spawned <= CALM_SINGLE_ROWS):
		var other := RunBalance.pair_lane(lane, randf())
		if lanes.has(other):
			var second := _spawn_obstacle_at_lane(other)
			_decorate_pair(first, lane, second, other)
			RunTelemetry.count(_tele, "pairs")
	return true


func _group_near(group: String, lane: int, y: float) -> bool:
	for child in world.get_children():
		if child.is_in_group(group) and _lane_of(child.position.x) == lane and absf(child.position.y - y) < CLEAR_PX:
			return true
	return false


## Jačina naleta: brzina staze prema osnovnoj (400 px/s) — viši level i viši Pace pušu jače.
func _gust_strength() -> float:
	return scroll_speed / BASE_SCROLL_SPEED


func _endless_ramp_active() -> bool:
	return GameState.is_endless_mode()


## Endless: nova stepenica svakih ENDLESS_TIER_SEC s — brže, gušće, više prepreka i parova.
func _update_endless_tier() -> void:
	var tier := RunLevelLibrary.endless_tier(elapsed)
	if tier == _endless_tier:
		return
	var first := _endless_tier < 0
	_endless_tier = tier
	_apply_cfg(RunLevelLibrary.get_endless_config_at(elapsed))
	RunTelemetry.note_max(_tele, "tier_max", tier)
	if first:
		return
	# B4: pilula „Pace N" ispod čipa + nalet; pilula u čipu se trzne.
	gust_fx.play(_ui_scale(), _gust_strength())
	endless_fx.play_pace(tier, top_hud.offset_top / _ui_scale())
	endless_chip.bump_pace()
	_update_hud()


## B5 · novi rekord sezone u runu: jednom, kad preživljeno pređe rekord sa starta runa.
func _check_new_best() -> void:
	if _new_best_shown or _best_at_start <= 0.0 or elapsed <= _best_at_start:
		return
	_new_best_shown = true
	var s := _ui_scale()
	var r := level_chip.get_global_rect()
	endless_fx.play_best(Rect2(r.position / s, r.size / s), level_chip)
	Sfx.play("unlock")
	_update_hud()


func is_new_best_live() -> bool:
	return _new_best_shown


## B15: ciljevi pređeni prije runa (i prije pada kod Revivea — finish_run ih je već upisao) se ne
## javljaju ponovo; ni cilj koji je run već prešao (Revive nastavlja isti sat).
## Review N-12: ciljevi idu po stvarno odigranom vremenu (Brisk: sat − 2:00), kao finish_run.
func _reset_endless_goals() -> void:
	_goals_done = []
	if GameState.is_endless_mode() and GameState.level_path_domain != null:
		_goals_done = GameState.level_path_domain.endless_goals_of(GameState.active_season_id)
		for s in EndlessGoalsScript.reached(_played_sec(), _goals_done):
			_goals_done.append(s)
	_next_goal_sec = _goal_after()


## N-12: stvarno odigrano vrijeme runa (Brisk kreće od sata 2:00).
func _played_sec() -> float:
	return maxf(0.0, elapsed - GameState.run_start_clock())


func _goal_after() -> float:
	var g := EndlessGoalsScript.next_goal(_goals_done)
	return INF if g.is_empty() else float(g["sec"])


## B15: poruka „Goal 2:00!" kad odigrano vrijeme pređe sljedeći cilj (jednom po cilju; po frejmu
## samo poređenje).
func _check_endless_goals() -> void:
	var played := _played_sec()
	if played < _next_goal_sec:
		return
	for s in EndlessGoalsScript.reached(played, _goals_done):
		_goals_done.append(s)
		if pickup_feed and pickup_feed.has_method("push_goal_toast"):
			pickup_feed.push_goal_toast(s, EndlessGoalsScript.coins_of(s))
	_next_goal_sec = _goal_after()


## Ciljevi koje je ovaj run već javio ili su bili pređeni prije (testovi).
func endless_goals_seen() -> Array:
	return _goals_done.duplicate()


## Pred kraj levela se ne stvara ništa što ne bi stiglo do Pipa prije kraja (playtest 2026-10-21:
## plijen je ostajao ispred Pipa kad run stane). Endless nema kraja. Od 2026-10-22 po preostalom
## putu sa stepenicama brzine (isto pravilo kao cilj) — prazna dionica JE dolazak cilja.
func _spawn_reaches_pip(duration: float = NAN) -> bool:
	return remaining_distance(duration) > _gate_gap()


## Put od linije spawna (y −80) do Pipa — 1654 px na 1080 × 1920.
func _gate_gap() -> float:
	return player.position.y - SPAWN_Y


## Put koji staza još pređe do kraja levela: brzina je stepenica (× (1 + ramp) svakih RAMP_EVERY s),
## pa se integrali dionica po dionica (level_finish.json: „1654 / v_kraj" griješi kad stepenica
## padne u zadnju dionicu). INF u Endlessu. `duration` iz _process (NAN = pročitaj iz GameState).
func remaining_distance(duration: float = NAN) -> float:
	if is_nan(duration):
		duration = GameState.get_run_duration()
	if is_inf(duration):
		return INF
	var d := 0.0
	var x := elapsed
	while x < duration - 1e-6:
		var step := int(x / RAMP_EVERY)
		var nx := minf(duration, float(step + 1) * RAMP_EVERY)
		if nx <= x:
			nx = minf(duration, x + RAMP_EVERY)
		d += _scroll_speed_base * pow(1.0 + _speed_ramp, step) * (nx - x)
		x = nx
	return d


## A6 · cilj: jednom, kad se spawn zatvori. Postavlja se tako da poslije ovog frejma stoji tačno
## `remaining_distance()` iznad Pipa — traka pređe Pipa kad istekne vrijeme.
func _update_finish_gate(delta: float, duration: float) -> void:
	if _gate_tried or GameState.is_endless_mode():
		return
	_gate_tried = true
	var gate := RunFinishGate.new().setup(GameState.active_season_id, _ui_scale())
	if not gate.has_art():
		gate.free()
		return
	finish_gate = gate
	gate.position = Vector2(0.0, player.position.y - remaining_distance(duration) - _full_speed * delta)
	world.add_child(gate)


## Endless stepenica (0, 1, 2…) — za HUD / provjere; -1 izvan Endlessa.
func endless_tier() -> int:
	return _endless_tier if _endless_ramp_active() else -1


func _try_spawn() -> void:
	if randf() > _spawn_chance:
		return

	var lane := randi() % 3
	var spawn_pos := Vector2(lane_x_positions[lane], -80.0)

	if _obstacle_stream():
		# Prepreke idu svojim tokom; tick nosi pickup kao prije (udio 1 − obstacle_chance),
		# u stazi bez prepreke u blizini.
		if randf() < _obstacle_chance:
			return
		lane = _free_pickup_lane(lane, spawn_pos.y)
		if lane < 0:
			return
		spawn_pos.x = lane_x_positions[lane]
		_spawn_pickup(spawn_pos)
		return
	# Fer grm: nema prepreke u susjednim stazama ±300 px od grma — umjesto nje ide pickup.
	var roll := randf()
	if roll < _obstacle_chance and is_revive_warming():
		# Build 21 (10k): sigurna zona poslije Revive — umjesto prepreke ništa (plijen ide svojim udjelom).
		return
	if roll < _obstacle_chance and not _bush_blocks_lane(lane, spawn_pos.y):
		var first := _spawn_obstacle_at_lane(lane)
		RunTelemetry.count(_tele, "obstacle_rows")
		# Par: druga staza u istom redu — treća uvijek ostaje slobodna.
		if randf() < _pair_chance:
			var other := RunBalance.pair_lane(lane, randf())
			if not _bush_blocks_lane(other, spawn_pos.y):
				var second := _spawn_obstacle_at_lane(other)
				_decorate_pair(first, lane, second, other)
				RunTelemetry.count(_tele, "pairs")
	else:
		_spawn_pickup(spawn_pos)


func _free_pickup_lane(lane: int, y: float) -> int:
	for k in 3:
		var l := (lane + k) % 3
		if not _group_near("obstacle", l, y):
			return l
	return -1


func _spawn_pickup(spawn_pos: Vector2) -> void:
	if randf() < _effective_seed_spawn_chance():
		var seed := _seed_scene.instantiate()
		seed.position = spawn_pos
		var type_id := _pick_seed_type_id()
		if seed.has_method("setup"):
			seed.setup(type_id, GameState.get_seed_rarity(type_id))
		seed.collected.connect(_on_seed_collected)
		world.add_child(seed)
		RunTelemetry.count(_tele, "seeds_spawned")
	else:
		var coin := _coin_scene.instantiate()
		coin.position = spawn_pos
		coin.collected.connect(_on_coin_collected)
		world.add_child(coin)
		RunTelemetry.count(_tele, "coins_spawned")


func _decorate_obstacle(obstacle: Node) -> void:
	var kind := "stump" if _next_obstacle_stump else "stone"
	_next_obstacle_stump = not _next_obstacle_stump
	if obstacle.has_method("set_kind"):
		obstacle.set_kind(kind)
	if obstacle.has_method("apply_season_tint"):
		obstacle.call("apply_season_tint")


## FIX-TEL-9g: korpa diže šansu za sjeme tačno za dio izabrane vrste (ostala sjemena kao bez korpe).
func _effective_seed_spawn_chance() -> float:
	return minf(GameState.loadout_seed_chance(_pickup_seed_chance, _rare2, _rare3), 0.85)


func _pick_seed_type_id() -> String:
	return GameState.pick_run_seed_type(_rare2, _rare3)


## Pip portret u headeru je izbačen (Run HUD v2) — animacija ide samo Pipu na stazi.
func _pip_play(run_id: String) -> void:
	var pv := player.get_node_or_null("PipVisual") if player != null else null
	if pv != null and pv.has_method("play_event"):
		pv.call("play_event", run_id)


## Broji se odmah (kao prije; kraj runa čita coin_count / seeds_by_type, pa je zbir uvijek tačan);
## izgled preuzima PickupFx — let do Pipa, dodir, rasipanje do čipa. Zvuk i Pip reakcija idu u
## trenutku dodira (_on_pickup_touch), broj na čipu kad stigne zadnji komad (_pending_* je samo HUD).
func _on_coin_collected(at: Vector2) -> void:
	coin_count += 1
	RunTelemetry.count(_tele, "coins_collected")
	if _pickup_fx != null:
		_pending_coins += 1
		_pickup_fx.start_coin(at)
	else:
		Sfx.play("coin")
		_pip_play("pickup_coin")
	_update_hud()


func _on_seed_collected(type_id: String, at: Vector2) -> void:
	var amount := 2 if randf() < UiCamp.twin_chance(GameState.get_twin_seeds_level()) else 1
	if amount == 2:
		twin_count += 1
	seeds_by_type[type_id] = int(seeds_by_type.get(type_id, 0)) + amount
	RunTelemetry.count(_tele, "seeds_collected")
	_note_new_seed(type_id)
	# +2 ide u loot prije množitelja. Lanac otključavanja i dalje broji jedan pickup.
	GameState.record_seed_pickup_lifetime(type_id, 1)
	if _pickup_fx != null:
		_pending_seeds += amount
		_pickup_fx.start_seed(type_id, GameState.get_seed_rarity(type_id), amount, at)
	else:
		_pip_play("pickup_seed")
		Sfx.play("run_seed")
	_update_hud()
	# B11: sjeme iz korpe 3 puta zaredom (drugo sjeme sa staze prekida) — bez nagrade.
	if basket_streak.on_seed(type_id, _basket_type) and bonus_fx != null:
		bonus_fx.play_basket(pip_hud_position(), RunBonusScript.S_BASKET % RunBalance.BASKET_STREAK, seed_chip)


# --- pickupi: dodir sa Pipom (design_handoff_run_pickups) ---

## FxUnder ispred Playera (ispod Pipa), PickupFx iza njega (iznad Pipa); bazen se grije odmah.
func _setup_pickup_fx() -> void:
	var under := Node2D.new()
	under.name = "PickupFxUnder"
	add_child(under)
	move_child(under, player.get_index())
	_pickup_fx = PickupFx.new()
	_pickup_fx.name = "PickupFx"
	add_child(_pickup_fx)
	move_child(_pickup_fx, player.get_index() + 1)
	_pickup_fx.setup(player, under, fly_layer, coin_chip, seed_chip, scatter_fx)
	_pickup_fx.prewarm()
	_pickup_fx.touch_started.connect(_on_pickup_touch)
	_pickup_fx.reward_arrived.connect(_on_pickup_arrived)
	PickupArt.prewarm(GameState.get_active_season_spawn_types())
	var pv := player.get_node_or_null("PipVisual")
	if pv != null and pv.has_method("bind_pickup_fx"):
		pv.call("bind_pickup_fx", _pickup_fx)


func _on_pickup_touch(t: PickupFx.Touch) -> void:
	Sfx.play("coin" if t.is_coin else "run_seed")
	_pip_pickup(t.ev.pip)


## Niža reakcija ne prekida višu dok traje (coin < seed < twin < rare).
func _pip_pickup(anim: String) -> void:
	var prio := int(PickupArt.data().get("pip_priority", {}).get(anim, 0))
	var now := Time.get_ticks_msec() / 1000.0
	if now < _pip_pick_until and prio < _pip_pick_prio:
		return
	_pip_pick_prio = prio
	_pip_pick_until = now + float(UiRun.PIP_PICKUP_LEN.get(anim, 0.3))
	_pip_play(anim)


## Zadnji komad rasipanja je u čipu. Odskok čipa ide odloženo (call_deferred), da njegova jačina iz
## događaja (hud.bump, raste sa serijom) pregazi kratki ScatterBurst.bump_chip istog frejma.
func _on_pickup_arrived(t: PickupFx.Touch) -> void:
	if t.is_coin:
		_pending_coins = maxi(0, _pending_coins - t.amount)
		_update_hud()
		_bump_chip.call_deferred(coin_chip, coin_counter_label, t.ev.bump)
	else:
		_pending_seeds = maxi(0, _pending_seeds - t.amount)
		_update_hud()
		_bump_chip.call_deferred(seed_chip, seed_counter_label, t.ev.bump)
		if pickup_feed and pickup_feed.has_method("push_seed_toast"):
			pickup_feed.push_seed_toast(t.type_id, t.amount, _take_new_seed(t.type_id))


## B9: pickup vrste koje još nema u Journalu (prije record_seed_pickup_lifetime, koji je upiše).
func _note_new_seed(type_id: String) -> void:
	if RunNewsScript.is_new_seed(type_id):
		_new_seed_types[type_id] = true


## B9: prva poruka te vrste u runu nosi „New seed!" (twin i druga sjemenka u letu — obična).
func _take_new_seed(type_id: String) -> bool:
	return _new_seed_types.erase(type_id)


## hud.bump: čip 1 → bump (0,06 s back_out) → 1 (0,2 s); broj 1,25 → 1 za 0,16 s.
func _bump_chip(chip: Control, label: Label, bump: float) -> void:
	if chip == null or not is_instance_valid(chip):
		return
	chip.pivot_offset = chip.size * 0.5
	for key in ["pickup_bump", "scatter_bump"]:
		var old: Tween = chip.get_meta(key) if chip.has_meta(key) else null
		if old != null and old.is_valid():
			old.kill()
	var tw := chip.create_tween().set_parallel(true)
	tw.tween_property(chip, "scale", Vector2.ONE * UiMotion.peak(bump), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(chip, "scale", Vector2.ONE, 0.14).set_delay(0.06).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)
	if label != null:
		label.pivot_offset = label.size * 0.5
		label.scale = Vector2.ONE * UiMotion.from_scale(1.25)
		tw.tween_property(label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	chip.set_meta("pickup_bump", tw)


# --- nagradni grm (design_handoff_run_hud_v2 · run_hud_export.json → bush) ---

## Jedan grm na ekranu; prvi tek posle 6 s, pa svakih 8–12 s. Build 24 (B1): kad je zlatni na redu,
## sljedeći grm je zlatni čim na ekranu nema grma (bez čekanja razmaka); stvori se GOLDEN_HERALD_SEC
## iznad ekrana, da ga iskra ispod headera najavi.
func _update_bush_spawn() -> void:
	var golden := golden_plan.is_due(elapsed)
	if elapsed < _next_bush_at and not golden:
		return
	if _bush != null and is_instance_valid(_bush):
		return
	var y := -80.0
	if golden:
		y -= _full_speed * GOLDEN_HERALD_SEC
	var first := randi() % 2
	for k in 2:
		var seam := (first + k) % 2
		if _obstacle_near_seam(seam, y):
			continue
		_spawn_bush(seam, y, golden_reward() if golden else {})
		if golden:
			golden_plan.spawned(elapsed)
		_next_bush_at = elapsed + randf_range(UiRun.BUSH_GAP_MIN, UiRun.BUSH_GAP_MAX)
		return
	# Oba šava blokirana preprekom — probaj u sljedećem frejmu.


# --- Build 24 · zlatni grm, niz grmova, „Close!", niz korpe (docs/06-production/build-24/run.md) ---

## Novi run: zlatni grm po rasporedu (level: jedan u 25–50 %, ne u tutorijalu; Endless 45 / 105 …),
## nizovi od nule.
func _start_run_bonus() -> void:
	if GameState.is_endless_mode():
		# #18: raspored od sata na startu runa (Brisk 2:00 → prvi na 2:45), ne od trenutnog sata.
		golden_plan.start_endless(GameState.run_start_clock())
	else:
		golden_plan.start_level(GameState.get_run_duration(), GameState.is_first_run(), randf())
	bush_combo = RunBonusScript.BushCombo.new()
	basket_streak = RunBonusScript.BasketStreak.new()
	_bonus_t = 0.0


## Revive: isti run — raspored zlatnog grma, niz grmova i niz korpe idu dalje.
func _restore_run_bonus(d: Dictionary) -> void:
	golden_plan = RunBonusScript.GoldenPlan.new()
	bush_combo = RunBonusScript.BushCombo.new()
	basket_streak = RunBonusScript.BasketStreak.new()
	if d.is_empty():
		# Stari save bez stanja (ili test): bez novog zlatnog grma u levelu, Endless po rasporedu od sada.
		if GameState.is_endless_mode():
			golden_plan.start_endless()
			while golden_plan.next_at <= elapsed:
				golden_plan.spawned(elapsed)
			golden_plan.seen = 0
		return
	golden_plan.from_dict(d.get("golden", {}))
	bush_combo.from_dict(d.get("combo", {}))
	basket_streak.from_dict(d.get("basket", {}))


func run_bonus_dict() -> Dictionary:
	return {"golden": golden_plan.to_dict(), "combo": bush_combo.to_dict(), "basket": basket_streak.to_dict()}


## Po frejmu (poslije pomaka staze): najava zlatnog grma, promašen grm, „Close!".
func _update_run_bonus() -> void:
	var b := _bush if _bush != null and is_instance_valid(_bush) and not _bush.is_collected() else null
	if bonus_fx != null and ((b != null and b.golden) or bonus_fx.is_herald_visible()):
		var y := _header_bottom() + GOLDEN_HERALD_BELOW * _ui_scale()
		if b != null and b.golden and b.global_position.y - UiRun.BUSH_SIZE.y * 0.5 < y:
			bonus_fx.show_herald(Vector2(b.global_position.x, y))
		else:
			bonus_fx.hide_herald()
	# Build 24 pregled #8: naljepnica preko prepreke postane providna (prepreka se vidi kroz nju).
	if bonus_fx != null and bonus_fx.has_live_sticker():
		bonus_fx.see_through(obstacle_rects())
	# B2: grm prošao ispod Pipa nepokupljen → niz se prekida (jednom po grmu).
	if b != null and b.get_instance_id() != _bush_judged and b.global_position.y > player.global_position.y + BUSH_MISS_PAST * _ui_scale():
		_bush_judged = b.get_instance_id()
		bush_combo.missed()
	_check_close()


## Donji rub headera (čipovi i traka napretka), HUD prostor.
## Build 24 #14 (B8): Pip u runu i mali Pip na traci nose korpu sa sličicom izabranog sjemena
## (isto što i `_basket_type` za „Basket ×3!“); bez korpe ništa.
func _apply_back_basket() -> void:
	var tex: Texture2D = RewardBush.flower_texture(_basket_type) if not _basket_type.is_empty() else null
	var pv := player.get_node_or_null("PipVisual") if player != null else null
	if pv != null and pv.has_method("set_basket"):
		pv.call("set_basket", tex)
	if progress_rail != null:
		progress_rail.set_basket(tex)


func _header_bottom() -> float:
	var y := 0.0
	for c: Control in [level_chip, coin_chip, seed_chip]:
		if c != null and c.is_visible_in_tree():
			y = maxf(y, c.get_global_rect().end.y)
	return y


## #8: tijela prepreka na ekranu (HUD prostor = prostor svijeta), za providne naljepnice.
func obstacle_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if world == null:
		return out
	var body := UiRun.OBSTACLE_BODY
	for child in world.get_children():
		if not child.is_in_group("obstacle") or child.is_queued_for_deletion():
			continue
		var p := (child as Node2D).global_position
		# Tijelo je centrirano 6 px iznad čvora (obstacle_visual.gd KIT_BODY_Y).
		out.append(Rect2(p + Vector2(-body.x * 0.5, -6.0 - body.y * 0.5), body))
	return out


## Centar Pipa na stazi u HUD prostoru (naljepnice idu iznad njega).
func pip_hud_position() -> Vector2:
	return player.global_position if player != null else Vector2(_viewport_size().x * 0.5, _viewport_size().y * 0.7)


## B10: Pip je napustio `from_lane` — prate se prepreke u njoj koje stignu do visine Pipa u
## NEAR_MISS_WINDOW. „Do visine Pipa" = kutija sudara prepreke dotakne Pipovu po visini (tada bi ga
## udarila); centar prepreke na y Pipa dođe ~120 px kasnije i pri 400–500 px/s gotovo nikad ne bi
## upao u 0,30 s (run.md · Odluke).
func _watch_close(from_lane: int) -> void:
	near_miss.lane_changed(_bonus_t)
	_close_watch.clear()
	if world == null or player == null or from_lane < 0:
		return
	var line := player.global_position.y - _contact_dy()
	var reach := maxf(scroll_speed, _full_speed) * RunBalance.NEAR_MISS_WINDOW + 8.0
	for child in world.get_children():
		if not child.is_in_group("obstacle") or child.is_queued_for_deletion():
			continue
		var ob := child as Node2D
		var oy := ob.global_position.y
		if _lane_of(ob.position.x) == from_lane and oy < line and oy >= line - reach:
			_close_watch.append(ob)
	_close_until = _bonus_t + RunBalance.NEAR_MISS_WINDOW


## Centar prepreke je ovoliko iznad stopala Pipa kad joj kutija sudara dotakne Pipovu odozgo
## (Pip 56 × 92 na −18, prepreka 64 × 92 na +14 → 124 px). Iz scena, jednom.
func _contact_dy() -> float:
	if _close_dy >= 0.0:
		return _close_dy
	var pip_top := -64.0
	var ps := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if ps != null and ps.shape is RectangleShape2D:
		pip_top = ps.position.y - (ps.shape as RectangleShape2D).size.y * 0.5
	var ob_bottom := 60.0
	var probe := _obstacle_scene.instantiate()
	var os := probe.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if os != null and os.shape is RectangleShape2D:
		ob_bottom = os.position.y + (os.shape as RectangleShape2D).size.y * 0.5
	probe.free()
	_close_dy = ob_bottom - pip_top
	return _close_dy


## Prepreka iz napuštene staze stigla do visine Pipa (dodir kutija) → „Close!" u sljedećem frejmu,
## ako run i dalje traje.
func _check_close() -> void:
	if _close_watch.is_empty():
		return
	if _bonus_t > _close_until + 0.05:
		_close_watch.clear()
		return
	var line := player.global_position.y - _contact_dy()
	for i in range(_close_watch.size() - 1, -1, -1):
		var ob := _close_watch[i]
		if not is_instance_valid(ob):
			_close_watch.remove_at(i)
			continue
		var over := ob.global_position.y - line
		if over >= 0.0:
			_close_watch.remove_at(i)
			# Tačan trenutak dodira (ne frejm u kojem je viđen) — spor frejm ne gura ga van prozora.
			if near_miss.obstacle_reached(_bonus_t - over / maxf(1.0, scroll_speed)):
				_close_pending = true
				_close_watch.clear()
				return


func _play_close() -> void:
	if _state != _STATE_RUNNING:
		return
	Sfx.play("lane", -1, CLOSE_SFX_PITCH)
	if bonus_fx != null:
		bonus_fx.play_close(pip_hud_position(), RunBonusScript.S_CLOSE)
	if progress_rail:
		progress_rail.worry(true)


## B1: nagrada zlatnog grma — najrjeđa vrsta u poolu sezone (korpa ne utiče) i 5 coina, kombo ih
## množi kao obične (crtež i let = nagrada).
func golden_reward() -> Dictionary:
	return {"kind": "seed", "amount": RunBalance.GOLDEN_BUSH_SEEDS, "type_id": GameState.golden_bush_seed_type(randf()),
		"golden": true, "coins": bush_combo.coins_for_next(RunBalance.GOLDEN_BUSH_COINS)}


## FIX-TEL-9a: nagrada se odluči PRI SPAWNU — iznos, vrsta sjemena (korpa +20 % i rariteti levela kroz
## _pick_seed_type_id / loadout_seed_chance) i izgled grma (`variant`) — pa grm crta baš ono što daje. `forced` (testovi /
## snimke) zadaje dio nagrade; ono što fali se bira kao u igri.
func _spawn_bush(seam: int, y: float, forced: Dictionary = {}) -> RewardBush:
	var reward := forced.duplicate() if not forced.is_empty() else UiRun.roll_bush_reward(randf(), randf(),
		GameState.loadout_seed_chance(UiRun.bush_seed_chance(), _rare2, _rare3))
	# Build 24 (B2): niz grmova množi coine pri spawnu (crtež = nagrada). Zadan iznos (testovi, snimke)
	# ostaje kakav je; `base` = iznos prije niza.
	if str(reward.get("kind", "coin")) == "coin" and (forced.is_empty() or reward.has("base")):
		reward["amount"] = bush_combo.coins_for_next(int(reward.get("base", reward.get("amount", 3))))
	if str(reward.get("kind", "coin")) != "coin" and str(reward.get("type_id", "")).is_empty():
		reward["type_id"] = _pick_seed_type_id()
	if not reward.has("variant"):
		reward["variant"] = randi()
	var bush := RewardBush.new().setup(seam, GameState.active_season_id, reward)
	bush.name = "RewardBush"
	bush.position = Vector2(UiRun.bush_seam_x(seam, _viewport_size().x), y)
	bush.collected.connect(_on_bush_collected)
	world.add_child(bush)
	_bush = bush
	bushes_spawned += 1
	if bush.golden:
		RunTelemetry.count(_tele, "golden_bush_seen")
	return bush


## Staze uz šav `seam` su `seam` i `seam + 1`.
func _obstacle_near_seam(seam: int, y: float) -> bool:
	for child in world.get_children():
		if not child.is_in_group("obstacle"):
			continue
		var lane := _lane_of(child.position.x)
		if (lane == seam or lane == seam + 1) and absf(child.position.y - y) < UiRun.BUSH_FAIR_PX:
			return true
	return false


func _bush_blocks_lane(lane: int, y: float) -> bool:
	if _bush == null or not is_instance_valid(_bush) or _bush.is_collected():
		return false
	if lane != _bush.seam and lane != _bush.seam + 1:
		return false
	return absf(_bush.position.y - y) < UiRun.BUSH_FAIR_PX


func _lane_of(x: float) -> int:
	var best := 0
	for i in lane_x_positions.size():
		if absf(lane_x_positions[i] - x) < absf(lane_x_positions[best] - x):
			best = i
	return best


## Twin Seeds i magnet se ne primjenjuju (korpa djeluje samo na izbor vrste pri spawnu, ×2);
## nagrada ide u isti run bag / coin brojač.
func _on_bush_collected(bush: RewardBush) -> void:
	if _state == _STATE_ENDED:
		return
	bushes_collected += 1
	# B2: niz grmova (zlatni se broji); naljepnica od drugog zaredom.
	var streak := bush_combo.collected()
	RunTelemetry.note_max(_tele, "bush_combo_max", streak)
	if bush.golden:
		_collect_golden(bush)
	else:
		_collect_bush(bush)
	var combo := bush_combo.label()
	if bonus_fx != null and not combo.is_empty():
		bonus_fx.play_combo(pip_hud_position(), combo)


func _collect_bush(bush: RewardBush) -> void:
	Sfx.play("bush")
	var at := bush.global_position
	var kind := bush.reward_kind
	var amount := bush.reward_amount
	var target: Control = coin_chip
	var type_id := ""
	# FIX-TEL-8a: broji se odmah (zbir runa), a čip raste kad komadi grma stignu (_pending_*);
	# poruka „+N Ime" iskoči tada, kao za sjeme sa staze.
	if kind == "coin":
		coin_count += amount
		if bush_fx:
			_pending_coins += amount
		_pip_play("pickup_coin")
	else:
		# FIX-TEL-9a: baš vrsta koja je virila iz grma (izabrana pri spawnu).
		type_id = bush.reward_type_id
		if type_id.is_empty():
			type_id = _pick_seed_type_id()
		seeds_by_type[type_id] = int(seeds_by_type.get(type_id, 0)) + amount
		_note_new_seed(type_id)
		GameState.record_seed_pickup_lifetime(type_id, 1)
		_pip_play("pickup_seed")
		target = seed_chip
		if bush_fx:
			_pending_seeds += amount
		elif pickup_feed and pickup_feed.has_method("push_seed_toast"):
			pickup_feed.push_seed_toast(type_id, amount, _take_new_seed(type_id))
	_update_hud()
	if bush_fx:
		bush_fx.play(at, bush.season_id, kind, amount, target, type_id)


## B1: zlatni grm — sjeme najrjeđe vrste u čip sjemena i coini u čip coina (dva leta), „Golden bush!".
## Twin i magnet ne važe (kao za obični grm); Loot Boost na kraju runa.
func _collect_golden(bush: RewardBush) -> void:
	golden_plan.taken += 1
	RunTelemetry.count(_tele, "golden_bush_taken")
	Sfx.play("gift")
	var at := bush.global_position
	var amount := bush.reward_amount
	var coins := bush.bonus_coins
	var type_id := bush.reward_type_id
	if type_id.is_empty():
		type_id = GameState.golden_bush_seed_type(randf())
	seeds_by_type[type_id] = int(seeds_by_type.get(type_id, 0)) + amount
	coin_count += coins
	_note_new_seed(type_id)
	GameState.record_seed_pickup_lifetime(type_id, 1)
	_pip_play("pickup_seed")
	if bush_fx:
		_pending_seeds += amount
		_pending_coins += coins
	elif pickup_feed and pickup_feed.has_method("push_seed_toast"):
		pickup_feed.push_seed_toast(type_id, amount, _take_new_seed(type_id))
	_update_hud()
	if bush_fx:
		bush_fx.play_golden(at, bush.season_id, type_id, amount, seed_chip, coins, coin_chip)
	if bonus_fx:
		bonus_fx.play_golden(at, pip_hud_position(), RunBonusScript.S_GOLDEN)


func _on_bush_reward_arrived(kind: String, amount: int, type_id: String) -> void:
	if kind == "coin":
		_pending_coins = maxi(0, _pending_coins - amount)
	else:
		_pending_seeds = maxi(0, _pending_seeds - amount)
		if pickup_feed and pickup_feed.has_method("push_seed_toast"):
			pickup_feed.push_seed_toast(type_id, amount, _take_new_seed(type_id))
	_update_hud()


func _on_player_hit_obstacle() -> void:
	near_miss.hit()
	_close_pending = false
	if _state == _STATE_RUNNING:
		Sfx.play("run_hit")
		Sfx.haptic(60)
		_end_reason = "hit"
	_end_run(true)


## Red za RunTelemetry poslije finish_run (plijen); level i cilj su upisani na startu (_reset_common).
func _telemetry_row(failed: bool) -> Dictionary:
	var by_rarity := {1: 0, 2: 0, 3: 0}
	for type_id in seeds_by_type:
		var r := clampi(GameState.get_seed_rarity(str(type_id)), 1, 3)
		by_rarity[r] = int(by_rarity[r]) + int(seeds_by_type[type_id])
	var endless := GameState.is_endless_mode()
	return {
		"season": GameState.active_season_id,
		"mode": "endless" if endless else "level",
		"first_run": GameState.is_first_run(),
		"elapsed": elapsed,
		"start_sec": GameState.run_start_clock(),
		"end": _end_reason if failed else "finish",
		"magnet": GameState.magnet_level,
		"loot": GameState.multiplier_level,
		"twin": GameState.get_twin_seeds_level(),
		"bushes_spawned": bushes_spawned,
		"bushes_collected": bushes_collected,
		"loot_coins": GameState.last_run_coins,
		"loot_seeds": GameState.last_loot,
		"r1": by_rarity[1],
		"r2": by_rarity[2],
		"r3": by_rarity[3],
	}


func _update_hud() -> void:
	if coin_counter_label == null or seed_counter_label == null:
		return
	coin_counter_label.text = "%d" % maxi(0, coin_count - _pending_coins)
	seed_counter_label.text = "%d" % maxi(0, _sum_run_seeds() - _pending_seeds)
	var endless := GameState.is_endless_mode()
	_clock_shown = int(elapsed)
	# Endless: labela je skrivena (čip crta sat sam), pa tekst moda ostaje stalan.
	var text := UiLevels.S_ENDLESS if endless else UiRun.mode_text(false, "", _level_shown)
	var relayout := false
	if endless and endless_chip:
		# B3: sat · Pace · Best (ili „New best!" poslije rekorda) — crta se kad se nešto promijeni.
		var tier := maxi(0, _endless_tier if _endless_ramp_active() else RunLevelLibrary.endless_tier(elapsed))
		var old_w := endless_chip.custom_minimum_size.x
		endless_chip.set_state(int(elapsed), tier, _best_at_start, _new_best_shown)
		relayout = not is_equal_approx(old_w, endless_chip.custom_minimum_size.x)
	if text != _mode_shown:
		_apply_mode(text, endless)
	elif relayout:
		_layout_level_chip()
	_update_rail()


## LevelChip: „Level N" 48 px + pločica pojasa / Endless čip u dva reda / „Practice" sa zastavicom.
## Širina raste sa sadržajem (min 200, max 464); traka napretka samo kad run ima cilj.
func _apply_mode(text: String, endless: bool) -> void:
	_mode_shown = text
	var px := UiRun.FONT_LEVEL_ENDLESS if endless else UiRun.FONT_LEVEL
	mode_label.add_theme_font_override("font", UiPopups.font(900, px))
	mode_label.add_theme_font_size_override("font_size", px)
	mode_label.text = text
	flag_icon.visible = UiRun.has_goal(endless)
	var row := mode_label.get_parent() as Control
	row.visible = not endless
	if endless_chip:
		endless_chip.visible = endless
		var pad := UiLevels.HUD_PAD_X if endless else float(UiRun.LEVEL_CHIP_PAD_X)
		level_chip.add_theme_stylebox_override("panel", _padded(UiRun.sticker_style(UiRun.STICKER_LEVEL), pad, 0))
	if band_tag:
		band_tag.visible = not endless
		if not endless:
			var lv := _level_shown
			band_tag.texture = UiLevels.tag_tex(lv)
			var ts := UiLevels.tag_size(lv)
			band_tag.custom_minimum_size = Vector2(UiLevels.CHIP_TAG_H * ts.x / ts.y, UiLevels.CHIP_TAG_H)
	if progress_rail:
		progress_rail.visible = UiRun.rail_visible(endless)
	_layout_level_chip()


func _layout_level_chip() -> void:
	var s := _ui_scale()
	var flag_w := (UiRun.LEVEL_FLAG.x + UiRun.LEVEL_GAP) if flag_icon.visible else 0.0
	var tag_w := (band_tag.custom_minimum_size.x + UiRun.LEVEL_GAP) if band_tag and band_tag.visible else 0.0
	var room := float(UiRun.LEVEL_CHIP_MAX_W - 2 * UiRun.LEVEL_CHIP_PAD_X) - flag_w - tag_w
	# Bez rezanja label nosi punu širinu teksta; tek preko max 464 dobije „…" na fiksnoj širini
	# (Label s overrunom ima min širinu 0, pa ga ne smijemo ostaviti uključenog).
	mode_label.custom_minimum_size.x = 0.0
	UiTextLayout.ellipsize(mode_label, TextServer.OVERRUN_NO_TRIMMING)
	if mode_label.get_minimum_size().x > room:
		UiTextLayout.ellipsize(mode_label)
		mode_label.custom_minimum_size.x = room
	var w := clampf(level_chip.get_combined_minimum_size().x / maxf(s, 0.01),
		UiRun.LEVEL_CHIP_RECT.size.x, float(UiRun.LEVEL_CHIP_MAX_W))
	var r := UiRun.hud_rect(UiRun.LEVEL_CHIP_RECT, GameState.left_handed)
	_place_rect(level_chip, Rect2(r.position, Vector2(w, r.size.y)), s)


func _update_rail(duration: float = NAN) -> void:
	if progress_rail == null or not progress_rail.visible:
		return
	if is_nan(duration):
		duration = GameState.get_run_duration()
	progress_rail.set_progress(1.0 if duration <= 0.0 else elapsed / duration)


func _sum_run_seeds() -> int:
	var total := 0
	for type_id in seeds_by_type:
		total += int(seeds_by_type[type_id])
	return total


## Build 24 · K11: Settings → Left-handed (Settings se iz runa ne otvara, ali raspored ne smije zaostati).
func on_left_handed_changed() -> void:
	_layout_hud()


func _layout_hud() -> void:
	var s := _ui_scale()
	# Build 24 · K11: mod za ljevake — pauza lijevo, čipovi desno, traka u desnom pojasu (UiRun).
	var lh := GameState.left_handed
	_place_rect(coin_chip, UiRun.hud_rect(UiRun.COIN_CHIP_RECT, lh), s)
	_place_rect(seed_chip, UiRun.hud_rect(UiRun.SEED_CHIP_RECT, lh), s)
	_place_rect(pause_button, UiRun.pause_rect(lh), s)
	_place_rect(pickup_feed, UiRun.feed_rect(lh), s)
	if progress_rail:
		progress_rail.scale = UiRun.rail_scale(lh, s)
		progress_rail.position = UiRun.rail_position(lh, s)
	_layout_level_chip()
	_layout_popup_root()


func _place_rect(node: Control, rect: Rect2, s: float) -> void:
	_place_xy(node, rect.position.x * s, rect.position.y * s, rect.size * s)


func _place_xy(node: Control, x: float, y: float, size: Vector2) -> void:
	node.set_anchors_preset(Control.PRESET_TOP_LEFT)
	node.offset_left = x
	node.offset_top = y
	node.offset_right = x + size.x
	node.offset_bottom = y + size.y
	node.custom_minimum_size = size
	node.size = size


func _apply_hud_styles() -> void:
	var ink := UiRun.INK
	# Build 22 P8: naljepnice (smjer D) — boja po čipu, sjaj se crta u `draw` signalu čipa.
	level_chip.add_theme_stylebox_override("panel", _padded(UiRun.sticker_style(UiRun.STICKER_LEVEL), UiRun.LEVEL_CHIP_PAD_X, 0))
	coin_chip.add_theme_stylebox_override("panel", _padded(UiRun.sticker_style(UiRun.STICKER_COIN), 4, 0))
	seed_chip.add_theme_stylebox_override("panel", _padded(UiRun.sticker_style(UiRun.STICKER_SEED), 4, 0))
	for chip: Control in [level_chip, coin_chip, seed_chip]:
		chip.draw.connect(_draw_chip_gloss.bind(chip))
	fail_flash.color = Color(UiRun.FAIL.r, UiRun.FAIL.g, UiRun.FAIL.b, 0.26)
	_style_label(mode_label, UiRun.FONT_LEVEL, ink, HORIZONTAL_ALIGNMENT_LEFT)
	_style_label(coin_counter_label, UiRun.FONT_COUNTER, ink, HORIZONTAL_ALIGNMENT_LEFT)
	_style_label(seed_counter_label, UiRun.FONT_COUNTER, ink, HORIZONTAL_ALIGNMENT_LEFT)
	for c in [coin_hud_icon, seed_hud_icon]:
		(c as TextureRect).custom_minimum_size = Vector2(UiRun.CHIP_ICON, UiRun.CHIP_ICON)
	flag_icon.custom_minimum_size = UiRun.LEVEL_FLAG


func _draw_chip_gloss(chip: Control) -> void:
	UiRun.draw_sticker_gloss(chip, chip.size)


func _padded(style: StyleBoxFlat, x: float, y: float) -> StyleBoxFlat:
	style.content_margin_left = x
	style.content_margin_right = x
	style.content_margin_top = y
	style.content_margin_bottom = y
	return style


## Brojevi i nivo: Nunito 900, tamni tekst na kremi (12,6 : 1 na svakoj sezoni).
func _style_label(label: Label, size: int, color: Color, align: HorizontalAlignment) -> void:
	if label == null:
		return
	label.add_theme_font_override("font", UiPopups.font(900, size))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
