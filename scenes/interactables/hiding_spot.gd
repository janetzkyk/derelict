class_name HidingSpot
extends Interactable
## Spind, in dem sich der Spieler verstecken kann. Lokale +Z-Achse ist die Vorderseite.
## Drinnen sendet der Spieler nur ein leises Atemgeräusch (0,02). Atmen und Herzschlag
## hört nur der Spieler, und nur solange er im Spind sitzt (Ein-/Ausblenden).
## Leuchtstreifen und Griff an der Tür machen Spinde im Dunkeln erkennbar.
## Ein suchendes Alien findet den Spieler nur, wenn es diesen Spind gezielt prüft.
## Korpus und Tür werden zur Laufzeit als echte Geometrie gebaut: Der Korpus ist vorn
## offen und hat Innenwände, Ablage und Hakenleiste, die Tür hat echte Lüftungsschlitze.
## So sieht die Ego-Kamera im Spind den Innenraum, und Raumlicht fällt durch die Schlitze.

signal entered(player: Player)
signal exited(player: Player)
signal checked(by: Node, found: bool)

const DOOR_OPEN_ANGLE_DEG: float = -105.0
const DOOR_OPEN_TIME: float = 0.18
const DOOR_HOLD_TIME: float = 0.35
const DOOR_CLOSE_TIME: float = 0.25
## Abstand vor dem Spind, an dem der Spieler aussteigt bzw. das Alien steht.
const FRONT_DISTANCE: float = 0.95
const PROMPT_DISTANCE: float = 0.6
## Abstand vor der Vorderkante, an dem Spieler/Alien bei tiefen Verstecken stehen (P3-08).
const FRONT_CLEARANCE: float = 0.8
## Lautstärke, ab der ein ausgeblendeter Loop als stumm gilt.
const SILENT_DB: float = -60.0
## Hakenleiste unter der Ablage: Querschnitt der Leiste, Größe und Anzahl der Haken.
const HOOK_RAIL_SIZE: float = 0.02
const HOOK_SIZE: Vector3 = Vector3(0.015, 0.07, 0.04)
const HOOK_COUNT: int = 3
## Abstand der Hakenleiste unter der Ablage.
const HOOK_RAIL_DROP: float = 0.05

## ANNAHME: Die Spindtür macht beim Öffnen/Schließen ein leises Geräusch.
@export var enter_noise: float = 0.12
## Leiser einsteigen, wenn der Spieler dabei schleicht (Strg halten).
@export var enter_noise_sneak: float = 0.04
@export var breath_noise: float = 0.02
@export var breath_interval: float = 2.5
## Erster Atemzug kurz nach dem Einsteigen.
@export var first_breath_delay: float = 0.8
## Atem- und Herzschlag-Loop (nur im Spind hörbar). Die Atem-Aufnahme ist sehr leise
## abgemischt und wird deshalb angehoben.
@export var breathing_stream: AudioStream
@export var breathing_volume_db: float = 19.0
@export var heartbeat_stream: AudioStream
@export var heartbeat_volume_db: float = -14.0
@export var loop_fade_in: float = 1.2
@export var loop_fade_out: float = 0.6
## Erkennungsmerkmale: Leuchtstreifen oben an der Tür und Griff.
@export var status_light_color: Color = Color(1.0, 0.69, 0.0)
@export var status_light_energy: float = 1.2
@export var handle_color: Color = Color(1.0, 0.7, 0.2)
@export var handle_energy: float = 0.8
## Material für Korpus und Tür (vom Level gesetzt). Leer = Graubox-Platzhalter.
@export var body_material: Material
## P3-08: Versteckart (Gestalt, Lärm, Sinne). Leer = Spind wie in Phase 1/2.
@export var data: HidingSpotData

@export_group("Geometry")
## Außenmaße des Korpus (Breite, Höhe, Tiefe). Muss zur Kollisionsbox passen.
@export var body_size: Vector3 = Vector3(1.0, 2.1, 0.8)
## Blechstärke von Korpus-Wänden, Boden, Decke und Ablage.
@export var wall_thickness: float = 0.03
## Türblatt (Breite, Höhe, Stärke).
@export var door_size: Vector3 = Vector3(0.96, 2.0, 0.05)
## Ablage oben im Spind (Höhe über dem Boden, Tiefe von der Rückwand).
@export var shelf_height: float = 1.86
@export var shelf_depth: float = 0.28

@export_group("Vent slits")
@export var slit_count: int = 6
@export var slit_width: float = 0.62
@export var slit_height: float = 0.04
## Abstand von Schlitz zu Schlitz (Unterkante zu Unterkante).
@export var slit_pitch: float = 0.075
## Unterkante des untersten Schlitzes über dem Boden (Augenhöhe liegt im Schlitzband).
@export var slit_bottom: float = 1.36

@export_group("Interior light")
## Schwaches Restlicht im Spind, damit Wände und Tür-Innenseite gerade noch erkennbar sind.
@export var interior_light_color: Color = Color(0.55, 0.65, 0.75)
@export var interior_light_energy: float = 0.2
@export var interior_light_range: float = 1.1
@export var interior_light_height: float = 1.5

var occupant: Player = null

var _breath_timer: float = 0.0
var _anim: Tween
var _breathing: AudioStreamPlayer
var _heartbeat: AudioStreamPlayer
var _loop_fade: Tween
var _interior_light: OmniLight3D

## Gebaute Meshes, geteilt von allen Spinden mit gleichen Maßen.
static var _mesh_cache: Dictionary = {}

@onready var _door_pivot: Node3D = $DoorPivot
@onready var _door_mesh: MeshInstance3D = $DoorPivot/DoorMesh
@onready var _body: StaticBody3D = $Body
@onready var _body_mesh: MeshInstance3D = $Body/MeshInstance3D
@onready var _audio: AudioStreamPlayer3D = $Audio


func _ready() -> void:
	add_to_group(&"hiding_spots")
	_apply_data()
	var material: Material = body_material if body_material != null else GrayboxMaterials.locker()
	_body_mesh.mesh = _get_body_mesh()
	_door_mesh.mesh = _get_door_mesh()
	_body_mesh.material_override = material
	_door_mesh.material_override = _glass_material() if data != null and data.glass_door else material
	_interior_light = _make_interior_light()
	($DoorPivot/StatusLight as MeshInstance3D).material_override = GrayboxMaterials.emissive(status_light_color, status_light_energy)
	($DoorPivot/Handle as MeshInstance3D).material_override = GrayboxMaterials.emissive(handle_color, handle_energy)
	_audio.stream = Sfx.locker()
	# Eigener Atem und Herzschlag: nicht positionsabhängig, nur für den Spieler.
	_breathing = _make_loop_player(breathing_stream)
	_heartbeat = _make_loop_player(heartbeat_stream)


func _physics_process(delta: float) -> void:
	if occupant == null:
		return
	_breath_timer -= delta
	if _breath_timer <= 0.0:
		_breath_timer = breath_interval
		StimulusBus.emit_sound(global_position, breath_noise * occupant.get_breath_factor(), occupant, true, "breath")


func get_prompt(player: Player) -> String:
	if occupant == player:
		return tr(data.leave_prompt_key if data != null else &"PROMPT_LEAVE_HIDE")
	return tr(data.prompt_key if data != null else &"PROMPT_HIDE")


func can_interact(player: Player) -> bool:
	return occupant == null or occupant == player


func interact(player: Player) -> void:
	super.interact(player)
	if occupant == player:
		occupant = null
		_interior_light.visible = false
		_fade_loops(false)
		_swing_door()
		player.exit_hiding(self)
		exited.emit(player)
	elif occupant == null:
		occupant = player
		_interior_light.visible = true
		_breath_timer = first_breath_delay
		_fade_loops(true)
		_swing_door()
		var noise: float = enter_noise_sneak if player.is_sneaking() else enter_noise
		StimulusBus.emit_sound(global_position, noise, player, true, "locker")
		player.enter_hiding(self)
		entered.emit(player)


## Wird von einem suchenden Alien aufgerufen. Gibt true zurück, wenn jemand drin war.
func check_by(by: Node) -> bool:
	_swing_door()
	var found: bool = occupant != null
	if found:
		_fade_loops(false)   # entdeckt: Herzschlag bricht ab
	checked.emit(by, found)
	return found


func get_interaction_position() -> Vector3:
	return get_front_position(PROMPT_DISTANCE)


## Punkt vor dem Spind (hier steigt der Spieler aus, hier steht das Alien beim Prüfen).
func get_front_position(distance: float = FRONT_DISTANCE) -> Vector3:
	# P3-08: tiefere Arten (Bett, Kiste) brauchen mehr Abstand bis zum begehbaren Boden.
	if distance == FRONT_DISTANCE and get_kind() != HidingSpotData.Kind.LOCKER:
		distance = maxf(FRONT_DISTANCE, body_size.z * 0.5 + FRONT_CLEARANCE)
	return global_position + global_basis.z * distance


func get_facing() -> Vector3:
	return global_basis.z


## Innenraum in lokalen Koordinaten (Ursprung = Bodenmitte, +Z = Tür). Für die Ego-Kamera.
func get_interior_bounds() -> AABB:
	var t: float = wall_thickness
	if get_kind() == HidingSpotData.Kind.BED:
		var half: Vector3 = body_size * 0.5
		return AABB(Vector3(-half.x + 0.1, 0.05, -half.z + 0.05), Vector3(body_size.x - 0.2, data.bed_height - 0.15, body_size.z - 0.05))
	var lo := Vector3(-body_size.x * 0.5 + t, t, -body_size.z * 0.5 + t)
	var door_inner: float = _door_pivot.position.z - door_size.z * 0.5
	var hi := Vector3(body_size.x * 0.5 - t, body_size.y - t, door_inner)
	return AABB(lo, hi - lo)


## Kollision des Korpus (die Sichtprüfung aus dem Spind heraus ignoriert sie).
func get_body_rid() -> RID:
	return _body.get_rid()


## Ist gerade Atmen/Herzschlag hörbar? (für Tests)
func is_heartbeat_playing() -> bool:
	return _heartbeat != null and _heartbeat.playing


func _make_loop_player(stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = Sfx.SFX_BUS
	player.volume_db = SILENT_DB
	add_child(player)
	return player


## Blendet Atmen und Herzschlag ein (Spieler steigt ein) oder aus (steigt aus).
func _fade_loops(fade_in: bool) -> void:
	if _loop_fade != null and _loop_fade.is_valid():
		_loop_fade.kill()
	_loop_fade = create_tween().set_parallel(true)
	for pair: Array in [[_breathing, breathing_volume_db], [_heartbeat, heartbeat_volume_db]]:
		var player: AudioStreamPlayer = pair[0] as AudioStreamPlayer
		if player.stream == null:
			continue
		if fade_in:
			if not player.playing:
				player.volume_db = SILENT_DB
				player.play()
			_loop_fade.tween_property(player, "volume_db", float(pair[1]), loop_fade_in)
		else:
			_loop_fade.tween_property(player, "volume_db", SILENT_DB, loop_fade_out)
	if not fade_in:
		_loop_fade.chain().tween_callback(_stop_loops)


func _stop_loops() -> void:
	_breathing.stop()
	_heartbeat.stop()


func _swing_door() -> void:
	_audio.play()
	if get_kind() == HidingSpotData.Kind.BED:
		return
	if _anim != null and _anim.is_valid():
		_anim.kill()
	_anim = create_tween()
	_anim.tween_property(_door_pivot, "rotation:y", deg_to_rad(DOOR_OPEN_ANGLE_DEG), DOOR_OPEN_TIME)
	_anim.tween_interval(DOOR_HOLD_TIME)
	_anim.tween_callback(_play_close_sound)
	_anim.tween_property(_door_pivot, "rotation:y", 0.0, DOOR_CLOSE_TIME)


## Spindtür fällt zu (eigener Klang, gleiche Position wie das Öffnen).
func _play_close_sound() -> void:
	Sfx.play_at(self, Sfx.locker_close(), _audio.global_position, _audio.volume_db)


func _make_interior_light() -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "InteriorLight"
	light.light_color = interior_light_color
	light.light_energy = interior_light_energy
	light.omni_range = interior_light_range
	light.shadow_enabled = false
	light.visible = false
	add_child(light)
	light.position = Vector3(0.0, interior_light_height, 0.0)
	return light


## Korpus als vorn offene Blechkiste (Mesh-Ursprung = Mitte des Korpus, wie die Box vorher).
func _get_body_mesh() -> ArrayMesh:
	if get_kind() == HidingSpotData.Kind.BED:
		return _get_bed_mesh()
	var key: String = "body_%s_%s_%s_%s" % [body_size, wall_thickness, shelf_height, shelf_depth]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var s: Vector3 = body_size
	var h: Vector3 = s * 0.5
	var t: float = wall_thickness
	var inner_w: float = s.x - 2.0 * t
	var boxes: Array[AABB] = []
	# Rückwand zwischen den Seitenwänden, Seitenwände über die volle Tiefe, Decke, Boden
	boxes.append(_box_at(Vector3(0.0, 0.0, -h.z + t * 0.5), Vector3(inner_w, s.y, t)))
	for side: float in [-1.0, 1.0]:
		boxes.append(_box_at(Vector3(side * (h.x - t * 0.5), 0.0, 0.0), Vector3(t, s.y, s.z)))
	for up: float in [-1.0, 1.0]:
		boxes.append(_box_at(Vector3(0.0, up * (h.y - t * 0.5), t * 0.5), Vector3(inner_w, t, s.z - t)))
	# Ablage oben an der Rückwand, darunter eine Hakenleiste mit Haken.
	var shelf_y: float = shelf_height - h.y
	var shelf_z: float = -h.z + t + shelf_depth * 0.5
	boxes.append(_box_at(Vector3(0.0, shelf_y, shelf_z), Vector3(inner_w, t, shelf_depth)))
	var rail_y: float = shelf_y - HOOK_RAIL_DROP
	var rail_z: float = -h.z + t + HOOK_RAIL_SIZE * 0.5
	boxes.append(_box_at(Vector3(0.0, rail_y, rail_z), Vector3(inner_w, HOOK_RAIL_SIZE, HOOK_RAIL_SIZE)))
	for i: int in HOOK_COUNT:
		var x: float = inner_w * (float(i + 1) / float(HOOK_COUNT + 1) - 0.5)
		boxes.append(_box_at(Vector3(x, rail_y - HOOK_SIZE.y * 0.5, rail_z + HOOK_SIZE.z * 0.5), HOOK_SIZE))
	var mesh: ArrayMesh = _merge_boxes(boxes)
	_mesh_cache[key] = mesh
	return mesh


## Türblatt mit echten Schlitzen: unteres und oberes Feld, zwei Holme seitlich der
## Schlitze und Stege zwischen den Schlitzen (Mesh-Ursprung = Mitte des Türblatts).
func _get_door_mesh() -> ArrayMesh:
	var center_y: float = _door_mesh.position.y
	var key: String = "door_%s_%s_%s_%s_%s_%s_%s" % [door_size, slit_count, slit_width, slit_height, slit_pitch, slit_bottom, center_y]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var h: Vector3 = door_size * 0.5
	var d: float = door_size.z
	if slit_count <= 0:
		var plain: ArrayMesh = _merge_boxes([_box_at(Vector3.ZERO, door_size)])
		_mesh_cache[key] = plain
		return plain
	var band_lo: float = slit_bottom - center_y
	var band_hi: float = band_lo + float(slit_count - 1) * slit_pitch + slit_height
	var half_slit: float = slit_width * 0.5
	var stile_w: float = h.x - half_slit
	var band_h: float = band_hi - band_lo
	var boxes: Array[AABB] = []
	boxes.append(_box_at(Vector3(0.0, (-h.y + band_lo) * 0.5, 0.0), Vector3(door_size.x, band_lo + h.y, d)))
	boxes.append(_box_at(Vector3(0.0, (band_hi + h.y) * 0.5, 0.0), Vector3(door_size.x, h.y - band_hi, d)))
	for side: float in [-1.0, 1.0]:
		boxes.append(_box_at(Vector3(side * (half_slit + stile_w * 0.5), (band_lo + band_hi) * 0.5, 0.0), Vector3(stile_w, band_h, d)))
	var bar_h: float = slit_pitch - slit_height
	for i: int in slit_count - 1:
		var y: float = band_lo + float(i) * slit_pitch + slit_height + bar_h * 0.5
		boxes.append(_box_at(Vector3(0.0, y, 0.0), Vector3(slit_width, bar_h, d)))
	var mesh: ArrayMesh = _merge_boxes(boxes)
	_mesh_cache[key] = mesh
	return mesh


# --- Versteckarten (P3-08) -----------------------------------------------------------

func get_kind() -> HidingSpotData.Kind:
	return data.kind if data != null else HidingSpotData.Kind.LOCKER


## Wirksam gegen alle Sinne dieses Aliens? Ohne Daten: Spind (Gehör und Sicht).
func is_effective_against(alien_data: AlienData) -> bool:
	var senses: Array[StringName] = alien_data.get_senses()
	if data == null:
		for sense: StringName in senses:
			if sense not in [HidingSpotData.SENSE_HEARING, HidingSpotData.SENSE_SIGHT]:
				return false
		return true
	return data.is_effective_against(senses)


## Übernimmt Werte und Gestalt aus data; ohne Daten bleibt der Spind unverändert.
func _apply_data() -> void:
	if data == null:
		return
	enter_noise = data.enter_noise
	enter_noise_sneak = data.enter_noise_sneak
	breath_noise = data.breath_noise
	interior_light_color = data.interior_light_color
	if data.kind == HidingSpotData.Kind.LOCKER:
		return
	body_size = data.body_size
	door_size = data.door_size
	slit_count = data.slit_count
	slit_bottom = data.slit_bottom
	shelf_height = body_size.y - 0.24
	shelf_depth = minf(shelf_depth, body_size.z * 0.35)
	interior_light_height = minf(interior_light_height, body_size.y * 0.7)
	var shape := BoxShape3D.new()
	shape.size = body_size
	var col: CollisionShape3D = $Body/CollisionShape3D
	col.shape = shape
	col.position = Vector3(0.0, body_size.y * 0.5, 0.0)
	_body_mesh.position = Vector3(0.0, body_size.y * 0.5, 0.0)
	_audio.position = Vector3(0.0, minf(1.2, body_size.y * 0.6), body_size.z * 0.5)
	var status: MeshInstance3D = $DoorPivot/StatusLight
	var handle: MeshInstance3D = $DoorPivot/Handle
	if data.kind == HidingSpotData.Kind.BED:
		# Kein Türblatt; Leuchtstreifen vorn an der Bettkante.
		_door_pivot.position = Vector3(0.0, 0.0, body_size.z * 0.5)
		_door_mesh.visible = false
		handle.visible = false
		status.position = Vector3(0.0, data.bed_height - 0.06, 0.02)
		return
	var door_y: float = (body_size.y - door_size.y) * 0.5 + door_size.y * 0.5
	_door_pivot.position = Vector3(-door_size.x * 0.5, 0.0, body_size.z * 0.5 + 0.03)
	_door_mesh.position = Vector3(door_size.x * 0.5, door_y, 0.0)
	status.position = Vector3(door_size.x * 0.5, door_y + door_size.y * 0.5 - 0.13, 0.035)
	handle.position = Vector3(door_size.x - 0.14, door_y - 0.05, 0.045)
	var strip: BoxMesh = (status.mesh as BoxMesh).duplicate() as BoxMesh
	strip.size.x = minf(strip.size.x, door_size.x * 0.7)
	status.mesh = strip


## Glastür der Kryo-Röhre (durchsichtig, kalt getönt).
func _glass_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.6, 0.8, 0.95, 0.22)
	mat.roughness = 0.08
	mat.metallic_specular = 0.9
	return mat


# ASSET: Bett, Kiste und Kryo-Röhre sind Graubox-Geometrie; echte Modelle mit P3-09/P3-11.
## Bett: Liegefläche mit Matratze auf vier Beinen, Kopfteil, hinten zu, vorn offen.
func _get_bed_mesh() -> ArrayMesh:
	var key: String = "bed_%s_%s" % [body_size, data.bed_height]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var s: Vector3 = body_size
	var h: Vector3 = s * 0.5
	var top: float = data.bed_height
	var boxes: Array[AABB] = []
	boxes.append(_box_at(Vector3(0.0, top - 0.04 - h.y, 0.0), Vector3(s.x, 0.08, s.z)))
	boxes.append(_box_at(Vector3(0.05, top + 0.07 - h.y, 0.0), Vector3(s.x - 0.16, 0.14, s.z - 0.06)))
	var leg_h: float = top - 0.08
	for lx: float in [-1.0, 1.0]:
		for lz: float in [-1.0, 1.0]:
			boxes.append(_box_at(Vector3(lx * (h.x - 0.05), leg_h * 0.5 - h.y, lz * (h.z - 0.05)), Vector3(0.06, leg_h, 0.06)))
	boxes.append(_box_at(Vector3(-h.x + 0.025, 0.0, 0.0), Vector3(0.05, s.y, s.z)))
	boxes.append(_box_at(Vector3(0.0, leg_h * 0.5 - h.y, -h.z + 0.015), Vector3(s.x, leg_h, 0.03)))
	var mesh: ArrayMesh = _merge_boxes(boxes)
	_mesh_cache[key] = mesh
	return mesh


static func _box_at(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)


## Fügt Quader zu einem Mesh mit einer Fläche (ein Material, ein Draw-Call) zusammen.
static func _merge_boxes(boxes: Array[AABB]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: AABB in boxes:
		var box := BoxMesh.new()
		box.size = b.size
		st.append_from(box, 0, Transform3D(Basis.IDENTITY, b.get_center()))
	return st.commit()
