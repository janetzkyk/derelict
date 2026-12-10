class_name FlashlightLogic
extends ItemLogic
## Taschenlampe: Benutzen schaltet sie ein oder aus (wie die Taste für die Lampe).


func use(user: Player) -> void:
	user.request_toggle_flashlight()


func get_status_key() -> String:
	return ""


func is_consumed() -> bool:
	return false
