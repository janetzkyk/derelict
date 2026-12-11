class_name Jumpscare
extends Node3D
## Jumpscare beim Tod (P2-18, Spezifikation Abschnitt 9):
## Einfrieren -> 0,1 s Stille -> harter Schnitt auf die Kamera am Marker `jumpscare_cam`
## des Aliens -> Angriff (Clip oder Vorstoß per Code) mit Wackeln, Blitz, Verzerrung und
## Schrei (Bus „Jumpscare" mit Limiter) -> Schwarz mit Herzschlag -> `finished`.
## Läuft mit PROCESS_MODE_ALWAYS, während der Rest pausiert ist (Main pausiert den Baum).
## Reduziert: kein Blitz, keine Verzerrung, schwächeres Wackeln, leiserer Schrei.
## „Blitze aus": kein Blitz (Verzerrung bleibt).

signal finished

const CAM_MARKER: NodePath = ^"jumpscare_cam"
const MODEL_PATH: NodePath = ^"Model"
const BUS_JUMPSCARE: StringName = &"Jumpscare"
## Diese Busse verstummen während des Jumpscares (der Bus „Jumpscare" bleibt hörbar).
const WORLD_BUSES: Array[StringName] = [&"SFX", &"Ambience", &"Music", &"Voice"]

@export_group("Ablauf (Sekunden)")
@export var silence_time: float = 0.1
@export var attack_time: float = 0.9
@export var black_time: float = 0.6
@export_group("Vorstoß per Code")
## Weg des Modells auf die Kamera zu (Zufall zwischen min und max).
@export var lunge_min: float = 0.4
@export var lunge_max: float = 0.6
@export var lunge_time: float = 0.15
## Kamera-Rückruck nach dem Vorstoß.
@export var recoil_distance: float = 0.12
@export_group("Variation")
## Zufällige Abweichung der Kamera (Grad / Meter).
@export var angle_jitter_deg: float = 6.0
@export var distance_jitter: float = 0.08
@export_group("Effekte")
@export var shake_strength: float = 0.06
@export var shake_strength_reduced: float = 0.02
@export var flash_alpha: float = 0.85
@export var flash_time: float = 0.12
@export var distortion_time: float = 0.6
## Farbversatz der Verzerrung (UV-Anteil vom Bildmittelpunkt; 0,004 ≈ 2,5 px am Rand bei 1280 px).
@export var aberration: float = 0.004
## Wellen-Verzerrung (UV-Anteil), skaliert mit der Kamera-Wackeln-Option.
@export var wobble: float = 0.012
@export var scream_db: float = 0.0
@export var scream_db_reduced: float = -10.0
@export var heartbeat_db: float = -6.0

var is_playing: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _shake: float = 0.0
var _cam_base: Transform3D = Transform3D.IDENTITY
var _shake_start: float = 0.0

@onready var _camera: Camera3D = $Camera3D
@onready var _light: OmniLight3D = $Camera3D/UnderLight
@onready var _anim: AnimationPlayer = $AnimationPlayer
@onready var _overlay: CanvasLayer = $Overlay
@onready var _distortion: ColorRect = $Overlay/Distortion
@onready var _flash: ColorRect = $Overlay/Flash
@onready var _black: ColorRect = $Overlay/Black
@onready var _scream: AudioStreamPlayer = $Scream
@onready var _heartbeat: AudioStreamPlayer = $Heartbeat


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = RunState.run_seed
	_reset_overlay()


func _process(delta: float) -> void:
	if not is_playing:
		return
	if _shake > 0.0:
		var offset := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0) * _shake
		_camera.global_transform = _cam_base.translated_local(offset)
		_shake = move_toward(_shake, 0.0, delta * _shake_start / maxf(attack_time, 0.01))


## Spielt den Jumpscare für `alien` ab. Der Aufrufer pausiert vorher den Baum.
func play(alien: Alien) -> void:
	if is_playing:
		return
	is_playing = true
	var reduced: bool = GameSettings.jumpscare_reduced
	var flashes: bool = not GameSettings.flashes_off and not reduced
	var previous_cam: Camera3D = get_viewport().get_camera_3d()
	# 1. Einfrieren + Stille: Umgebungston bricht ab.
	_mute_world(true)
	await _wait(silence_time)
	# 2. Harter Schnitt auf die Jumpscare-Kamera vor dem Kopf.
	_place_camera(alien)
	_camera.fov = alien.data.jumpscare_fov if alien.data != null else _camera.fov
	_camera.current = true
	_light.visible = true
	_overlay.visible = true
	_distortion.visible = not reduced
	# 3. Angriff.
	# Kamera-Wackeln-Option (Voll/Reduziert/Aus) wirkt zusätzlich zur Jumpscare-Intensität.
	_shake = (shake_strength_reduced if reduced else shake_strength) * GameSettings.get_camera_shake_factor()
	_shake_start = _shake
	_play_scream(alien, reduced)
	alien.set_jumpscare_pose(true)
	_attack(alien)
	if flashes:
		_flash.color.a = flash_alpha
		create_tween().set_process_mode(Tween.TWEEN_PROCESS_IDLE).tween_property(_flash, ^"color:a", 0.0, flash_time)
	if not reduced:
		var mat: ShaderMaterial = _distortion.material as ShaderMaterial
		mat.set_shader_parameter(&"strength", 1.0)
		mat.set_shader_parameter(&"aberration", aberration * GameSettings.effect_aberration)
		mat.set_shader_parameter(&"wobble", wobble * GameSettings.get_camera_shake_factor())
		create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter(&"strength", v), 1.0, 0.0, distortion_time)
	await _wait(attack_time)
	# 4. Schwarz mit Herzschlag und Nachhall.
	_shake = 0.0
	_black.visible = true
	_heartbeat.volume_db = heartbeat_db
	_heartbeat.play()
	await _wait(black_time)
	_heartbeat.stop()
	_camera.current = false
	if is_instance_valid(previous_cam):
		previous_cam.current = true
	_light.visible = false
	# Der Aufrufer zeigt im selben Frame den (schwarzen) Run-Ende-Bildschirm.
	_reset_overlay()
	_mute_world(false)
	_restore_model(alien)
	is_playing = false
	finished.emit()


func _place_camera(alien: Alien) -> void:
	var marker: Node3D = alien.get_node_or_null(CAM_MARKER) as Node3D
	var base: Transform3D = marker.global_transform if marker != null else alien.global_transform.translated_local(Vector3(0.0, 1.4, -0.8))
	# Kleine Zufallsvariation bei Winkel und Abstand.
	var yaw: float = deg_to_rad(_rng.randf_range(-angle_jitter_deg, angle_jitter_deg))
	var pitch: float = deg_to_rad(_rng.randf_range(-angle_jitter_deg, angle_jitter_deg) * 0.5)
	base.basis = base.basis * Basis.from_euler(Vector3(pitch, yaw, 0.0))
	base = base.translated_local(Vector3(0.0, 0.0, _rng.randf_range(-distance_jitter, distance_jitter)))
	_camera.global_transform = base
	_cam_base = base


func _attack(alien: Alien) -> void:
	var clip: StringName = alien.data.jumpscare_animation if alien.data != null else &""
	var model_anim: AnimationPlayer = alien.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if clip != &"" and model_anim != null and model_anim.has_animation(clip):
		model_anim.process_mode = Node.PROCESS_MODE_ALWAYS
		model_anim.play(clip)
		return
	# Vorstoß per Code: Modell schnellt auf die Kamera zu, Kamera ruckt zurück.
	var model: Node3D = alien.get_node_or_null(MODEL_PATH) as Node3D
	if model == null:
		return
	model.set_meta(&"jumpscare_rest", model.position)
	var toward: Vector3 = model.global_transform.basis.inverse() * (_camera.global_position - model.global_position)
	toward.y = 0.0
	var lunge: Vector3 = toward.normalized() * _rng.randf_range(lunge_min, lunge_max) / maxf(model.scale.x, 0.01)
	var tween: Tween = create_tween()
	tween.tween_property(model, ^"position", model.position + lunge, lunge_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var recoil: Transform3D = _cam_base.translated_local(Vector3(0.0, 0.0, recoil_distance))
	tween.parallel().tween_method(func(t: float) -> void: _cam_base = _cam_base.interpolate_with(recoil, t), 0.0, 1.0, lunge_time)


func _restore_model(alien: Alien) -> void:
	alien.set_jumpscare_pose(false)
	# Angriffs-Clip zurücknehmen (Pose zurück auf Ruhe, IK übernimmt wieder die Beine).
	var model_anim: AnimationPlayer = alien.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if model_anim != null and model_anim.is_playing():
		model_anim.stop()
		for sk: Node in alien.find_children("*", "Skeleton3D", true, false):
			(sk as Skeleton3D).reset_bone_poses()
	var model: Node3D = alien.get_node_or_null(MODEL_PATH) as Node3D
	if model != null and model.has_meta(&"jumpscare_rest"):
		model.position = model.get_meta(&"jumpscare_rest")
		model.remove_meta(&"jumpscare_rest")


func _play_scream(alien: Alien, reduced: bool) -> void:
	var sounds: Array[AudioStream] = alien.data.jumpscare_sounds if alien.data != null else ([] as Array[AudioStream])
	# ASSET: Platzhalter-Schrei, bis der Spieleautor alien-eigene Schreie liefert.
	_scream.stream = sounds[_rng.randi() % sounds.size()] if not sounds.is_empty() else Sfx.scream()
	_scream.pitch_scale = _rng.randf_range(0.92, 1.08)
	_scream.volume_db = scream_db_reduced if reduced else scream_db
	_scream.play()


## Welt-Busse stumm, Jumpscare-Bus bleibt hörbar.
func _mute_world(mute: bool) -> void:
	for bus: StringName in WORLD_BUSES:
		var i: int = AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_mute(i, mute)
	if not mute:
		GameSettings.apply_audio()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _reset_overlay() -> void:
	_overlay.visible = false
	_flash.color.a = 0.0
	_black.visible = false
	_distortion.visible = false
	_light.visible = false
