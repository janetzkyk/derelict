class_name Door
extends Interactable
## Graubox-Schiebetür. Lokale X-Achse = Türbreite. Macht beim Bewegen ein Geräusch.

signal door_opened(by: Node)
signal door_closed(by: Node)
signal unlocked

## Solange eine Tür verschlossen ist, liegt ihre Platte zusätzlich auf der Ebene World,
## damit das Navmesh sie als Hindernis backt.
const COLLISION_LAYER_LOCKED: int = 1 | (1 << 3) | (1 << 4)

## Ebenen Interactable (4) + SoundOcclusion (5), solange die Tür zu ist.
const COLLISION_LAYER_CLOSED: int = (1 << 3) | (1 << 4)
const COLLISION_LAYER_OPEN: int = 0

@export var width: float = 2.0
@export var height: float = 2.5
@export var thickness: float = 0.22
@export var noise: float = 0.3
@export var slide_time: float = 0.45
## Anteil der Breite, um den das Türblatt in die Wand fährt.
@export var slide_fraction: float = 0.92
@export var start_open: bool = false
## Material der Türplatte (vom Level gesetzt). Leer = Graubox-Platzhalter.
@export var panel_material: Material
## Schiffssektion (PowerGrid). Ohne Strom nur per Hand: langsamer und lauter (P2-07).
@export var power_section: StringName = &""
@export var manual_slide_factor: float = 2.5
@export var manual_noise: float = 0.4
## Item, das die Tür entriegelt (z. B. &"keycard"). Leer = nicht verschlossen.
@export var required_item: StringName = &""

var is_open: bool = false

var _tween: Tween

@onready var _panel: StaticBody3D = $Panel
@onready var _shape: CollisionShape3D = $Panel/CollisionShape3D
@onready var _mesh: MeshInstance3D = $Panel/MeshInstance3D
@onready var _audio: AudioStreamPlayer3D = $Audio


func _ready() -> void:
	add_to_group(&"doors")
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, thickness)
	_shape.shape = box
	_shape.position = Vector3(0.0, height * 0.5, 0.0)
	var mesh := BoxMesh.new()
	mesh.size = box.size
	_mesh.mesh = mesh
	_mesh.position = _shape.position
	_mesh.material_override = panel_material if panel_material != null else GrayboxMaterials.door()
	_panel.collision_layer = COLLISION_LAYER_LOCKED if is_locked() else COLLISION_LAYER_CLOSED
	_panel.collision_mask = 0
	_audio.stream = Sfx.door()
	if start_open:
		_set_open(true, null, true)


func get_prompt(player: Player) -> String:
	if is_locked():
		return tr(&"PROMPT_DOOR_UNLOCK") if player.inventory.has_item(required_item) else tr(&"PROMPT_DOOR_LOCKED")
	if not is_powered():
		return tr(&"PROMPT_DOOR_MANUAL")
	return tr(&"PROMPT_DOOR_CLOSE") if is_open else tr(&"PROMPT_DOOR_OPEN")


func interact(player: Player) -> void:
	if is_locked():
		if not player.inventory.has_item(required_item):
			return
		unlock()
	super.interact(player)
	_set_open(not is_open, player, false)


func is_locked() -> bool:
	return required_item != &""


func is_powered() -> bool:
	return PowerGrid.is_powered(power_section)


func unlock() -> void:
	if not is_locked():
		return
	required_item = &""
	_panel.collision_layer = COLLISION_LAYER_OPEN if is_open else COLLISION_LAYER_CLOSED
	unlocked.emit()


func open_door(by: Node) -> void:
	if not is_open and not is_locked():
		_set_open(true, by, false)


func close_door(by: Node) -> void:
	if is_open:
		_set_open(false, by, false)


func _set_open(value: bool, by: Node, instant: bool) -> void:
	is_open = value
	var target: Vector3 = Vector3(width * slide_fraction if value else 0.0, 0.0, 0.0)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if instant:
		_panel.position = target
	else:
		var powered: bool = is_powered()
		_tween = create_tween()
		_tween.tween_property(_panel, "position", target, slide_time if powered else slide_time * manual_slide_factor).set_trans(Tween.TRANS_SINE)
		_audio.pitch_scale = 1.0 if powered else 1.0 / manual_slide_factor
		_audio.play()
		# Quelle ist, wer die Tür bewegt: Das Alien überhört so seine eigenen Türen, und ein
		# jagendes Alien erkennt die Tür des fliehenden Spielers als dessen Spur.
		var source: Node = by if by != null else self
		StimulusBus.emit_sound(global_position, noise if powered else manual_noise, source, false, "door")
	# Die Kollision folgt sofort dem logischen Zustand (Vereinfachung im Prototyp).
	_panel.collision_layer = COLLISION_LAYER_OPEN if value else COLLISION_LAYER_CLOSED
	if value:
		door_opened.emit(by)
	else:
		door_closed.emit(by)
