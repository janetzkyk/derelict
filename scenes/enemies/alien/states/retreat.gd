class_name RetreatState
extends AlienState
## Retreat: kurzer Rückzug nach einer Schwäche (Licht, Feuer, Kälte).
## Phase 1: absichtlich leer, kehrt sofort zu Patrol zurück.


func physics_update(_delta: float) -> void:
	machine.transition_to(&"patrol")
