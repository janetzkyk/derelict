class_name FlashlightStyle
extends Node
## Taschenlampe nach Art Direction 5.2 (AP-04): kaltweiß aus der Palette, Kegel ca. 32°
## (SpotLight3D.spot_angle ist der halbe Winkel), Schatten an. Sichtbarer Strahl über
## dünnen Nebel (Mittel/Hoch: light_volumetric_fog_energy) oder über einen additiven
## Lichtkegel-Mesh (Niedrig, QualityPreset.beam_mesh). Liest Palette und Grafikstufe
## und folgt deren Änderungen.

const BEAM_NODE_NAME: String = "BeamCone"
const CONE_SEGMENTS: int = 24

## Gesteuerte Lampe und Nachleuchten (Grundlicht um den Spieler).
@export var light: SpotLight3D
@export var afterglow: OmniLight3D
## Halber Öffnungswinkel in Grad (Art Direction: Kegel 30-35°).
@export var half_angle_deg: float = 16.0
## Weicher Rand des Lichtkegels.
@export var angle_attenuation: float = 0.9
## Strahl im volumetrischen Nebel (nur wenn die Stufe Nebel hat).
@export var fog_energy: float = 0.6
## Länge und Material des Lichtkegel-Meshes (Stufe „Niedrig").
@export var beam_length: float = 7.0
@export var beam_material: Material
@export_group("Schwacher Akku (P3-07)")
## Unter diesem Akkuanteil wird das Licht gelblicher und flackert.
@export var low_share: float = 0.2
## Farbe bei leerem Akku (warm, gelblich).
@export var low_color: Color = Color(1.0, 0.78, 0.42)
## Helligkeit bei leerem Akku (Anteil der normalen).
@export var low_energy_factor: float = 0.6
## Flackern: Helligkeit während eines Aussetzers, Dauer und Pausen (Sekunden).
@export var flicker_dip: float = 0.25
@export var flicker_duration: float = 0.07
@export var flicker_gap_min: float = 0.4
@export var flicker_gap_max: float = 2.2

## Akkuanteil 0..1 (setzt der Spieler, "call down").
var battery_share: float = 1.0
## Zählt Aussetzer (für Tests).
var flicker_events: int = 0
var _beam: MeshInstance3D = null
var _base_color: Color = Color.WHITE
var _base_energy: float = 1.0
var _flicker_left: float = 0.0
var _flicker_gap: float = 1.0


func _ready() -> void:
	if light == null:
		return
	_beam = _make_beam()
	light.add_child(_beam)
	ArtPalette.current().changed.connect(apply_style)
	GameSettings.settings_changed.connect(apply_style)
	apply_style()


func _exit_tree() -> void:
	var palette: ArtPalette = ArtPalette.current()
	if palette.changed.is_connected(apply_style):
		palette.changed.disconnect(apply_style)
	if GameSettings.settings_changed.is_connected(apply_style):
		GameSettings.settings_changed.disconnect(apply_style)


## Farbe, Winkel, Nebelstrahl und Kegel-Mesh nach Palette und Grafikstufe setzen.
func apply_style() -> void:
	var palette: ArtPalette = ArtPalette.current()
	var preset: QualityPreset = GameSettings.get_quality_preset()
	_base_color = palette.flashlight
	_base_energy = palette.flashlight_energy
	light.light_color = palette.flashlight
	light.light_energy = palette.flashlight_energy
	light.spot_angle = half_angle_deg
	light.spot_angle_attenuation = angle_attenuation
	light.shadow_enabled = true
	light.light_volumetric_fog_energy = 0.0 if preset.beam_mesh else fog_energy
	if afterglow != null:
		afterglow.light_color = palette.flashlight
		afterglow.light_energy = palette.flashlight_spill_energy
	if _beam != null:
		_beam.visible = preset.beam_mesh


## Schwacher Akku: gelblicher, dunkler und mit Aussetzern (höchstens FlickerLight.MAX_FLASHES_PER_SECOND;
## mit „Lichtblitze aus" kein Flackern, nur die Farbe).
func _process(delta: float) -> void:
	if light == null:
		return
	var weak: float = get_weakness()
	var energy: float = _base_energy * lerpf(1.0, low_energy_factor, weak)
	light.light_color = _base_color.lerp(low_color, weak)
	if weak > 0.0 and light.visible and not GameSettings.flashes_off:
		_flicker_gap -= delta
		if _flicker_gap <= 0.0:
			_flicker_left = flicker_duration
			flicker_events += 1
			var gap: float = lerpf(flicker_gap_max, flicker_gap_min, weak)
			_flicker_gap = maxf(randf_range(gap * 0.6, gap * 1.4), 1.0 / FlickerLight.MAX_FLASHES_PER_SECOND)
	else:
		_flicker_left = 0.0
	if _flicker_left > 0.0:
		_flicker_left -= delta
		energy *= flicker_dip
	light.light_energy = energy


## 0 = Akku über der Schwelle, 1 = leer.
func get_weakness() -> float:
	return clampf(1.0 - battery_share / low_share, 0.0, 1.0) if low_share > 0.0 else 0.0


## Lichtkegel-Mesh entlang -Z des Lichts, Spitze in der Lampe.
func _make_beam() -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = tan(deg_to_rad(half_angle_deg)) * beam_length
	cone.height = beam_length
	cone.radial_segments = CONE_SEGMENTS
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.name = BEAM_NODE_NAME
	beam.mesh = cone
	beam.material_override = beam_material
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Zylinder-Achse (+Y) auf +Z drehen: Spitze am Licht, Kegel öffnet sich nach -Z.
	beam.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -beam_length * 0.5))
	return beam


## Ist der Lichtkegel-Mesh aktiv (für Tests)?
func is_beam_mesh_visible() -> bool:
	return _beam != null and _beam.visible
