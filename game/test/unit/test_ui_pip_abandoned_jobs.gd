## Napušten posao atlasa na niti (UiPip._raster_on_main poslije ATLAS_WAIT_MSEC) ne smije držati svoju sliku
## do izlaska iz igre: _reap_abandoned ga sačeka čim završi (optimizacija-memorija-start-paket § 3.3,
## greske-katalog #141). Atlasi se prave stvarno, pa test na kraju vraća UiPip keš kakav je bio.
extends GutTest

const FRAME_CAP := 600


func _skin() -> String:
	UiPip.data()
	var keys: Array[String] = []
	for k in UiPip._skins:
		keys.append(str(k))
	keys.sort()
	return keys[keys.size() - 1]


func _forget(key: String) -> void:
	UiPip._atlas.erase(key)
	UiPip._main_raster.erase(key)
	UiPip._job_since.erase(key)
	UiPip._job_queue.erase(key)


## Drugi poslovi u redu (iz ranijih testova) bi zadržali ovaj — završi ih prvo.
func _idle_jobs() -> void:
	for k in UiPip._jobs.keys():
		UiPip.atlas_for(str(k))
	UiPip._job_queue.clear()


func test_finished_abandoned_job_is_reaped() -> void:
	var key := _skin()
	_idle_jobs()
	_forget(key)
	UiPip.request_atlas(key)
	assert_true(UiPip._jobs.has(key), "job runs on a worker thread")
	var task_id := int(UiPip._jobs[key]["task"])
	UiPip._raster_on_main(key)
	assert_true(UiPip.atlas_has_regions(key), "atlas made on the main thread")
	assert_false(UiPip._jobs.has(key), "worker job dropped")
	var frames := 0
	while UiPip._abandoned_tasks.has(task_id) and frames < FRAME_CAP:
		await get_tree().process_frame
		frames += 1
	assert_false(UiPip._abandoned_tasks.has(task_id), "finished abandoned job is waited for (frames %d)" % frames)
	assert_true(UiPip.atlas_has_regions(key), "main-thread atlas stays")
	_forget(key)


func test_reaper_keeps_running_job_until_it_finishes() -> void:
	var key := _skin()
	_idle_jobs()
	_forget(key)
	UiPip.request_atlas(key)
	var task_id := int(UiPip._jobs[key]["task"])
	UiPip._jobs.erase(key)
	UiPip._job_since.erase(key)
	UiPip._abandoned_tasks.append(task_id)
	UiPip._reap_abandoned()
	if not WorkerThreadPool.is_task_completed(task_id):
		assert_true(UiPip._abandoned_tasks.has(task_id), "running job is not waited for (no block)")
	var frames := 0
	while UiPip._abandoned_tasks.has(task_id) and frames < FRAME_CAP:
		await get_tree().process_frame
		frames += 1
	assert_false(UiPip._abandoned_tasks.has(task_id), "reaped once it finished (frames %d)" % frames)
	assert_false(UiPip._atlas.has(key), "abandoned job does not fill the cache")
	_forget(key)
