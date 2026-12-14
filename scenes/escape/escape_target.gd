class_name EscapeTarget
extends Interactable
## Ziel eines Fluchtschritts (Rettungskapsel, Startkonsole). Der EscapeManager entscheidet,
## ob das Ziel gerade benutzbar ist; Halten und Nachfragen kommen aus dem EscapeStep.

## Übersetzungsschlüssel für den Hinweis am Objekt.
@export var prompt_key: StringName = &""
## Sektion, die Strom haben muss.
@export var power_section: StringName = &""

var manager: EscapeManager = null

const STATUS_REFRESH: float = 0.25
## P3-12: Lampen-Signal je Zustand (Palette): Bernstein = bereit/erledigt, Rot = Fehler.
const STATUS_SIGNALS: Dictionary = {&"done": &"amber", &"ready": &"amber", &"blocked": &"emergency"}

var _status_timer: float = 0.0
var _status_lamp: StatusLamp = null

func _enter_tree() -> void:
	super._enter_tree()
	add_to_group(&"escape_targets")


func _process(delta: float) -> void:
	_status_timer -= delta
	if _status_timer > 0.0:
		return
	_status_timer = STATUS_REFRESH
	refresh_status_lamp()


## Zustand am Objekt (für Lampe und Tests): done, ready oder blocked.
func get_status() -> StringName:
	if manager == null:
		return &"blocked"
	return manager.get_target_status(interactable_id, manager.player)


## Färbt die Status-Lampe des Objekts nach dem Zustand des Fluchtschritts.
func refresh_status_lamp() -> void:
	if _status_lamp == null:
		_status_lamp = get_node_or_null(^"StatusLamp") as StatusLamp
	if _status_lamp == null or manager == null:
		return
	var wanted: StringName = STATUS_SIGNALS[get_status()] as StringName
	if _status_lamp.signal_name != wanted:
		_status_lamp.signal_name = wanted
		_status_lamp.refresh()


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
