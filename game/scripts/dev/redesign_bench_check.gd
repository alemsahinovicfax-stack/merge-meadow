extends SceneTree

## Dev test (2026-12-27): brza headless provjera redesign bencha — bez GPU-a, bez prozora.
## 1) svaka redesign_bench_*.gd skripta se kompajlira; 2) svaki case × varijanta × RM se izgradi,
## vrti MM_CHECK_FRAMES frejmova (step + _process) i očisti bez grešaka; 3) čvorovi se ne gomilaju
## (broj čvorova poslije teardowna se vrati). Izlaz: "REDESIGN BENCH CHECK OK" ili FAIL + exit 1.
##   godot --headless --path game --audio-driver Dummy -s res://scripts/dev/redesign_bench_check.gd
## Env: MM_ONLY=list,popup,… (efekti) ili prefiksi case-a (npr. list_focus), MM_CHECK_FRAMES=12.
## Provjera koja ne pokrene nijedan case pada (pogrešan filter ne smije dati „OK").
## Krug 3: efekat može imati phase_check() → lista prekršaja faze (MM_PHASE, podrazumijevano 2: npr.
## latice ili zrake u pop-upu, swish, iskre / bljesak / veo u Merge Hintu, njihanje u Journalu). Merge
## Hint T3 i usisavanje traže MM_CHECK_FRAMES ≥ 40.

const SCRIPTS := [
	"res://scripts/dev/redesign_bench_kit.gd",
	"res://scripts/dev/redesign_bench.gd",
	"res://scripts/dev/redesign_bench_runner.gd",
	"res://scripts/dev/redesign_phone_bench.gd",
	"res://scripts/dev/redesign_vram_crops.gd",
	"res://scripts/dev/redesign_bench_seasons_list.gd",
	"res://scripts/dev/redesign_bench_season_popup.gd",
	"res://scripts/dev/redesign_bench_looks_run.gd",
	"res://scripts/dev/redesign_bench_merge_hint.gd",
	"res://scripts/dev/redesign_bench_journal.gd",
]
const EFFECTS := {
	"list": "res://scripts/dev/redesign_bench_seasons_list.gd",
	"popup": "res://scripts/dev/redesign_bench_season_popup.gd",
	"looks": "res://scripts/dev/redesign_bench_looks_run.gd",
	"hint": "res://scripts/dev/redesign_bench_merge_hint.gd",
	"journal": "res://scripts/dev/redesign_bench_journal.gd",
}

var _fails: Array[String] = []
var _backup := ""
var _errors := _ErrorCounter.new()
var _ran := 0


## Broji greške skripti i motora (Logger, Godot 4.5+): runtime greška u efektu obara provjeru.
class _ErrorCounter:
	extends Logger
	var count := 0
	var first: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		count += 1
		if first.size() < 12:
			first.append("%s:%d %s %s %s" % [file, line, function, code, rationale])
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	OS.add_logger(_errors)
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var only := OS.get_environment("MM_ONLY")
	var frames := int(OS.get_environment("MM_CHECK_FRAMES")) if OS.get_environment("MM_CHECK_FRAMES").is_valid_int() else 12
	for p in SCRIPTS:
		if not ResourceLoader.exists(p):
			print("CHECK skip (nema) %s" % p)
			continue
		var s := load(p) as GDScript
		if s == null or not s.can_instantiate():
			_fails.append("compile %s" % p)
	var gs := get_root().get_node("GameState")
	gs.set("tutorial_complete", true)
	gs.set("skip_debug_season_unlock", true)
	var grown: Dictionary = gs.get("crystal_stash_domain").grown
	for d in SeasonCatalog.all_defs():
		for tp in d.seed_type_ids:
			grown[str(tp)] = 1
	var host := Control.new()
	host.size = Vector2(1080, 2400)
	get_root().add_child(host)
	await _frames(2)
	var tokens: PackedStringArray = only.split(",", false) if not only.is_empty() else PackedStringArray()
	var case_tokens: Array = Array(tokens).filter(func(t: String) -> bool: return not EFFECTS.has(t))
	for key in EFFECTS:
		if not tokens.is_empty() and not tokens.has(key) and case_tokens.is_empty():
			continue
		var path: String = EFFECTS[key]
		if not ResourceLoader.exists(path):
			continue
		var gd := load(path) as GDScript
		if gd == null or not gd.can_instantiate():
			continue
		var effect: RefCounted = gd.new()
		var selected: Array = (effect.call("cases") as Array).filter(func(cs: Dictionary) -> bool:
			var cid := str(cs["id"])
			return tokens.is_empty() or tokens.has(key) or case_tokens.any(func(t: String) -> bool: return cid.begins_with(t)))
		if selected.is_empty():
			continue
		if effect.has_method("prepare"):
			await effect.call("prepare", Vector2(1080, 2400))
		for cs in selected:
			for v in cs["variants"]:
				for rm in cs.get("rm", [false]):
					gs.set("reduce_motion", bool(rm))
					var n0 := host.get_child_count()
					await effect.call("build", str(cs["id"]), str(v), bool(rm), host, Vector2(1080, 2400))
					if host.get_child_count() <= n0:
						_fails.append("%s/%s/%s: build ništa ne dodaje" % [key, cs["id"], v])
					for f in frames:
						effect.call("step", float(f) * 0.25)
						await process_frame
					var nfo := str(effect.call("info"))
					if effect.has_method("phase_check"):
						for issue in (effect.call("phase_check") as Array):
							_fails.append("%s/%s/%s rm%d: %s" % [key, cs["id"], v, int(bool(rm)), issue])
					await effect.call("teardown")
					await _frames(3)
					if host.get_child_count() != n0:
						_fails.append("%s/%s/%s: teardown ostavlja %d čvorova" % [key, cs["id"], v, host.get_child_count() - n0])
					print("CHECK ok %s %s %s rm%d — %s" % [key, cs["id"], v, int(bool(rm)), nfo])
					_ran += 1
	gs.set("reduce_motion", false)
	host.queue_free()
	await _frames(3)
	CampSmokeUtil.restore_save(self, _backup)
	OS.remove_logger(_errors)
	if _ran == 0:
		_fails.append("nijedan case nije pokrenut (MM_ONLY=%s)" % only)
	if _errors.count > 0:
		_fails.append("%d grešaka skripti/motora tokom provjere" % _errors.count)
		for e in _errors.first:
			print("CHECK ERR %s" % e)
	if _fails.is_empty():
		print("REDESIGN BENCH CHECK OK")
		quit(0)
	else:
		for f in _fails:
			print("CHECK FAIL %s" % f)
		print("REDESIGN BENCH CHECK FAIL (%d)" % _fails.size())
		quit(1)
