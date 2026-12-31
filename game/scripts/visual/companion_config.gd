class_name CompanionConfig
extends RefCounted

## Launch companions — cosmetic only (v1). Pip is the only one (2026-12-31).

const ID_PIP := "pip"

const DISPLAY_NAMES: Dictionary = {
	ID_PIP: "Pip",
}

const RUN_DISPLAY_HEIGHT := 112.0
const SOURCE_FRAME_SIZE := 256.0


static func display_name(companion_id: String) -> String:
	return str(DISPLAY_NAMES.get(companion_id, companion_id.capitalize()))


static func run_scale() -> float:
	return RUN_DISPLAY_HEIGHT / SOURCE_FRAME_SIZE
