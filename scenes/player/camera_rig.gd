class_name CameraRig
extends Node3D
## Schräge Draufsicht-Kamera (~55°, FOV ~35), folgt dem Spieler weich und ist in
## Blickrichtung vorgeschoben. Im Spind wechselt sie in die Ego-Ansicht: Das Auge sitzt
## im Spind hinter der geschlitzten Tür, der Kopf dreht um den Hals (Parallaxe), lehnt
## sich zur Seite, beugt sich an die Schlitze, hebt und senkt sich mit dem Atem und
## stößt nicht durch die Spindwände. Versorgt außerdem den Wand-Cutaway-Shader.

const SHADER_PLAYER_POSITION: StringName = &"player_position"
const SHADER_CUTAWAY: StringName = &"cutaway_strength"
## Geglättete Spielerposition für den Schnitt der Ship-Shader (Art Direction 5.2).
const SHADER_CUTAWAY_ORIGIN: StringName = &"cutaway_origin"
const CUTAWAY_ON: float = 1.0
const CUTAWAY_OFF: float = 0.0
## Ab dieser Stick-Auslenkung schaut man im Spind mit dem Controller umher.
const LOCKER_STICK_DEADZONE: float = 0.2
## Leichter Blick nach unten in der Ego-Ansicht (Grad).
const LOCKER_BASE_PITCH: float = -4.0
## Zwei überlagerte Sinus-Frequenzen (Verhältnis) für unregelmäßiges Schwanken.
const SWAY_FREQ_RATIO: float = 1.7

@export var pitch_deg: float = 55.0
@export var fov: float = 35.0
@export var distance: float = 20.0
@export var look_ahead: float = 1.5
@export var follow_speed: float = 5.0
## Glättungszeit des Cutaway-Ursprungs in Sekunden (gegen Flackern der Schnittkante).
@export var cutaway_smoothing: float = 0.15
@export_group("Locker view (first person)")
@export var locker_fov: float = 72.0
## Nahe Schnittebene im Spind (die Tür ist nur eine Handbreit vor dem Gesicht).
@export var locker_near: float = 0.02
@export var locker_eye_height: float = 1.62
## Drehpunkt des Kopfes (Hals): Abstand von der Spindmitte Richtung Tür.
@export var locker_neck_forward: float = -0.05
## Abstand Hals -> Augen. Dreht man den Kopf, wandert das Auge mit (Parallaxe).
@export var locker_head_radius: float = 0.11
## Seitliches Anlehnen bei voller Auslenkung (m).
@export var locker_lean: float = 0.1
## Vorbeugen an die Schlitze, wenn man geradeaus schaut (m).
@export var locker_peek_forward: float = 0.04
## Mindestabstand des Auges zu Seitenwänden/Decke bzw. zur Tür-Innenseite.
@export var locker_wall_margin: float = 0.1
@export var locker_door_margin: float = 0.06
@export var locker_yaw_range: float = 60.0
@export var locker_pitch_range: float = 24.0
@export var locker_look_speed: float = 5.0
## Atem: Kopf hebt und senkt sich, nickt ganz leicht.
@export var locker_breath_period: float = 3.4
@export var locker_breath_amplitude: float = 0.008
@export var locker_breath_pitch_deg: float = 0.6
## Unruhiges Schwanken (Position in m, Neigung in Grad).
@export var locker_sway_amplitude: float = 0.004
@export var locker_sway_roll_deg: float = 0.8
@export var locker_sway_speed: float = 0.6
## Beim Einsteigen sinkt der Kopf aus dieser Höhe/Tiefe in die Ruhelage.
@export var locker_settle_time: float = 0.5
@export var locker_settle_rise: float = 0.07
@export var locker_settle_back: float = 0.08

var target: Player = null

var _focus: Vector3 = Vector3.ZERO
var _was_hidden: bool = false
var _locker_yaw: float = 0.0
var _locker_pitch: float = 0.0
var _locker_time: float = 0.0
var _default_near: float = 0.05
var _cut_origin: Vector3 = Vector3.ZERO
var _cut_origin_valid: bool = false

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	top_level = true
	process_priority = -10
	camera.fov = fov
	_default_near = camera.near


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target.is_hidden():
		if not _was_hidden:
			_was_hidden = true
			_locker_yaw = 0.0
			_locker_pitch = 0.0
			_locker_time = 0.0
			camera.near = locker_near
			# Maus auf die Bildmitte: man steigt mit geradem Kopf ein, nicht voll gedreht.
			if DisplayServer.get_name() != "headless":
				get_viewport().warp_mouse(get_viewport().get_visible_rect().size * 0.5)
			RenderingServer.global_shader_parameter_set(SHADER_CUTAWAY, CUTAWAY_OFF)
		_apply_locker_view(delta)
		return
	if _was_hidden:
		_was_hidden = false
		camera.fov = fov
		camera.near = _default_near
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


## Ego-Ansicht aus dem Spind. Mausposition (oder rechter Stick) dreht den Kopf.
## Gerechnet wird im lokalen Raum des Spinds (+Z = Tür), danach in die Welt übertragen.
func _apply_locker_view(delta: float) -> void:
	var spot: HidingSpot = target.hiding_spot
	_locker_time += delta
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
	var view: HidingSpotData = spot.data
	var base_pitch: float = LOCKER_BASE_PITCH + (view.base_pitch if view != null else 0.0)
	_locker_pitch = lerpf(_locker_pitch, -aim.y * locker_pitch_range + base_pitch, w)
	# Atem und Schwanken
	var breath: float = sin(_locker_time * TAU / locker_breath_period)
	var phase: float = _locker_time * locker_sway_speed * TAU
	var sway := Vector2(sin(phase) + 0.5 * sin(phase * SWAY_FREQ_RATIO), cos(phase * SWAY_FREQ_RATIO))
	var pitch: float = _locker_pitch + breath * locker_breath_pitch_deg
	var roll: float = sway.x * locker_sway_roll_deg
	# Blickrichtung lokal: +Z gedreht um Hochachse (Gieren), dann um die Seitenachse (Nicken).
	var dir: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(_locker_yaw))
	var side: Vector3 = dir.cross(Vector3.UP).normalized()
	dir = dir.rotated(side, deg_to_rad(pitch))
	# Kopf: dreht um den Hals, lehnt in Blickrichtung, beugt sich geradeaus an die Schlitze.
	var yaw_t: float = clampf(_locker_yaw / locker_yaw_range, -1.0, 1.0) if locker_yaw_range > 0.0 else 0.0
	var settle: float = 1.0 - smoothstep(0.0, locker_settle_time, _locker_time)
	# P3-08: Augenhöhe je Versteckart (Bett liegend, Kiste hockend).
	var neck := Vector3(0.0, view.eye_height if view != null else locker_eye_height, locker_neck_forward)
	neck.x += yaw_t * locker_lean + sway.y * locker_sway_amplitude
	neck.y += breath * locker_breath_amplitude + sway.x * locker_sway_amplitude + settle * locker_settle_rise
	neck.z += (1.0 - absf(yaw_t)) * locker_peek_forward - settle * locker_settle_back
	var eye: Vector3 = neck + dir * locker_head_radius
	# Der Kopf bleibt im Spind.
	var room: AABB = spot.get_interior_bounds()
	eye.x = clampf(eye.x, room.position.x + locker_wall_margin, room.end.x - locker_wall_margin)
	eye.y = clampf(eye.y, room.position.y + locker_wall_margin, room.end.y - locker_wall_margin)
	eye.z = clampf(eye.z, room.position.z + locker_wall_margin, room.end.z - locker_door_margin)
	var xf: Transform3D = spot.global_transform
	var dir_world: Vector3 = (xf.basis * dir).normalized()
	var basis := Basis.looking_at(dir_world, xf.basis.y.normalized())
	basis = basis.rotated(dir_world, deg_to_rad(roll))
	camera.global_transform = Transform3D(basis, xf * eye)
	camera.fov = view.fov if view != null else locker_fov
