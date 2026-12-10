class_name BottleLogic
extends ItemLogic
## Glasflasche: wird im Bogen geworfen und zerschellt beim Aufprall mit SOUND 0,6.


func use(user: Player) -> void:
	throw_item(user)


func throw_item(user: Player) -> void:
	if slot == null or slot.count <= 0:
		return
	var bottle: ThrownBottle = user.throw_object(data.world_scene) as ThrownBottle
	if bottle == null:
		return
	bottle.noise = data.use_noise
	slot.count -= 1
