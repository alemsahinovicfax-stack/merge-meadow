## Review N-24: plijen runa mora preživjeti gašenje igre na ekranu plijena (prevlačenje iz liste
## aplikacija, Android ubije igru dok traje reklama ×2, ili usred nastavka poslije Revivea).
## „Ponovo pokrenuta igra" = nova instanca game_state.gd koja u _ready čita save s diska, kao
## pravi start — ništa iz memorije stare instance ne prelazi. Novo polje (`revive_refund_coins`) ide kroz
## set / get, da fajl radi i na kodu bez popravke (A/B).
extends "res://test/unit/game_state_test_base.gd"

const GameStateScript := preload("res://scripts/autoload/game_state.gd")
const SEED := "clover"


## Nova „igra" iz savea na disku; vraća je dodanu u stablo (pozivalac je oslobodi).
func _restart() -> Node:
	var fresh: Node = GameStateScript.new()
	fresh.name = "GameStateAfterKill"
	add_child(fresh)
	return fresh


func _end(fresh: Node) -> void:
	remove_child(fresh)
	fresh.free()


func _start_run() -> void:
	_gs.begin_fresh_run()
	_gs.last_seed_bag = {}
	_gs.loot_doubled = false
	_gs.revive_used_this_run = false
	_gs.set("revive_refund_coins", 0)
	_gs.run_is_endless = false


func test_seeds_on_the_loot_screen_survive_a_kill() -> void:
	_start_run()
	var bag_before: int = int(_gs.seed_bag.get(SEED, 0))
	_gs.finish_run({SEED: 4}, 6, false, 30.0)
	var won: int = int(_gs.last_seed_bag.get(SEED, 0))
	assert_gt(won, 0, "the run must have found seeds")
	var wallet: int = _gs.wallet_coins
	# Igra se gasi na ekranu plijena: Camp nije tapnut.
	var fresh := _restart()
	assert_eq(int(fresh.seed_bag.get(SEED, 0)), bag_before + won, "seeds of the run must be in the bag after a restart")
	assert_eq(fresh.wallet_coins, wallet, "coins were paid once, at the end of the run")
	# Poslije oporavka nema ničeg što bi Camp / Retry platio još jednom.
	assert_eq(fresh.deposit_loot_to_camp(), 0)
	assert_eq(int(fresh.seed_bag.get(SEED, 0)), bag_before + won, "no double payout")
	_end(fresh)
	var again := _restart()
	assert_eq(int(again.seed_bag.get(SEED, 0)), bag_before + won, "a second restart pays nothing more")
	_end(again)


func test_doubled_seeds_survive_a_kill_after_the_ad() -> void:
	_start_run()
	var bag_before: int = int(_gs.seed_bag.get(SEED, 0))
	_gs.finish_run({SEED: 3}, 4, false, 30.0)
	var won: int = int(_gs.last_seed_bag.get(SEED, 0))
	assert_true(_gs.double_loot_placeholder())
	assert_eq(int(_gs.last_seed_bag.get(SEED, 0)), won * 2)
	var wallet: int = _gs.wallet_coins
	var fresh := _restart()
	assert_eq(int(fresh.seed_bag.get(SEED, 0)), bag_before + won * 2, "doubled seeds must be in the bag after a restart")
	assert_eq(fresh.wallet_coins, wallet)
	_end(fresh)


func test_camp_after_the_save_pays_once() -> void:
	_start_run()
	var bag_before: int = int(_gs.seed_bag.get(SEED, 0))
	_gs.finish_run({SEED: 2}, 0, false, 30.0)
	var won: int = int(_gs.last_seed_bag.get(SEED, 0))
	# Igrač ipak tapne Camp prije gašenja — pa se igra ugasi.
	_gs.deposit_loot_to_camp()
	assert_eq(int(_gs.seed_bag.get(SEED, 0)), bag_before + won)
	var fresh := _restart()
	assert_eq(int(fresh.seed_bag.get(SEED, 0)), bag_before + won, "Camp then a restart must not pay the seeds twice")
	_end(fresh)


func test_a_kill_during_the_revived_run_gives_back_the_fail_loot() -> void:
	_start_run()
	var bag_before: int = int(_gs.seed_bag.get(SEED, 0))
	var wallet_before: int = _gs.wallet_coins
	_gs.finish_run({SEED: 4}, 10, true, 20.0)
	var kept_seeds: int = int(_gs.last_seed_bag.get(SEED, 0))
	var kept_coins: int = _gs.last_run_coins
	assert_gt(kept_coins, 0)
	assert_true(_gs._apply_revive_clawback())
	_gs.save_player_save()
	assert_eq(_gs.wallet_coins, wallet_before, "Revive takes back the half paid on the fail")
	# Igra se gasi usred nastavljenog runa: igrač dobije ono što bi dobio da je tapnuo Camp.
	var fresh := _restart()
	assert_eq(fresh.wallet_coins, wallet_before + kept_coins, "coins taken by Revive come back")
	assert_eq(int(fresh.seed_bag.get(SEED, 0)), bag_before + kept_seeds, "seeds kept on the fail come back")
	assert_false(fresh.resume_pending)
	_end(fresh)
	var again := _restart()
	assert_eq(again.wallet_coins, wallet_before + kept_coins, "the refund is paid once")
	_end(again)


func test_the_revived_run_end_settles_the_refund() -> void:
	_start_run()
	var wallet_before: int = _gs.wallet_coins
	_gs.finish_run({SEED: 4}, 10, true, 20.0)
	assert_true(_gs._apply_revive_clawback())
	_gs.resume_pending = false
	# Nastavljeni run završi i plati sve (carry) — povrat više ne čeka.
	_gs.finish_run({SEED: 6}, 14, false, 40.0)
	assert_eq(_gs.get("revive_refund_coins"), 0)
	var wallet_after_run: int = _gs.wallet_coins
	assert_eq(wallet_after_run, wallet_before + _gs.last_run_coins, "the revived run pays its full loot once")
	_gs.deposit_loot_to_camp()
	var fresh := _restart()
	assert_eq(fresh.wallet_coins, wallet_after_run, "no refund after the revived run has paid")
	_end(fresh)
