## #304 — GUT nikad ne piše pravi save vlasnika (%APPDATA%\Godot\app_userdata\Merge Meadow).
## Testovi snimaju u user:// (grantovi, atomarni save, N-24 „ubijena igra”); prekid usred testa bi
## ostavio njihovo stanje u pravom saveu. GUT ide samo sa scratch APPDATA (scripts/gut-run.ps1 ga
## sam napravi, release-check.ps1 i smoke-all daju svoj).
##
## Dvije linije:
##  - pre-run hook iz .gutconfig.json: CLI krug na pravom folderu se prekine prije prvog testa
##    (gut-run.ps1 prekinut krug javlja kao pad — GUT sam tada izlazi sa 0);
##  - game_state_test_base.gd → should_skip_script(): GUT panel u editoru ne čita .gutconfig.json,
##    pa se GameState testovi tamo preskoče s istim razlogom.
## GameState._ready je već pročitao save prije huka — to je isto kao pokretanje igre.
extends GutHookScript

## Ista odluka „pravi folder ili scratch" važi i za dev skripte (N-47) — jedno mjesto u igri.
const RealSaveGuard := preload("res://scripts/autoload/real_save_guard.gd")
const REFUSED := "MM GUT REFUSED"


func run() -> void:
	var reason := refusal()
	if reason.is_empty():
		return
	print("%s: %s" % [REFUSED, reason])
	gut.logger.error(reason)
	abort()


## Prazno = krug smije pisati u user://. Inače razlog za ispis.
static func refusal() -> String:
	var user_dir := OS.get_user_data_dir()
	if not is_real_user_dir(user_dir, OS.get_environment("USERPROFILE"), OS.get_environment("HOME")):
		return ""
	return "user:// is the real save folder (%s). Run GUT with a scratch APPDATA: scripts/gut-run.ps1 does it." % user_dir


## Pravilo je u RealSaveGuard (igra ga koristi i za dev skripte, N-47).
static func is_real_user_dir(user_dir: String, userprofile: String, home: String) -> bool:
	return RealSaveGuard.is_real_user_dir(user_dir, userprofile, home)
