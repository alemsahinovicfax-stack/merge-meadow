class_name ShopPage
extends ScrollContainer

## Shop · stranica jednog taba (U0a školjka, plan-ugradnje § 6.1).
## Stranica JE ScrollContainer „TabPage_<Tab>" — page_node(), hub i testovi je vide kao prije;
## sadržaj je MarginContainer → VBox (`content`), isti razmaci kao stari `_make_page`.
## Školjka (shop_screen.gd) je domaćin: pravi stranice redom UiShopV2.TABS, gradi korake stranica
## jedan po frejmu dok hub miruje (ili sve odmah pri ulasku), pita stranicu da li se njen tab vidi
## (O1 mijenja samo shop_page_support.gd), javlja posjetu / ulaz / prikaz / odlazak. Kupovina ide
## kroz zajednički ShopPurchaseFlow (`flow`), nikad direktno iz stranice.
##
## Ugovor za U1 / U2 / U3a (izvještaj ugradnja/u0a-shop-shell.md):
##   tab_id() · tab_visible() (static, bez instance) / is_tab_visible() · content_separation()
##   queue_build(steps)  — stari `_queue_<tab>`: jedan Callable = jedan komad ≤ ~2,5 ms (pravilo 12);
##                         školjka ih zove jedan po frejmu u hubu, sve odmah na ulazu / getteru
##   refresh()           — stanje kartica iz GameState / IAPManager / flow (školjka: refresh_shop)
##   tab_dot() -> bool   — tačka na tabu (Looks: NEW u ovoj posjeti); zove se poslije refresh()
##   prewarm_step() -> bool — pred-crtanje / priprema poslije gradnje, ≤ 2,5 ms po pozivu,
##                         true = gotovo (pravila 12, 14, 15); hub ga zove kroz hub_prewarm_step()
##   on_visit_begin()    — igrač je stvarno u Shopu (prije gradnje ako nije u hubu)
##   on_enter()          — ulaz u Shop (refresh_for_meta_hub / hub_page_entered), poslije gradnje
##   on_shown() / on_hidden() — tab postao vidljiv / sakriven
##   on_left()           — Shop više nije stranica huba (hub_page_left): petlje stanu
##   get_card(id) -> Control · card_for_sku(sku) -> ShopCard (null = nije ovdje)
## Signal `chrome_changed` → školjka osvježi header huba (coini, tačke).

signal chrome_changed

var flow: ShopPurchaseFlow
## VBox sadržaja (stari `_contents[tab]`).
var content: VBoxContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	visible = false


## Školjka zove odmah poslije add_child (redoslijed kao stari _make_page: stranica u stablu,
## TouchScroller, pa pad i VBox).
func setup(p_flow: ShopPurchaseFlow) -> void:
	flow = p_flow
	# Skrol prstom preko kartica, prozora skinova i dugmadi (ne samo između njih).
	TouchScroller.attach(self)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", UiShopV2.PAGE_PAD_X)
	pad.add_theme_constant_override("margin_right", UiShopV2.PAGE_PAD_X)
	pad.add_theme_constant_override("margin_top", UiShopV2.CONTENT_TOP)
	pad.add_theme_constant_override("margin_bottom", UiShopV2.CONTENT_BOTTOM)
	add_child(pad)
	content = VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", content_separation())
	pad.add_child(content)


# --- virtualno (podklase) ---


func tab_id() -> String:
	return ""


## Da li igrač vidi ovaj tab. Statično: UiShopV2.visible_tabs() pita skriptu bez instance.
static func tab_visible() -> bool:
	return true


func is_tab_visible() -> bool:
	return bool((get_script() as Script).call("tab_visible"))


func content_separation() -> int:
	return UiShopV2.CARD_GAP


func queue_build(_steps: Array[Callable]) -> void:
	pass


func refresh() -> void:
	pass


func tab_dot() -> bool:
	return false


func prewarm_step() -> bool:
	return true


func on_visit_begin() -> void:
	pass


func on_enter() -> void:
	pass


func on_shown() -> void:
	pass


func on_hidden() -> void:
	pass


func on_left() -> void:
	pass


func get_card(_id: String) -> Control:
	return null


func card_for_sku(_sku: String) -> ShopCard:
	return null


# --- zajedničko ---


## Ponuda iz IAP tabele se gradi: s kupovinama uvijek; bez njih kad je coin ponuda ili tvoja.
static func offers(sku: String) -> bool:
	return MonetizationConfig.iap_enabled() or IAPManager.is_coin_offer(sku) or IAPManager.owns_product(sku)


## Kraj liste: centriran red (link Ormara, Restore).
func add_end_row() -> CenterContainer:
	var end := CenterContainer.new()
	end.name = "TabEnd"
	end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(end)
	return end
