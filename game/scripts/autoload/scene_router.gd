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
## FPS krug 8 (hladan start, fps-optimizacija-b24.md izmjena 26): Home, početna stranica huba, ranije
## se učitavala sinhrono tek u prvom frejmu huba (MetaHub._finish_boot → packed): skripte i resursi
## cijele stranice, 8,3 s na glavnom threadu laptopa pod opterećenjem. Sada se Home i njeni susjedi
## (Journal, Camp — hub ih gradi u istom prvom frejmu) traže u threadu već pri instanciranju autoloada
## (_init), pa se učitavaju dok glavni thread prevodi ostale autoloade i učitava hub; packed() ih
## preuzme (čeka samo ostatak). Isti PackedScene, isti čvorovi.
const BOOT_PAGES: Array[int] = [MetaHubPages.MAIN, MetaHubPages.MAIN - 1, MetaHubPages.MAIN + 1]
## Okolina: MM_BOOT_PREFETCH=1 / 0 uključi / isključi (bench, testovi); inače samo kad igra kreće
## glavnom scenom (bez -s skripte).
const BOOT_PREFETCH_ENV := "MM_BOOT_PREFETCH"
## preload: nova klasa radi i prije nego je editor upiše u keš klasa.
const GlyphTrim := preload("res://scripts/visual/glyph_cache_trim.gd")

var _input_block_until_msec: int = 0
## putanja → PackedScene (drži skripte i resurse scene živim).
var _kept: Dictionary = {}
## Putanje iz boot_scenes() koje se još učitavaju u threadu (packed() ih preuzme).
var _boot_pending: Dictionary = {}


func _init() -> void:
	if boot_prefetch_wanted(OS.get_environment(BOOT_PREFETCH_ENV), OS.get_cmdline_args()):
		for path in boot_scenes():
			if ResourceLoader.exists(path) and BackgroundLoad.request(path):
				_boot_pending[path] = true


func _ready() -> void:
	# Keš glifova na oversamplingu 1,0 koji se na ekranu ≠ 1080 px ne crta (GlyphCacheTrim, katalog #142).
	GlyphTrim.start(self)


## Stranice huba koje se na hladnom startu traže u threadu (Home prva).
static func boot_scenes() -> Array[String]:
	var out: Array[String] = []
	for i in BOOT_PAGES:
		out.append(MetaHubPages.PAGE_SCENES[i])
	return out


## Hladan start igre: da, osim kad okolina kaže drugačije ili radi -s skripta (testovi, alati).
static func boot_prefetch_wanted(env: String, args: PackedStringArray) -> bool:
	if env == "1":
		return true
	if env == "0":
		return false
	return not ("-s" in args or "--script" in args)


## Učitava li se scena još iz boot_scenes() (za testove).
func is_boot_pending(path: String) -> bool:
	return _boot_pending.has(path)


func is_input_blocked() -> bool:
	return Time.get_ticks_msec() < _input_block_until_msec


func change_to(path: String) -> void:
	_input_block_until_msec = Time.get_ticks_msec() + INPUT_BLOCK_MS
	call_deferred("_change_to", path)


## PackedScene iz keša, ili učitaj sinhrono i zadrži.
func packed(path: String) -> PackedScene:
	var p: PackedScene = _kept.get(path) as PackedScene
	if p != null:
		return p
	if _boot_pending.has(path):
		_boot_pending.erase(path)
		p = ResourceLoader.load_threaded_get(path) as PackedScene
		if p != null:
			_kept[path] = p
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


## U SceneRouteru je ili se još učitava za hladan start (packed() je vrati; po potrebi sačeka thread)
## — hub je tada ne traži u threadu drugi put.
func is_kept(path: String) -> bool:
	return _kept.has(path) or _boot_pending.has(path)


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
