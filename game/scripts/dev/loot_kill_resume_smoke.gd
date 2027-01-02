extends SceneTree

## Review N-24: igra „ubijena" na ekranu plijena ne gubi sjeme runa.
##   A · pravi ekran plijena, igrač ne tapne ništa → gašenje → novo pokretanje: sjeme je u korpi
##   B · Double kroz dugme (stub reklama na PC-u) → gašenje odmah poslije nagrade: udvostručeno sjeme
##   C · Revive kroz dugme → gašenje usred nastavljenog runa: coini koje je Revive skinuo i sjeme s pada
##       se vrate (kao da je igrač tapnuo Camp); drugo pokretanje ne plaća ništa više
## „Novo pokretanje" = nova instanca game_state.gd: _ready čita save s diska, kao pravi start (ništa
## iz memorije stare igre). Poslije svake provjere stara igra se uskladi sa diskom (load_player_save),
## jer bi u stvarnosti bila mrtva. Autoloadi preko get_node / call (katalog #108).
## Pokretanje: godot --headless --path game -s res://scripts/dev/loot_kill_resume_smoke.gd

const GS_SCRIPT := "res://scripts/autoload/game_state.gd"
const SEED := "clover"

var _backup := ""
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("loot_kill_resume_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("loot_kill_resume_smoke FAILED")
		quit(1)
		return
	print("loot_kill_resume_smoke OK")
	quit(0)


func _bag(gs: Node) -> int:
	return int((gs.get("seed_bag") as Dictionary).get(SEED, 0))


## Igra se ugasi (ništa iz memorije ne ide dalje) i pokrene ponovo: {bag, wallet, again}.
## `again` = korpa poslije još jednog polaganja (Camp / Retry poslije starta ne smije platiti ponovo).
func _kill_and_restart() -> Dictionary:
	var fresh: Node = load(GS_SCRIPT).new()
	fresh.name = "GameStateAfterKill"
	root.add_child(fresh)
	var out := {"bag": _bag(fresh), "wallet": int(fresh.get("wallet_coins"))}
	fresh.call("ensure_loot_in_camp_bag")
	out["again"] = _bag(fresh)
	root.remove_child(fresh)
	fresh.free()
	# Stara igra je „mrtva": uskladi autoload sa diskom prije sljedećeg dijela.
	_gs.call("load_player_save")
	return out


func _open_loot() -> Node:
	change_scene_to_file("res://scenes/ui/loot_screen.tscn")
	await _frames(12)
	var loot := current_scene
	if loot == null or loot.get("double_button") == null:
		_fail("loot screen did not open")
		return null
	return loot


func _start_run() -> void:
	_gs.call("begin_fresh_run")
	_gs.set("run_is_endless", false)


func _run() -> void:
	await _frames(2)
	_gs = root.get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 500)
	_gs.call("save_player_save")

	# --- A · ekran plijena, bez ijednog tapa ---
	_start_run()
	var bag0 := _bag(_gs)
	_gs.call("finish_run", {SEED: 4}, 12, false, 60.0, 0)
	var won := int((_gs.get("last_seed_bag") as Dictionary).get(SEED, 0))
	var wallet_a := int(_gs.get("wallet_coins"))
	if won <= 0:
		_fail("A: the run should have found seeds (setup)")
	var loot := await _open_loot()
	if loot == null:
		_finish()
		return
	var a := _kill_and_restart()
	if int(a.bag) != bag0 + won:
		_fail("A: seeds of the run lost on a kill (bag %d, want %d)" % [int(a.bag), bag0 + won])
	if int(a.wallet) != wallet_a:
		_fail("A: coins changed by the restart (%d, want %d)" % [int(a.wallet), wallet_a])
	if int(a.again) != int(a.bag):
		_fail("A: Camp after the restart paid the seeds again (%d -> %d)" % [int(a.bag), int(a.again)])
	print("loot_kill_resume_smoke A: bag %d -> %d (+%d)" % [bag0, int(a.bag), won])

	# --- B · Double (stub reklama 1,2 s), gašenje odmah poslije nagrade ---
	_start_run()
	var bag1 := _bag(_gs)
	_gs.call("finish_run", {SEED: 3}, 8, false, 60.0, 0)
	var won_b := int((_gs.get("last_seed_bag") as Dictionary).get(SEED, 0))
	loot = await _open_loot()
	if loot == null:
		_finish()
		return
	if not bool(loot.call("shows_double")):
		_fail("B: the loot screen should offer Double (setup)")
	(loot.get("double_button") as Object).emit_signal("clicked")
	var waited := 0.0
	while str(loot.get("double_state")) != "done" and waited < 5.0:
		await create_timer(0.1).timeout
		waited += 0.1
	if str(loot.get("double_state")) != "done":
		_fail("B: Double did not finish (state %s)" % str(loot.get("double_state")))
	var wallet_b := int(_gs.get("wallet_coins"))
	var b := _kill_and_restart()
	if int(b.bag) != bag1 + won_b * 2:
		_fail("B: doubled seeds lost on a kill (bag %d, want %d)" % [int(b.bag), bag1 + won_b * 2])
	if int(b.wallet) != wallet_b:
		_fail("B: doubled coins changed by the restart (%d, want %d)" % [int(b.wallet), wallet_b])
	if int(b.again) != int(b.bag):
		_fail("B: Camp after the restart paid again (%d -> %d)" % [int(b.bag), int(b.again)])
	print("loot_kill_resume_smoke B: bag %d -> %d (+%d x2)" % [bag1, int(b.bag), won_b])

	# --- C · Revive, gašenje usred nastavljenog runa ---
	_start_run()
	var bag2 := _bag(_gs)
	var wallet_c0 := int(_gs.get("wallet_coins"))
	_gs.call("finish_run", {SEED: 4}, 20, true, 30.0, 0)
	var kept_seeds := int((_gs.get("last_seed_bag") as Dictionary).get(SEED, 0))
	var kept_coins := int(_gs.get("last_run_coins"))
	loot = await _open_loot()
	if loot == null:
		_finish()
		return
	if not bool(loot.call("shows_revive")):
		_fail("C: a failed run should offer Revive (setup)")
	(loot.get("revive_button") as Object).emit_signal("clicked")
	waited = 0.0
	while not str(current_scene.scene_file_path if current_scene else "").contains("run_scene") and waited < 6.0:
		await create_timer(0.1).timeout
		waited += 0.1
	if not str(current_scene.scene_file_path if current_scene else "").contains("run_scene"):
		_fail("C: Revive did not continue the run")
	await _frames(10)
	if int(_gs.get("wallet_coins")) != wallet_c0:
		_fail("C: Revive should take back the half paid on the fail (wallet %d, want %d)" % [int(_gs.get("wallet_coins")), wallet_c0])
	var c := _kill_and_restart()
	if int(c.wallet) != wallet_c0 + kept_coins:
		_fail("C: coins taken by Revive lost on a kill (wallet %d, want %d)" % [int(c.wallet), wallet_c0 + kept_coins])
	if int(c.bag) != bag2 + kept_seeds:
		_fail("C: seeds kept on the fail lost on a kill (bag %d, want %d)" % [int(c.bag), bag2 + kept_seeds])
	var c2 := _kill_and_restart()
	if int(c2.wallet) != int(c.wallet) or int(c2.bag) != int(c.bag):
		_fail("C: a second restart paid again (wallet %d -> %d, bag %d -> %d)" % [int(c.wallet), int(c2.wallet), int(c.bag), int(c2.bag)])
	print("loot_kill_resume_smoke C: wallet %d (+%d back), bag +%d" % [int(c.wallet), kept_coins, kept_seeds])
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(4)
	_finish()
