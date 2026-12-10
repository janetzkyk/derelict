class_name EnvironmentController
extends WorldEnvironment
## Wendet Grafikstufe (QualityPreset) und Helligkeit aus GameSettings zur Laufzeit auf das
## Environment an. Umschalten im Menü wirkt sofort, ohne Neustart.
## Das Basis-Environment in der Szene beschreibt „Hoch"; niedrigere Stufen schalten ab/reduzieren.

## Grundbelichtung bei Helligkeit 1.0.
@export var base_exposure: float = 1.0
## Volumetrische Nebeldichte bei Stufe „Hoch".
@export var base_fog_density: float = 0.012


func _ready() -> void:
	GameSettings.settings_changed.connect(apply_settings)
	apply_settings()


func apply_settings() -> void:
	if environment == null:
		return
	var preset: QualityPreset = GameSettings.get_quality_preset()
	environment.ssao_enabled = preset.ssao_enabled
	environment.volumetric_fog_enabled = preset.volumetric_fog_enabled
	environment.volumetric_fog_density = base_fog_density * preset.fog_density_factor
	environment.glow_enabled = preset.glow_enabled
	# Helligkeit wirkt erst, wenn das Spiel wieder läuft (sonst flackert der Hintergrund
	# hinter dem Pausenmenü beim Regler-Ziehen); siehe _process.
	if not get_tree().paused:
		_apply_brightness()
	get_tree().call_group(&"reflection_probes", &"set_visible", preset.reflection_probes)


func _process(_delta: float) -> void:
	# Läuft nur ohne Pause (pausierbarer Knoten): übernimmt eine im Pausenmenü geänderte Helligkeit.
	if environment != null and not is_equal_approx(environment.tonemap_exposure, base_exposure * GameSettings.brightness):
		_apply_brightness()


func _apply_brightness() -> void:
	environment.tonemap_exposure = base_exposure * GameSettings.brightness
