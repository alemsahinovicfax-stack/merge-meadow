extends VBoxContainer

## Build 23 · G1 Daily Goals: sadržaj modala „Daily goals" (PopupModal u main_menu, ton reward).
##   [Added from yesterday: +N]   (samo jednom, kad se nepokupljeno samo dodalo na novi dan)
##   3 reda zadataka: disk s ikonom vrste · naslov + gdje · traka „p / t" · desno „+20" coin,
##                    dugme Claim (gotovo) ili mint kvačica (pokupljeno)
##   red bonusa:      sanduk · „All 3 goals" · „+40 coina + 3 sjemenke" · Claim / kvačica
##   „New goals tomorrow" (kad je sve pokupljeno — bez sata, Pillar 2) · Close
## Claim: zvuk seed_pick + gift, vibracija, red poskoči, coini (i sjemenke) se raspu do čipova u
## headeru — isti hubov ScatterBurst kao berba na polju i ★3 u Journalu (P11-A).
## Reduce motion: bez skoka (UiMotion.peak), rasipanje ga poštuje samo.
## Plan: docs/06-production/build-23/daily-goals.md. Bez class_name (preload).

signal close_requested
## slot 0–2 = zadatak, 3 = bonus; coins / seeds = šta je dodano.
signal claimed(slot: int, coins: int, seeds: int)

const DailyGoalsScript := preload("res://scripts/economy/daily_goals.gd")

const W := 888.0
const ROW_H := 168.0
const BONUS_H := 184.0
const ROW_GAP := 14
const DISC := 104.0
const DISC_ICON := 64.0
const PAD_X := 22.0
const TEXT_X := 148.0
const RIGHT_W := 236.0
const TITLE_PX := 40
const WHERE_PX := 30
const BAR_H := 28.0
const BAR_W := 330.0
const COUNT_PX := 30
const REWARD_PX := 44
const CHECK_DISC := 80.0
const CLAIM_W := 216.0
const BONUS_SLOT := 3

const S_TITLE := "Daily goals"
const S_CLAIM := "Claim"
const S_CLOSE := "Close"
const S_TOMORROW := "New goals tomorrow"
const S_BONUS := "All 3 goals"
const S_BONUS_SUB := "Bonus reward"
const S_CARRY := "Added from yesterday: +%d"

## Boja diska po vrsti (mjesto u danu se vidi po ikoni).
const KIND_DISC := {
	"runs": UiHomeField.PEACH,
	"levels": UiHomeField.PEACH,
	"endless": UiHomeField.LAVENDER,
	"run_coins": UiHomeField.COIN_GOLD,
	"run_seeds": UiHomeField.MINT,
	"harvest": UiHomeField.PINK,
	"merge": UiHomeField.MINT,
	"bloom": UiHomeField.PINK,
	"combo": UiHomeField.COIN_GOLD,
	"sell": UiHomeField.COIN_GOLD,
}

var _rows: Array[Control] = []
var _bonus: Control = null
var _carry: Control = null
var _tomorrow: Label = null
var _close: PopupButton = null


func _init() -> void:
	name = "DailyGoalsPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", UiPopups.MODAL_GAP)
	custom_minimum_size.x = W


## Naslov zadatka (EN). `t` = cilj.
static func goal_title(kind: String, t: int) -> String:
	match kind:
		"runs":
			return "Play %d runs" % t if t != 1 else "Play a run"
		"levels":
			return "Clear %d levels" % t if t != 1 else "Clear a level"
		"endless":
			return "Last 2 min"
		"run_coins":
			return "Collect %d coins" % t
		"run_seeds":
			return "Pick up %d seeds" % t
		"harvest":
			return "Pick %d blooms" % t if t != 1 else "Pick a bloom"
		"merge":
			return "Merge %d times" % t
		"bloom":
			return "Make %d flowers" % t if t != 1 else "Make a flower"
		"combo":
			return "Make a 5x combo"
		"sell":
			return "Sell %d flowers" % t
	return kind


## Gdje se zadatak radi (drugi red, sitnije).
static func goal_where(kind: String) -> String:
	match kind:
		"runs":
			return "Levels or Endless"
		"levels":
			return "Any season"
		"endless":
			return "In one Endless run"
		"run_coins", "run_seeds":
			return "In runs"
		"harvest":
			return "On your field"
		"merge", "bloom", "combo":
			return "In the Arena"
		"sell":
			return "In the Camp"
	return ""


static func kind_icon(kind: String) -> Texture2D:
	match kind:
		"runs", "levels", "endless":
			return _tex(RunProgressRail.FLAG_TEX)
		"run_coins", "sell":
			return UiPopups.icon("icon_coin")
		"run_seeds":
			return UiPopups.icon("icon_seed")
		"harvest", "bloom":
			return UiPopups.icon("icon_flower")
		"merge", "combo":
			return UiPopups.icon("tab_arena")
	return null


## Keš je obavezan: draw_texture_rect ne drži referencu na teksturu, pa bi se tekstura koju
## niko drugi ne drži oslobodila poslije _draw i crtala kao bijeli pravougaonik (greske-katalog).
static var _tex_cache: Dictionary = {}

static func _tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	_tex_cache[path] = tex
	return tex


## Sagradi redove za trenutno stanje (zove se pri svakom otvaranju i poslije claima).
func rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_rows.clear()
	GameState.ensure_daily_goals()
	var dg: Variant = GameState.daily_goals
	var carry: Dictionary = dg.take_carry()
	if int(carry.get("coins", 0)) > 0:
		_carry = _carry_note(int(carry.get("coins", 0)))
		add_child(_carry)
		GameState.save_player_save_soon()
	else:
		_carry = null
	var list := VBoxContainer.new()
	list.name = "GoalRows"
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", ROW_GAP)
	add_child(list)
	for i in DailyGoalsScript.SLOTS:
		var row := _GoalRow.new()
		row.name = "GoalRow%d" % i
		row.panel = self
		row.slot = i
		list.add_child(row)
		_rows.append(row)
	_bonus = _GoalRow.new()
	_bonus.name = "BonusRow"
	_bonus.set("panel", self)
	_bonus.set("slot", BONUS_SLOT)
	add_child(_bonus)
	_tomorrow = Label.new()
	_tomorrow.name = "TomorrowNote"
	_tomorrow.text = S_TOMORROW
	_tomorrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tomorrow.add_theme_font_override("font", UiPopups.font(800, 36))
	_tomorrow.add_theme_font_size_override("font_size", 36)
	_tomorrow.add_theme_color_override("font_color", UiPopups.INK_SOFT)
	add_child(_tomorrow)
	_close = PopupButton.new()
	_close.name = "GoalsCloseButton"
	_close.configure("secondary", S_CLOSE)
	_close.clicked.connect(func() -> void: close_requested.emit())
	add_child(_close)
	sync()


## Stanje redova bez ponovnog građenja (poslije claima, na otvaranju).
func sync() -> void:
	for r in _rows:
		r.call("sync")
	if _bonus != null:
		_bonus.call("sync")
	if _tomorrow != null:
		_tomorrow.visible = GameState.daily_goals.all_claimed()


func row(slot: int) -> Control:
	if slot == BONUS_SLOT:
		return _bonus
	return _rows[slot] if slot >= 0 and slot < _rows.size() else null


func claim_button(slot: int) -> PopupButton:
	var r := row(slot)
	return r.get("claim") as PopupButton if r != null else null


func close_button() -> PopupButton:
	return _close


func has_carry_note() -> bool:
	return _carry != null and is_instance_valid(_carry)


## Tekst svih redova (smoke test: odsječena slova, sadržaj).
func texts() -> PackedStringArray:
	var out: PackedStringArray = []
	for r in _rows:
		out.append(str(r.call("title_text")))
		out.append(str(r.call("where_text")))
	if _bonus != null:
		out.append(S_BONUS)
		out.append(S_BONUS_SUB)
	return out


func _carry_note(coins: int) -> Control:
	var row_box := HBoxContainer.new()
	row_box.name = "CarryNote"
	row_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row_box.add_theme_constant_override("separation", 14)
	row_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disc := PanelContainer.new()
	disc.custom_minimum_size = Vector2(64, 64)
	disc.add_theme_stylebox_override("panel", UiPopups._box(UiPopups.COIN_GOLD, 32, 3))
	var ico := TextureRect.new()
	ico.texture = UiPopups.icon("icon_coin")
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.custom_minimum_size = Vector2(44, 44)
	disc.add_child(ico)
	row_box.add_child(disc)
	var lab := Label.new()
	lab.name = "CarryText"
	lab.text = S_CARRY % coins
	lab.add_theme_font_override("font", UiPopups.font(900, 38))
	lab.add_theme_font_size_override("font_size", 38)
	lab.add_theme_color_override("font_color", UiPopups.OUTLINE)
	row_box.add_child(lab)
	return row_box


## Tap na Claim reda: GameState daje nagradu, pa zvuk, skok reda i rasipanje do headera.
func _on_claim(slot: int) -> void:
	var coins := 0
	var seeds := 0
	var seed_type := ""
	if slot == BONUS_SLOT:
		var res: Dictionary = GameState.claim_daily_goals_bonus()
		coins = int(res.get("coins", 0))
		seeds = int(res.get("seeds", 0))
		seed_type = str(res.get("type", ""))
	else:
		coins = GameState.claim_daily_goal(slot)
	if coins <= 0 and seeds <= 0:
		sync()
		return
	Sfx.play("seed_pick")
	Sfx.play("gift")
	Sfx.haptic(18)
	var r := row(slot)
	sync()
	if r == null:
		return
	r.pivot_offset = r.size * 0.5
	var peak := UiMotion.peak(1.05)
	if peak > 1.0:
		var tw := r.create_tween()
		tw.tween_property(r, "scale", Vector2.ONE * peak, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "scale", Vector2.ONE, 0.2).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)
	var at := r.get_global_transform_with_canvas() * Vector2(r.size.x - RIGHT_W * 0.5, r.size.y * 0.5)
	var hub := get_tree().get_first_node_in_group("meta_hub") if is_inside_tree() else null
	if hub != null and hub.has_method("show_harvest_from"):
		hub.call("show_harvest_from", at, coins, seed_type, seeds)
	elif is_inside_tree():
		JournalClaimFx.fly_coins(self, at, coins)
	claimed.emit(slot, coins, seeds)


## Jedan red: zadatak (slot 0–2) ili bonus (slot 3). Crta se sam; Claim je pravo dugme (PopupButton).
class _GoalRow extends Control:
	var panel: Variant = null
	var slot: int = 0
	var claim: PopupButton = null
	var _state: String = ""
	var _title: String = ""
	var _where: String = ""
	var _p: int = 0
	var _t: int = 1
	var _kind: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		var bonus := slot == BONUS_SLOT
		custom_minimum_size = Vector2(W, BONUS_H if bonus else ROW_H)
		claim = PopupButton.new()
		claim.name = "ClaimButton"
		claim.tap_sfx = ""
		claim.configure("primary", S_CLAIM)
		claim.custom_minimum_size.x = CLAIM_W
		claim.clicked.connect(func() -> void:
			if panel != null:
				panel.call("_on_claim", slot)
		)
		add_child(claim)
		resized.connect(_layout)
		sync()

	func _layout() -> void:
		if claim == null:
			return
		claim.size = Vector2(CLAIM_W, claim.height())
		claim.position = Vector2(size.x - PAD_X - CLAIM_W, (size.y - claim.height()) * 0.5 - 4.0)

	func title_text() -> String:
		return _title

	func where_text() -> String:
		return _where

	## "todo" / "ready" / "claimed".
	func state() -> String:
		return _state

	func sync() -> void:
		var dg: Variant = GameState.daily_goals
		if slot == BONUS_SLOT:
			_kind = "bonus"
			_title = S_BONUS
			_where = S_BONUS_SUB
			_p = int(dg.done_count())
			_t = DailyGoalsScript.SLOTS
			if bool(dg.bonus_claimed):
				_state = "claimed"
			elif bool(dg.can_claim_bonus()):
				_state = "ready"
			else:
				_state = "todo"
		else:
			var g: Dictionary = dg.goals[slot] if slot < (dg.goals as Array).size() else {}
			_kind = str(g.get("k", ""))
			_t = maxi(1, int(g.get("t", 1)))
			_p = clampi(int(g.get("p", 0)), 0, _t)
			# Statičke funkcije vanjske skripte preko instance: unutrašnja klasa ih ne vidi imenom.
			_title = str(panel.call("goal_title", _kind, _t)) if panel != null else _kind
			_where = str(panel.call("goal_where", _kind)) if panel != null else ""
			if bool(g.get("c", false)):
				_state = "claimed"
			elif _p >= _t:
				_state = "ready"
			else:
				_state = "todo"
		if claim != null:
			claim.visible = _state == "ready"
			_layout()
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var bonus := slot == BONUS_SLOT
		var fill := UiPopups.ROW_FILL
		var edge := UiPopups.TRAY_EDGE
		var border := 3
		if _state == "ready":
			fill = UiPopups.ACTIVE_RIM
			edge = UiPopups.OUTLINE
		elif _state == "claimed":
			fill = UiPopups.DISABLED
		if bonus and _state != "claimed":
			fill = UiPopups.ACTIVE_RIM
			edge = UiHomeField.COIN_GOLD_EDGE
			border = 4
		draw_style_box(UiPopups._box(fill, 32, border, edge), r)
		var cy := size.y * 0.5
		var disc_c := Vector2(PAD_X + DISC * 0.5, cy)
		if bonus:
			_draw_chest(disc_c)
		else:
			var col: Color = KIND_DISC.get(_kind, UiHomeField.MINT)
			if _state == "claimed":
				col = col.lerp(UiPopups.DISABLED, 0.5)
			draw_circle(disc_c, DISC * 0.5, UiPopups.OUTLINE)
			draw_circle(disc_c, DISC * 0.5 - 3.0, col)
			var tex: Texture2D = panel.call("kind_icon", _kind) if panel != null else null
			UiPopups.draw_icon(self, tex, disc_c, DISC_ICON)
		var ink := UiPopups.OUTLINE if _state != "claimed" else UiPopups.INK_SOFT
		UiPopups.draw_text(self, 900, TITLE_PX, _title, Vector2(TEXT_X, 22.0), ink)
		UiPopups.draw_text(self, 800, WHERE_PX, _where, Vector2(TEXT_X, 70.0), UiPopups.INK_SOFT)
		_draw_bar(Rect2(TEXT_X, size.y - 30.0 - BAR_H - (8.0 if bonus else 0.0), BAR_W, BAR_H))
		var right := Rect2(size.x - PAD_X - RIGHT_W, 0.0, RIGHT_W, size.y)
		if _state == "claimed":
			var c := right.get_center()
			draw_circle(c, CHECK_DISC * 0.5, UiPopups.OUTLINE)
			draw_circle(c, CHECK_DISC * 0.5 - 3.0, UiPopups.MINT)
			UiPopups.draw_icon(self, UiPopups.icon("check_ink"), c, CHECK_DISC * 0.55)
		elif _state == "todo":
			_draw_reward(right)

	## Traka napretka (mint) + „p / t" desno od nje.
	func _draw_bar(bar: Rect2) -> void:
		draw_style_box(UiPopups._box(UiPopups.SEGMENT_EMPTY, int(BAR_H * 0.5)), bar)
		var k := clampf(float(_p) / float(maxi(1, _t)), 0.0, 1.0)
		if k > 0.0:
			var fw := maxf(BAR_H, bar.size.x * k)
			draw_style_box(UiPopups._box(UiPopups.MINT, int(BAR_H * 0.5), 2), Rect2(bar.position, Vector2(fw, bar.size.y)))
		var txt := "%d / %d" % [_p, _t]
		UiPopups.draw_text(self, 900, COUNT_PX, txt, Vector2(bar.end.x + 16.0, bar.get_center().y - COUNT_PX * 0.5), UiPopups.OUTLINE)

	## Nagrada koja čeka: „+20" s coinom; bonus „+40" coin i „+3" sjemenka u dva reda.
	func _draw_reward(right: Rect2) -> void:
		var coin := UiPopups.icon("icon_coin")
		if slot != BONUS_SLOT:
			_reward_line(right.get_center(), coin, "+%d" % DailyGoalsScript.GOAL_COINS)
			return
		var c := right.get_center()
		_reward_line(c - Vector2(0.0, 30.0), coin, "+%d" % DailyGoalsScript.BONUS_COINS)
		_reward_line(c + Vector2(0.0, 34.0), UiPopups.icon("icon_seed"), "+%d" % DailyGoalsScript.BONUS_SEEDS)

	func _reward_line(center: Vector2, icon: Texture2D, txt: String) -> void:
		var ic := 52.0
		var tw := UiPopups.text_w(900, REWARD_PX, txt)
		var w := ic + 10.0 + tw
		var x := center.x - w * 0.5
		UiPopups.draw_icon(self, icon, Vector2(x + ic * 0.5, center.y), ic)
		UiPopups.draw_text(self, 900, REWARD_PX, txt, Vector2(x + ic + 10.0, center.y - REWARD_PX * 0.5), UiPopups.OUTLINE)

	func _draw_chest(c: Vector2) -> void:
		var st := "open" if _state == "claimed" else "ready"
		var tex := HomeGiftCard.texture_for(st)
		if tex == null:
			draw_circle(c, DISC * 0.5, UiPopups.OUTLINE)
			draw_circle(c, DISC * 0.5 - 3.0, UiPopups.COIN_GOLD)
			return
		var w := DISC + 12.0
		var h := w * HomeGiftCard.CHEST_ASPECT
		var mod := Color(1, 1, 1, 0.6) if _state == "claimed" else Color.WHITE
		draw_texture_rect(tex, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), false, mod)
