class_name MedkitLogic
extends ItemLogic
## Medkit: Anwendung dauert (ItemData.use_time), danach volle Ausdauer und keine Erschöpfung.
## Entscheidung des Spieleautors: Im Slice gibt es kein Gesundheitssystem; das Medkit stillt
## die Erschöpfung. Bewegung bricht die Anwendung ab.


func use(user: Player) -> void:
	if slot == null or slot.count <= 0:
		return
	user.start_timed_action(data.use_time, &"ACTION_MEDKIT", _apply.bind(user), false)


func _apply(user: Player) -> void:
	if slot == null or slot.count <= 0:
		return
	user.restore_stamina()
	# P3-06: heilt zusätzlich (ItemData.heal_amount).
	user.heal(data.heal_amount)
	slot.count -= 1
	user.inventory.cleanup()
