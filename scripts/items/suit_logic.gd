class_name SuitLogic
extends ItemLogic
## Anzug (P3-06): Benutzen zieht ihn an (wandert vom Schnellslot auf den Körperplatz).
## Ausziehen: "Benutzen" auf einem leeren Schnellslot (Player.request_use_item).


func use(user: Player) -> void:
	if slot == null or slot.count <= 0 or data.equip_slot == &"":
		return
	user.start_timed_action(data.use_time, &"ACTION_SUIT", _apply.bind(user), false)


func _apply(user: Player) -> void:
	if slot == null or slot.count <= 0:
		return
	if user.worn_suit != null:
		return
	slot.count -= 1
	user.inventory.cleanup()
	user.equip_suit(data)
