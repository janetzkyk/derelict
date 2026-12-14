class_name Alien
extends CharacterBody3D
## Gemeinsame Alien-Basis. Verhalten kommt aus AlienData + Zustandsautomat.
## Sinne: Hören über StimulusBus + hearing_radius, Sehen über Kegel + Raycast
## (bei needs_light_to_see abhängig vom Licht am Spieler).
## Alle Entscheidungen nutzen RunState.rng, damit das Alien später nur auf dem Host laufen kann.
## Signal up: Ein Fang wird per player_caught gemeldet; Main ruft daraufhin Player.kill().

signal player_caught(killer_name: String)
signal presence_sound_played

## Sichtstrahl prüft Welt (1) + Interactable (4, geschlossene Türen).
## Welt (1), Interactable (4), SightBlocker (7, P3-11: Vegetation verdeckt Sicht, nicht Gehör).
const SIGHT_MASK: int = 1 | (1 << 3) | (1 << 6)
const GRAVITY: float = 9.8
const EYE_HEIGHT: float = 1.8
const PLAYER_CHEST_HEIGHT: float = 1.2
## Unterhalb dieser Distanz sieht das Alien auch außerhalb seines Sichtkegels.
const CLOSE_SIGHT_DISTANCE: float = 1.5
## Unterhalb dieser Distanz braucht es kein Licht zum Sehen.
const DARK_SIGHT_DISTANCE: float = 2.0
const MIN_FACING_DISTANCE: float = 0.05
const MIN_MOVE_SPEED: float = 0.1
const MAX_NOISE_MEMORY: int = 10
const MSEC_PER_SEC: float = 1000.0
## Label des Geräuschs beim Zuziehen einer Spindtür.
const LOCKER_LABEL: String = "locker"
const HUNT_STATE: StringName = &"hunt"
const RETREAT_STATE: StringName = &"retreat"
const INITIAL_PRESENCE_DELAY: float = 2.0
const DOOR_CHECK_INTERVAL: float = 0.15
const MODEL_ROUGHNESS: float = 0.35
const MODEL_METALLIC: float = 0.4
const STEP_MIN_SPEED: float = 1.0
## Schrittabstand = STEP_STRIDE / Geschwindigkeit, begrenzt auf [STEP_INTERVAL_MIN, STEP_INTERVAL_MAX].
const STEP_STRIDE: float = 1.4
const STEP_INTERVAL_MIN: float = 0.22
const STEP_INTERVAL_MAX: float = 0.7
const STEP_VOLUME_MIN_DB: float = -14.0
const STEP_VOLUME_MAX_DB: float = 0.0
const STEP_VOLUME_FULL_SPEED: float = 6.0
## So oft wird die Dämpfung durch Wände neu berechnet.
const MUFFLE_INTERVAL: float = 0.2
## Stimme des Lauschers: Schrei beim Wechsel in die Jagd, Knurren beim Untersuchen/Suchen
## (mit Wahrscheinlichkeit, damit es nicht bei jedem Geräusch knurrt).
const INVESTIGATE_STATE: StringName = &"investigate"
const SEARCH_STATE: StringName = &"search"
const GROWL_CHANCE: float = 0.6
const VOICE_HUNT_DB: float = 4.0
const VOICE_GROWL_DB: float = -2.0
## Ausweichen: Steht das Alien weiter als das neben dem Navmesh, geht es zuerst dorthin zurück.
const UNSTUCK_OFF_MESH_DISTANCE: float = 0.2
## Ausweichen: Anteil "weg vom Hindernis" gegenüber "am Hindernis entlang".
const UNSTUCK_BACK_WEIGHT: float = 0.7
## Ausweichen an Bodenfugen: so weit (m) anheben; Kontakte mit normal.y darüber gelten als Boden.
const UNSTUCK_LIFT: float = 0.06
const UNSTUCK_FLOOR_NORMAL_Y: float = 0.7

@export var data: AlienData
@export var door_open_distance: float = 1.7
@export var turn_speed: float = 8.0
## Leise Geräusche über diesem Anteil der Hörschwelle werden für Patrol gemerkt.
@export var noise_memory_fraction: float = 0.35
## Alien-Geräusche durch Wände: Low-Pass-Grenzfrequenz je Wandanzahl (0, 1, 2, 3+ Wände),
## gleiche Wandzählung wie der StimulusBus (P2-12).
@export var muffle_cutoffs: PackedFloat32Array = PackedFloat32Array([20500.0, 2200.0, 900.0, 450.0])
@export var muffle_db_per_wall: float = -6.0
## Eine Deckdecke zwischen Alien und Spieler klingt wie so viele Wände (P3-02).
@export var muffle_walls_per_deck: int = 2
@export_group("Stuck")
## Will das Alien laufen, kommt aber in `stuck_window` Sekunden nicht `stuck_min_progress` m
## voran, gilt es als festgeklemmt (Türrahmen, Möbelkante, Navmesh-Loch).
@export var stuck_window: float = 1.5
@export var stuck_min_progress: float = 0.3
## So lange (s) weicht es dann seitlich aus, bevor es dem neu berechneten Pfad folgt.
@export var unstuck_duration: float = 0.5
## Nach so vielen Ausweichversuchen ohne Fortschritt gibt es das Ziel auf (der Zustand wählt neu).
@export var stuck_max_retries: int = 2
## Ein neues Ziel, das so weit (m) vom alten entfernt ist, setzt die Versuche zurück.
@export var stuck_new_target_distance: float = 1.0
## Erst wenn der Restweg um so viel (m) kürzer wird, zählen die Versuche wieder ab null.
@export var stuck_progress_reset: float = 1.0

var player: Player = null
var level: GrayboxLevel = null
var move_speed: float = 0.0
var has_move_target: bool = false
var noise_memory: Array[Dictionary] = []
var last_heard: Dictionary = {}
## Position und Zeitpunkt (ms) der zuletzt gehörten Spindtür; Hinweis für Search.
var heard_locker_position: Vector3 = Vector3.ZERO
var heard_locker_time: int = -1
## Tests können die KI abschalten (der Körper folgt weiter move_to-Zielen).
var ai_enabled: bool = true

var _presence_timer: float = INITIAL_PRESENCE_DELAY
var _step_timer: float = 0.0
var _door_timer: float = 0.0
## Tatsächliches Tempo (steigt mit data.acceleration bis move_speed).
var _current_speed: float = 0.0
var _door_pause: float = 0.0
var _muffle_timer: float = 0.0
## Wände zwischen Alien und Spieler bei der letzten Messung (Debug/Test).
var walls_to_player: int = 0
## Zähler für Debug/Tests: Ausweichversuche und aufgegebene Ziele.
var stuck_recoveries: int = 0
var stuck_give_ups: int = 0

var _stuck_timer: float = 0.0
var _stuck_anchor: Vector3 = Vector3.ZERO
var _stuck_retries: int = 0
var _unstuck_time: float = 0.0
var _unstuck_dir: Vector3 = Vector3.ZERO
var _best_remaining: float = INF

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var state_machine: AlienStateMachine = $StateMachine
@onready var debug_label: Label3D = $DebugLabel
@onready var presence_audio: AudioStreamPlayer3D = $PresenceAudio
@onready var step_audio: AudioStreamPlayer3D = $StepAudio
var _voice_audio: AudioStreamPlayer3D = null
var _voice_rng := RandomNumberGenerator.new()
@onready var model: Node3D = $Model


func _ready() -> void:
	add_to_group(&"aliens")
	add_to_group(&"hidden_outside_vision")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = data.model_color
	mat.roughness = MODEL_ROUGHNESS
	mat.metallic = MODEL_METALLIC
	var rig: ProceduralRig = model.get_node_or_null(^"Rig") as ProceduralRig
	if rig != null and rig.uses_model():
		# Echtes Modell: eigene Materialien behalten, Kapsel-Platzhalter ausblenden.
		for part: Node in model.get_children():
			if part is MeshInstance3D:
				(part as MeshInstance3D).visible = false
	else:
		for child: Node in model.find_children("*", "MeshInstance3D", true, false):
			(child as MeshInstance3D).material_override = mat
		_attach_placeholder_to_rig()
	if data.presence_sounds.is_empty():
		presence_audio.stream = Sfx.click()
	else:
		presence_audio.stream = data.presence_sounds[0]
	step_audio.stream = Sfx.thump()
	_voice_audio = presence_audio.duplicate() as AudioStreamPlayer3D
	_voice_audio.name = "VoiceAudio"
	add_child(_voice_audio)
	_presence_timer = RunState.rng.randf_range(data.presence_interval_min, data.presence_interval_max)
	StimulusBus.stimulus_emitted.connect(_on_stimulus_emitted)
	RunState.debug_view_changed.connect(_on_debug_view_changed)
	debug_label.visible = RunState.debug_view
	state_machine.setup(self)
	state_machine.state_changed.connect(_on_state_changed)


func _physics_process(delta: float) -> void:
	if not is_navigation_ready():
		return
	if not state_machine.started:
		state_machine.start(&"patrol")
	if player != null and player.is_dead:
		velocity = Vector3.ZERO
		return
	# KI nur auf dem Host (Koop später: Clients bekommen Position und Zustand).
	var think: bool = ai_enabled and Net.is_authority()
	if think:
		state_machine.physics_update(delta)
		_check_sight()
	_move(delta)
	_open_doors(delta)
	if think:
		_check_catch()
	_update_audio(delta)
	debug_label.text = String(state_machine.current_name).to_upper()


## Wohin der Kopf schaut (ProceduralRig): Geräuschquelle in Investigate, letzte bekannte
## Spielerposition in Hunt, sonst null (geradeaus).
func get_look_point() -> Variant:
	match state_machine.current_name:
		&"investigate":
			return (state_machine.current as InvestigateState).target
		&"hunt":
			return (state_machine.current as HuntState).last_known
	return null


## Platzhalter-Körper an die Knochen des prozeduralen Rigs hängen (Kopf dreht mit, Rumpf wippt).
## # ASSET: entfällt, sobald das echte Modell mit eigenem Skelett kommt.
func _attach_placeholder_to_rig() -> void:
	var rig: ProceduralRig = model.get_node_or_null(^"Rig") as ProceduralRig
	if rig == null:
		return
	for part: StringName in [&"Head", &"EarL", &"EarR"]:
		var node: Node3D = model.get_node_or_null(NodePath(part)) as Node3D
		if node != null:
			rig.attach_to_bone(node, ProceduralRig.HEAD_BONE)
	for part: StringName in [&"Body", &"ArmL", &"ArmR"]:
		var node: Node3D = model.get_node_or_null(NodePath(part)) as Node3D
		if node != null:
			rig.attach_to_bone(node, ProceduralRig.ROOT_BONE)


## Jumpscare-Merkmal (Art Direction 4.1): Mandibeln auf, Membran-Kragen. Ohne Merkmal-Knoten nichts.
func set_jumpscare_pose(on: bool) -> void:
	var features: ListenerFeatures = get_node_or_null(^"ListenerFeatures") as ListenerFeatures
	if features != null:
		features.set_jumpscare_pose(on)


func is_navigation_ready() -> bool:
	return NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map) > 0


func current_state_name() -> StringName:
	return state_machine.current_name


# --- Bewegungshelfer für die Zustände ----------------------------------------

func move_to(target: Vector3, speed: float) -> void:
	if not has_move_target or target.distance_to(nav_agent.target_position) > stuck_new_target_distance:
		_reset_stuck()
		_stuck_retries = 0
		_best_remaining = INF
	nav_agent.target_position = target
	move_speed = speed
	has_move_target = true


func stop_moving() -> void:
	has_move_target = false


func is_at_target() -> bool:
	return not has_move_target or nav_agent.is_navigation_finished()


func flat_distance_to(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func face_towards(point: Vector3) -> void:
	var to: Vector3 = point - global_position
	to.y = 0.0
	if to.length() > MIN_FACING_DISTANCE:
		rotation.y = atan2(-to.x, -to.z)


func random_point_near(center: Vector3, radius: float) -> Vector3:
	var offset := Vector3(RunState.rng.randf_range(-radius, radius), 0.0, RunState.rng.randf_range(-radius, radius))
	return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, center + offset)


func get_patrol_points() -> Array[Vector3]:
	if level == null:
		return []
	return level.get_patrol_points()


## Liefert die jüngste gemerkte Geräuschposition (oder null) und vergisst sie.
func take_recent_noise(max_age: float) -> Variant:
	var now: int = Time.get_ticks_msec()
	while not noise_memory.is_empty():
		var entry: Dictionary = noise_memory.pop_back()
		if float(now - int(entry["time"])) / MSEC_PER_SEC <= max_age:
			return entry["position"]
	return null


## Liefert die Position der zuletzt gehörten Spindtür, wenn sie höchstens `max_age` s
## zurückliegt (sonst null), und vergisst sie.
func take_heard_locker(max_age: float) -> Variant:
	if heard_locker_time < 0:
		return null
	var age: float = float(Time.get_ticks_msec() - heard_locker_time) / MSEC_PER_SEC
	heard_locker_time = -1
	if age > max_age:
		return null
	return heard_locker_position


## Meldet den Fang nach oben; der Besitzer (Main) entscheidet, was passiert.
func catch_player() -> void:
	if player == null or player.is_dead:
		return
	stop_moving()
	player_caught.emit(tr(data.display_name))


func can_see_player() -> bool:
	if data.sight_range <= 0.0 or player == null or player.is_hidden() or player.is_dead:
		return false
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var d: float = to.length()
	if d > data.sight_range:
		return false
	var forward: Vector3 = -global_basis.z
	if d > CLOSE_SIGHT_DISTANCE and rad_to_deg(forward.angle_to(to.normalized())) > data.sight_angle_deg * 0.5:
		return false
	if data.needs_light_to_see and d > DARK_SIGHT_DISTANCE and player.get_light_level() < data.min_light_to_see:
		return false
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * EYE_HEIGHT,
		player.global_position + Vector3.UP * PLAYER_CHEST_HEIGHT, SIGHT_MASK, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# --- Sinne ---------------------------------------------------------------------

func _on_stimulus_emitted(stimulus: Stimulus) -> void:
	if not is_inside_tree() or not state_machine.started or not ai_enabled:
		return
	if not data.attracted_by.has(stimulus.type) and not data.repelled_by.has(stimulus.type):
		return
	if stimulus.source == self or data.hearing_radius <= 0.0:
		return
	if flat_distance_to(stimulus.position) > data.hearing_radius:
		return
	var result: Dictionary = StimulusBus.perceived_strength(stimulus, global_position, get_world_3d())
	var perceived: float = float(result["value"]) * data.hearing_sensitivity
	stimulus.debug_perceived = perceived
	stimulus.debug_walls = int(result["walls"])
	stimulus.debug_deck_factor = float(result["deck_factor"])
	if perceived >= data.hearing_threshold * noise_memory_fraction:
		noise_memory.append({"position": stimulus.position, "time": Time.get_ticks_msec()})
		if noise_memory.size() > MAX_NOISE_MEMORY:
			noise_memory.remove_at(0)
	if perceived < data.hearing_threshold:
		return
	if stimulus.label == LOCKER_LABEL:
		heard_locker_position = stimulus.position
		heard_locker_time = Time.get_ticks_msec()
	last_heard = {"label": stimulus.label, "perceived": perceived, "walls": result["walls"], "distance": result["distance"]}
	state_machine.on_stimulus_heard(stimulus, perceived)


func _check_sight() -> void:
	if can_see_player():
		state_machine.on_player_seen(player.global_position)


## Jagend fängt das Alien auf catch_distance. In jedem anderen Zustand (außer Rückzug)
## reicht eine Berührung (touch_catch_distance): Läuft der Spieler dem blinden Alien in
## die Arme, merkt es ihn trotzdem.
func _check_catch() -> void:
	if player == null or player.is_dead or player.is_hidden():
		return
	# Auf einem anderen Deck (genau darüber oder darunter) fängt es den Spieler nicht.
	if not Decks.same_deck(global_position, player.global_position):
		return
	var state: StringName = state_machine.current_name
	if state == RETREAT_STATE:
		return
	var reach: float = data.catch_distance if state == HUNT_STATE else data.touch_catch_distance
	if flat_distance_to(player.global_position) <= reach:
		catch_player()


# --- Körper --------------------------------------------------------------------

func _move(delta: float) -> void:
	var desired: Vector3 = Vector3.ZERO
	_door_pause -= delta
	_unstuck_time -= delta
	var wants_to_move: bool = has_move_target and _door_pause <= 0.0 and not nav_agent.is_navigation_finished()
	_update_stuck(delta, wants_to_move)
	if not has_move_target:
		wants_to_move = false
	if wants_to_move and _unstuck_time > 0.0:
		# Ausweichen: kurz in die freie Richtung, danach dem neuen Pfad folgen.
		desired = _unstuck_dir * maxf(data.patrol_speed, _current_speed)
	elif wants_to_move:
		var next: Vector3 = nav_agent.get_next_path_position()
		var to: Vector3 = next - global_position
		to.y = 0.0
		if to.length() > MIN_FACING_DISTANCE:
			# Anlaufen mit Patrouillentempo, dann mit data.acceleration bis move_speed.
			# Abbremsen geht sofort.
			var start_speed: float = minf(move_speed, data.patrol_speed)
			_current_speed = maxf(_current_speed, start_speed)
			_current_speed = minf(move_toward(_current_speed, move_speed, data.acceleration * delta), move_speed)
			desired = to.normalized() * _current_speed
	if not has_move_target or _door_pause > 0.0:
		_current_speed = 0.0
	velocity.x = desired.x
	velocity.z = desired.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()
	if desired.length() > MIN_MOVE_SPEED:
		var target_yaw: float = atan2(-desired.x, -desired.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, turn_speed * delta))


## Stuck-Erkennung: misst den Fortschritt, solange das Alien laufen will. Stehen, Warten an
## Türen und Ankommen zählen nicht.
func _update_stuck(delta: float, wants_to_move: bool) -> void:
	if not wants_to_move:
		_reset_stuck()
		return
	# Versuche zählen erst wieder ab null, wenn der Restweg wirklich kürzer geworden ist
	# (Hin- und Herpendeln vor einem Hindernis zählt nicht als Fortschritt).
	var remaining: float = _remaining_path_length()
	if remaining < _best_remaining - stuck_progress_reset:
		_best_remaining = remaining
		_stuck_retries = 0
	if flat_distance_to(_stuck_anchor) >= stuck_min_progress:
		_stuck_anchor = global_position
		_stuck_timer = 0.0
		return
	_stuck_timer += delta
	if _stuck_timer >= stuck_window:
		_recover_from_stuck()


## Restweg entlang des aktuellen Navigationspfads (m).
func _remaining_path_length() -> float:
	var path: PackedVector3Array = nav_agent.get_current_navigation_path()
	var index: int = nav_agent.get_current_navigation_path_index()
	if path.is_empty() or index >= path.size():
		return 0.0
	var length: float = flat_distance_to(path[index])
	for i: int in range(index, path.size() - 1):
		length += Vector2(path[i + 1].x - path[i].x, path[i + 1].z - path[i].z).length()
	return length


## Erst ausweichen und den Pfad neu berechnen; hilft das mehrmals nicht, wird das Ziel
## aufgegeben: is_at_target() meldet dann true und jeder Zustand wählt wie gewohnt neu
## (Patrol -> nächster Punkt, Investigate -> Umsehen, Search -> nächste Aktion, Hunt -> Search).
func _recover_from_stuck() -> void:
	_stuck_timer = 0.0
	_stuck_anchor = global_position
	_stuck_retries += 1
	if _stuck_retries > stuck_max_retries:
		_stuck_retries = 0
		stuck_give_ups += 1
		_best_remaining = INF
		stop_moving()
		return
	stuck_recoveries += 1
	if _only_floor_contacts():
		# Hängt an einer Fuge zwischen zwei Bodenkisten (nur Boden-Kontakte, trotzdem kein
		# Vorankommen): minimal anheben, die Schwerkraft setzt es gleich wieder ab.
		global_position.y += UNSTUCK_LIFT
	_unstuck_dir = _unstuck_direction()
	_unstuck_time = unstuck_duration
	# Pfad ab der neuen Position neu anfordern.
	nav_agent.target_position = nav_agent.target_position


## Freie Richtung: zurück aufs Navmesh, sonst weg vom Hindernis und an ihm entlang Richtung
## nächstem Wegpunkt. Die Seite wechselt mit jedem Versuch.
func _unstuck_direction() -> Vector3:
	var map: RID = get_world_3d().navigation_map
	var on_mesh: Vector3 = NavigationServer3D.map_get_closest_point(map, global_position)
	var back: Vector3 = on_mesh - global_position
	back.y = 0.0
	if back.length() > UNSTUCK_OFF_MESH_DISTANCE:
		return back.normalized()
	var normal: Vector3 = Vector3.ZERO
	for i: int in get_slide_collision_count():
		normal += get_slide_collision(i).get_normal()
	normal.y = 0.0
	var toward: Vector3 = nav_agent.get_next_path_position() - global_position
	toward.y = 0.0
	var side_sign: float = 1.0 if _stuck_retries % 2 == 1 else -1.0
	if normal.length() < MIN_FACING_DISTANCE:
		# Kein Kontakt: quer zur Laufrichtung (oder quer zur Blickrichtung).
		var base: Vector3 = toward if toward.length() > MIN_FACING_DISTANCE else -global_basis.z
		base.y = 0.0
		return base.normalized().cross(Vector3.UP) * side_sign
	normal = normal.normalized()
	var tangent: Vector3 = toward - normal * toward.dot(normal)
	if tangent.length() < MIN_FACING_DISTANCE:
		tangent = normal.cross(Vector3.UP) * side_sign
	return (normal * UNSTUCK_BACK_WEIGHT + tangent.normalized()).normalized()


func _only_floor_contacts() -> bool:
	if get_slide_collision_count() == 0:
		return false
	for i: int in get_slide_collision_count():
		if get_slide_collision(i).get_normal().y < UNSTUCK_FLOOR_NORMAL_Y:
			return false
	return true


func _reset_stuck() -> void:
	_stuck_timer = 0.0
	_stuck_anchor = global_position


func _open_doors(delta: float) -> void:
	_door_timer -= delta
	if _door_timer > 0.0 or not has_move_target:
		return
	_door_timer = DOOR_CHECK_INTERVAL
	for node: Node in get_tree().get_nodes_in_group(&"doors"):
		var door: Door = node as Door
		# Nur Türen der eigenen Welt (Tests bauen Karten in eigenen SubViewports nach).
		if door != null and door.get_world_3d() != get_world_3d():
			continue
		# Verschlossene Türen (Büro) gehen nicht auf: kein Warten davor, sonst steht das Alien
		# in ihrer Nähe für immer still (jede Prüfung setzte die Pause neu).
		if door != null and not door.is_open and not door.is_locked() \
				and flat_distance_to(door.global_position) < door_open_distance:
			door.open_door(self)
			_door_pause = data.door_open_pause
		elif door != null and data.breaks_doors and door.can_break() \
				and flat_distance_to(door.global_position) < door_open_distance:
			# P3-05: Aliens mit breaks_doors brechen verkeilte/verschweißte Türen auf.
			door.break_open(self, data.break_noise)
			_door_pause = data.door_open_pause


func _update_audio(delta: float) -> void:
	_muffle_timer -= delta
	if _muffle_timer <= 0.0 and player != null:
		_muffle_timer = MUFFLE_INTERVAL
		_update_muffle()
	_presence_timer -= delta
	if _presence_timer <= 0.0:
		_presence_timer = RunState.rng.randf_range(data.presence_interval_min, data.presence_interval_max)
		presence_audio.play()
		presence_sound_played.emit()
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if speed > STEP_MIN_SPEED:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = clampf(STEP_STRIDE / speed, STEP_INTERVAL_MIN, STEP_INTERVAL_MAX)
			step_audio.volume_db = lerpf(STEP_VOLUME_MIN_DB, STEP_VOLUME_MAX_DB, clampf(speed / STEP_VOLUME_FULL_SPEED, 0.0, 1.0))
			step_audio.play()


## Dumpfer Klang hinter Wänden: Low-Pass und etwas leiser pro Wand.
func _update_muffle() -> void:
	walls_to_player = StimulusBus.count_walls(get_world_3d(), global_position, player.global_position)
	# Auf anderen Decks zusätzlich gedämpft (Low-Pass), als lägen Wände dazwischen.
	var muffle_walls: int = walls_to_player + Decks.deck_distance(global_position, player.global_position) * muffle_walls_per_deck
	var index: int = mini(muffle_walls, muffle_cutoffs.size() - 1)
	for audio: AudioStreamPlayer3D in [presence_audio, step_audio, _voice_audio]:
		audio.attenuation_filter_cutoff_hz = muffle_cutoffs[index]
		audio.attenuation_filter_db = muffle_db_per_wall * muffle_walls


func _on_state_changed(_old: StringName, new_state: StringName) -> void:
	if new_state == HUNT_STATE:
		RunState.encounters += 1
	_play_voice(new_state)


func _on_debug_view_changed(enabled: bool) -> void:
	debug_label.visible = enabled


## Jagdschrei bzw. Knurren je nach neuem Zustand (nur Klang, kein Reiz im StimulusBus).
func _play_voice(new_state: StringName) -> void:
	if _voice_audio == null or not ai_enabled:
		return
	if new_state == HUNT_STATE:
		_voice_audio.stream = Sfx.hunt_scream()
		_voice_audio.volume_db = VOICE_HUNT_DB
		_voice_audio.play()
	elif (new_state == INVESTIGATE_STATE or new_state == SEARCH_STATE) and _voice_rng.randf() < GROWL_CHANCE:
		_voice_audio.stream = Sfx.growl()
		_voice_audio.volume_db = VOICE_GROWL_DB
		_voice_audio.play()
