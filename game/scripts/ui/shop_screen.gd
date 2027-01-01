extends Control

## Shop v2 — design_handoff_shop_v2 (jedan dizajn, 2026-10-02): tezga na livadi. Tenda s
## tabovima iznad toplog pergamenta `#FBEDD7`; svaki tab je svoj ScrollContainer (neaktivni su
## skriveni, ne brišu se → pamte skrol dok si u Shopu). Ulaz iz footera otvara Looks od vrha;
## „More in Shop" iz Ormara otvara Looks na slotu (zaglavlje bljesne). Na svakoj kartici koja
## prodaje je jedno dugme koje nosi cijenu i kupuje. SKU-ovi i cijene su nepromijenjeni.
## v1 bez kupovina pravim novcem (MonetizationConfig.IAP_ENABLED = false, 2026-10-26): tabovi
## Seasons · Looks · Boosters; teme, Sir Pip i boosteri za coine (dva tapa na istom dugmetu,
## IAPManager.buy_with_coins); bez dovoljno coina pilula „Need N more coins"; nema Supporta.
##
## U0a (redizajn, plan-ugradnje § 6.1): ovo je ŠKOLJKA — tenda s tabovima, domaćin stranica,
## delegati za testove. Sadržaj taba je `scripts/ui/shop/shop_page_<tab>.gd` (ShopPage, stranica JE
## ScrollContainer „TabPage_<Tab>"), kupovina je ShopPurchaseFlow („PurchaseFlow"), toast ShopToast,
## sheet ShopSheet (open_sheet). Ponašanje je isto kao prije podjele.

## Prikaz stranice taba (poslije on_shown / on_hidden stranice). page_shown i kad se isti tab
## pokaže ponovo (ulaz u Shop); page_hidden tačno jednom kad tab prestane biti vidljiv, i kad igrač
## brzo tapne treći tab usred prelaza (N-38). Za testove i pakete.
signal page_shown(tab_id: String)
signal page_hidden(tab_id: String)

const SAFE_AREA := preload("res://scripts/ui/safe_area_helper.gd")
const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")
const TOAST_RECT := Rect2(190, 1456, 700, 100)
## Štand s tabovima: iznad najvišeg sloja kartica (oznaka Premium z 16).
const TAB_BAR_Z := 20
## Sheet (ShopSheet) iznad tende; oblačić i toast iznad sheeta.
const SHEET_Z := TAB_BAR_Z + 1
const NEED_Z := TAB_BAR_Z + 3
const TOAST_Z := TAB_BAR_Z + 4
const ENTRY_OVERRIDE_MSEC := 2000
## Skripte stranica su preload, ne load() po putanji: hub učitava Shop u pozadinskom threadu
## (BackgroundLoad), pa se stranice i sve kartice koje one koriste prevedu tamo, s ostatkom scene.
## load() u _ready ih je prevodio na main threadu kad hub napravi Shop dok je igrač na Homeu — 2–4 s
## zastoja usred berbe polja (field_harvest_fast_tap, katalog #302). Mora se slagati s
## UiShopV2.PAGE_SCRIPTS (putanje za statična pitanja; shop_shell_smoke provjerava).
const PAGES := {
	"seasons": preload("res://scripts/ui/shop/shop_page_seasons.gd"),
	"looks": preload("res://scripts/ui/shop/shop_page_looks.gd"),
	"boosters": preload("res://scripts/ui/shop/shop_page_boosters.gd"),
	"support": preload("res://scripts/ui/shop/shop_page_support.gd"),
}

@onready var bg: ColorRect = $Bg

var _hub_embedded: bool = false
var _built: bool = false
## Hub gradi Shop dok je igrač na Homeu (perf 2026-10-10): sve kartice u _ready su bile jedan
## frejm od ~140 ms. U hubu ide jedan korak (kartica) po frejmu; ulaz i getteri dovrše odmah.
var _build_steps: Array[Callable] = []
var _tab: String = UiShopV2.ENTRY_TAB
var _tab_bar: ShopTabBar
## tab id → ShopPage (ScrollContainer) i njen VBox sadržaja (stari ključevi, čitaju ih testovi).
var _pages: Dictionary = {}
var _contents: Dictionary = {}
var _page_list: Array[ShopPage] = []
var _page_tween: Tween
## Stranica koja izlazi u prelazu koji još traje (njen on_hidden čeka kraj tweena).
var _page_leaving: ShopPage
var _flow: ShopPurchaseFlow
var _toast: ShopToast
var _need_bubble: NeedCoinsBubble
var _entry_override: String = ""
var _entry_override_slot: String = ""
var _entry_override_item: String = ""
var _entry_override_at: int = 0
## Igrač je stvarno u Shopu (hub gradi stranicu unaprijed — tada se ništa ne označava viđenim).
var _visit: bool = false
## Hub: Shop je trenutna stranica (od ulaza do hub_page_left). Van huba uvijek true.
var _current: bool = false
## Frejm zadnjeg ulaza: hub_page_entered i refresh_for_meta_hub u istom frejmu = jedan ulaz.
var _entered_frame: int = -1
## Hub (U0b) vodi gradnju kroz hub_prewarm_step — vlastiti process_frame korak se gasi.
var _hub_drives_build: bool = false

## Stari ključ (wardrobe_shop_link_smoke i sl.): item id → ShopLookCard iz Looksa.
var _cosmetic_cards: Dictionary:
	get:
		var looks := _page("looks")
		return looks.call("cosmetic_cards") if looks != null else {}


func _ready() -> void:
	_hub_embedded = bool(get_meta("meta_hub_embedded", false))
	bg.color = UiShopV2.PAGE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _hub_embedded:
		_visit = true
	_build()
	_flow.connect_iap()
	if not _hub_embedded:
		SAFE_AREA.apply_top_margin(_tab_bar, 8.0)
	GameState.cosmetics_changed.connect(_on_cosmetics_changed)
	call_deferred("refresh_shop")


# --- gradnja ---


func _build() -> void:
	if _built:
		return
	_built = true
	_flow = ShopPurchaseFlow.new()
	_flow.host = self
	_flow.hub_embedded = _hub_embedded
	for tab_id in UiShopV2.TABS:
		_make_page(tab_id)
	_flow.pages = _page_list
	if _visit:
		for page in _page_list:
			page.on_visit_begin()
	var shown := _visible_tab_ids()
	if not shown.has(_tab):
		_tab = _entry_tab(shown)
	for page in _page_list:
		page.queue_build(_build_steps)
	_tab_bar = ShopTabBar.new()
	_tab_bar.name = "ShopTabBar"
	_tab_bar.tabs = shown
	# Štand iznad SVEGA na listi: Pip u pregledima ide do z 15 (HOST_LIFT 4 + dijelovi do 11), a
	# oznake „Premium" z 16 — sa z 3 su skinovi pri skrolu izlazili preko štanda (2026-10-16).
	# Rezanje (clip_contents) se ne može koristiti: GL Compat na laptopu ne reže (#24).
	_tab_bar.z_index = TAB_BAR_Z
	add_child(_tab_bar)
	_tab_bar.tab_selected.connect(select_tab)
	_toast = ShopToast.new()
	_toast.name = "Toast"
	_toast.z_index = TOAST_Z
	_toast.set_home(TOAST_RECT)
	add_child(_toast)
	_need_bubble = NeedCoinsBubble.new()
	_need_bubble.z_index = NEED_Z
	add_child(_need_bubble)
	_flow.toast = _toast
	_flow.need_bubble = _need_bubble
	_flow.changed.connect(refresh_shop)
	_flow.build_needed.connect(_finish_build)
	add_child(_flow)
	_show_page(_tab, false)
	if _hub_embedded and is_inside_tree():
		get_tree().process_frame.connect(_build_next_step)
	else:
		_finish_build()


func _make_page(tab_id: String) -> void:
	var script := PAGES[tab_id] as Script
	var page := script.new() as ShopPage
	page.name = "TabPage_%s" % tab_id.capitalize()
	add_child(page)
	page.setup(_flow)
	page.chrome_changed.connect(_notify_hub_chrome)
	_pages[tab_id] = page
	_contents[tab_id] = page.content
	_page_list.append(page)


func _page(tab_id: String) -> ShopPage:
	return _pages.get(tab_id) as ShopPage


## Tabovi koje igrač vidi (redom TABS): pita stranicu.
func _visible_tab_ids() -> Array[String]:
	var out: Array[String] = []
	for page in _page_list:
		if page.is_tab_visible():
			out.append(page.tab_id())
	return out


func _entry_tab(shown: Array[String]) -> String:
	if shown.is_empty():
		return UiShopV2.ENTRY_TAB
	return UiShopV2.ENTRY_TAB if shown.has(UiShopV2.ENTRY_TAB) else shown[0]


## Ostatak gradnje odmah: ulaz u Shop, tabovi, getteri.
func _finish_build() -> void:
	while not _build_steps.is_empty():
		_build_steps.pop_front().call()
	if is_inside_tree() and get_tree().process_frame.is_connected(_build_next_step):
		get_tree().process_frame.disconnect(_build_next_step)
		refresh_shop()


func _build_next_step() -> void:
	# FIX-TEL-6c: ne gradi karticu usred skrola / povlačenja (stranica van ekrana je i dalje
	# „visible in tree", pa to nije uslov). Ulazak u Shop dovrši gradnju odmah (_finish_build).
	if UiActivity.busy():
		return
	if not _build_steps.is_empty():
		_build_steps.pop_front().call()
	if _build_steps.is_empty():
		get_tree().process_frame.disconnect(_build_next_step)
		refresh_shop()


# --- tabovi i ulaz ---


func select_tab(tab_id: String, animated: bool = true) -> void:
	_finish_build()
	var page := _page(tab_id)
	if page == null or not page.is_tab_visible():
		return
	if tab_id == _tab and page.visible:
		return
	_show_page(tab_id, animated)


func _show_page(tab_id: String, animated: bool) -> void:
	var old := _tab
	_tab = tab_id
	if _tab_bar != null:
		_tab_bar.set_active(tab_id, animated)
	_flow.cancel_confirm()
	if _page_tween != null and _page_tween.is_valid():
		_page_tween.kill()
	# N-38: prekinut prelaz — stranica koja je izlazila dobije on_hidden sad (prije on_shown, i kad
	# je baš ona novi tab), inače bi njen kraj otišao s ubijenim tweenom.
	_finish_leaving()
	var incoming := _page(tab_id)
	for id in _pages:
		var p := _pages[id] as Control
		if id != tab_id and id != old:
			p.visible = false
	incoming.visible = true
	_set_page_x(0.0, incoming)
	incoming.modulate.a = 1.0
	# on_shown i kad se isti tab pokaže ponovo (ulaz u Shop) — Looks tad bilježi ponudu Free coins.
	incoming.on_shown()
	page_shown.emit(tab_id)
	var outgoing := _page(old)
	if not animated or old == tab_id or not is_inside_tree():
		outgoing.visible = old == tab_id
		if old != tab_id:
			_hide_page(outgoing)
		return
	var dir := 1.0 if UiShopV2.TABS.find(tab_id) > UiShopV2.TABS.find(old) else -1.0
	incoming.modulate.a = 0.0
	# K7: uz Reduce motion prelaz taba bez pomaka 48 px — samo pretapanje.
	var from_x := 0.0 if UiMotion.on() else dir * UiShopV2.TAB_SLIDE_PX
	_set_page_x(from_x, incoming)
	# Reduce motion (audit b24): prelaz taba ~55 % vremena (UiMotion.dur), kao stranice huba.
	var sec := UiMotion.dur(UiShopV2.T_TAB)
	_page_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_page_tween.tween_property(outgoing, "modulate:a", 0.0, sec)
	_page_tween.tween_property(incoming, "modulate:a", 1.0, sec)
	_page_tween.tween_method(_set_page_x.bind(incoming), from_x, 0.0, sec)
	_page_leaving = outgoing
	_page_tween.chain().tween_callback(_finish_leaving)


## Pomak stranice taba (klizanje 48 px). Stranica je full-rect na anchorima: `position.x = …` bi
## „ispekao" trenutnu širinu u offsete — u hubu je Shop pri gradnji još uži od ekrana, pa je prikazana
## stranica ostala 1 128 px (1 080 + 48) i Looks je zaglavlje („0 / 8", „All yours") crtao van ekrana.
## Pomjeraju se oba offseta jednako, pa širina uvijek prati roditelja.
func _set_page_x(x: float, page: Control) -> void:
	if page == null or not is_instance_valid(page):
		return
	page.offset_left = x
	page.offset_right = x


func _finish_leaving() -> void:
	var leaving := _page_leaving
	_page_leaving = null
	if leaving == null or not is_instance_valid(leaving):
		return
	if leaving != _page(_tab):
		leaving.visible = false
	leaving.modulate.a = 1.0
	_hide_page(leaving)


func _hide_page(page: ShopPage) -> void:
	page.on_hidden()
	page_hidden.emit(page.tab_id())


## Ulaz u Shop (hub ga zove kad Shop postane aktivna stranica): Looks od vrha (build 22), osim
## kad je upravo stigao link iz Ormara (Looks + slot).
func _enter_shop() -> void:
	_entered_frame = Engine.get_process_frames()
	_current = true
	_begin_visit()
	_finish_build()
	_flow.clear_need()
	_sync_tab_dots()
	for page in _page_list:
		page.on_enter()
	for page in _page_list:
		page.scroll_vertical = 0
	if not _entry_override.is_empty() and Time.get_ticks_msec() - _entry_override_at < ENTRY_OVERRIDE_MSEC:
		var slot := _entry_override_slot
		_entry_override = ""
		_show_page("looks", false)
		_scroll_to_slot(slot, _entry_override_item)
		return
	_entry_override = ""
	_show_page(_entry_tab(_visible_tab_ids()), false)


## Ormar · „More in Shop": Looks, skrol na zaglavlje slota, zaglavlje bljesne 1,2 s.
## Tap na nekupljen premium skin (Sir Pip) daje i `item_id`: skrol na njegovu karticu.
func show_cosmetic_slot(slot: String, item_id: String = "") -> void:
	_finish_build()
	_entry_override = "looks"
	_entry_override_slot = slot
	_entry_override_item = item_id
	_entry_override_at = Time.get_ticks_msec()
	_show_page("looks", false)
	_scroll_to_slot(slot, item_id)


func _scroll_to_slot(slot: String, item_id: String = "") -> void:
	var looks := _page("looks")
	if looks != null:
		looks.call("scroll_to_slot", slot, item_id)


func active_tab() -> String:
	return _tab


## Build 24: početak posjete — koje su stvari iz Shopa nove (nekupljene, novije od zadnjeg Looksa).
func _begin_visit() -> void:
	_visit = true
	for page in _page_list:
		page.on_visit_begin()


## Tačke na tabovima (Looks: NEW u ovoj posjeti) — stranica sinhronizuje svoje kartice i kaže.
func _sync_tab_dots() -> void:
	for page in _page_list:
		var on := page.tab_dot()
		if _tab_bar != null:
			_tab_bar.set_dot(page.tab_id(), on)


## Smoke testovi: tačka na tabu Looks.
func is_looks_dot_on() -> bool:
	return _tab_bar != null and _tab_bar.is_dot_on("looks")


# --- osvježavanje ---


## Kozmetika promijenjena (kupovina ovdje, ili Ormar na Homeu: od redizajna 2027-01 oblači na svaki tap).
## Dok Shop nije trenutna stranica huba ne osvježava se — to je bilo ~50–65 ms u frejmu tapa u Ormaru;
## ulaz u Shop (refresh_for_meta_hub) ionako zove refresh_shop().
func _on_cosmetics_changed(_slots: Array) -> void:
	if _hub_embedded and not _current:
		return
	refresh_shop()


func refresh_shop() -> void:
	if not _built or not _build_steps.is_empty() or not is_inside_tree():
		return
	for page in _page_list:
		page.refresh()
	_sync_tab_dots()
	# Kartice i prozori skinova ne smiju pojesti dodir: cijela stranica ispod tabova skrola.
	for page in _page_list:
		DRAG_SCROLL.let_touch_through(page)
	_notify_hub_chrome()


# --- sheet (ShopSheet, za U2 / U3a / U3b) ---


## Doda sheet u Shop (iznad tende, ispod oblačića i toasta) — paket ga gradi unaprijed, open() ga
## samo pokaže. Vraća isti sheet.
func add_sheet(sheet: ShopSheet) -> ShopSheet:
	sheet.z_index = SHEET_Z
	if sheet.get_parent() == null:
		add_child(sheet)
	return sheet


func open_sheet(sheet: ShopSheet, animated: bool = true) -> void:
	add_sheet(sheet)
	_flow.cancel_confirm()
	sheet.open(animated)


func get_toast() -> ShopToast:
	return _toast


func get_purchase_flow() -> ShopPurchaseFlow:
	return _flow


# --- hub ---


func set_meta_hub_mode(enabled: bool) -> void:
	_hub_embedded = enabled
	if _flow != null:
		_flow.hub_embedded = enabled


func refresh_for_meta_hub() -> void:
	if _entered_frame != Engine.get_process_frames():
		_enter_shop()
	refresh_shop()


## Kuka huba (U0b, § 6.2): Shop je postao trenutna stranica. Hub u istom frejmu prvo zove
## refresh_for_meta_hub — tada kuka ne radi ništa (review N-40: inače refresh_shop() dvaput u frejmu
## ulaska). Sama (trenutna stranica se tek učitala) radi cijeli ulaz.
func hub_page_entered() -> void:
	if _entered_frame == Engine.get_process_frames():
		return
	refresh_for_meta_hub()


## Kuka huba: Shop više nije trenutna stranica — stranice zaustave svoje petlje; otvoren sheet se
## zatvori bez animacije. Posjeta (NEW) traje do sljedećeg ulaza, kao prije.
func hub_page_left() -> void:
	_current = false
	for page in _page_list:
		page.on_left()
	for child in get_children():
		if child is ShopSheet:
			(child as ShopSheet).close(false)


## Kuka huba: jedan komad pripreme dok je hub miran (≤ 2,5 ms; pravila 12, 14, 15). Prvo gradnja
## (jedna kartica po pozivu, kao vlastiti korak), pa `prewarm_step()` stranica redom.
## true = sve gotovo.
func hub_prewarm_step() -> bool:
	if not _built:
		return false
	if not _hub_drives_build:
		_hub_drives_build = true
		if is_inside_tree() and get_tree().process_frame.is_connected(_build_next_step):
			get_tree().process_frame.disconnect(_build_next_step)
	if not _build_steps.is_empty():
		_build_steps.pop_front().call()
		if _build_steps.is_empty():
			refresh_shop()
		return false
	for page in _page_list:
		if not page.prewarm_step():
			return false
	return true


func _notify_hub_chrome() -> void:
	if not _hub_embedded or not is_inside_tree():
		return
	get_tree().call_group("meta_hub", "refresh_top_bar")


# --- delegati (stari API — testovi, hub, Ormar) ---


func _cancel_confirm() -> void:
	_flow.cancel_confirm()


func _on_cosmetic_buy_confirmed(item_id: String) -> void:
	var looks := _page("looks")
	if looks != null:
		looks.call("buy_confirmed", item_id)


func _on_premium_wear(item_id: String) -> void:
	var looks := _page("looks")
	if looks != null:
		looks.call("wear_premium", item_id)


func _on_coin_buy_confirmed(sku: String) -> void:
	_flow.coin_buy_confirmed(sku)


func _on_money_buy(sku: String) -> void:
	_flow.money_buy(sku)


func _on_restore_pressed() -> void:
	_flow.restore()


func _on_open_on_home(season_id: String) -> void:
	var seasons := _page("seasons")
	if seasons != null:
		seasons.call("open_on_home", season_id)


func _card_for(sku: String) -> ShopCard:
	return _flow.card_for(sku)


# --- za smoke testove ---


func get_cosmetic_card(item_id: String) -> ShopLookCard:
	_finish_build()
	var looks := _page("looks")
	return looks.call("cosmetic_card", item_id) as ShopLookCard if looks != null else null


func get_premium_card(sku: String) -> ShopLookCard:
	_finish_build()
	var looks := _page("looks")
	return looks.call("premium_card", sku) as ShopLookCard if looks != null else null


func get_booster_card(booster_id: String) -> Control:
	_finish_build()
	var boosters := _page("boosters")
	return boosters.call("booster_card", booster_id) as Control if boosters != null else null


func get_season_card(sku: String) -> SeasonShopCard:
	_finish_build()
	var seasons := _page("seasons")
	return seasons.call("season_card_for_sku", sku) as SeasonShopCard if seasons != null else null


func get_support_card(sku: String) -> ShopSupportCard:
	_finish_build()
	var support := _page("support")
	return support.call("support_card", sku) as ShopSupportCard if support != null else null


## Red „Free coins" (J2): pita stranicu vlasnika reda (UiShopV2.FREE_COINS_PAGE, review N-52), ne Looks.
func get_free_coins_row() -> ShopFreeCoinsRow:
	_finish_build()
	var owner := _page(UiShopV2.FREE_COINS_PAGE)
	if owner == null or not owner.has_method("get_free_coins_row"):
		return null
	return owner.call("get_free_coins_row") as ShopFreeCoinsRow


func get_tab_bar() -> ShopTabBar:
	return _tab_bar


func page_node(tab_id: String) -> ScrollContainer:
	_finish_build()
	return _pages.get(tab_id) as ScrollContainer


## Stranica taba (ShopPage) — paketi i sonde.
func get_page(tab_id: String) -> ShopPage:
	_finish_build()
	return _page(tab_id)


func is_restore_visible() -> bool:
	_finish_build()
	var support := _page("support")
	return support != null and bool(support.call("is_restore_visible"))


func is_all_set_visible() -> bool:
	_finish_build()
	var boosters := _page("boosters")
	return boosters != null and bool(boosters.call("is_all_set_visible"))


func get_confirm_id() -> String:
	return _flow.confirm_id if _flow != null else ""


func get_toast_text() -> String:
	return _toast.get_text() if _toast != null else ""


## Tekst oblačića „Need N more coins" dok se vidi (testovi).
func get_need_text() -> String:
	return _flow.need_text() if _flow != null else ""
