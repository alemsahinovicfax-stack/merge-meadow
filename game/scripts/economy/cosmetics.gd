## Cosmetics domain, extracted from GameState (plan-arhitektura-refaktor.md
## Stage 3). Owned by GameState as `cosmetics`; GameState keeps facade methods
## with the original names (owns_cosmetic, buy_cosmetic_with_coins, ...) that
## forward here, so none of the 38 external GameState call sites change.
class_name Cosmetics
extends RefCounted

var owned: Dictionary = {}
var equipped: Dictionary = {}
## Zadnja verzija kataloga koju je igrač vidio u Ormaru (WardrobeDot / tab "new").
## Novi ključ, opcionalan — stari save bez njega = 0.
var wardrobe_seen: int = 0
## Build 24 (kozmetika 2): zadnja verzija kataloga koju je igrač vidio u Shopu → Looks
## (oznaka NEW na kartici i tačka na tabu Looks). Novi ključ, opcionalan — stari save = 0.
var looks_seen: int = 0
## Trail v2 (docs/06-production/sljedeci-build/trail-ukrasi-v2.md): uključeni ukrasi uz stazu, redom
## uključivanja (više odjednom). `equipped["trail"]` ostaje ogledalo zadnjeg (stari build čita samo njega).
## Save ključ `trail_enabled` je nov i opcionalan: save bez njega = migracija iz `equipped["trail"]`.
var trail_on: Array[String] = []
## Izbačene stvari koje su već vraćene ({id: coini}) — povrat ide tačno jednom.
var refunds: Dictionary = {}
## Poruka o povratu koja još nije pokazana na Homeu ({titles: [..], coins: N}); {} = nema.
var refund_notice: Dictionary = {}

## Untyped on purpose — needs dynamic access to GameState members that aren't
## part of the Node API (save_player_save, _try_spend_coins). See
## game/test/unit/game_state_test_base.gd for the same pattern/reasoning.
var _owner: Variant


func _init(owner: Variant) -> void:
	_owner = owner


func apply_from_save(data: Dictionary) -> void:
	owned = SaveDictUtils.parse_string_bool_dict(data.get("owned_cosmetics", {}))
	equipped = SaveDictUtils.parse_string_string_dict(data.get("equipped_cosmetics", {}))
	wardrobe_seen = maxi(0, int(data.get("wardrobe_seen", 0)))
	looks_seen = maxi(0, int(data.get("looks_seen", 0)))
	refunds = SaveDictUtils.parse_string_int_dict(data.get("cosmetic_refunds", {}))
	var notice: Variant = data.get("cosmetic_refund_notice", {})
	refund_notice = (notice as Dictionary).duplicate(true) if notice is Dictionary else {}
	trail_on.clear()
	if data.has("trail_enabled"):
		for iid in SaveDictUtils.parse_string_array(data.get("trail_enabled", [])):
			if not trail_on.has(iid):
				trail_on.append(iid)
	else:
		# Migracija (save prije Trail v2): stari opremljeni ukras je jedini uključeni.
		var old := str(equipped.get(CosmeticCatalog.SLOT_TRAIL, ""))
		if not old.is_empty():
			trail_on.append(old)
	_clean_trail()


func to_save_dict() -> Dictionary:
	_sync_trail_mirror()
	return {
		"owned_cosmetics": owned.duplicate(),
		"equipped_cosmetics": equipped.duplicate(),
		"wardrobe_seen": wardrobe_seen,
		"looks_seen": looks_seen,
		"trail_enabled": trail_on.duplicate(),
		"cosmetic_refunds": refunds.duplicate(),
		"cosmetic_refund_notice": refund_notice.duplicate(true),
	}


func owns(cosmetic_id: String) -> bool:
	return bool(owned.get(cosmetic_id, false))


func is_equipped(cosmetic_id: String) -> bool:
	if not owns(cosmetic_id):
		return false
	var slot := CosmeticCatalog.get_slot(cosmetic_id)
	if CosmeticCatalog.is_multi_slot(slot):
		return trail_on.has(cosmetic_id)
	return str(equipped.get(slot, "")) == cosmetic_id


## Slot s više uključenih (Trail): zadnji uključeni ("" = nijedan) — stari pozivi (Ormar, pregled) rade.
func get_equipped(slot: String) -> String:
	if CosmeticCatalog.is_multi_slot(slot):
		for i in range(trail_on.size() - 1, -1, -1):
			if owns(trail_on[i]):
				return trail_on[i]
		return ""
	var item_id := str(equipped.get(slot, ""))
	if item_id.is_empty() or not owns(item_id):
		return ""
	return item_id


# ── Trail v2: više uključenih ukrasa (trail-ukrasi-v2.md § 3–4) ───────────────

## Uključeni ukrasi koje igrač ima, redom uključivanja.
func enabled_trail_ids() -> Array[String]:
	var out: Array[String] = []
	for iid in trail_on:
		if owns(iid) and CosmeticCatalog.get_slot(iid) == CosmeticCatalog.SLOT_TRAIL:
			out.append(iid)
	return out


func is_trail_enabled(item_id: String) -> bool:
	return owns(item_id) and trail_on.has(item_id)


## "" = smije se kupiti; inače razlog za igrača (sezonski ukras zaključane sezone, T3).
## Shop / Looks: kad nije "", kartica pokaže ovaj tekst umjesto cijene (kupovina ga ionako vrati).
func locked_reason(item_id: String) -> String:
	var season := CosmeticCatalog.get_item_season(item_id)
	if season.is_empty():
		return ""
	if _owner is Object and (_owner as Object).has_method("is_season_playable") \
			and bool((_owner as Object).call("is_season_playable", season)):
		return ""
	var def := SeasonCatalog.get_def(season)
	return "Unlock %s first." % (def.display_name if def != null else season)


## Shop / Looks: stvar se sada može kupiti coinima (prodaje se, nije tvoja, nije zaključana).
## Za "Need N more coins" i dalje gleda cijenu naspram novčanika — ovo ne gleda coine.
func is_for_sale(item_id: String) -> bool:
	return CosmeticCatalog.is_shop_item(item_id) and CosmeticCatalog.get_coin_cost(item_id) > 0 \
		and not owns(item_id) and locked_reason(item_id).is_empty()


## Prekidač jednog ukrasa. false = ništa se nije promijenilo (nije tvoj, nije Trail, već je tako).
## Snima „uskoro“ (F3: tap na prekidač ne piše save u svom frejmu).
func set_trail_enabled(item_id: String, on: bool) -> bool:
	if not owns(item_id) or CosmeticCatalog.get_slot(item_id) != CosmeticCatalog.SLOT_TRAIL:
		return false
	if on == trail_on.has(item_id):
		return false
	if on:
		trail_on.append(item_id)
	else:
		trail_on.erase(item_id)
	_sync_trail_mirror()
	_owner.save_player_save_soon()
	_emit_changed([CosmeticCatalog.SLOT_TRAIL])
	return true


## Ukloni iz uključenih ono što igrač više nema ili što više nije Trail (izbačeno iz kataloga).
func _clean_trail() -> void:
	var keep: Array[String] = []
	for iid in trail_on:
		if owns(iid) and CosmeticCatalog.get_slot(iid) == CosmeticCatalog.SLOT_TRAIL and not keep.has(iid):
			keep.append(iid)
	trail_on = keep
	_sync_trail_mirror()


## `equipped["trail"]` = zadnji uključeni (stari build i stari kod vide jedan ukras).
func _sync_trail_mirror() -> void:
	var last := get_equipped(CosmeticCatalog.SLOT_TRAIL)
	if last.is_empty():
		equipped.erase(CosmeticCatalog.SLOT_TRAIL)
	else:
		equipped[CosmeticCatalog.SLOT_TRAIL] = last


## Izbačene stvari (cosmetics.json → "retired") koje igrač ima: skini ih, vrati coine jednom i
## zapamti poruku. Zove se poslije učitavanja savea (GameState); true = treba snimiti.
func retire_removed() -> bool:
	var changed := false
	var titles: Array = (refund_notice.get("titles", []) as Array).duplicate() if refund_notice.get("titles", []) is Array else []
	var coins := int(refund_notice.get("coins", 0))
	for r in CosmeticCatalog.retired():
		var iid := str(r.get("id", ""))
		if iid.is_empty() or not owned.has(iid):
			continue
		owned.erase(iid)
		trail_on.erase(iid)
		var slot := str(r.get("slot", ""))
		if not slot.is_empty() and str(equipped.get(slot, "")) == iid:
			equipped.erase(slot)
		changed = true
		if refunds.has(iid):
			continue
		var amount := maxi(0, int(r.get("refund", 0)))
		refunds[iid] = amount
		if amount > 0:
			_owner._add_coins(amount, "refund")
		titles.append(str(r.get("title", iid)))
		coins += amount
	if changed:
		_clean_trail()
		if not titles.is_empty():
			refund_notice = {"titles": titles, "coins": coins}
	return changed


## Tekst poruke o povratu (jednom): "" kad je nema. Poslije poziva poruka je potrošena.
func poll_refund_notice() -> String:
	if refund_notice.is_empty():
		return ""
	var text := refund_notice_text(refund_notice)
	refund_notice = {}
	_owner.save_player_save_soon()
	return text


static func refund_notice_text(notice: Dictionary) -> String:
	var titles: Array = notice.get("titles", []) if notice.get("titles", []) is Array else []
	var coins := int(notice.get("coins", 0))
	if titles.is_empty():
		return ""
	# Kratko (pilula toasta je jedan red, ≤ ~1000 px): naslov ili broj, pa vraćeni coini.
	var what := str(titles[0]) if titles.size() == 1 else "%d trail looks" % titles.size()
	if coins <= 0:
		return "%s left the Shop" % what
	return "%s: +%s coins back" % [what, _group_digits(coins)]


static func _group_digits(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func buy_with_coins(cosmetic_id: String) -> String:
	if cosmetic_id.is_empty() or CosmeticCatalog.get_item(cosmetic_id).is_empty():
		return "Unknown item."
	if owns(cosmetic_id):
		equip(cosmetic_id)
		return "%s equipped." % CosmeticCatalog.get_title(cosmetic_id)
	var cost: int = CosmeticCatalog.get_coin_cost(cosmetic_id)
	# Review N-27: za coine se prodaje samo stvar iz Shopa s cijenom. Sir Pip (`source: iap`,
	# `coin_cost: 0`) ide kroz IAPManager (Play ili coin_price) — ovdje bi bio besplatan.
	if not CosmeticCatalog.is_shop_item(cosmetic_id) or cost <= 0:
		return "Not for sale here."
	# Trail v2 (T3): sezonski ukras tek kad je sezona otključana — niko ne plaća ono što ne vidi.
	var locked := locked_reason(cosmetic_id)
	if not locked.is_empty():
		return locked
	if not _owner._try_spend_coins(cost, "look"):
		return "Need %d coins." % cost
	owned[cosmetic_id] = true
	equip(cosmetic_id)
	_owner.save_player_save()
	_note_look_buy(cosmetic_id, cost)
	return "Purchased %s!" % CosmeticCatalog.get_title(cosmetic_id)


## IAP kozmetika (Sir Pip): kupovina je obuče odmah; restore samo vrati vlasništvo.
## Ne snima — IAPManager snima poslije granta.
func grant_iap(cosmetic_id: String, wear: bool) -> void:
	if cosmetic_id.is_empty() or CosmeticCatalog.get_item(cosmetic_id).is_empty():
		return
	owned[cosmetic_id] = true
	var slot := CosmeticCatalog.get_slot(cosmetic_id)
	if wear and CosmeticCatalog.is_multi_slot(slot):
		if not trail_on.has(cosmetic_id):
			trail_on.append(cosmetic_id)
			_sync_trail_mirror()
			_emit_changed([slot])
		return
	if wear and not slot.is_empty() and str(equipped.get(slot, "")) != cosmetic_id:
		equipped[slot] = cosmetic_id
		_emit_changed([slot])


## Dev (stub IAP): vrati IAP kozmetiku u prodavnicu; nošena → slot na Default.
func revoke_iap() -> void:
	var changed: Array = []
	for iid in owned.keys():
		if not CosmeticCatalog.is_iap_item(str(iid)):
			continue
		owned.erase(iid)
		var slot := CosmeticCatalog.get_slot(str(iid))
		if trail_on.has(str(iid)):
			trail_on.erase(str(iid))
			_sync_trail_mirror()
			if not changed.has(slot):
				changed.append(slot)
		if str(equipped.get(slot, "")) == str(iid):
			equipped.erase(slot)
			if not changed.has(slot):
				changed.append(slot)
	if not changed.is_empty():
		_emit_changed(changed)


## Trail (slot s više uključenih): equip UKLJUČI ukras uz ostale (kupovina, stari pozivi; T4).
func equip(cosmetic_id: String) -> bool:
	if not owns(cosmetic_id):
		return false
	var slot := CosmeticCatalog.get_slot(cosmetic_id)
	if slot.is_empty():
		return false
	if CosmeticCatalog.is_multi_slot(slot):
		var was := trail_on.has(cosmetic_id)
		if not was:
			trail_on.append(cosmetic_id)
		_sync_trail_mirror()
		_owner.save_player_save()
		if not was:
			_emit_changed([slot])
		return true
	var changed := str(equipped.get(slot, "")) != cosmetic_id
	equipped[slot] = cosmetic_id
	_owner.save_player_save()
	if changed:
		_emit_changed([slot])
	return true


## Default u slotu = nema ključa (save format isti kao prije). Trail: ugasi sve uključene.
func unequip(slot: String) -> bool:
	if CosmeticCatalog.is_multi_slot(slot):
		if trail_on.is_empty() and not equipped.has(slot):
			return false
		trail_on.clear()
		_sync_trail_mirror()
		_owner.save_player_save()
		_emit_changed([slot])
		return true
	if not equipped.has(slot):
		return false
	equipped.erase(slot)
	_owner.save_player_save()
	_emit_changed([slot])
	return true


## Ormar: `pending` = {slot: id}; slot bez ključa = Default. Jedan save za sve
## promjene, pa signal s listom promijenjenih slotova. Stavke koje igrač nema
## se ignorišu (ostaje ono što je bilo).
## Trail v2 (T5): stari Ormar bira JEDAN ukras — izbor koji se razlikuje od zadnjeg uključenog
## zamijeni sve uključene tim jednim (prazno = ugasi sve). Isti izbor ne dira ništa.
func apply_wardrobe(pending: Dictionary) -> Array:
	var changed: Array = []
	for slot in CosmeticCatalog.slot_ids():
		var want := str(pending.get(slot, ""))
		if not want.is_empty() and (not owns(want) or CosmeticCatalog.get_slot(want) != slot):
			continue
		if get_equipped(slot) == want:
			continue
		if CosmeticCatalog.is_multi_slot(slot):
			trail_on.clear()
			if not want.is_empty():
				trail_on.append(want)
			_sync_trail_mirror()
		elif want.is_empty():
			equipped.erase(slot)
		else:
			equipped[slot] = want
		changed.append(slot)
	if not changed.is_empty():
		# F3 (FPS b24): zatvaranje Ormara ne piše save u svom frejmu (12–16 ms) — odgođeno 0,5 s
		# kao otvaranje polja (F2); pauza, izlaz i promjena ekrana (go_to_scene) ga snime odmah.
		_owner.save_player_save_soon()
		_emit_changed(changed)
	return changed


## Nova stavka = tvoja stavka čiji je new_since veći od zadnje viđene verzije.
func is_new(cosmetic_id: String) -> bool:
	return owns(cosmetic_id) and CosmeticCatalog.get_new_since(cosmetic_id) > wardrobe_seen


func has_new() -> bool:
	for item_id in owned:
		if is_new(str(item_id)):
			return true
	return false


## Build 24: stavka iz Shopa koju igrač nema i koja je novija od zadnjeg posjeta tabu Looks.
func is_new_in_shop(cosmetic_id: String) -> bool:
	return (
		CosmeticCatalog.is_shop_item(cosmetic_id)
		and not owns(cosmetic_id)
		and CosmeticCatalog.get_new_since(cosmetic_id) > looks_seen
	)


func has_new_in_shop() -> bool:
	for item_id in CosmeticCatalog.all_ids():
		if is_new_in_shop(item_id):
			return true
	return false


## Shop → Looks otvoren: sve je viđeno (oznake na karticama ostaju do sljedećeg ulaska u Shop).
## true = upravo upisano (Shop tada osvježi tačku na tabu huba).
func mark_looks_seen() -> bool:
	var v := CosmeticCatalog.catalog_version()
	if v <= looks_seen:
		return false
	looks_seen = v
	_owner.save_player_save()
	return true


func mark_wardrobe_seen() -> void:
	var v := CosmeticCatalog.catalog_version()
	if v <= wardrobe_seen:
		return
	wardrobe_seen = v
	_owner.save_player_save_soon()


## Analitika kupovine (analitika v2): coini već idu u zbir `s_look` kroz _try_spend_coins; ovo je
## bilješka po stvari ako GameState ima note_analytics (bez analitike v2 ne radi ništa).
## Samo id iz kataloga i cijena — nikad slobodan tekst.
func _note_look_buy(cosmetic_id: String, cost: int) -> void:
	if _owner is Object and (_owner as Object).has_method("note_analytics"):
		(_owner as Object).call("note_analytics", "look_buy", {"it": cosmetic_id, "c": cost})


func _emit_changed(slots: Array) -> void:
	if _owner is Object and (_owner as Object).has_signal("cosmetics_changed"):
		(_owner as Object).emit_signal("cosmetics_changed", slots)
	if slots.has(CosmeticCatalog.SLOT_TRAIL) and _owner is Object \
			and (_owner as Object).has_signal("trail_enabled_changed"):
		(_owner as Object).emit_signal("trail_enabled_changed", enabled_trail_ids())


## `locked` = razlog zaključavanja ("" = nije zaključano; Trail v2: sezonski ukras zaključane sezone).
func shop_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item_id in CosmeticCatalog.all_ids():
		out.append({"id": item_id, "locked": locked_reason(item_id)})
	return out
