class_name ItemPickup
extends Interactable
## Ein Item, das in der Welt liegt und aufgehoben werden kann.
## Mit `ItemData.world_model` wird das Asset gezeigt; ein pulsierender Randschein, ein kleines
## Licht in Bernstein (Signalfarbe „benutzbar", Art Direction 3.2) und leichtes Schweben
## halten es als interagierbar erkennbar. Die Item-Farbe bleibt für HUD und Graubox.

const GLOW_ENERGY: float = 0.25
const HIGHLIGHT_SHADER: Shader = preload("res://assets/shaders/pickup_highlight.gdshader")
## Schwebehöhe über dem Boden und Ausschlag/Tempo des Wippens.
const HOVER_HEIGHT: float = 0.12
const BOB_AMPLITUDE: float = 0.04
const BOB_SPEED: float = 2.2
## Drehung um die Hochachse (Radiant pro Sekunde).
const SPIN_SPEED: float = 0.8
const LIGHT_RANGE: float = 1.1

@export var item: ItemData
@export var count: int = 1

var _model: Node3D
var _time: float = 0.0

@onready var _mesh: MeshInstance3D = $MeshInstance3D


func _ready() -> void:
	if item == null:
		return
	if item.world_model != null and item.world_model.scene != null:
		_mesh.visible = false
		_model = Node3D.new()
		_model.name = "Model"
		add_child(_model)
		_model.add_child(PropFitter.build(item.world_model))
		_apply_highlight(_model, _make_highlight())
		var light := OmniLight3D.new()
		light.light_color = ArtPalette.current().amber
		light.omni_range = LIGHT_RANGE
		light.light_energy = ArtPalette.current().amber_light_energy
		light.shadow_enabled = false
		light.position = Vector3(0.0, HOVER_HEIGHT + item.world_model.size.y, 0.0)
		add_child(light)
		_time = randf() * TAU
	else:
		_mesh.material_override = GrayboxMaterials.emissive(item.color, GLOW_ENERGY)


func _process(delta: float) -> void:
	if _model == null:
		return
	_time += delta
	_model.position.y = HOVER_HEIGHT + sin(_time * BOB_SPEED) * BOB_AMPLITUDE
	_model.rotation.y += SPIN_SPEED * delta


func _make_highlight() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HIGHLIGHT_SHADER
	m.set_shader_parameter(&"glow_color", ArtPalette.current().amber)
	return m


func _apply_highlight(node: Node, material: Material) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).material_overlay = material
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_apply_highlight(child, material)


func get_prompt(_player: Player) -> String:
	if item == null:
		return ""
	return tr(&"PROMPT_PICKUP") % tr(item.display_name)


func interact(player: Player) -> void:
	super.interact(player)
	if item != null and player.inventory.add_item(item, count):
		queue_free()
