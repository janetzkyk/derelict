extends Node
## Autoload GameSettings: Lautstärken (Audio-Busse), Grafikstufe, Auflösungsskalierung,
## Helligkeit, Untertitel, Textgröße, Jumpscare-Optionen und Vollbild. Wird als
## ConfigFile in user://settings.cfg gespeichert und beim Start geladen.
## Merkt sich außerdem das zuletzt benutzte Eingabegerät (Tastatur/Maus oder Controller)
## für die Tastenhinweise im HUD.

signal settings_changed
signal input_device_changed(gamepad: bool)

enum Quality { LOW, MEDIUM, HIGH }
## Kamera-Wackeln (Art Direction 5.5): Voll / Reduziert / Aus, auch im Jumpscare.
enum CameraShake { FULL, REDUCED, OFF }

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION_AUDIO: String = "audio"
const SECTION_VIDEO: String = "video"
const SECTION_GAME: String = "game"
const BUS_MASTER: StringName = &"Master"
const BUS_SFX: StringName = &"SFX"
## Menümusik.
const BUS_MUSIC: StringName = &"Music"
const BUS_AMBIENCE: StringName = &"Ambience"
const BUS_VOICE: StringName = &"Voice"
const BUS_UI: StringName = &"UI"
const BUS_JUMPSCARE: StringName = &"Jumpscare"
const DEFAULT_MASTER_VOLUME: float = 0.8
const DEFAULT_SFX_VOLUME: float = 1.0
const DEFAULT_MUSIC_VOLUME: float = 0.7
const DEFAULT_AMBIENCE_VOLUME: float = 0.7
const DEFAULT_VOICE_VOLUME: float = 1.0
const DEFAULT_UI_VOLUME: float = 0.8
const DEFAULT_QUALITY: Quality = Quality.HIGH
const DEFAULT_RENDER_SCALE: float = 1.0
const MIN_RENDER_SCALE: float = 0.5
const DEFAULT_BRIGHTNESS: float = 1.0
const MIN_BRIGHTNESS: float = 0.6
const MAX_BRIGHTNESS: float = 1.6
const MIN_TEXT_SCALE: float = 0.8
const MAX_TEXT_SCALE: float = 1.8
## Bildeffekte (Art Direction 5.5): Regler 0..1 je Effekt, 1 = Vorgabe der Art Direction.
const DEFAULT_EFFECT_STRENGTH: float = 1.0
## Höchstwert der Effekt-Regler (2.0 = 200 %).
const MAX_EFFECT_STRENGTH: float = 2.0
## Faktor des Kamera-Wackelns je Stufe (Voll, Reduziert, Aus).
const CAMERA_SHAKE_FACTORS: Array[float] = [1.0, 0.35, 0.0]
## Umgebungsvariable, die SteamOS auf dem Steam Deck setzt.
const STEAM_DECK_ENV: String = "SteamDeck"
## Positionaler Schattenatlas: Quadrant 0 mit genau einem Schatten (höchste Auflösung,
## bekommt das größte Licht auf dem Bildschirm, praktisch immer die Taschenlampe).
const SHADOW_QUADRANT_SUBDIV: Array[Viewport.PositionalShadowAtlasQuadrantSubdiv] = [
	Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1,
	Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4,
	Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4,
	Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16,
]
const QUALITY_PRESETS: Array[String] = [
	"res://resources/quality/quality_low.tres",
	"res://resources/quality/quality_medium.tres",
	"res://resources/quality/quality_high.tres",
]
## Namen der Controller-Tasten (Xbox-/Steam-Deck-Belegung) für die Hinweise.
const PAD_BUTTON_NAMES: Dictionary = {
	0: "A", 1: "B", 2: "X", 3: "Y", 4: "View", 6: "Menu", 7: "L3", 8: "R3",
	9: "LB", 10: "RB", 11: "↑", 12: "↓", 13: "←", 14: "→",
}
const PAD_AXIS_NAMES: Dictionary = {4: "LT", 5: "RT"}

var master_volume: float = DEFAULT_MASTER_VOLUME
var sfx_volume: float = DEFAULT_SFX_VOLUME
var music_volume: float = DEFAULT_MUSIC_VOLUME
var ambience_volume: float = DEFAULT_AMBIENCE_VOLUME
var voice_volume: float = DEFAULT_VOICE_VOLUME
var ui_volume: float = DEFAULT_UI_VOLUME
var fullscreen: bool = false
var quality: Quality = DEFAULT_QUALITY
var render_scale: float = DEFAULT_RENDER_SCALE
var brightness: float = DEFAULT_BRIGHTNESS
var subtitles: bool = true
var text_scale: float = 1.0
## Jumpscare-Intensität „Reduziert": kein Blitz, keine Verzerrung, leiserer Schrei.
var jumpscare_reduced: bool = false
var flashes_off: bool = false
## Bildeffekte (0 = aus, 1 = Vorgabe).
var effect_grain: float = DEFAULT_EFFECT_STRENGTH
var effect_aberration: float = DEFAULT_EFFECT_STRENGTH
var effect_vignette: float = DEFAULT_EFFECT_STRENGTH
var camera_shake: CameraShake = CameraShake.FULL
## Dezente bernsteinfarbene Kontur um benutzbare Objekte in Reichweite.
var interaction_highlight: bool = false
## P3-07 (Barrierefreiheit): Ausdauer, Akku und Gesundheit zusätzlich als Zahl im HUD.
var show_values: bool = false
## Hinweis auf Blitzeffekte wurde beim ersten Start gezeigt.
var flash_warning_seen: bool = false
var last_input_gamepad: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	_apply_audio()
	if fullscreen:
		_apply_window()
	apply_viewport()


func _input(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5)
	var keys: bool = event is InputEventKey or event is InputEventMouseButton
	if (pad and not last_input_gamepad) or (keys and last_input_gamepad):
		last_input_gamepad = pad
		input_device_changed.emit(pad)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		set_fullscreen(not fullscreen)
		get_viewport().set_input_as_handled()


## Tastenhinweis für eine Aktion passend zum zuletzt benutzten Gerät, z. B. "[E]" oder "(A)".
func key_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	for ev: InputEvent in InputMap.action_get_events(action):
		if last_input_gamepad:
			if ev is InputEventJoypadButton:
				return "(%s)" % PAD_BUTTON_NAMES.get((ev as InputEventJoypadButton).button_index, "?")
			if ev is InputEventJoypadMotion:
				return "(%s)" % PAD_AXIS_NAMES.get((ev as InputEventJoypadMotion).axis, "?")
		else:
			if ev is InputEventKey:
				var key: InputEventKey = ev as InputEventKey
				var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
				return "[%s]" % OS.get_keycode_string(code)
			if ev is InputEventMouseButton:
				return "[%s]" % ("LMB" if (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT else "RMB")
	return "?"


func get_quality_preset() -> QualityPreset:
	return load(QUALITY_PRESETS[quality]) as QualityPreset


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_and_save()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_and_save()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_and_save()


func set_ambience_volume(value: float) -> void:
	ambience_volume = clampf(value, 0.0, 1.0)
	_apply_and_save()


func set_voice_volume(value: float) -> void:
	voice_volume = clampf(value, 0.0, 1.0)
	_apply_and_save()


func set_ui_volume(value: float) -> void:
	ui_volume = clampf(value, 0.0, 1.0)
	_apply_and_save()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_window()
	save_settings()


func set_quality(value: Quality) -> void:
	quality = value
	render_scale = get_quality_preset().render_scale
	apply_viewport()
	save_settings()


func set_render_scale(value: float) -> void:
	render_scale = clampf(value, MIN_RENDER_SCALE, 1.0)
	apply_viewport()
	save_settings()


func set_brightness(value: float) -> void:
	brightness = clampf(value, MIN_BRIGHTNESS, MAX_BRIGHTNESS)
	save_settings()


func set_subtitles(value: bool) -> void:
	subtitles = value
	save_settings()


func set_text_scale(value: float) -> void:
	text_scale = clampf(value, MIN_TEXT_SCALE, MAX_TEXT_SCALE)
	save_settings()


func set_jumpscare_reduced(value: bool) -> void:
	jumpscare_reduced = value
	save_settings()


func set_flashes_off(value: bool) -> void:
	flashes_off = value
	save_settings()


func set_effect_grain(value: float) -> void:
	effect_grain = clampf(value, 0.0, MAX_EFFECT_STRENGTH)
	save_settings()


func set_effect_aberration(value: float) -> void:
	effect_aberration = clampf(value, 0.0, MAX_EFFECT_STRENGTH)
	save_settings()


func set_effect_vignette(value: float) -> void:
	effect_vignette = clampf(value, 0.0, MAX_EFFECT_STRENGTH)
	save_settings()


func set_camera_shake(value: CameraShake) -> void:
	camera_shake = value
	save_settings()


func set_interaction_highlight(value: bool) -> void:
	interaction_highlight = value
	save_settings()


func set_show_values(value: bool) -> void:
	show_values = value
	save_settings()


## Faktor für jedes Kamera-Wackeln (0 = aus).
func get_camera_shake_factor() -> float:
	return CAMERA_SHAKE_FACTORS[camera_shake]


## Läuft das Spiel auf einem Steam Deck (SteamOS setzt SteamDeck=1)?
func is_steam_deck() -> bool:
	return OS.get_environment(STEAM_DECK_ENV) == "1"


func mark_flash_warning_seen() -> void:
	flash_warning_seen = true
	save_settings()


## Auflösungsskalierung (FSR auf Niedrig/Mittel) für das Hauptfenster.
func apply_viewport() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var preset: QualityPreset = get_quality_preset()
	vp.scaling_3d_scale = render_scale
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if preset.use_fsr and render_scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.msaa_3d = preset.msaa
	vp.screen_space_aa = preset.screen_space_aa
	vp.use_taa = preset.use_taa
	RenderingServer.directional_shadow_atlas_set_size(preset.shadow_size, true)
	vp.positional_shadow_atlas_size = preset.shadow_size
	for i: int in SHADOW_QUADRANT_SUBDIV.size():
		vp.set_positional_shadow_atlas_quadrant_subdiv(i, SHADOW_QUADRANT_SUBDIV[i])
	RenderingServer.positional_soft_shadow_filter_set_quality(preset.soft_shadow_quality)
	RenderingServer.directional_soft_shadow_filter_set_quality(preset.soft_shadow_quality)
	RenderingServer.environment_set_volumetric_fog_volume_size(preset.fog_volume_size, preset.fog_volume_depth)
	RenderingServer.global_shader_parameter_set(&"surface_normal_maps", 1.0 if preset.surface_normal_maps else 0.0)
	settings_changed.emit()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		_apply_platform_defaults()
		return
	master_volume = float(cfg.get_value(SECTION_AUDIO, "master", DEFAULT_MASTER_VOLUME))
	sfx_volume = float(cfg.get_value(SECTION_AUDIO, "sfx", DEFAULT_SFX_VOLUME))
	music_volume = float(cfg.get_value(SECTION_AUDIO, "music", DEFAULT_MUSIC_VOLUME))
	ambience_volume = float(cfg.get_value(SECTION_AUDIO, "ambience", DEFAULT_AMBIENCE_VOLUME))
	voice_volume = float(cfg.get_value(SECTION_AUDIO, "voice", DEFAULT_VOICE_VOLUME))
	ui_volume = float(cfg.get_value(SECTION_AUDIO, "ui", DEFAULT_UI_VOLUME))
	fullscreen = bool(cfg.get_value(SECTION_VIDEO, "fullscreen", false))
	quality = int(cfg.get_value(SECTION_VIDEO, "quality", DEFAULT_QUALITY)) as Quality
	render_scale = float(cfg.get_value(SECTION_VIDEO, "render_scale", DEFAULT_RENDER_SCALE))
	brightness = float(cfg.get_value(SECTION_VIDEO, "brightness", DEFAULT_BRIGHTNESS))
	subtitles = bool(cfg.get_value(SECTION_GAME, "subtitles", true))
	text_scale = float(cfg.get_value(SECTION_GAME, "text_scale", 1.0))
	jumpscare_reduced = bool(cfg.get_value(SECTION_GAME, "jumpscare_reduced", false))
	flashes_off = bool(cfg.get_value(SECTION_GAME, "flashes_off", false))
	flash_warning_seen = bool(cfg.get_value(SECTION_GAME, "flash_warning_seen", false))
	effect_grain = float(cfg.get_value(SECTION_VIDEO, "effect_grain", DEFAULT_EFFECT_STRENGTH))
	effect_aberration = float(cfg.get_value(SECTION_VIDEO, "effect_aberration", DEFAULT_EFFECT_STRENGTH))
	effect_vignette = float(cfg.get_value(SECTION_VIDEO, "effect_vignette", DEFAULT_EFFECT_STRENGTH))
	camera_shake = int(cfg.get_value(SECTION_GAME, "camera_shake", CameraShake.FULL)) as CameraShake
	interaction_highlight = bool(cfg.get_value(SECTION_GAME, "interaction_highlight", false))
	show_values = bool(cfg.get_value(SECTION_GAME, "show_values", false))


func save_settings() -> void:
	# Test- und Screenshot-Läufe verändern die Einstellungen des Spielers nicht.
	if not _is_test_run():
		var cfg := ConfigFile.new()
		cfg.set_value(SECTION_AUDIO, "master", master_volume)
		cfg.set_value(SECTION_AUDIO, "sfx", sfx_volume)
		cfg.set_value(SECTION_AUDIO, "music", music_volume)
		cfg.set_value(SECTION_AUDIO, "ambience", ambience_volume)
		cfg.set_value(SECTION_AUDIO, "voice", voice_volume)
		cfg.set_value(SECTION_AUDIO, "ui", ui_volume)
		cfg.set_value(SECTION_VIDEO, "fullscreen", fullscreen)
		cfg.set_value(SECTION_VIDEO, "quality", int(quality))
		cfg.set_value(SECTION_VIDEO, "render_scale", render_scale)
		cfg.set_value(SECTION_VIDEO, "brightness", brightness)
		cfg.set_value(SECTION_GAME, "subtitles", subtitles)
		cfg.set_value(SECTION_GAME, "text_scale", text_scale)
		cfg.set_value(SECTION_GAME, "jumpscare_reduced", jumpscare_reduced)
		cfg.set_value(SECTION_GAME, "flashes_off", flashes_off)
		cfg.set_value(SECTION_GAME, "flash_warning_seen", flash_warning_seen)
		cfg.set_value(SECTION_VIDEO, "effect_grain", effect_grain)
		cfg.set_value(SECTION_VIDEO, "effect_aberration", effect_aberration)
		cfg.set_value(SECTION_VIDEO, "effect_vignette", effect_vignette)
		cfg.set_value(SECTION_GAME, "camera_shake", int(camera_shake))
		cfg.set_value(SECTION_GAME, "interaction_highlight", interaction_highlight)
		cfg.set_value(SECTION_GAME, "show_values", show_values)
		cfg.save(SETTINGS_PATH)
	settings_changed.emit()


## Erster Start ohne gespeicherte Einstellungen: Steam Deck bekommt „Niedrig" (AP-07).
func _apply_platform_defaults() -> void:
	quality = platform_default_quality()
	render_scale = get_quality_preset().render_scale


## Standard-Grafikstufe dieser Plattform: „Niedrig" auf dem Steam Deck, sonst DEFAULT_QUALITY.
func platform_default_quality() -> Quality:
	return Quality.LOW if is_steam_deck() else DEFAULT_QUALITY


func _apply_and_save() -> void:
	_apply_audio()
	save_settings()


## Setzt alle Bus-Lautstärken neu (auch nach dem Stummschalten durch den Jumpscare).
func apply_audio() -> void:
	_apply_audio()


func _apply_audio() -> void:
	_set_bus_volume(BUS_MASTER, master_volume)
	_set_bus_volume(BUS_SFX, sfx_volume)
	_set_bus_volume(BUS_MUSIC, music_volume)
	_set_bus_volume(BUS_AMBIENCE, ambience_volume)
	_set_bus_volume(BUS_VOICE, voice_volume)
	_set_bus_volume(BUS_UI, ui_volume)


func _set_bus_volume(bus_name: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(index, linear <= 0.0)


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	settings_changed.emit()


func _is_test_run() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test") or arg.begins_with("--shot=") or arg.begins_with("--menu-shot=") or arg.begins_with("--bench"):
			return true
	return false
