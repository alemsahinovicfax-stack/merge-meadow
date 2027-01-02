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
## Review N-48 (2026-12-31): dodir napravljen dok je splash na ekranu ne stiže do Homea. Hub gradi Home u
## svom prvom frejmu (_finish_boot, 1–2 s na laptopu) i splash ostaje dok se taj frejm ne nacrta; dodir
## iz tog vremena Android preda tek na početku sljedećeg frejma, kad je Home već tu — pa je tap na
## splash pokretao Play ili otvarao polje (smoke splash_tap_smoke, katalog #416). Root zato ne prima
## ulaz od starta do procesnog frejma POSLIJE prvog frejma: tačno ono što je stiglo dok je splash bio
## vidljiv. Pritisak progutan → ni puštanje ne okida (nijedno dugme nije primilo pritisak). Ne 400 ms
## blokade kao change_to: Play i karte Homea ne pitaju is_input_blocked().
const BOOT_TOUCH_FRAMES := 2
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
## Android Back / gest „nazad" (Q-02, katalog #421): ekrani prvo, pa Home, pa izlaz dvostrukim Backom.
const BackNavScript := preload("res://scripts/autoload/back_nav.gd")

var _input_block_until_msec: int = 0
## putanja → PackedScene (drži skripte i resurse scene živim).
var _kept: Dictionary = {}
var back_nav: Node
## Putanje iz boot_scenes() koje se još učitavaju u threadu (packed() ih preuzme).
var _boot_pending: Dictionary = {}
## Hladan start igre (isti uslov kao boot prefetch): prvi frejm huba zagrije i sivi shader polja.
var _boot_warm := false
## N-48: procesnih frejmova do kraja zaštite (0 = ulaz slobodan).
var _boot_touch_frames := 0


func _init() -> void:
	if boot_prefetch_wanted(OS.get_environment(BOOT_PREFETCH_ENV), OS.get_cmdline_args()):
		_boot_warm = true
		for path in boot_scenes():
			if ResourceLoader.exists(path) and BackgroundLoad.request(path):
				_boot_pending[path] = true


func _ready() -> void:
	# Keš glifova na oversamplingu 1,0 koji se na ekranu ≠ 1080 px ne crta (GlyphCacheTrim, katalog #142).
	GlyphTrim.start(self)
	back_nav = BackNavScript.new()
	add_child(back_nav)
	if _boot_warm:
		guard_boot_touches()
		_warm_first_frame.call_deferred()


## Q-02: ekran je iskoristio ovaj Back (zatvorio sheet, prozor, polje, pauzirao run) — BackNav ne radi ništa više.
func note_back_handled() -> void:
	if back_nav != null:
		back_nav.call("note_handled")


## Q-02: neki ekran iznad u stablu je već iskoristio ovaj Back (roditelj prima obavještenje prije djece).
func is_back_handled() -> bool:
	return back_nav != null and bool(back_nav.get("_handled"))


## FPS krug 8 (izmjena 27; pravila 14 i 17, fps-budzet-godot.md § 9): sivi shader polja
## (SeasonFieldFlower) košta 40–90 ms crtanja u frejmu u kojem se prvi put nacrta — u svakom
## pokretanju, i s kešom shadera. Hub ga je grijao 1,5 s poslije Homea, kad igrač već tapka; sada se
## crta u prvom frejmu huba, dok je splash još na ekranu (isti sićušni, skoro providni ColorRect,
## 0,2 s). Hubov kasniji poziv prewarm_grey tada ne radi ništa (jednom po procesu).
func _warm_first_frame() -> void:
	if is_inside_tree():
		SeasonFieldFlower.prewarm_grey(get_tree().root)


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


## N-48: root ne prima ulaz do procesnog frejma poslije prvog frejma (hladan start; smoke je zove sam).
## Zove se prije prvog frejma; drugi poziv ne radi ništa. Root koji je već isključen neko drugi ne dira.
func guard_boot_touches() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or _boot_touch_frames > 0 or tree.root.gui_disable_input:
		return
	_boot_touch_frames = BOOT_TOUCH_FRAMES
	tree.root.gui_disable_input = true
	tree.process_frame.connect(_on_boot_touch_frame)


func is_boot_touch_guarded() -> bool:
	return _boot_touch_frames > 0


func _on_boot_touch_frame() -> void:
	_boot_touch_frames -= 1
	if _boot_touch_frames <= 0:
		_end_boot_touch_guard()


func _end_boot_touch_guard() -> void:
	_boot_touch_frames = 0
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if tree.process_frame.is_connected(_on_boot_touch_frame):
		tree.process_frame.disconnect(_on_boot_touch_frame)
	tree.root.gui_disable_input = false


## Router koji nestane usred zaštite (testovi) ne ostavi root bez ulaza.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _boot_touch_frames > 0:
		_end_boot_touch_guard()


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
