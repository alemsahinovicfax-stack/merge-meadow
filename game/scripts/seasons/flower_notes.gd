extends RefCounted

## Build 24 (§ 8.6 · H7): jedna kratka rečenica o svakom cvijetu — detalj cvijeta u Journalu.
## Tekstovi: `data/journal/flower_notes.json` ({type_id: text}), engleski, najviše MAX_CHARS znakova,
## jedan glas (toplo, malo duhovito, od likova samo Pip). Pod-plan: build-24/journal-sezona.md.
## Bez class_name (preload): nova globalna klasa traži osvježen keš klasa (import) prije prvog pokretanja.

const PATH := "res://data/journal/flower_notes.json"
const MAX_CHARS := 70

static var _notes: Dictionary = {}
static var _loaded: bool = false


## Rečenica o cvijetu; "" kad je nema (detalj tada nema red rečenice).
static func note(type_id: String) -> String:
	_ensure()
	return str(_notes.get(type_id, ""))


static func all() -> Dictionary:
	_ensure()
	return _notes


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		push_warning("FlowerNotes: %s missing" % PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		push_warning("FlowerNotes: %s is not a JSON object" % PATH)
		return
	for key in parsed:
		_notes[str(key)] = str(parsed[key]).strip_edges()
