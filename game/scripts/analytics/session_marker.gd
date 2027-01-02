## Build 23 (analitika v2): da li je prošla sesija završila „nečisto" — igra je nestala dok je bila na
## ekranu (pad, ANR, ubijena u prvom planu). Marker: "fg" na startu i povratku u igru, "bg" na pauzi i
## zatvaranju. Ako je pri sljedećem startu i dalje "fg", prošla sesija nije stigla do pauze.
## Izlazak u pozadinu, gašenje iz recents i Android koji ubije igru u pozadini su "bg" — ne broje se.
## Piše ga samo Analytics, i to samo kad su događaji o greškama uključeni (ERROR_EVENTS_ENABLED).
class_name SessionMarker
extends RefCounted

const PATH := "user://session_state.cfg"
const RealSaveGuard := preload("res://scripts/autoload/real_save_guard.gd")
const FOREGROUND := "fg"
const BACKGROUND := "bg"


## {"state": "fg" / "bg" / "", "build": int}; nema fajla ili je pokvaren = {"state": "", "build": 0}.
static func read(path: String = PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {"state": "", "build": 0}
	var state: Variant = cfg.get_value("session", "state", "")
	var build: Variant = cfg.get_value("session", "build", 0)
	return {
		"state": str(state) if state is String else "",
		"build": int(build) if build is int else 0,
	}


static func write(state: String, build: int, path: String = PATH) -> bool:
	if RealSaveGuard.writes_blocked():
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("session", "state", state)
	cfg.set_value("session", "build", build)
	return cfg.save(path) == OK


## Prošla sesija je nestala dok je igra bila na ekranu.
static func was_unclean(previous: Dictionary) -> bool:
	return str(previous.get("state", "")) == FOREGROUND
