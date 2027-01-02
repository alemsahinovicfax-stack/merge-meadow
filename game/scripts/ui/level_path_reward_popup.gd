class_name LevelPathRewardPopup
extends Control

## Popup nagrade puta (design_handoff_level_path · RewardPopup): GiftModal sistema popupa —
## zlatna pločica „Level N reward!", otvoren sanduk na ravnim zrakama, iznad njega lebdi ★3
## cvijet sezone; ime cvijeta, 2 RewardChipa i Claim. Na Claim modal nestane (0,16 s), a 3
## cvijeta i 4 coina (nagrada 20: 5 + 5 i 6 konfeta) lete kvadratnom Bézier krivom do
## FlowerChipa i CoinChipa u headeru. Svaki dolazak doda svoj dio iznosa i trzne chip.
## Budžet: 16 sprite-ova / 1,0 s (nagrada 20: 24 / 1,18 s). Scrim pokriva samo stranicu,
## pa se let u header vidi.
## Build 24 (J2, iza prekidača chest_double): ispod Claim sekundarno dugme „×2 coins" s video
## oznakom (mirnije od Claim). Dok reklama traje, Claim čeka (nagrada se ne smije izgubiti); kad je
## odgledana, broj coina na čipu se precrta i udvostruči (cvijeće isto), pa ide isti let. Reklama
## nije stigla → „No ad · Retry", Claim radi kao prije.

signal claimed(n: int)
signal finished(n: int)

const HERO_H := 360.0
const HERO_H_BIG := 430.0
const BURST := 320.0
const BURST_DEG_S := 14.0
const CHEST_K := 1.12
const CHEST_K_BIG := 1.42
const FLOWER := 128.0
const FLOWER_BIG := 150.0
const FLOAT_PX := 8.0
const FLY_SEC := 0.36
const FLY_SEC_BIG := 0.4
const STAGGER := 0.05
const STAGGER_BIG := 0.04
const CTRL_UP := 120.0
const CTRL_UP_BIG := 180.0
const FLY_END_SCALE := 0.7
const FLYER := 72.0
const PUNCH_SEC := 0.12
## Smeđa tinta natpisa tiera „T3" (neutralna — nije boja rariteta).
const STAR_INK := Color("7a4a28")
const TIER_TEXT := "T3"
## Mete leta u koordinatama artboarda (header) kad hub ne postoji (testovi).
const FALLBACK_TARGETS := {"coin": Vector2(66, 70), "flower": Vector2(690, 70)}
## Poslije reklame: dupli broj na čipu se vidi ovoliko prije leta (Reduce motion: kraće).
const DOUBLE_HOLD_SEC := 0.55
const DOUBLE_HOLD_SEC_CALM := 0.25

var season_id: String = ""
var n: int = 0
var big: bool = false
var flower_type: String = ""

var modal: PopupModal
var _hero: _Hero
var _tray: RewardTray
var _button: PopupButton
## Build 24 (J2): „×2 coins" — stanje "" (nema dugmeta) · ready · loading · none · done.
var _double: PopupButton
var double_state: String = ""
var _line: _Line
var _fly_layer: Control
var _busy: bool = false
var _flying: int = 0
var _got: Dictionary = {}
var _shown := {"coins": 0, "flowers": 0}


func _init() -> void:
	name = "LevelRewardPopup"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal = PopupModal.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.z_index = 40
	add_child(modal)
	modal.setup("", "reward")
	_button = PopupButton.new()
	_button.name = "ClaimButton"
	_button.clicked.connect(claim)
	_double = PopupButton.new()
	_double.name = "DoubleButton"
	_double.clicked.connect(_on_double_pressed)
	_fly_layer = Control.new()
	_fly_layer.name = "RewardFly"
	_fly_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fly_layer.z_as_relative = false
	_fly_layer.z_index = 120
	add_child(_fly_layer)


func is_busy() -> bool:
	return _busy


func is_open() -> bool:
	return modal.visible


func open_for(p_season_id: String, p_n: int) -> void:
	if _busy:
		return
	season_id = p_season_id
	n = p_n
	big = p_n == LevelPathDomain.LEVELS
	flower_type = GameState.level_path_domain.reward_flower(season_id, n)
	_busy = true
	var r: Array = LevelPathDomain.REWARDS[n]
	modal.set_title(LevelPathKit.S_TITLE % n, "reward")
	if _button.get_parent() != null:
		_button.get_parent().remove_child(_button)
	modal.clear_content()
	_hero = _Hero.new()
	_hero.setup(flower_type, big)
	modal.content.add_child(PopupModal.centered(_hero))
	_line = _Line.new()
	_line.text = GameState.get_seed_display_name(flower_type) if not flower_type.is_empty() else ""
	# FIX-TEL-8d: nagrada je uvijek T3 cvijet — tier tekstom; raritet nosi boja diska na čipu.
	_line.tier = TIER_TEXT if not flower_type.is_empty() else ""
	modal.content.add_child(PopupModal.centered(_line))
	var chips: Array = []
	if not flower_type.is_empty():
		chips.append(RewardChip.new().setup("flower", flower_type, int(r[0])))
	chips.append(RewardChip.new().setup("coin", "", int(r[1])))
	_tray = RewardTray.new().setup(880.0, chips)
	_tray.name = "RewardTray"
	modal.content.add_child(PopupModal.centered(_tray))
	_button.configure("primary", LevelPathKit.S_CLAIM)
	modal.content.add_child(_button)
	if _double.get_parent() != null:
		_double.get_parent().remove_child(_double)
	double_state = ""
	if GameState.chest_double_shown(n) and int(r[1]) > 0:
		_connect_ads()
		AdManager.ensure_ready()
		double_state = "ready" if AdManager.can_request_rewarded() else "none"
		modal.content.add_child(_double)
		_apply_double()
		GameState.note_ad_offer(MonetizationConfig.PLACEMENT_CHEST_DOUBLE)
	modal.open(true)
	_tray.reveal()
	if big and UiMotion.fx():
		_hero.confetti()


func title_text() -> String:
	return modal.title


## Red ispod junaka („Ime T3") — za testove.
func line_text() -> String:
	if _line == null:
		return ""
	return ("%s %s" % [_line.text, _line.tier]).strip_edges()


## Claim (dugme i smoke testovi): nagrada se upiše odmah, brojači u headeru rastu po dolasku.
## `doubled` = poslije odgledane reklame „×2 coins" (samo iz _on_rewarded_completed).
func claim(doubled: bool = false) -> void:
	if not modal.visible or _flying > 0 or not _got.is_empty():
		return
	# Reklama „×2" upravo traje — Claim čeka njen ishod (inače bi odgledana reklama ostala bez nagrade).
	if double_state == "loading":
		return
	if _take(doubled):
		_present()


## Review N-13: upiše nagradu (GameState + save) i pripremi header za let; false = nema šta uzeti
## (modal se zatvori). Odvojeno od prikaza: ×2 se upiše odmah poslije reklame, a prikaz čeka hold.
func _take(doubled: bool) -> bool:
	var coins_before := int(GameState.wallet_coins)
	var flowers_before := int(GameState.get_garden_crystal_total())
	var got := GameState.claim_level_reward(season_id, n, doubled)
	if got.is_empty():
		modal.close(true)
		_busy = false
		return false
	_got = got
	_shown = {"coins": coins_before, "flowers": flowers_before}
	_hub_call("preview_top_counts", [coins_before, flowers_before])
	claimed.emit(n)
	return true


## Zvuk, zatvaranje modala i let nagrade u header (poslije _take).
func _present() -> void:
	Sfx.play("gift")
	Sfx.haptic(30)
	_note_review_moment()
	var starts := _chip_starts()
	modal.close(true)
	var t := create_tween()
	t.tween_interval(UiPopups.ANIM.modal_out)
	t.tween_callback(_launch.bind(starts))


## Build 23 K1: preuzeta nagrada je lijep trenutak za Googleov prozor za ocjenu (kamen 25 =
## pređena sezona). InAppReview sam provjeri pravila i sačeka da coini slete u header.
func _note_review_moment() -> void:
	var review := get_node_or_null("/root/InAppReview")
	if review != null:
		review.call("note_moment", "season" if n >= LevelPathDomain.LEVELS else "reward")


# --- Build 24 (J2): „×2 coins" ---------------------------------------------------------

func double_button() -> PopupButton:
	return _double


func claim_button() -> PopupButton:
	return _button


func _connect_ads() -> void:
	if AdManager.rewarded_completed.is_connected(_on_rewarded_completed):
		return
	AdManager.rewarded_completed.connect(_on_rewarded_completed)
	AdManager.rewarded_failed.connect(_on_rewarded_failed)
	AdManager.rewarded_ready.connect(_on_rewarded_ready)


func _exit_tree() -> void:
	if AdManager.rewarded_completed.is_connected(_on_rewarded_completed):
		AdManager.rewarded_completed.disconnect(_on_rewarded_completed)
		AdManager.rewarded_failed.disconnect(_on_rewarded_failed)
		AdManager.rewarded_ready.disconnect(_on_rewarded_ready)


## Dugme po stanju; dok reklama traje, Claim je prigušen.
func _apply_double() -> void:
	match double_state:
		"loading":
			_double.configure("loading", LevelPathKit.S_CHEST_DOUBLE, true)
		"none":
			_double.configure("secondary", UiPopups.S_AD_RETRY, true)
		"done":
			_double.configure("done", LevelPathKit.S_CHEST_DOUBLE, true)
		_:
			_double.configure("secondary", LevelPathKit.S_CHEST_DOUBLE, true)
	_button.configure("disabled" if double_state in ["loading", "done"] else "primary", LevelPathKit.S_CLAIM)


func _on_double_pressed() -> void:
	if not double_state in ["ready", "none"] or not modal.visible or not _got.is_empty():
		return
	double_state = "loading"
	_apply_double()
	# N-13: stranica Level Patha van ekrana (drugi tab huba) ili zatvorena dok se reklama učitava →
	# reklama se otkaže i ne iskače na drugoj stranici.
	AdManager.request_rewarded(MonetizationConfig.PLACEMENT_CHEST_DOUBLE, self)


func _on_rewarded_completed(placement: String) -> void:
	if placement != MonetizationConfig.PLACEMENT_CHEST_DOUBLE or double_state != "loading":
		return
	if not modal.visible or not _got.is_empty():
		double_state = ""
		return
	double_state = "done"
	_apply_double()
	_show_doubled_chip()
	Sfx.play("loot_double")
	Sfx.haptic(30)
	# N-13: ×2 se upiše ODMAH — hold je samo prikaz. Tween stoji dok je stranica van ekrana
	# (PROCESS_MODE_DISABLED), a ubijena aplikacija u tom prozoru ne smije progutati odgledanu reklamu.
	if not _take(true):
		double_state = ""
		return
	var hold := DOUBLE_HOLD_SEC if UiMotion.fx() else DOUBLE_HOLD_SEC_CALM
	var t := create_tween()
	t.tween_interval(hold)
	t.tween_callback(func() -> void:
		double_state = ""
		_present()
	)


func _on_rewarded_failed(placement: String, reason: String) -> void:
	if placement != MonetizationConfig.PLACEMENT_CHEST_DOUBLE or double_state != "loading":
		return
	# Dupli tap: reklama ovog dugmeta i dalje traje — ne pokazuj „No ad".
	if reason == "busy" and AdManager.busy_placement() == placement:
		return
	# N-13: igrač je otišao dok se reklama učitavala — nije „No ad"; ponuda ostaje kad se vrati.
	if reason == "cancelled":
		double_state = "ready" if AdManager.can_request_rewarded() else "none"
		_apply_double()
		return
	double_state = "none"
	_apply_double()


## Reklama stigla unaprijed: „No ad · Retry" → „×2 coins".
func _on_rewarded_ready() -> void:
	if double_state == "none":
		double_state = "ready"
		_apply_double()


## Coin čip: stari broj precrtan, novi dupli i zlatni „×2" (kao plijen); cvijeće isto.
func _show_doubled_chip() -> void:
	if _tray == null:
		return
	var r: Array = LevelPathDomain.REWARDS[n]
	var chips: Array = []
	if not flower_type.is_empty():
		chips.append(RewardChip.new().setup("flower", flower_type, int(r[0])))
	chips.append(RewardChip.new().setup("coin", "", int(r[1]) * 2, int(r[1]), true))
	_tray.setup(880.0, chips)


## Broj coina na coin čipu (za testove).
func shown_coins() -> int:
	if _tray == null:
		return 0
	for chip in _tray.chips:
		if chip.kind == "coin":
			return chip.count
	return 0


func _chip_starts() -> Dictionary:
	var mid := Vector2(LevelPathKit.W * 0.5, 900.0)
	var out := {"flower": mid, "coin": mid}
	if _tray == null:
		return out
	var inv := _fly_layer.get_global_transform_with_canvas().affine_inverse()
	for chip in _tray.chips:
		var art := Vector2(RewardChip.PAD_L + UiPopups.CHIP_ART * 0.5, UiPopups.CHIP_H * 0.5)
		out["coin" if chip.kind == "coin" else "flower"] = inv * (chip.get_global_transform_with_canvas() * art)
	return out


func _launch(starts: Dictionary) -> void:
	# FIX-TEL-6b: Reduce motion — po jedan let cvijeta i coina (iznos isti).
	var fl_n := UiMotion.count(5 if big else 3)
	var co_n := UiMotion.count(5 if big else 4)
	var flowers := int(_got.get("flowers", 0))
	var coins := int(_got.get("coins", 0))
	var order: Array = []
	var fi := 0
	var ci := 0
	while fi < (fl_n if flowers > 0 else 0) or ci < co_n:
		if fi < fl_n and flowers > 0:
			order.append(["flower", _part(flowers, fl_n, fi)])
			fi += 1
		if ci < co_n:
			order.append(["coin", _part(coins, co_n, ci)])
			ci += 1
	var sec := FLY_SEC_BIG if big else FLY_SEC
	var stagger := STAGGER_BIG if big else STAGGER
	var up := CTRL_UP_BIG if big else CTRL_UP
	if order.is_empty():
		_finish()
		return
	for i in order.size():
		var kind := str(order[i][0])
		var amount := int(order[i][1])
		var from: Vector2 = starts[kind]
		var to := _target(kind)
		var f := _Flyer.new()
		f.kind = kind
		f.type_id = flower_type
		f.size = Vector2.ONE * FLYER
		f.pivot_offset = f.size * 0.5
		f.position = from - f.size * 0.5
		f.visible = false
		_fly_layer.add_child(f)
		_flying += 1
		var ctrl := (from + to) * 0.5 - Vector2(0.0, up)
		var t := f.create_tween()
		t.tween_interval(stagger * float(i))
		t.tween_callback(f.show)
		t.tween_method(func(u: float) -> void:
			var e := _io2(u)
			var p := from.lerp(ctrl, e).lerp(ctrl.lerp(to, e), e)
			f.position = p - f.size * 0.5
			f.scale = Vector2.ONE * lerpf(1.0, FLY_END_SCALE, e)
		, 0.0, 1.0, sec)
		t.tween_callback(_arrive.bind(f, kind, amount))


static func _part(total: int, count: int, i: int) -> int:
	var base := total / count
	return base + (total - base * count if i == count - 1 else 0)


func _arrive(f: Control, kind: String, amount: int) -> void:
	f.queue_free()
	_flying -= 1
	if kind == "coin":
		_shown["coins"] = int(_shown["coins"]) + amount
		Sfx.play("coin")
	else:
		_shown["flowers"] = int(_shown["flowers"]) + amount
		Sfx.play("crystal_fly")
	_hub_call("preview_top_counts", [int(_shown["coins"]), int(_shown["flowers"])])
	_hub_call("bump_top_chip", [kind])
	if _flying <= 0:
		_finish()


func _finish() -> void:
	_hub_call("refresh_top_bar", [])
	_got = {}
	_busy = false
	finished.emit(n)


## Centar chipa u headeru (koordinate sloja leta).
func _target(kind: String) -> Vector2:
	var hub := _hub()
	if hub != null and hub.has_method("top_chip_center"):
		var g: Variant = hub.call("top_chip_center", kind)
		if g is Vector2:
			return _fly_layer.get_global_transform_with_canvas().affine_inverse() * (g as Vector2)
	var art: Vector2 = FALLBACK_TARGETS[kind]
	return _fly_layer.get_global_transform_with_canvas().affine_inverse() * art


func _hub() -> Node:
	if not is_inside_tree():
		return null
	var hubs := get_tree().get_nodes_in_group("meta_hub")
	return hubs[0] if not hubs.is_empty() else null


func _hub_call(method: String, args: Array) -> void:
	var hub := _hub()
	if hub != null and hub.has_method(method):
		hub.callv(method, args)


static func _io2(t: float) -> float:
	return 2.0 * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 2.0) * 0.5


## Junak: ravne zrake (rotacija 14°/s), otvoren sanduk, ★3 cvijet lebdi ±8 px; nagrada 20 =
## veći sanduk + 6 konfeta iz sanduka.
class _Hero extends Control:
	var flower_type: String = ""
	var big: bool = false
	var burst: TextureRect
	var chest: TextureRect
	var flower: _FlowerArt
	var _t: float = 0.0
	var _flower_y: float = 0.0

	func setup(p_type: String, p_big: bool) -> void:
		flower_type = p_type
		big = p_big
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := LevelPathRewardPopup.HERO_H_BIG if big else LevelPathRewardPopup.HERO_H
		custom_minimum_size = Vector2(888.0, h)
		size = custom_minimum_size
		var bs := LevelPathRewardPopup.BURST * (1.12 if big else 1.0)
		burst = LevelPathView._tex_rect("Burst")
		burst.texture = LevelPathKit.fx_tex("reward_burst")
		burst.size = Vector2.ONE * bs
		burst.position = Vector2(444.0 - bs * 0.5, h * 0.56 - bs * 0.5)
		burst.pivot_offset = burst.size * 0.5
		add_child(burst)
		var k := LevelPathRewardPopup.CHEST_K_BIG if big else LevelPathRewardPopup.CHEST_K
		chest = LevelPathView._tex_rect("Chest")
		chest.texture = LevelPathKit.chest_tex("open", big)
		chest.size = LevelPathKit.CHEST_BOX * k
		chest.position = Vector2(444.0 - chest.size.x * 0.5, h - chest.size.y - 4.0)
		add_child(chest)
		flower = _FlowerArt.new()
		flower.type_id = flower_type
		var fs := LevelPathRewardPopup.FLOWER_BIG if big else LevelPathRewardPopup.FLOWER
		flower.size = Vector2.ONE * fs
		_flower_y = chest.position.y + 6.0 * k - fs
		flower.position = Vector2(444.0 - fs * 0.5, _flower_y)
		add_child(flower)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		burst.rotation = deg_to_rad(LevelPathRewardPopup.BURST_DEG_S) * _t
		flower.position.y = _flower_y + LevelPathRewardPopup.FLOAT_PX * sin(_t * TAU / 2.0)

	## 6 konfeta iz sanduka (peach / mint / lav), luk gore i pad, 0,9 s.
	func confetti() -> void:
		if UiPip.reduce_motion():
			return
		var ids := ["confetti_peach", "confetti_mint", "confetti_lav"]
		var origin := chest.position + Vector2(chest.size.x * 0.5, chest.size.y * 0.3)
		for i in 6:
			var c := Sprite2D.new()
			c.texture = LevelPathKit.fx_tex(ids[i % 3])
			c.position = origin
			add_child(c)
			var dir := Vector2(cos(deg_to_rad(-150.0 + 24.0 * i)), sin(deg_to_rad(-150.0 + 24.0 * i)))
			var t := c.create_tween().set_parallel()
			t.tween_property(c, "position", origin + dir * 220.0 + Vector2(0.0, 60.0), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(c, "rotation", deg_to_rad(240.0 * (1.0 if i % 2 == 0 else -1.0)), 0.9)
			t.tween_property(c, "modulate:a", 0.0, 0.3).set_delay(0.6)
			t.chain().tween_callback(c.queue_free)


class _FlowerArt extends Control:
	var type_id: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		UiPopups.draw_flower(self, size * 0.5, type_id, 3, size.x)


## Ime cvijeta + „T3" (tier tekstom, bez zvjezdice).
class _Line extends Control:
	var text: String = ""
	var tier: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(888.0, 52.0)

	func _draw() -> void:
		var w1 := UiPopups.text_w(900, 48, text)
		var w2 := UiPopups.text_w(900, 44, tier) if not tier.is_empty() else 0.0
		var gap := 14.0 if w2 > 0.0 else 0.0
		var x := (size.x - w1 - gap - w2) * 0.5
		UiPopups.draw_text(self, 900, 48, text, Vector2(x, 2.0), UiPopups.OUTLINE)
		if w2 > 0.0:
			UiPopups.draw_text(self, 900, 44, tier, Vector2(x + w1 + gap, 4.0), LevelPathRewardPopup.STAR_INK)


class _Flyer extends Control:
	var kind: String = "coin"
	var type_id: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if kind == "coin":
			UiPopups.draw_icon(self, UiPopups.icon("icon_coin"), size * 0.5, size.x * 0.8)
		else:
			UiPopups.draw_flower(self, size * 0.5, type_id, 3, size.x)
