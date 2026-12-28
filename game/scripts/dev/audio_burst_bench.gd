extends SceneTree

## Rafali zvuka (zvuk-audit-b24 § 3): isti efekat 20–30 puta u kratkom vremenu, kao u igri.
##   reward_tick = berba / Journal ★3 / žbun u runu (ScatterBurst: komad svakih 45 ms, do 24 u letu)
##   coin        = coini u runu i Campu (magnet: više u istom frejmu)
##   merge       = combo u Areni (korak lanca izvana, 0…12)
##   oluja       = sve odjednom + ui_tap: pun bazen od 12 glasova, koga AudioManager prekine
## Mjeri: koliko poziva prođe (cooldown), najviše glasova istog zvuka, pun bazen, prekinuti
## tuđi zvukovi, i trajanje Sfx.play (µs) na glavnom threadu.
## `stack` = najglasniji zbir glasova istog zvuka (snaga, po volume_db playera) iznad jednog glasa
## na jačini iz kataloga: 4 glasa = +6,0 dB; Z4 (coin, stack_db −2) = +3,6 dB na početku rafala, a
## `stack end` = zbir na kraju rafala (Z4: 4 glasa po −6 dB = 0,0). `kept` = da li dugi zvukovi s
## početka (fanfare) i dalje sviraju bez prekida poslije rafala (Z3).
## Pokretanje (tiho, na kopiji savea):
##   APPDATA=<scratch> Godot --headless --audio-driver Dummy --path game -s res://scripts/dev/audio_burst_bench.gd

var _am: Node
var _pool: Array = []
var _backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _run() -> void:
	_am = root.get_node_or_null("AudioManager")
	if _am == null:
		push_error("audio_burst_bench: AudioManager missing")
		quit(1)
		return
	_pool = _am.get("_pool")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 10000:
		if str(_am.get("_sfx_loading")).is_empty() and (_am.get("_sfx_queue") as Array).is_empty():
			break
		await process_frame
	print("bench: sfx loaded in %d ms, pool %d, mix rate %d" % [Time.get_ticks_msec() - t0, _pool.size(), AudioServer.get_mix_rate()])
	_am.call("play_music", "", 0.01)
	await _sanity()
	# MM_PART=cost: samo trajanje play() (bez rafala).
	if OS.get_environment("MM_PART") != "cost":
		await _scenarios()
	await _cold_cost()
	_am.call("stop_all_sfx")
	await create_timer(0.3).timeout
	CampSmokeUtil.restore_save(self, _backup)
	print("audio_burst_bench done")
	quit(0)


func _scenarios() -> void:
	await _scenario("baseline: ui_tap x30 / 300 ms (one at a time)", ["ui_tap"], 30, 300000)
	await _scenario("reward_tick x30 / 45 ms (1 burst stagger)", ["reward_tick"], 30, 45000)
	await _scenario("reward_tick x30 / 15 ms (3-4 bursts at once)", ["reward_tick"], 30, 15000)
	await _scenario("reward_tick x30 / same frame", ["reward_tick"], 30, 0)
	await _scenario("coin x30 / 20 ms (magnet)", ["coin"], 30, 20000)
	await _scenario("coin x30 / 40 ms", ["coin"], 30, 40000)
	await _scenario("merge x20 / 90 ms (combo steps)", ["merge"], 20, 90000, true)
	await _scenario("storm: reward_tick+coin+merge+ui_tap x60 / 8 ms", ["reward_tick", "coin", "merge", "ui_tap"], 60, 8000)
	await _scenario("storm + long sounds (purchase_ok, field_clear, unlock first)", ["reward_tick", "coin", "merge", "seed_land"], 60, 6000, false, ["purchase_ok", "field_clear", "unlock"])
	await _scenario("storm + one fanfare (unlock first)", ["reward_tick", "coin", "merge", "seed_land"], 60, 6000, false, ["unlock"])


## Dummy driver mora miksati (pozicija ide, zvuk završi), inače brojevi glasova ne vrijede.
func _sanity() -> void:
	_am.call("stop_all_sfx")
	(_am.get("_last_ms") as Dictionary).clear()
	_am.call("play", "ui_tap")
	var p: AudioStreamPlayer = null
	for q in _pool:
		if (q as AudioStreamPlayer).playing:
			p = q
	await create_timer(0.05).timeout
	var pos := p.get_playback_position() if p != null else -1.0
	await create_timer(0.4).timeout
	print("bench: sanity ui_tap pos after 50 ms = %.3f s, still playing after 450 ms = %s" % [pos, str(p.playing if p != null else "n/a")])


func _busy() -> int:
	var n := 0
	for p in _pool:
		if (p as AudioStreamPlayer).playing:
			n += 1
	return n


func _voices(id: String) -> int:
	var n := 0
	for p in _pool:
		if (p as AudioStreamPlayer).playing and str(p.get_meta("sfx", "")) == id:
			n += 1
	return n


## Zbir glasova istog zvuka koji sviraju (snaga po volume_db), u dB iznad jednog glasa na jačini
## iz kataloga.
func _stack_db(id: String) -> float:
	var one := float((_am.get("_sfx") as Dictionary).get(id, {}).get("db", 0.0))
	var power := 0.0
	for p in _pool:
		var q := p as AudioStreamPlayer
		if q.playing and str(q.get_meta("sfx", "")) == id:
			power += pow(10.0, (q.volume_db - one) / 10.0)
	if power <= 0.0:
		return -100.0
	return 10.0 * log(power) / log(10.0)


## Razmak unutar istog frejma (headless frejm na opterećenom laptopu traje 30–80 ms, pa bi
## await frejma spojio više poziva u jedan trenutak); audio thread miksa paralelno.
## OS.delay_usec na Windowsu spava u koracima ~15 ms (razmak 45 ms ispadne 31 + 62 i cooldown
## od 30 ms odbije pola poziva), pa se zadnjih 20 ms čeka u petlji.
func _wait_until(usec: int) -> void:
	var left := usec - Time.get_ticks_usec()
	if left > 20000:
		OS.delay_usec(left - 20000)
	while Time.get_ticks_usec() < usec:
		pass


func _scenario(label: String, ids: Array, calls: int, spacing_us: int, combo: bool = false, first: Array = []) -> void:
	_am.call("stop_all_sfx")
	(_am.get("_last_ms") as Dictionary).clear()
	(_am.get("_chain") as Dictionary).clear()
	await create_timer(0.1).timeout
	for id in first:
		_am.call("play", str(id))
	var times: Array[int] = []
	var ok := 0
	var cut_same := 0
	var cut_other: Dictionary = {}
	var max_voices := {}
	var max_stack := {}
	var max_busy := 0
	var start := Time.get_ticks_usec()
	var prev := start
	for i in calls:
		# Razmak od prethodnog poziva (kao događaji u igri): kasni poziv ne skrati sljedeći razmak.
		if spacing_us > 0 and i > 0:
			_wait_until(prev + spacing_us)
		prev = Time.get_ticks_usec()
		var id := str(ids[i % ids.size()])
		var before: Array = []
		for p in _pool:
			before.append([(p as AudioStreamPlayer).playing, str(p.get_meta("sfx", "")), (p as AudioStreamPlayer).get_playback_position()])
		var step := (i % 13) if combo else -1
		var t := Time.get_ticks_usec()
		var played := bool(_am.call("play", id, step))
		times.append(Time.get_ticks_usec() - t)
		if played:
			ok += 1
			for k in _pool.size():
				var p: AudioStreamPlayer = _pool[k]
				var was: Array = before[k]
				# Isti player, ponovo pokrenut (pozicija se vratila na početak) dok je svirao.
				if bool(was[0]) and str(p.get_meta("sfx", "")) == id and p.get_playback_position() < float(was[2]) - 0.0001:
					if str(was[1]) == id:
						cut_same += 1
					else:
						cut_other[str(was[1])] = int(cut_other.get(str(was[1]), 0)) + 1
		max_busy = maxi(max_busy, _busy())
		for sid in ids:
			max_voices[sid] = maxi(int(max_voices.get(sid, 0)), _voices(str(sid)))
			max_stack[sid] = maxf(float(max_stack.get(sid, -100.0)), _stack_db(str(sid)))
	var elapsed_ms := (Time.get_ticks_usec() - start) / 1000.0
	var kept := {}
	for id in first:
		kept[str(id)] = _voices(str(id)) > 0
	var stack_txt := {}
	for sid in max_stack:
		stack_txt[sid] = "%+.1f / end %+.1f" % [float(max_stack[sid]), maxf(_stack_db(str(sid)), -99.0)]
	times.sort()
	var total := 0
	for v in times:
		total += v
	print("bench: %s | %.0f ms | played %d/%d | max voices %s | stack dB %s | pool busy max %d/12 | cut same %d | cut other %s | kept %s | play() us median %d mean %.1f p95 %d max %d" % [
		label, elapsed_ms, ok, calls, str(max_voices), str(stack_txt), max_busy, cut_same, str(cut_other), str(kept),
		times[times.size() / 2], float(total) / float(times.size()), times[int(times.size() * 0.95)], times[-1]])
	await create_timer(0.6).timeout


## Prvi play() efekta čiji fajl još nije u kešu (učita se sinhrono) — koliko košta.
func _cold_cost() -> void:
	var path := "res://assets/audio/sfx/reward_tick.wav"
	var t := Time.get_ticks_usec()
	var s := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	print("bench: cold load reward_tick %d us (%s)" % [Time.get_ticks_usec() - t, s.get_class()])
	var w := s as AudioStreamWAV
	if w != null:
		print("bench: reward_tick format %d stereo %s mix_rate %d data %d B" % [w.format, str(w.stereo), w.mix_rate, w.data.size()])
	# Koliko od play() je sam Godot (AudioStreamPlayer.play), a koliko AudioManager (cooldown,
	# izbor glasa po bazenu od 12, lanac): isti zvuk, isti razmak, goli player na SFX busu.
	var raw := AudioStreamPlayer.new()
	raw.bus = &"SFX"
	root.add_child(raw)
	raw.stream = (_am.get("_streams") as Dictionary).get(path) as AudioStream
	var raw_t: Array[int] = []
	var am_t: Array[int] = []
	for i in 40:
		_wait_until(Time.get_ticks_usec() + 50000)
		var t0 := Time.get_ticks_usec()
		raw.play()
		raw_t.append(Time.get_ticks_usec() - t0)
		_wait_until(Time.get_ticks_usec() + 50000)
		t0 = Time.get_ticks_usec()
		_am.call("play", "reward_tick")
		am_t.append(Time.get_ticks_usec() - t0)
	raw_t.sort()
	am_t.sort()
	print("bench: play() us median — raw AudioStreamPlayer %d (p95 %d), AudioManager.play %d (p95 %d)" % [
		raw_t[20], raw_t[37], am_t[20], am_t[37]])
	# Dijelovi AudioManager.play: ponovno postavljanje streama na player i izbor glasa.
	var st := raw.stream
	var set_t: Array[int] = []
	var voice_t: Array[int] = []
	for i in 40:
		_wait_until(Time.get_ticks_usec() + 50000)
		var t1 := Time.get_ticks_usec()
		raw.stream = st
		raw.play()
		set_t.append(Time.get_ticks_usec() - t1)
		t1 = Time.get_ticks_usec()
		_am.call("_voice_for", "reward_tick", 3)
		voice_t.append(Time.get_ticks_usec() - t1)
	set_t.sort()
	voice_t.sort()
	print("bench: parts us median — stream re-set + play %d (p95 %d), _voice_for %d (p95 %d)" % [
		set_t[20], set_t[37], voice_t[20], voice_t[37]])
	raw.stop()
	raw.queue_free()
