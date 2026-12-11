class_name StatusLamp
extends MeshInstance3D
## Kleine bernsteinfarbene Status-Lampe auf einem benutzbaren Gerät (Art Direction 2.2:
## „Interaktives zeigt sich über Licht"). Leuchtet, solange die Sektion Strom hat; ohne
## Sektion immer. Farbe kommt aus der Palette (Bernstein = Bedienung) und folgt Änderungen.

const LAMP_SIZE: Vector3 = Vector3(0.07, 0.05, 0.03)

## Schiffssektion (PowerGrid). Leer = immer an.
@export var power_section: StringName = &""
@export var signal_name: StringName = &"amber"
@export var size: Vector3 = LAMP_SIZE
## Zusätzlich eine kleine Punktlichtquelle (ohne Schatten), z. B. an Terminals.
@export var with_light: bool = false
@export var light_range: float = 1.4

var forced_off: bool = false

var _material: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = size
	mesh = box
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = StandardMaterial3D.new()
	_material.emission_enabled = true
	material_override = _material
	if with_light:
		_light = OmniLight3D.new()
		_light.omni_range = light_range
		_light.shadow_enabled = false
		add_child(_light)
	ArtPalette.current().changed.connect(refresh)
	PowerGrid.power_changed.connect(_on_power_changed)
	refresh()


func _exit_tree() -> void:
	if ArtPalette.current().changed.is_connected(refresh):
		ArtPalette.current().changed.disconnect(refresh)
	if PowerGrid.power_changed.is_connected(_on_power_changed):
		PowerGrid.power_changed.disconnect(_on_power_changed)


func is_lit() -> bool:
	return not forced_off and (power_section == &"" or PowerGrid.is_powered(power_section))


func get_color() -> Color:
	return ArtPalette.current().signal_color(signal_name)


func refresh() -> void:
	if _material == null:
		return
	var p: ArtPalette = ArtPalette.current()
	var c: Color = p.signal_color(signal_name)
	var lit: bool = is_lit()
	_material.albedo_color = c.darkened(0.7)
	_material.emission = c
	_material.emission_energy_multiplier = p.amber_glow if lit else 0.0
	if _light != null:
		_light.light_color = c
		_light.light_energy = p.amber_light_energy
		_light.visible = lit


func _on_power_changed(_section: StringName, _powered: bool) -> void:
	refresh()
