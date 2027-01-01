extends SceneTree

## UI redizajn (2026-12-25): snimci SVIH ekrana za docs/04-experience/ui-redesign/snimci/ — osnova
## za UI kit, pozadine i mockupe Shopa i Journala. Hub se crta u SubViewport (MM_SIZE, npr.
## 1080x2400 = logički px telefona 20:9), prozor igre je samo nosač van ekrana.
##   MM_PART  = shop | shop_iap | journal | other   (jedan dio po pokretanju)
##   MM_SIZE  = 1080x2400 (default) ili 1080x1920
##   MM_STATES = 1 → i stanja kartica / redova i duge slike cijelog taba (samo na jednoj veličini)
##   MM_OUT   = docs/04-experience/ui-redesign/snimci (podfolderi shop/, journal/, ostalo/)
## BEZ --headless (treba pravo crtanje), --audio-driver Dummy, APPDATA = kopija savea:
##   godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --path game -s res://scripts/dev/ui_redesign_capture.gd
## Pokreće ga scripts/ui-redesign-capture.ps1 (kopija savea prije svakog dijela).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const CONFIG := preload("res://scripts/monetization/monetization_config.gd")

var _svp: SubViewport
var _out := ""
var _tag := ""
var _size := Vector2i(1080, 2400)
var _states := false
var _gs: Node
var _hub: Node
var _shots := 0
var _miss := 0


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(sub: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := _out.path_join(sub)
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("%s_%dx%d.png" % [name, _svp.size.x, _svp.size.y])
	_svp.get_texture().get_image().save_png(path)
	_shots += 1
	print("captured ", sub, "/", path.get_file())


func _miss_note(what: String) -> void:
	_miss += 1
	print("MISS ", what)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_ui_redesign")
	var size_s := OS.get_environment("MM_SIZE")
	if size_s.find("x") > 0:
		_size = Vector2i(int(size_s.get_slice("x", 0)), int(size_s.get_slice("x", 1)))
	_tag = "%dx%d" % [_size.x, _size.y]
	_states = OS.get_environment("MM_STATES") == "1"
	var part := OS.get_environment("MM_PART")
	if part.is_empty():
		part = "shop"
	_gs = root.get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_svp = SubViewport.new()
	_svp.size = _size
	_svp.disable_3d = true
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	match part:
		"shop":
			await _shop_part()
		"shop_iap":
			await _shop_iap_part()
		"journal":
			await _journal_part()
		"other":
			await _other_part()
	print("ui_redesign_capture %s %s: %d slika, %d promašaja" % [part, _tag, _shots, _miss])
	quit(0)


# ── hub ───────────────────────────────────────────────────────────────────────

func _make_hub() -> void:
	if _hub != null and is_instance_valid(_hub):
		_hub.queue_free()
		await _frames(4)
	_hub = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(_hub)
	await _frames(30)
	await _wait(1.0)


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node("Page_%d" % index)


func _go(index: int, settle: float = 1.2) -> Node:
	_hub.call("go_to_page", index, false)
	await _wait(settle)
	return _page(index)


func _refresh_hub() -> void:
	if _hub != null and _hub.has_method("refresh_top_bar"):
		_hub.call("refresh_top_bar")


func _cos() -> Object:
	return _gs.get("cosmetics")


func _set_cosmetics(owned: Array, equipped: Dictionary) -> void:
	var o := {}
	for iid in owned:
		o[str(iid)] = true
	_cos().set("owned", o)
	_cos().set("equipped", equipped.duplicate())
	_gs.emit_signal("cosmetics_changed", CosmeticCatalog.slot_ids())


## Skrol `scroll` od vrha do dna u koracima (preklop 240 px): slike name_01, name_02, …
## Vraća broj slika. `extra` = poziv prije svakog koraka (Journal učitava sljedeće sezone).
func _scroll_series(scroll: ScrollContainer, sub: String, name: String, extra: Callable = Callable(), skip_top: bool = false) -> int:
	var step := maxf(400.0, scroll.size.y - 240.0)
	var y := 0.0
	var i := 0
	while i < 40:
		scroll.scroll_vertical = int(y)
		await _wait(0.9)
		if extra.is_valid():
			await extra.call()
		i += 1
		if not (skip_top and i == 1):
			await _shot(sub, "%s_%02d" % [name, i])
		var vs := scroll.get_v_scroll_bar()
		var maxv := vs.max_value - vs.page
		if y >= maxv - 2.0:
			break
		y = minf(y + step, maxv)
	return i


## Duga slika: SubViewport naraste za cijeli skrol, pa se cijeli sadržaj vidi odjednom.
func _tall_shot(scroll: ScrollContainer, sub: String, name: String) -> void:
	scroll.scroll_vertical = 0
	await _frames(3)
	var vs := scroll.get_v_scroll_bar()
	var extra_h := int(ceil(vs.max_value - vs.page))
	if extra_h <= 0:
		await _shot(sub, name)
		return
	var keep := _svp.size
	_svp.size = Vector2i(keep.x, mini(16000, keep.y + extra_h))
	await _frames(6)
	await _wait(1.6)
	# Ako je raspored poslije rasta još imao skrola (npr. Journal je učitao još), dodaj.
	var left := int(ceil(vs.max_value - vs.page))
	if left > 2 and _svp.size.y < 16000:
		_svp.size = Vector2i(keep.x, mini(16000, _svp.size.y + left))
		await _frames(6)
		await _wait(1.2)
	scroll.scroll_vertical = 0
	await _frames(2)
	await _shot(sub, name)
	_svp.size = keep
	await _frames(6)
	await _wait(0.6)


## Kartica pri vrhu vidljivog dijela stranice Shopa (ispod tende). Bez UiShopV2 u ovoj skripti:
## skripta se kompajlira prije autoloada, a UiShopV2 zove IAPManager (pokvari Shop, sve prazno).
const SHOP_CONTENT_TOP := 196.0


func _scroll_card_into_view(page: ScrollContainer, card: Control, below_top: float = 230.0) -> void:
	if card == null:
		return
	var box := page.get_child(0) as Control
	page.scroll_vertical = int(maxf(0.0, card.get_global_rect().position.y - box.get_global_rect().position.y - below_top + SHOP_CONTENT_TOP))
	await _wait(1.0)


# ── Shop ──────────────────────────────────────────────────────────────────────

func _shop_base(coins: int) -> void:
	_gs.set("wallet_coins", coins)
	_gs.set("merge_hint_owned", false)
	_gs.call("clear_owned_paid_seasons")
	_set_cosmetics([], {})
	# NEW na karticama paketa 2 i tačka na tabu Looks (kao kod igrača koji nije vidio build 24).
	_cos().set("looks_seen", 1)


func _shop_part() -> void:
	_shop_base(15000)
	await _make_hub()
	var shop: Node = await _go(MetaHubPages.SHOP, 1.8)
	# 1. Ulaz: Looks od vrha (NEW + tačka na tabu), pa cijeli tab skrolom.
	await _shot("shop", "01_looks_ulaz_vrh")
	await _scroll_series(shop.call("page_node", "looks"), "shop", "02_looks_skrol", Callable(), true)
	shop.call("select_tab", "seasons", false)
	await _wait(1.0)
	await _scroll_series(shop.call("page_node", "seasons"), "shop", "03_seasons_skrol")
	shop.call("select_tab", "boosters", false)
	await _wait(1.0)
	await _scroll_series(shop.call("page_node", "boosters"), "shop", "04_boosters_skrol")
	if not _states:
		return
	# Duge slike cijelih tabova.
	for t in [["looks", "05_looks_cijeli_tab"], ["seasons", "06_seasons_cijeli_tab"], ["boosters", "07_boosters_cijeli_tab"]]:
		shop.call("select_tab", str(t[0]), false)
		await _wait(0.8)
		await _tall_shot(shop.call("page_node", str(t[0])), "shop", str(t[1]))
	await _shop_looks_states(shop)
	await _shop_season_states(shop)
	await _shop_booster_states(shop)


func _tap_buy(card: Node) -> void:
	var b: Node = card.get("buy")
	if b == null:
		_miss_note("buy dugme na %s" % card.name)
		return
	b.emit_signal("clicked")
	await _wait(0.35)


func _shop_looks_states(shop: Node) -> void:
	shop.call("select_tab", "looks", false)
	await _wait(0.6)
	var page: ScrollContainer = shop.call("page_node", "looks")
	_gs.set("wallet_coins", 15000)
	shop.call("refresh_shop")
	# Kozmetika (Frost Pip, 2 500): kupi → potvrda → kupljeno.
	var frost: Control = shop.call("get_cosmetic_card", "pip_frost")
	await _scroll_card_into_view(page, frost)
	await _shot("shop", "10_looks_kartica_coins_buy")
	await _tap_buy(frost)
	await _shot("shop", "11_looks_kartica_potvrda_prvi_tap")
	frost.get("buy").emit_signal("clicked")
	await _wait(0.12)
	await _shot("shop", "12_looks_kartica_drugi_tap_kupljeno_pop")
	await _wait(1.6)
	await _shot("shop", "13_looks_kartica_poslije_kupovine")
	# Yours (kupljeno, nije obučeno) i Wearing (obučeno, kvačica na pregledu).
	_set_cosmetics(["pip_frost", "pip_lantern"], {"pip_skin": "pip_lantern"})
	shop.call("refresh_shop")
	await _wait(1.2)
	await _scroll_card_into_view(page, frost)
	await _shot("shop", "14_looks_yours_i_wearing")
	# Nema dovoljno coina: dugme drhti, oblačić „Need N more coins", coin čip pulsira.
	_gs.set("wallet_coins", 900)
	_set_cosmetics([], {})
	shop.call("refresh_shop")
	await _wait(0.6)
	var gardener: Control = shop.call("get_cosmetic_card", "pip_gardener")
	await _scroll_card_into_view(page, gardener)
	await _shot("shop", "15_looks_nema_coina_dugme")
	gardener.get("buy").emit_signal("short_tapped")
	await _wait(0.25)
	await _shot("shop", "16_looks_nema_coina_tap_oblacic")
	await _wait(2.0)
	# Tap na pregled: Pip odigra potpis pa pozu.
	_gs.set("wallet_coins", 15000)
	shop.call("refresh_shop")
	var lantern: Control = shop.call("get_cosmetic_card", "pip_lantern")
	await _scroll_card_into_view(page, lantern)
	await _wait(0.8)
	var prev: Control = lantern.get("preview")
	if prev != null and prev.get("actor") != null:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		prev.call("_gui_input", ev)
		await _wait(0.3)
		await _shot("shop", "17_looks_tap_na_pregled_potpis_a")
		await _wait(0.45)
		await _shot("shop", "18_looks_tap_na_pregled_potpis_b")
		await _wait(2.2)
	else:
		_miss_note("pregled Lantern Pip bez aktora")
	# Sir Pip (premium, za coine u v1): kupi → potvrda → Yours → obuci (toast).
	var knight: Control = shop.call("get_premium_card", CONFIG.SKU_PIP_KNIGHT)
	if knight != null:
		await _scroll_card_into_view(page, knight)
		await _shot("shop", "19_looks_sir_pip_coins_buy")
		await _tap_buy(knight)
		await _shot("shop", "20_looks_sir_pip_potvrda")
		shop.call("_cancel_confirm")
		_set_cosmetics(["pip_knight"], {})
		shop.call("refresh_shop")
		await _wait(1.0)
		await _shot("shop", "21_looks_sir_pip_yours")
		shop.call("_on_premium_wear", "pip_knight")
		await _wait(0.35)
		await _shot("shop", "22_looks_sir_pip_obuci_toast")
		await _wait(2.0)
	else:
		_miss_note("Sir Pip kartica")
	# Livada i okvir Albuma: obučeno.
	_set_cosmetics(["meadow_moon", "journal_night", "pip_honey"], {"meadow_bg": "meadow_moon", "journal_frame": "journal_night", "pip_skin": "pip_honey"})
	shop.call("refresh_shop")
	await _wait(0.8)
	await _scroll_card_into_view(page, shop.call("get_cosmetic_card", "meadow_moon"))
	await _wait(0.6)
	await _shot("shop", "23_looks_livada_wearing")
	await _scroll_card_into_view(page, shop.call("get_cosmetic_card", "journal_gold"))
	await _wait(0.6)
	await _shot("shop", "24_looks_okviri_albuma_wearing")
	# Kraj taba: pilula Wardrobe.
	page.scroll_vertical = 1000000
	await _wait(0.8)
	await _shot("shop", "25_looks_kraj_wardrobe_link")
	_set_cosmetics([], {})
	shop.call("refresh_shop")


func _shop_season_states(shop: Node) -> void:
	shop.call("select_tab", "seasons", false)
	await _wait(0.6)
	var page: ScrollContainer = shop.call("page_node", "seasons")
	page.scroll_vertical = 0
	# Kupljena tema (Coral Tide) = Play; Moonlit u potvrdi; ostale coins.buy.
	_gs.set("wallet_coins", 15000)
	_gs.call("grant_paid_season", "coral_tide")
	shop.call("refresh_shop")
	await _wait(0.8)
	await _shot("shop", "30_seasons_play_i_buy")
	var moon: Control = shop.call("get_season_card", CONFIG.SKU_SEASON_MOONLIT)
	if moon != null:
		await _tap_buy(moon)
		await _shot("shop", "31_seasons_potvrda_prvi_tap")
		shop.call("_cancel_confirm")
	# Nema coina: sve teme coins.short, tap → oblačić.
	_gs.set("wallet_coins", 1200)
	shop.call("refresh_shop")
	await _wait(0.6)
	await _shot("shop", "32_seasons_nema_coina")
	if moon != null:
		moon.get("buy").emit_signal("short_tapped")
		await _wait(0.25)
		await _shot("shop", "33_seasons_nema_coina_tap_oblacic")
		await _wait(2.0)
	_gs.call("clear_owned_paid_seasons")
	_gs.set("wallet_coins", 15000)
	shop.call("refresh_shop")


func _shop_booster_states(shop: Node) -> void:
	shop.call("select_tab", "boosters", false)
	await _wait(0.6)
	var page: ScrollContainer = shop.call("page_node", "boosters")
	page.scroll_vertical = 0
	var hint: Control = shop.call("get_booster_card", CONFIG.BOOSTER_MERGE_HINT)
	var loot: Control = shop.call("get_booster_card", CONFIG.BOOSTER_LOOT_BURST)
	if hint != null:
		await _tap_buy(hint)
		await _shot("shop", "40_boosters_merge_hint_potvrda")
		shop.call("_cancel_confirm")
		await _wait(0.4)
	_gs.set("wallet_coins", 600)
	shop.call("refresh_shop")
	await _wait(0.6)
	await _shot("shop", "41_boosters_nema_coina")
	if hint != null:
		hint.get("buy").emit_signal("short_tapped")
		await _wait(0.25)
		await _shot("shop", "42_boosters_nema_coina_tap_oblacic")
		await _wait(2.0)
	# Merge Hint kupljen, sve besplatne sezone otključane → nema Loot Bursta → „All set here".
	_gs.set("wallet_coins", 15000)
	_gs.set("merge_hint_owned", true)
	shop.call("refresh_shop")
	await _wait(0.8)
	await _shot("shop", "43_boosters_merge_hint_owned_all_set")
	# Loot Burst se nudi samo dok ima zaključane besplatne sezone (cilj +5 ★3): novi igrač.
	_gs.set("merge_hint_owned", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	shop.call("refresh_shop")
	await _wait(0.8)
	await _shot("shop", "44_boosters_merge_hint_i_loot_burst")
	if loot != null and loot.visible:
		await _tap_buy(loot)
		await _shot("shop", "45_boosters_loot_burst_potvrda")
		loot.get("buy").emit_signal("clicked")
		await _wait(0.3)
		await _shot("shop", "46_boosters_loot_burst_kupljen_toast")
		await _wait(2.2)
	else:
		_miss_note("Loot Burst se ne vidi ni s jednom otključanom sezonom")
	_gs.set("merge_hint_owned", true)
	shop.call("refresh_shop")
	await _wait(0.8)
	await _shot("shop", "47_boosters_merge_hint_owned_loot_burst")
	_gs.set("merge_hint_owned", false)
	shop.call("refresh_shop")


## Kupovine pravim novcem uključene (MonetizationConfig.iap_override = 1): kako Shop izgleda kad se
## IAP vrati — tab Support (Remove Ads, Starter Pack), € cijene na temama, Sir Pipu i boosterima.
func _shop_iap_part() -> void:
	CONFIG.iap_override = 1
	_shop_base(15000)
	_gs.set("ads_removed", false)
	_gs.set("starter_pack_owned", false)
	await _make_hub()
	var shop: Node = await _go(MetaHubPages.SHOP, 1.8)
	shop.call("select_tab", "support", false)
	await _wait(1.0)
	await _scroll_series(shop.call("page_node", "support"), "shop", "50_iap_support_skrol")
	shop.call("select_tab", "seasons", false)
	await _wait(1.0)
	await _shot("shop", "51_iap_seasons_vrh")
	shop.call("select_tab", "boosters", false)
	await _wait(1.0)
	await _shot("shop", "52_iap_boosters_vrh")
	shop.call("select_tab", "looks", false)
	await _wait(0.8)
	var knight: Control = shop.call("get_premium_card", CONFIG.SKU_PIP_KNIGHT)
	if knight != null:
		await _scroll_card_into_view(shop.call("page_node", "looks"), knight)
		await _shot("shop", "53_iap_looks_sir_pip_euro")
	if _states:
		shop.call("select_tab", "support", false)
		await _wait(0.6)
		_gs.set("ads_removed", true)
		_gs.set("starter_pack_owned", true)
		shop.call("refresh_shop")
		await _wait(0.8)
		await _shot("shop", "54_iap_support_kupljeno")
		_gs.set("ads_removed", false)
		_gs.set("starter_pack_owned", false)
		shop.call("refresh_shop")
	CONFIG.iap_override = -1


# ── Journal ───────────────────────────────────────────────────────────────────

var _journal: Node


func _journal_visit() -> void:
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(4)
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	_journal = _page(MetaHubPages.COLLECTION)
	var t0 := Time.get_ticks_msec()
	await _frames(4)
	while bool(_journal.call("is_building")) and Time.get_ticks_msec() - t0 < 10000:
		await process_frame
	await _wait(0.8)


## Skrol do kraja učitanog dok se ne učitaju sve sezone (Journal puni po tri).
func _journal_load_all() -> void:
	var scroll: ScrollContainer = _journal.get("list_scroll")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		scroll.scroll_vertical = 1000000
		await _frames(6)
		if int(_journal.call("loaded_season_count")) >= int(_journal.call("total_season_count")) \
				and not bool(_journal.call("is_building")):
			break
	await _wait(0.6)
	scroll.scroll_vertical = 0
	await _wait(0.6)


func _journal_wait_build() -> void:
	var t0 := Time.get_ticks_msec()
	while bool(_journal.call("is_building")) and Time.get_ticks_msec() - t0 < 6000:
		await process_frame


func _order() -> Array:
	var uj: GDScript = load("res://scripts/visual/ui_journal.gd")
	return uj.call("order_seasons", _gs.call("get_collection_journal_entries"), str(_gs.get("active_season_id")))


func _season_flowers(season_id: String) -> Array[String]:
	var out: Array[String] = []
	for s in _order():
		if str(s.get("sid", "")) == season_id:
			for e: Dictionary in s["entries"]:
				out.append(str(e["type_id"]))
	return out


## Sve sezone otključane i kupljene (pun Journal), ili samo prva (prazan).
func _unlock_all() -> void:
	var unlocked: Array = _gs.get("unlocked_seasons")
	for id in ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy"]:
		if not unlocked.has(id):
			unlocked.append(id)
	for id in ["moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"]:
		_gs.call("grant_paid_season", id)


func _journal_part() -> void:
	_gs.set("wallet_coins", 15000)
	_set_cosmetics([], {})
	await _make_hub()
	# 1. Stanje probnog savea (Amber Canopy aktivna, 13 otkrivenih, većina ★3): vrh i cijela lista.
	await _journal_visit()
	await _shot("journal", "01_vrh_probni_save")
	var scroll: ScrollContainer = _journal.get("list_scroll")
	await _scroll_series(scroll, "journal", "02_skrol_probni_save", _journal_more)
	scroll.scroll_vertical = 0
	await _wait(0.5)
	if not _states:
		return
	await _journal_load_all()
	await _tall_shot(_journal.get("list_scroll"), "journal", "03_cijela_lista_probni_save")
	await _journal_states()


func _journal_more() -> void:
	await _frames(4)
	await _journal_wait_build()


func _journal_states() -> void:
	var active := str(_gs.get("active_season_id"))
	var order := _order()
	var top: Array[String] = []
	for e: Dictionary in order[0]["entries"]:
		top.append(str(e["type_id"]))
	var far := ""
	if order.size() > 3 and not (order[3]["entries"] as Array).is_empty():
		far = str((order[3]["entries"] as Array)[0]["type_id"])
	# Zalijepljeno zaglavlje sezone pri skrolu.
	var scroll: ScrollContainer = _journal.get("list_scroll")
	scroll.scroll_vertical = 520
	await _wait(0.8)
	await _shot("journal", "10_zalijepljeno_zaglavlje")
	scroll.scroll_vertical = 0
	await _wait(0.5)
	# Redovi: ★1 / ★2 / ★3 / neotkriven + NEW na cvijetu u četvrtoj sezoni.
	var disc := {}
	var kept := {}
	for i in top.size():
		if i == top.size() - 1:
			continue
		disc[top[i]] = true
		kept[top[i]] = [1, 2, 3][i % 3]
	if not far.is_empty():
		disc[far] = true
		kept[far] = 1
	_gs.set("discovered_blooms", disc)
	_gs.set("collection_kept_tiers", kept)
	_gs.set("journal_t3_claimed", {})
	_gs.set("collection_journal_pending", {far: 1} if not far.is_empty() else {})
	await _journal_visit()
	await _shot("journal", "11_redovi_t1_t2_t3_ceka_neotkriven")
	# ★3 čeka tap: sjaj i iskre (zamrznuto), pa tap → prsten, coini lete, poslije.
	var waiting: Node = null
	for id in top:
		var r: Node = _journal.call("row_for", id)
		if r != null and bool(r.call("is_t3_claim_waiting")):
			waiting = r
			break
	if waiting != null:
		var fx: Control = waiting.call("get_claim_fx")
		if fx != null and fx.has_method("freeze_at"):
			fx.call("freeze_at", 0.42)
			await _wait(0.3)
			await _shot("journal", "12_red_t3_ceka_tap_sjaj")
			fx.call("freeze_at", -1.0)
		waiting.call("_on_claim_tapped")
		await _wait(0.16)
		await _shot("journal", "13_red_t3_tap_prsten")
		await _wait(0.26)
		await _shot("journal", "14_red_t3_coini_lete")
		await _wait(1.2)
		await _shot("journal", "15_red_t3_poslije_claima")
	else:
		_miss_note("nijedan ★3 red ne čeka tap")
	# NEW: skrol do četvrte sezone.
	if not far.is_empty():
		await _journal_load_all()
		var row: Control = _journal.call("row_for", far)
		if row != null:
			scroll.ensure_control_visible(row)
			await _wait(0.8)
			await _shot("journal", "16_red_new_oznaka")
			scroll.scroll_vertical = 0
			await _wait(0.4)
	# Detalj cvijeta (sheet odozdo) za ★1, ★2, ★3 (claimed).
	var tiers := {1: "", 2: "", 3: ""}
	for id in kept:
		var t := int(kept[id])
		if tiers.has(t) and str(tiers[t]).is_empty():
			tiers[t] = str(id)
	_gs.set("journal_t3_claimed", {str(tiers[3]): true} if not str(tiers[3]).is_empty() else {})
	await _journal_visit()
	for t in [1, 2, 3]:
		var id := str(tiers[t])
		if id.is_empty():
			_miss_note("detalj ★%d" % t)
			continue
		_journal.call("open_flower_detail", id, true)
		await _wait(0.12)
		if t == 1:
			await _shot("journal", "17_detalj_otvaranje_animacija")
		await _wait(0.9)
		await _shot("journal", "%d_detalj_cvijeta_t%d" % [17 + t, t])
		_journal.call("close_flower_detail", false)
		await _wait(0.4)
	# Prazan Journal (novi igrač: samo Country Bloom, ništa otkriveno).
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("clear_owned_paid_seasons")
	_gs.call("set_active_season", "country_bloom")
	_gs.set("discovered_blooms", {})
	_gs.set("collection_kept_tiers", {})
	_gs.set("journal_t3_claimed", {})
	_gs.set("collection_journal_pending", {})
	await _journal_visit()
	await _shot("journal", "21_prazan_journal_vrh")
	await _journal_load_all()
	await _tall_shot(_journal.get("list_scroll"), "journal", "22_prazan_journal_cijela_lista")
	# Prvi cvijet tek otkriven (NEW na vrhu prazne liste).
	var cb := _season_flowers("country_bloom")
	if not cb.is_empty():
		_gs.set("discovered_blooms", {cb[0]: true})
		_gs.set("collection_kept_tiers", {cb[0]: 1})
		_gs.set("collection_journal_pending", {cb[0]: 1})
		await _journal_visit()
		await _shot("journal", "23_prvi_cvijet_new")
	# Pun Journal: sve sezone, svi cvjetovi ★3 i preuzeti.
	_unlock_all()
	_gs.call("set_active_season", active if not active.is_empty() else "amber_canopy")
	var all_disc := {}
	var all_kept := {}
	for s in _order():
		for e: Dictionary in s["entries"]:
			all_disc[str(e["type_id"])] = true
			all_kept[str(e["type_id"])] = 3
	_gs.set("discovered_blooms", all_disc)
	_gs.set("collection_kept_tiers", all_kept)
	_gs.set("journal_t3_claimed", all_kept.duplicate())
	_gs.set("collection_journal_pending", {})
	await _journal_visit()
	await _shot("journal", "24_pun_journal_vrh")
	await _journal_load_all()
	await _tall_shot(_journal.get("list_scroll"), "journal", "25_pun_journal_cijela_lista")
	# Okviri Albuma (kozmetika journal_frame) na punom Journalu: vrh + skrol.
	var n := 26
	for frame in ["journal_gold", "journal_pressed", "journal_night"]:
		_set_cosmetics([frame], {"journal_frame": frame})
		await _journal_visit()
		await _wait(0.4)
		await _shot("journal", "%d_okvir_%s_vrh" % [n, frame])
		var sc: ScrollContainer = _journal.get("list_scroll")
		sc.scroll_vertical = 900
		await _wait(0.8)
		await _shot("journal", "%d_okvir_%s_skrol" % [n + 1, frame])
		sc.scroll_vertical = 0
		_journal.call("open_flower_detail", str(all_kept.keys()[0]), false)
		await _wait(0.8)
		await _shot("journal", "%d_okvir_%s_detalj" % [n + 2, frame])
		_journal.call("close_flower_detail", false)
		await _wait(0.3)
		n += 3
	_set_cosmetics([], {})


# ── Ostali ekrani ─────────────────────────────────────────────────────────────

func _first_scroll(n: Node) -> ScrollContainer:
	var found := n.find_children("*", "ScrollContainer", true, false)
	for s in found:
		var sc := s as ScrollContainer
		if sc.is_visible_in_tree() and sc.get_v_scroll_bar().max_value > sc.get_v_scroll_bar().page + 4.0:
			return sc
	return null


func _clear_svp() -> void:
	Engine.time_scale = 1.0
	for c in _svp.get_children():
		c.queue_free()
	_hub = null
	await _frames(4)


func _home() -> Array:
	var home: Node = _page(MetaHubPages.MAIN)
	return [home, home.get_node("%SeasonStage")]


func _stage_idle(stage: Node) -> void:
	var t0 := Time.get_ticks_msec()
	while bool(stage.get("_moving")) and Time.get_ticks_msec() - t0 < 4000:
		await process_frame


func _open_field(stage: Node, sid: String) -> bool:
	_gs.call("set_active_season", sid)
	await _stage_idle(stage)
	stage.call("show_season", sid, false)
	await _wait(0.6)
	await _stage_idle(stage)
	var ok := bool(stage.call("open_season_field", sid, false))
	if not ok:
		_miss_note("polje %s se nije otvorilo (moving=%s, playable=%s)" % [sid, str(stage.get("_moving")), str(_gs.call("is_season_playable", sid))])
		return false
	await _wait(1.6)
	return true


func _other_part() -> void:
	_gs.set("wallet_coins", 15000)
	_set_cosmetics([], {})
	await _make_hub()
	var hm := _home()
	var home: Node = hm[0]
	var stage: Node = hm[1]
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(1.2)
	# Home: kartice besplatnih sezona (izbor sezone).
	var n := 1
	_gs.call("set_home_band", "free")
	home.call("refresh_for_meta_hub")
	await _wait(0.6)
	for sid in ["amber_canopy", "country_bloom", "frost_orchard", "lantern_meadow"]:
		await _stage_idle(stage)
		stage.call("show_season", sid, false)
		await _wait(1.0)
		await _shot("ostalo", "%02d_home_sezona_%s" % [n, sid])
		n += 1
	# Polje sezone s Pipom (dva trenutka da se vidi kako Pip šeta), Endless dugme je na polju.
	await _open_field(stage, "amber_canopy")
	await _shot("ostalo", "10_polje_amber_canopy_pip_a")
	await _wait(2.5)
	await _shot("ostalo", "11_polje_amber_canopy_pip_b")
	# Wardrobe (Ormar): svi slotovi.
	var ws: Node = home.get("wardrobe_sheet")
	if ws != null:
		ws.call("open", "amber_canopy", false)
		await _wait(1.0)
		var k := 12
		for slot in ["pip_skin", "meadow_bg", "journal_frame", "trail"]:
			ws.call("select_slot", slot)
			await _wait(1.0)
			await _shot("ostalo", "%d_wardrobe_%s" % [k, slot])
			k += 1
		ws.call("close", false)
		await _wait(0.6)
	else:
		_miss_note("wardrobe_sheet")
	# Daily Goals (modal s polja).
	if home.has_method("_open_daily_goals"):
		home.call("_open_daily_goals")
		await _wait(1.0)
		if bool(home.call("is_daily_goals_open")):
			await _shot("ostalo", "15_daily_goals")
		else:
			_miss_note("daily goals se nisu otvorili")
		home.call("close_daily_goals", false)
		await _wait(0.5)
	# Level Path.
	if bool(stage.call("open_level_path", false)):
		await _wait(1.4)
		await _shot("ostalo", "16_level_path")
		var lp_scroll := _first_scroll(stage)
		if lp_scroll != null:
			lp_scroll.scroll_vertical = int(lp_scroll.get_v_scroll_bar().max_value)
			await _wait(0.8)
			await _shot("ostalo", "17_level_path_skrol")
		stage.call("close_level_path", false)
		await _wait(0.6)
	else:
		_miss_note("level path")
	# Drugo polje (Country Bloom).
	stage.call("close_season_field", false)
	await _wait(0.6)
	await _open_field(stage, "country_bloom")
	await _shot("ostalo", "18_polje_country_bloom")
	stage.call("close_season_field", false)
	await _wait(0.8)
	# Premium traka (teme): kupljena (Ember Fen) i za coine.
	_gs.call("set_home_band", "paid")
	home.call("refresh_for_meta_hub")
	await _wait(0.6)
	n = 5
	for sid in ["ember_fen", "moonlit_warren", "starfall_glade"]:
		await _stage_idle(stage)
		stage.call("show_season", sid, false)
		await _wait(1.0)
		await _shot("ostalo", "%02d_home_premium_%s" % [n, sid])
		n += 1
	_gs.call("set_home_band", "free")
	_gs.call("set_active_season", "amber_canopy")
	home.call("refresh_for_meta_hub")
	await _stage_idle(stage)
	stage.call("show_season", "amber_canopy", false)
	await _wait(0.6)
	# Settings.
	_hub.call("_on_settings_pressed")
	await _wait(1.0)
	await _shot("ostalo", "20_settings")
	var st: Node = _hub.get("_settings")
	var st_scroll := _first_scroll(st) if st != null else null
	if st_scroll != null:
		st_scroll.scroll_vertical = int(st_scroll.get_v_scroll_bar().max_value)
		await _wait(0.6)
		await _shot("ostalo", "21_settings_skrol")
	if st != null and st.has_method("close"):
		st.call("close")
	await _wait(0.8)
	# Camp i Arena (cijela stranica skrolom).
	var camp: Node = await _go(MetaHubPages.CAMP, 1.6)
	await _shot("ostalo", "30_camp_vrh")
	var camp_scroll := _first_scroll(camp)
	if camp_scroll != null:
		await _scroll_series(camp_scroll, "ostalo", "31_camp_skrol", Callable(), true)
	var arena: Node = await _go(MetaHubPages.ARENA, 2.0)
	await _shot("ostalo", "40_arena")
	var ar_scroll := _first_scroll(arena)
	if ar_scroll != null:
		await _scroll_series(ar_scroll, "ostalo", "41_arena_skrol", Callable(), true)
	# Run: dvije-tri sezone, Meadow tint, Endless, kraj runa.
	await _clear_svp()
	var runs := [
		["50_run_amber_canopy", "amber_canopy", 6, {}],
		["51_run_country_bloom", "country_bloom", 3, {}],
		["52_run_frost_orchard", "frost_orchard", 3, {}],
		["53_run_country_bloom_meadow_moon", "country_bloom", 3, {"meadow_bg": "meadow_moon"}],
		["54_run_amber_canopy_meadow_peach", "amber_canopy", 3, {"meadow_bg": "meadow_peach"}],
		["55_endless_run_amber_canopy", "amber_canopy", 0, {}],
	]
	for r in runs:
		var eq: Dictionary = r[3]
		_set_cosmetics(eq.values(), eq)
		var run := await _start_run(str(r[1]), int(r[2]))
		await _wait(3.0)
		await _shot("ostalo", "%s_a" % str(r[0]))
		await _wait(2.5)
		if is_instance_valid(run):
			await _shot("ostalo", "%s_b" % str(r[0]))
		await _clear_svp()
	_set_cosmetics([], {})
	# Kraj runa (loot): uspješan run, pad, Endless s novim rekordom.
	_gs.call("set_active_season", "amber_canopy")
	_gs.set("run_is_endless", false)
	_gs.set("revive_used_this_run", false)
	_gs.call("finish_run", {"copper_leaf": 9, "cider_dahlia": 5, "amber_magnolia": 2, "russet_mallow": 1}, 64, false, 95.0)
	_svp.add_child((load("res://scenes/ui/loot_screen.tscn") as PackedScene).instantiate())
	await _wait(1.6)
	await _shot("ostalo", "60_kraj_runa_loot")
	await _wait(1.5)
	await _shot("ostalo", "61_kraj_runa_loot_poslije_animacije")
	await _clear_svp()
	_gs.set("revive_used_this_run", false)
	_gs.call("finish_run", {"copper_leaf": 4, "cider_dahlia": 2}, 21, true, 38.0)
	_svp.add_child((load("res://scenes/ui/loot_screen.tscn") as PackedScene).instantiate())
	await _wait(2.4)
	await _shot("ostalo", "62_kraj_runa_pad")
	await _clear_svp()
	var lp: Object = _gs.get("level_path_domain")
	if lp != null:
		(lp.get("endless_best") as Dictionary)["amber_canopy"] = 120.0
	_gs.set("run_is_endless", true)
	_gs.call("finish_run", {"copper_leaf": 14, "cider_dahlia": 9, "amber_magnolia": 3}, 151, true, 240.0)
	_svp.add_child((load("res://scenes/ui/loot_screen.tscn") as PackedScene).instantiate())
	await _wait(2.4)
	await _shot("ostalo", "63_kraj_endless_novi_rekord")
	_gs.set("run_is_endless", false)
	await _clear_svp()


func _start_run(season: String, level: int) -> Node:
	_gs.set("tutorial_complete", true)
	_gs.call("set_active_season", season)
	if level == 0:
		_gs.call("begin_endless_run")
	else:
		_gs.set("run_level", level)
		_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	await _frames(2)
	# Pip neranjiv: snimak ne smije završiti padom.
	var player := run.get_node_or_null("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player != null and player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	return run
