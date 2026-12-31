extends Node

## Autoload — mijenja scenu iz UI-a (preživi i kad se trenutni ekran gasi).
##
## FIX-TEL-6c (2026-12-08): scene koje su jednom učitane OSTAJU u memoriji cijelu sesiju (hub, run,
## loot, stranice huba, Settings). Bez toga Godot pri svakoj promjeni scene oslobodi skripte koje
## koristi samo stara scena, pa ih na povratku ponovo čita i prevodi: na laptopu je povratak iz
## runa u hub bio 8–10 s (main_menu.gd 3,7 s, season_stage.gd 2,1 s), a prelaz Arena → Camp odmah
## poslije runa jedan frejm od 4,2 s jer je tada sinhrono prevodio Home (katalog #78). Scena iz
## keša se instancira svaki put iznova — stanje se ne prenosi, samo se ne prevodi ponovo.

const INPUT_BLOCK_MS := 400
## preload: nova klasa radi i prije nego je editor upiše u keš klasa.
const GlyphTrim := preload("res://scripts/visual/glyph_cache_trim.gd")
## Android Back / gest „nazad" (Q-02, katalog #421): ekrani prvo, pa Home, pa izlaz dvostrukim Backom.
const BackNavScript := preload("res://scripts/autoload/back_nav.gd")

var _input_block_until_msec: int = 0
## putanja → PackedScene (drži skripte i resurse scene živim).
var _kept: Dictionary = {}
var back_nav: Node


func _ready() -> void:
	# Keš glifova na oversamplingu 1,0 koji se na ekranu ≠ 1080 px ne crta (GlyphCacheTrim, katalog #142).
	GlyphTrim.start(self)
	back_nav = BackNavScript.new()
	add_child(back_nav)


## Q-02: ekran je iskoristio ovaj Back (zatvorio sheet, prozor, polje, pauzirao run) — BackNav ne radi ništa više.
func note_back_handled() -> void:
	if back_nav != null:
		back_nav.call("note_handled")


## Q-02: neki ekran iznad u stablu je već iskoristio ovaj Back (roditelj prima obavještenje prije djece).
func is_back_handled() -> bool:
	return back_nav != null and bool(back_nav.get("_handled"))


func is_input_blocked() -> bool:
	return Time.get_ticks_msec() < _input_block_until_msec


func change_to(path: String) -> void:
	_input_block_until_msec = Time.get_ticks_msec() + INPUT_BLOCK_MS
	# Review N-13: rewarded koji se još učitava pripada ekranu koji upravo odlazi — ne smije iskočiti
	# na sljedećoj sceni (reklama na ekranu se ne prekida; AdManager to sam provjeri).
	var ads := get_node_or_null("/root/AdManager")
	if ads != null and ads.has_method("cancel_rewarded"):
		ads.call("cancel_rewarded")
	call_deferred("_change_to", path)


## PackedScene iz keša, ili učitaj sinhrono i zadrži.
func packed(path: String) -> PackedScene:
	var p: PackedScene = _kept.get(path) as PackedScene
	if p != null:
		return p
	if not ResourceLoader.exists(path):
		return null
	p = load(path) as PackedScene
	if p != null:
		_kept[path] = p
	return p


## Scena učitana negdje drugdje (npr. pozadinski thread huba) — zadrži je.
func keep(path: String, p: PackedScene) -> void:
	if p != null:
		_kept[path] = p


func is_kept(path: String) -> bool:
	return _kept.has(path)


## Za testove.
func kept_paths() -> Array:
	return _kept.keys()


func _change_to(path: String) -> void:
	var tree := get_tree()
	if tree == null:
		push_error("SceneRouter: no SceneTree")
		return
	if not ResourceLoader.exists(path):
		push_error("SceneRouter failed: missing scene %s" % path)
		return
	var p := packed(path)
	var err := tree.change_scene_to_packed(p) if p != null else tree.change_scene_to_file(path)
	if err != OK:
		push_error("SceneRouter failed: %s (err %d)" % [path, err])
