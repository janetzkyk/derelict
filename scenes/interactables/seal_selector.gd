class_name SealSelector
extends Interactable
## Wahlschalter am Life-Support-Pult (P3-05): wählt die Sektion, die abgeschottet werden soll.

const KNOB_SIZE: Vector3 = Vector3(0.3, 0.3, 0.12)
const KNOB_HEIGHT: float = 1.2

var console: LifeSupportConsole


func _ready() -> void:
	var knob := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = KNOB_SIZE
	knob.mesh = box
	knob.position = Vector3(0.0, KNOB_HEIGHT, 0.0)
	add_child(knob)


func get_interaction_position() -> Vector3:
	return global_position + Vector3.UP * KNOB_HEIGHT


func get_prompt(_player: Player) -> String:
	if console == null or not console.is_powered():
		return tr(&"ESCAPE_NO_POWER")
	return tr(&"PROMPT_SEAL_TARGET") % LifeSupportConsole.section_name(console.selected_target())


func is_usable(_player: Player) -> bool:
	return console != null and console.is_powered() and console.seal_left <= 0.0


func interact(player: Player) -> void:
	if console == null:
		return
	super.interact(player)
	console.cycle_target()
