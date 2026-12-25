class_name ScatterBurst
extends Node2D

## FIX-TEL-8 · zajedničko „rasipanje" nagrade (generalizovan let iz grma, RunBushFx 2026-11):
## N komada (samo ilustracija — novčić, sjeme, cvijet; bez diska, pilule ili pozadine) se
## raspu lepezom oko izvora (0,16 s, ease-out, mali nagib), kratko zastanu pa lukom odlete
## do brojača (0,35 s, sine-in, skala → 0,7). Svaki komad koji stigne „otkuca" (reward_tick);
## zadnji kratko poveća čip (1 → 1,08 → 1). Koristi ga run (novčić, sjeme, grm) i Home
## polje (berba: novčići + sjeme). Reduce motion: jedan komad, bez lepeze, ravno do čipa.
##
## Koordinate: `at_screen` je tačka na EKRANU (viewport), npr. za čvor u svijetu runa
## `node.get_global_transform_with_canvas().origin`, za Control `get_global_transform_with_canvas()
## * (size * 0.5)`. Čip se čita isto, pa izvor, čip i ovaj čvor smiju biti u različitim
## CanvasLayerima / kamerama (pod uslovom da je ovaj čvor iznad oba).
## Bazen: Sprite2D se prave unaprijed (prewarm) i vraćaju poslije leta — nijedan _draw po
## frejmu, nijedan novi čvor po pickupu kad je bazen zagrijan. Budžet živih komada je
## MAX_LIVE; preko toga se broj komada smanjuje (nagrada se uvijek javi kroz piece_arrived).

## (tag, index, last) — tag je ono što je pozivalac dao (npr. "coin" ili type_id).
signal piece_arrived(tag: Variant, index: int, last: bool)

const MAX_LIVE := 24
const MAX_PER_BURST := 6
const SPREAD_TIME := 0.16
const HOLD := 0.05
const STAGGER := 0.045
const FLY_TIME := 0.35
const FLY_ARC := 140.0
const END_SCALE := 0.7
const FAN_FROM := -160.0
const FAN_TO := -20.0
const DIST_MIN := 64.0
const DIST_MAX := 112.0
const SINGLE_RISE := 70.0
const TILT_DEG := 16.0
const BUMP := 1.08
const BUMP_TIME := 0.18

## Tajming po instanci (build 24 #17: let nadogradnje 0,45 s, razmak 0,05 s). Podrazumijevano
## = konstante iznad, pa run, grm i Home polje lete kao i prije.
var spread_time: float = SPREAD_TIME
var hold_time: float = HOLD
var stagger: float = STAGGER
var fly_time: float = FLY_TIME

var _free: Array[Sprite2D] = []
var _live: int = 0
var _tweens: Array[Tween] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "ScatterBurst"
	z_index = 40
	_rng.randomize()


## Zagrij bazen (pozovi na startu runa / otvaranju polja, ne u frejmu pickupa).
func prewarm(n: int = 12) -> void:
	while _free.size() + _live < n:
		_free.append(_make_sprite())


func active_pieces() -> int:
	return _live


func clear() -> void:
	for t in _tweens:
		if t != null and t.is_valid():
			t.kill()
	_tweens.clear()
	for c in get_children():
		var s := c as Sprite2D
		if s != null and s.visible:
			_release(s)
	_live = 0


## Pusti rasipanje. `tex` = ilustracija bez pozadine, `count` = koliko komada (ograničeno na
## MAX_PER_BURST i budžet), `target` = čip / brojač koji dobija nagradu (null → let prema gore),
## `size_px` = veća stranica komada. Vraća broj stvarno puštenih komada (0 → nagrada je
## odmah javljena kroz piece_arrived).
func play(at_screen: Vector2, tex: Texture2D, count: int, target: Control, size_px: float = 64.0, tag: Variant = null, tick: bool = true) -> int:
	var n := UiMotion.count(clampi(count, 1, MAX_PER_BURST))
	n = mini(n, MAX_LIVE - _live)
	if n <= 0 or tex == null:
		piece_arrived.emit(tag, 0, true)
		if target != null:
			bump_chip(target)
		return 0
	var inv := get_global_transform_with_canvas().affine_inverse()
	var at := inv * at_screen
	var dst := at + Vector2(0.0, -600.0)
	if target != null and is_instance_valid(target):
		dst = inv * (target.get_global_transform_with_canvas() * (target.size * 0.5))
	var base := size_px / float(maxi(1, maxi(tex.get_width(), tex.get_height())))
	var fx := UiMotion.fx()
	for i in n:
		var s := _take()
		s.texture = tex
		s.position = at
		s.rotation = 0.0
		s.scale = Vector2.ONE * base * (0.6 if fx else 1.0)
		s.modulate.a = 1.0
		s.visible = true
		var spot := _fan_spot(at, i, n) if fx else at
		var tilt := deg_to_rad(_rng.randf_range(-TILT_DEG, TILT_DEG)) if fx else 0.0
		var tw := create_tween()
		if fx:
			tw.set_parallel(true)
			tw.tween_property(s, "position", spot, spread_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(s, "scale", Vector2.ONE * base, spread_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(s, "rotation", tilt, spread_time)
			tw.set_parallel(false)
			tw.tween_interval(hold_time + stagger * float(i))
		var last := i == n - 1
		tw.tween_method(_arc.bind(s, spot, dst, base, tilt), 0.0, 1.0, fly_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(_arrive.bind(s, tag, i, last, target, tick))
		_tweens.append(tw)
	_prune_tweens()
	return n


## Ukupno trajanje rasipanja od n komada (za testove i usklađivanje brojača).
static func duration(n: int) -> float:
	if not UiMotion.fx():
		return FLY_TIME
	return SPREAD_TIME + HOLD + STAGGER * float(maxi(0, n - 1)) + FLY_TIME


## Isto kao duration(), ali s tajmingom ove instance.
func total_time(n: int) -> float:
	if not UiMotion.fx():
		return fly_time
	return spread_time + hold_time + stagger * float(maxi(0, n - 1)) + fly_time


func _fan_spot(at: Vector2, i: int, n: int) -> Vector2:
	if n == 1:
		return at + Vector2(_rng.randf_range(-24.0, 24.0), -SINGLE_RISE)
	var u := (float(i) + 0.5) / float(n)
	var a := deg_to_rad(lerpf(FAN_FROM, FAN_TO, u) + _rng.randf_range(-9.0, 9.0))
	return at + Vector2.from_angle(a) * _rng.randf_range(DIST_MIN, DIST_MAX)


func _arc(t: float, s: Sprite2D, src: Vector2, dst: Vector2, base: float, tilt: float) -> void:
	var p := src.lerp(dst, t)
	p.y -= sin(t * PI) * FLY_ARC * clampf(src.distance_to(dst) / 900.0, 0.35, 1.0)
	s.position = p
	s.rotation = lerpf(tilt, 0.0, t)
	s.scale = Vector2.ONE * lerpf(1.0, END_SCALE, t) * base


func _arrive(s: Sprite2D, tag: Variant, i: int, last: bool, target: Control, tick: bool) -> void:
	_release(s)
	if tick:
		Sfx.play("reward_tick")
	piece_arrived.emit(tag, i, last)
	if last and target != null:
		bump_chip(target)


## Čip dobije nagradu: 1 → 1,08 → 1 za 0,18 s (Reduce motion: bez odskoka).
static func bump_chip(c: Control) -> void:
	if c == null or not is_instance_valid(c):
		return
	c.pivot_offset = c.size * 0.5
	var old: Tween = c.get_meta("scatter_bump") if c.has_meta("scatter_bump") else null
	if old != null and old.is_valid():
		old.kill()
	var half := BUMP_TIME * 0.5
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2.ONE * UiMotion.peak(BUMP), half).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "scale", Vector2.ONE, half).set_ease(Tween.EASE_IN)
	c.set_meta("scatter_bump", t)


func _make_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.visible = false
	add_child(s)
	return s


func _take() -> Sprite2D:
	_live += 1
	if _free.is_empty():
		return _make_sprite()
	return _free.pop_back()


func _release(s: Sprite2D) -> void:
	if not s.visible:
		return
	s.visible = false
	_live = maxi(0, _live - 1)
	_free.append(s)


func _prune_tweens() -> void:
	if _tweens.size() < 32:
		return
	var keep: Array[Tween] = []
	for t in _tweens:
		if t != null and t.is_valid() and t.is_running():
			keep.append(t)
	_tweens = keep
