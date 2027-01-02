class_name Guide
extends RefCounted

## FIX-TEL-6e (2026-12-08): vodič kroz igru — kratke lekcije s reflektorom na stvar o kojoj
## govore (GuideOverlay). Svaka lekcija se pokaže jednom (GameState.guide_should_show / mark_seen,
## save „guide_seen"); Settings → Reset tutorial ih vraća.
##
## Testovi i dev alati (-s skripta) ih NE vide, osim ako traže: inače bi overlay presretao dodire
## u desetinama postojećih smoke testova. MM_GUIDE=1 uključi, MM_GUIDE=0 isključi; force_enabled
## iz koda (test vodiča).

static var force_enabled: int = -1
static var active: GuideOverlay = null
## P11-B: lekcija prekinuta odlaskom sa stranice → id → naslov koraka od kojeg nastavlja.
static var resume: Dictionary = {}


static func enabled() -> bool:
	if force_enabled >= 0:
		return force_enabled == 1
	var env := OS.get_environment("MM_GUIDE")
	if env == "1":
		return true
	if env == "0":
		return false
	for a in OS.get_cmdline_args():
		if a == "--script" or a == "-s":
			return false
	return true


static func is_running() -> bool:
	return active != null and is_instance_valid(active) and active.is_inside_tree()


static func should(id: String) -> bool:
	if not enabled() or is_running():
		return false
	var gs := _gs()
	return gs != null and bool(gs.call("guide_should_show", id))


static func mark(id: String) -> void:
	var gs := _gs()
	if gs != null:
		gs.call("guide_mark_seen", id)


## Pokreni lekciju `id` iznad `host` (scena / stranica — overlay umire s njom). Koraci: vidi
## GuideOverlay.start. Vraća overlay ili null (već viđeno, isključeno, druga lekcija u toku).
static func start(host: Node, id: String, steps: Array) -> GuideOverlay:
	if not should(id) or host == null or not host.is_inside_tree() or steps.is_empty():
		return null
	var from := 0
	if resume.has(id):
		var title := str(resume[id])
		resume.erase(id)
		for i in steps.size():
			if str((steps[i] as Dictionary).get("title", "")) == title:
				from = i
				break
	active = GuideOverlay.start(host, id, steps.slice(from) if from > 0 else steps)
	return active


static func _gs() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	return loop.root.get_node_or_null("GameState") if loop != null and loop.root != null else null


## Rect kontrole u koordinatama viewporta (overlay je u CanvasLayeru, bez transforma).
static func rect_of(c: CanvasItem) -> Rect2:
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return Rect2()
	if c is Control:
		var ctl := c as Control
		var xf := ctl.get_global_transform_with_canvas()
		# Build 24 · K11 (katalog #170): omeđujući pravougaonik transformisanog recta. Zrcaljen čvor
		# (traka napretka ljevaka, scale.x < 0) — `get_scale()` tada vrati minus na Y (zrcaljenje
		# čita kao okret 180°), pa `size * get_scale()` daje pogrešan pravougaonik.
		return xf * Rect2(Vector2.ZERO, ctl.size)
	var n := c as Node2D
	if n != null:
		return Rect2(n.get_global_transform_with_canvas().origin, Vector2.ZERO)
	return Rect2()


## Unija više rectova (prazni se preskaču).
static func union(rects: Array) -> Rect2:
	var out := Rect2()
	var first := true
	for r in rects:
		var rr: Rect2 = r
		if rr.size == Vector2.ZERO and rr.position == Vector2.ZERO:
			continue
		out = rr if first else out.merge(rr)
		first = false
	return out
