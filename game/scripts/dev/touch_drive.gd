class_name TouchDrive
extends RefCounted

## Pravi dodir u testovima (plan-ugradnje § 2 tačka 6, § 6.2; U0b): tap, držanje, povlačenje, bacanje
## i swipe kao PRAVI InputEventScreenTouch / InputEventScreenDrag kroz viewport — isti put kao prst na
## telefonu (_input čvorova pa GUI), ne pozivi signala ni gui_input.emit. Obrazac iz touch_scroll_smoke.
##
##   await TouchDrive.tap(tree, pos)                       # pritisak, 2 frejma, puštanje
##   await TouchDrive.drag(tree, from, to)                 # pritisak, 8 koraka (frejm po koraku), puštanje
##   await TouchDrive.fling(tree, from, to)                # brzo povlačenje i puštanje odmah (inercija)
##   await TouchDrive.swipe(tree, from, Vector2(-500, 0))  # povlačenje + čekanje da lista / pager stanu
##   TouchDrive.press(tree, pos) / move(tree, pos) / release(tree, pos) — dio po dio
##
## `phone = true` šalje dodir kroz Input.parse_input_event: Godot tada doda i emulirani miš
## (DEVICE_ID_EMULATION) prije svakog dodira, kao na telefonu (greske-katalog #60). Ako Input ne
## isporuči događaje, `phone_supported()` to kaže i test ide kroz viewport.
## Svaki događaj se broji u `sent` (testovi provjeravaju da je dodir zaista poslan).
## Zamke (u0b-shared.md § Za katalog): swipe huba mora završiti UNUTAR pagera (puštanje van njega
## otkaže swipe), Home kartica sezone je u `block_hub_swipe`, a dodir van viewporta ne stiže ni do _input.

## Prst ne miruje savršeno: korak povlačenja u frejmovima i headless pauza poslije puštanja.
const DRAG_STEPS := 8
const HOLD_FRAMES := 2
## Inercija liste / snap pagera traju ~0,5 s poslije puštanja (vrijeme, ne frejmovi: headless frejm
## traje djelić milisekunde).
const SETTLE_SEC := 1.2

static var sent: int = 0
static var phone: bool = false
static var _last: Vector2 = Vector2.ZERO
static var _down: bool = false


static func reset() -> void:
	sent = 0
	phone = false
	_down = false


static func is_down() -> bool:
	return _down


## Pozicije su uvijek u koordinatama kanvasa (get_global_rect kontrole). Kroz viewport idu takve
## (push_input, lokalne koordinate); kroz Input su koordinate prozora — pretvara root.get_final_transform
## (isti račun kao journal_detail_smoke._screen).
static func _push(tree: SceneTree, ev: InputEvent) -> void:
	sent += 1
	if phone:
		Input.parse_input_event(ev.xformed_by(tree.root.get_final_transform()))
		Input.flush_buffered_events()
	else:
		tree.root.push_input(ev, true)


static func press(tree: SceneTree, pos: Vector2, index: int = 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = true
	_last = pos
	_down = true
	_push(tree, ev)


static func move(tree: SceneTree, pos: Vector2, index: int = 0, dt: float = 1.0 / 60.0) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	ev.relative = pos - _last
	ev.velocity = (pos - _last) / maxf(dt, 0.001)
	ev.screen_relative = ev.relative
	ev.screen_velocity = ev.velocity
	_last = pos
	_push(tree, ev)


static func release(tree: SceneTree, pos: Vector2, index: int = 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = false
	_last = pos
	_down = false
	_push(tree, ev)


static func frames(tree: SceneTree, n: int) -> void:
	for _i in n:
		await tree.process_frame


static func wait(tree: SceneTree, sec: float) -> void:
	await tree.create_timer(sec).timeout


## Tap bez pomaka: pritisak, `hold` frejmova, puštanje, pa 2 frejma da GUI i tweenovi odrade.
static func tap(tree: SceneTree, pos: Vector2, hold: int = HOLD_FRAMES) -> void:
	press(tree, pos)
	await frames(tree, hold)
	release(tree, pos)
	await frames(tree, 2)


## Prst dolje, `steps` pomaka (po jedan u frejmu), prst gore na `to`.
## `hold_sec` = koliko prst miruje prije puštanja (TouchScroller: prst stajao > 0,08 s → bez inercije).
static func drag(tree: SceneTree, from: Vector2, to: Vector2, steps: int = DRAG_STEPS, hold_sec: float = 0.0) -> void:
	press(tree, from)
	await tree.process_frame
	for i in range(1, steps + 1):
		move(tree, from.lerp(to, float(i) / float(maxi(1, steps))))
		await tree.process_frame
	if hold_sec > 0.0:
		await wait(tree, hold_sec)
	release(tree, to)
	await tree.process_frame


## Brzo bacanje: pomaci kratkih razmaka u STVARNOM vremenu (≥ 1 ms), puštanje odmah — brzina je
## velika i lista ide dalje sama (TouchScroller inercija).
static func fling(tree: SceneTree, from: Vector2, to: Vector2, steps: int = 6) -> void:
	press(tree, from)
	await tree.process_frame
	for i in range(1, steps + 1):
		var t0 := Time.get_ticks_usec()
		move(tree, from.lerp(to, float(i) / float(maxi(1, steps))))
		await tree.process_frame
		# Headless frejm je kraći od milisekunde: TouchScroller ne računa brzinu ispod 0,5 ms.
		while Time.get_ticks_usec() - t0 < 4000:
			await tree.process_frame
	release(tree, to)
	await tree.process_frame


## Povlačenje od `from` za `delta`, pa čekanje SETTLE_SEC da lista / pager stanu.
static func swipe(tree: SceneTree, from: Vector2, delta: Vector2, steps: int = DRAG_STEPS) -> void:
	await drag(tree, from, from + delta, steps)
	await wait(tree, SETTLE_SEC)


## Čekaj da lista stane poslije poteza (greske-katalog #532). Inercija TouchScrollera ima brzinu prsta iz zadnjih
## pomaka: kad frejmovi zapnu (pravi renderer pod opterećenjem), brzina zna skočiti do FLING_MAX (6000 px/s), pa
## lista ode ~1300 px i traje duže od SETTLE_SEC. Stala je kad je vrijednost ista STILL_FRAMES frejmova zaredom i
## bar STILL_MSEC. false = nije stala za `max_sec`.
const STILL_FRAMES := 6
const STILL_MSEC := 150


static func settle(tree: SceneTree, scroll: ScrollContainer, max_sec: float = 4.0) -> bool:
	var t0 := Time.get_ticks_msec()
	var last := Vector2i(scroll.scroll_horizontal, scroll.scroll_vertical)
	var still_at := t0
	var still := 0
	while Time.get_ticks_msec() - t0 < int(max_sec * 1000.0):
		await tree.process_frame
		var now := Vector2i(scroll.scroll_horizontal, scroll.scroll_vertical)
		if now != last:
			last = now
			still = 0
			still_at = Time.get_ticks_msec()
			continue
		still += 1
		if still >= STILL_FRAMES and Time.get_ticks_msec() - still_at >= STILL_MSEC:
			return true
	return false


## Je li `c` u kadru liste: pravougaonik kontrole smanjen za `inset` px sa svake strane je unutar liste.
static func in_view(scroll: ScrollContainer, c: Control, inset: float = 0.0) -> bool:
	return c.is_visible_in_tree() and scroll.get_global_rect().encloses(c.get_global_rect().grow(-inset))


## Dovedi `c` u kadar liste (ScrollContainer.ensure_control_visible) i sačekaj da lista stane. Za tap poslije
## skrola: test provjerava tap, a ne gdje je inercija stala. true = kontrola je u kadru.
static func bring_into_view(tree: SceneTree, scroll: ScrollContainer, c: Control, inset: float = 0.0) -> bool:
	if in_view(scroll, c, inset):
		return true
	if not scroll.is_ancestor_of(c):
		return false
	scroll.ensure_control_visible(c)
	await frames(tree, 2)
	await settle(tree, scroll, 2.0)
	return in_view(scroll, c, inset)


## Isporučuje li Input.parse_input_event dodir do viewporta (ovaj proces, ovaj DisplayServer).
## Probni čvor sluša _input; poziv ne ostavlja ništa iza sebe.
static func phone_supported(tree: SceneTree) -> bool:
	var probe := _Probe.new()
	tree.root.add_child(probe)
	var ev := InputEventScreenTouch.new()
	ev.index = 7
	ev.position = Vector2(1, 1)
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	var up := ev.duplicate() as InputEventScreenTouch
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	var ok := probe.got > 0
	probe.queue_free()
	return ok


class _Probe extends Node:
	var got: int = 0

	func _input(event: InputEvent) -> void:
		if event is InputEventScreenTouch and (event as InputEventScreenTouch).index == 7:
			got += 1
