class_name Player
extends CharacterBody3D
## Spieler: Twin-Stick-Bewegung (schleichen/gehen/sprinten), Ausdauer, Taschenlampe,
## Schritt-Reize, Interaktion, Verstecken und Item-Benutzung.
## Schritte: Takt nach zurückgelegter Strecke (Schrittlänge je Gangart, kein Schritt im
## Stand), Klang und Lautstärke nach Untergrund (FootstepSurface). Den Untergrund liefert
## die Karte über `floor_surface_provider` (Main setzt ihn, call down).
## Neue Objekte in der Welt (abgelegtes Radio, geworfene Flasche) meldet er per
## Signal `object_spawned` nach oben; die Hauptszene hängt sie in die Welt.

signal hidden_changed(is_hidden: bool)
signal flashlight_toggled(is_on: bool)
signal object_spawned(object: Node3D)
signal died
## Ein Dokument wurde aufgehoben und soll angezeigt werden (Main -> HUD).
signal document_opened(document: LoreDocument)
## Eine laute Aktion wartet auf Bestätigung (Main -> HUD-Dialog).
signal confirmation_requested(target: Interactable)
## P3-06: Anzug an- oder ausgezogen (null = keiner).
signal suit_changed(suit: ItemData)

enum MoveMode { IDLE, SNEAK, WALK, SPRINT }

## Mindestlänge des Bewegungs-Inputs, ab der der Spieler als "in Bewegung" gilt.
const MOVE_INPUT_THRESHOLD: float = 0.1
## Mindestabstand der Maus zum Spieler, damit sich die Blickrichtung ändert.
const MIN_AIM_DISTANCE: float = 0.25
## Entfernung des Zielpunkts bei Controller-Steuerung.
const STICK_AIM_DISTANCE: float = 6.0
## Höhe und Vorschub, von denen aus geworfen wird.
const THROW_HEIGHT: float = 1.4
const THROW_FORWARD: float = 0.4
const THROW_MIN_DISTANCE: float = 1.5
const THROW_TARGET_HEIGHT: float = 0.1
## Wurfdauer = Entfernung / THROW_SPEED, begrenzt auf [THROW_TIME_MIN, THROW_TIME_MAX].
const THROW_SPEED: float = 9.0
const THROW_TIME_MIN: float = 0.35
const THROW_TIME_MAX: float = 1.1
const THROW_SPIN: Vector3 = Vector3(7.0, 0.0, 3.0)
## Abgelegte Objekte landen so weit vor dem Spieler.
const PLACE_FORWARD: float = 0.6
const PLACE_CHECK_HEIGHT: float = 0.5
const WORLD_MASK: int = 1
## Entfernung zum Spind beim Aussteigen.
const EXIT_DISTANCE: float = 0.9
## Ab welchem Blick-Winkel-Bonus eine Interaktion bevorzugt wird.
const INTERACT_FACING_WEIGHT: float = 0.7
const INTERACT_NEAR: float = 0.05
## Höchster Höhenunterschied zu einem Interactable (Decks liegen 4 m auseinander).
const INTERACT_MAX_HEIGHT: float = 2.2
## Lichtpegel durch Notlampen: Anteil der Lampenenergie, der als "hell" zählt.
const LAMP_LIGHT_FACTOR: float = 0.6
const GRAVITY: float = 9.8
const STEP_VOLUME_SNEAK_DB: float = -24.0
const STEP_VOLUME_WALK_DB: float = -18.0
const STEP_VOLUME_SPRINT_DB: float = -10.0
## Klänge, falls die Karte keinen Untergrund liefert (Graubox: Metall-Bodenplatten).
const DEFAULT_STEP_SOUND: StringName = &"step"
const DEFAULT_SNEAK_SOUND: StringName = &"step_soft"
## Nach dem Stehenbleiben fällt der erste Schritt nach diesem Anteil einer Schrittlänge.
const FIRST_STEP_FRACTION: float = 0.5
## Untergrenze der Schrittlänge (Schutz gegen 0 im Inspector).
const MIN_STEP_LENGTH: float = 0.1
## Lautstärke von Lampenklick und Wurf (eigene Geräusche, kein Reiz für den Lauscher).
const FLASHLIGHT_CLICK_DB: float = -16.0
const THROW_WHOOSH_DB: float = -12.0
const PICKUP_SCENE: PackedScene = preload("res://scenes/interactables/item_pickup.tscn")
const FLASHLIGHT_ITEM: StringName = &"flashlight"
## Abstand, ab dem ein Stick- oder Tasten-Input eine Anwendung abbricht.
const ACTION_CANCEL_INPUT: float = 0.3

@export_group("Movement")
@export var sneak_speed: float = 1.5
## 2,0 statt 3,0 m/s: 3 m/s ist ein Lauftempo, das kein Geh-Clip ohne Joggen oder Rutschen schafft.
@export var walk_speed: float = 2.0
@export var sprint_speed: float = 5.5
@export var acceleration: float = 16.0
@export_group("Stamina")
@export var max_stamina: float = 100.0
@export var sprint_drain: float = 20.0
@export var stamina_regen: float = 15.0
@export var regen_delay: float = 1.0
## ANNAHME: Nach leerer Ausdauer ist Sprinten erst ab diesem Wert wieder möglich.
@export var exhausted_recover_at: float = 25.0
@export_group("Noise")
@export var sneak_noise: float = 0.05
@export var walk_noise: float = 0.25
@export var sprint_noise: float = 0.7
## Zurückgelegte Strecke pro Schritt (Gehen). Takt = Geschwindigkeit / Schrittlänge.
@export var step_length: float = 1.3
## Schrittlänge beim Schleichen und Sprinten.
@export var sneak_step_length: float = 0.8
@export var sprint_step_length: float = 1.7
## Zusätzliche Lautstärke aller Schrittgeräusche in dB (nur Klang, Lauscher-Reiz unverändert).
@export var step_volume_boost_db: float = 2.5
@export_group("Flashlight")
@export var battery_seconds: float = 120.0
@export var start_with_flashlight_on: bool = true
## Slice: Die Lampe funktioniert nur, wenn das Item Taschenlampe im Inventar ist.
@export var flashlight_item_required: bool = false
@export_group("Suit (P3-06)")
## Atemreiz im Anzug (Helm): Grundwert × ItemData.breath_factor, alle breath_interval Sekunden.
@export var suit_breath_noise: float = 0.02
@export var suit_breath_interval: float = 2.5
@export_group("Aim")
@export var stick_deadzone: float = 0.3
@export var throw_max_distance: float = 12.0

var stamina: float = 100.0
var battery: float = 120.0
var flashlight_on: bool = false
var exhausted: bool = false
var move_mode: MoveMode = MoveMode.IDLE
var look_direction: Vector3 = Vector3.FORWARD
var aim_point: Vector3 = Vector3.ZERO
var hiding_spot: HidingSpot = null
var is_dead: bool = false
var input_enabled: bool = true
## Tests und Zwischensequenzen können die Blickrichtung einfrieren.
var aim_locked: bool = false
var current_interactable: Interactable = null
## Liefert den Untergrund an einer Position: func(pos: Vector3) -> FootstepSurface (null = Standard).
var floor_surface_provider: Callable = Callable()
## Untergrund des letzten Schritts (Debug, Tests).
var current_surface: FootstepSurface = null
var sneak_toggled: bool = false
## Fährt im Aufzug oder klettert (P3-02): keine Steuerung, keine Schwerkraft; die Bewegung macht
## der Verbinder (Elevator, Ladder).
var is_traversing: bool = false
## Laufende Anwendung (Medkit) oder gehaltene Interaktion (Strom umleiten).
var action_label: StringName = &""
var action_total: float = 0.0
var action_left: float = 0.0

var _action_done: Callable = Callable()
var _action_needs_hold: bool = false
var _pending_confirm: Interactable = null

var _sneak_key_held: bool = false
var _since_sprint: float = 10.0
## Fortschritt bis zum nächsten Schritt (1,0 = Schritt).
var _step_progress: float = 0.0
var _use_mouse_aim: bool = true
var _flashlight_before_hiding: bool = false
## P3-06: getragener Anzug (Körperplatz) und Gesundheit.
var worn_suit: ItemData = null
var health: HealthComponent = null
var _suit_breath_timer: float = 0.0
## Tempo-Faktor der Umgebung (P3-11: Magnetstiefel im EVA-Bereich), gesetzt von EvaZone.
var environment_speed_factor: float = 1.0

@onready var inventory: Inventory = $Inventory
@onready var model: Node3D = $Model
@onready var avatar: PlayerAvatar = $Model/Avatar
@onready var flashlight: SpotLight3D = $Model/Hand/Flashlight
@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _step_audio: AudioStreamPlayer3D = $StepAudio
@onready var _afterglow: OmniLight3D = $Afterglow
@onready var proximity_audio: ProximityAudio = $ProximityAudio
@onready var flashlight_style: FlashlightStyle = $FlashlightStyle


func _ready() -> void:
	add_to_group(&"player")
	proximity_audio.player = self
	health = HealthComponent.new()
	health.name = "Health"
	add_child(health)
	health.depleted.connect(die_from_environment)
	stamina = max_stamina
	battery = battery_seconds
	set_flashlight(start_with_flashlight_on)
	aim_point = global_position + look_direction * STICK_AIM_DISTANCE


func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	if event is InputEventMouseMotion:
		_use_mouse_aim = true
	if event.is_action_pressed(&"sneak"):
		if event is InputEventJoypadButton:
			sneak_toggled = not sneak_toggled   # L3 schaltet um
		else:
			_sneak_key_held = true              # Strg wird gehalten
	elif event.is_action_released(&"sneak") and not (event is InputEventJoypadButton):
		_sneak_key_held = false
	if not input_enabled:
		return
	# Jede Eingabe wird zu einer Anfrage (request_*), die später als RPC an den Host geht.
	if event.is_action_pressed(&"interact"):
		request_interact()
	elif event.is_action_pressed(&"toggle_flashlight"):
		request_toggle_flashlight()
	elif is_hidden():
		return
	elif event.is_action_pressed(&"use_item"):
		request_use_item(inventory.selected)
	elif event.is_action_pressed(&"throw_item"):
		request_throw_item(inventory.selected)
	elif event.is_action_pressed(&"drop_item"):
		request_drop_item(inventory.selected)
	elif event.is_action_pressed(&"slot_1"):
		request_select_slot(0)
	elif event.is_action_pressed(&"slot_2"):
		request_select_slot(1)
	elif event.is_action_pressed(&"slot_3"):
		request_select_slot(2)
	elif event.is_action_pressed(&"slot_4"):
		request_select_slot(3)
	elif event.is_action_pressed(&"slot_next"):
		request_select_slot(posmod(inventory.selected + 1, Inventory.SLOT_COUNT))
	elif event.is_action_pressed(&"slot_prev"):
		request_select_slot(posmod(inventory.selected - 1, Inventory.SLOT_COUNT))


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_update_battery(delta)
	if is_hidden():
		velocity = Vector3.ZERO
		move_mode = MoveMode.IDLE
		_update_stamina(false, delta)
		_update_interactable()
		return
	if is_traversing:
		velocity = Vector3.ZERO
		move_mode = MoveMode.IDLE
		_update_stamina(false, delta)
		avatar.set_locomotion(0.0, false, false, true)
		return

	var input: Vector2 = Vector2.ZERO
	if input_enabled:
		input = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var dir: Vector3 = Vector3(input.x, 0.0, input.y).limit_length(1.0)
	var moving: bool = dir.length() > MOVE_INPUT_THRESHOLD
	_update_action(delta, input.length())
	if is_busy():
		dir = Vector3.ZERO
		moving = false
	_update_aim(dir)

	var sneaking: bool = is_sneaking()
	var wants_sprint: bool = input_enabled and Input.is_action_pressed(&"sprint") and moving and not sneaking
	if worn_suit != null and worn_suit.blocks_sprint:
		wants_sprint = false
	var sprinting: bool = wants_sprint and not exhausted and stamina > 0.0
	var speed: float = walk_speed
	if sneaking:
		speed = sneak_speed
	elif sprinting:
		speed = sprint_speed

	if worn_suit != null:
		speed *= worn_suit.speed_factor
		_update_suit_breath(delta)
	speed *= environment_speed_factor
	var target: Vector3 = dir * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	var before: Vector3 = global_position
	move_and_slide()

	_update_stamina(sprinting, delta)
	if not moving:
		move_mode = MoveMode.IDLE
	elif sneaking:
		move_mode = MoveMode.SNEAK
	elif sprinting:
		move_mode = MoveMode.SPRINT
	else:
		move_mode = MoveMode.WALK

	var moved: Vector3 = global_position - before
	moved.y = 0.0
	if move_mode != MoveMode.IDLE:
		# Fortschritt in Schrittlängen: schneller laufen = schnellerer Takt.
		_step_progress += moved.length() / maxf(get_step_length(), MIN_STEP_LENGTH)
		if _step_progress >= 1.0:
			_step_progress = 0.0
			_emit_step()
	else:
		# Im Stand kein Schritt; beim Loslaufen kommt der erste nach einer halben Schrittlänge.
		_step_progress = 1.0 - FIRST_STEP_FRACTION
	model.rotation.y = atan2(-look_direction.x, -look_direction.z)
	avatar.set_locomotion(get_horizontal_speed(), sneaking, sprinting, is_busy())
	_update_interactable()


## Schrittlänge der aktuellen Gangart.
func get_step_length() -> float:
	match move_mode:
		MoveMode.SNEAK:
			return sneak_step_length
		MoveMode.SPRINT:
			return sprint_step_length
	return step_length


## Untergrund unter dem Spieler (null = Standard-Metallboden).
func get_floor_surface() -> FootstepSurface:
	if not floor_surface_provider.is_valid():
		return null
	return floor_surface_provider.call(global_position) as FootstepSurface


func get_horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func is_hidden() -> bool:
	return hiding_spot != null


func is_sneaking() -> bool:
	return sneak_toggled or _sneak_key_held


## Lichtpegel am Spieler (0..1). Wird von Aliens benutzt, die Licht zum Sehen brauchen.
func get_light_level() -> float:
	var level: float = 0.0
	if flashlight_on and not is_hidden():
		level = 1.0
	for node: Node in get_tree().get_nodes_in_group(&"light_sources"):
		var light: OmniLight3D = node as OmniLight3D
		if light == null or not light.visible:
			continue
		var d: float = light.global_position.distance_to(global_position + Vector3.UP)
		if d < light.omni_range:
			level = maxf(level, (1.0 - d / light.omni_range) * minf(light.light_energy, 1.0) * LAMP_LIGHT_FACTOR)
	return clampf(level, 0.0, 1.0)


func set_flashlight(on: bool) -> void:
	if on and (battery <= 0.0 or not has_flashlight()):
		on = false
	if is_hidden():
		on = false
	if on != flashlight_on and is_node_ready() and not is_dead:
		Sfx.play_at(self, Sfx.flashlight_click(), global_position + Vector3.UP, FLASHLIGHT_CLICK_DB)
	flashlight_on = on
	flashlight.visible = on
	flashlight_toggled.emit(on)


func interact() -> void:
	request_interact()


func has_flashlight() -> bool:
	return not flashlight_item_required or inventory.has_item(FLASHLIGHT_ITEM)


# --- Anfragen (P2-13): eine Methode pro Spieleraktion, später als RPC markierbar ----

## Interagiert mit dem Objekt `target_id` (leer = das Objekt, auf das der Spieler zielt).
func request_interact(target_id: StringName = &"") -> void:
	if is_dead or is_busy():
		return
	if is_hidden():
		hiding_spot.interact(self)
		return
	var target: Interactable = Interactable.find_by_id(get_tree(), target_id)
	if target == null:
		_update_interactable()
		target = current_interactable
	if target == null or not target.can_interact(self) or not target.is_usable(self):
		return
	if target.needs_confirmation(self):
		_pending_confirm = target
		confirmation_requested.emit(target)
		return
	_start_interaction(target)


## Antwort auf den Dialog „Das wird laut. Fortfahren?".
func request_confirm(accepted: bool) -> void:
	var target: Interactable = _pending_confirm
	_pending_confirm = null
	if accepted and is_instance_valid(target) and not is_dead:
		_start_interaction(target)


func request_use_item(slot_index: int) -> void:
	if is_dead or is_busy() or is_hidden():
		return
	inventory.select(slot_index)
	# P3-06: Benutzen auf leerem Schnellslot zieht den Anzug aus (in diesen Slot).
	if inventory.get_selected_slot() == null and worn_suit != null:
		unequip_suit()
		return
	inventory.use_selected(self)


func request_throw_item(slot_index: int) -> void:
	if is_dead or is_busy() or is_hidden():
		return
	inventory.select(slot_index)
	inventory.throw_selected(self)


## Legt das Item im Slot vor die Füße (wieder aufhebbar).
func request_drop_item(slot_index: int) -> void:
	if is_dead or is_busy() or is_hidden():
		return
	inventory.select(slot_index)
	var s: InventorySlot = inventory.take_selected()
	if s == null:
		return
	var pickup: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
	pickup.item = s.item
	pickup.count = s.count
	pickup.interactable_id = StringName("dropped_%s_%d" % [s.item.id, Time.get_ticks_usec()])
	object_spawned.emit(pickup)
	if not pickup.is_inside_tree():
		pickup.queue_free()
		return
	pickup.global_position = Vector3(global_position.x, 0.0, global_position.z) + look_direction * PLACE_FORWARD
	if s.item.id == FLASHLIGHT_ITEM:
		set_flashlight(false)


func request_select_slot(slot_index: int) -> void:
	if is_dead:
		return
	inventory.select(slot_index)


func request_toggle_flashlight() -> void:
	if is_dead:
		return
	set_flashlight(not flashlight_on)


## Dokument zeigen (vom DocumentPickup gerufen).
func open_document(document: LoreDocument) -> void:
	document_opened.emit(document)


func recharge_battery() -> void:
	battery = battery_seconds


func restore_stamina() -> void:
	stamina = max_stamina
	exhausted = false


# --- Anwendungen und gehaltene Interaktionen ------------------------------------

## Startet eine Aktion, die `seconds` dauert. `needs_hold`: nur solange `interact` gehalten
## wird. Bewegung bricht ab. `on_done` läuft am Ende.
func start_timed_action(seconds: float, label: StringName, on_done: Callable, needs_hold: bool) -> void:
	if seconds <= 0.0:
		on_done.call()
		return
	action_label = label
	action_total = seconds
	action_left = seconds
	_action_done = on_done
	_action_needs_hold = needs_hold


func cancel_timed_action() -> void:
	action_left = 0.0
	action_total = 0.0
	action_label = &""
	_action_done = Callable()


func is_busy() -> bool:
	return action_total > 0.0


## Fortschritt 0..1 der laufenden Aktion (-1 = keine).
func get_action_progress() -> float:
	if not is_busy():
		return -1.0
	return 1.0 - action_left / action_total


func _start_interaction(target: Interactable) -> void:
	if not target.is_usable(self):
		return
	var hold: float = target.get_hold_time(self)
	if hold > 0.0:
		start_timed_action(hold, target.get_hold_label(self), _finish_interaction.bind(target), true)
	else:
		target.interact(self)


func _finish_interaction(target: Interactable) -> void:
	if is_instance_valid(target) and target.can_interact(self) and target.is_usable(self):
		target.interact(self)


func _update_action(delta: float, move_input: float) -> void:
	if not is_busy():
		return
	var released: bool = _action_needs_hold and not Input.is_action_pressed(&"interact")
	if released or move_input > ACTION_CANCEL_INPUT or is_hidden():
		cancel_timed_action()
		return
	action_left -= delta
	if action_left <= 0.0:
		var done: Callable = _action_done
		cancel_timed_action()
		if done.is_valid():
			done.call()


## Aufzug/Leiter übernimmt den Spieler (P3-02). `no_collision`: Körper fährt durch Decken (Leiter).
func begin_traversal(no_collision: bool) -> void:
	cancel_timed_action()
	is_traversing = true
	velocity = Vector3.ZERO
	if no_collision:
		_collision.set_deferred(&"disabled", true)


func end_traversal() -> void:
	is_traversing = false
	velocity = Vector3.ZERO
	_collision.set_deferred(&"disabled", false)


func enter_hiding(spot: HidingSpot) -> void:
	hiding_spot = spot
	_flashlight_before_hiding = flashlight_on
	flashlight_on = false
	flashlight.visible = false
	_collision.set_deferred(&"disabled", true)
	model.visible = false
	_afterglow.visible = false
	velocity = Vector3.ZERO
	global_position = spot.global_position
	look_direction = spot.get_facing()
	hidden_changed.emit(true)


func exit_hiding(spot: HidingSpot) -> void:
	hiding_spot = null
	global_position = spot.get_front_position(EXIT_DISTANCE)
	_collision.set_deferred(&"disabled", false)
	model.visible = true
	_afterglow.visible = true
	set_flashlight(_flashlight_before_hiding)
	hidden_changed.emit(false)


# --- Anzug und Gesundheit (P3-06) ---------------------------------------------------

func equip_suit(suit: ItemData) -> void:
	worn_suit = suit
	_suit_breath_timer = suit_breath_interval
	suit_changed.emit(suit)


## Zieht den Anzug aus und legt ihn ins Inventar (oder vor die Füße, wenn kein Platz ist).
func unequip_suit() -> void:
	if worn_suit == null:
		return
	var suit: ItemData = worn_suit
	worn_suit = null
	if not inventory.add_item(suit):
		var pickup: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
		pickup.item = suit
		pickup.interactable_id = StringName("dropped_%s_%d" % [suit.id, Time.get_ticks_usec()])
		object_spawned.emit(pickup)
		if pickup.is_inside_tree():
			pickup.global_position = Vector3(global_position.x, 0.0, global_position.z) + look_direction * PLACE_FORWARD
		else:
			pickup.queue_free()
	suit_changed.emit(null)


## Faktor für Atemreize (Anzug: lauter; sonst 1).
func get_breath_factor() -> float:
	return worn_suit.breath_factor if worn_suit != null else 1.0


func heal(amount: float) -> void:
	health.heal(amount)


## Tod durch Umwelt (Gesundheit 0): eigene Todesursache, kein Jumpscare.
func die_from_environment(cause: StringName) -> void:
	if is_dead:
		return
	RunState.death_cause = cause
	kill(tr(StringName("DEATH_CAUSE_" + String(cause).to_upper())))


func _update_suit_breath(delta: float) -> void:
	_suit_breath_timer -= delta
	if _suit_breath_timer <= 0.0:
		_suit_breath_timer = suit_breath_interval
		StimulusBus.emit_sound(global_position, suit_breath_noise * get_breath_factor(), self, true, "breath")


func kill(by_name: String) -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector3.ZERO
	avatar.play_death()
	flashlight.visible = false
	died.emit()
	RunState.report_death(by_name)


## Legt ein Objekt vor dem Spieler auf den Boden.
func place_object(scene: PackedScene) -> Node3D:
	var obj: Node3D = _spawn(scene)
	if obj == null:
		return null
	var spot: Vector3 = global_position + look_direction * PLACE_FORWARD
	var lift: Vector3 = Vector3.UP * PLACE_CHECK_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(global_position + lift, spot + lift, WORLD_MASK, [get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		spot = global_position   # Wand direkt davor: vor die Füße legen
	obj.global_position = Vector3(spot.x, 0.0, spot.z)
	return obj


## Wirft einen Körper im Bogen zum Zielpunkt.
func throw_object(scene: PackedScene) -> RigidBody3D:
	var body: RigidBody3D = _spawn(scene) as RigidBody3D
	if body == null:
		return null
	Sfx.play_at(self, Sfx.throw_whoosh(), global_position + Vector3.UP, THROW_WHOOSH_DB)
	avatar.play_throw()
	var start: Vector3 = global_position + Vector3(0.0, THROW_HEIGHT, 0.0) + look_direction * THROW_FORWARD
	var flat: Vector3 = Vector3(aim_point.x - global_position.x, 0.0, aim_point.z - global_position.z)
	if flat.length() > throw_max_distance:
		flat = flat.normalized() * throw_max_distance
	if flat.length() < THROW_MIN_DISTANCE:
		flat = look_direction * THROW_MIN_DISTANCE
	var target: Vector3 = Vector3(global_position.x + flat.x, THROW_TARGET_HEIGHT, global_position.z + flat.z)
	var to: Vector3 = target - start
	var t: float = clampf(flat.length() / THROW_SPEED, THROW_TIME_MIN, THROW_TIME_MAX)
	var g: float = ProjectSettings.get_setting("physics/3d/default_gravity", GRAVITY) as float
	body.global_position = start
	body.linear_velocity = Vector3(to.x / t, (to.y + 0.5 * g * t * t) / t, to.z / t)
	body.angular_velocity = THROW_SPIN
	return body


## Instanziert eine Szene und meldet sie nach oben, damit die Hauptszene sie in die Welt hängt.
func _spawn(scene: PackedScene) -> Node3D:
	if scene == null:
		return null
	var obj: Node3D = scene.instantiate() as Node3D
	object_spawned.emit(obj)
	if not obj.is_inside_tree():
		push_warning("object_spawned ist nicht verbunden – Objekt verworfen.")
		obj.queue_free()
		return null
	return obj


func _update_aim(move_dir: Vector3) -> void:
	if aim_locked:
		return
	var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if stick.length() > stick_deadzone:
		_use_mouse_aim = false
		look_direction = Vector3(stick.x, 0.0, stick.y).normalized()
		aim_point = global_position + look_direction * STICK_AIM_DISTANCE
		return
	if _use_mouse_aim and DisplayServer.get_name() != "headless":
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam == null:
			return
		var mouse: Vector2 = get_viewport().get_mouse_position()
		var origin: Vector3 = cam.project_ray_origin(mouse)
		var normal: Vector3 = cam.project_ray_normal(mouse)
		# Zielebene auf der Bodenhöhe des Spielers (Schiff mit mehreren Decks, P3-02).
		var hit: Variant = Plane(Vector3.UP, global_position.y).intersects_ray(origin, normal)
		if hit != null:
			var p: Vector3 = hit as Vector3
			var v: Vector3 = p - global_position
			v.y = 0.0
			if v.length() > MIN_AIM_DISTANCE:
				look_direction = v.normalized()
			aim_point = p
	elif not _use_mouse_aim and move_dir.length() > MOVE_INPUT_THRESHOLD:
		# Controller ohne rechten Stick: in Laufrichtung schauen.
		look_direction = move_dir.normalized()
		aim_point = global_position + look_direction * STICK_AIM_DISTANCE


func _update_stamina(sprinting: bool, delta: float) -> void:
	if sprinting:
		stamina -= sprint_drain * delta
		_since_sprint = 0.0
		if stamina <= 0.0:
			stamina = 0.0
			exhausted = true
	else:
		_since_sprint += delta
		if _since_sprint >= regen_delay:
			stamina = minf(max_stamina, stamina + stamina_regen * delta)
	if exhausted and stamina >= exhausted_recover_at:
		exhausted = false


func _update_battery(delta: float) -> void:
	flashlight_style.battery_share = battery / battery_seconds if battery_seconds > 0.0 else 1.0
	if flashlight_on:
		battery = maxf(0.0, battery - delta)
		if battery <= 0.0:
			set_flashlight(false)


func _emit_step() -> void:
	var surface: FootstepSurface = get_floor_surface()
	current_surface = surface
	var strength: float = walk_noise
	var label: String = "step_walk"
	var volume: float = STEP_VOLUME_WALK_DB
	var sneaking: bool = move_mode == MoveMode.SNEAK
	match move_mode:
		MoveMode.SNEAK:
			strength = sneak_noise
			label = "step_sneak"
			volume = STEP_VOLUME_SNEAK_DB
		MoveMode.SPRINT:
			strength = sprint_noise
			label = "step_sprint"
			volume = STEP_VOLUME_SPRINT_DB
	var sound: StringName = DEFAULT_SNEAK_SOUND if sneaking else DEFAULT_STEP_SOUND
	var pitch: float = 1.0
	if surface != null:
		sound = surface.sneak_sound if sneaking else surface.step_sound
		volume += surface.volume_offset_db
		pitch = surface.pitch_scale
		strength *= surface.noise_factor
	var stream: AudioStream = Sfx.get_sound(sound)
	if _step_audio.stream != stream:
		_step_audio.stream = stream
	_step_audio.volume_db = volume + step_volume_boost_db
	_step_audio.pitch_scale = pitch
	_step_audio.play()
	StimulusBus.emit_sound(global_position, strength, self, true, label)


## Sucht das nächstgelegene Interactable; bevorzugt das, auf das der Spieler schaut.
func _update_interactable() -> void:
	if is_hidden():
		current_interactable = hiding_spot
		return
	var best: Interactable = null
	var best_score: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"interactables"):
		var it: Interactable = node as Interactable
		if it == null or not it.can_interact(self):
			continue
		var to: Vector3 = it.get_interaction_position() - global_position
		# Nur auf dem eigenen Deck (P3-02): nichts durch Decke oder Boden hindurch.
		if absf(to.y) > INTERACT_MAX_HEIGHT:
			continue
		to.y = 0.0
		var d: float = to.length()
		if d > it.interaction_range:
			continue
		var facing: float = 1.0 if d < INTERACT_NEAR else look_direction.dot(to / d)
		var score: float = d - facing * INTERACT_FACING_WEIGHT
		if score < best_score:
			best_score = score
			best = it
	current_interactable = best
