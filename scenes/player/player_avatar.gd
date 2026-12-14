class_name PlayerAvatar
extends Node3D
## Spielerfigur: Raumanzug „SpaceSuit" (Quaternius Ultimate Modular Men, CC0) mit den Clips der
## Universal Animation Library (CC0). Die Skelette sind verschieden; beide werden beim Import auf
## SkeletonProfileHumanoid umgestellt (BoneMaps in resources/art/retarget/, Rest-Fixer an), die
## Spuren zeigen dann auf "%GeneralSkeleton:<Profilknochen>" und passen auf beide Modelle.
## Der Player ruft nur set_locomotion() / play_death() / play_throw() (call down).

const MODEL_SCENE: PackedScene = preload("res://assets/models/player/spacesuit/quaternius_spacesuit.glb")
const ANIMATION_SCENE: PackedScene = preload("res://assets/models/player/UAL1_Standard.glb")
## Rucksack (Quaternius SciFi Essentials, CC0).
const BACKPACK_SCENE: PackedScene = preload("res://assets/models/biotech/ess_Prop_Ammo_Closed.gltf")
## Materialname des Anzugs -> Palettenfeld (Art Direction 3.1). Nicht gelistete -> bluegray_panel.
const SUIT_TINTS: Dictionary = {
	"SciFi_Main": &"medbay_plastic",
	"SciFi_MainDark": &"anthracite_paint",
	"SciFi_Light_Accent": &"band_ochre",
	"SciFi_Light": &"brushed_steel",
	"Grey": &"rubber",
}

## Silhouetten-Angleich an das Animationsmodell (UAL): Knochen -> Kindknochen, dessen Richtung
## übernommen wird. Die Clips drehen relativ zur Ruhehaltung des UAL-Modells; weicht die
## Ruhehaltung des Anzugs ab (Beine leicht gebeugt/gespreizt, Handgelenk gerade), wird die
## Abweichung in jede Pose mitgenommen (Unterschenkel schleift nach, Hand knickt ab).
const SILHOUETTE_CHAIN: Dictionary = {
	&"LeftUpperLeg": &"LeftLowerLeg", &"LeftLowerLeg": &"LeftFoot",
	&"RightUpperLeg": &"RightLowerLeg", &"RightLowerLeg": &"RightFoot",
	&"LeftUpperArm": &"LeftLowerArm", &"LeftLowerArm": &"LeftHand", &"LeftHand": &"LeftMiddleIntermediate",
	&"RightUpperArm": &"RightLowerArm", &"RightLowerArm": &"RightHand", &"RightHand": &"RightMiddleIntermediate",
	&"LeftThumbMetacarpal": &"LeftThumbProximal", &"LeftThumbProximal": &"LeftThumbDistal",
	&"RightThumbMetacarpal": &"RightThumbProximal", &"RightThumbProximal": &"RightThumbDistal",
}
## Diese Knochen behalten ihre Neigung (Fuß bleibt flach), sie wandern nur mit dem Gelenk und
## werden um die Hochachse in Gehrichtung gedreht (der linke Fuß steht in der Ruhe ~65° nach außen).
const SILHOUETTE_KEEP: Array[StringName] = [&"LeftFoot", &"RightFoot"]
## Fuß -> Unterschenkel. Im Quaternius-Rig sitzt das Fußgelenk an der Ferse auf Bodenhöhe; es wird
## auf Knöchelhöhe (Verhältnis wie am UAL-Modell) entlang des Unterschenkels angehoben. Sonst dreht
## der Fuß um die Ferse, und die Spitze schleift beim Vorschwingen über den Boden.
const ANKLE_CHAIN: Dictionary = {&"LeftFoot": &"LeftLowerLeg", &"RightFoot": &"RightLowerLeg"}
## Hüftgelenke: Das Becken des Anzugs ist in der Ruhe verdreht (rechtes Bein 11 cm vor dem linken).
## Beide Beine werden auf eine gemeinsame Tiefe (Mitte) geschoben, sonst ist jeder Schritt einseitig.
const HIP_PAIR: Array[StringName] = [&"LeftUpperLeg", &"RightUpperLeg"]
## Zehenknochen des Animationsmodells (Fußrichtung); der Anzug hat keine Zehenknochen.
const SOURCE_TOES: Dictionary = {&"LeftFoot": &"LeftToes", &"RightFoot": &"RightToes"}
## Gehen: eigener Clip mit längerem Schritt (Beinschwung verstärkt), damit die Spieler-
## geschwindigkeit ohne Joggen und ohne hektisches Trippeln erreicht wird. Schleichen bleibt beim
## Original: verstärkter Schwung hebt in der Hocke den Standfuß an den Schrittenden vom Boden.
const WALK_BASE_CLIP: StringName = &"Walk"
const STRIDE_BONES: Array[StringName] = [&"LeftUpperLeg", &"RightUpperLeg", &"LeftLowerLeg", &"RightLowerLeg"]

const CLIP_IDLE: StringName = &"Idle_Torch"
const CLIP_WALK: StringName = &"derelict/Walk"
const CLIP_SPRINT: StringName = &"Sprint"
const CLIP_SNEAK: StringName = &"Crouch_Fwd"
const CLIP_SNEAK_IDLE: StringName = &"Crouch_Idle"
const CLIP_INTERACT: StringName = &"Interact"
const CLIP_DEATH: StringName = &"Death01"
## Wurf: Arm schnellt nach vorn. UAL1 hat keinen Wurf-Clip; Grundlage ist ein Zauber-Clip, dessen
## nach hinten abgeknickte Hand (offene Handfläche) durch die lockere Hand aus THROW_HAND_CLIP
## ersetzt wird (Handgelenk gerade, Finger locker). Der fertige Clip liegt in der eigenen Bibliothek „derelict".
const THROW_BASE_CLIP: StringName = &"Spell_Simple_Shoot"
const THROW_HAND_CLIP: StringName = &"Walk"
const CLIP_THROW: StringName = &"derelict/Throw"
const HAND_BONE_SUFFIXES: Array[String] = ["Hand", "Thumb", "Index", "Middle", "Ring", "Little"]

## Nach dem Retargeting (Profil-Konvention) blickt die Figur nach +Z; der Spieler schaut nach -Z,
## daher 180° Drehung. Rucksack-Versatz liegt im gedrehten Modellraum und dreht mit.
@export var model_yaw_deg: float = 180.0
## Höhe der Figur in Metern (das glTF wird beim Laden darauf skaliert, Helm eingeschlossen).
@export var target_height: float = 1.8
## Ruhehaltung von Beinen, Armen, Händen und Daumen beim Laden an das Animationsmodell angleichen.
@export var match_source_silhouette: bool = true
## Rucksack am oberen Rücken: Knochen, Versatz im Figurenraum (+Z = vorn), größte Kante.
@export var backpack_bone: StringName = &"UpperChest"
@export var backpack_offset: Vector3 = Vector3(0.0, 0.2, -0.17)
@export var backpack_size: float = 0.42
@export var backpack_tint: Color = Color(0.32, 0.3, 0.27)
## Wurf-Clip: Tempo und wie lange er Vorrang vor der Fortbewegung hat (Sekunden).
@export var throw_clip_speed: float = 1.4
@export var throw_hold_time: float = 0.45
@export var blend_time: float = 0.18
## Geh-Clip: Verstärkung des Beinschwungs (1 = Original). Längerer Schritt statt höherer Kadenz.
@export var walk_stride_scale: float = 1.3
## Geschwindigkeit (m/s), zu der ein Lauf-Clip in Originaltempo passt (gemessen am Anzug: Tempo
## des aufliegenden Fußpunkts nach hinten). Weichen sie ab, rutscht der Fuß über den Boden.
## Sprint: Der UAL-Sprint ist ein sehr schneller Lauf (~8,8 m/s); voll angepasst wirkte er bei
## 5,5 m/s wie Zeitlupe, 7,5 ist der Kompromiss (Kadenz ~130/min, kurzer Rest-Rutsch beim Aufsetzen).
@export var walk_clip_speed: float = 1.3
@export var sprint_clip_speed: float = 7.5
@export var sneak_clip_speed: float = 0.8
## Grenzen für die Abspielgeschwindigkeit (gegen Zeitlupe und Hektik).
@export var speed_scale_min: float = 0.6
@export var speed_scale_max: float = 2.1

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
	_conform_to_profile()
	# Clips aus der Animationsbibliothek übernehmen; nach dem Retargeting zeigen die Spuren auf
	# "%GeneralSkeleton:<Profilknochen>", das Modell hat denselben eindeutigen Skelettnamen.
	var source: Node = ANIMATION_SCENE.instantiate()
	if match_source_silhouette:
		var source_skeleton: Skeleton3D = source.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		_match_silhouette(source_skeleton)
	_fit_height()
	var source_player: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	animation_player = AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	model_instance.add_child(animation_player)
	animation_player.root_node = animation_player.get_path_to(model_instance)
	animation_player.add_animation_library(&"", source_player.get_animation_library(&""))
	source.free()
	_build_throw_clip()
	_build_stride_clip(WALK_BASE_CLIP, CLIP_WALK, walk_stride_scale, STRIDE_BONES)
	_apply_suit()
	_attach_backpack()
	animation_player.play(CLIP_IDLE)


func _process(delta: float) -> void:
	_action_left = maxf(0.0, _action_left - delta)
	_follow_backpack()


## Anzug-Materialien auf die Palette umstellen: je Quellmaterial ein Grundmaterial-Ton, Albedo-
## Grenzen und Entsättigung übernimmt PaletteRemap (keine Grün-/Cyan-Töne aus dem Original).
func _apply_suit() -> void:
	var palette: ArtPalette = ArtPalette.current()
	for node: Node in model_instance.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		for i: int in mesh_instance.mesh.get_surface_count():
			var source: Material = mesh_instance.get_active_material(i)
			var field: StringName = SUIT_TINTS.get(source.resource_name if source != null else "", &"bluegray_panel")
			mesh_instance.set_surface_override_material(i, PaletteRemap.remap_material(source, palette.get(field) as Color))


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


## Skaliert das Modell auf `target_height` (Helm eingeschlossen, gemessen an den Vertices der Ruhepose).
func _fit_height() -> void:
	var scan: Dictionary = _scan_rest(skeleton)
	var low: float = scan["low"]
	var high: float = scan["high"]
	if high > low:
		model_instance.scale = Vector3.ONE * (target_height / (high - low))


## Vertices der Ruhepose eines Skeletts: tiefster/höchster Punkt und Schwerpunkt je Knochen. Die
## Meshes sind geskinnt (ihre AABB liegt im Bind-Raum); jeder Vertex zählt zum Knochen mit dem
## größten Gewicht (beim Laden, ca. 6.000 Vertices).
static func _scan_rest(skel: Skeleton3D) -> Dictionary:
	var low: float = INF
	var high: float = -INF
	var sums: Dictionary = {}
	var counts: Dictionary = {}
	for node: Node in skel.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		var skin: Skin = mesh_instance.skin
		if skin == null:
			continue
		var bind_xf: Array[Transform3D] = []
		var bind_bone: PackedInt32Array = PackedInt32Array()
		for b: int in skin.get_bind_count():
			var bone: int = skin.get_bind_bone(b)
			if skin.get_bind_name(b) != &"":
				bone = skel.find_bone(String(skin.get_bind_name(b)))
			bind_bone.append(bone)
			bind_xf.append(skel.get_bone_global_rest(bone) * skin.get_bind_pose(b) if bone >= 0 else Transform3D.IDENTITY)
		for s: int in mesh_instance.mesh.get_surface_count():
			var arrays: Array = mesh_instance.mesh.surface_get_arrays(s)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per_vertex: int = bones.size() / maxi(vertices.size(), 1)
			for v: int in vertices.size():
				var best: int = v * per_vertex
				for k: int in range(v * per_vertex, (v + 1) * per_vertex):
					if weights[k] > weights[best]:
						best = k
				var p: Vector3 = bind_xf[bones[best]] * vertices[v]
				low = minf(low, p.y)
				high = maxf(high, p.y)
				var bone_index: int = bind_bone[bones[best]]
				sums[bone_index] = sums.get(bone_index, Vector3.ZERO) + p
				counts[bone_index] = counts.get(bone_index, 0) + 1
	var centroids: Dictionary = {}
	for bone_index: int in sums:
		centroids[bone_index] = sums[bone_index] / float(counts[bone_index])
	return {"low": low, "high": high, "centroids": centroids}


## Das Quaternius-Rig weicht von der Profil-Hierarchie ab (Beine an „Body", Füße als IK-Ziele an
## „Root"). Die Clips enthalten lokale Drehungen relativ zum Profil-Elternknochen, deshalb wird
## jeder Profilknochen an seinen Profil-Eltern gehängt; die globale Ruhepose (und damit das
## Skinning) bleibt gleich.
func _conform_to_profile() -> void:
	var profile := SkeletonProfileHumanoid.new()
	for i: int in profile.bone_size:
		var bone_name: StringName = profile.get_bone_name(i)
		var parent_name: StringName = profile.get_bone_parent(i)
		var bone: int = skeleton.find_bone(String(bone_name))
		var parent: int = skeleton.find_bone(String(parent_name))
		if bone < 0 or parent < 0 or skeleton.get_bone_parent(bone) == parent:
			continue
		var global_rest: Transform3D = skeleton.get_bone_global_rest(bone)
		skeleton.set_bone_parent(bone, parent)
		skeleton.set_bone_rest(bone, skeleton.get_bone_global_rest(parent).affine_inverse() * global_rest)
		skeleton.reset_bone_pose(bone)


## Gleicht die Ruhehaltung des Anzugs an die des Animationsmodells an (Laufzeit-„Fix Silhouette"
## für die Beine, deren Import-Fix wegen der Fuß-IK-Knochen an „Root" nicht geht, plus Hände und
## Daumen). Für jeden Knochen entsteht eine starre Abbildung M (alte Ruhelage -> neue): die Rest-
## Drehungen (Profil-Achsen) bleiben, die Gelenke wandern, die Skin-Bindungen werden so umgerechnet,
## dass das Mesh in der neuen Ruhehaltung steht. Die Clips liefern damit dieselbe Haltung wie am UAL.
## Dazu Beine/Füße: Hüftgelenke auf gleiche Tiefe, Fußgelenk auf Knöchelhöhe, Füße in Gehrichtung.
func _match_silhouette(source: Skeleton3D) -> void:
	var count: int = skeleton.get_bone_count()
	var old_rest: Array[Transform3D] = []
	for i: int in count:
		old_rest.append(skeleton.get_bone_global_rest(i))
	# Drehpunkte in der alten Ruhelage (meist das Gelenk selbst, beim Fuß der Knöchel) und
	# Verschiebungen (Hüftgelenke); die Fußdrehung um die Hochachse.
	var pivots: Array[Vector3] = []
	for i: int in count:
		pivots.append(old_rest[i].origin)
	var shifts: Dictionary = {}
	var foot_turns: Dictionary = {}
	_prepare_legs(source, old_rest, pivots, shifts, foot_turns)
	var maps: Array[Transform3D] = []
	maps.resize(count)
	var new_rest: Array[Transform3D] = []
	new_rest.resize(count)
	var stack: Array[int] = []
	stack.append_array(skeleton.get_parentless_bones())
	while not stack.is_empty():
		var i: int = stack.pop_back()
		var parent: int = skeleton.get_bone_parent(i)
		var parent_map: Transform3D = maps[parent] if parent >= 0 else Transform3D.IDENTITY
		var bone_name: StringName = skeleton.get_bone_name(i)
		var new_joint: Vector3 = parent_map * pivots[i] + (shifts.get(bone_name, Vector3.ZERO) as Vector3)
		var rot: Basis = parent_map.basis
		if SILHOUETTE_KEEP.has(bone_name):
			rot = foot_turns.get(bone_name, Basis.IDENTITY)
		elif SILHOUETTE_CHAIN.has(bone_name):
			rot = _silhouette_turn(source, i, bone_name, pivots, parent_map.basis) * parent_map.basis
		maps[i] = Transform3D(rot, new_joint - rot * pivots[i])
		new_rest[i] = Transform3D(old_rest[i].basis, new_joint)
		stack.append_array(skeleton.get_bone_children(i))
	for i: int in count:
		var parent: int = skeleton.get_bone_parent(i)
		var local: Transform3D = new_rest[parent].affine_inverse() * new_rest[i] if parent >= 0 else new_rest[i]
		skeleton.set_bone_rest(i, local)
		skeleton.reset_bone_pose(i)
	for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		if mesh_instance.skin == null:
			continue
		# Eigene Kopie: die Skin-Ressource gehört dem importierten Modell (sonst doppelt angewandt).
		var skin: Skin = mesh_instance.skin.duplicate() as Skin
		for b: int in skin.get_bind_count():
			var bone: int = skin.get_bind_bone(b)
			if skin.get_bind_name(b) != &"":
				bone = skeleton.find_bone(String(skin.get_bind_name(b)))
			if bone < 0:
				continue
			skin.set_bind_pose(b, new_rest[bone].affine_inverse() * maps[bone] * old_rest[bone] * skin.get_bind_pose(b))
		mesh_instance.skin = skin
	# Hüfthöhe der Clips (Bewegungsmaßstab der Hüftspur) = Hüfte über der Sohle in der neuen Ruhe:
	# Im Stand steht die Sohle dann auf dem Boden (Figurenursprung).
	var hips: int = skeleton.find_bone("Hips")
	if hips >= 0:
		skeleton.motion_scale = skeleton.get_bone_global_rest(hips).origin.y - float(_scan_rest(skeleton)["low"])


## Bein-Korrekturen für _match_silhouette (alles in der alten Ruhelage): Hüftgelenke auf gemeinsame
## Tiefe, Fuß-Drehpunkt auf Knöchelhöhe, Fußdrehung um die Hochachse in Richtung der Quell-Zehen.
func _prepare_legs(source: Skeleton3D, old_rest: Array[Transform3D], pivots: Array[Vector3], shifts: Dictionary, foot_turns: Dictionary) -> void:
	var hip_bones: Array[int] = []
	for bone_name: StringName in HIP_PAIR:
		hip_bones.append(skeleton.find_bone(String(bone_name)))
	if not hip_bones.has(-1):
		var mid_z: float = (old_rest[hip_bones[0]].origin.z + old_rest[hip_bones[1]].origin.z) * 0.5
		for k: int in HIP_PAIR.size():
			shifts[HIP_PAIR[k]] = Vector3(0.0, 0.0, mid_z - old_rest[hip_bones[k]].origin.z)
	var scan: Dictionary = _scan_rest(skeleton)
	var src_low: float = _scan_rest(source)["low"]
	var src_hip: int = source.find_bone(String(HIP_PAIR[0]))
	var my_hip: int = hip_bones[0]
	if src_hip < 0 or my_hip < 0:
		return
	# Knöchelhöhe im Verhältnis zur Beinlänge (Hüftgelenk über Sohle) wie am Animationsmodell.
	var leg_ratio: float = (old_rest[my_hip].origin.y - float(scan["low"])) / (source.get_bone_global_rest(src_hip).origin.y - src_low)
	for foot_name: StringName in ANKLE_CHAIN:
		var foot: int = skeleton.find_bone(String(foot_name))
		var knee: int = skeleton.find_bone(String(ANKLE_CHAIN[foot_name]))
		var src_foot: int = source.find_bone(String(foot_name))
		var src_toes: int = source.find_bone(String(SOURCE_TOES[foot_name]))
		if foot < 0 or knee < 0 or src_foot < 0:
			continue
		var heel: Vector3 = old_rest[foot].origin
		var knee_pos: Vector3 = old_rest[knee].origin
		var ankle_y: float = float(scan["low"]) + (source.get_bone_global_rest(src_foot).origin.y - src_low) * leg_ratio
		if ankle_y > heel.y and knee_pos.y > ankle_y:
			pivots[foot] = heel.lerp(knee_pos, (ankle_y - heel.y) / (knee_pos.y - heel.y))
		# Fußrichtung: vom Fersengelenk zum Schwerpunkt der Fuß-Vertices, waagrecht.
		var centroids: Dictionary = scan["centroids"]
		if src_toes < 0 or not centroids.has(foot):
			continue
		var mine: Vector3 = (centroids[foot] as Vector3) - heel
		var theirs: Vector3 = source.get_bone_global_rest(src_toes).origin - source.get_bone_global_rest(src_foot).origin
		var turn: float = atan2(theirs.x, theirs.z) - atan2(mine.x, mine.z)
		foot_turns[foot_name] = Basis(Vector3.UP, wrapf(turn, -PI, PI))


## Zusatzdrehung, die den (schon vom Eltern mitgedrehten) Knochen auf die Richtung des Quell-
## Knochens legt (kürzester Bogen; die Handschuhfinger des Anzugs liegen zu eng für eine Verdrehung).
func _silhouette_turn(source: Skeleton3D, bone: int, bone_name: StringName, pivots: Array[Vector3], parent_basis: Basis) -> Basis:
	var child: int = skeleton.find_bone(String(SILHOUETTE_CHAIN[bone_name]))
	var src: int = source.find_bone(String(bone_name))
	var src_child: int = source.find_bone(String(SILHOUETTE_CHAIN[bone_name]))
	if child < 0 or src < 0 or src_child < 0:
		return Basis.IDENTITY
	var dir: Vector3 = (parent_basis * (pivots[child] - pivots[bone])).normalized()
	var target: Vector3 = (source.get_bone_global_rest(src_child).origin - source.get_bone_global_rest(src).origin).normalized()
	return Basis(Quaternion(dir, target))


## Geh-Clip: Kopie des Original-Clips mit verstärktem Beinschwung (Abweichung jeder
## Beindrehung vom Mittel des Clips mal `stride_scale`). Längere Schritte, damit die Spieler-
## geschwindigkeit mit natürlicher Kadenz erreicht wird, und mehr Kniebeugung beim Vorschwingen
## (der Fuß hebt ab, statt über den Boden zu streifen).
func _build_stride_clip(base_clip: StringName, clip: StringName, stride_scale: float, bones: Array[StringName]) -> void:
	var base: Animation = animation_player.get_animation(base_clip)
	if base == null:
		return
	var anim: Animation = base.duplicate(true) as Animation
	for t: int in anim.get_track_count():
		if anim.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		if not bones.has(StringName(anim.track_get_path(t).get_concatenated_subnames())):
			continue
		var keys: int = anim.track_get_key_count(t)
		if keys == 0:
			continue
		# Mittlere Drehung (Vorzeichen an den ersten Schlüssel angeglichen).
		var first: Quaternion = anim.track_get_key_value(t, 0)
		var sum := Quaternion(0.0, 0.0, 0.0, 0.0)
		for k: int in keys:
			var q: Quaternion = anim.track_get_key_value(t, k)
			if q.dot(first) < 0.0:
				q = -q
			sum = sum + q
		var mean: Quaternion = sum.normalized()
		for k: int in keys:
			var delta: Quaternion = mean.inverse() * (anim.track_get_key_value(t, k) as Quaternion)
			if delta.w < 0.0:
				delta = -delta
			anim.track_set_key_value(t, k, (mean * (delta.log() * stride_scale).exp()).normalized())
	_own_library().add_animation(clip.get_slice("/", 1), anim)


## Eigene Animationsbibliothek „derelict" (die importierte bleibt unverändert).
func _own_library() -> AnimationLibrary:
	var library_name: StringName = StringName(CLIP_THROW.get_slice("/", 0))
	if not animation_player.has_animation_library(library_name):
		animation_player.add_animation_library(library_name, AnimationLibrary.new())
	return animation_player.get_animation_library(library_name)


## Wurf-Clip: Kopie von THROW_BASE_CLIP; die Drehspuren von Händen und Fingern werden durch den
## ersten Schlüssel aus THROW_HAND_CLIP ersetzt (lokale Drehungen relativ zum Unterarm, passen also
## auf jede Armhaltung). Eigene Bibliothek, die importierte bleibt unverändert.
func _build_throw_clip() -> void:
	var base: Animation = animation_player.get_animation(THROW_BASE_CLIP)
	var hands: Animation = animation_player.get_animation(THROW_HAND_CLIP)
	if base == null or hands == null:
		return
	var throw: Animation = base.duplicate(true) as Animation
	for t: int in throw.get_track_count():
		if throw.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var path: NodePath = throw.track_get_path(t)
		if not _is_hand_bone(path.get_concatenated_subnames()):
			continue
		var source_track: int = hands.find_track(path, Animation.TYPE_ROTATION_3D)
		if source_track < 0 or hands.track_get_key_count(source_track) == 0:
			continue
		var relaxed: Quaternion = hands.track_get_key_value(source_track, 0)
		var bone_name: String = path.get_concatenated_subnames()
		if bone_name.ends_with("Hand"):
			# Handgelenk gerade in Verlängerung des Unterarms (Ruhehaltung), Finger locker gebeugt.
			relaxed = skeleton.get_bone_rest(skeleton.find_bone(bone_name)).basis.get_rotation_quaternion()
		for k: int in range(throw.track_get_key_count(t) - 1, 0, -1):
			throw.track_remove_key(t, k)
		throw.track_set_key_value(t, 0, relaxed)
	_own_library().add_animation(CLIP_THROW.get_slice("/", 1), throw)


func _is_hand_bone(bone_name: String) -> bool:
	for side: String in ["Left", "Right"]:
		if bone_name.begins_with(side):
			for part: String in HAND_BONE_SUFFIXES:
				if bone_name.substr(side.length()).begins_with(part):
					return true
	return false
