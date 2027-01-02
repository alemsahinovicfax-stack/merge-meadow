class_name PriorityLoad
extends RefCounted

## Nekoliko resursa (slike bine Looksa i Ormara) u jednom poslu VISOKOG prioriteta u WorkerThreadPoolu,
## mimo reda pozadinskog učitavanja. `ResourceLoader.load_threaded_request` (BackgroundLoad) ide u
## poslove niskog prioriteta, a njih na 4 jezgre radi JEDAN thread: run i loot scena (prewarm huba,
## FIX-TEL-6c), muzika, cvijeće sezona… Slike bine su čekale iza njih ~3 s, pa je bina Ormara bila prazna
## (greske-katalog #517). Isti razlog i isti lijek kao atlas Pipa (UiPip, #147).
## Vlasnik drži objekat dok mu trebaju slike: `_out` drži resurse, pa `load()` iste putanje vraća keš.
## Posao koji još radi pri izlasku se sačeka (GDScript u threadu dok se skripte gase = pad, #31).
##
## Jedan posao u poolu u isto vrijeme, ostali čekaju u redu na glavnom threadu (kao UiPip._job_queue).
## Ranije je svaki start() odmah dobio nit, a niti su čekale jedna drugu na mutexu (#525): brzi ‹ › je
## zauzeo sve niti poola, „pip atlas" je čekao pa se rasterizovao na glavnom threadu, a zadnji skin je
## čekao sve ranije (mutex nije FIFO). Vlasnik koji odustane zove `cancel()`: posao u redu se ne pokrene,
## a posao koji radi se ne prekida, ali se njegovi rezultati puste čim se sačeka. Dok ima posla, pumpa
## radi svaki frejm (kao UiPip._reap_abandoned), pa gotov posao ne čeka sljedeći start().
##
## Headless (dummy renderer) nije siguran kad teksture pravi više niti odjednom: nit koja učitava i glavni
## thread koji pravi svoje teksture povremeno daju „Parameter "t" is null" u texture_2d_initialize (#518;
## `RID_PtrOwner<DummyTexture>` nije thread-safe, a RID se pravi na niti; GLES3 ima thread-safe
## `RID_Owner<Texture, true>`). Zato headless učitava odmah, na glavnom threadu, bez ijedne niti (kao
## `GameState.save_async_enabled`). Kroz red BackgroundLoada je i dalje padalo (1 od 14 punih GUT-ova, #528:
## slike napuštene pripreme se još učitavaju u niti dok sljedeći test gradi atlas dijelova). Testovi loadera
## uključe `use_threads` da provjere i put s niti.

enum State { QUEUED, RUNNING, DONE, CANCELLED }

## Put s niti (uređaj, prozor). Headless: učitavanje odmah, na glavnom threadu (vidi gore). Testovi ga mijenjaju.
static var use_threads: bool = DisplayServer.get_name() != "headless"
## Posao u poolu (najviše jedan) i njegov vlasnik.
static var _active_task := -1
static var _active: PriorityLoad = null
## Poslovi koji čekaju nit (glavni thread, redom).
static var _queue: Array[PriorityLoad] = []
## Za testove: koliko je poslova dobilo nit.
static var _started := 0

var _state := State.DONE
var _paths: Array[String] = []
var _label := ""
var _out: Dictionary = {}


## Pokreni učitavanje `paths`. Pozivalac daje samo putanje koje postoje (`ResourceLoader.exists` je već
## pitao; drugi krug istih provjera je bio u frejmu tapa). Prazna lista = odmah gotovo.
static func start(paths: Array[String], label: String = "priority load") -> PriorityLoad:
	var job := PriorityLoad.new()
	var list: Array[String] = []
	for p in paths:
		if not list.has(p):
			list.append(p)
	if list.is_empty():
		return job
	if not use_threads:
		for p in list:
			job._out[p] = ResourceLoader.load(p)
		return job
	job._paths = list
	job._label = label
	job._state = State.QUEUED
	_queue.append(job)
	_pump()
	return job


func is_done() -> bool:
	if _state == State.QUEUED or _state == State.RUNNING:
		_pump()
	return _state == State.DONE or _state == State.CANCELLED


## Resurs putanje `path` kad je posao gotov (null dok nije, ako ga nema, ili je posao otkazan).
func take(path: String) -> Resource:
	if not is_done() or _state == State.CANCELLED:
		return null
	return _out.get(path) as Resource


## Vlasniku slike više ne trebaju (nova priprema, bina van stabla). Posao u redu se nikad ne pokrene;
## posao koji radi završi svoje, ali nit piše u rječnik koji više niko ne čita, pa se resursi puste kad
## ga pumpa sačeka.
func cancel() -> void:
	if _state == State.QUEUED:
		_queue.erase(self)
	_state = State.CANCELLED
	_out = {}


## Sačekaj gotov posao (tačno jednom, bez blokiranja) i daj nit sljedećem u redu. Dok ima posla, zove se i
## svaki frejm.
static func _pump() -> void:
	if _active_task >= 0:
		if not WorkerThreadPool.is_task_completed(_active_task):
			_hook(true)
			return
		WorkerThreadPool.wait_for_task_completion(_active_task)
		_active_task = -1
		if _active != null and _active._state == State.RUNNING:
			_active._state = State.DONE
		_active = null
	while _active_task < 0 and not _queue.is_empty():
		var job: PriorityLoad = _queue.pop_front()
		if job._state != State.QUEUED:
			continue
		var out := job._out
		var list := job._paths
		var work := func() -> void:
			for p in list:
				out[p] = ResourceLoader.load(p)
		job._state = State.RUNNING
		_active = job
		_active_task = WorkerThreadPool.add_task(work, true, job._label)
		_started += 1
		var loop := Engine.get_main_loop() as SceneTree
		if loop != null and loop.root != null and not loop.root.tree_exiting.is_connected(_drain):
			loop.root.tree_exiting.connect(_drain)
	_hook(_active_task >= 0)


static func _hook(on: bool) -> void:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null:
		return
	var hooked := loop.process_frame.is_connected(_pump)
	if on and not hooked:
		loop.process_frame.connect(_pump)
	elif not on and hooked:
		loop.process_frame.disconnect(_pump)


static func _drain() -> void:
	for job in _queue:
		job._state = State.CANCELLED
	_queue.clear()
	if _active_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_active_task)
		_active_task = -1
		if _active != null and _active._state == State.RUNNING:
			_active._state = State.DONE
		_active = null
	_hook(false)


## Za testove: koliko poslova je u poolu a nije sačekano (najviše 1).
static func running_count() -> int:
	return 1 if _active_task >= 0 else 0


## Za testove: koliko poslova čeka nit.
static func queued_count() -> int:
	return _queue.size()


## Za testove: koliko je poslova dobilo nit od pokretanja igre.
static func started_count() -> int:
	return _started
