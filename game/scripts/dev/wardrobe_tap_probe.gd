extends SceneTree

## Ormar, redizajn 2027-01: gdje ide vrijeme tapa (obuci odmah). Po skinu mjeri odvojeno:
##   apply — GameState.apply_wardrobe bez slušalaca · svaki slušalac cosmetics_changed posebno ·
##   koraci Ormara (_snapshot, _sync_cards, _refresh_stage, toast, zvuk) · cijeli pick.
## Ispis: „WTP <skin> <dio> <ms>" i „WTP_SUM {json}" (prosjek po dijelu).
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/wardrobe_tap_probe.gd
## Bez statičkih tipova za klase koje vide GameState (-s skripta, greske-katalog #250).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PIPS: Array[String] = ["pip_blossom", "pip_sky", "pip_frost", "pip_lantern", "pip_acorn", "pip_honey"]

var _gs: Node
var _w: Node
var _sum: Dictionary = {}
var _backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _add(key: String, ms: float, skin: String) -> void:
	if not _sum.has(key):
		_sum[key] = []
	(_sum[key] as Array).append(ms)
	print("WTP %s %s %.2f" % [skin, key, ms])


func _ms(t: int) -> float:
	return float(Time.get_ticks_usec() - t) / 1000.0


func _want(skin: String) -> Dictionary:
	var want := {}
	for sid in CosmeticCatalog.slot_ids():
		var eq := str(_gs.call("get_equipped_cosmetic", sid))
		if not eq.is_empty():
			want[sid] = eq
	want["pip_skin"] = skin
	return want


func _run() -> void:
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	var cos: Object = _gs.get("cosmetics")
	var owned := {"meadow_sunset": true}
	for id in PIPS:
		owned[id] = true
	cos.set("owned", owned)
	cos.set("equipped", {})
	cos.set("wardrobe_seen", 99)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	for _i in 14:
		await process_frame
	var hub := get_nodes_in_group("meta_hub")[0]
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	for _i in 10:
		await process_frame
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("open_season_field")
	await create_timer(2.0).timeout
	_w = home.get("wardrobe_sheet")
	home.call("_open_wardrobe")
	await create_timer(1.5).timeout
	var sig: Signal = _gs.get("cosmetics_changed")
	for rep in PIPS.size():
		var skin: String = PIPS[rep]
		var split := rep % 2 == 0
		if split:
			# Po dijelovima: slušaoci skinuti, apply sam, pa svaki slušalac ručno.
			var conns: Array = sig.get_connections()
			for c in conns:
				sig.disconnect(c["callable"])
			var t := Time.get_ticks_usec()
			var changed: Array = _gs.call("apply_wardrobe", _want(skin))
			_add("apply_alone", _ms(t), skin)
			for c in conns:
				var cb: Callable = c["callable"]
				var obj := cb.get_object()
				if obj == _w:
					continue
				t = Time.get_ticks_usec()
				cb.call(changed)
				_add("listener %s.%s" % [(obj as Node).name if obj is Node else str(obj), cb.get_method()], _ms(t), skin)
			for c in conns:
				sig.connect(c["callable"], c["flags"])
			t = Time.get_ticks_usec()
			_w.call("_snapshot")
			_add("sheet _snapshot", _ms(t), skin)
			t = Time.get_ticks_usec()
			_w.call("_sync_cards")
			_add("sheet _sync_cards", _ms(t), skin)
			t = Time.get_ticks_usec()
			_w.call("_refresh_stage", 1)
			_add("sheet _refresh_stage", _ms(t), skin)
			t = Time.get_ticks_usec()
			_w.call("_show_toast", "Wearing %s" % skin, "pip_skin")
			_add("sheet toast", _ms(t), skin)
			t = Time.get_ticks_usec()
			Sfx.play("wear")
			_add("sfx wear", _ms(t), skin)
		else:
			var t := Time.get_ticks_usec()
			_w.call("pick", "pip_skin", skin)
			_add("pick whole", _ms(t), skin)
		await create_timer(1.2).timeout
	var out := {}
	for k in _sum:
		var total := 0.0
		for v in _sum[k]:
			total += float(v)
		out[k] = snappedf(total / float((_sum[k] as Array).size()), 0.01)
	print("WTP_SUM " + JSON.stringify(out))
	home.call("_close_wardrobe", false)
	stage.call("close_season_field", false)
	await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)
