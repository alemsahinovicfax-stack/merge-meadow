class_name ReminderPolicy
extends RefCounted

## Build 24 (G5): pravila Pipovih podsjetnika — čista logika (GUT), bez Androida i bez autoloada.
## Igra (autoload Reminders) pita samo „šta zakazati kad igrač izađe" i „smije li pitati".
## Plan: docs/06-production/build-24/notifikacije.md.
##
##   1. Samo uz pristanak, poslije tutorijala, i kad Android dozvoljava notifikacije igri.
##   2. Zakazuje se pri izlasku, za dane POSLIJE današnjeg (dan igre nikad ne dobije podsjetnik);
##      ulazak u igru sve briše. Dva podsjetnika su uvijek različitih dana → najviše 1 dnevno.
##   3. Sutra u REMIND_HOUR (poklon ili polje, naizmjenično) i DAY_COMEBACK. dan (Pip čeka, G3).

## Lokalni sat kad podsjetnik stigne (vlasnik može pomjeriti).
const REMIND_HOUR := 18
## Sutra: novi dnevni poklon (G2), Pipov poklon (G4), preko noći izraslo polje.
const DAY_NEXT := 1
## Isti prag kao „Pip te čeka" (G3): tada Pip zaista drži poklon za povratak.
const DAY_COMEBACK := DailyGiftDomain.COMEBACK_GAP_DAYS

## Id-ovi u pluginu (isti id ponovo zamijeni stari posao).
const ID_NEXT := 1
const ID_COMEBACK := 2

const KIND_GIFT := "gift"
const KIND_FLOWERS := "flowers"
const KIND_COMEBACK := "comeback"

## [naslov, tekst] — topao ton, bez pritiska: bez „hurry", „don't miss", isteka, niza i brojeva.
const TEXTS := {
	KIND_GIFT: ["Pip saved you a gift", "Your daily gift is waiting in the meadow."],
	KIND_FLOWERS: ["Your flowers are ready", "Pip kept the meadow growing while you were away."],
	KIND_COMEBACK: ["Pip is waiting for you", "There's a little welcome-back gift in the meadow."],
}

const SECONDS_PER_DAY := 86400


## Šta zakazati kad igrač izađe. `now` = lokalni datum i vrijeme (Time.get_datetime_dict_from_system).
## Vraća [{id, kind, delay_sec, title, body}], prazno kad se ništa ne šalje.
static func plan(now: Dictionary, opted_in: bool, tutorial_done: bool, system_allows: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not opted_in or not tutorial_done or not system_allows:
		return out
	# Sutrašnji podsjetnik naizmjenično poklon / polje (po kalendarskom danu, ne nasumično).
	var next_kind := KIND_GIFT if posmod(day_index(now) + DAY_NEXT, 2) == 0 else KIND_FLOWERS
	out.append(_entry(ID_NEXT, next_kind, seconds_until(now, DAY_NEXT)))
	out.append(_entry(ID_COMEBACK, KIND_COMEBACK, seconds_until(now, DAY_COMEBACK)))
	return out


## Sekundi od `now` do `days_ahead` dana poslije današnjeg u REMIND_HOUR:00 (lokalno). Oba vremena
## se računaju istom funkcijom, pa se vremenska zona poništi (prelaz na ljetno računanje: ± 1 h).
static func seconds_until(now: Dictionary, days_ahead: int) -> int:
	var now_unix := int(Time.get_unix_time_from_datetime_dict(_clock_dict(now)))
	var target := day_index(now) * SECONDS_PER_DAY + days_ahead * SECONDS_PER_DAY + REMIND_HOUR * 3600
	return maxi(0, target - now_unix)


## Redni broj kalendarskog dana `now` (dani od 1970-01-01 po lokalnom datumu).
static func day_index(now: Dictionary) -> int:
	var midnight := {"year": int(now.get("year", 1970)), "month": int(now.get("month", 1)),
		"day": int(now.get("day", 1)), "hour": 0, "minute": 0, "second": 0}
	return int(Time.get_unix_time_from_datetime_dict(midnight)) / SECONDS_PER_DAY


## Smije li igra (jednom) pitati „Little reminders?". `first_day` / `today` = lokalni "YYYY-MM-DD";
## prazan `first_day` = nepoznat dan prvog pokretanja (stari save) → nije prvi dan.
static func should_offer(has_plugin: bool, asked: bool, tutorial_done: bool, first_day: String, today: String) -> bool:
	if not has_plugin or asked or not tutorial_done:
		return false
	return first_day.is_empty() or today > first_day


## Lokalni "YYYY-MM-DD" za unix vrijeme (`bias_min` = Time.get_time_zone_from_system().bias). 0 → "".
static func local_day_key(unix: int, bias_min: int) -> String:
	if unix <= 0:
		return ""
	return Time.get_date_string_from_unix_time(unix + bias_min * 60)


static func _entry(id: int, kind: String, delay: int) -> Dictionary:
	var t: Array = TEXTS[kind]
	return {"id": id, "kind": kind, "delay_sec": delay, "title": str(t[0]), "body": str(t[1])}


static func _clock_dict(now: Dictionary) -> Dictionary:
	return {"year": int(now.get("year", 1970)), "month": int(now.get("month", 1)), "day": int(now.get("day", 1)),
		"hour": int(now.get("hour", 0)), "minute": int(now.get("minute", 0)), "second": int(now.get("second", 0))}
