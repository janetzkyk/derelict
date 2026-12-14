class_name PowerConsole
extends Interactable
## Verteilerpult in Engineering (P2-07): Strom in eine Sektion umleiten. Die Interaktion
## muss gehalten werden; danach fährt das System laut hoch (lockt den Lauscher an).

@export var target_section: StringName = &"pod_deck"
## Sektion, in der das Pult selbst steht (ohne Strom ist es aus).
@export var own_section: StringName = &"engineering"
@export var hold_seconds: float = 5.0
## P3-05: Übersetzungsschlüssel der Zielsektion im Hinweis (leer = Text aus Phase 2: Kapseldeck).
@export var target_label: StringName = &""
@export var power_up_noise: float = 0.8
## CRT-Bildschirm (Art Direction 2.1/5.4): Bernstein, solange das Pult benutzbar ist;
## nach dem Umleiten nur noch schwach; ohne eigenen Strom aus.
@export var screen_color: Color = Color(1.0, 0.69, 0.0)
@export var screen_glow: float = 2.0
@export var screen_glow_done: float = 0.5
@export var screen_material: ShaderMaterial

## Erledigt, sobald die Zielsektion Strom hat.
var done: bool:
	get:
		return PowerGrid.is_powered(target_section)

@onready var _screen: MeshInstance3D = $Screen
@onready var _audio: AudioStreamPlayer3D = $Audio

var _screen_material: ShaderMaterial


func _ready() -> void:
	_screen_material = screen_material.duplicate() as ShaderMaterial
	_screen.material_override = _screen_material
	_audio.stream = Sfx.power_up()
	_update_screen.call_deferred()
	PowerGrid.power_changed.connect(func(_s: StringName, _p: bool) -> void: _update_screen())


func get_prompt(_player: Player) -> String:
	if not PowerGrid.is_powered(own_section):
		return tr(&"ESCAPE_NO_POWER")
	if target_label != &"":
		return tr(&"PROMPT_POWER_DONE_TO" if done else &"PROMPT_POWER_REROUTE_TO") % tr(target_label)
	return tr(&"PROMPT_POWER_DONE") if done else tr(&"PROMPT_POWER_REROUTE")


func is_usable(_player: Player) -> bool:
	return not done and PowerGrid.is_powered(own_section)


func get_hold_time(_player: Player) -> float:
	return hold_seconds


func get_hold_label(_player: Player) -> StringName:
	return &"ACTION_REROUTE"


func needs_confirmation(_player: Player) -> bool:
	return not done


func interact(player: Player) -> void:
	if done or not Net.is_authority():
		return
	super.interact(player)
	PowerGrid.set_powered(target_section, true)
	StimulusBus.emit_sound(global_position, power_up_noise, self, false, "power_up")
	_audio.play()


func _update_screen() -> void:
	var glow: float = 0.0
	if PowerGrid.is_powered(own_section):
		glow = screen_glow_done if done else screen_glow
	_screen_material.set_shader_parameter(&"screen_color", screen_color)
	_screen_material.set_shader_parameter(&"energy", glow)
