## Review N-47 (2026-12-31): dev skripta (`--script res://scripts/dev/…`) nikad ne piše pravi save
## vlasnika (%APPDATA%\Godot\app_userdata\Merge Meadow). Prije je to štitio samo GUT (#304,
## test/save_guard.gd); smoke pokrenut ručno je pisao coine, sezonu, reduce_motion i tokene u pravi
## save. Sad svaki pisač u user:// (save, settings, analitika, marker sesije, review, telemetrija, dev
## prekidači) pita writes_blocked(), a GameState takav krug ugasi sa izlazom 3 („MM SMOKE REFUSED").
## Igra (godot-run.ps1, telefon), GUT i skripte sa scratch APPDATA (smoke-all, phone-like-run,
## release-check …) rade kao prije. MM_ALLOW_REAL_SAVE=1 namjerno pušta dev alat na pravi save.
## Bez class_name (preload): radi i kad keš klasa još nije osvježen (katalog #413).
extends RefCounted

const REFUSED := "MM SMOKE REFUSED"
const ALLOW_ENV := "MM_ALLOW_REAL_SAVE"
const DEV_DIR := "res://scripts/dev/"
## Izlaz ugašenog kruga (skripte za pokretanje ga vide kao pad).
const EXIT_CODE := 3

## -1 = još nije provjereno, 0 = pisanje slobodno, 1 = blokirano. Jednom po procesu.
static var _state: int = -1


## true = ovaj proces je dev skripta na pravom folderu: ništa ne piše u user://.
static func writes_blocked() -> bool:
	if _state < 0:
		_state = 1 if not refusal().is_empty() else 0
	return _state == 1


## Razlog zašto ovaj proces ne smije pisati ("" = smije).
static func refusal() -> String:
	return refusal_for(main_script_path(), OS.get_user_data_dir(), OS.get_environment("USERPROFILE"),
			OS.get_environment("HOME"), OS.get_environment(ALLOW_ENV))


static func refusal_for(script_path: String, user_dir: String, userprofile: String, home: String,
		allow: String) -> String:
	if not is_dev_script(script_path) or allow.strip_edges() == "1":
		return ""
	if not is_real_user_dir(user_dir, userprofile, home):
		return ""
	return ("%s would write the real save folder (%s). Run it with a scratch APPDATA "
			+ "(scripts/smoke-all.ps1 -Filter %s), or set %s=1 on purpose.") % [
				script_path, user_dir, script_path.get_file().get_basename(), ALLOW_ENV]


## Skripta glavne petlje (`--script`), "" kad je igra pokrenuta normalno. Dok petlja još nema
## skriptu (rano u startu) odluku daje komandna linija.
static func main_script_path() -> String:
	var loop := Engine.get_main_loop()
	if loop != null:
		var script: Variant = loop.get_script()
		if script is Script and not (script as Script).resource_path.is_empty():
			return (script as Script).resource_path
	return script_arg(OS.get_cmdline_args())


## Putanja iza `-s` / `--script` ("" bez nje).
static func script_arg(args: PackedStringArray) -> String:
	for i in args.size() - 1:
		if args[i] == "-s" or args[i] == "--script":
			return args[i + 1]
	return ""


## res://scripts/dev/… ili ista putanja bez res:// (Godot prima i relativnu putanju iz projekta).
static func is_dev_script(path: String) -> bool:
	var p := path.strip_edges().replace("\\", "/")
	return p.begins_with(DEV_DIR) or p.begins_with(DEV_DIR.trim_prefix("res://"))


## Windows: pravi folder je sve ispod %USERPROFILE%\AppData\Roaming (Godot ga uzima iz APPDATA, pa
## scratch APPDATA vodi negdje drugdje). Bez USERPROFILE (Linux / mac): sve ispod HOME.
## Ne zna se ni jedno ni drugo → pravi (radije odbij nego piši).
static func is_real_user_dir(user_dir: String, userprofile: String, home: String) -> bool:
	var dir := _norm(user_dir)
	if not userprofile.strip_edges().is_empty():
		var roaming := _norm(userprofile) + "/appdata/roaming"
		return dir == roaming or dir.begins_with(roaming + "/")
	if not home.strip_edges().is_empty():
		return dir.begins_with(_norm(home) + "/")
	return true


## Samo testovi: true / false = prisili odluku, null = provjeri ponovo.
static func set_for_tests(blocked: Variant) -> void:
	_state = -1 if blocked == null else (1 if bool(blocked) else 0)


static func _norm(path: String) -> String:
	var p := path.strip_edges().replace("\\", "/").to_lower()
	while p.length() > 1 and p.ends_with("/"):
		p = p.left(p.length() - 1)
	return p
