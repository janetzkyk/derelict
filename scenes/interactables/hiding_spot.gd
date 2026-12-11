class_name HidingSpot
extends Interactable
## Spind, in dem sich der Spieler verstecken kann. Lokale +Z-Achse ist die Vorderseite.
## Drinnen sendet der Spieler nur ein leises Atemgeräusch (0,02). Atmen und Herzschlag
## hört nur der Spieler, und nur solange er im Spind sitzt (Ein-/Ausblenden).
## Leuchtstreifen und Griff an der Tür machen Spinde im Dunkeln erkennbar.
## Ein suchendes Alien findet den Spieler nur, wenn es diesen Spind gezielt prüft.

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
## Lautstärke, ab der ein ausgeblendeter Loop als stumm gilt.
const SILENT_DB: float = -60.0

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

var occupant: Player = null

var _breath_timer: float = 0.0
var _anim: Tween
var _breathing: AudioStreamPlayer
var _heartbeat: AudioStreamPlayer
var _loop_fade: Tween

@onready var _door_pivot: Node3D = $DoorPivot
@onready var _audio: AudioStreamPlayer3D = $Audio


func _ready() -> void:
	add_to_group(&"hiding_spots")
	var material: Material = body_material if body_material != null else GrayboxMaterials.locker()
	($Body/MeshInstance3D as MeshInstance3D).material_override = material
	($DoorPivot/DoorMesh as MeshInstance3D).material_override = material
	for child: Node in $DoorPivot/Slits.get_children():
		(child as MeshInstance3D).material_override = GrayboxMaterials.dark()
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
		StimulusBus.emit_sound(global_position, breath_noise, occupant, true, "breath")


func get_prompt(player: Player) -> String:
	if occupant == player:
		return tr(&"PROMPT_LEAVE_HIDE")
	return tr(&"PROMPT_HIDE")


func can_interact(player: Player) -> bool:
	return occupant == null or occupant == player


func interact(player: Player) -> void:
	super.interact(player)
	if occupant == player:
		occupant = null
		_fade_loops(false)
		_swing_door()
		player.exit_hiding(self)
		exited.emit(player)
	elif occupant == null:
		occupant = player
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
	return global_position + global_basis.z * distance


func get_facing() -> Vector3:
	return global_basis.z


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
