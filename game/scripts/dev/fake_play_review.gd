extends Node

## Lažni plugin PlayInAppReview za smoke testove (build 23 K1): isti signal i metoda kao
## android-plugins/play_in_app_review. Bilježi pozive; odgovor šalje test.

signal review_flow_finished(result: int, error_code: int, message: String)

var requests: int = 0


func request_review() -> void:
	requests += 1


func finish(result: int = 0) -> void:
	review_flow_finished.emit(result, 0, "")
