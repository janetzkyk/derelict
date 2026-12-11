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

var _beam: MeshInstance3D = null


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
