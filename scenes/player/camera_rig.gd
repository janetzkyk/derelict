class_name CameraRig
extends Node3D
## Schräge Draufsicht-Kamera (~55°, FOV ~35), folgt dem Spieler weich und ist in
## Blickrichtung vorgeschoben. Im Spind wechselt sie in die Ego-Ansicht durch die
## Lüftungsschlitze. Versorgt außerdem den Wand-Cutaway-Shader mit der Spielerposition.

const SHADER_PLAYER_POSITION: StringName = &"player_position"
const SHADER_CUTAWAY: StringName = &"cutaway_strength"
## Geglättete Spielerposition für den Schnitt der Ship-Shader (Art Direction 5.2).
const SHADER_CUTAWAY_ORIGIN: StringName = &"cutaway_origin"
const CUTAWAY_ON: float = 1.0
const CUTAWAY_OFF: float = 0.0
## Ab dieser Stick-Auslenkung schaut man im Spind mit dem Controller umher.
const LOCKER_STICK_DEADZONE: float = 0.2
## Leichter Blick nach unten in der Ego-Ansicht (Grad).
const LOCKER_BASE_PITCH: float = -6.0

@export var pitch_deg: float = 55.0
@export var fov: float = 35.0
@export var distance: float = 20.0
@export var look_ahead: float = 1.5
@export var follow_speed: float = 5.0
## Glättungszeit des Cutaway-Ursprungs in Sekunden (gegen Flackern der Schnittkante).
@export var cutaway_smoothing: float = 0.15
@export_group("Locker view (first person)")
@export var locker_fov: float = 68.0
@export var locker_eye_height: float = 1.62
@export var locker_eye_forward: float = 0.5
@export var locker_yaw_range: float = 40.0
@export var locker_pitch_range: float = 14.0
@export var locker_look_speed: float = 6.0

var target: Player = null

var _focus: Vector3 = Vector3.ZERO
var _was_hidden: bool = false
var _locker_yaw: float = 0.0
var _locker_pitch: float = 0.0
var _cut_origin: Vector3 = Vector3.ZERO
var _cut_origin_valid: bool = false

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	top_level = true
	process_priority = -10
	camera.fov = fov


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target.is_hidden():
		if not _was_hidden:
			_was_hidden = true
			_locker_yaw = 0.0
			_locker_pitch = 0.0
			RenderingServer.global_shader_parameter_set(SHADER_CUTAWAY, CUTAWAY_OFF)
		_apply_locker_view(delta)
		return
	if _was_hidden:
		_was_hidden = false
		camera.fov = fov
		RenderingServer.global_shader_parameter_set(SHADER_CUTAWAY, CUTAWAY_ON)
		snap_to_target()
	var w: float = 1.0 - exp(-follow_speed * delta)
	_focus = _focus.lerp(_desired_focus(), w)
	_apply()
	var player_pos: Vector3 = target.get_global_transform_interpolated().origin
	RenderingServer.global_shader_parameter_set(SHADER_PLAYER_POSITION, player_pos)
	_update_cut_origin(player_pos, delta)


func snap_to_target() -> void:
	if target == null:
		return
	_focus = _desired_focus()
	_apply()
	_cut_origin_valid = false


func is_first_person() -> bool:
	return _was_hidden


func _desired_focus() -> Vector3:
	return target.get_global_transform_interpolated().origin + target.look_direction * look_ahead


func _apply() -> void:
	var pitch: float = deg_to_rad(pitch_deg)
	global_position = _focus + Vector3(0.0, sin(pitch), cos(pitch)) * distance
	camera.global_position = global_position
	camera.look_at(_focus, Vector3.UP)


## Exponentielle Glättung (Zeitkonstante cutaway_smoothing); nach einem Sprung sofort setzen.
func _update_cut_origin(player_pos: Vector3, delta: float) -> void:
	if not _cut_origin_valid or cutaway_smoothing <= 0.0:
		_cut_origin = player_pos
		_cut_origin_valid = true
	else:
		_cut_origin = _cut_origin.lerp(player_pos, 1.0 - exp(-delta / cutaway_smoothing))
	RenderingServer.global_shader_parameter_set(SHADER_CUTAWAY_ORIGIN, _cut_origin)


## Ego-Ansicht aus dem Spind. Mausposition (oder rechter Stick) dreht den Kopf ein wenig.
func _apply_locker_view(delta: float) -> void:
	var spot: HidingSpot = target.hiding_spot
	var aim := Vector2.ZERO
	var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if stick.length() > LOCKER_STICK_DEADZONE:
		aim = stick
	elif DisplayServer.get_name() != "headless":
		var size: Vector2 = get_viewport().get_visible_rect().size
		var m: Vector2 = get_viewport().get_mouse_position()
		aim = Vector2(clampf(m.x / size.x * 2.0 - 1.0, -1.0, 1.0), clampf(m.y / size.y * 2.0 - 1.0, -1.0, 1.0))
	var w: float = 1.0 - exp(-locker_look_speed * delta)
	_locker_yaw = lerpf(_locker_yaw, -aim.x * locker_yaw_range, w)
	_locker_pitch = lerpf(_locker_pitch, -aim.y * locker_pitch_range + LOCKER_BASE_PITCH, w)
	var facing: Vector3 = spot.get_facing()
	var dir: Vector3 = facing.rotated(Vector3.UP, deg_to_rad(_locker_yaw))
	var side: Vector3 = dir.cross(Vector3.UP).normalized()
	dir = dir.rotated(side, deg_to_rad(_locker_pitch))
	var eye: Vector3 = spot.global_position + Vector3.UP * locker_eye_height + facing * locker_eye_forward
	camera.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), eye)
	camera.fov = locker_fov
