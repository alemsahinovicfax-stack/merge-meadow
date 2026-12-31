extends SceneTree

## U5 · Art: zajednički art redizajna (assets/ui/redesign/common, pečen alatom redesign_bake.gd) je uvezen
## i učitljiv: svaka slika iz _bake.json postoji za ResourceLoader, load() daje teksturu tačne veličine,
## .import ima parametre iz _bake.json, a VRAM slike imaju stranice višekratnik 4 (ASTC ne skalira).
## Review N-34 / N-35 (2026-12-29): ne vjeruje samo _bake.json-u (piše ga isti alat):
## - .import mora odgovarati POLICY (preporuka po grupi iz u5-art.md) i predlošku koji manifest daje grupi;
## - manifest smije imati samo poznate predloške (greška u kucanju = pad, ne tihi ASTC);
## - svaki PNG u folderu mora biti u _bake.json (preimenovan / izbačen art ne ostaje u AAB-u).
## Review N-43: u common/ nema tuđeg pečenja (podfolder sa svojim _bake.json): folderi out ne idu jedan u drugi.
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/redesign_common_art_smoke.gd

const ROOT := "res://assets/ui/redesign/common/"
## Očekivani parametri .import po tagu (u5-art.md § Preporuka po grupi). Nova grupa u common.json dodaje red.
const POLICY := {
	"ui": {"compress/mode": 0},
	"fx": {"compress/mode": 0},
	"season_scene.back": {"compress/mode": 2, "compress/high_quality": true},
	"season_scene.front": {"compress/mode": 2, "compress/high_quality": true},
	"season_scene.parts": {"compress/mode": 2, "compress/high_quality": true},
}
## Šta ime predloška iz manifesta znači u .import (README bake § import), nezavisno od alata.
const PRESET_MEANS := {
	"lossless": {"compress/mode": 0},
	"lossy": {"compress/mode": 1},
	"astc": {"compress/mode": 2, "compress/high_quality": true},
	"etc2": {"compress/mode": 2, "compress/high_quality": false},
	"basis": {"compress/mode": 4},
}
## Za svaku sliku redizajna, bez obzira na grupu.
const ALWAYS := {"mipmaps/generate": false, "process/size_limit": 0}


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
	var by_tag := _manifest_imports(str((meta as Dictionary).get("manifest", "")), fails)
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
		# 1. .import == params iz _bake.json (sve što je alat tražio)
		var params: Dictionary = it.get("params", {})
		if params.is_empty():
			fails.append("%s: _bake.json nema params" % rel)
		_check(cfg, params, "_bake.json", rel, fails)
		# 2. .import == preporuka za grupu (POLICY) i == predložak koji manifest daje grupi
		var tag := str(it.get("tag", ""))
		if not POLICY.has(tag):
			fails.append("%s: tag '%s' nema red u POLICY (dodaj očekivani format grupe)" % [rel, tag])
		else:
			_check(cfg, POLICY[tag], "POLICY[%s]" % tag, rel, fails)
		if not by_tag.has(tag):
			fails.append("%s: tag '%s' ne postoji u manifestu (zastario red u _bake.json?)" % [rel, tag])
		else:
			var preset: Variant = by_tag[tag]
			var name := str(preset) if preset is String else "custom"
			if str(it.get("import", "")) != name:
				fails.append("%s: _bake.json import '%s', a manifest daje '%s'" % [rel, it.get("import", ""), name])
			var means := _preset_means(preset)
			if not means.is_empty():
				_check(cfg, means, "manifest '%s'" % name, rel, fails)
		_check(cfg, ALWAYS, "svaka slika", rel, fails)
		if int(cfg.get_value("params", "compress/mode", 0)) == 2:
			vram += 1
			if want.x % 4 != 0 or want.y % 4 != 0:
				fails.append("%s: VRAM slika %s nije višekratnik 4" % [rel, want])
	# 3. Nijedan PNG (ili .png.import) u folderu bez reda u _bake.json; nijedno tuđe pečenje u common/ (N-43)
	var found := {}
	var nested: Array[String] = []
	_find_pngs(ROOT, "", found, nested)
	for rel: String in found:
		if not items.has(rel):
			fails.append("%s: zastarjela slika (nije u _bake.json); obriši je ili peci s -Prune" % rel)
	for rel in nested:
		fails.append("%s: tuđe pečenje (svoj _bake.json) unutar common/; folderi out ne idu jedan u drugi (N-43)" % rel)
	_done(fails, items.size(), vram)


## tag → import (ime predloška ili rječnik) iz manifesta; nepoznat predložak = greška.
func _manifest_imports(rel: String, fails: Array[String]) -> Dictionary:
	var out := {}
	var repo := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	var path := repo.path_join(rel)
	if rel.is_empty() or not FileAccess.file_exists(path):
		fails.append("nema manifesta '%s' (_bake.json \"manifest\")" % rel)
		return out
	var man: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not man is Dictionary:
		fails.append("manifest %s nije JSON objekat" % rel)
		return out
	var fallback: Variant = (man as Dictionary).get("import", "astc")
	for item: Dictionary in (man as Dictionary).get("items", []):
		var tag := str(item.get("tag", ""))
		var preset: Variant = item.get("import", fallback)
		if _preset_means(preset).is_empty():
			fails.append("manifest %s, tag '%s': nepoznat import %s" % [rel, tag, JSON.stringify(preset)])
		out[tag] = preset
	return out


## Parametri koje predložak iz manifesta mora dati u .import; prazno = nepoznat predložak.
func _preset_means(preset: Variant) -> Dictionary:
	if preset is String:
		return (PRESET_MEANS.get(preset, {}) as Dictionary).duplicate()
	if preset is Dictionary:
		var d: Dictionary = preset
		var out := (PRESET_MEANS.get(str(d.get("base", "astc")), {}) as Dictionary).duplicate()
		if out.is_empty():
			return out
		for key: Variant in d:
			if str(key) != "base":
				out[str(key)] = d[key]
		return out
	return {}


func _check(cfg: ConfigFile, want: Dictionary, src: String, rel: String, fails: Array[String]) -> void:
	for key: String in want:
		var have: Variant = cfg.get_value("params", key, null)
		if have == null or not _same(have, want[key]):
			fails.append("%s: .import %s = %s, %s traži %s" % [rel, key, have, src, want[key]])


func _find_pngs(base: String, rel: String, found: Dictionary, nested: Array[String]) -> void:
	var d := DirAccess.open(base + rel)
	if d == null:
		return
	for f in d.get_files():
		var name := f.trim_suffix(".import")
		if name.get_extension().to_lower() == "png":
			found[rel + name] = true
	for sub in d.get_directories():
		if sub.begins_with("."):
			continue
		if FileAccess.file_exists(base + rel + sub + "/_bake.json"):
			nested.append(rel + sub)
		else:
			_find_pngs(base, rel + sub + "/", found, nested)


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
