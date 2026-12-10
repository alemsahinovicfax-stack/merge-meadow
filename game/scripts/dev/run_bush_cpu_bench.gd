extends SceneTree

## Dev (FIX-TEL-9a): CPU cijena nagradnog grma — bez GPU šuma, sat ručni. Laptop jako šeta
## (termika), zato svaka varijanta ide REPS puta naizmjenično; ispisuje se minimum + medijan.
##   ref       — referentni posao (1000 × sin), koliko je laptop „brz" taj čas
##   spawn     — run._spawn_bush (setup + _ready + crtež grma), µs po grmu
##   collect   — run._on_bush_collected (brojanje + RunBushFx.play: prsten, listovi, rasipanje)
##   fly       — 60 frejmova leta komada (tweenovi ScatterBursta guraju se custom_step), µs / frejm
##   prepare   — RunBushFx.prepare(sezona) hladno, jednom po sezoni (glavni thread), pa prvi grm
##               sa sjemenom odmah (čeka pozadinski thread) ili 45 frejmova kasnije (kao u igri)
## Brojevi „prije" (plan-fix-tel-9a-grm) su s prvom verzijom ovog bencha, na API-ju prije 9a.
## Headless:  godot --headless --path game -s scripts/dev/run_bush_cpu_bench.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const REPS := 5
const PER_REP := 40
const DT := 1.0 / 60.0
const SEASONS := [
	"country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
	"moonlit_warren", "coral_tide", "starfall_glade", "ember_fen",
]

var _backup := ""
var _results: Dictionary = {}


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var gs := get_root().get_node("GameState")
	gs.set("skip_debug_season_unlock", true)
	gs.set("tutorial_complete", true)
	gs.call("debug_unlock_all_seasons")
	gs.set("active_season_id", "country_bloom")
	gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	get_root().add_child(run)
	await _frames(30)
	run.set_process(false)
	var player: Node2D = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	var world := run.get_node("World")
	for c in world.get_children():
		c.free()
	var fx: Node = run.get("bush_fx")
	# Hladno učitavanje tekstura po sezoni (prvi put u ovom procesu).
	var prep: Array = []
	var first: Array = []
	var ready: Array = []
	for s in SEASONS:
		gs.set("active_season_id", s)
		var a := Time.get_ticks_usec()
		fx.call("prepare", s)
		prep.append(float(Time.get_ticks_usec() - a))
		# Pola sezona: grm sa sjemenom ODMAH poslije prepare (najgore — pozadinski thread još radi,
		# čeka se). Druga polovina: 45 frejmova kasnije, kao u igri (prvi grm dođe poslije
		# odbrojavanja) — thread je gotov.
		var later := SEASONS.find(s) % 2 == 1
		if later:
			await _frames(45)
		a = Time.get_ticks_usec()
		var fb: Node2D = run.call("_spawn_bush", 0, -400.0, {"kind": "seed", "amount": 2})
		(ready if later else first).append(float(Time.get_ticks_usec() - a))
		fb.free()
		run.set("_bush", null)
	gs.set("active_season_id", "country_bloom")
	fx.call("prepare", "country_bloom")
	var prep_sum := 0.0
	var prep_max := 0.0
	for v in prep:
		prep_sum += float(v)
		prep_max = maxf(prep_max, float(v))
	for _r in REPS:
		_add("ref", _ref())
		_add("spawn", _spawn(run))
		_add("collect", _collect(run, fx))
		_add("fly", _fly(run, fx))
		await process_frame
	for k in ["ref", "spawn", "collect", "fly"]:
		var arr: Array = _results[k]
		arr.sort()
		print("BUSH %-8s min %8.1f µs  median %8.1f µs" % [k, float(arr[0]), float(arr[arr.size() / 2])])
	print("BUSH prepare cold: total %.1f ms, max %.1f ms (8 sezona)" % [prep_sum / 1000.0, prep_max / 1000.0])
	first.sort()
	print("BUSH first seed bush right after prepare: median %.1f ms, max %.1f ms" % [float(first[first.size() / 2]) / 1000.0, float(first[first.size() - 1]) / 1000.0])
	ready.sort()
	print("BUSH first seed bush 45 frames after prepare: median %.2f ms, max %.2f ms" % [float(ready[ready.size() / 2]) / 1000.0, float(ready[ready.size() - 1]) / 1000.0])
	var b: Node2D = run.call("_spawn_bush", 0, -400.0)
	print("BUSH nodes per bush: %d (canvas items %d)" % [_count(b), _canvas(b)])
	print("BUSH burst parts pool: %d nodes in BushBurst" % _count(fx))
	b.free()
	run.set("_bush", null)
	run.queue_free()
	await _frames(3)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _add(key: String, v: float) -> void:
	if not _results.has(key):
		_results[key] = []
	(_results[key] as Array).append(v)


func _ref() -> float:
	var a := Time.get_ticks_usec()
	var acc := 0.0
	for i in 1000:
		acc += sin(float(i) * 0.01)
	return float(Time.get_ticks_usec() - a)


## Prosjek µs po grmu: _spawn_bush (setup + add_child → _ready → crtež), pa free.
func _spawn(run: Node) -> float:
	var total := 0
	for i in PER_REP:
		var a := Time.get_ticks_usec()
		var b: Node2D = run.call("_spawn_bush", i % 2, -400.0)
		total += Time.get_ticks_usec() - a
		b.free()
		run.set("_bush", null)
	return float(total) / float(PER_REP)


## Prosjek µs po pokupljenom grmu (bez spawna): _on_bush_collected → RunBushFx.play.
func _collect(run: Node, fx: Node) -> float:
	var total := 0
	for i in PER_REP:
		var b: Node2D = run.call("_spawn_bush", i % 2, -400.0)
		var a := Time.get_ticks_usec()
		run.call("_on_bush_collected", b)
		total += Time.get_ticks_usec() - a
		b.free()
		run.set("_bush", null)
		fx.call("clear")
		var sc: Node = run.get("scatter_fx")
		if sc != null:
			sc.call("clear")
	return float(total) / float(PER_REP)


## µs po frejmu leta: jedan grm na 30 frejmova, tweenovi se guraju ručno.
func _fly(run: Node, fx: Node) -> float:
	var total := 0
	var frames := 60
	var sc: Node = run.get("scatter_fx")
	for f in frames:
		if f % 30 == 0:
			var b: Node2D = run.call("_spawn_bush", 0, -400.0)
			run.call("_on_bush_collected", b)
			b.free()
			run.set("_bush", null)
		var a := Time.get_ticks_usec()
		for owner in [fx, sc]:
			if owner == null:
				continue
			var tweens: Array = owner.get("_tweens")
			for t in tweens:
				var tw := t as Tween
				if tw != null and tw.is_valid() and tw.is_running():
					tw.custom_step(DT)
		total += Time.get_ticks_usec() - a
	fx.call("clear")
	if sc != null:
		sc.call("clear")
	return float(total) / float(frames)


func _count(n: Node) -> int:
	var c := 0
	for ch in n.get_children():
		c += 1 + _count(ch)
	return c


func _canvas(n: Node) -> int:
	var c := 0
	for ch in n.get_children():
		if ch is CanvasItem:
			c += 1
		c += _canvas(ch)
	return c
