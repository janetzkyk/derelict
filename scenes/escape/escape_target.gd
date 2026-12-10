class_name EscapeTarget
extends Interactable
## Ziel eines Fluchtschritts (Rettungskapsel, Startkonsole). Der EscapeManager entscheidet,
## ob das Ziel gerade benutzbar ist; Halten und Nachfragen kommen aus dem EscapeStep.

## Übersetzungsschlüssel für den Hinweis am Objekt.
@export var prompt_key: StringName = &""
## Sektion, die Strom haben muss.
@export var power_section: StringName = &""

var manager: EscapeManager = null


func _enter_tree() -> void:
	super._enter_tree()
	add_to_group(&"escape_targets")


func get_prompt(player: Player) -> String:
	if manager == null:
		return ""
	if not PowerGrid.is_powered(power_section):
		return tr(&"ESCAPE_NO_POWER")
	var reason: StringName = manager.blocked_reason(interactable_id, player)
	if reason != &"":
		return "%s: %s" % [tr(prompt_key), tr(reason)]
	return tr(prompt_key)


func can_interact(_player: Player) -> bool:
	return manager != null


func is_usable(player: Player) -> bool:
	return manager != null and PowerGrid.is_powered(power_section) and manager.blocked_reason(interactable_id, player) == &""


func get_hold_time(_player: Player) -> float:
	var step: EscapeStep = _step()
	return step.hold_seconds if step != null else 0.0


func get_hold_label(_player: Player) -> StringName:
	var step: EscapeStep = _step()
	return StringName(step.description) if step != null else &"ACTION_WORKING"


func needs_confirmation(_player: Player) -> bool:
	var step: EscapeStep = _step()
	return step != null and step.confirm_loud


func interact(player: Player) -> void:
	super.interact(player)
	if manager != null:
		manager.on_target_used(self, player)


func _step() -> EscapeStep:
	if manager == null:
		return null
	return manager.get_step(manager.step_index_for(interactable_id))
