class_name PauseMenu
extends CanvasLayer
## Pausenmenü (P2-14) auf Esc / Menü-Taste: Fortsetzen, Einstellungen, Steuerung, Lizenzen & Credits, Hauptmenü.
## Pausiert den SceneTree (Einzelspieler). # ANNAHME: Im späteren Koop pausiert das Menü
## nicht, sondern legt sich nur über das Bild (siehe RPC-Bericht).

const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"

## Wird gesetzt, wenn das Menü offen ist (für Main/Tests).
var is_open: bool = false

@onready var _main_box: VBoxContainer = %PauseBox
@onready var _settings_box: VBoxContainer = %PauseSettingsBox
@onready var _controls_box: VBoxContainer = %PauseControlsBox
@onready var _resume: Button = %ResumeButton
@onready var _settings_button: Button = %PauseSettingsButton
@onready var _controls_button: Button = %PauseControlsButton
@onready var _menu_button: Button = %MainMenuButton
@onready var _settings_panel: SettingsPanel = %PauseSettingsPanel
@onready var _controls_text: Label = %PauseControlsText
@onready var _controls_back: Button = %PauseControlsBack
@onready var _credits_button: Button = %PauseCreditsButton
@onready var _credits_screen: CreditsScreen = %PauseCreditsScreen


func _ready() -> void:
	visible = false
	_controls_text.text = tr(&"MENU_CONTROLS_TEXT").replace("\\n", "\n")
	_resume.pressed.connect(close)
	_settings_button.pressed.connect(_show_page.bind(_settings_box))
	_controls_button.pressed.connect(_show_page.bind(_controls_box))
	_menu_button.pressed.connect(_to_main_menu)
	_settings_panel.back_requested.connect(_show_page.bind(_main_box))
	_controls_back.pressed.connect(_show_page.bind(_main_box))
	_credits_button.pressed.connect(_show_page.bind(_credits_screen))
	_credits_screen.back_requested.connect(_show_page.bind(_main_box))


func open() -> void:
	is_open = true
	visible = true
	get_tree().paused = true
	_show_page(_main_box)


func close() -> void:
	is_open = false
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _main_box.visible:
			close()
		else:
			_show_page(_main_box)


func _show_page(page: VBoxContainer) -> void:
	for box: VBoxContainer in [_main_box, _settings_box, _controls_box, _credits_screen]:
		box.visible = box == page
	match page:
		_settings_box:
			_settings_panel.focus_first()
		_credits_screen:
			_credits_screen.focus_first()
		_controls_box:
			_controls_back.grab_focus()
		_:
			_resume.grab_focus()


func _to_main_menu() -> void:
	close()
	RenderingServer.global_shader_parameter_set(&"cutaway_strength", 1.0)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
