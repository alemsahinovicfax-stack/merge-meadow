## PriorityLoad: slike bine Looksa i Ormara u poslu visokog prioriteta (mimo reda BackgroundLoada, koji
## na 4 jezgre radi jedan thread iza run scene i muzike). Vraća resurse kad je posao gotov, preskače
## putanje koje nisu tražene, a posao čiji je vlasnik odustao sačeka se kasnije, ne ostaje u threadu.
extends GutTest

const SKY := "res://assets/ui/redesign/looks/stages/frost/sky.png"
const BACK := "res://assets/ui/redesign/looks/stages/frost/back.png"
const MISSING := "res://assets/ui/redesign/looks/stages/frost/nema.png"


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
