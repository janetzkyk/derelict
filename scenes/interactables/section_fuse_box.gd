class_name SectionFuseBox
extends Interactable
## Sicherungskasten einer Sektion (P3-05). Ist die Sektion stromlos, bringt eine neue Sicherung
## (Item `fuse`, wird verbraucht) den Strom zurück: Interaktion halten, dann knallt das System
## laut hoch. Lampe: Rot = stromlos, Bernstein = Strom. Baut sich im Code auf (keine Szene),
## die Schiffskarte setzt ihn an eine Wand der Sektion.

const FUSE_ITEM: StringName = &"fuse"
const BODY_SIZE: Vector3 = Vector3(0.5, 0.65, 0.18)
const BODY_HEIGHT: float = 1.35
const LAMP_SIZE: Vector3 = Vector3(0.08, 0.06, 0.03)
const LAMP_OFFSET: Vector3 = Vector3(0.15, 0.24, 0.1)
const MACHINE_MATERIAL: String = "res://resources/art/materials/machine_panels.tres"

@export var section: StringName = &""
@export var hold_seconds: float = 3.0
## Lärm beim Hochfahren (Vorschlag 0,7: laut).
@export var power_up_noise: float = 0.7
@export var lamp_glow: float = 2.5

var _lamp_material: StandardMaterial3D
var _audio: AudioStreamPlayer3D


func _ready() -> void:
	var body := MeshInstance3D.new()
	body.name = "Body"
	var box := BoxMesh.new()
	box.size = BODY_SIZE
	body.mesh = box
	body.position = Vector3(0.0, BODY_HEIGHT, 0.0)
	var mat: Material = load(MACHINE_MATERIAL) as Material if ResourceLoader.exists(MACHINE_MATERIAL) else null
	if mat != null:
		body.material_override = mat
	add_child(body)
	var lamp := MeshInstance3D.new()
	lamp.name = "Lamp"
	var lamp_box := BoxMesh.new()
	lamp_box.size = LAMP_SIZE
	lamp.mesh = lamp_box
	lamp.position = body.position + LAMP_OFFSET
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp_material = StandardMaterial3D.new()
	_lamp_material.emission_enabled = true
	lamp.material_override = _lamp_material
	add_child(lamp)
	_audio = AudioStreamPlayer3D.new()
	_audio.bus = &"SFX"
	_audio.stream = Sfx.power_up()
	_audio.position = body.position
	add_child(_audio)
	PowerGrid.power_changed.connect(_on_power_changed)
	_refresh()


func _exit_tree() -> void:
	if PowerGrid.power_changed.is_connected(_on_power_changed):
		PowerGrid.power_changed.disconnect(_on_power_changed)


func get_interaction_position() -> Vector3:
	return global_position + Vector3.UP * BODY_HEIGHT


func get_prompt(player: Player) -> String:
	if is_powered():
		return tr(&"PROMPT_FUSE_OK")
	return tr(&"PROMPT_FUSE_INSERT") if player.inventory.has_item(FUSE_ITEM) else tr(&"PROMPT_FUSE_NEEDED")


func is_usable(player: Player) -> bool:
	return not is_powered() and player.inventory.has_item(FUSE_ITEM)


func get_hold_time(_player: Player) -> float:
	return hold_seconds


func get_hold_label(_player: Player) -> StringName:
	return &"ACTION_FUSE"


func needs_confirmation(_player: Player) -> bool:
	return not is_powered()


func interact(player: Player) -> void:
	if is_powered() or not Net.is_authority() or not player.inventory.remove_item(FUSE_ITEM):
		return
	super.interact(player)
	PowerGrid.set_powered(section, true)
	StimulusBus.emit_sound(global_position, power_up_noise, self, false, "power_up")
	_audio.play()


func is_powered() -> bool:
	return PowerGrid.is_powered(section)


func _on_power_changed(_section: StringName, _powered: bool) -> void:
	_refresh()


func _refresh() -> void:
	if _lamp_material == null:
		return
	var p: ArtPalette = ArtPalette.current()
	var c: Color = p.signal_color(&"amber" if is_powered() else &"emergency")
	_lamp_material.albedo_color = c.darkened(0.6)
	_lamp_material.emission = c
	_lamp_material.emission_energy_multiplier = lamp_glow
