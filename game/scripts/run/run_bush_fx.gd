class_name RunBushFx
extends Node2D

## Run HUD v2 · grm pokupljen (design_handoff_run_hud_v2 § 5): prsten 160 + 6 listova pukne
## (0,25 s), a nagrada se RASPE iznad grma pa luči do CoinChip / SeedChip (FIX-TEL-8a: zajednički
## ScatterBurst — isti let kao novčić i sjeme na stazi; samo ilustracija: icon_coin ili cvijet
## te vrste, bez diska). Zadnji komad kratko poveća čip (1 → 1,08 → 1) i javi reward_arrived,
## tek tada broj na čipu raste. Najviše 1 + 6 + 5 vidljivih dijelova (≤ 12). Bez CPUParticles2D.
## Pool: prsten i listovi se naprave jednom na startu runa (bench: pravljenje 11 čvorova u frejmu
## pickupa dalo je skok ~3 ms), komadi su u bazenu ScatterBursta.
## FIX-TEL-9a: komadi su ISTI crtež koji je virio iz grma — N coina = N komada (1–5), cvijet te
## vrste (T2 isječak, RewardBush.flower_texture) 1 / 2 komada; prepare učitava oblike sezone i
## T2 cvjetove u pozadinskom threadu (glavni thread: samo list).
## Build 24 (B1): zlatni grm — prsten ×1,3 sa zlatnim rubom, zlatni listovi, sjeme u SeedChip i
## coini u CoinChip (najviše GOLDEN_COIN_FLYERS komada, iznos je uvijek pun) — i dalje ≤ 12 dijelova.

## Nagrada grma je stigla u čip (zadnji komad) — `type_id` prazan za novčiće.
signal reward_arrived(kind: String, amount: int, type_id: String)

const SEED_FLYERS := 2
## Zlatni grm: prsten veći, zlatni rub; komadi coina tako da prsten + listovi + let ostanu ≤ 12.
const GOLDEN_RING_SCALE := 1.3
const GOLDEN_RIM := Color("#F2B33A")
const GOLDEN_COIN_FLYERS := 4


## Oznaka komada grma u zajedničkom ScatterBurstu (razlikuje ih od pickupa sa staze).
class BushTag:
	var kind: String = "coin"
	var amount: int = 1
	var type_id: String = ""
	var pieces: int = 0


var ring: Panel
var leaves: Array[Sprite2D] = []
var scatter: ScatterBurst
var _tweens: Array[Tween] = []
var _season := ""
var _live_pieces: int = 0
var _ring_style: StyleBoxFlat
var _gold_style: StyleBoxFlat
var _leaf_tex: Texture2D
var _gold_leaf_tex: Texture2D
## Zadnji pop je bio zlatni (testovi).
var last_golden: bool = false


func _init() -> void:
	name = "BushBurst"
	ring = Panel.new()
	ring.name = "Ring"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := UiRun.BUSH_BURST_RING
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = UiRun.CHIP_BG
	s.set_border_width_all(UiRun.BUSH_BURST_RING_W)
	s.set_corner_radius_all(int(d * 0.5))
	s.corner_detail = 16
	ring.add_theme_stylebox_override("panel", s)
	_ring_style = s
	_gold_style = s.duplicate() as StyleBoxFlat
	_gold_style.border_color = GOLDEN_RIM
	_gold_style.set_border_width_all(UiRun.BUSH_BURST_RING_W + 2)
	ring.size = Vector2(d, d)
	ring.pivot_offset = ring.size * 0.5
	add_child(ring)
	for i in UiRun.BUSH_LEAF_ANGLES.size():
		var leaf := Sprite2D.new()
		leaf.name = "Leaf%d" % i
		leaf.rotation_degrees = float(UiRun.BUSH_LEAF_ANGLES[i]) + 90.0
		add_child(leaf)
		leaves.append(leaf)
	_hide_all()


## Zajednički ScatterBurst (run_controller ga pravi u FlyLayeru i dijeli s PickupFx).
func bind_scatter(s: ScatterBurst) -> void:
	if scatter == s:
		return
	if scatter != null and scatter.piece_arrived.is_connected(_on_piece_arrived):
		scatter.piece_arrived.disconnect(_on_piece_arrived)
	scatter = s
	if scatter != null:
		scatter.piece_arrived.connect(_on_piece_arrived)


static func fly_count(kind: String, amount: int) -> int:
	return clampi(amount, 1, UiRun.BUSH_MAX_FLY_SPRITES) if kind == "coin" else clampi(amount, 1, SEED_FLYERS)


func _hide_all() -> void:
	ring.visible = false
	for n in leaves:
		n.visible = false


func _kill() -> void:
	for t in _tweens:
		if t != null and t.is_valid():
			t.kill()
	_tweens.clear()


## Broj vidljivih dijelova (test budžeta ≤ 12): prsten + listovi + komadi grma u letu.
func active_parts() -> int:
	var n := 1 if ring.visible else 0
	for c in leaves:
		if c.visible:
			n += 1
	return n + _live_pieces


## Na startu runa: teksture grma te sezone (svi oblici back / front, list) i T2 cvjetovi koji
## mogu izaći — oblici i cvjetovi u pozadinskom threadu, da ni start runa ni prvi grm ne čekaju disk.
func prepare(season_id: String) -> void:
	if season_id == _season:
		return
	_season = season_id
	RewardBush.warm(season_id)
	_leaf_tex = RewardBush.bush_texture(season_id, "leaf")
	_gold_leaf_tex = RewardBush.bush_texture(RewardBush.GOLDEN_LOOK, "leaf")
	for leaf in leaves:
		leaf.texture = _leaf_tex
	# Samo vrste koje mogu izaći (otključane; na čistom saveu Country Bloom = djetelina).
	var types: Array = GameState.get_active_season_spawn_types() if season_id == GameState.active_season_id \
		else SeedCatalog.types_for_season(season_id)
	RewardBush.warm_flowers(types)


## `at` = centar grma u trenutku prelaza (lokalno, HUD prostor). `target` = čip koji dobija
## nagradu; `type_id` = sjeme iz grma (ilustracija komada). Komadi prethodnog grma lete dalje.
func play(at: Vector2, season_id: String, kind: String, amount: int, target: Control, type_id: String = "") -> void:
	_kill()
	_hide_all()
	prepare(season_id)
	last_golden = false
	# FIX-TEL-6b: Reduce motion — bez prstena i lišća; nagrada i dalje stiže (jedan let).
	if UiMotion.fx():
		_play_ring(at, false)
		_play_leaves(at, false)
	_play_flyers(at, kind, amount, target, type_id)


## B1 · zlatni grm: veći pop sa zlatnim rubom i zlatnim listovima; sjeme leti u `seed_target`, a
## `coins` u `coin_target` (dva taga → dva reward_arrived). Reduce motion: samo let.
func play_golden(at: Vector2, season_id: String, type_id: String, seeds: int, seed_target: Control, coins: int, coin_target: Control) -> void:
	_kill()
	_hide_all()
	prepare(season_id)
	last_golden = true
	if UiMotion.fx():
		_play_ring(at, true)
		_play_leaves(at, true)
	_play_flyers(at, "seed", seeds, seed_target, type_id)
	if coins > 0:
		_play_flyers(at, "coin", coins, coin_target, "", GOLDEN_COIN_FLYERS)


func _play_ring(at: Vector2, golden: bool) -> void:
	ring.add_theme_stylebox_override("panel", _gold_style if golden else _ring_style)
	var end := GOLDEN_RING_SCALE if golden else 1.0
	ring.position = at - ring.size * 0.5
	ring.scale = Vector2.ONE * UiMotion.from_scale(0.4) * end
	ring.modulate.a = 1.0
	ring.visible = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector2.ONE * end, UiRun.BUSH_BURST_TIME).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, UiRun.BUSH_BURST_TIME)
	tw.chain().tween_callback(ring.hide)
	_tweens.append(tw)


func _play_leaves(at: Vector2, golden: bool) -> void:
	var tex := _gold_leaf_tex if golden and _gold_leaf_tex != null else _leaf_tex
	for i in leaves.size():
		var leaf := leaves[i]
		leaf.texture = tex
		var a := float(UiRun.BUSH_LEAF_ANGLES[i])
		var dist := float(UiRun.BUSH_LEAF_DIST[i % 2]) * (GOLDEN_RING_SCALE if golden else 1.0)
		leaf.position = at
		leaf.modulate.a = 1.0
		leaf.visible = true
		var dest := at + Vector2.from_angle(deg_to_rad(a)) * dist
		var tw := create_tween().set_parallel(true)
		tw.tween_property(leaf, "position", dest, UiRun.BUSH_BURST_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(leaf, "modulate:a", 0.0, UiRun.BUSH_BURST_TIME).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(leaf.hide)
		_tweens.append(tw)


## Svaki komad koji uleti u čip „otkuca" (reward_tick, ton se penje); zadnji poveća čip.
func _play_flyers(at: Vector2, kind: String, amount: int, target: Control, type_id: String, max_pieces: int = 99) -> void:
	if scatter == null:
		var own := ScatterBurst.new()
		add_child(own)
		own.prewarm(UiRun.BUSH_MAX_FLY_SPRITES)
		bind_scatter(own)
	var tag := BushTag.new()
	tag.kind = kind
	tag.amount = amount
	tag.type_id = type_id
	var coin := kind == "coin"
	var tex := UiAssets.get_chrome_icon("icon_coin") if coin else RewardBush.flower_texture(type_id)
	var size := PickupFx.PIECE_COIN if coin else PickupFx.PIECE_SEED
	tag.pieces = scatter.play(get_global_transform_with_canvas() * at, tex, mini(fly_count(kind, amount), max_pieces), target, size, tag)
	_live_pieces += tag.pieces


func _on_piece_arrived(tag: Variant, _index: int, last: bool) -> void:
	if not (tag is BushTag):
		return
	var b := tag as BushTag
	if b.pieces > 0:
		_live_pieces = maxi(0, _live_pieces - 1)
	if last:
		reward_arrived.emit(b.kind, b.amount, b.type_id)


## Prekine prsten, listove i komade grma (novi run / revive).
func clear() -> void:
	_kill()
	_hide_all()
	_live_pieces = 0


## Čip dobije nagradu: 1 → 1,08 → 1 za 0,18 s (= ScatterBurst.bump_chip).
static func bump_chip(c: Control) -> void:
	ScatterBurst.bump_chip(c)
