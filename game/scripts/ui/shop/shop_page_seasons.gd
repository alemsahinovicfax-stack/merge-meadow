extends ShopPage

## Shop · tab Seasons (U1, plan-ugradnje § 6.4; spec design/ui-redesign/shop-seasons/spec.md § 2–6).
## Lista: sve sezone u katalog redu — besplatne (SeasonCatalog.free_defs_sorted) pa plaćene (paid_defs).
## Plaćena bez kupovina pravim novcem samo kad je coin ponuda ili tvoja (ShopPage.offers); sezona koja je
## test-zaključana (Ember dok ne izađe) se ne prikazuje, kao i do sada (mješoviti smoke iap_off).
## Kartica: SeasonShopCard „SeasonCard_<id>" (sonde). Visina kartice iz visine taba: tri pune kartice na
## svakom telefonu (nikad 1633 / 1920 konstanta). Slobodan skrol s inercijom (TouchScroller, P2).
## Samo kartica najbliža sredini liste se miče (dijelovi + njihanje) i nosi JEDAN SeasonAmbient (≤ 24);
## umjetnost kartica van ekrana ±1 je sakrivena (VBox ih i dalje broji — kartica ostaje u rasporedu).
## Tap na karticu (puštanje) → pop-up sezone (SeasonSheet, gradi se unaprijed u prewarm_step).
## Lista je ScrollContainer stranice (U0a ShopPage) — zato nema posebnog season_shop_list.gd (izvještaj).

const S_UNLOCKED := "%s unlocked"
## Fokus i priprema pop-upa za karticu u fokusu tek kad lista miruje (pravilo 6: ništa u frejmu skrola).
const FOCUS_SETTLE_SEC := 0.25

var _cards: Array[SeasonShopCard] = []
var _by_sku: Dictionary = {}
var _by_season: Dictionary = {}
var _ambient: SeasonAmbient
var _sheet: SeasonSheet
var _focus_id: String = ""
var _settle_left: float = -1.0
## Sezona čiji se pop-up priprema ("" = gotovo). Jedini izvor (N-62): prati fokus i kad je pop-up
## otvoren, a _process i prewarm_step pripremaju istu sezonu (dva različita id-a su jedan drugom
## vraćala pripremu na korak 0, pa nijedna nije završila).
var _prep_id: String = ""
var _cover_phase: int = 0
var _covered_once: bool = false
var _card_h: float = 0.0
var _states: Dictionary = {}
## Neka kartica još nema umjetnost (teksture se učitavaju u threadu, čvorovi se slažu u pripremi).
var _art_pending: bool = false
## Zahtjevi za teksture u threadu: indeks (kartica × 2 + dio); prvo svi zahtjevi, pa umjetnost.
var _req_i: int = 0
## Shop je trenutna stranica huba (on_enter … on_left): tek tad _process slaže umjetnost. Stranica je
## u hubu „vidljiva" i kad je van ekrana, a kad je zadnji tab bio Seasons, _process bi radio svaki frejm
## (i u swipeu) mimo mirnih frejmova huba.
var _entered: bool = false
var _vis_first: int = -1
var _vis_last: int = -1


func tab_id() -> String:
	return "seasons"


func content_separation() -> int:
	return UiSeasonShop.LIST_GAP


func setup(p_flow: ShopPurchaseFlow) -> void:
	super(p_flow)
	var pad := content.get_parent() as MarginContainer
	if pad != null:
		pad.add_theme_constant_override("margin_bottom", UiSeasonShop.LIST_BOTTOM)
	resized.connect(_layout_cards)
	get_v_scroll_bar().value_changed.connect(_on_scrolled)
	set_process(false)


## Gradnja (hub, komad po frejmu): samo kartice (jedan korak po sezoni, kao stara stranica s 4 koraka),
## da Looks iza nje ne kasni (mali RAM: pregledi Looksa, low_ram_atlas_smoke). Teksture se traže u
## threadu i umjetnost se slaže poslije — prewarm_step (školjka ga zove tek kad su SVE stranice
## izgrađene) dok je igrač drugdje, _process dok gleda Seasons. Dekodiranje PNG-a u glavnom threadu
## je bilo 6–25 ms po koraku (pravilo 12).
func queue_build(steps: Array[Callable]) -> void:
	for def in list_defs():
		steps.append(_add_card.bind(def))
	steps.append(_finish_list)


## Sezone na listi, redom (statično: testovi i sonde znaju šta očekivati).
static func list_defs() -> Array[SeasonDef]:
	var out: Array[SeasonDef] = []
	for def in SeasonCatalog.free_defs_sorted():
		if not GameState.is_test_locked_season(def.id):
			out.append(def)
	for def in SeasonCatalog.paid_defs():
		if GameState.is_test_locked_season(def.id) or def.iap_product_id.is_empty():
			continue
		if not offers(def.iap_product_id):
			continue
		out.append(def)
	return out


func _add_card(def: SeasonDef) -> void:
	var card := SeasonShopCard.new()
	card.bind(def)
	content.add_child(card)
	card.set_card_height(card_height())
	card.apply(flow.confirm_id, flow.iap_busy_sku(), flow.restoring(), false)
	card.open_requested.connect(_on_open_requested.bind(card))
	card.home_requested.connect(open_on_home)
	card.free_confirm_requested.connect(flow.request_confirm)
	card.free_unlock_requested.connect(_unlock_free)
	card.free_short.connect(_on_free_short)
	card.money_buy_requested.connect(flow.money_buy)
	flow.connect_coin_card(card)
	_cards.append(card)
	_by_season[def.id] = card
	if not card.sku.is_empty():
		_by_sku[card.sku] = card
	_states[def.id] = card.get_card_state()
	if flow != null and flow.hub_embedded:
		_art_pending = true
	else:
		# Shop van huba (testovi, stari ulaz): sve se gradi u jednom frejmu ionako (_finish_build).
		card.art.setup(def.id)


## Jedan zahtjev za teksture (scena + atlas, pa cvijeće) — ~2,5 ms; true = svi poslani.
func _request_step() -> bool:
	if _req_i >= _cards.size() * 2:
		return true
	var card := _cards[_req_i / 2]
	card.art.request_loads(card.season_id, _req_i % 2)
	_req_i += 1
	return false


## Sljedeći korak umjetnosti (kartica u fokusu prva, pa redom); true = sve kartice imaju umjetnost.
## Prvo svi zahtjevi (bez njih bi setup_step dekodirao u glavnom threadu). Čeka thread bez rada
## (jeftina provjera) — korak se radi tek kad su teksture te kartice gotove.
func _art_step() -> bool:
	if not _request_step():
		return false
	var next: SeasonShopCard = null
	var focus := _by_season.get(_focus_id) as SeasonShopCard
	if focus != null and not focus.art.is_ready():
		next = focus
	else:
		for c in _cards:
			if not c.art.is_ready():
				next = c
				break
	if next == null:
		_art_pending = false
		return true
	if not next.art.loads_ready():
		return false
	if next.build_step():
		_on_card_art_ready(next)
	return false


## Umjetnost kartica na ekranu (±1) odmah — igrač je ušao u Shop prije nego što je priprema stigla.
func _finish_visible_art() -> void:
	if not _art_pending or _cards.is_empty():
		return
	var lo := maxi(0, _vis_first - 1) if _vis_first >= 0 else 0
	var hi := mini(_cards.size() - 1, _vis_last + 1) if _vis_last >= 0 else mini(_cards.size() - 1, UiSeasonShop.CARDS_PER_TAB)
	for i in range(lo, hi + 1):
		var c := _cards[i]
		if not c.art.is_ready():
			c.art.setup(c.season_id)
			_on_card_art_ready(c)


func _on_card_art_ready(card: SeasonShopCard) -> void:
	if card.season_id == _focus_id:
		card.set_focus(true)
		_place_ambient(card)


## Sve kartice imaju umjetnost (testovi).
func is_art_done() -> bool:
	for c in _cards:
		if not c.art.is_ready():
			return false
	return true


func _finish_list() -> void:
	_layout_cards()
	_update_view(true)
	if _art_pending:
		set_process(true)


# --- raspored, fokus, sakrivanje ---


## Visina kartice: tri kartice + dva razmaka pune tab između štanda (CONTENT_TOP) i dna liste.
func card_height() -> float:
	var page_h := size.y if size.y >= 200.0 else get_viewport_rect().size.y
	var avail := page_h - float(UiShopV2.CONTENT_TOP) - float(UiSeasonShop.LIST_BOTTOM) \
		- float(UiSeasonShop.LIST_GAP) * float(UiSeasonShop.CARDS_PER_TAB - 1)
	var h := floorf(avail / float(UiSeasonShop.CARDS_PER_TAB)) - float(UiShopV2.SHADOW_CARD_Y)
	return maxf(UiSeasonShop.CARD_MIN_H, h)


func _layout_cards() -> void:
	var h := card_height()
	if is_equal_approx(h, _card_h) and not _cards.is_empty() and is_equal_approx(_cards[0].card_h, h):
		_update_view(false)
		return
	_card_h = h
	for c in _cards:
		c.set_card_height(h)
	_update_view(true)


func _on_scrolled(_v: float) -> void:
	_update_view(false)
	_settle_left = FOCUS_SETTLE_SEC
	set_process(true)


func _process(delta: float) -> void:
	if _settle_left >= 0.0:
		_settle_left -= delta
		if _settle_left < 0.0:
			_update_view(true)
	# Igrač gleda Seasons: umjetnost koja fali, korak po frejmu dok lista miruje.
	if _art_pending and _entered and _settle_left < 0.0 and is_visible_in_tree():
		_art_step()
	# Pop-up za karticu u fokusu se priprema dok lista miruje (komad po frejmu); prekinuta priprema
	# druge sezone pusti svoje teksture (N-53).
	if _settle_left < 0.0 and _sheet != null and not _sheet.is_open():
		if not _prep_id.is_empty() and _sheet.prepare_step(_prep_id):
			_prep_id = ""
		_sheet.take_orphans()
	if not _needs_process():
		set_process(false)


## N-62: _process samo dok ima posla — smirivanje skrola, umjetnost dok igrač gleda Seasons, priprema
## pop-upa i red nepreuzetih tekstura dok je pop-up zatvoren. Otvoren pop-up ga ugasi; zatvaranje
## (_on_sheet_closed), skrol, fokus i ulaz ga ponovo pale.
func _needs_process() -> bool:
	if _settle_left >= 0.0:
		return true
	if _art_pending and _entered and is_visible_in_tree():
		return true
	if _sheet == null or _sheet.is_open():
		return false
	return not _prep_id.is_empty() or _sheet.has_orphans()


## Kartice na ekranu (±1) imaju umjetnost; fokus = kartica najbliža sredini liste. `settle` = lista
## miruje (fokus i ambijent se tek tad pomjere, da skrol ne plaća premještanje).
func _update_view(settle: bool) -> void:
	if _cards.is_empty():
		return
	var top := float(UiShopV2.CONTENT_TOP) - float(scroll_vertical)
	var view_lo := float(UiShopV2.CONTENT_TOP)
	var view_hi := size.y if size.y > 0.0 else get_viewport_rect().size.y
	var mid := (view_lo + view_hi) * 0.5
	var first := -1
	var last := -1
	var best := -1
	var best_d := INF
	for i in _cards.size():
		var c := _cards[i]
		var y0 := top + c.position.y
		var y1 := y0 + c.card_h
		if y1 > 0.0 and y0 < view_hi:
			if first < 0:
				first = i
			last = i
		var d := absf((y0 + y1) * 0.5 - mid)
		if d < best_d:
			best_d = d
			best = i
	_vis_first = first
	_vis_last = last
	for i in _cards.size():
		_cards[i].art.visible = first >= 0 and i >= first - 1 and i <= last + 1
	if not settle or best < 0 or not visible:
		return
	var focus := _cards[best]
	if focus.season_id != _focus_id:
		_set_focus(focus)


func _set_focus(card: SeasonShopCard) -> void:
	_focus_id = card.season_id
	for c in _cards:
		c.set_focus(c == card)
	_place_ambient(card)
	# N-62: priprema prati fokus i dok je pop-up otvoren (_process je ne radi dok se pop-up ne zatvori).
	if _sheet != null:
		_prep_id = card.season_id
		set_process(true)


func _place_ambient(card: SeasonShopCard) -> void:
	if card == null or not card.art.is_ready():
		return
	if _ambient == null:
		_ambient = SeasonAmbient.new()
		_ambient.name = "CardAmbient"
		_ambient.follow_reduce_motion = true
	_ambient.move_to(card.art, Rect2())
	var veil := card.art.get_node_or_null("Veil")
	if veil != null:
		card.art.move_child(_ambient, veil.get_index())
	_ambient.set_season(card.season_id, UiSeasonShop.AMBIENT_CAP)
	_ambient.visible = true
	_ambient.fade_in()


func focused_season() -> String:
	return _focus_id


## Pop-up pokriva listu: ambijent kartice (CPU čestice) stoji; lista je skrivena na RenderingServeru,
## pa bi ga `visible` liste inače i dalje vrtio (pravilo: ≤ 24 čestice ambijenta na ekranu).
func _on_under_paused(paused: bool) -> void:
	if _ambient != null:
		_ambient.visible = not paused and is_visible_in_tree()


func get_ambient() -> SeasonAmbient:
	return _ambient


# --- stanje ---


func refresh() -> void:
	var restoring := flow.restoring()
	for c in _cards:
		_refresh_card(c, restoring)
	if _sheet != null and _sheet.card != null:
		_sheet.sync_from_card()
		flow.sync_need(_sheet.buy_row)


func _refresh_card(c: SeasonShopCard, restoring: bool) -> void:
	var before := str(_states.get(c.season_id, ""))
	c.apply(flow.confirm_id, flow.iap_busy_sku(), restoring)
	flow.sync_need(c)
	var now := c.get_card_state()
	_states[c.season_id] = now
	var owned_now := now in [UiSeasonShop.OWNED, UiSeasonShop.ACTIVE]
	var owned_before := before in [UiSeasonShop.OWNED, UiSeasonShop.ACTIVE]
	if owned_now and not owned_before and _sheet != null and _sheet.card == c:
		_sheet.on_owned()


func tab_dot() -> bool:
	return false


# --- tapovi ---


func _on_open_requested(_season_id: String, card: SeasonShopCard) -> void:
	_ensure_sheet()
	if _sheet == null:
		return
	flow.cancel_confirm()
	flow.clear_need()
	_sheet.open_for(card)


## Besplatna sezona, drugi tap u potvrdi: otključaj (coini + T3 cvijeće prethodne), kao na Homeu.
func _unlock_free(season_id: String) -> void:
	flow.cancel_confirm()
	var def := SeasonCatalog.get_def(season_id)
	if def == null or not GameState.unlock_free(season_id):
		Sfx.play("ui_denied")
		refresh()
		return
	Sfx.play("unlock")
	Sfx.haptic(40)
	if flow.toast != null:
		flow.toast.show_text(S_UNLOCKED % def.display_name)
	refresh()
	chrome_changed.emit()


## „🔒 Unlock" na besplatnoj sezoni bez uslova: dugme drhti (ShopBuyButton), oblačić kaže šta fali.
func _on_free_short(season_id: String) -> void:
	var def := SeasonCatalog.get_def(season_id)
	var text := UiSeasonShop.free_need_text(def)
	if text.is_empty() or flow.need_bubble == null:
		return
	flow.cancel_confirm()
	if int(GameState.wallet_coins) < def.coins_cost and is_inside_tree():
		get_tree().call_group("meta_hub", "pulse_coin_chip")
	var target: ShopCard = _by_season.get(season_id) as ShopCard
	if _sheet != null and _sheet.is_open() and _sheet.card == target:
		target = _sheet.buy_row
	if target == null or target.buy == null:
		return
	var face := Rect2(target.buy.get_global_rect().position, UiCoinPrice.button_size(target.buy.size_key))
	var host := flow.host
	flow.need_bubble.show_need(text, host.get_global_transform().affine_inverse() * face)


## Open on Home: polje te sezone na Homeu (aktivna sezona), kao Play u Campu.
func open_on_home(season_id: String) -> void:
	if season_id.is_empty():
		return
	if _sheet != null and _sheet.is_open():
		_sheet.close(false)
	flow.cancel_confirm()
	var def := SeasonCatalog.get_def(season_id)
	if def != null and def.is_free():
		GameState.set_free_strip_focus(season_id)
		GameState.set_home_band("free")
	else:
		GameState.set_paid_strip_focus(season_id)
		GameState.set_home_band("paid")
	GameState.open_home_season_field()
	if GameState.meta_hub_active:
		GameState.go_to_meta_page(MetaHubPages.MAIN)
	else:
		SceneRouter.change_to(GameState.SCENE_MAIN)


# --- pop-up: priprema i prvo crtanje ---


func _ensure_sheet() -> void:
	if _sheet != null:
		return
	var shell := get_parent()
	if shell == null:
		return
	_sheet = SeasonSheet.new()
	_sheet.flow = flow
	_sheet.under = self
	_sheet.under_paused.connect(_on_under_paused)
	_sheet.closing.connect(_on_sheet_closing)
	_sheet.closed.connect(_on_sheet_closed)
	if shell.has_method("add_sheet"):
		shell.call("add_sheet", _sheet)
	else:
		shell.add_child(_sheet)


## N-59: naoružana potvrda pop-upa ne preživi zatvaranje (kartica u listi bi inače kupila jednim
## tapom), kao otvaranje pop-upa, promjena taba i „Open on Home". Tiho: samo kartica te sezone i red
## pop-upa — flow.cancel_confirm() osvježi cijeli Shop (refresh_shop, ~11 ms u frejmu tapa X; A/B u
## izvještaju), a potvrda dok je pop-up otvoren može biti samo za njegovu sezonu.
func _on_sheet_closing() -> void:
	if flow == null or flow.confirm_id.is_empty():
		return
	var c := _sheet.card
	if c == null or (flow.confirm_id != c.sku and flow.confirm_id != c.season_id):
		flow.cancel_confirm()
		return
	# Tajmer potvrde ostaje, ali ne radi ništa: _on_confirm_timeout traži isti confirm_id.
	flow.confirm_id = ""
	_refresh_card(c, flow.restoring())
	_sheet.sync_from_card(false)


## N-62: pop-up je možda pokazao drugu sezonu (tap prije pripreme) — kartica u fokusu se ponovo
## priprema, da sljedeći tap ne plati pripremu u frejmu tapa.
func _on_sheet_closed() -> void:
	if not _focus_id.is_empty() and not _sheet.is_prepared(_focus_id):
		_prep_id = _focus_id
	set_process(true)


## Hub priprema Shop dok miruje (shop_screen.hub_prewarm_step → ovdje), komad po pozivu:
## 1) pop-up se napravi, 2) pregled sezone u fokusu (scena livade, crtanje, cvijeće, teksture),
## 3) prvo crtanje pop-upa ispod pokrivača huba (pravilo 14), jednom po životu Shopa.
func prewarm_step() -> bool:
	if _cards.is_empty():
		return true
	if _art_pending:
		_art_step()
		return false
	if _sheet == null:
		_ensure_sheet()
		return false
	if _sheet.is_open():
		return true
	var target := _prep_id
	if target.is_empty():
		target = _focus_id if not _focus_id.is_empty() else _cards[0].season_id
	if not _sheet.is_prepared(target):
		_sheet.prepare_step(target)
		return false
	if _covered_once:
		return true
	# D4 / D1 (LowRamMode): pokrivač pomjeri cijelu stranicu Shopa na mjesto Homea, pa pregledi Looksa
	# (ItemPreview.near_hub_page) zatraže atlase skinova već na Homeu (~24 MB, low_ram_atlas_smoke).
	# Na telefonu s malo RAM-a pop-up plati prvo crtanje pri prvom tapu; geometrija livade i teksture
	# su već pripremljene (prepare_step iznad).
	if LowRamMode.on():
		_covered_once = true
		return true
	var hub := get_tree().get_first_node_in_group("meta_hub") if is_inside_tree() else null
	if hub == null or not hub.has_method("draw_under_cover"):
		_covered_once = true
		return true
	if _cover_phase == 0:
		_sheet.card = _by_season.get(target) as SeasonShopCard
		_sheet.sync_from_card(false)
		_sheet.show_for_cover(true)
		hub.call("draw_under_cover", _sheet, true, true)
		_cover_phase = 1
		return false
	hub.call("draw_under_cover", _sheet, false)
	_sheet.show_for_cover(false)
	_cover_phase = 0
	_covered_once = true
	return true


func on_enter() -> void:
	super()
	_entered = true
	if _art_pending:
		set_process(true)


func on_shown() -> void:
	_update_view(true)
	_finish_visible_art()
	set_process(true)
	if _ambient != null:
		_ambient.visible = true


func on_hidden() -> void:
	if _sheet != null and _sheet.is_open():
		_sheet.close(false)
	if _ambient != null:
		_ambient.visible = false


func on_left() -> void:
	_entered = false
	if _sheet != null and _sheet.is_open():
		_sheet.close(false)


func get_sheet() -> SeasonSheet:
	return _sheet


func get_card(id: String) -> Control:
	var c: Variant = _by_sku.get(id)
	return c if c != null else _by_season.get(id) as Control


## Tok kupovine pita karticu po SKU-u: dok je pop-up otvoren za tu sezonu, odgovara red kupovine
## pop-upa (oblačić i status idu iznad dugmeta koje igrač vidi).
func card_for_sku(sku: String) -> ShopCard:
	var c := _by_sku.get(sku) as SeasonShopCard
	if c != null and _sheet != null and _sheet.is_open() and _sheet.card == c:
		return _sheet.buy_row
	return c


## Kartica liste po SKU-u (školjka: get_season_card; testovi).
func season_card_for_sku(sku: String) -> SeasonShopCard:
	return _by_sku.get(sku) as SeasonShopCard


## Kartica po id-u sezone (sonde, testovi).
func card_for_season(season_id: String) -> SeasonShopCard:
	return _by_season.get(season_id) as SeasonShopCard


func cards() -> Array[SeasonShopCard]:
	return _cards.duplicate()
