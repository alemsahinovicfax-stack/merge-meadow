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
## Poslovi idu jedan po jedan (`_lock`): najviše jedna dodatna nit uz prewarm run scene (#517).
##
## Headless (dummy renderer) nije siguran kad teksture pravi više niti odjednom: nit koja učitava i glavni
## thread koji pravi svoje teksture povremeno daju „Parameter "t" is null" u texture_2d_initialize (#518;
## sonda `scripts/dev/priority_load_race_probe.gd`: isto i sa BackgroundLoadom, a s pravim rendererom 0).
## Posao visokog prioriteta kreće odmah, baš dok se Ormar gradi, pa je GUT padao češće. Zato headless ide
## starim putem, kroz red BackgroundLoada (kao `GameState.save_async_enabled`). Testovi loadera uključe
## `use_threads` da provjere i put s niti.

## Put s niti (uređaj, prozor). Headless: BackgroundLoad (vidi gore). Testovi ga mijenjaju.
static var use_threads: bool = DisplayServer.get_name() != "headless"
## Pokrenuti poslovi (i oni čiji je vlasnik odustao): sačekaju se kad su gotovi ili na izlazu.
static var _running: Array[int] = []
## Jedan posao u isto vrijeme (vidi gore).
static var _lock := Mutex.new()

var _task := -1
## Headless: putanje tražene kroz BackgroundLoad dok ih posao ne preuzme.
var _queued: Array[String] = []
var _out: Dictionary = {}


## Pokreni učitavanje `paths`. Pozivalac daje samo putanje koje postoje (`ResourceLoader.exists` je već
## pitao; drugi krug istih provjera je bio u frejmu tapa). Prazna lista = odmah gotovo.
static func start(paths: Array[String], label: String = "priority load") -> PriorityLoad:
	_reap_done()
	var job := PriorityLoad.new()
	var list: Array[String] = []
	for p in paths:
		if not list.has(p):
			list.append(p)
	if list.is_empty():
		return job
	if not use_threads:
		for p in list:
			BackgroundLoad.request(p)
		job._queued = list
		return job
	var out := job._out
	var lock := _lock
	var work := func() -> void:
		lock.lock()
		for p in list:
			out[p] = ResourceLoader.load(p)
		lock.unlock()
	job._task = WorkerThreadPool.add_task(work, true, label)
	_running.append(job._task)
	var loop := Engine.get_main_loop() as SceneTree
	if loop != null and loop.root != null and not loop.root.tree_exiting.is_connected(_drain):
		loop.root.tree_exiting.connect(_drain)
	return job


func is_done() -> bool:
	if not _queued.is_empty():
		return _collect_queued()
	if _task < 0:
		return true
	if not _running.has(_task):
		# Već sačekan (`_reap_done` nekog drugog start()-a): rezultati su u `_out`. Pitati pool za taj ID
		# bi ispisalo „Invalid Task ID" i vraćalo false zauvijek: bina bi ostala prazna (#523).
		_task = -1
		return true
	if not WorkerThreadPool.is_task_completed(_task):
		return false
	_join([_task])
	_task = -1
	return true


## Resurs putanje `path` kad je posao gotov (null dok nije, ili ako ga nema).
func take(path: String) -> Resource:
	if not is_done():
		return null
	return _out.get(path) as Resource


## Headless: kad nijedna putanja više nije u toku, preuzmi sve. Već preuzeta (drugi posao iste putanje)
## dolazi iz keša, dok je onaj drugi drži; inače se učita ovdje.
func _collect_queued() -> bool:
	for p in _queued:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	for p in _queued:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
			_out[p] = ResourceLoader.load_threaded_get(p)
		else:
			_out[p] = ResourceLoader.load(p)
	_queued.clear()
	return true


## Sačekaj gotove poslove (svaki tačno jednom).
static func _join(tasks: Array[int]) -> void:
	for task_id in tasks:
		WorkerThreadPool.wait_for_task_completion(task_id)
		_running.erase(task_id)


## Pusti rezultate gotovih poslova koje vlasnik više ne drži (otkazana priprema bine: ~2,4 MB po skinu
## dok ih pool drži). Bina ovo zove kad se zatvori ili izađe iz stabla; inače tek sljedeći start().
static func release_finished() -> void:
	_reap_done()


## Sačekaj gotove poslove (i one čiji vlasnik još nije pitao: njegov is_done() to zna, #523).
static func _reap_done() -> void:
	var done: Array[int] = []
	for task_id: int in _running:
		if WorkerThreadPool.is_task_completed(task_id):
			done.append(task_id)
	_join(done)


static func _drain() -> void:
	_join(_running.duplicate())


## Za testove: koliko poslova još nije sačekano.
static func running_count() -> int:
	return _running.size()
