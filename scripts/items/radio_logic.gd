class_name RadioLogic
extends ItemLogic
## Radio: das erste Benutzen legt es vor dem Spieler ab, jedes weitere löst es aus der Ferne aus.
## Ausgelöst sendet es 8 s lang SOUND 0,9. Mit `interact` wieder aufheben.

var placed: WorldRadio = null


func use(user: Player) -> void:
	if is_instance_valid(placed):
		placed.activate()
		return
	var radio: WorldRadio = user.place_object(data.world_scene) as WorldRadio
	if radio == null:
		return
	radio.setup(data)
	radio.picked_up.connect(_on_radio_picked_up)
	placed = radio


# ANNAHME: Das Radio ist nicht werfbar (es würde kaputtgehen); Werfen macht nichts.
func throw_item(_user: Player) -> void:
	pass


func get_status_key() -> String:
	if is_instance_valid(placed):
		return "ITEM_RADIO_PLACED"
	return ""


func is_consumed() -> bool:
	return false


func can_drop() -> bool:
	return not is_instance_valid(placed)


func _on_radio_picked_up() -> void:
	placed = null
