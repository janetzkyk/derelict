class_name PlayerAvatar
extends Node3D
## Spielerfigur: männliches Basismodell (Quaternius Universal Base Characters, CC0) mit den
## Clips der Universal Animation Library (CC0). Beide teilen dasselbe UE-Skelett, die Clips
## laufen ohne Retargeting. Der Player ruft nur set_locomotion() / play_death() (call down).

const MODEL_SCENE: PackedScene = preload("res://assets/models/player/Superhero_Male_FullBody.gltf")
const ANIMATION_SCENE: PackedScene = preload("res://assets/models/player/UAL1_Standard.glb")

const CLIP_IDLE: StringName = &"Idle_Torch"
const CLIP_WALK: StringName = &"Walk"
const CLIP_SPRINT: StringName = &"Sprint"
const CLIP_SNEAK: StringName = &"Crouch_Fwd"
const CLIP_SNEAK_IDLE: StringName = &"Crouch_Idle"
const CLIP_INTERACT: StringName = &"Interact"
const CLIP_DEATH: StringName = &"Death01"

## Das glTF zeigt nach +Z, der Spieler nach -Z.
@export var model_yaw_deg: float = 180.0
## Farbe des Raumanzugs.
@export var suit_color: Color = Color(0.2, 0.25, 0.3)
@export var suit_metallic: float = 0.25
@export var blend_time: float = 0.18
## Geschwindigkeit (m/s), zu der ein Lauf-Clip in Originaltempo passt.
@export var walk_clip_speed: float = 1.6
@export var sprint_clip_speed: float = 4.2
@export var sneak_clip_speed: float = 1.0
## Grenzen für die Abspielgeschwindigkeit (gegen Gleiten und Zeitlupe).
@export var speed_scale_min: float = 0.6
@export var speed_scale_max: float = 1.5

var model_instance: Node3D = null
var skeleton: Skeleton3D = null
var animation_player: AnimationPlayer = null
var _dead: bool = false


func _ready() -> void:
	model_instance = MODEL_SCENE.instantiate() as Node3D
	model_instance.name = "Character"
	model_instance.rotation_degrees.y = model_yaw_deg
	add_child(model_instance)
	skeleton = model_instance.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# Clips aus der Animationsbibliothek übernehmen; Pfade ("Armature/Skeleton3D:Knochen")
	# passen zum Modell, weil beide Skelette gleich aufgebaut sind.
	var source: Node = ANIMATION_SCENE.instantiate()
	var source_player: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	animation_player = AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	model_instance.add_child(animation_player)
	animation_player.root_node = animation_player.get_path_to(model_instance)
	animation_player.add_animation_library(&"", source_player.get_animation_library(&""))
	source.free()
	_apply_suit()
	animation_player.play(CLIP_IDLE)


## Das Basismodell ist ein nackter Körper: Normal- und Rauheitstextur bleiben, die Farbe
## wird durch einen dunklen Raumanzug ersetzt. # ASSET: Platzhalter, bis ein echter Anzug vorliegt.
func _apply_suit() -> void:
	var body: MeshInstance3D = skeleton.get_node_or_null(^"SuperHero_Male") as MeshInstance3D
	if body == null:
		return
	var base: StandardMaterial3D = body.get_active_material(0) as StandardMaterial3D
	if base == null:
		return
	var suit: StandardMaterial3D = base.duplicate() as StandardMaterial3D
	suit.albedo_texture = null
	suit.albedo_color = suit_color
	suit.metallic = suit_metallic
	body.set_surface_override_material(0, suit)


## Wird jeden Physik-Schritt vom Player gerufen. `speed` = waagrechte Geschwindigkeit in m/s.
func set_locomotion(speed: float, sneaking: bool, sprinting: bool, busy: bool) -> void:
	if _dead:
		return
	var clip: StringName = CLIP_IDLE
	var nominal: float = 1.0
	var moving: bool = speed > 0.2
	if busy and not moving:
		clip = CLIP_INTERACT
	elif sneaking:
		clip = CLIP_SNEAK if moving else CLIP_SNEAK_IDLE
		nominal = sneak_clip_speed
	elif sprinting and moving:
		clip = CLIP_SPRINT
		nominal = sprint_clip_speed
	elif moving:
		clip = CLIP_WALK
		nominal = walk_clip_speed
	animation_player.speed_scale = clampf(speed / nominal, speed_scale_min, speed_scale_max) if moving else 1.0
	if animation_player.current_animation != clip:
		animation_player.play(clip, blend_time)


func play_death() -> void:
	_dead = true
	animation_player.speed_scale = 1.0
	animation_player.play(CLIP_DEATH, blend_time)
