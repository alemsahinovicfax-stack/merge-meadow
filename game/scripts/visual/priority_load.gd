class_name PriorityLoad
extends RefCounted

## Nekoliko resursa (slike bine Looksa i Ormara) u jednom poslu VISOKOG prioriteta u WorkerThreadPoolu,
## mimo reda pozadinskog učitavanja. `ResourceLoader.load_threaded_request` (BackgroundLoad) ide u
## poslove niskog prioriteta, a njih na 4 jezgre radi JEDAN thread: run i loot scena (prewarm huba,
## FIX-TEL-6c), muzika, cvijeće sezona… Slike bine su čekale iza njih ~3 s, pa je bina Ormara bila prazna
## (greske-katalog #517). Isti razlog i isti lijek kao atlas Pipa (UiPip, #147).
## Vlasnik drži objekat dok mu trebaju slike: `_out` drži resurse, pa `load()` iste putanje vraća keš.
##
## Tekstura napravljena u threadu dobije RID odmah, a sliku tek kad RenderingServer izvrši red komandi.
## Oslobođena prije toga (posao na koji niko ne čeka, brzo zatvaranje) = „Parameter "t" is null" u
## texture_2d_initialize (#518). Zato rezultate drži i statički `_outs` dok posao nije sačekan I red izvršen
## (`RenderingServer.force_sync`), pa ih tek onda pušta. Posao koji još radi pri izlasku se sačeka
## (GDScript u threadu dok se skripte gase = pad, #31).

## Pokrenuti poslovi (i oni čiji je vlasnik odustao): sačekaju se kad su gotovi ili na izlazu.
static var _running: Array[int] = []
## task → rezultati: žive dok posao nije sačekan i red komandi izvršen (vidi gore).
static var _outs: Dictionary = {}

var _task := -1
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
	var out := job._out
	var work := func() -> void:
		for p in list:
			out[p] = ResourceLoader.load(p)
	job._task = WorkerThreadPool.add_task(work, true, label)
	_running.append(job._task)
	_outs[job._task] = out
	var loop := Engine.get_main_loop() as SceneTree
	if loop != null and loop.root != null and not loop.root.tree_exiting.is_connected(_drain):
		loop.root.tree_exiting.connect(_drain)
	return job


func is_done() -> bool:
	if _task < 0:
		return true
	if not WorkerThreadPool.is_task_completed(_task):
		return false
	if _running.has(_task):
		_join([_task])
	_task = -1
	return true


## Resurs putanje `path` kad je posao gotov (null dok nije, ili ako ga nema).
func take(path: String) -> Resource:
	if not is_done():
		return null
	return _out.get(path) as Resource


## Sačekaj gotove poslove, izvrši red komandi RenderingServera, pa pusti rezultate.
static func _join(tasks: Array[int]) -> void:
	if tasks.is_empty():
		return
	for task_id in tasks:
		WorkerThreadPool.wait_for_task_completion(task_id)
		_running.erase(task_id)
	RenderingServer.force_sync()
	for task_id in tasks:
		_outs.erase(task_id)


## Gotovi poslovi čiji je vlasnik nestao (npr. bina izašla iz stabla usred pripreme).
static func _reap_done() -> void:
	var done: Array[int] = []
	for task_id: int in _running:
		if WorkerThreadPool.is_task_completed(task_id):
			done.append(task_id)
	_join(done)


static func _drain() -> void:
	_join(_running.duplicate())
	_outs.clear()


## Za testove: koliko poslova još nije sačekano.
static func running_count() -> int:
	return _running.size()
