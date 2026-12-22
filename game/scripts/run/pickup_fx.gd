class_name PickupFx
extends Node2D

## Dodir pickupa sa Pipom (design_handoff_run_pickups · pickup_fx.json). Pickup na stazi nestaje
## čim ga Pip / magnet dotakne (brojanje je odmah, kao prije), a ovaj čvor preuzima njegov izgled:
##   1. let do Pipa — luk do tačke C (nos / šape), 0,12–0,2 s, quad_in, skala → 0,85;
##   2. događaj (coin_n1…n5, seed_r1…r3[_twin]) — sprite-ovi s ključevima x / y / s / sx / sy / r / a,
##      sidra C i B prate Pipa svaki frejm; z 0…5 je redoslijed MEĐU njima. Build 22 (izmjena 13):
##      cijeli dodir (let + događaj) je IZNAD cijelog Pipa (Z_ABOVE_PIP) — ranije je z < 2 išao ispod
##      Pipa, a „iznad“ (z 11) je i dalje bio ispod glave (z 12+), pa je glava pokrivala coin;
##   3. FIX-TEL-8a: nagrada se RASPE pored Pipa i odleti do čipa (ScatterBurst — isti let kao
##      grm): samo ilustracija (icon_coin / sadnica tog sjemena), bez pilule i pozadine. Novčić u
##      seriji daje n komada (n = streak, max 5), twin sjeme 2. Broj na čipu raste kad stigne
##      zadnji komad (reward_arrived).
## Svi sprite-ovi su iz bazena (Sprite2D iz jednog atlasa), samo transformi — nijedan _draw po frejmu,
## nijedan novi čvor po dodiru kad se bazen zagrije. Ključevi su unaprijed „kompajlirani" u
## PackedFloat32Array (PickupArt.events()), pa jedan _process za sve dodire ne čita Dictionary.

signal touch_started(touch: Touch)
## Zadnji komad rasipanja je stigao u čip (ili je nagrada javljena odmah — budžet / bez čipa).
signal reward_arrived(touch: Touch)

## Build 22: nijedan sloj više nije ispod Pipa (bio [0, 1] — sjeme u letu i zemlja ispod njega).
const UNDER_Z := []
## Iznad svakog dijela Pipa (PipVisual z 10 + dijelovi rig-a relativno do ~+16 sa skinom) — test
## run_pickups_smoke provjerava da je zaista iznad najvišeg.
const Z_ABOVE_PIP := 40
## Rasipanje kreće malo iznad tačke C (nos / šape), kao nekad pilula.
const BURST_LIFT := 40.0
## Veća stranica komada u letu (= novčić iz grma, UiRun.BUSH_FLY_SIZE); sadnica je viša od novčića.
const PIECE_COIN := 64.0
const PIECE_SEED := 84.0


## Jedan sprite iz bazena (sloj po z) i šta trenutno nosi.
class Slot:
	var node: Sprite2D
	var z: int
	var tex: Texture2D = null
	var base: float = 1.0


## Jedan dodir: let, događaj, rasipanje.
class Touch:
	var is_coin: bool = true
	var type_id: String = ""
	var rarity: int = 1
	var amount: int = 1
	var s0: Vector2
	var side: float = 1.0
	var t0: float = 0.0
	var tf: float = 0.15
	var te: float = 0.0
	var started: bool = false
	var streak: int = 0
	var ev_id: String = ""
	var ev: PickupArt.CEvent = null
	var slots: Array = []
	var fly: Array = [null, null, null]
	var sapling: Texture2D = null
	var bloom: Texture2D = null
	## Rasipanje pušteno (komada: pieces; 0 = nagrada javljena odmah).
	var launched: bool = false
	var pieces: int = 0


var player: Node2D
var fly_layer: Node
var coin_target: Control
var seed_target: Control
## Zajednički ScatterBurst (FlyLayer, iznad HUD-a) — dijele ga pickupi i grm (jedan budžet).
var scatter: ScatterBurst

var _under: Node2D
var _layers: Array[Node2D] = []
var _free: Array = []
var _touches: Array[Touch] = []
var _clock: float = 0.0
var _last_coin_te: float = -9.0
var _streak: int = 0
var _pull: float = 0.0
var _anchor_c: Vector2
var _anchor_b: Vector2
var _fly_tmin: float = 0.12
var _fly_tmax: float = 0.2
var _fly_arc: float = 0.22
var _fly_scale_end: float = 0.85
var _streak_window: float = 0.6
var _streak_max: int = 5
var _tex_coin: Texture2D
var _tex_soil: Texture2D
var _icon_coin: Texture2D
var _max_sprites: int = 0
var _live_sprites: int = 0
var _max_pieces: int = 0


## `under` = prazan Node2D odmah ISPRED Playera u stablu (od build 22 prazan — UNDER_Z); ovaj
## čvor stoji odmah IZA Playera, na Z_ABOVE_PIP — iznad cijelog Pipa. `p_scatter` = zajednički ScatterBurst
## (null → napravi se vlastiti u `p_fly_layer`).
func setup(p_player: Node2D, under: Node2D, p_fly_layer: Node, coin: Control, seed: Control, p_scatter: ScatterBurst = null) -> void:
	player = p_player
	_under = under
	z_index = Z_ABOVE_PIP
	fly_layer = p_fly_layer
	coin_target = coin
	seed_target = seed
	scatter = p_scatter
	if scatter == null and fly_layer != null:
		scatter = ScatterBurst.new()
		fly_layer.add_child(scatter)
	if scatter != null:
		scatter.piece_arrived.connect(_on_piece_arrived)
	var d := PickupArt.data()
	_anchor_c = PickupArt.anchor("C")
	_anchor_b = PickupArt.anchor("B")
	var fly: Dictionary = d.get("magnet", {}).get("fly", {})
	_fly_tmin = float(fly.get("t_min", 0.12))
	_fly_tmax = float(fly.get("t_max", 0.2))
	_fly_arc = float(fly.get("arc", 0.22))
	_fly_scale_end = float(fly.get("scale_end", 0.85))
	_streak_window = float(d.get("streak", {}).get("window", 0.6))
	_streak_max = int(d.get("streak", {}).get("max", 5))
	_tex_coin = PickupArt.tex("coin")
	_tex_soil = PickupArt.tex("soil")
	_icon_coin = UiAssets.get_chrome_icon("icon_coin")
	PickupArt.events()
	for z in 6:
		var parent: Node2D = _under if z in UNDER_Z else self
		var n := Node2D.new()
		n.name = "Z%d" % z
		parent.add_child(n)
		_layers.append(n)
		_free.append([])


## Zagrije bazen (prvi dodir u runu ne smije praviti čvorove). `pieces` = komadi rasipanja
## (zajednički bazen; puni budžet ScatterBurst.MAX_LIVE → nijedan novi čvor ni u najgorem slučaju).
func prewarm(per_layer: int = 6, pieces: int = ScatterBurst.MAX_LIVE) -> void:
	for z in 6:
		for i in per_layer:
			var s := Sprite2D.new()
			s.visible = false
			_layers[z].add_child(s)
			(_free[z] as Array).append(s)
	if scatter != null:
		scatter.prewarm(pieces)


## Ilustracija sjemena u letu (sadnica tipa, ista kao na stazi i u poruci) — bez diska.
static func seed_piece(type_id: String) -> Texture2D:
	var tex := PickupArt.plant(type_id, 1)
	return tex if tex != null else UiAssets.get_chrome_icon("icon_seed")


func start_coin(at_global: Vector2) -> void:
	var t := Touch.new()
	_start(t, at_global)


func start_seed(type_id: String, rarity: int, amount: int, at_global: Vector2) -> void:
	var t := Touch.new()
	t.is_coin = false
	t.type_id = type_id
	t.rarity = clampi(rarity, 1, 3)
	t.amount = amount
	t.sapling = PickupArt.plant(type_id, 1)
	t.bloom = PickupArt.plant(type_id, 3)
	_start(t, at_global)


## Snaga trzaja magnetnog kruga (0…1) — prvih 0,1 s leta.
func get_pull() -> float:
	return _pull


func active_touches() -> int:
	return _touches.size()


## Najviše sprite-ova dodira (let + događaj) u jednom frejmu; komadi rasipanja su u max_pieces().
func max_sprites() -> int:
	return _max_sprites


func max_pieces() -> int:
	return _max_pieces


## Prekine dodire i komade u letu (novi run / revive — brojači se tada ionako resetuju).
func clear() -> void:
	for t in _touches:
		_release_all(t)
	_touches.clear()
	if scatter != null:
		scatter.clear()


func _start(t: Touch, at_global: Vector2) -> void:
	if player == null:
		return
	t.s0 = to_local(at_global) - player.position
	t.tf = lerpf(_fly_tmin, _fly_tmax, clampf(t.s0.distance_to(_anchor_c) / 232.0, 0.0, 1.0))
	if is_zero_approx(t.s0.x):
		t.side = 1.0 if _touches.size() % 2 == 0 else -1.0
	else:
		t.side = signf(t.s0.x)
	t.t0 = _clock
	t.te = _clock + t.tf
	_touches.append(t)


func _process(delta: float) -> void:
	if player == null:
		return
	_clock += delta
	_pull = 0.0
	_live_sprites = 0
	if _touches.is_empty():
		return
	var pip := player.position
	var i := _touches.size() - 1
	while i >= 0:
		var t: Touch = _touches[i]
		if _update(t, pip):
			_release_all(t)
			_touches.remove_at(i)
		i -= 1
	_max_sprites = maxi(_max_sprites, _live_sprites)
	if scatter != null:
		_max_pieces = maxi(_max_pieces, scatter.active_pieces())


func _update(t: Touch, pip: Vector2) -> bool:
	if _clock < t.te:
		_update_flight(t, pip)
		return false
	if not t.started:
		_begin_event(t)
	var e := _clock - t.te
	var ev := t.ev
	var sprites := ev.sprites
	for k in sprites.size():
		var sp: PickupArt.CSpr = sprites[k]
		var slot: Slot = t.slots[k]
		if e < sp.t0 or e > sp.t1:
			if slot != null and e > sp.t1:
				_release(slot)
				t.slots[k] = null
			continue
		var fresh := slot == null
		if fresh:
			slot = _take(sp.z)
			t.slots[k] = slot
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
			tex = t.sapling
		elif kind == PickupArt.KIND_BLOOM:
			tex = t.bloom
		if tex != slot.tex:
			_set_tex(slot, tex, kind != PickupArt.KIND_ATLAS)
		# Ispečene staze: dva uzorka i linearno miješanje (PickupArt._bake); jedan upis
		# transforma umjesto tri (pozicija, skala, rotacija), alfa samo kad se mijenja.
		var b := sp.baked
		var fpos := (e - sp.t0) * PickupArt.BAKE_HZ
		var i0 := mini(int(fpos), sp.baked_n - 1)
		var i1 := mini(i0 + 1, sp.baked_n - 1)
		var fr := fpos - float(i0)
		var o0 := i0 * 7
		var o1 := i1 * 7
		var s := lerpf(b[o0 + 2], b[o1 + 2], fr) * slot.base
		slot.node.transform = Transform2D(
			deg_to_rad(lerpf(b[o0 + 5], b[o1 + 5], fr)),
			Vector2(s * lerpf(b[o0 + 3], b[o1 + 3], fr), s * lerpf(b[o0 + 4], b[o1 + 4], fr)),
			0.0,
			pip + (_anchor_b if sp.at_b else _anchor_c) + Vector2(lerpf(b[o0], b[o1], fr), lerpf(b[o0 + 1], b[o1 + 1], fr))
		)
		if fresh:
			slot.node.modulate = sp.tint
		if not sp.alpha_const or fresh:
			slot.node.modulate.a = clampf(lerpf(b[o0 + 6], b[o1 + 6], fr), 0.0, 1.0)
		_live_sprites += 1
	if not t.launched and e >= ev.hud_t0:
		_launch_burst(t)
	return t.launched and e >= ev.length


func _begin_event(t: Touch) -> void:
	t.started = true
	for k in 3:
		if t.fly[k] != null:
			_release(t.fly[k])
			t.fly[k] = null
	if t.is_coin:
		_streak = mini(_streak + 1, _streak_max) if t.te - _last_coin_te <= _streak_window else 1
		_last_coin_te = t.te
		t.streak = _streak
		t.ev_id = "coin_n%d" % _streak
	else:
		t.ev_id = "seed_r%d%s" % [t.rarity, "_twin" if t.amount >= 2 else ""]
	var evs := PickupArt.events()
	t.ev = evs.get(t.ev_id)
	if t.ev == null:
		t.ev = evs.get("coin_n1" if t.is_coin else "seed_r1")
	t.slots.resize(t.ev.sprites.size())
	t.slots.fill(null)
	touch_started.emit(t)


func _update_flight(t: Touch, pip: Vector2) -> void:
	var el := _clock - t.t0
	if el < 0.1:
		_pull = maxf(_pull, 1.0 - el / 0.1)
	var u := clampf(el / t.tf, 0.0, 1.0)
	u *= u  # quad_in
	var dv := _anchor_c - t.s0
	var dd := maxf(dv.length(), 1.0)
	var n := Vector2(-dv.y, dv.x) * (t.side / dd)
	var p := pip + t.s0 + dv * u + n * (_fly_arc * dd * sin(PI * u))
	var sc := lerpf(1.0, _fly_scale_end, u)
	if t.is_coin:
		var c := _fly_slot(t, 0, 2, _tex_coin, false)
		c.node.position = p
		c.node.scale = Vector2(sc, sc)
		_live_sprites += 1
		return
	var so := _fly_slot(t, 0, 0, _tex_soil, false)
	so.node.position = p + Vector2(0.0, 18.0 * sc)
	so.node.scale = Vector2(sc, sc)
	var sa := _fly_slot(t, 1, 1, t.sapling, true)
	sa.node.position = p + Vector2(0.0, 20.0 * sc)
	sa.node.scale = Vector2(sc, sc) * sa.base
	sa.node.rotation_degrees = -8.0 * sin(PI * u)
	_live_sprites += 2


func _fly_slot(t: Touch, k: int, z: int, tex: Texture2D, plant: bool) -> Slot:
	var slot: Slot = t.fly[k]
	if slot == null:
		slot = _take(z)
		t.fly[k] = slot
		_set_tex(slot, tex, plant)
	return slot


## Broj komada rasipanja: novčić = streak (1…5), sjeme = količina (twin 2).
static func piece_count(t: Touch) -> int:
	return clampi(t.streak, 1, 5) if t.is_coin else clampi(t.amount, 1, 2)


## Nagrada se raspe iznad Pipa (tačka C − BURST_LIFT) i odleti do čipa. Ako ScatterBurst nema
## mjesta (budžet) ili ga nema, nagrada se javi odmah — brojač nikad ne ostane na pola.
func _launch_burst(t: Touch) -> void:
	t.launched = true
	var target := coin_target if t.ev.hud_coin else seed_target
	if scatter == null:
		reward_arrived.emit(t)
		return
	var at := get_global_transform_with_canvas() * (player.position + _anchor_c - Vector2(0.0, BURST_LIFT))
	var tex := _icon_coin if t.is_coin else seed_piece(t.type_id)
	# Zvuk je već bio na dodiru (coin / run_seed) — komadi u letu ne „otkucavaju".
	t.pieces = scatter.play(at, tex, piece_count(t), target, PIECE_COIN if t.is_coin else PIECE_SEED, t, false)


func _on_piece_arrived(tag: Variant, _index: int, last: bool) -> void:
	if last and tag is Touch:
		reward_arrived.emit(tag as Touch)


func _set_tex(slot: Slot, tex: Texture2D, plant: bool) -> void:
	slot.tex = tex
	slot.node.texture = tex
	if plant and tex != null:
		slot.node.offset = Vector2(0.0, -tex.get_size().y * 0.5)
		slot.base = PickupArt.plant_scale(tex)
	else:
		slot.node.offset = Vector2.ZERO
		slot.base = 1.0


func _take(z: int) -> Slot:
	var zz := clampi(z, 0, 5)
	var list: Array = _free[zz]
	var slot := Slot.new()
	slot.z = zz
	if list.is_empty():
		slot.node = Sprite2D.new()
		_layers[zz].add_child(slot.node)
	else:
		slot.node = list.pop_back()
	slot.node.visible = true
	slot.node.rotation = 0.0
	slot.node.scale = Vector2.ONE
	slot.node.modulate = Color.WHITE
	return slot


func _release(slot: Slot) -> void:
	if slot == null or not is_instance_valid(slot.node):
		return
	slot.node.visible = false
	(_free[slot.z] as Array).append(slot.node)


func _release_all(t: Touch) -> void:
	for k in t.slots.size():
		if t.slots[k] != null:
			_release(t.slots[k])
			t.slots[k] = null
	for k in 3:
		if t.fly[k] != null:
			_release(t.fly[k])
			t.fly[k] = null
