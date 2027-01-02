## PriorityLoad: slike bine Looksa i Ormara u poslu visokog prioriteta (mimo reda BackgroundLoada, koji
## na 4 jezgre radi jedan thread iza run scene i muzike). Vraća resurse kad je posao gotov, preskače
## putanje koje nisu tražene, a posao čiji je vlasnik odustao sačeka se kasnije, ne ostaje u threadu.
## Testovi idu putem s niti kao na uređaju (`use_threads`; headless ga inače gasi, #518), a jedan i putem
## kojim headless ide (odmah, na glavnom threadu).
extends GutTest

const SKY := "res://assets/ui/redesign/looks/stages/frost/sky.png"
const BACK := "res://assets/ui/redesign/looks/stages/frost/back.png"
const MISSING := "res://assets/ui/redesign/looks/stages/frost/nema.png"

var _threads_before := true


func before_each() -> void:
	_threads_before = PriorityLoad.use_threads
	PriorityLoad.use_threads = true


func after_each() -> void:
	PriorityLoad.use_threads = _threads_before


func _until_done(job: PriorityLoad, msec: int = 5000) -> bool:
	var t0 := Time.get_ticks_msec()
	while not job.is_done() and Time.get_ticks_msec() - t0 < msec:
		await get_tree().process_frame
	return job.is_done()


func test_loads_the_images() -> void:
	var paths: Array[String] = [SKY, BACK, SKY]
	var job := PriorityLoad.start(paths, "test")
	assert_true(await _until_done(job), "the job finishes")
	assert_true(job.take(SKY) is Texture2D, "sky is a texture")
	assert_true(job.take(BACK) is Texture2D, "back is a texture")
	assert_null(job.take(MISSING), "a path that was not asked for gives null")
	assert_eq(PriorityLoad.running_count(), 0, "a finished job is joined")


func test_the_same_image_comes_from_the_cache_while_the_job_is_held() -> void:
	var paths: Array[String] = [SKY]
	var job := PriorityLoad.start(paths, "test")
	assert_true(await _until_done(job))
	assert_same(load(SKY), job.take(SKY), "load() of the same path returns the held resource")


func test_nothing_to_load_is_done_at_once() -> void:
	var paths: Array[String] = []
	var job := PriorityLoad.start(paths, "test")
	assert_true(job.is_done())
	assert_eq(PriorityLoad.running_count(), 0)


func test_a_dropped_job_is_joined_later() -> void:
	var paths: Array[String] = [SKY, BACK]
	var job := PriorityLoad.start(paths, "test")
	job = null
	var t0 := Time.get_ticks_msec()
	while PriorityLoad.running_count() > 0 and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
		var none: Array[String] = []
		PriorityLoad.start(none)
	assert_eq(PriorityLoad.running_count(), 0, "the next start joins a finished job nobody holds")


## Dva posla odjednom (zatvori i odmah otvori binu): idu jedan po jedan (#518), a oba vrate svoje slike.
func test_two_jobs_at_once_both_finish() -> void:
	var first: Array[String] = [SKY]
	var second: Array[String] = [BACK, SKY]
	var a := PriorityLoad.start(first, "test a")
	var b := PriorityLoad.start(second, "test b")
	var t0 := Time.get_ticks_msec()
	while not (a.is_done() and b.is_done()) and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	assert_true(a.is_done() and b.is_done(), "both jobs finish")
	assert_not_null(a.take(SKY))
	assert_not_null(b.take(BACK))
	assert_same(a.take(SKY), b.take(SKY), "the second job gets the same image from the cache")
	assert_eq(PriorityLoad.running_count(), 0)


## Headless put (bez niti, #518 / #530): isti ugovor — slike stižu odmah, ista putanja dva puta ne smeta.
func test_without_threads_the_images_load_at_once() -> void:
	PriorityLoad.use_threads = false
	var first: Array[String] = [SKY, BACK]
	var second: Array[String] = [SKY]
	var a := PriorityLoad.start(first, "test a")
	var b := PriorityLoad.start(second, "test b")
	assert_true(a.is_done(), "the job is done at once")
	assert_true(b.is_done(), "a second job of the same path too")
	assert_true(a.take(SKY) is Texture2D and a.take(BACK) is Texture2D, "both images arrive")
	assert_same(a.take(SKY), b.take(SKY), "the same path gives the same image")
	assert_eq(PriorityLoad.running_count(), 0, "no thread job was started")


## N-73: start() drugog vlasnika sačeka i posao koji ovaj vlasnik još drži a nije provjerio. is_done() poslije
## toga mora reći „gotovo" i dati slike (ne pitati pool za već sačekan ID: „Invalid Task ID", false zauvijek).
func test_a_job_joined_by_another_start_is_still_done() -> void:
	var paths: Array[String] = [SKY]
	var job := PriorityLoad.start(paths, "test held")
	var t0 := Time.get_ticks_msec()
	while PriorityLoad.running_count() > 0 and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
		var none: Array[String] = []
		PriorityLoad.start(none)
	assert_eq(PriorityLoad.running_count(), 0, "the other start joined the held job")
	assert_true(job.is_done(), "the held job still says done")
	assert_true(job.take(SKY) is Texture2D, "and gives its image")


## Slike bina skinova (po skin: sky / back / front koje postoje). Bez DirAccess: testovi idu i iz paketa.
func _skin_sets() -> Array:
	var root := "res://assets/ui/redesign/looks/stages"
	var sets: Array = []
	for key in ["acorn", "blossom", "classic", "frost", "gardener", "honey", "knight", "lantern", "sky"]:
		var one: Array[String] = []
		for layer in ["sky", "back", "front"]:
			var p := "%s/%s/%s.png" % [root, key, layer]
			if ResourceLoader.exists(p):
				one.append(p)
		if not one.is_empty():
			sets.append(one)
	return sets


## N-75 (#527): brzi ‹ › — svaka nova priprema otkaže staru. U poolu je najviše jedan posao (ranije je svaki
## start() dobio nit, a niti su čekale na mutexu, pa je „pip atlas" ostajao bez niti), otkazani iz reda se
## nikad ne pokrenu, a zadnji dobije svoje slike.
func test_quick_starts_use_one_thread_and_cancelled_jobs_never_run() -> void:
	var sets := _skin_sets()
	assert_gte(sets.size(), 4, "stage images of at least four skins")
	if sets.size() < 4:
		return
	var script := load("res://scripts/visual/priority_load.gd") as Script
	var can_cancel := false
	var started_before := -1
	var jobs: Array[PriorityLoad] = []
	var most := 0
	for i in 8:
		if not jobs.is_empty() and jobs[-1].has_method("cancel"):
			if started_before < 0:
				started_before = int(script.call("started_count")) - 1
			jobs[-1].call("cancel")
			can_cancel = true
		var paths: Array[String] = []
		paths.assign(sets[i % sets.size()])
		jobs.append(PriorityLoad.start(paths, "test quick %d" % i))
		most = maxi(most, PriorityLoad.running_count())
	assert_eq(most, 1, "one stage job in the pool at a time, not one thread per tap")
	assert_true(can_cancel, "a stage job can be cancelled")
	var last := jobs[-1]
	assert_true(await _until_done(last), "the last job finishes")
	var last_paths: Array = sets[7 % sets.size()]
	assert_true(last.take(str(last_paths[0])) is Texture2D, "the last job gives its images")
	for i in 7:
		var paths: Array = sets[i % sets.size()]
		assert_null(jobs[i].take(str(paths[0])), "cancelled job %d gives nothing" % i)
	if can_cancel:
		var ran := int(script.call("started_count")) - started_before
		assert_lte(ran, 2, "only the first job (already running) and the last got a thread, ran %d" % ran)
	var t0 := Time.get_ticks_msec()
	while PriorityLoad.running_count() > 0 and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	assert_eq(PriorityLoad.running_count(), 0, "the cancelled running job is joined too")


## N-75: gotov posao se sačeka svaki frejm, ne tek na sljedeći start() (ranije je pool držao posao i slike
## dok neko opet ne pozove start()).
func test_a_finished_job_is_joined_without_another_start() -> void:
	var paths: Array[String] = [SKY, BACK]
	var job := PriorityLoad.start(paths, "test dropped")
	job = null
	var t0 := Time.get_ticks_msec()
	while PriorityLoad.running_count() > 0 and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	assert_eq(PriorityLoad.running_count(), 0, "the per-frame pump joined the finished job")
