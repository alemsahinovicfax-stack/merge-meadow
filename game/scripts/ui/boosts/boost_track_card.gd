class_name BoostTrackCard
extends ShopCard

## U3b · Shop kartica jednog traka (Auto Merge, Magnet, Loot Boost, Twin Seeds) — shop-boosters/spec.md
## § 1; plan-ugradnje § 6.6a / 6.6b. Ugovor s U3a: `make_shop_card(track) -> Control` (statična), stranica
## Boosters je stavi u sekciju svog reda i zove `refresh()`; naslove sekcija crta U3a.
## Izgled: šablon Shop v2 kartica Boostersa — mirna vinjeta 980 × 300 (JEDAN frejm pozornice, pečen u
## teksturu: pravilo 7), oznaka „Lv 2 · every 6s" / „Off" gore lijevo, „▶ Preview" gore desno, ime +
## opis + crtice nivoa i sezona, BoostBuyButton (cvijeće + coini, DVA tapa).
## Tap van dugmeta → BoostTrackSheet (isti sheet kao s Homea). Kupovina = GameState.try_upgrade_*
## Potvrda (prvi tap) ide kroz ShopPurchaseFlow Shopa (review N-50): jedna naoružana u Shopu, otkažu je
## promjena taba, otvaranje sheeta, druga potvrda i istek 3 s. Bez Shopa (test) — svoj token.
## Tokom „✓ Lv N" (0,6 s) dugme ne prima tap (review N-49, BoostBuyButton.is_tap_blocked).
## (isti nivo kao Home), `upgrade` + haptika 25 + „−N". Fali → tres + `ui_denied`, pa Camp (nikad Shop).
## Priprema (vinjeta, pozornice sheeta) ide u komadima ≤ 2,5 ms: `prewarm_step()` (stranica / hub), a
## dok ga niko ne zove kartica sama radi jedan komad po frejmu dok je vidljiva (jedan komad po frejmu
## za SVE kartice zajedno) — po pravilima huba (review N-54): ne dok igrač dira ekran, ne prvih 0,35 s
## poslije pojave, ne dok hub ima svoju pripremu (najviše 4 s), a skup komad plati pauzom.

const VIS_POS := Vector2(24, 24)
const ROW_GAP := 20.0
const ROW_H := 150.0
const NAME_GAP := 8.0
const DASH_TOP := 14.0
const TAG_PAD := 24.0
const PILL_PAD := Vector2(20, 26)
const DASH_ON := Color("#7FC9AC")
## confirm_id u ShopPurchaseFlow: "boost_track:" + trak.
const CONFIRM_ID_PREFIX := "boost_track:"

var track: String = ""
var _level: int = 0
var _season: String = ""
var _vignette: Texture2D
var _confirm_token: int = 0
var _driven_frame: int = -1
var _ready_all: bool = false

## Pečene vinjete (cijela sesija igre): "track|level|season" → Texture2D. Shop kartica i Home kartica
## (UpgradeCard, krug 8) čitaju isti keš: ista slika se peče jednom.
static var _vignettes: Dictionary = {}
## Pečenja u toku po ključu (dijele ih Shop i Home kartica).
static var _bakes: Dictionary = {}
## Jedan komad pripreme po frejmu za sve kartice traka (pravilo 12).
static var _chunk_frame: int = -1

## N-54: kartica sama (stranica Boosters ne vodi kartice traka kroz prewarm huba) — ista pravila kao
## meta_hub_controller._poll_page_prewarm (fps-budzet-godot § 9, pravila 12 i 14).
const SELF_SETTLE_MS := 350      # PREWARM_PAGE_DELAY_SEC: snap stranice prođe
const SELF_BUDGET_MS := 2.5      # PREWARM_BUDGET_MS
const SELF_MAX_SKIP := 30        # PREWARM_MAX_SKIP
## Hub ima svoju pripremu: kartica čeka najviše ovoliko (vinjeta se mora pojaviti i ako hub ne stane).
const SELF_HUB_WAIT_MS := 4000
static var _self_skip_until: int = -1
static var _gate_frame: int = -1
static var _gate_ok: bool = false
static var _self_stats: Dictionary = {"chunks": 0, "max_ms": 0.0, "over": 0, "waited": 0}
var _shown_ms: int = -1


## Ugovor U3a / U3b (§ 6.6a): jedna kartica po traku (`track` iz GameState.UPGRADE_TRACKS).
static func make_shop_card(p_track: String) -> Control:
	var card := BoostTrackCard.new()
	card.setup(p_track)
	return card


func setup(p_track: String) -> void:
	track = p_track
	name = "BoostCard_%s" % track
	set_card_height(4.0 + PAD + UiBoosts.VIGNETTE.y + ROW_GAP + ROW_H + PAD + 4.0)
	tappable = true
	card_tapped.connect(_on_card_tapped)
	var btn := BoostBuyButton.new()
	btn.name = "BuyButton"
	btn.face_h = 128.0
	btn.owned_label = "Max"
	btn.action_on_release = true
	buy = btn
	add_child(btn)
	btn.resized.connect(_place_buy)
	btn.clicked.connect(_on_buy)
	btn.short_tapped.connect(_on_short)
	refresh()


func _ready() -> void:
	set_process(true)


func _place_buy() -> void:
	if buy == null:
		return
	buy.size = buy.custom_minimum_size
	var row_y := 4.0 + PAD + UiBoosts.VIGNETTE.y + ROW_GAP
	buy.position = Vector2(UiShopV2.CARD_W - 4.0 - PAD - buy.size.x, row_y + (ROW_H - (buy as BoostBuyButton).face_h) * 0.5)


func boost_button() -> BoostBuyButton:
	return buy as BoostBuyButton


func level() -> int:
	return _level


func season_id() -> String:
	return _season


func tag_text() -> String:
	return UiBoosts.tag_text(track, _level)


func has_vignette() -> bool:
	return _vignette != null


# --- stanje ---


## Stanje iz GameState (stranica zove poslije kupovine bilo gdje — nivo kupljen na Homeu se vidi).
func refresh() -> void:
	if track.is_empty():
		return
	_season = GameState.upgrade_sheet_season_id()
	_level = GameState.get_upgrade_level(track, _season)
	yours = _level >= UiCamp.UP_LEVELS
	var btn := boost_button()
	# Potvrda: u Shopu je drži ShopPurchaseFlow (N-50), van Shopa dugme.
	var flow := purchase_flow()
	var keep_confirm := flow.confirm_id == confirm_id() if flow != null else btn.state == UiShopV2.COINS_CONFIRM
	if _level >= UiCamp.UP_LEVELS:
		btn.configure(UiShopV2.MAX_STATE, "", "Max", false)
	else:
		btn.set_price(GameState.upgrade_flower_type(_season, _level), UiCamp.upgrade_flower_cost(_level),
			GameState.spendable_upgrade_flowers(_season, _level), UiCamp.upgrade_coin_cost(_level))
		var can := GameState.upgrade_button_state(track, _season) == UiCamp.UP_CAN
		var st := UiShopV2.COINS_SHORT_STATE
		if can:
			st = UiShopV2.COINS_CONFIRM if keep_confirm else UiShopV2.COINS_BUY_FLOWERS
		btn.configure(st, "", "Max", not keep_confirm or btn.state != UiShopV2.COINS_CONFIRM)
	# Vinjeta prati nivo (Lv 0 pokazuje Lv 1): pečena iz keša ili se peče ponovo (stara ostaje do tad).
	var key := _vignette_key()
	if _vignettes.has(key):
		_vignette = _vignettes[key] as Texture2D
	elif _ready_all:
		_ready_all = false
		if is_inside_tree():
			set_process(true)
	queue_redraw()


func get_state() -> String:
	return boost_button().state


func _vignette_level() -> int:
	return clampi(maxi(1, _level), 1, UiCamp.UP_LEVELS)


func _vignette_key() -> String:
	return vignette_key(track, _vignette_level(), _season)


## Ključ keša vinjete (nivo 0 crta Lv 1, kao kartica).
static func vignette_key(p_track: String, p_level: int, p_season: String) -> String:
	return "%s|%d|%s" % [p_track, clampi(maxi(1, p_level), 1, UiCamp.UP_LEVELS), p_season]


## Pečena vinjeta iz keša ili null (još se peče / nema pozornice).
static func cached_vignette(p_track: String, p_level: int, p_season: String) -> Texture2D:
	return _vignettes.get(vignette_key(p_track, p_level, p_season)) as Texture2D


static func is_vignette_done(p_track: String, p_level: int, p_season: String) -> bool:
	return _vignettes.has(vignette_key(p_track, p_level, p_season))


## Jedan komad pečenja vinjete za bilo kojeg domaćina (Shop kartica, Home kartica). Najviše jedan komad
## po frejmu za sve kartice (pravilo 12). true = vinjeta je u kešu (ili pozornice nema — null u kešu).
static func vignette_step(host: Node, p_track: String, p_level: int, p_season: String) -> bool:
	var key := vignette_key(p_track, p_level, p_season)
	if _vignettes.has(key):
		return true
	var frame := Engine.get_process_frames()
	if _chunk_frame == frame:
		return false
	_chunk_frame = frame
	var bake := _bakes.get(key) as _Bake
	if bake != null and not bake.is_alive():
		bake = null
	if bake == null:
		bake = _Bake.new(host, p_track, p_season, key, clampi(maxi(1, p_level), 1, UiCamp.UP_LEVELS))
		_bakes[key] = bake
	if not bake.step():
		return false
	_vignettes[key] = bake.texture
	_bakes.erase(key)
	return true


## Domaćin izlazi iz stabla: njegova pečenja (SubViewport je njegovo dijete) se gase.
static func drop_bakes_of(host: Node) -> void:
	for key: String in _bakes.keys():
		var bake := _bakes[key] as _Bake
		if bake.host == host:
			bake.dispose()
			_bakes.erase(key)


# --- tap ---


func _on_card_tapped() -> void:
	Sfx.play("ui_tap")
	_cancel_confirm()
	var sheet := sheet_for_card()
	if sheet != null:
		sheet.open_track(track)


## Shop školjka (ima add_sheet / open_sheet) — sheet živi u njoj, iznad tende.
func _shop_host() -> Node:
	var n := get_parent()
	while n != null:
		if n.has_method("add_sheet") and n.has_method("open_sheet"):
			return n
		n = n.get_parent()
	return null


## Zajednički tok kupovine Shopa (potvrda coin kupovine, N-50); null van Shopa.
func purchase_flow() -> ShopPurchaseFlow:
	var host := _shop_host()
	if host == null or not host.has_method("get_purchase_flow"):
		return null
	return host.call("get_purchase_flow") as ShopPurchaseFlow


func confirm_id() -> String:
	return CONFIRM_ID_PREFIX + track


func sheet_for_card() -> BoostTrackSheet:
	var host := _shop_host()
	if host == null:
		return null
	var sheet := BoostTrackSheet.for_host(host, UiBoosts.FROM_SHOP)
	if not sheet.bought.is_connected(_on_sheet_bought):
		sheet.bought.connect(_on_sheet_bought)
	return sheet


func _on_sheet_bought(_t: String, _lv: int) -> void:
	refresh()


func _on_buy() -> void:
	var btn := boost_button()
	# N-49: „✓ Lv N" — dugme već sam ne šalje klik; i ovdje, za svaki slučaj.
	if btn.is_tap_blocked():
		return
	var flow := purchase_flow()
	match btn.state:
		UiShopV2.COINS_BUY_FLOWERS:
			_arm(flow)
		UiShopV2.COINS_CONFIRM:
			# Potvrda koju Shop više ne drži (istekla, otkazana) ne kupuje: tap je opet prvi.
			if flow != null and flow.confirm_id != confirm_id():
				_arm(flow)
				return
			_confirm_token += 1
			buy_now()


## Prvi tap: dugme postaje potvrda s trakom 3 s. U Shopu kroz ShopPurchaseFlow (njegov istek i
## otkazivanje vrate karticu kroz refresh_shop → refresh()), van Shopa svoj token.
func _arm(flow: ShopPurchaseFlow) -> void:
	var btn := boost_button()
	if flow != null:
		flow.request_confirm(confirm_id())
		# refresh_shop ne osvježi dok se Shop gradi — kartica se postavi sama.
		if btn.state != UiShopV2.COINS_CONFIRM:
			refresh()
		return
	btn.configure(UiShopV2.COINS_CONFIRM, "", "Max")
	_confirm_token += 1
	var token := _confirm_token
	await get_tree().create_timer(UiShopV2.T_CONFIRM_TIMEOUT).timeout
	if token == _confirm_token and is_instance_valid(btn) and btn.state == UiShopV2.COINS_CONFIRM:
		btn.configure(UiShopV2.COINS_BUY_FLOWERS, "", "Max")


## Potvrda ove kartice u ShopPurchaseFlow je potrošena / otkazana (changed → refresh_shop: i ostale
## kartice vide novi novčanik).
func _end_flow_confirm() -> void:
	var flow := purchase_flow()
	if flow != null and flow.confirm_id == confirm_id():
		flow.cancel_confirm()


## Drugi tap: kupi sljedeći nivo. true = kupljeno.
func buy_now() -> bool:
	var btn := boost_button()
	var lv := GameState.get_upgrade_level(track, GameState.upgrade_sheet_season_id())
	var coins := UiCamp.upgrade_coin_cost(lv) if lv < UiCamp.UP_LEVELS else 0
	if not UiBoosts.try_buy(track):
		btn.configure(UiShopV2.COINS_BUY_FLOWERS, "", "Max", false)
		_end_flow_confirm()
		refresh()
		return false
	BoostTrackSheet.play_bought_feedback(self, coins)
	var new_level := lv + 1
	# Potvrda je potrošena: sljedeći nivo kreće od cijene, „✓ Lv N" 0,6 s preko nje (bez tapa, N-49).
	btn.configure(UiShopV2.COINS_BUY_FLOWERS, "", "Max", false)
	_end_flow_confirm()
	refresh()
	btn.play_bought(new_level)
	return true


func _cancel_confirm() -> void:
	_confirm_token += 1
	_end_flow_confirm()
	var btn := boost_button()
	if btn != null and btn.state == UiShopV2.COINS_CONFIRM:
		btn.configure(UiShopV2.COINS_BUY_FLOWERS, "", "Max", false)


## Fali: dugme se treslo i pustilo `ui_denied` → Camp (FIX-TEL-9d), nikad oblačić „Need N more coins".
func _on_short() -> void:
	var shake := UiShopV2.T_SHAKE if UiMotion.fx() else 0.0
	BoostMissingRoute.start(self, track, shake, func() -> bool: return is_inside_tree() and is_visible_in_tree())


# --- priprema (vinjeta + pozornice sheeta) ---


## Jedan komad pripreme (≤ ~2,5 ms). true = vinjeta pečena i pozornice sheeta spremne.
func prewarm_step() -> bool:
	_driven_frame = Engine.get_process_frames()
	return _step()


func _process(_delta: float) -> void:
	if _ready_all:
		set_process(false)
		return
	# Stranica / hub vodi pripremu kroz prewarm_step: kartica tad ne radi sama.
	var frame := Engine.get_process_frames()
	if frame - _driven_frame <= 2:
		return
	if not is_visible_in_tree():
		_shown_ms = -1
		return
	var now := Time.get_ticks_msec()
	if _shown_ms < 0:
		_shown_ms = now
	if now - _shown_ms < SELF_SETTLE_MS or not _self_gate(now - _shown_ms):
		return
	var had_chunk := _chunk_frame == frame
	var t0 := Time.get_ticks_usec()
	_step()
	if had_chunk or _chunk_frame != frame:
		return
	# Ovaj frejm je komad uradila ova kartica: izmjeri ga; skup komad plati pauzom (kao hub).
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_self_stats["chunks"] = int(_self_stats["chunks"]) + 1
	_self_stats["max_ms"] = maxf(float(_self_stats["max_ms"]), ms)
	if ms > SELF_BUDGET_MS:
		_self_stats["over"] = int(_self_stats["over"]) + 1
		_self_skip_until = frame + mini(SELF_MAX_SKIP, ceili(ms / SELF_BUDGET_MS) - 1)


## Smije li kartica ovaj frejm sama raditi komad (jedna odluka po frejmu za sve kartice).
func _self_gate(shown_for_ms: int) -> bool:
	var frame := Engine.get_process_frames()
	if _gate_frame == frame:
		return _gate_ok
	_gate_frame = frame
	_gate_ok = _self_gate_now(shown_for_ms)
	if not _gate_ok:
		_self_stats["waited"] = int(_self_stats["waited"]) + 1
	return _gate_ok


func _self_gate_now(shown_for_ms: int) -> bool:
	if Engine.get_process_frames() <= _self_skip_until:
		return false
	# Igrač skrola / vuče (FIX-TEL-6c): gradnja čeka.
	if UiActivity.busy():
		return false
	# Hub radi svoj komad pripreme (jedan komad po frejmu ukupno) — čekaj, ali ne zauvijek.
	if shown_for_ms < SELF_HUB_WAIT_MS:
		var hub := get_tree().get_first_node_in_group("meta_hub")
		if hub != null and hub.has_method("prewarm_pending") and not (hub.call("prewarm_pending") as Array).is_empty():
			return false
	return true


## Testovi i bench (N-54): komadi koje su kartice uradile same, najskuplji (ms), preko budžeta, čekanja.
static func self_drive_stats() -> Dictionary:
	return _self_stats.duplicate()


func _step() -> bool:
	if _ready_all:
		return true
	if not _vignettes.has(_vignette_key()):
		# Bez pozornice (null u kešu) kartica ostaje na boji pozadine — ne peče se ponovo.
		if vignette_step(self, track, _level, _season):
			_vignette = _vignettes[_vignette_key()] as Texture2D
			queue_redraw()
		return false
	if _chunk_frame == Engine.get_process_frames():
		return false
	_chunk_frame = Engine.get_process_frames()
	var sheet := sheet_for_card()
	if sheet != null and not sheet.prewarm_step(track):
		return false
	_ready_all = true
	return true


func _exit_tree() -> void:
	drop_bakes_of(self)


# --- crtanje ---


func _draw() -> void:
	_draw_card_bg(UiShopV2.CARD_YOURS if yours else UiShopV2.CARD)
	var vis := Rect2(VIS_POS, UiBoosts.VIGNETTE)
	if _vignette != null:
		draw_texture_rect(_vignette, vis, false)
	else:
		draw_rect(vis, UiBoosts.ARENA_BG if track == "automerge" else UiBoosts.RUN_BG)
	ShopCard.draw_frame_masked(self, vis, UiShopV2.RADIUS_PREVIEW, UiShopV2.BORDER, UiShopV2.CARD_YOURS if yours else UiShopV2.CARD)
	_draw_tag(vis)
	_draw_preview_pill(vis)
	_draw_row()


func _draw_tag(vis: Rect2) -> void:
	var text := tag_text()
	var px := float(UiBoosts.VIGNETTE_TAG_PX)
	var w := UiHomeV3.text_w(900, px, text) + TAG_PAD * 2.0
	var r := Rect2(vis.position + Vector2(16, 16), Vector2(w, UiBoosts.VIGNETTE_TAG_H))
	var fill := UiBoosts.OWNED if _level > 0 else UiShopV2.DISC
	draw_style_box(UiShopV2.box(fill, int(UiBoosts.VIGNETTE_TAG_H * 0.5), 6), r)
	UiHomeV3.draw_text(self, 900, px, text, Vector2(r.position.x + TAG_PAD, r.position.y + (r.size.y - px) * 0.5 - 1.0), UiShopV2.INK)


func _draw_preview_pill(vis: Rect2) -> void:
	var px := float(UiBoosts.PREVIEW_PILL_PX)
	var tri := 22.0
	var w := PILL_PAD.x + tri + 12.0 + UiHomeV3.text_w(900, px, UiBoosts.S_PREVIEW) + PILL_PAD.y
	var r := Rect2(Vector2(vis.end.x - 16.0 - w, vis.position.y + 16.0), Vector2(w, UiBoosts.PREVIEW_PILL_H))
	draw_style_box(UiShopV2.box(UiShopV2.INK, int(UiBoosts.PREVIEW_PILL_H * 0.5)), r)
	var cy := r.get_center().y
	var x := r.position.x + PILL_PAD.x
	draw_colored_polygon(PackedVector2Array([Vector2(x, cy - 14.0), Vector2(x + tri, cy), Vector2(x, cy + 14.0)]), UiShopV2.DISC)
	UiHomeV3.draw_text(self, 900, px, UiBoosts.S_PREVIEW, Vector2(x + tri + 12.0, cy - px * 0.5 - 1.0), UiShopV2.DISC)


## Ime 52 · opis 36 · crtice nivoa (46 × 22, uključene mint) + sezona ili „Max".
func _draw_row() -> void:
	var x := 4.0 + PAD
	var top := 4.0 + PAD + UiBoosts.VIGNETTE.y + ROW_GAP
	var name_h := float(NAME_PX) * 1.05
	var sub_h := float(SUB_PX) * 1.15
	var dash_h := 30.0
	var block := name_h + NAME_GAP + sub_h + DASH_TOP + dash_h
	var y := top + (ROW_H - block) * 0.5
	UiHomeV3.draw_text(self, 900, NAME_PX, UiBoosts.track_name(track), Vector2(x, y), UiShopV2.INK)
	y += name_h + NAME_GAP
	UiHomeV3.draw_text(self, 800, SUB_PX, str(UiBoosts.CARD_SUB.get(track, "")), Vector2(x, y), UiShopV2.INK_SUB)
	y += sub_h + DASH_TOP
	var dx := x
	for i in UiCamp.UP_LEVELS:
		var r := Rect2(Vector2(dx, y + (dash_h - 22.0) * 0.5), Vector2(46, 22))
		draw_style_box(UiShopV2.box(DASH_ON if i < _level else UiShopV2.DISC, 11, 4), r)
		dx += 46.0 + 10.0
	var label := "Max" if _level >= UiCamp.UP_LEVELS else UiBoosts.season_name(_season)
	UiHomeV3.draw_text(self, 900, 34, label, Vector2(dx + 8.0, y + (dash_h - 34.0) * 0.5 - 1.0), UiShopV2.INK)


## Pečenje vinjete: pozornica (vignette_mode) u SubViewportu 980 × 300, priprema u komadima, jedan
## render, jedno čitanje, pa se sve oslobodi (ArenaChipBake obrazac).
class _Bake:
	extends RefCounted

	var key: String = ""
	var level: int = 1
	var track: String = ""
	var season: String = ""
	var host: Node
	var texture: Texture2D
	var _vp: SubViewport
	var _stage: BoostStage
	var _phase: int = 0
	var _frame: int = -1

	func _init(p_host: Node, p_track: String, p_season: String, p_key: String, p_level: int) -> void:
		host = p_host
		track = p_track
		season = p_season
		key = p_key
		level = p_level

	## Domaćin živ i (od faze 1) SubViewport još postoji.
	func is_alive() -> bool:
		if host == null or not is_instance_valid(host) or not host.is_inside_tree():
			return false
		return _phase == 0 or (_vp != null and is_instance_valid(_vp))

	## Jedan komad; true = gotovo (texture postavljena ili null ako pozornice nema).
	func step() -> bool:
		match _phase:
			0:
				var path := str(BoostTrackSheet.STAGE_SCRIPTS.get(track, ""))
				# Headless (testovi): dummy renderer ne crta SubViewport — vinjeta ostaje boja pozadine.
				if path.is_empty() or not ResourceLoader.exists(path) or DisplayServer.get_name() == "headless":
					return true
				# Skripta se učitava u pozadini (hladni load = kompajliranje, stotine ms): čekaj frejm.
				var script := BoostTrackSheet.stage_script(track)
				if script == null:
					return false
				_stage = script.new() as BoostStage if script.can_instantiate() else null
				if _stage == null:
					return true
				_stage.vignette_mode = true
				_stage.track = track
				_stage.season_id = season if not season.is_empty() else _stage.season_id
				_stage.level = level
				_vp = SubViewport.new()
				_vp.name = "VignetteBake"
				_vp.size = Vector2i(UiBoosts.VIGNETTE)
				_vp.transparent_bg = false
				_vp.disable_3d = true
				_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
				_vp.add_child(_stage)
				host.add_child(_vp)
				_phase = 1
				return false
			1:
				if not _stage.prepare_tick():
					return false
				_stage.set_level(level)
				_stage.seek(_stage.vignette_time())
				_stage.position = -_stage.vignette_offset()
				_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				_frame = Engine.get_process_frames()
				_phase = 2
				return false
			2:
				if Engine.get_process_frames() - _frame < 2:
					return false
				var img := _vp.get_texture().get_image()
				if img != null and not img.is_empty():
					texture = ImageTexture.create_from_image(img)
				dispose()
				return true
		return true

	func dispose() -> void:
		if _vp != null and is_instance_valid(_vp):
			_vp.queue_free()
		_vp = null
		_stage = null
