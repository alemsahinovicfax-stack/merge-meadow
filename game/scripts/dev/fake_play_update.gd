extends Node

## Lažni plugin PlayAppUpdate za smoke testove (build 22 P15): isti signali i metode kao
## android-plugins/play_app_update. Bilježi pozive; odgovore šalje test.

signal update_checked(availability: int, immediate_allowed: bool, staleness_days: int,
		version_code: int, install_status: int)
signal update_check_failed(error_code: int, message: String)
signal update_flow_result(result: int, activity_result: int)

var checks: int = 0
var flows: int = 0


func check_update() -> void:
	checks += 1


func start_immediate_update() -> void:
	flows += 1


func answer(availability: int, immediate: bool = true, days: int = 0, version: int = 23) -> void:
	update_checked.emit(availability, immediate, days, version, 0)


func fail(code: int = -10) -> void:
	update_check_failed.emit(code, "ERROR_APP_NOT_OWNED")


func flow(result: int) -> void:
	update_flow_result.emit(result, 0)
