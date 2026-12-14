class_name LoadingScreen
extends CanvasLayer
## Ladebildschirm im Stil des Hauptmenüs (dunkel, rotes Notlicht-Glühen, Titel).
## Zeigt einen Fortschrittsbalken, einen Status (DE/EN über Übersetzungen) mit laufenden
## Punkten und einen zufälligen Tipp. Liegt über allem (auch Tod/Pause) und schluckt Eingaben.
## Wird vom SceneLoader gesteuert (call down): show_screen(), set_progress(), hide_screen().

const TIP_KEYS: Array[StringName] = [&"LOADING_TIP_1", &"LOADING_TIP_2", &"LOADING_TIP_3",
	&"LOADING_TIP_4", &"LOADING_TIP_5"]
const MAX_DOTS: int = 3

## Sekunden je Punkt der Lauf-Animation hinter dem Status.
@export var dot_interval: float = 0.35
## Wie schnell der Balken dem Zielwert folgt (Anteil pro Sekunde).
@export var progress_follow: float = 1.6
## Ausblenden am Ende.
@export var fade_time: float = 0.35
## Sanftes Atmen des Glühens (unter 1 Hz, keine Blitze; Art Direction 5.5).
@export var breath_hz: float = 0.35
@export var breath_depth: float = 0.12
@export var glow_intensity: float = 0.9

var _target: float = 0.0
var _shown: float = 0.0
var _time: float = 0.0
var _status_key: StringName = &""
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _root: Control = $Root
@onready var _glow: ColorRect = %Glow
@onready var _bar: ProgressBar = %Bar
@onready var _status: Label = %Status
@onready var _tip: Label = %Tip


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(false)
	# Kosmetisch: eigener Zufall, nicht RunState.rng (der gehört dem Run).
	_rng.randomize()


func _process(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, _target, progress_follow * delta)
	_bar.value = _shown * _bar.max_value
	var dots: int = int(_time / dot_interval) % (MAX_DOTS + 1)
	_status.text = tr(_status_key) + ".".repeat(dots)
	var breath: float = glow_intensity - breath_depth * (0.5 + 0.5 * sin(TAU * breath_hz * _time))
	(_glow.material as ShaderMaterial).set_shader_parameter(&"intensity", breath)


## Sofort sichtbar machen (Balken auf 0, neuer Tipp).
func show_screen() -> void:
	_target = 0.0
	_shown = 0.0
	_time = 0.0
	_bar.value = 0.0
	_root.modulate.a = 1.0
	_tip.text = tr(TIP_KEYS[_rng.randi() % TIP_KEYS.size()])
	set_progress(0.0, &"LOADING_STATUS_RESOURCES")
	visible = true
	set_process(true)


## Fortschritt 0..1 (nur vorwärts) und Statustext (Übersetzungsschlüssel).
func set_progress(fraction: float, status_key: StringName = &"") -> void:
	_target = maxf(_target, clampf(fraction, 0.0, 1.0))
	if status_key != &"":
		_status_key = status_key
		_status.text = tr(_status_key)


## Balken sofort auf den Zielwert setzen (z. B. vor einem langen Frame).
func snap_progress() -> void:
	_shown = _target
	_bar.value = _shown * _bar.max_value


## Ausblenden; kehrt zurück, wenn der Bildschirm weg ist.
func hide_screen() -> void:
	_target = 1.0
	snap_progress()
	var tween: Tween = create_tween()
	tween.tween_property(_root, ^"modulate:a", 0.0, fade_time)
	await tween.finished
	visible = false
	set_process(false)
