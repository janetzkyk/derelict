class_name PlayerAvatar
extends Node3D
## Spielerfigur: männliches Basismodell (Quaternius Universal Base Characters, CC0) mit den
## Clips der Universal Animation Library (CC0). Beide teilen dasselbe UE-Skelett, die Clips
## laufen ohne Retargeting. Der Player ruft nur set_locomotion() / play_death() (call down).

const MODEL_SCENE: PackedScene = preload("res://assets/models/player/Superhero_Male_FullBody.gltf")
const ANIMATION_SCENE: PackedScene = preload("res://assets/models/player/UAL1_Standard.glb")
## Anzug-Stoff (ambientCG Rubber004, CC0) und Rucksack (Quaternius SciFi Essentials, CC0).
const SUIT_NORMAL: Texture2D = preload("res://assets/materials/Rubber004/Rubber004_1K-JPG_NormalGL.jpg")
const SUIT_ROUGHNESS: Texture2D = preload("res://assets/materials/Rubber004/Rubber004_1K-JPG_Roughness.jpg")
const BACKPACK_SCENE: PackedScene = preload("res://assets/models/biotech/ess_Prop_Ammo_Closed.gltf")

const CLIP_IDLE: StringName = &"Idle_Torch"
const CLIP_WALK: StringName = &"Walk"
const CLIP_SPRINT: StringName = &"Sprint"
const CLIP_SNEAK: StringName = &"Crouch_Fwd"
const CLIP_SNEAK_IDLE: StringName = &"Crouch_Idle"
const CLIP_INTERACT: StringName = &"Interact"
const CLIP_DEATH: StringName = &"Death01"
## Wurf: Arm schnellt nach vorn (UAL1 hat keinen eigenen Wurf-Clip).
const CLIP_THROW: StringName = &"Spell_Simple_Shoot"

## Das glTF zeigt nach +Z, der Spieler nach -Z.
@export var model_yaw_deg: float = 180.0
## Farbe des Raumanzugs.
@export var suit_color: Color = Color(0.22, 0.26, 0.3)
@export var suit_metallic: float = 0.25
## Kachelung des Anzugstoffs auf der Körper-UV.
@export var suit_uv_scale: float = 6.0
@export var suit_roughness: float = 0.85
## Rucksack am oberen Rücken: Knochen, Versatz im Figurenraum (+Z = vorn), größte Kante.
@export var backpack_bone: StringName = &"spine_03"
@export var backpack_offset: Vector3 = Vector3(0.0, 0.2, -0.17)
@export var backpack_size: float = 0.42
@export var backpack_tint: Color = Color(0.32, 0.3, 0.27)
## Wurf-Clip: Tempo und wie lange er Vorrang vor der Fortbewegung hat (Sekunden).
@export var throw_clip_speed: float = 1.4
@export var throw_hold_time: float = 0.45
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
var _action_left: float = 0.0
var _backpack: Node3D = null
var _backpack_bone_index: int = -1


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
	_attach_backpack()
	animation_player.play(CLIP_IDLE)


func _process(delta: float) -> void:
	_action_left = maxf(0.0, _action_left - delta)
	_follow_backpack()


## Das Basismodell ist ein nackter Körper: darüber kommt ein Overall aus gummiertem Stoff
## (Normal- und Rauheitsrelief der Rubber-Textur gekachelt, Farbe einheitlich). Nur der Körper bekommt den Anzug, Augen und
## Haare des Modells bleiben unverändert.
func _apply_suit() -> void:
	var body: MeshInstance3D = skeleton.get_node_or_null(^"SuperHero_Male") as MeshInstance3D
	if body == null:
		return
	var suit := StandardMaterial3D.new()
	suit.resource_name = "PlayerSuit"
	suit.albedo_color = suit_color
	suit.normal_enabled = true
	suit.normal_texture = SUIT_NORMAL
	suit.roughness_texture = SUIT_ROUGHNESS
	suit.roughness = suit_roughness
	suit.metallic = suit_metallic
	suit.uv1_scale = Vector3.ONE * suit_uv_scale
	for i: int in body.mesh.get_surface_count():
		body.set_surface_override_material(i, suit)


## Wird jeden Physik-Schritt vom Player gerufen. `speed` = waagrechte Geschwindigkeit in m/s.
func set_locomotion(speed: float, sneaking: bool, sprinting: bool, busy: bool) -> void:
	if _dead or is_acting():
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


## Wurfbewegung (vom Player beim Werfen gerufen); die Fortbewegung übernimmt danach wieder.
func play_throw() -> void:
	if _dead:
		return
	_action_left = throw_hold_time
	animation_player.speed_scale = throw_clip_speed
	animation_player.play(CLIP_THROW, blend_time * 0.5)


## Läuft gerade eine Einmal-Aktion (Wurf)?
func is_acting() -> bool:
	return _action_left > 0.0


## Kleiner Ausrüstungskoffer am oberen Rücken (macht die Figur von oben lesbarer).
func _attach_backpack() -> void:
	_backpack_bone_index = skeleton.find_bone(String(backpack_bone))
	if _backpack_bone_index < 0:
		return
	var holder := Node3D.new()
	holder.name = "Backpack"
	model_instance.add_child(holder)
	var mesh_root: Node3D = BACKPACK_SCENE.instantiate() as Node3D
	holder.add_child(mesh_root)
	var box: AABB = PropFitter._bounds(mesh_root, Transform3D.IDENTITY)
	var longest: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	if longest > 0.0:
		mesh_root.scale = Vector3.ONE * (backpack_size / longest)
		mesh_root.position = -box.get_center() * mesh_root.scale
	PaletteRemap.apply(mesh_root, backpack_tint)
	_backpack = holder
	_follow_backpack()


## Rucksack folgt dem Knochen in der Position, bleibt aber aufrecht zur Figur ausgerichtet.
func _follow_backpack() -> void:
	if _backpack == null or _backpack_bone_index < 0:
		return
	var bone_pos: Vector3 = skeleton.get_bone_global_pose(_backpack_bone_index).origin
	var in_model: Vector3 = model_instance.global_transform.affine_inverse() * (skeleton.global_transform * bone_pos)
	_backpack.position = in_model + backpack_offset
