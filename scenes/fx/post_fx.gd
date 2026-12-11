class_name PostFx
extends CanvasLayer
## Post-Processing-Stapel nach Art Direction 5.4 (AP-06): Film-Grain, Vignette und
## pulsabhängige chromatische Aberration. Der Puls kommt vom Herzschlag-Wert des Spielers
## (ProximityAudio.pulse); im Jumpscare setzt Main ihn auf den Höchstwert.
## Regler aus GameSettings skalieren jeden Effekt einzeln bis 0; sind alle 0, ist der
## Effekt-Pass ganz aus (kein Bildschirm-Kopieren).

## Grain-Intensität bei Regler 100 %. Wirkt auch in dunklen Bildteilen (absoluter Anteil),
## sonst ist es im fast schwarzen Schiff unsichtbar.
@export_range(0.0, 0.2, 0.005) var grain_intensity: float = 0.07
## Vignette bei Regler 100 % (Abdunklung der Ecken, 0-1).
@export_range(0.0, 1.0, 0.05) var vignette_intensity: float = 0.55
## Aberration am Bildrand in Pixeln ohne Puls (immer sichtbar, damit der Regler wirkt).
@export var aberration_base_px: float = 1.5
## Zusätzliche Aberration am Bildrand in Pixeln bei Puls 1.
@export var aberration_pulse_px: float = 3.0
## Wie schnell der angezeigte Puls dem Wert folgt (pro Sekunde).
@export var pulse_follow: float = 4.0

## Quelle des Herzschlag-Werts (von Main gesetzt).
var pulse_source: ProximityAudio = null

var _pulse: float = 0.0
## Erzwungener Puls (Jumpscare), negativ = keiner.
var _forced_pulse: float = -1.0

@onready var _rect: ColorRect = $Effect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.settings_changed.connect(_apply_settings)
	_apply_settings()


func _process(delta: float) -> void:
	var target: float = 0.0
	if _forced_pulse >= 0.0:
		target = _forced_pulse
	elif pulse_source != null and is_instance_valid(pulse_source):
		target = pulse_source.pulse
	_pulse = move_toward(_pulse, target, pulse_follow * delta) if _forced_pulse < 0.0 else target
	(_rect.material as ShaderMaterial).set_shader_parameter(&"aberration_px", get_aberration_px())


## Jumpscare: Puls auf `value` festhalten; `force_pulse(-1)` gibt ihn wieder frei.
func force_pulse(value: float) -> void:
	_forced_pulse = value


## Aktuelle Aberration am Bildrand in Pixeln (für Tests).
func get_aberration_px() -> float:
	return (aberration_base_px + aberration_pulse_px * _pulse) * GameSettings.effect_aberration


func get_pulse() -> float:
	return _pulse


func _apply_settings() -> void:
	var mat: ShaderMaterial = _rect.material as ShaderMaterial
	mat.set_shader_parameter(&"grain", grain_intensity * GameSettings.effect_grain)
	mat.set_shader_parameter(&"vignette", vignette_intensity * GameSettings.effect_vignette)
	_rect.visible = GameSettings.effect_grain > 0.0 or GameSettings.effect_vignette > 0.0 or GameSettings.effect_aberration > 0.0
