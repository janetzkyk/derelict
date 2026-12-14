class_name ElevatorButton
extends Interactable
## Knopf in der Aufzugskabine (P3-02): fährt einen Halt nach oben oder unten.

var elevator: Elevator = null
var deck: int = 0
## -1 = nach oben, +1 = nach unten.
var direction: int = 1


func can_interact(_player: Player) -> bool:
	return elevator != null and elevator.target_index(deck, direction) >= 0


func get_prompt(_player: Player) -> String:
	if not elevator.is_powered(elevator.stop_index(deck)) or not elevator.is_powered(elevator.target_index(deck, direction)):
		return tr(&"PROMPT_ELEVATOR_NO_POWER")
	return tr(&"PROMPT_ELEVATOR_UP") if direction < 0 else tr(&"PROMPT_ELEVATOR_DOWN")


func is_usable(_player: Player) -> bool:
	return elevator.can_ride(deck, direction)


func interact(player: Player) -> void:
	super.interact(player)
	elevator.ride(player, deck, direction)
