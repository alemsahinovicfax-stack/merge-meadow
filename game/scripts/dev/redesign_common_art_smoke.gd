extends SceneTree

## U5 · Art: zajednički art redizajna (assets/ui/redesign/common, pečen alatom redesign_bake.gd) je uvezen
## i učitljiv: svaka slika iz _bake.json postoji za ResourceLoader, load() daje teksturu tačne veličine,
## .import ima parametre iz manifesta, a VRAM slike imaju stranice višekratnik 4 (ASTC ne skalira).
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/redesign_common_art_smoke.gd

const ROOT := "res://assets/ui/redesign/common/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var fails: Array[String] = []
	var meta_path := ROOT + "_bake.json"
	if not FileAccess.file_exists(meta_path):
		_done(["nema %s" % meta_path], 0)
		return
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	if not meta is Dictionary or not (meta as Dictionary).has("items"):
		_done(["%s nije ispravan" % meta_path], 0)
		return
	var items: Dictionary = meta["items"]
	var vram := 0
	for rel: String in items:
		var it: Dictionary = items[rel]
		var path := ROOT + rel
		if not ResourceLoader.exists(path):
			fails.append("%s: ResourceLoader.exists = false" % rel)
			continue
		var tex := load(path) as Texture2D
		if tex == null:
			fails.append("%s: load() nije tekstura" % rel)
			continue
		var want := Vector2i(int(it["size"][0]), int(it["size"][1]))
		if Vector2i(tex.get_size()) != want:
			fails.append("%s: veličina %s, a _bake.json kaže %s" % [rel, tex.get_size(), want])
		var cfg := ConfigFile.new()
		if cfg.load(path + ".import") != OK:
			fails.append("%s: nema .import" % rel)
			continue
		var params: Dictionary = it.get("params", {})
		for key: String in params:
			var have: Variant = cfg.get_value("params", key, null)
			if have == null or not _same(have, params[key]):
				fails.append("%s: .import %s = %s, traženo %s" % [rel, key, have, params[key]])
		if int(params.get("compress/mode", 0)) == 2:
			vram += 1
			if want.x % 4 != 0 or want.y % 4 != 0:
				fails.append("%s: VRAM slika %s nije višekratnik 4" % [rel, want])
			if bool(params.get("mipmaps/generate", false)):
				fails.append("%s: mipmape uključene" % rel)
	_done(fails, items.size(), vram)


func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) == TYPE_BOOL or typeof(b) == TYPE_BOOL:
		return bool(a) == bool(b)
	return absf(float(a) - float(b)) < 0.0001


func _done(fails: Array[String], n: int, vram: int = 0) -> void:
	for f in fails:
		print("  FAIL ", f)
	if fails.is_empty() and n > 0:
		print("redesign_common_art_smoke OK slika=%d (VRAM %d)" % [n, vram])
		quit(0)
	else:
		print("redesign_common_art_smoke FAIL %d grešaka od %d slika" % [fails.size(), n])
		quit(1)
