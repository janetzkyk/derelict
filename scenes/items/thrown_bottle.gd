class_name ThrownBottle
extends RigidBody3D
## Geworfene Glasflasche. Zerschellt beim ersten Aufprall und sendet ein Geräusch.

signal shattered(at: Vector3)

const GLOW_COLOR: Color = Color(0.8, 0.78, 0.74)
const GLOW_ALPHA: float = 0.18
const MAX_CONTACTS: int = 2

@export var noise: float = 0.6
@export var max_lifetime: float = 6.0
@export var shatter_volume_db: float = 2.0

var _done: bool = false

@onready var _mesh: MeshInstance3D = $MeshInstance3D
@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _audio: AudioStreamPlayer3D = $Audio


func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = MAX_CONTACTS
	continuous_cd = true
	body_entered.connect(_on_body_entered)
	# Glasmodell behalten, nur ein schwacher Schimmer darüber (im Dunkeln sichtbar).
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(GLOW_COLOR, GLOW_ALPHA)
	_mesh.material_overlay = glow
	_audio.stream = Sfx.shatter()
	_audio.volume_db = shatter_volume_db
	_audio.finished.connect(queue_free)
	get_tree().create_timer(max_lifetime, false).timeout.connect(_shatter)


func _on_body_entered(_body: Node) -> void:
	_shatter()


func _shatter() -> void:
	if _done or not is_inside_tree():
		return
	_done = true
	# Flasche verschwindet, der Klang spielt zu Ende, danach gibt sich der Knoten frei.
	_mesh.visible = false
	_shape.set_deferred(&"disabled", true)
	freeze = true
	_audio.play()
	StimulusBus.emit_sound(global_position, noise, self, false, "bottle")
	shattered.emit(global_position)
