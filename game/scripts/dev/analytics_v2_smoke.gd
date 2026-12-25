extends SceneTree

## Build 23 (analitika v2) — pravi tok igre do lokalnog servera (TCPServer u istom procesu):
##  1. start s markerom "fg" od prošle sesije i saveom vraćenim iz .bak → `err_unclean` i
##     `err_save_restored` (događaji o greškama su u igri ISKLJUČENI; test ih uključi samo za sebe);
##  2. pad na levelu 12 → `first_fail` jednom; Revive povrat; prelaz; ×2 iz reklame; prodaja u Campu;
##     AdMob paid event — sve ide u zbir, ništa ne ide odmah;
##  3. pauza dok je reklama preko ekrana ne šalje zbir; prava pauza šalje jedan `summary` čiji zbir
##     zarade i potrošnje = promjena novčanika, a marker sesije postane "bg";
##  4. Skip u vodiču i pristanak (UMP) — jednom; nijedno svojstvo nije slobodan tekst.
## Stanje i marker idu u posebne fajlove koji se brišu na kraju; save se vraća (CampSmokeUtil).

const STATE := "user://analytics_v2_smoke.json"
const MARKER := "user://analytics_v2_smoke_marker.cfg"
const KEY := "A-EU-SMOKE0000"
const SID := "country_bloom"
const SAFE_TEXT := "^[a-z0-9_]{0,32}$"

var _backup := ""
var _fails := 0
var _server := TCPServer.new()
var _peers: Array = []
var _requests: Array = []
var _safe := RegEx.create_from_string(SAFE_TEXT)


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("analytics_v2_smoke: %s" % msg)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_remove_files()
	var an := get_root().get_node("Analytics")
	var gs := get_root().get_node("GameState")
	var ads := get_root().get_node("AdManager")
	if bool(an.call("is_enabled")):
		_fail("analytics must stay off in headless runs")
	if AnalyticsEvents.ERROR_EVENTS_ENABLED:
		_fail("error events must stay OFF until the new privacy policy is published")
	var port := 0
	for p in range(47840, 47870):
		if _server.listen(p, "127.0.0.1") == OK:
			port = p
			break
	if port == 0:
		_fail("no free local port")
		_finish()
		return

	var act: ActivityLog = gs.get("activity")
	act.reset()
	act.start(str(gs.call("today_key")), int(Time.get_unix_time_from_system()), 0)
	gs.call("reset_seasons_to_s1")
	gs.call("set_active_season", SID)
	gs.set("run_is_endless", false)
	gs.set("revive_used_this_run", false)
	gs.set("loot_doubled", false)
	gs.set("wallet_coins", 500)
	gs.set("save_load_report", {"restored": "bak", "unreadable": ""})
	var build := int(str(ProjectSettings.get_setting("application/config/version_code", "0")))
	SessionMarker.write(SessionMarker.FOREGROUND, build, MARKER)
	# Lijevak je unaprijed označen (zavisi od savea); test prati samo build 23 događaje.
	var seed := FileAccess.open(STATE, FileAccess.WRITE)
	seed.store_string(JSON.stringify({"v": AnalyticsEvents.FORMAT, "sent_day": -1, "marks": AnalyticsEvents.MILESTONES}))
	seed.close()

	# 1: start → greške od prošle sesije.
	var events: AnalyticsEvents = an.get("events")
	events.errors_enabled = true
	an.set("marker_path", MARKER)
	an.call("start_for_test", KEY, "http://127.0.0.1:%d" % port, STATE)
	await _wait_for(func() -> bool: return _received("err_save_restored").size() > 0, 15.0, "error events")
	_expect_one("err_unclean", {"d": 0, "n": 1, "sb": 1})
	_expect_one("err_save_restored", {"d": 0, "n": 1, "src": "bak"})
	if str(SessionMarker.read(MARKER).get("state", "")) != SessionMarker.FOREGROUND:
		_fail("marker should say fg while the game runs")

	# 2: tok igre.
	# Domen bez tipa: smoke se prevodi prije autoloada (katalog #108).
	var lp: Object = gs.get("level_path_domain")
	lp.call("set_level", SID, 12)
	var w0 := int(gs.get("wallet_coins"))
	# Build 24 (§ 8.1): 2 zlatna grma do pada, run poslije Revivea doda još jedan → `gb` 3 (ne 5).
	gs.set("last_run_golden", 2)
	gs.call("finish_run", {"clover": 2}, 10, true, 20.0)
	if not bool(gs.call("_apply_revive_clawback")):
		_fail("revive clawback should apply after a fail")
	gs.set("last_run_golden", 3)
	gs.call("finish_run", {"clover": 4}, 10, false, 40.0)
	var w_run := int(gs.get("wallet_coins"))
	if not bool(gs.call("double_loot_placeholder")):
		_fail("double loot should pay")
	var w_ad := int(gs.get("wallet_coins"))
	var bag: Dictionary = gs.get("seed_bag")
	bag["clover"] = 20
	if not bool(gs.call("exchange_seeds_from_bag", "clover", false)):
		_fail("seed sale in Camp should work")
	var seeds_sold := 20 - int((gs.get("seed_bag") as Dictionary).get("clover", 0))
	var w_end := int(gs.get("wallet_coins"))
	ads.emit_signal("ad_paid", "double_loot", 12000, "USD", 1)
	an.call("note_guide_skip", "boost_intro", 2, 4)
	an.call("note_guide_skip", "boost_intro", 3, 4)
	ads.emit_signal("consent_result", "required", true, false)
	ads.emit_signal("consent_result", "required", true, false)
	ads.emit_signal("consent_result", "obtained", true, true)
	# Build 24: rijetki događaji kroz GameState.note_analytics (isti put kao igra).
	gs.call("note_analytics", "weekly_bloom", {"s": "Frost Orchard"})
	gs.call("note_analytics", "look_buy", {"it": "pip_lantern", "c": 1500})
	await _wait_for(func() -> bool: return _received("consent").size() >= 2 and _received("guide_skip").size() > 0 \
			and _received("weekly_bloom").size() > 0 and _received("look_buy").size() > 0, 15.0, "rare events")
	if not _received("summary").is_empty():
		_fail("summary must wait for a pause, not go out during play")

	# 3: pauza zbog reklame preko ekrana → zbir čeka; prava pauza → jedan `summary`.
	ads.set("_ad_on_screen", true)
	an.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	if events.summary_sent != 0 or not events.has_tally():
		_fail("a pause caused by a fullscreen ad must not send the summary")
	ads.set("_ad_on_screen", false)
	an.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	an.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	if str(SessionMarker.read(MARKER).get("state", "")) != SessionMarker.BACKGROUND:
		_fail("marker should say bg after a pause")
	await _wait_for(func() -> bool: return _received("summary").size() > 0, 15.0, "summary")
	_check_summary(w0, w_run, w_ad, w_end, seeds_sold)
	_expect_one("first_fail", {"l": 12})
	_expect_one("guide_skip", {"g": "boost_intro", "st": 2, "n": 4})
	_expect_one("weekly_bloom", {"s": "frostorchard", "d": 0})
	_expect_one("look_buy", {"it": "pip_lantern", "c": 1500, "d": 0})
	var consent := _received("consent")
	if consent.size() != 2 or str(consent[0].get("o")) != "required" or int(consent[1].get("ok", 0)) != 1:
		_fail("consent should be sent on change only: %s" % [consent])
	_check_no_free_text()
	_finish()


func _check_summary(w0: int, w_run: int, w_ad: int, w_end: int, seeds_sold: int) -> void:
	var all := _received("summary")
	if all.size() != 1:
		_fail("expected one summary, got %d" % all.size())
		return
	var s: Dictionary = all[0]
	var earned := 0
	var spent := 0
	for k in s:
		if str(k).begins_with("e_"):
			earned += int(s[k])
		elif str(k).begins_with("s_"):
			spent += int(s[k])
	if earned - spent != w_end - w0:
		_fail("summary earn − spend %d should equal the wallet change %d (%s)" % [earned - spent, w_end - w0, s])
	if int(s.get("e_run", 0)) <= 0:
		_fail("e_run should be positive after a fail, revive and pass: %s" % [s])
	if int(s.get("e_ad", 0)) != w_ad - w_run:
		_fail("e_ad %d should be the ×2 coins %d" % [int(s.get("e_ad", 0)), w_ad - w_run])
	if int(s.get("e_camp", 0)) != w_end - w_ad or int(s.get("cx", 0)) != seeds_sold or seeds_sold <= 0:
		_fail("camp: e_camp %d (want %d), cx %d (want %d)" % [int(s.get("e_camp", 0)), w_end - w_ad, int(s.get("cx", 0)), seeds_sold])
	if int(s.get("gb", 0)) != 3:
		_fail("gb should be 3 golden bushes (2 before the fail + 1 after Revive): %s" % [s])
	if int(s.get("f12", 0)) != 1 or int(s.get("p12", 0)) != 1:
		_fail("level 12 should be one fail and one pass: %s" % [s])
	if int(s.get("r_double_loot", 0)) != 12000 or int(s.get("n_double_loot", 0)) != 1 or str(s.get("rc", "")) != "USD" or int(s.get("rp", -1)) != 1:
		_fail("ad revenue by placement: %s" % [s])
	if int(s.get("bal", -1)) != w_end or int(s.get("d", -1)) != 0:
		_fail("bal should be the wallet now (%d) and d the day: %s" % [w_end, s])


## Svako svojstvo svakog primljenog događaja je broj, bool ili kategorija (bez slobodnog teksta).
func _check_no_free_text() -> void:
	for ev in _all_events():
		var e: Dictionary = ev
		var name := str(e.get("eventName", ""))
		var props: Dictionary = e.get("props", {})
		for k in props:
			var v: Variant = props[k]
			if v is int or v is float or v is bool:
				continue
			var t := str(v)
			var ok := _safe.search(t) != null
			if k == "c":
				ok = t.length() == 10 and t.substr(4, 1) == "-"
			elif k == "rc":
				ok = t.length() == 3
			if not ok:
				_fail("%s.%s is not a number or category: %s" % [name, k, t])


func _expect_one(name: String, want: Dictionary) -> void:
	var got := _received(name)
	if got.size() != 1:
		_fail("expected one %s, got %d" % [name, got.size()])
		return
	var p: Dictionary = got[0]
	for k in want:
		var v: Variant = p.get(k, null)
		# JSON broj stiže kao float (0.0), pa se brojevi porede kao brojevi.
		var same: bool = (v is int or v is float) and int(v) == int(want[k]) if want[k] is int \
			else str(v) == str(want[k])
		if not same:
			_fail("%s.%s should be %s, got %s" % [name, k, want[k], v])


func _all_events() -> Array:
	var out: Array = []
	for r in _requests:
		var body: Variant = JSON.parse_string(str((r as Dictionary).get("body", "")))
		if body is Array:
			out.append_array(body as Array)
	return out


## Svojstva svih primljenih događaja s imenom `name`, redom slanja.
func _received(name: String) -> Array:
	var out: Array = []
	for e in _all_events():
		if str((e as Dictionary).get("eventName", "")) == name:
			out.append((e as Dictionary).get("props", {}))
	return out


func _wait_for(cond: Callable, timeout_sec: float, what: String) -> void:
	var end := Time.get_ticks_msec() + int(timeout_sec * 1000.0)
	while not bool(cond.call()) and Time.get_ticks_msec() < end:
		_pump()
		await process_frame
	if not bool(cond.call()):
		_fail("timed out waiting for %s (got %s)" % [what, _all_events().map(func(e: Variant) -> String: return str((e as Dictionary).get("eventName", "")))])


func _pump() -> void:
	if _server.is_listening():
		while _server.is_connection_available():
			_peers.append({"peer": _server.take_connection(), "buf": PackedByteArray()})
	for c in _peers.duplicate():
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
		peer.put_data("HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_utf8_buffer())
		peer.disconnect_from_host()
		_peers.erase(c)


## Cijeli zahtjev (zaglavlja + tijelo po Content-Length) ili {} dok ne stigne sve.
func _parse(buf: PackedByteArray) -> Dictionary:
	var text := buf.get_string_from_utf8()
	var split := text.find("\r\n\r\n")
	if split < 0:
		return {}
	var headers := {}
	var lines := text.substr(0, split).split("\r\n")
	for i in range(1, lines.size()):
		var colon := lines[i].find(":")
		if colon > 0:
			headers[lines[i].substr(0, colon).strip_edges().to_lower()] = lines[i].substr(colon + 1).strip_edges()
	var length := int(headers.get("content-length", "0"))
	var body_bytes := buf.slice(text.substr(0, split + 4).to_utf8_buffer().size())
	if body_bytes.size() < length:
		return {}
	return {"body": body_bytes.slice(0, length).get_string_from_utf8()}


func _remove_files() -> void:
	for p in [STATE, STATE + ".tmp", MARKER]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _finish() -> void:
	_server.stop()
	var gs := get_root().get_node("GameState")
	gs.set("save_load_report", {"restored": "", "unreadable": ""})
	_remove_files()
	CampSmokeUtil.restore_save(self, _backup)
	print("analytics_v2_smoke: %d requests, events %s" % [_requests.size(), _all_events().map(func(e: Variant) -> String: return str((e as Dictionary).get("eventName", "")))])
	if _fails == 0:
		print("analytics_v2_smoke OK")
	quit(_fails)
