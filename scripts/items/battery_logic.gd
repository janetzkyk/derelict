class_name BatteryLogic
extends ItemLogic
## Batterie: lädt die Taschenlampe voll auf. Wird verbraucht.


func use(user: Player) -> void:
	if slot == null or slot.count <= 0 or user.battery >= user.battery_seconds:
		return
	user.recharge_battery()
	slot.count -= 1
