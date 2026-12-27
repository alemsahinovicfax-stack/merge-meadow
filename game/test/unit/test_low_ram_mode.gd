## D4 (optimizacija memorije § 8): „mali RAM" način — prag RAM-a, prekidač za testove, D1 (Shop pregled
## traži atlas tek na susjednoj stranici huba) i D2 (oslobađanje atlasa osim nošenog / živih Pipova).
## Ne dira save; atlasi se prave stvarno (UiPip), pa test na kraju čeka napuštene poslove na niti.
extends GutTest

const GIB := 1073741824


func after_each() -> void:
	LowRamMode.force(-1)


func test_threshold_separates_3gb_from_4gb_phones() -> void:
	# MemTotal koje Android javlja: „3 GB" ~2,7–2,9 GiB, „4 GB" ~3,4–3,7 GiB.
	assert_true(LowRamMode.is_low_ram_bytes(int(1.8 * GIB)), "2 GB phone")
	assert_true(LowRamMode.is_low_ram_bytes(int(2.8 * GIB)), "3 GB phone")
	assert_true(LowRamMode.is_low_ram_bytes(LowRamMode.THRESHOLD_BYTES), "exactly at threshold")
	assert_false(LowRamMode.is_low_ram_bytes(int(3.45 * GIB)), "4 GB phone")
	assert_false(LowRamMode.is_low_ram_bytes(int(5.6 * GIB)), "6 GB phone")


func test_unknown_ram_keeps_normal_mode() -> void:
	assert_false(LowRamMode.is_low_ram_bytes(-1), "Android did not report RAM")
	assert_false(LowRamMode.is_low_ram_bytes(0))


func test_force_overrides_device() -> void:
	LowRamMode.force(1)
	assert_true(LowRamMode.on())
	LowRamMode.force(0)
	assert_false(LowRamMode.on())


func test_near_hub_page_is_current_or_adjacent_page() -> void:
	var view := Rect2(0, 0, 1080, 1920)
	var card := Rect2(60, 300, 460, 520)
	assert_true(ItemPreview.near_hub_page(card, view), "card on the current page")
	assert_true(ItemPreview.near_hub_page(Rect2(card.position - Vector2(1080, 0), card.size), view), "page to the left")
	assert_true(ItemPreview.near_hub_page(Rect2(card.position + Vector2(1080, 0), card.size), view), "page to the right")
	assert_false(ItemPreview.near_hub_page(Rect2(card.position - Vector2(2160, 0), card.size), view), "Shop seen from Home (two pages away)")
	assert_false(ItemPreview.near_hub_page(Rect2(card.position + Vector2(2160, 0), card.size), view), "two pages to the right")


func _two_skins() -> Array[String]:
	UiPip.data()
	var keys: Array[String] = []
	for k in UiPip._skins:
		keys.append(str(k))
	keys.sort()
	return keys.slice(0, 2)


func test_release_keeps_listed_skins_and_drops_the_rest() -> void:
	var keys := _two_skins()
	assert_eq(keys.size(), 2, "at least two skins in data/pip")
	var keep := keys[0]
	var drop := keys[1]
	UiPip.atlas_for(keep)
	UiPip.atlas_for(drop)
	assert_true(UiPip._atlas.has(drop))
	var released := UiPip.release_atlases_except([keep] as Array[String])
	assert_gte(released, 1)
	assert_true(UiPip._atlas.has(keep), "kept skin stays")
	assert_true(UiPip.atlas_has_regions(keep))
	assert_false(UiPip._atlas.has(drop), "other skin released")
	# Ponovo zatražen skin se crta iznova (Shop poslije runa).
	assert_true(UiPip.atlas_has_regions(drop) == false)
	UiPip.atlas_for(drop)
	assert_true(UiPip.atlas_has_regions(drop), "released skin can be rebuilt")


func test_release_abandons_queued_and_running_jobs() -> void:
	var keys := _two_skins()
	var keep := keys[0]
	var drop := keys[1]
	UiPip.release_atlases_except([] as Array[String])
	UiPip.atlas_for(keep)
	UiPip.request_atlas(drop)
	assert_true(UiPip._jobs.has(drop) or UiPip._job_queue.has(drop), "job started")
	UiPip.release_atlases_except([keep] as Array[String])
	assert_false(UiPip._jobs.has(drop), "running job dropped")
	assert_false(UiPip._job_queue.has(drop), "queued job dropped")
	# Završen napušteni posao ne smije vratiti atlas u keš.
	for task_id in UiPip._abandoned_tasks:
		WorkerThreadPool.wait_for_task_completion(task_id)
	UiPip._abandoned_tasks.clear()
	UiPip.atlas_ready(keep)
	assert_false(UiPip._atlas.has(drop), "finished abandoned job is not cached")


func test_release_unused_keeps_equipped_and_live_pips() -> void:
	var keys := _two_skins()
	var live := keys[1] if keys[1] != UiPip.equipped_skin_key() else keys[0]
	var pip := UiPip.new()
	pip.follow_equipped = false
	pip.skin = live
	add_child_autofree(pip)
	UiPip.atlas_for(UiPip.equipped_skin_key())
	UiPip.release_unused_atlases()
	assert_true(UiPip._atlas.has(UiPip.equipped_skin_key()), "equipped skin stays")
	assert_true(UiPip._atlas.has(live), "skin of a live Pip stays")
