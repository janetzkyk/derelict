class_name PostFx
extends CanvasLayer
## Post-Processing-Stapel nach Art Direction 5.4 (AP-06): Film-Grain, Vignette und
## pulsabhängige chromatische Aberration. Der Puls kommt vom Herzschlag-Wert des Spielers
## (ProximityAudio.pulse); im Jumpscare setzt Main ihn auf den Höchstwert.
## Regler aus GameSettings skalieren jeden Effekt einzeln bis 0; sind alle 0, ist der
## Effekt-Pass ganz aus (kein Bildschirm-Kopieren).

const VIGNETTE_INNER: float = 0.3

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

@export_group("Körper-Feedback (P3-07)")
## Erschöpfung: Bildränder ziehen sich zusammen (innerer Vignette-Radius sinkt um diesen Wert)
## und dunkeln zusätzlich ab.
@export var exhaustion_tighten: float = 0.2
@export var exhaustion_vignette: float = 0.25
## Ab diesem Ausdaueranteil beginnt der Effekt (voll bei 0 bzw. Erschöpfung).
@export var exhaustion_start: float = 0.4
## Schaden: dunkelroter, entsättigter Rand. Stärke = fehlende Gesundheit × health_weight
## + aktueller Schaden pro Sekunde / damage_rate_full.
@export var health_weight: float = 0.6
@export var damage_rate_full: float = 10.0
@export var damage_color: Color = Color(0.35, 0.0, 0.0)
## Pulsieren in der Gefahrenzone (Hz, aus bei „Lichtblitze aus").
@export var damage_pulse_hz: float = 1.2
@export var damage_pulse_depth: float = 0.35
## Wie schnell die Anzeige den Werten folgt (pro Sekunde).
@export var body_follow: float = 2.0

## Quelle des Herzschlag-Werts (von Main gesetzt).
var pulse_source: ProximityAudio = null
## Spieler für Ausdauer und Gesundheit (von Main gesetzt; leer = kein Körper-Feedback).
var body_source: Player = null
## Aktuelle Stärken 0..1 (für Tests).
var exhaustion: float = 0.0
var damage: float = 0.0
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
	var mat: ShaderMaterial = _rect.material as ShaderMaterial
	mat.set_shader_parameter(&"aberration_px", get_aberration_px())
	_update_body(delta, mat)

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
	_rect.visible = GameSettings.effect_grain > 0.0 or GameSettings.effect_vignette > 0.0 or GameSettings.effect_aberration > 0.0


## Ausdauer -> Bildränder ziehen sich zusammen; Schaden -> roter, entsättigter Rand.
## Beides skaliert mit dem Vignette-Regler.
func _update_body(delta: float, mat: ShaderMaterial) -> void:
	var exhaust_target: float = 0.0
	var damage_target: float = 0.0
	var in_hazard: bool = false
	if body_source != null and is_instance_valid(body_source) and not body_source.is_dead:
		if body_source.max_stamina > 0.0:
			exhaust_target = clampf(inverse_lerp(exhaustion_start, 0.0, body_source.stamina / body_source.max_stamina), 0.0, 1.0)
			if body_source.exhausted:
				exhaust_target = 1.0
		if body_source.health != null:
			var h: HealthComponent = body_source.health
			in_hazard = h.recent_damage > 0.0
			damage_target = clampf((1.0 - h.get_fraction()) * health_weight + h.recent_damage / damage_rate_full, 0.0, 1.0)
	exhaustion = move_toward(exhaustion, exhaust_target, body_follow * delta)
	damage = move_toward(damage, damage_target, body_follow * delta)
	var strength: float = GameSettings.effect_vignette
	var shown_damage: float = damage
	if in_hazard and not GameSettings.flashes_off and damage_pulse_hz > 0.0:
		shown_damage *= 1.0 - damage_pulse_depth * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * damage_pulse_hz))
	mat.set_shader_parameter(&"vignette", (vignette_intensity + exhaustion_vignette * exhaustion) * strength)
	mat.set_shader_parameter(&"vignette_inner", VIGNETTE_INNER - exhaustion_tighten * exhaustion * minf(strength, 1.0))
	mat.set_shader_parameter(&"damage", clampf(shown_damage * strength, 0.0, 1.0))
	mat.set_shader_parameter(&"damage_color", damage_color)


## Innerer Vignette-Radius, den der Shader gerade nutzt (für Tests).
func get_vignette_inner() -> float:
	return float((_rect.material as ShaderMaterial).get_shader_parameter(&"vignette_inner"))


func get_damage_shown() -> float:
	return float((_rect.material as ShaderMaterial).get_shader_parameter(&"damage"))
