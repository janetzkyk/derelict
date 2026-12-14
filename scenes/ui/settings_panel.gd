class_name SettingsPanel
extends ScrollContainer
## Einstellungen (P2-14), im Hauptmenü und im Pausenmenü benutzt. Die Zeilen werden beim
## Start aus Code erzeugt, damit beide Menüs dieselben Optionen zeigen. Jede Änderung geht
## sofort an GameSettings (wirkt live, wird in user://settings.cfg gespeichert).
## Vollständig per Controller bedienbar: Fokus wandert Zeile für Zeile, der Scrollbereich folgt.

const PERCENT: float = 100.0
const SLIDER_WIDTH: float = 260.0
const CAPTION_WIDTH: float = 230.0
const VALUE_WIDTH: float = 64.0
const ROW_HEIGHT: float = 36.0
const VOLUME_STEP: float = 0.05
const SCALE_STEP: float = 0.05
const BRIGHTNESS_STEP: float = 0.05
## Kalibrierbild: Grautöne, von denen der dunkelste „gerade noch" sichtbar sein soll.
const CALIBRATION_SHADES: Array[float] = [0.01, 0.025, 0.05, 0.09, 0.15]
const CALIBRATION_SWATCH: Vector2 = Vector2(48.0, 28.0)
## Kalibrierbild der Sichtzonen (Art Direction 5.5): Helligkeit von Zone A (Lichtstrahl),
## B (Sichtkegel, unbeleuchtet) und C (außerhalb, ca. 12 %) vor der Helligkeitseinstellung.
const ZONE_SHADES: Array[float] = [0.55, 0.06, 0.012]
const ZONE_LABELS: Array[String] = ["A", "B", "C"]
const ZONE_SWATCH: Vector2 = Vector2(72.0, 28.0)
## Überschriften in der Signalfarbe Bernstein (Information).
const HEADING_COLOR: Color = Color("#FFB000")
const HEADING_FONT_SIZE: int = 18
const SHAKE_KEYS: Array[StringName] = [&"SETTINGS_SHAKE_FULL", &"SETTINGS_SHAKE_REDUCED", &"SETTINGS_SHAKE_OFF"]

## Emittiert, wenn der Zurück-Knopf gewählt wurde.
signal back_requested

var _first_focus: Control = null
var _box: VBoxContainer = null
var _calibration: Array[ColorRect] = []
var _zone_swatches: Array[ColorRect] = []


func _ready() -> void:
	follow_focus = true
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override(&"separation", 6)
	add_child(_box)
	_build()


## Fokus auf die erste Zeile (Controller).
func focus_first() -> void:
	if _first_focus != null:
		_first_focus.grab_focus()


func _build() -> void:
	_heading(&"SETTINGS_VIDEO")
	var quality: OptionButton = OptionButton.new()
	for key: StringName in [&"QUALITY_LOW", &"QUALITY_MEDIUM", &"QUALITY_HIGH"]:
		quality.add_item(tr(key))
	quality.select(GameSettings.quality)
	quality.item_selected.connect(func(i: int) -> void:
		GameSettings.set_quality(i as GameSettings.Quality)
		_refresh_sliders())
	_row(&"SETTINGS_QUALITY", quality)
	_first_focus = quality
	_slider(&"SETTINGS_RENDER_SCALE", GameSettings.MIN_RENDER_SCALE, 1.0, SCALE_STEP,
		func() -> float: return GameSettings.render_scale, GameSettings.set_render_scale)
	_slider(&"SETTINGS_BRIGHTNESS", GameSettings.MIN_BRIGHTNESS, GameSettings.MAX_BRIGHTNESS, BRIGHTNESS_STEP,
		func() -> float: return GameSettings.brightness, _on_brightness)
	_calibration_row()
	_zone_row()
	_check(&"SETTINGS_FULLSCREEN", func() -> bool: return GameSettings.fullscreen, GameSettings.set_fullscreen)
	_heading(&"SETTINGS_AUDIO")
	_slider(&"SETTINGS_MASTER", 0.0, 1.0, VOLUME_STEP, func() -> float: return GameSettings.master_volume, GameSettings.set_master_volume)
	_slider(&"SETTINGS_SFX", 0.0, 1.0, VOLUME_STEP, func() -> float: return GameSettings.sfx_volume, GameSettings.set_sfx_volume)
	_slider(&"SETTINGS_AMBIENCE", 0.0, 1.0, VOLUME_STEP, func() -> float: return GameSettings.ambience_volume, GameSettings.set_ambience_volume)
	_slider(&"SETTINGS_VOICE", 0.0, 1.0, VOLUME_STEP, func() -> float: return GameSettings.voice_volume, GameSettings.set_voice_volume)
	_slider(&"SETTINGS_MUSIC", 0.0, 1.0, VOLUME_STEP, func() -> float: return GameSettings.music_volume, GameSettings.set_music_volume)
	_slider(&"SETTINGS_UI", 0.0, 1.0, VOLUME_STEP, func() -> float: return GameSettings.ui_volume, GameSettings.set_ui_volume)
	_heading(&"SETTINGS_ACCESS")
	_check(&"SETTINGS_SUBTITLES", func() -> bool: return GameSettings.subtitles, GameSettings.set_subtitles)
	_slider(&"SETTINGS_TEXT_SCALE", GameSettings.MIN_TEXT_SCALE, GameSettings.MAX_TEXT_SCALE, SCALE_STEP,
		func() -> float: return GameSettings.text_scale, GameSettings.set_text_scale)
	_check(&"SETTINGS_JUMPSCARE_REDUCED", func() -> bool: return GameSettings.jumpscare_reduced, GameSettings.set_jumpscare_reduced)
	_check(&"SETTINGS_FLASHES_OFF", func() -> bool: return GameSettings.flashes_off, GameSettings.set_flashes_off)
	var shake: OptionButton = OptionButton.new()
	for key: StringName in SHAKE_KEYS:
		shake.add_item(tr(key))
	shake.select(GameSettings.camera_shake)
	shake.item_selected.connect(func(i: int) -> void: GameSettings.set_camera_shake(i as GameSettings.CameraShake))
	_row(&"SETTINGS_CAMERA_SHAKE", shake)
	_slider(&"SETTINGS_GRAIN", 0.0, GameSettings.MAX_EFFECT_STRENGTH, VOLUME_STEP, func() -> float: return GameSettings.effect_grain, GameSettings.set_effect_grain)
	_slider(&"SETTINGS_ABERRATION", 0.0, GameSettings.MAX_EFFECT_STRENGTH, VOLUME_STEP, func() -> float: return GameSettings.effect_aberration, GameSettings.set_effect_aberration)
	_slider(&"SETTINGS_VIGNETTE", 0.0, GameSettings.MAX_EFFECT_STRENGTH, VOLUME_STEP, func() -> float: return GameSettings.effect_vignette, GameSettings.set_effect_vignette)
	_check(&"SETTINGS_INTERACTION_HIGHLIGHT", func() -> bool: return GameSettings.interaction_highlight, GameSettings.set_interaction_highlight)
	_check(&"SETTINGS_SHOW_VALUES", func() -> bool: return GameSettings.show_values, GameSettings.set_show_values)
	var back: Button = Button.new()
	back.text = tr(&"MENU_BACK")
	back.custom_minimum_size = Vector2(0.0, ROW_HEIGHT + 8.0)
	back.pressed.connect(func() -> void: back_requested.emit())
	_box.add_child(back)
	_update_calibration()


func _heading(key: StringName) -> void:
	var label: Label = Label.new()
	label.text = tr(key)
	label.add_theme_color_override(&"font_color", HEADING_COLOR)
	label.add_theme_font_size_override(&"font_size", HEADING_FONT_SIZE)
	_box.add_child(label)


func _row(key: StringName, control: Control) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	var caption: Label = Label.new()
	caption.text = tr(key)
	caption.custom_minimum_size = Vector2(CAPTION_WIDTH, 0.0)
	row.add_child(caption)
	control.custom_minimum_size = Vector2(SLIDER_WIDTH, 0.0)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	_box.add_child(row)
	return row


func _slider(key: StringName, min_value: float, max_value: float, step: float, getter: Callable, setter: Callable) -> void:
	var slider: HSlider = HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = getter.call()
	slider.set_meta(&"getter", getter)
	var row: HBoxContainer = _row(key, slider)
	var value_label: Label = Label.new()
	value_label.custom_minimum_size = Vector2(VALUE_WIDTH, 0.0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.text = "%d %%" % roundi(slider.value * PERCENT)
	row.add_child(value_label)
	slider.set_meta(&"value_label", value_label)
	slider.value_changed.connect(func(v: float) -> void:
		setter.call(v)
		value_label.text = "%d %%" % roundi(v * PERCENT))
	slider.add_to_group(&"settings_sliders")


func _check(key: StringName, getter: Callable, setter: Callable) -> void:
	var check: CheckButton = CheckButton.new()
	check.button_pressed = getter.call()
	check.toggled.connect(func(on: bool) -> void: setter.call(on))
	_row(key, check)


func _calibration_row() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var hint: Label = Label.new()
	hint.text = tr(&"SETTINGS_BRIGHTNESS_HINT")
	hint.custom_minimum_size = Vector2(CAPTION_WIDTH, 0.0)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override(&"font_size", 12)
	row.add_child(hint)
	var swatches: HBoxContainer = HBoxContainer.new()
	for shade: float in CALIBRATION_SHADES:
		var rect: ColorRect = ColorRect.new()
		rect.custom_minimum_size = CALIBRATION_SWATCH
		rect.set_meta(&"shade", shade)
		swatches.add_child(rect)
		_calibration.append(rect)
	var black: ColorRect = ColorRect.new()
	black.color = Color.BLACK
	black.custom_minimum_size = Vector2(4.0, CALIBRATION_SWATCH.y)
	swatches.add_child(black)
	row.add_child(swatches)
	_box.add_child(row)


## Drei Felder für die Sichtzonen A, B, C; folgen der Helligkeit wie das Kalibrierbild.
func _zone_row() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var hint: Label = Label.new()
	hint.text = tr(&"SETTINGS_ZONES_HINT")
	hint.custom_minimum_size = Vector2(CAPTION_WIDTH, 0.0)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override(&"font_size", 12)
	row.add_child(hint)
	for i: int in ZONE_SHADES.size():
		var rect: ColorRect = ColorRect.new()
		rect.custom_minimum_size = ZONE_SWATCH
		rect.set_meta(&"shade", ZONE_SHADES[i])
		var caption: Label = Label.new()
		caption.text = ZONE_LABELS[i]
		caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.add_theme_color_override(&"font_color", HEADING_COLOR)
		rect.add_child(caption)
		row.add_child(rect)
		_zone_swatches.append(rect)
	_box.add_child(row)


func _on_brightness(value: float) -> void:
	GameSettings.set_brightness(value)
	_update_calibration()


## Zeigt die Grautöne so, wie das Spiel sie mit der aktuellen Helligkeit belichtet.
func _update_calibration() -> void:
	for rect: ColorRect in _calibration + _zone_swatches:
		var v: float = clampf(float(rect.get_meta(&"shade")) * GameSettings.brightness, 0.0, 1.0)
		rect.color = Color(v, v, v)


## Nach einem Grafikstufenwechsel ändert sich die Auflösungsskalierung mit.
func _refresh_sliders() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"settings_sliders"):
		if not is_ancestor_of(node):
			continue
		var slider: HSlider = node as HSlider
		slider.set_value_no_signal((slider.get_meta(&"getter") as Callable).call())
		(slider.get_meta(&"value_label") as Label).text = "%d %%" % roundi(slider.value * PERCENT)
