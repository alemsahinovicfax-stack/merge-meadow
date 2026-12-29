class_name LowRamMode
extends RefCounted

## D4 (optimizacija memorije, docs/05-technical/optimizacija-memorija-start-paket.md § 8): „mali RAM"
## način samo na telefonima s ≤ 3 GB RAM-a. Tada:
##   D1 — pregledi Pipa u Shop → Looks traže atlas skina tek kad je Shop trenutna ili susjedna stranica
##        huba (ItemPreview), ne već dok je igrač na Homeu;
##   D2 — pri ulasku u run se oslobode atlasi svih skinova osim nošenog (UiPip.release_atlases_except).
## Na jačim telefonima se ništa ne mijenja.
##
## Prag: OS.get_memory_info()["physical"] je RAM koji vidi Android (MemTotal), bez dijela koji drže
## kernel i uređaji: telefon od „3 GB" javlja ~2,7–2,9 GiB, od „4 GB" ~3,4–3,7 GiB. Granica 3,2 GiB.
## Ako Android ne javi RAM (-1), način je isključen (igra radi kao do sada).
## MM_LOW_RAM=1 / 0 (okolina) ili force() — za testove, smokeove i bench.

const THRESHOLD_BYTES := 3435973837  # 3,2 GiB

static var _forced: int = -1
static var _detected: int = -1


static func on() -> bool:
	if _forced >= 0:
		return _forced == 1
	if _detected < 0:
		_detected = 1 if detect() else 0
	return _detected == 1


## 1 = uključen, 0 = isključen, -1 = po uređaju.
static func force(mode: int) -> void:
	_forced = mode


static func detect() -> bool:
	var env := OS.get_environment("MM_LOW_RAM")
	if env == "1":
		return true
	if env == "0":
		return false
	return is_low_ram_bytes(int(OS.get_memory_info().get("physical", -1)))


static func is_low_ram_bytes(physical: int) -> bool:
	return physical > 0 and physical <= THRESHOLD_BYTES
