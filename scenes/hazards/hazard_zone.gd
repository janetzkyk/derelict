class_name HazardZone
extends Area3D
## Gefahrenzone (P3-06): Wer darin steht und keinen passenden Anzug trägt, verliert Gesundheit
## (HazardData.damage_per_second). Quader um den Ursprung (Größe `size`, Boden bei y = 0).
## Strahlung klickt als Geigerzähler, schneller zur Mitte hin. Erkennt den Spieler über die
## Ebene Player (Maske 2); die Prüfung "steht drin" rechnet zusätzlich direkt mit dem Quader,
## damit sie auch im ersten Physik-Frame stimmt.

const GROUP: StringName = &"hazard_zones"
const PLAYER_LAYER: int = 1 << 1
const CLICK_DB: float = -14.0

@export var data: HazardData
@export var size: Vector3 = Vector3(4.0, 2.6, 4.0)

var _player: Player = null
var _click_timer: float = 0.0
var _audio: AudioStreamPlayer3D
var _debug_mesh: MeshInstance3D


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	monitorable = false
	collision_layer = 0
	collision_mask = PLAYER_LAYER
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.0, size.y * 0.5, 0.0)
	add_child(shape)
	# Debug-Anzeige (F3): durchscheinender Quader in der Farbe der Gefahr.
	_debug_mesh = MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	_debug_mesh.mesh = box_mesh
	_debug_mesh.position = shape.position
	_debug_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = data.debug_color if data != null else Color(1, 0, 1, 0.25)
	_debug_mesh.material_override = mat
	_debug_mesh.visible = RunState.debug_view
	add_child(_debug_mesh)
	RunState.debug_view_changed.connect(_on_debug_view_changed)
	if data != null and data.geiger:
		_audio = AudioStreamPlayer3D.new()
		_audio.bus = &"SFX"
		_audio.stream = Sfx.click()
		_audio.volume_db = CLICK_DB
		_audio.max_polyphony = 4
		add_child(_audio)


func _physics_process(delta: float) -> void:
	if data == null:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
		if _player == null:
			return
	if _player.is_dead or not contains(_player.global_position):
		return
	if not is_protected(_player):
		_player.health.damage(data.damage_per_second * delta, data.kind)
	if _audio != null:
		_click_timer -= delta
		if _click_timer <= 0.0:
			var rate: float = lerpf(data.geiger_rate_min, data.geiger_rate_max, intensity_at(_player.global_position))
			_click_timer = randf_range(0.5, 1.5) / maxf(rate, 0.1)
			_audio.global_position = _player.global_position
			_audio.play()


func _exit_tree() -> void:
	if RunState.debug_view_changed.is_connected(_on_debug_view_changed):
		RunState.debug_view_changed.disconnect(_on_debug_view_changed)


func _on_debug_view_changed(enabled: bool) -> void:
	if _debug_mesh != null:
		_debug_mesh.visible = enabled


## Liegt der Weltpunkt im Quader?
func contains(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5 and local.y >= -0.5 and local.y <= size.y


## 0 am Rand, 1 in der Mitte (für Geigerzähler und Bildschirmränder).
func intensity_at(point: Vector3) -> float:
	var local: Vector3 = to_local(point)
	var nx: float = 1.0 - absf(local.x) / maxf(size.x * 0.5, 0.01)
	var nz: float = 1.0 - absf(local.z) / maxf(size.z * 0.5, 0.01)
	return clampf(minf(nx, nz) * 2.0, 0.0, 1.0)


func is_protected(player: Player) -> bool:
	return player.worn_suit != null and not data.protection_items.is_empty() and data.protection_items.has(player.worn_suit.id) \
		and player.worn_suit.protects_from.has(data.kind)


## Weltrechteck der Zone (x/z) für Debug-Anzeige und Tests.
func get_world_aabb() -> AABB:
	return global_transform * AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
