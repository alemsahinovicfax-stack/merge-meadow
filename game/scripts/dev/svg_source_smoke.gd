extends SceneTree

## SVG tekst u exportu (FIX-TEL 2026-11, greske-katalog #63): telefon nije imao skinove,
## novog Pipa ni Nibbsa jer export ne nosi sirovi .svg. Test čita SAMO kopije .svgsrc
## (SvgSource.force_mirror), kao na telefonu:
##  1. svaka kopija postoji i jednaka je sirovom SVG-u (kad je sirovi tu — iz projekta);
##  2. atlas svakog Pip skina ima regione; atlas Nibbsa ima regione;
##  3. svaki Pip skin iz kataloga (recolor ili {"skin"}) ima rig skin i HUD portret novog dizajna;
##     stari jednodijelni crtež (pip_idle / sniff / sleep, pečeni pip_<skin>.svg) je obrisan (P13).
## Radi i iz exportovanog paketa (scripts/phone-like-run.ps1 -Smoke svg_source_smoke).
##   godot --headless --path game -s res://scripts/dev/svg_source_smoke.gd

const RAW_DIRS := ["res://assets/pip", "res://assets/muncher"]
## Build 22 P13: stari dizajn Pipa — ne smije se vratiti (ni fajl ni kopija za export).
const OLD_DESIGN := [
	"res://assets/sprites/pip_idle.svg",
	"res://assets/sprites/pip_sniff.svg",
	"res://assets/sprites/pip_sleep.svg",
	"res://assets/ui/wardrobe/pip_blossom.svg",
	"res://assets/ui/wardrobe/pip_sky.svg",
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for old in OLD_DESIGN:
		if ResourceLoader.exists(old) or FileAccess.file_exists(SvgSource.mirror_path(old)):
			return _fail("old Pip design is back: %s" % old)
	var raws: Array = []
	for d in RAW_DIRS:
		_collect(d, raws)
	var compared := 0
	for path in raws:
		if not FileAccess.file_exists(path):
			continue
		var mirror: String = SvgSource.mirror_path(path)
		if not FileAccess.file_exists(mirror):
			return _fail("no .svgsrc copy for %s — run scripts/sync-svg-src.ps1" % path)
		if FileAccess.get_file_as_string(mirror) != FileAccess.get_file_as_string(path):
			return _fail("stale .svgsrc copy for %s — run scripts/sync-svg-src.ps1" % path)
		compared += 1

	SvgSource.force_mirror = true

	UiPip.data()
	var skins: Dictionary = UiPip._skins
	if skins.is_empty():
		return _fail("pip skins.json is empty")
	for key in skins:
		UiPip.request_atlas(str(key))
		var guard := 0
		while not UiPip.atlas_ready(str(key)) and guard < 2000:
			await process_frame
			guard += 1
		if not UiPip.atlas_has_regions(str(key)):
			return _fail("pip atlas for skin '%s' has no regions" % key)

	var m_atlas: Dictionary = MuncherRig.atlas()
	if (m_atlas.get("regions", {}) as Dictionary).is_empty():
		return _fail("muncher atlas has no regions")

	var recolored := 0
	for id in CosmeticCatalog.all_ids():
		if CosmeticCatalog.get_slot(id) != CosmeticCatalog.SLOT_PIP_SKIN:
			continue
		var key := UiPip.skin_key_from_look(CosmeticCatalog.get_look(id))
		if key == "classic" or not skins.has(key):
			return _fail("Pip skin '%s' has no rig skin (got '%s')" % [id, key])
		if UiPip.hud_texture(key) == null or UiPip.hud_texture(key) == UiPip.hud_texture("classic"):
			return _fail("Pip skin '%s' has no HUD portrait of its own" % id)
		recolored += 1
	if UiPip.hud_texture("classic") == null:
		return _fail("classic HUD portrait missing")

	print("svg_source_smoke: copies checked %d, pip skins %d, catalog skins %d" % [compared, skins.size(), recolored])
	print("svg_source_smoke OK")
	quit(0)


func _collect(dir_path: String, out: Array) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_collect(dir_path + "/" + sub, out)
	for f in dir.get_files():
		if f.ends_with(".svg"):
			out.append(dir_path + "/" + f)


func _fail(msg: String) -> void:
	push_error("svg_source_smoke FAIL: " + msg)
	print("svg_source_smoke FAIL: " + msg)
	quit(1)
