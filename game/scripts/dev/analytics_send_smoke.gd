extends SceneTree

## RET-01 analitika (2026-12-10) — pravi HTTP do lokalnog servera (TCPServer u istom procesu):
##  1. headless igra sama nikad ne uključi analitiku (bez ključa, nije Android);
##  2. prvi dan → POST /api/v0/events s App-Key, JSON niz, `day` d=0 c=danas, systemProps;
##  3. server 500 → događaj ostaje u redu i na disku; server 200 → red prazan;
##  4. tutorijal završen → `tutorial_done` jednom; reklame se broje po danu;
##  5. server ugašen → `first_merge` čeka u fajlu; novo pokretanje ga čita (ništa se ne gubi).
## Stanje ide u poseban fajl koji se briše na kraju; save se vraća (CampSmokeUtil).

const STATE := "user://analytics_smoke.json"
const KEY := "A-EU-SMOKE0000"

var _backup := ""
var _fails := 0
var _server := TCPServer.new()
var _peers: Array = []
var _requests: Array = []
var _reply_code := 200
var _outcomes: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("analytics_send_smoke: %s" % msg)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_remove_state()
	var an := get_root().get_node("Analytics")
	var gs := get_root().get_node("GameState")
	if bool(an.call("is_enabled")):
		_fail("analytics must stay off in headless runs")
	var port := 0
	for p in range(47810, 47840):
		if _server.listen(p, "127.0.0.1") == OK:
			port = p
			break
	if port == 0:
		_fail("no free local port")
		_finish()
		return
	var act: ActivityLog = gs.get("activity")
	act.reset()
	var today: String = gs.call("today_key")
	act.start(today, int(Time.get_unix_time_from_system()), 0)
	gs.set("tutorial_complete", false)
	an.connect("batch_finished", func(outcome: String, _n: int) -> void: _outcomes.append(outcome))

	# Leveli i sezone zavise od savea (smoke-all vrti i s pravim saveom) — ti ciljevi lijevka su
	# unaprijed označeni, test prati samo `day`, `tutorial_done` i `first_merge`.
	var seed := FileAccess.open(STATE, FileAccess.WRITE)
	seed.store_string(JSON.stringify({"v": 1, "sent_day": -1,
		"marks": ["level_5", "level_10", "level_15", "level_25", "season_2"]}))
	seed.close()

	# 2–3: prvi dan, server prvo pada (500).
	_reply_code = 500
	an.call("start_for_test", KEY, "http://127.0.0.1:%d" % port, STATE)
	await _wait_outcomes(1, 12.0)
	_check_first_request(today)
	var events: AnalyticsEvents = an.get("events")
	if _outcomes != ["retry"] or events.queue.size() != 1:
		_fail("HTTP 500 should keep the event queued (outcomes %s, queue %d)" % [_outcomes, events.queue.size()])
	if _state_queue_size() != 1:
		_fail("queued event must be on disk after a failed send (got %d)" % _state_queue_size())
	_reply_code = 200
	an.call("flush_now")
	await _wait_outcomes(2, 12.0)
	if _requests.size() != 2 or not events.queue.is_empty():
		_fail("HTTP 200 should empty the queue (requests %d, queue %d)" % [_requests.size(), events.queue.size()])
	if _state_queue_size() != 0:
		_fail("state file should have an empty queue after 200")

	# 4: lijevak i reklame.
	gs.set("tutorial_complete", true)
	an.call("check_now")
	an.call("check_now")
	await _wait_outcomes(3, 12.0)
	var names := _event_names(_requests.back())
	if names != ["tutorial_done"]:
		_fail("expected one tutorial_done, got %s" % [names])
	var ads := get_root().get_node("AdManager")
	ads.emit_signal("rewarded_completed", "loot_x2")
	ads.emit_signal("rewarded_completed", "revive")
	ads.emit_signal("interstitial_shown", "retry")
	var ad: Dictionary = events.ads.get("0", {})
	if int(ad.get("a", 0)) != 2 or int(ad.get("i", 0)) != 1:
		_fail("ad counters for day 0 should be a=2 i=1, got %s" % [ad])

	# 5: bez servera događaj čeka u fajlu.
	_server.stop()
	for c in _peers:
		(c.peer as StreamPeerTCP).disconnect_from_host()
	_peers.clear()
	act.first_merge_sec = 42
	an.call("check_now")
	an.call("flush_now")
	await _wait_outcomes(4, 25.0)
	if _outcomes.size() < 4 or str(_outcomes[3]) != "retry":
		_fail("no server should give retry, outcomes %s" % [_outcomes])
	var back := AnalyticsEvents.new()
	back.from_dict(JSON.parse_string(FileAccess.get_file_as_string(STATE)))
	if back.queue.size() != 1 or str(back.queue[0].eventName) != "first_merge":
		_fail("first_merge should wait on disk, got %s" % [back.queue.map(func(e: Dictionary) -> String: return str(e.eventName))])
	if back.sent_day != 0 or not back.is_marked("tutorial_done") or not back.is_marked("first_merge"):
		_fail("restart state lost day/marks: sent_day %d marks %s" % [back.sent_day, back.marks.keys()])
	if back.check_day(0, act.first_day, 0, "", {}, {}):
		_fail("a restart on the same day must not send a second day event")
	_finish()


func _check_first_request(today: String) -> void:
	if _requests.is_empty():
		_fail("no request reached the local server")
		return
	var r: Dictionary = _requests[0]
	if str(r.method) != "POST" or str(r.path) != "/api/v0/events":
		_fail("wrong request line %s %s" % [r.method, r.path])
	var h: Dictionary = r.headers
	if str(h.get("app-key", "")) != KEY:
		_fail("App-Key header missing (%s)" % [h])
	if not str(h.get("content-type", "")).begins_with("application/json"):
		_fail("Content-Type should be JSON (%s)" % h.get("content-type", ""))
	var body: Variant = JSON.parse_string(str(r.body))
	if not body is Array or (body as Array).size() != 1:
		_fail("body should be a JSON array with one event: %s" % str(r.body).left(200))
		return
	var e: Dictionary = body[0]
	for k in ["timestamp", "sessionId", "eventName", "systemProps", "props"]:
		if not e.has(k):
			_fail("event misses %s" % k)
	if str(e.get("eventName", "")) != "day":
		_fail("first event should be day, got %s" % e.get("eventName", ""))
	var p: Dictionary = e.get("props", {})
	if int(p.get("d", -1)) != 0 or str(p.get("c", "")) != today:
		_fail("day props should be d=0 c=%s, got %s" % [today, p])
	if not str(e.get("timestamp", "")).ends_with("Z") or str(e.get("sessionId", "")).length() < 10:
		_fail("timestamp / sessionId format: %s / %s" % [e.get("timestamp"), e.get("sessionId")])
	var sp: Dictionary = e.get("systemProps", {})
	for k in ["isDebug", "locale", "osName", "osVersion", "deviceModel", "appVersion", "appBuildNumber", "sdkVersion"]:
		if not sp.has(k):
			_fail("systemProps misses %s" % k)
	if str(sp.get("appVersion", "")) != str(ProjectSettings.get_setting("application/config/version", "?")) \
			or str(sp.get("appVersion", "")).is_empty() or str(sp.get("appBuildNumber", "")).is_empty():
		_fail("appVersion / appBuildNumber should come from project.godot: %s / %s" % [sp.get("appVersion"), sp.get("appBuildNumber")])


func _event_names(r: Dictionary) -> Array:
	var body: Variant = JSON.parse_string(str(r.get("body", "")))
	if not body is Array:
		return []
	return (body as Array).map(func(e: Variant) -> String: return str((e as Dictionary).get("eventName", "")))


func _state_queue_size() -> int:
	if not FileAccess.file_exists(STATE):
		return -1
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(STATE))
	if not d is Dictionary or not (d as Dictionary).get("queue") is Array:
		return -1
	return (d.queue as Array).size()


## Pumpa lokalni server dok ne stigne `n` ishoda slanja (ok / drop / retry).
func _wait_outcomes(n: int, timeout_sec: float) -> void:
	var end := Time.get_ticks_msec() + int(timeout_sec * 1000.0)
	while _outcomes.size() < n and Time.get_ticks_msec() < end:
		_pump()
		await process_frame
	if _outcomes.size() < n:
		_fail("timed out waiting for send #%d (outcomes %s)" % [n, _outcomes])


func _pump() -> void:
	if _server.is_listening():
		while _server.is_connection_available():
			_peers.append({"peer": _server.take_connection(), "buf": PackedByteArray()})
	for c in _peers.duplicate():
		if not c is Dictionary:
			continue
		var peer: StreamPeerTCP = c.peer
		peer.poll()
		var avail := peer.get_available_bytes()
		if avail > 0:
			var got: Array = peer.get_data(avail)
			if int(got[0]) == OK:
				var b: PackedByteArray = c.buf
				b.append_array(got[1])
				c.buf = b
		var req := _parse(c.buf)
		if req.is_empty():
			continue
		_requests.append(req)
		var status := "OK" if _reply_code == 200 else "Server Error"
		peer.put_data(("HTTP/1.1 %d %s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % [_reply_code, status]).to_utf8_buffer())
		peer.disconnect_from_host()
		_peers.erase(c)


## Cijeli zahtjev (zaglavlja + tijelo po Content-Length) ili {} dok ne stigne sve.
func _parse(buf: PackedByteArray) -> Dictionary:
	var text := buf.get_string_from_utf8()
	var split := text.find("\r\n\r\n")
	if split < 0:
		return {}
	var lines := text.substr(0, split).split("\r\n")
	var first := lines[0].split(" ")
	var headers := {}
	for i in range(1, lines.size()):
		var colon := lines[i].find(":")
		if colon > 0:
			headers[lines[i].substr(0, colon).strip_edges().to_lower()] = lines[i].substr(colon + 1).strip_edges()
	var length := int(headers.get("content-length", "0"))
	var body_bytes := buf.slice(text.substr(0, split + 4).to_utf8_buffer().size())
	if body_bytes.size() < length:
		return {}
	return {
		"method": first[0] if first.size() > 0 else "",
		"path": first[1] if first.size() > 1 else "",
		"headers": headers,
		"body": body_bytes.slice(0, length).get_string_from_utf8(),
	}


func _remove_state() -> void:
	for p in [STATE, STATE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _finish() -> void:
	_server.stop()
	_remove_state()
	CampSmokeUtil.restore_save(self, _backup)
	print("analytics_send_smoke: %d requests, outcomes %s" % [_requests.size(), _outcomes])
	if _fails == 0:
		print("analytics_send_smoke OK")
	quit(_fails)
