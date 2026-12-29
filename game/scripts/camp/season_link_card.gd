extends PanelContainer

## Hero kartica sljedece besplatne sezone (design_handoff_camp_v2 · SeasonLinkCard).
## Tap bilo gdje na kartici vodi na Home bez trosenja — bez "Details" pilule i bez
## "Next free season" natpisa. Unlock (300 x 120, jedna rijec) stoji desno od imena,
## trosi odmah (coini + ★3 iz seasons.json), pokaze burst, pa skace na Home s fokusom.
## Kad su sve besplatne otključane, kartica nastavlja s prvom plaćenom sezonom koju igrač
## nema (2026-10-16, na zahtjev): umjesto coina i ★3 samo cijena (zlatno dugme, kao zlatna
## cijena na Homeu), kupovina kroz IAPManager, pa isti burst i skok na Home (band „paid").
## Plaćena kartica (design_handoff_run_pickups · camp_paid_card.json): recept „camp" i za 4 plaćene
## sezone, boja teksta po receptu (ink), ispod imena oznaka PREMIUM + „6 new flowers" i red od 6
## cvjetova sezone u okvirima po rijetkosti; stanja price → buying (tri tačke) → burst / failed
## (pilula „Purchase cancelled" 1,6 s, pa nazad na cijenu). Sve se crta jednom, bez animacije.
## Season Kit (design_handoff_seasons faza 2): sezona s receptom "camp" crta svoje mjesto
## (SeasonBackdrop 1026 x 312 unutar ruba 3 #2D3436, ništa izvan) umjesto tinta, tekst
## #3D3D33, jedna tvrda sjena 0 8 0; uglovi = maska u boji stranice Campa.
## v1 bez kupovina pravim novcem (MonetizationConfig.IAP_ENABLED = false): ista kartica nudi temu za
## coine — 🪙 + cijena na dugmetu (blijedo kad fali), dva tapa (prvi „✓ N" 3 s), kupovina kroz
## IAPManager.buy_with_coins pa isti burst i Home; bez coina pilula „Need N more coins" (nikad
## „Purchase cancelled").
## Build 24 (§ 12.6 · I5): plaćena tema nosi svoj motiv odmah iza imena (kao u Journalu). Gornji desni
## ugao drži cijena, a kartica reže sve van okvira (clip_contents), pa medaljon ne može viriti preko ugla.

const ThemeMotif := preload("res://scripts/visual/ui_theme_motif.gd")
const MOTIF_GAP := 16.0

@onready var title_label: Label = %SeasonLinkTitle
@onready var coin_icon: TextureRect = %SeasonLinkCoinIcon
@onready var coins_label: Label = %SeasonLinkCoins
@onready var coins_bar: ProgressBar = %SeasonLinkCoinsBar
@onready var split_line: Panel = %SeasonSplitLine
@onready var flower_art: CampArtFrame = %SeasonLinkFlower
@onready var flower_name: Label = %SeasonLinkFlowerName
@onready var t3_label: Label = %SeasonLinkT3
@onready var t3_bar: ProgressBar = %SeasonLinkT3Bar
@onready var unlock_button: CampButton = %SeasonLinkUnlock

var _season_id: String = ""
var _state: String = UiCamp.SEASON_SHORT
## Plaćena sezona (nema više besplatnih): cijena umjesto napretka.
var _paid: bool = false
var _buying: bool = false
var _pressing_card: bool = false
var _unlocking: bool = false
var _burst: float = -1.0
var _scene: Dictionary = {}
var _ink: Color = UiCamp.DARK_INK
var _offer: HBoxContainer
var _paid_count: Label
var _paid_tiles: Array[_FlowerTile] = []
var _dots: _Dots
var _toast_until: int = 0
var _toast_text: String = UiCamp.S_PURCHASE_CANCELLED
var _toast_layer: _ToastLayer
## v1 coin tema (design_handoff_ads_only): dugme crta UiCoinPrice S preko CampButtona (koji
## ostaje za dodir); „Need N more coins" je oblačić ispod dugmeta.
var _price_face: _PriceFace
var _need_bubble: NeedCoinsBubble
## Coin kupovina teme (v1): do kada prvi tap čeka drugi (msec).
var _confirm_until: int = 0
## Sezona + vrsta + stanje za koje je kartica zadnji put cijela postavljena. Isto = trejd u
## Campu mijenja samo brojeve i trake (FIX-TEL-2: pun refresh je bio ~3 ms po trejdu).
var _look_key: String = ""
## Build 24 (§ 8.8 · D9 + F2): tačka na Unlock dugmetu dok je sezona spremna, a igrač je još
## nije otvorio na Homeu (GameState.season_ready); puna traka uslova dobije kvačicu na kraju.
## Tačka je na dugmetu, ne na rubu kartice: kartica reže sadržaj (clip_contents, maska uglova).
var _ready_dot: NotifyDot
var _bar_checks: Array[_BarCheck] = []


## Mint disk 36 s kvačicom tinte na desnom kraju pune trake (u traci, pa ga kartica ne reže).
class _BarCheck:
	extends Control

	const D := 36.0

	func _init() -> void:
		name = "BarCheck"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func place(bar_size: Vector2) -> void:
		size = Vector2(D, D)
		position = Vector2(bar_size.x - D, (bar_size.y - D) * 0.5)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		UiHomeV3.draw_panel(self, r, UiHomeV3.MINT, D * 0.5, 3.0)
		UiPopups.draw_check(self, size * 0.5, 24.0, UiHomeV3.INK, 4.5)


## Okvir cvijeta plaćene sezone: okvir po rijetkosti, tamno udubljenje, t3 cvijet 84 px.
## Crta se jednom (set_flower → queue_redraw).
class _FlowerTile:
	extends Control

	var _tex: Texture2D
	var _rarity: int = 1

	func _ready() -> void:
		add_to_group(UiPalette.RARITY_MARK_GROUP)

	func set_flower(type_id: String, rarity: int) -> void:
		_rarity = rarity
		_tex = FlowerAssets.get_texture(type_id, 3) if not type_id.is_empty() else null
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(UiCamp.paid_tile_style(_rarity), r)
		draw_style_box(UiCamp.paid_well_style(), r.grow(-float(UiCamp.PAID_WELL_INSET)))
		if _tex != null:
			CampPlantDraw.draw_cropped_texture(self, size * 0.5, _tex, float(UiCamp.PAID_ART))
			# Build 24 · K10: znak rijetkosti u gornjem lijevom uglu pločice (24 — mala pločica).
			UiPalette.draw_rarity_mark(self, UiPalette.rarity_mark_center_in_rect(r, UiPalette.RARITY_MARK_SMALL), _rarity, UiPalette.RARITY_MARK_SMALL)


## Sloj iznad cijele kartice (zadnje dijete): „Purchase cancelled" (ili v1 „Need N more coins")
## desno 22, gore 150 od ruba kartice, h 64, 900 34 — preko reda cvjetova. Crta se samo dok traje (1,6 s).
class _ToastLayer:
	extends Control

	var card: Control

	func _draw() -> void:
		if card == null or not bool(card.call("is_cancel_toast_visible")):
			return
		const PX := 34
		var font := UiCamp.tight_font(PX)
		var text := str(card.call("get_toast_text"))
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x + 54.0
		var r := Rect2(Vector2(card.size.x - 22.0 - w, 150.0) - position, Vector2(w, 64.0))
		draw_style_box(UiCamp.paid_toast_style(), r)
		var asc := font.get_ascent(PX)
		var baseline := r.position.y + (64.0 - (asc + font.get_descent(PX))) * 0.5 + asc
		draw_string(font, Vector2(r.position.x + 27.0, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, PX, UiCamp.INK)


## Coin cijena teme (UiCoinPrice S, 300 x 120 = UNLOCK_BTN): buy / short / confirm + traka 3 s /
## buying „✓ Yours" dok traje burst. Dodir prima CampButton ispod.
class _PriceFace:
	extends Control

	var face: String = UiCoinPrice.BUY
	var label: String = ""
	var bar_k: float = 0.0
	var _bar_tween: Tween

	func set_face(p_face: String, p_label: String) -> void:
		if p_face != face:
			if _bar_tween != null and _bar_tween.is_valid():
				_bar_tween.kill()
			bar_k = 0.0
			if p_face == UiCoinPrice.CONFIRM and is_inside_tree():
				bar_k = 1.0
				_bar_tween = create_tween()
				_bar_tween.tween_method(_set_bar, 1.0, 0.0, UiShopV2.T_CONFIRM_TIMEOUT)
		face = p_face
		label = p_label
		queue_redraw()

	func _set_bar(k: float) -> void:
		bar_k = k
		queue_redraw()

	## Fali coina: drhtaj −12 / 12 / −8 / 8 / 0 (0,32 s), kao ShopBuyButton.
	func shake() -> void:
		# FIX-TEL-6b: Reduce motion — bez tresenja (zvuk i poruka ostaju).
		if not UiMotion.fx():
			return
		if not is_inside_tree():
			return
		var tw := create_tween()
		for x in [-12.0, 12.0, -8.0, 8.0, 0.0]:
			tw.tween_property(self, "position:x", x, UiCoinPrice.T_SHAKE / 5.0)

	func _draw() -> void:
		UiCoinPrice.draw(self, Vector2.ZERO, UiCoinPrice.S, face, label, 0.0, bar_k)


## „Čeka trgovinu": tri tačke 18 px, alfa 1 / 0,6 / 0,3, razmak 12.
class _Dots:
	extends Control

	func _draw() -> void:
		var alphas := [1.0, 0.6, 0.3]
		for i in 3:
			draw_circle(Vector2(9.0 + float(i) * 30.0, size.y * 0.5), 9.0, Color(UiCamp.INK, float(alphas[i])))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	clip_contents = true
	custom_minimum_size.y = UiCamp.SEASON_H
	_ignore_tree(get_node("SeasonLinkVBox") as Control)
	unlock_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unlock_button.custom_minimum_size = UiCamp.UNLOCK_BTN
	unlock_button.clicked.connect(_on_unlock_clicked)
	coin_icon.texture = UiAssets.get_chrome_icon("icon_coin")
	coin_icon.custom_minimum_size = Vector2(UiCamp.SEASON_ICON, UiCamp.SEASON_ICON)
	flower_art.configure_frame(
		UiCamp.SEASON_ART_FRAME, UiCamp.SEASON_ART_RADIUS, UiCamp.SEASON_ART_BORDER,
		0.0, 0, 0, UiCamp.SEASON_ART
	)
	flower_art.mark_size = UiPalette.RARITY_MARK_SIZE
	flower_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	flower_name.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	flower_name.clip_text = false
	split_line.add_theme_stylebox_override("panel", UiCamp.split_line_style())
	split_line.custom_minimum_size = Vector2(UiCamp.SEASON_SPLIT_W, UiCamp.SEASON_SPLIT_H)
	for bar in [coins_bar, t3_bar]:
		(bar as ProgressBar).show_percentage = false
		(bar as ProgressBar).custom_minimum_size.y = UiCamp.SEASON_BAR_H
		(bar as ProgressBar).add_theme_stylebox_override("background", UiCamp.progress_track_style())
	coins_bar.add_theme_stylebox_override("fill", UiCamp.progress_fill_style(true))
	t3_bar.add_theme_stylebox_override("fill", UiCamp.progress_fill_style(false))
	UiCamp.style_label(title_label, UiCamp.FONT_SEASON_NAME, UiCamp.DARK_INK)
	UiCamp.style_label(coins_label, UiCamp.FONT_SEASON_VALUE, UiCamp.DARK_INK)
	UiCamp.style_label(t3_label, UiCamp.FONT_SEASON_VALUE, UiCamp.DARK_INK)
	title_label.custom_minimum_size.x = 1.0
	title_label.resized.connect(queue_redraw)
	unlock_button.set_fonts(UiCamp.FONT_UNLOCK)
	_build_paid_offer()
	_ready_dot = NotifyDot.attach(unlock_button, 0.0, false)
	_ready_dot.name = "SeasonReadyDot"
	_ready_dot.set_on(false)
	for bar in [coins_bar, t3_bar]:
		var chk := _BarCheck.new()
		(bar as ProgressBar).add_child(chk)
		(bar as ProgressBar).resized.connect(func() -> void: chk.place((bar as ProgressBar).size))
		chk.place((bar as ProgressBar).size)
		_bar_checks.append(chk)
	IAPManager.purchase_completed.connect(_on_purchase_completed)
	IAPManager.purchase_failed.connect(_on_purchase_failed)


func get_state() -> String:
	return _state


## Kartica nudi plaćenu sezonu (sve besplatne otključane).
func is_paid() -> bool:
	return _paid


func get_season_id() -> String:
	return _season_id


## Kartica crta recept "camp" sezone (Season Kit).
func has_kit() -> bool:
	return not _scene.is_empty()


func get_ink() -> Color:
	return _ink


func refresh() -> void:
	if _unlocking:
		return
	var id := GameState.next_locked_free_id()
	_paid = id.is_empty()
	if _paid:
		# Bez kupovina pravim novcem (MonetizationConfig.IAP_ENABLED = false) ista ponuda za coine.
		id = GameState.next_unowned_paid_id()
		var paid_def: SeasonDef = GameState.get_season_def(id) if not id.is_empty() else null
		if paid_def != null and not MonetizationConfig.iap_enabled() \
				and not IAPManager.is_coin_offer(paid_def.iap_product_id):
			id = ""
	if id != _season_id:
		_set_toast(false)
	_season_id = id
	var def: SeasonDef = GameState.get_season_def(id) if not id.is_empty() else null
	if def == null or (not _paid and not def.is_free()):
		visible = false
		return
	var was_visible := visible
	visible = true
	if _paid:
		_state = UiCamp.SEASON_READY
		var paid_key := "paid|%s|%s|%s" % [id, str(_buying), str(MonetizationConfig.iap_enabled())]
		if was_visible and paid_key == _look_key and not MonetizationConfig.iap_enabled():
			_show_paid_coins()
			return
		_look_key = paid_key
		_show_paid(def)
		return
	var coins := GameState.wallet_coins
	var flowers := GameState.star3_flower_count_for_unlock(id)
	_state = UiCamp.SEASON_READY if GameState.can_unlock_free(id) else UiCamp.SEASON_SHORT
	var free_key := "free|%s|%s" % [id, _state]
	if was_visible and free_key == _look_key:
		_show_numbers(def, coins, flowers)
		return
	_look_key = free_key
	_set_free_layout(true)
	_show(def, coins, flowers)


## Samo brojevi i trake (izgled, dugme i cvijet su već postavljeni za ovu sezonu i stanje).
func _show_numbers(def: SeasonDef, coins: int, flowers: int) -> void:
	var coins_text := "%d / %d" % [mini(coins, def.coins_cost), def.coins_cost]
	if coins_label.text != coins_text:
		coins_label.text = coins_text
		coins_bar.value = mini(coins, def.coins_cost)
	var t3_text := "%d / %d" % [mini(flowers, def.t3_flowers_required), def.t3_flowers_required]
	if t3_label.text != t3_text:
		t3_label.text = t3_text
		t3_bar.value = mini(flowers, def.t3_flowers_required)
	_sync_ready_marks(def, coins, flowers)


func _show(def: SeasonDef, coins: int, flowers: int) -> void:
	var coins_need := def.coins_cost
	var flowers_need := def.t3_flowers_required
	_apply_card_look(def)
	title_label.text = def.display_name
	coins_label.text = "%d / %d" % [mini(coins, coins_need), coins_need]
	t3_label.text = "%d / %d" % [mini(flowers, flowers_need), flowers_need]
	coins_bar.max_value = maxi(coins_need, 1)
	coins_bar.value = mini(coins, coins_need)
	t3_bar.max_value = maxi(flowers_need, 1)
	t3_bar.value = mini(flowers, flowers_need)
	var prev := GameState.previous_free_id_for(def.id)
	var flower_type := GameState.star3_type_id_for_season(prev) if not prev.is_empty() else ""
	flower_art.set_art(false, flower_type, 3)
	_fit_flower_name(GameState.get_seed_display_name(flower_type) if not flower_type.is_empty() else "")
	_use_price_face(false)
	var style := UiCamp.unlock_button_style(_state)
	unlock_button.set_styles(style, style)
	unlock_button.set_text(UiCamp.unlock_button_text(_state))
	unlock_button.set_ink(UiCamp.unlock_button_ink(_state))
	# Lokot kad jos fali — razlika "nedostaje / spremno" ne ovisi samo o boji.
	unlock_button.set_icon(
		UiAssets.get_chrome_icon("icon_lock") if _state == UiCamp.SEASON_SHORT else null,
		UiCamp.UNLOCK_LOCK_ICON
	)
	var ready := _state == UiCamp.SEASON_READY
	unlock_button.disabled = not ready
	unlock_button.mouse_filter = Control.MOUSE_FILTER_STOP if ready else Control.MOUSE_FILTER_IGNORE
	_sync_ready_marks(def, coins, flowers)


## F2: kvačica na kraju pune trake; D9: tačka na Unlock dok spremnu sezonu igrač nije otvorio.
func _sync_ready_marks(def: SeasonDef, coins: int, flowers: int) -> void:
	if _bar_checks.size() == 2:
		_bar_checks[0].visible = def.coins_cost > 0 and coins >= def.coins_cost
		_bar_checks[1].visible = def.t3_flowers_required > 0 and flowers >= def.t3_flowers_required
	if _ready_dot != null:
		var on := GameState.season_ready.dot_on(def.id)
		if on != _ready_dot.visible:
			_ready_dot.set_on(on)


## Testovi: [coini, ★3] kvačice na trakama i tačka spremne sezone.
func bar_checks_visible() -> Array[bool]:
	var out: Array[bool] = []
	for c in _bar_checks:
		out.append(c.visible)
	return out


func has_ready_dot() -> bool:
	return _ready_dot != null and _ready_dot.visible


## Recept „camp" sezone (Season Kit) ili tint, i boja teksta po njemu.
func _apply_card_look(def: SeasonDef) -> void:
	var recipe := UiSeasons.recipe(def.id, "camp")
	_scene = {} if recipe.is_empty() else SeasonBackdrop.scene(
		"camp:" + def.id, recipe, float(recipe.get("w", UiSeasons.CAMP_CARD.x)), []
	)
	_ink = UiCamp.DARK_INK
	if has_kit():
		_ink = Color(str(recipe["ink"])) if recipe.has("ink") else UiSeasons.CAMP_TEXT
	for lab in [title_label, coins_label, t3_label, _paid_count]:
		(lab as Label).add_theme_color_override("font_color", _ink)
	add_theme_stylebox_override("panel", UiCamp.season_card_kit_style() if has_kit() else UiCamp.season_card_style(def.id))
	queue_redraw()


## Besplatna sezona: kolona coina, linija i traka ★3. Plaćena: samo cvijet sezone i tekst.
func _set_free_layout(free: bool) -> void:
	var coin_col := coins_label.get_parent().get_parent() as Control
	if coin_col != null:
		coin_col.visible = free
	split_line.visible = free
	t3_bar.visible = free
	var progress := coin_col.get_parent() as Control if coin_col != null else null
	if progress != null:
		progress.visible = free
	if _offer != null:
		_offer.visible = not free
	if free:
		_set_dots(false)


## Red ispod imena plaćene kartice: [PREMIUM / „6 new flowers"] (312) | 6 okvira cvjetova.
func _build_paid_offer() -> void:
	var vbox := get_node("SeasonLinkVBox") as VBoxContainer
	_offer = HBoxContainer.new()
	_offer.name = "SeasonOffer"
	_offer.visible = false
	_offer.custom_minimum_size.y = UiCamp.PAID_OFFER_H
	_offer.add_theme_constant_override("separation", UiCamp.PAID_GAP)
	_offer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_offer)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = UiCamp.PAID_LEFT_W
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 12)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_offer.add_child(left)
	# Oznaka „Special" M (design_handoff_ads_only · premium_tag.json) iznad „6 new flowers".
	var tag := SpecialTag.new()
	tag.name = "PremiumTag"
	tag.size_key = "M"
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(tag)
	_paid_count = Label.new()
	_paid_count.name = "PaidCount"
	UiCamp.style_label(_paid_count, UiCamp.PAID_COUNT_FONT, _ink)
	left.add_child(_paid_count)
	var row := HBoxContainer.new()
	row.name = "FlowerRow"
	row.add_theme_constant_override("separation", UiCamp.PAID_TILE_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_offer.add_child(row)
	for i in 6:
		var tile := _FlowerTile.new()
		tile.custom_minimum_size = Vector2(UiCamp.PAID_TILE, UiCamp.PAID_TILE)
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tile)
		_paid_tiles.append(tile)
	_price_face = _PriceFace.new()
	_price_face.name = "CoinPriceFace"
	_price_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_face.visible = false
	unlock_button.add_child(_price_face)
	_need_bubble = NeedCoinsBubble.new()
	# Kartica je PanelContainer — bez top_level bi je raširio preko cijele kartice.
	_need_bubble.top_level = true
	add_child(_need_bubble)
	_dots = _Dots.new()
	_dots.name = "BuyingDots"
	_dots.custom_minimum_size = Vector2(78, 18)
	_dots.visible = false
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unlock_button.get_text_column().add_child(_dots)
	_toast_layer = _ToastLayer.new()
	_toast_layer.name = "CancelToast"
	_toast_layer.card = self
	_toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_layer)


## Cvijeće plaćene sezone: ★1 × 3, ★2 × 2, ★3 (redoslijed kita unutar rijetkosti).
func _paid_roster(def: SeasonDef) -> Array:
	var out: Array = []
	for r in [1, 2, 3]:
		for id in def.seed_type_ids:
			if GameState.get_seed_rarity(str(id)) == r:
				out.append([str(id), r])
	return out


func _set_dots(on: bool) -> void:
	if _dots == null:
		return
	_dots.visible = on
	unlock_button.get_title_label().visible = not on


## price | buying (čeka trgovinu) | burst (kupljeno, prsten pa Home); v1 coin tema još
## confirm (prvi tap čeka drugi) i short (fale coini).
func get_paid_button_state() -> String:
	if _unlocking:
		return "burst"
	if _buying:
		return "buying"
	if not MonetizationConfig.iap_enabled() and _paid:
		if _is_confirming():
			return "confirm"
		if int(GameState.wallet_coins) < _coin_price():
			return "short"
	return "price"


func get_paid_tiles() -> Array:
	return _paid_tiles


func is_cancel_toast_visible() -> bool:
	return Time.get_ticks_msec() < _toast_until


## Tekst pilule dok se vidi („Purchase cancelled" ili v1 „Need N more coins"), inače "".
func get_toast_text() -> String:
	return _toast_text if is_cancel_toast_visible() else ""


## Plaćena sezona: ime + zlatno dugme s cijenom; u redu ispod potpisni ★3 cvijet sezone,
## „Premium season" i koliko novih cvjetova donosi. Nema coina ni ★3 — samo cijena.
func _show_paid(def: SeasonDef) -> void:
	for c in _bar_checks:
		c.visible = false
	if _ready_dot != null and _ready_dot.visible:
		_ready_dot.set_on(false)
	_set_free_layout(false)
	_apply_card_look(def)
	title_label.text = def.display_name
	var flower_type := GameState.star3_type_id_for_season(def.id)
	flower_art.set_art(false, flower_type, 3)
	_fit_flower_name(UiCamp.S_PREMIUM_SEASON)
	t3_label.text = UiCamp.S_PREMIUM_FLOWERS % def.seed_type_ids.size()
	_paid_count.text = UiCamp.S_PREMIUM_FLOWERS % def.seed_type_ids.size()
	_paid_count.add_theme_color_override("font_color", _ink)
	var roster := _paid_roster(def)
	for i in _paid_tiles.size():
		var f: Array = roster[i] if i < roster.size() else ["", 1]
		_paid_tiles[i].set_flower(str(f[0]), int(f[1]))
		_paid_tiles[i].visible = i < roster.size()
	if not MonetizationConfig.iap_enabled():
		_show_paid_coins()
		return
	_use_price_face(false)
	var price := IAPManager.get_price_label(def.iap_product_id)
	unlock_button.set_styles(UiCamp.paid_button_style(_buying), UiCamp.paid_button_style(true))
	unlock_button.set_text(price)
	unlock_button.set_ink(UiCamp.INK)
	unlock_button.set_icon(null, UiCamp.UNLOCK_LOCK_ICON)
	_set_dots(_buying)
	unlock_button.disabled = _buying
	unlock_button.mouse_filter = Control.MOUSE_FILTER_IGNORE if _buying else Control.MOUSE_FILTER_STOP


## v1 bez kupovina pravim novcem: coin cijena teme kao u Shopu i na Homeu (UiCoinPrice S) —
## zlatna kad je coina dovoljno, krem i spuštena kad fali, tamna sa SVG kvačicom i trakom 3 s
## dok prvi tap čeka drugi; burst = mint „✓ Yours".
func _show_paid_coins() -> void:
	_use_price_face(true)
	var state := get_paid_button_state()
	var face := UiCoinPrice.BUY
	match state:
		"confirm":
			face = UiCoinPrice.CONFIRM
		"short":
			face = UiCoinPrice.SHORT
		"buying", "burst":
			face = UiCoinPrice.BUYING
	var label := UiShopV2.S_YOURS if face == UiCoinPrice.BUYING else get_price_text()
	_price_face.set_face(face, label)
	_set_dots(false)
	unlock_button.disabled = _buying
	unlock_button.mouse_filter = Control.MOUSE_FILTER_IGNORE if _buying else Control.MOUSE_FILTER_STOP


## Dugme crta UiCoinPrice (coin tema) ili CampButton sam (besplatna sezona, IAP €).
func _use_price_face(on: bool) -> void:
	if _price_face == null:
		return
	if on:
		var clear := UiStage.box(Color.TRANSPARENT, 0)
		unlock_button.set_styles(clear, clear)
		unlock_button.set_text("")
		unlock_button.set_icon(null, UiCamp.UNLOCK_LOCK_ICON)
		_price_face.position = Vector2.ZERO
		_price_face.size = UiCoinPrice.footprint(UiCoinPrice.S)
	_price_face.visible = on


## Cijena na dugmetu („10,000"; € u IAP režimu).
func get_price_text() -> String:
	var def: SeasonDef = GameState.get_season_def(_season_id) if not _season_id.is_empty() else null
	if def == null:
		return ""
	if MonetizationConfig.iap_enabled():
		return IAPManager.get_price_label(def.iap_product_id)
	return UiCoinPrice.price_text(_coin_price())


## „Need N more coins" ispod dugmeta (iznad nema mjesta), 1,6 s.
func _show_need(price: int) -> void:
	if _need_bubble == null:
		return
	var face := Rect2(unlock_button.get_global_rect().position, UiCoinPrice.button_size(UiCoinPrice.S))
	_need_bubble.show_need(UiShopV2.need_coins_text(price), face, true)


func get_need_text() -> String:
	return _need_bubble.get_text() if _need_bubble != null else ""


func _coin_price() -> int:
	var def: SeasonDef = GameState.get_season_def(_season_id) if not _season_id.is_empty() else null
	return IAPManager.get_coin_price(def.iap_product_id) if def != null else 0


func _is_confirming() -> bool:
	return Time.get_ticks_msec() < _confirm_until


## 42, pa 38, pa 34. Ime se nikad ne reže.
func _fit_flower_name(text: String) -> void:
	flower_name.text = text
	for px in [UiCamp.FONT_SEASON_FLOWER, 38, 34]:
		UiCamp.style_label(flower_name, px, _ink)
		var width := UiCamp.tight_font(px).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if width <= float(UiCamp.SEASON_NAME_W) or px == 34:
			return


func navigate_to_lock() -> void:
	_confirm_until = 0
	if _paid:
		_go_home_paid(_season_id)
		return
	_go_home(GameState.next_locked_free_id())


func _gui_input(event: InputEvent) -> void:
	if _unlocking:
		accept_event()
		return
	var down := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		down = mb.pressed
	elif event is InputEventScreenTouch:
		down = (event as InputEventScreenTouch).pressed
	else:
		return
	accept_event()
	if down:
		_pressing_card = true
	elif _pressing_card:
		_pressing_card = false
		navigate_to_lock()


func _on_unlock_clicked() -> void:
	if _unlocking:
		return
	if _paid:
		_buy_paid()
		return
	var id := GameState.next_locked_free_id()
	if id.is_empty():
		return
	if not GameState.can_unlock_free(id):
		_go_home(id)
		return
	var def: SeasonDef = GameState.get_season_def(id)
	if def == null or not GameState.unlock_free(id):
		refresh()
		return
	_unlocking = true
	_state = UiCamp.SEASON_UNLOCKING
	Sfx.play("unlock")
	Sfx.haptic(40)
	_show(def, def.coins_cost, def.t3_flowers_required)
	unlock_button.disabled = true
	unlock_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh_top_bar()
	if not is_inside_tree():
		_finish_unlock(id)
		return
	_play_unlock_burst(id)


## Prsten (burst) koji se širi, kratka pauza, pa Home. Reduce motion (audit b24): bez prstena —
## ista pauza („Unlocked" / „✓ Yours" se vidi), pa Home.
func _play_unlock_burst(season_id: String) -> void:
	var tw := create_tween()
	if UiMotion.fx():
		_burst = 0.0
		tw.tween_method(_set_burst, 0.0, 1.0, UiCamp.T_UNLOCK_BURST) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_interval(UiCamp.T_UNLOCK_BURST)
	tw.tween_interval(UiCamp.T_UNLOCK_LINGER)
	tw.tween_callback(_finish_unlock.bind(season_id))


func _set_burst(value: float) -> void:
	_burst = value
	queue_redraw()


func _finish_unlock(season_id: String) -> void:
	_unlocking = false
	_burst = -1.0
	queue_redraw()
	var def: SeasonDef = GameState.get_season_def(season_id)
	if def != null and def.is_paid():
		_go_home_paid(season_id)
	else:
		_go_home(season_id)
	_refresh_home_after_unlock()
	refresh()


# --- plaćena sezona --------------------------------------------------------------

func _buy_paid() -> void:
	var def: SeasonDef = GameState.get_season_def(_season_id)
	if def == null or def.iap_product_id.is_empty() or _buying or IAPManager.is_busy():
		return
	if GameState.is_season_playable(def.id):
		refresh()
		return
	if not MonetizationConfig.iap_enabled():
		_buy_paid_coins(def)
		return
	_buying = true
	_set_toast(false)
	_show_paid(def)
	IAPManager.purchase(def.iap_product_id)


## v1: dva tapa kao u Shopu — prvi „✓ N" (3 s), drugi IAPManager.buy_with_coins (isti grant);
## uspjeh ide kroz _on_purchase_completed (burst + Home). Bez coina: oblačić koliko fali.
func _buy_paid_coins(def: SeasonDef) -> void:
	var price := _coin_price()
	if int(GameState.wallet_coins) < price:
		_confirm_until = 0
		Sfx.play("ui_denied")
		if is_inside_tree():
			get_tree().call_group("meta_hub", "pulse_coin_chip")
		_show_paid(def)
		if _price_face != null:
			_price_face.shake()
		_show_need(price)
		return
	if not _is_confirming():
		_confirm_until = Time.get_ticks_msec() + int(UiShopV2.T_CONFIRM_TIMEOUT * 1000.0)
		Sfx.play("ui_tap")
		_show_paid(def)
		if is_inside_tree():
			get_tree().create_timer(UiShopV2.T_CONFIRM_TIMEOUT + 0.05).timeout.connect(_on_confirm_timeout)
		return
	_confirm_until = 0
	_buying = true
	_set_toast(false)
	_show_paid(def)
	IAPManager.buy_with_coins(def.iap_product_id)


func _on_confirm_timeout() -> void:
	if _is_confirming() or _buying or _unlocking:
		return
	refresh()


func _on_purchase_completed(sku: String) -> void:
	if not _buying:
		return
	var def: SeasonDef = GameState.get_season_def(_season_id)
	if def == null or def.iap_product_id != sku:
		return
	_buying = false
	if not GameState.is_season_playable(def.id):
		refresh()
		return
	# Isti trenutak kao besplatna: zvuk, burst, pa Home na kupljenu sezonu.
	_unlocking = true
	_state = UiCamp.SEASON_UNLOCKING
	Sfx.play("unlock")
	Sfx.haptic(40)
	if MonetizationConfig.iap_enabled():
		var busy := UiCamp.paid_button_style(true)
		unlock_button.set_styles(busy, busy)
		_set_dots(false)
		unlock_button.set_icon(null, UiCamp.UNLOCK_LOCK_ICON)
		unlock_button.set_ink(UiCamp.INK)
		unlock_button.set_text(UiCamp.unlock_button_text(_state))
	else:
		_show_paid_coins()
	unlock_button.disabled = true
	unlock_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh_top_bar()
	if not is_inside_tree():
		_finish_unlock(def.id)
		return
	_play_unlock_burst(def.id)


func _on_purchase_failed(sku: String, reason: String) -> void:
	if not _buying:
		return
	_buying = false
	refresh()
	if not MonetizationConfig.iap_enabled():
		# Coin kupovina: nikad „Purchase cancelled" — samo kad fale coini, koliko fali.
		if reason == "need_coins":
			_show_need(IAPManager.get_coin_price(sku))
		return
	# failed: kratka pilula preko reda cvjetova, pa nazad na cijenu (camp_paid_card.json).
	_flash_toast(UiCamp.S_PURCHASE_CANCELLED)


func _flash_toast(text: String) -> void:
	_set_toast(true, text)
	if is_inside_tree():
		get_tree().create_timer(UiCamp.PAID_TOAST_LIFE).timeout.connect(_toast_layer.queue_redraw)


func _set_toast(on: bool, text: String = UiCamp.S_PURCHASE_CANCELLED) -> void:
	_toast_until = Time.get_ticks_msec() + int(UiCamp.PAID_TOAST_LIFE * 1000.0) if on else 0
	if on:
		_toast_text = text
	if _toast_layer != null:
		_toast_layer.queue_redraw()


func _go_home_paid(season_id: String) -> void:
	if season_id.is_empty():
		return
	GameState.set_paid_strip_focus(season_id)
	GameState.set_home_band("paid")
	_close_home_field()
	GameState.go_to_meta_page(MetaHubPages.MAIN)


func _draw() -> void:
	if has_kit():
		_draw_kit()
	var motif := motif_rect()
	if motif.size.x > 0.0:
		ThemeMotif.draw_badge(self, motif, _season_id)
	if _burst < 0.0:
		return
	var radius := lerpf(0.2, 1.0, _burst) * UiCamp.BURST_SIZE * 0.5
	var color := UiCamp.BURST
	color.a *= 1.0 - _burst
	draw_arc(size * 0.5, radius, 0.0, TAU, 64, color, UiCamp.BURST_BORDER, true)


## Medaljon motiva (lokalno): odmah iza teksta imena, okomito na sredini imena; prazno za besplatnu
## sezonu i kad iza (skraćenog) imena nema mjesta prije cijene.
func motif_rect() -> Rect2:
	if not _paid or not ThemeMotif.has_motif(_season_id) or title_label == null:
		return Rect2()
	var d := ThemeMotif.CAMP_D
	var font := title_label.get_theme_font("font")
	var fs := title_label.get_theme_font_size("font_size")
	var tw := font.get_string_size(title_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if font != null else 0.0
	var to_card := get_global_transform().affine_inverse() * title_label.get_global_transform()
	var tr := Rect2(to_card.origin, title_label.size)
	var x := tr.position.x + minf(tw, tr.size.x) + MOTIF_GAP
	if x + d > tr.end.x:
		return Rect2()
	return Rect2(Vector2(x, tr.get_center().y - d * 0.5), Vector2(d, d))


## Sjena (sjena minus tijelo, ne ide ispod providnog ruba) → recept unutar ruba →
## maske uglova u boji stranice → rub 3. Panel ne crta ništa (season_card_kit_style).
func _draw_kit() -> void:
	var full := Rect2(Vector2.ZERO, size)
	var radius := float(UiPalette.CORNER_RADIUS_CTA)
	var border := 3.0
	var shadow := SeasonBackdrop.round_rect_points(Rect2(Vector2(0.0, UiSeasons.CAMP_SHADOW_Y), size), radius)
	for poly in Geometry2D.clip_polygons(shadow, SeasonBackdrop.round_rect_points(full, radius)):
		if poly.size() >= 3:
			draw_colored_polygon(poly, UiSeasons.CAMP_SHADOW)
	var inner := full.grow(-border)
	SeasonBackdrop.draw(self, _scene, inner)
	SeasonBackdrop.draw_corner_masks(self, inner, radius - border, UiCamp.PAGE_BG)
	var edge := StyleBoxFlat.new()
	edge.draw_center = false
	edge.set_border_width_all(int(border))
	edge.border_color = UiCamp.INK
	edge.set_corner_radius_all(int(radius))
	edge.anti_aliasing = true
	draw_style_box(edge, full)


func _go_home(season_id: String) -> void:
	if season_id.is_empty():
		return
	GameState.set_free_strip_focus(season_id)
	GameState.set_home_band("free")
	_close_home_field()
	GameState.go_to_meta_page(MetaHubPages.MAIN)


func _refresh_top_bar() -> void:
	if not is_inside_tree():
		return
	get_tree().call_group("meta_hub", "refresh_top_bar")


func _home_page() -> Node:
	if not is_inside_tree():
		return null
	for hub in get_tree().get_nodes_in_group("meta_hub"):
		var swipe: Node = hub.get_node_or_null("RootVBox/SwipePager")
		if swipe == null or not swipe.has_method("get_pages_host"):
			continue
		var host: Node = swipe.call("get_pages_host")
		if host != null:
			return host.get_node_or_null("Page_%d" % MetaHubPages.MAIN)
	return null


func _close_home_field() -> void:
	GameState.close_home_season_field()
	var home := _home_page()
	if home == null:
		return
	var stage: Node = home.get_node_or_null("%SeasonStage")
	if stage != null and stage.has_method("close_season_field"):
		stage.call("close_season_field")


func _refresh_home_after_unlock() -> void:
	_refresh_top_bar()
	var home := _home_page()
	if home != null and home.has_method("refresh_for_meta_hub"):
		home.call("refresh_for_meta_hub")


func _ignore_tree(n: Control) -> void:
	if n == null:
		return
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in n.get_children():
		if child is Control:
			_ignore_tree(child as Control)
