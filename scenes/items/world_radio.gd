class_name WorldRadio
extends Interactable
## Abgelegtes Radio. activate() spielt `duration` Sekunden lang lautes Rauschen
## und sendet dabei regelmäßig einen Geräusch-Reiz.

signal activated
signal finished
signal picked_up

const LED_ON_COLOR: Color = Color(1.0, 0.15, 0.1)
const LED_OFF_COLOR: Color = Color(0.25, 0.16, 0.02)
const LED_ON_ENERGY: float = 4.0
const LED_OFF_ENERGY: float = 1.0
const BODY_COLOR: Color = Color(0.17, 0.18, 0.19)

@export var noise: float = 0.9
@export var duration: float = 8.0
@export var emit_interval: float = 0.5

var is_active: bool = false

var _data: ItemData = null
var _time_left: float = 0.0
var _emit_timer: float = 0.0

@onready var _audio: AudioStreamPlayer3D = $Audio
@onready var _led: MeshInstance3D = $Led


func _ready() -> void:
	add_to_group(&"radios")
	($Body as MeshInstance3D).material_override = GrayboxMaterials.colored(BODY_COLOR)
	($Antenna as MeshInstance3D).material_override = GrayboxMaterials.dark()
	_audio.stream = Sfx.radio_static()
	_set_led(false)


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	_time_left -= delta
	_emit_timer -= delta
	if _emit_timer <= 0.0:
		_emit_timer = emit_interval
		StimulusBus.emit_sound(global_position, noise, self, false, "radio")
	if _time_left <= 0.0:
		is_active = false
		_audio.stop()
		_set_led(false)
		finished.emit()


## Übernimmt Lautstärke und Dauer aus den Item-Daten.
func setup(data: ItemData) -> void:
	_data = data
	noise = data.use_noise
	duration = data.effect_duration


func activate() -> void:
	if is_active:
		_time_left = duration
		return
	is_active = true
	_time_left = duration
	_emit_timer = 0.0
	_audio.play()
	_set_led(true)
	activated.emit()


func get_prompt(_player: Player) -> String:
	return tr(&"PROMPT_PICKUP") % tr(&"ITEM_RADIO")


func interact(player: Player) -> void:
	super.interact(player)
	if picked_up.get_connections().is_empty() and _data != null:
		# Kein Slot wartet auf das Radio: als neues Item ins Inventar legen.
		player.inventory.add_item(_data, 1)
	picked_up.emit()
	queue_free()


func _set_led(on: bool) -> void:
	_led.material_override = GrayboxMaterials.emissive(LED_ON_COLOR if on else LED_OFF_COLOR, LED_ON_ENERGY if on else LED_OFF_ENERGY)
