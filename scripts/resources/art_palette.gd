class_name ArtPalette
extends Resource
## Zentrale Farb- und Lichtpalette der Art Direction (AP-01, Abschnitt 3).
## Alle Lampen, Terminals, Status-Lampen und Shader lesen ihre Farben von hier: Eine Änderung
## in resources/art/palette.tres wirkt im ganzen Slice. Shader bekommen die Signalfarben als
## globale Uniforms (apply_shader_globals), Skripte über ArtPalette.current().
## Signalfarben haben genau eine Bedeutung (strikte Hierarchie, Abschnitt 3.2):
##   Kaltweiß = Taschenlampe (der Spieler), Rot = Notlicht/Gefahr für das Leben,
##   Bernstein = Information und Bedienung, Gelb-Schwarz = physische Gefahr (nur als Streifen).

const PATH: String = "res://resources/art/palette.tres"
## Namen der globalen Shader-Uniforms (project.godot, [shader_globals]).
const GLOBAL_FLASHLIGHT: StringName = &"signal_flashlight"
const GLOBAL_EMERGENCY: StringName = &"signal_emergency"
const GLOBAL_AMBER: StringName = &"signal_amber"
const GLOBAL_HAZARD_YELLOW: StringName = &"signal_hazard_yellow"
const GLOBAL_HAZARD_BLACK: StringName = &"signal_hazard_black"
const GLOBAL_NEUTRAL_WARM: StringName = &"signal_neutral_warm"
const GLOBAL_CUT_CAP: StringName = &"cut_cap_color"

@export_group("Signal- und Lichtfarben (3.2)")
## Rang 1: Taschenlampe. Einzige weiße Lichtquelle mit hartem Schatten.
@export var flashlight: Color = Color("#DCE6FF")
## Rang 2: Notlicht, Alarm, Lebensgefahr. Flächig, pulsiert höchstens 1x pro Sekunde.
@export var emergency: Color = Color("#FF2A1A")
## Rang 3: Information und Bedienung (Terminals, CRT-Schrift, Status-Lampen, Benutzbares).
@export var amber: Color = Color("#FFB000")
## Rang 4: Gefahrenstreifen (nur als Decal/Muster, kein Licht).
@export var hazard_yellow: Color = Color("#D9A800")
@export var hazard_black: Color = Color("#111111")
## Reste normaler Beleuchtung bei Strom, sehr gedämpft, nie heller als die Taschenlampe.
@export var neutral_warm: Color = Color("#FFD9A8")

@export_group("Grundmaterialien (3.1)")
@export var anthracite_paint: Color = Color("#2B2D30")
@export var bluegray_panel: Color = Color("#4A5560")
@export var brushed_steel: Color = Color("#8C9196")
@export var checker_plate: Color = Color("#5E6266")
@export var rubber: Color = Color("#1E1F21")
@export var medbay_plastic: Color = Color("#B5B1A6")
@export var band_bluegray: Color = Color("#5B6B7A")
@export var band_ochre: Color = Color("#8A7A55")
@export var band_graygreen: Color = Color("#5F6B5C")
## Schnittkante des Wand-Cutaways (Abschnitt 2.2 / 5.3).
@export var cut_cap: Color = Color("#0E0F10")
## Grenzen für Albedo (ohne Markierungen und Decals).
@export var albedo_max: Color = Color("#C8C8C8")
@export var albedo_min: Color = Color("#1A1A1A")

@export_group("Aliens (4)")
@export var listener_chitin: Color = Color("#16130F")
@export var shade_skin: Color = Color("#0B0B0C")

@export_group("Lichtstärken")
## Taschenlampe (SpotLight3D) und ihr schwacher Streuschein am Spieler.
@export var flashlight_energy: float = 14.0
@export var flashlight_spill_energy: float = 0.35
## Rotes Notlicht (flächig, gedämpft).
@export var emergency_energy: float = 1.6
## Neutral-warme Grundbeleuchtung bei Strom (Raumlampe). Muss klar unter der Taschenlampe bleiben.
@export var neutral_warm_energy: float = 1.1
## Bernsteinfarbene Status-Lampen und Bildschirme (Emission).
@export var amber_glow: float = 2.2
@export var amber_light_energy: float = 0.6
## Leuchtende Notlicht-Körper (Emission), rote Fläche.
@export var emergency_glow: float = 2.5

static var _cached: ArtPalette = null


## Die eine Palette des Spiels (aus resources/art/palette.tres).
static func current() -> ArtPalette:
	if _cached == null:
		_cached = load(PATH) as ArtPalette
		if _cached == null:
			_cached = ArtPalette.new()
	return _cached


## Für Tests und Editor-Werkzeuge: eine andere Palette einsetzen (null = Datei neu laden).
static func set_current(palette: ArtPalette) -> void:
	_cached = palette
	if palette != null:
		palette.apply_shader_globals()


## Liefert eine Signalfarbe über ihren Namen (flashlight, emergency, amber, ...).
func signal_color(signal_name: StringName) -> Color:
	var value: Variant = get(signal_name)
	return value as Color if value is Color else Color.MAGENTA


## Schreibt die Signalfarben in die globalen Shader-Uniforms und meldet die Änderung.
func apply_shader_globals() -> void:
	RenderingServer.global_shader_parameter_set(GLOBAL_FLASHLIGHT, flashlight)
	RenderingServer.global_shader_parameter_set(GLOBAL_EMERGENCY, emergency)
	RenderingServer.global_shader_parameter_set(GLOBAL_AMBER, amber)
	RenderingServer.global_shader_parameter_set(GLOBAL_HAZARD_YELLOW, hazard_yellow)
	RenderingServer.global_shader_parameter_set(GLOBAL_HAZARD_BLACK, hazard_black)
	RenderingServer.global_shader_parameter_set(GLOBAL_NEUTRAL_WARM, neutral_warm)
	RenderingServer.global_shader_parameter_set(GLOBAL_CUT_CAP, cut_cap)
	emit_changed()


## Leuchtmaterial in einer Signalfarbe (für Status-Lampen, Bildschirme, Notlicht-Körper).
func make_glow_material(signal_name: StringName, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var c: Color = signal_color(signal_name)
	m.albedo_color = c.darkened(0.6)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.set_meta(&"palette_signal", signal_name)
	return m
