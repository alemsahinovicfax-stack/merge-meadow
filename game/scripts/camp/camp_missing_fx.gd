class_name CampMissingFx
extends RefCounted

## FIX-TEL-9d · oznaka „ovo fali za boost" — Camp čip, duh čip i coin čip u hubu dijele isti
## izgled i ritam: roza prsten (UiCamp.MISSING_RING) koji blinka 3× pa ostaje upaljen + shake
## −12 / 12 / −8 / 8 / 0 (0,32 s). Reduce motion: prsten odmah stalno upaljen, bez blinka i shakea.

const RING_NAME := "MissingRing"
const META_SHAKE_TW := "missing_shake_tw"
const META_SHAKE_X0 := "missing_shake_x0"
const META_RING_TW := "missing_ring_tw"


## Pomak shakea u trenutku `u` (0..1): linearno kroz 0 → −12 → 12 → −8 → 8 → 0.
static func shake_offset(u: float) -> float:
	var pts := UiCamp.MISSING_SHAKE
	var n := pts.size()
	var f := clampf(u, 0.0, 1.0) * float(n)
	var i := mini(int(f), n - 1)
	var a := 0.0 if i == 0 else pts[i - 1]
	return lerpf(a, pts[i], f - float(i))


## Prsten kao dijete `host` (ime RING_NAME). Raspored (rect) postavlja vlasnik: CampStashChip u
## NOTIFICATION_SORT_CHILDREN, duh čip preko sidara, hub ručno (top_level).
static func ensure_ring(host: Control, radius: int) -> Panel:
	var ring := host.get_node_or_null(RING_NAME) as Panel
	if ring != null:
		return ring
	ring = Panel.new()
	ring.name = RING_NAME
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", UiCamp.missing_ring_style(radius))
	host.add_child(ring)
	return ring


static func ring_of(host: Node) -> Panel:
	if host == null or not is_instance_valid(host):
		return null
	return host.get_node_or_null(RING_NAME) as Panel


static func has_ring(host: Node) -> bool:
	var ring := ring_of(host)
	return ring != null and ring.visible


## Prsten se upali i blinka MISSING_BLINKS puta (s Reduce motion samo upaljen).
static func blink_in(ring: Panel) -> Tween:
	if ring == null:
		return null
	_kill_meta_tween(ring, META_RING_TW)
	ring.visible = true
	ring.modulate.a = 1.0
	if not UiMotion.fx() or not ring.is_inside_tree():
		return null
	var tw := ring.create_tween()
	for _i in UiCamp.MISSING_BLINKS:
		tw.tween_property(ring, "modulate:a", UiCamp.MISSING_BLINK_LOW, UiCamp.T_MISSING_BLINK)
		tw.tween_property(ring, "modulate:a", 1.0, UiCamp.T_MISSING_BLINK)
	ring.set_meta(META_RING_TW, tw)
	return tw


static func fade_out(ring: Panel, animated: bool, sec: float = UiCamp.T_MISSING_OUT) -> void:
	if ring == null or not is_instance_valid(ring):
		return
	_kill_meta_tween(ring, META_RING_TW)
	if not animated or not ring.is_inside_tree() or not ring.visible:
		ring.visible = false
		ring.modulate.a = 1.0
		return
	var tw := ring.create_tween()
	tw.tween_property(ring, "modulate:a", 0.0, sec)
	tw.tween_callback(func() -> void:
		ring.visible = false
		ring.modulate.a = 1.0
	)
	ring.set_meta(META_RING_TW, tw)


## Shake kontrole (position:x). U kontejneru se na kraju vraća x i roditelj ponovo raspoređuje
## (kontejner bi ionako resetovao poziciju). `follow` se pomjera zajedno (npr. top_level prsten).
static func shake(target: Control, follow: Control = null) -> Tween:
	if target == null or not target.is_inside_tree() or not UiMotion.fx():
		return null
	stop_shake(target)
	var x0 := target.position.x
	var fx0 := follow.position.x if follow != null else 0.0
	target.set_meta(META_SHAKE_X0, x0)
	var tw := target.create_tween()
	tw.tween_method(func(u: float) -> void:
		var dx := shake_offset(u)
		target.position.x = x0 + dx
		if follow != null and is_instance_valid(follow):
			follow.position.x = fx0 + dx
	, 0.0, 1.0, UiCamp.T_MISSING_SHAKE)
	tw.tween_callback(func() -> void:
		_end_shake(target)
		if follow != null and is_instance_valid(follow):
			follow.position.x = fx0
	)
	target.set_meta(META_SHAKE_TW, tw)
	return tw


static func is_shaking(target: Node) -> bool:
	if target == null or not target.has_meta(META_SHAKE_TW):
		return false
	var tw := target.get_meta(META_SHAKE_TW) as Tween
	return tw != null and tw.is_valid() and tw.is_running()


static func stop_shake(target: Control) -> void:
	if target == null or not is_instance_valid(target) or not target.has_meta(META_SHAKE_TW):
		return
	_kill_meta_tween(target, META_SHAKE_TW)
	_end_shake(target)


static func _end_shake(target: Control) -> void:
	if not is_instance_valid(target):
		return
	if target.has_meta(META_SHAKE_X0):
		target.position.x = float(target.get_meta(META_SHAKE_X0))
		target.remove_meta(META_SHAKE_X0)
	if target.has_meta(META_SHAKE_TW):
		target.remove_meta(META_SHAKE_TW)
	var parent := target.get_parent() as Container
	if parent != null:
		parent.queue_sort()


static func _kill_meta_tween(node: Node, key: String) -> void:
	if not node.has_meta(key):
		return
	var tw := node.get_meta(key) as Tween
	if tw != null and tw.is_valid():
		tw.kill()
	node.remove_meta(key)
