class_name MainMenu
extends Control
## Hauptmenü: neuer Run (zufälliger oder fester Seed), Einstellungen (SettingsPanel),
## Steuerung, Archiv gelesener Dokumente (LoreArchive), Lizenzen & Credits, Statistik, Beenden.
## Beim allerersten Start erscheint vorher der Hinweis auf Blitzeffekte (P2-14).
## Vollständig per Controller bedienbar (Fokus auf Knöpfen/Listen, B/Esc = zurück). Test-/Screenshot-Läufe per Kommandozeile springen direkt ins Spiel.

const GAME_SCENE: String = "res://scenes/main/main.tscn"
const LOAD_PROFILE: Script = preload("res://scripts/debug/load_profile.gd")
## Wahrscheinlichkeit, dass das Notlicht pro Flacker-Schritt kurz ausfällt.
const FLICKER_OFF_CHANCE: float = 0.07
const FLICKER_OFF_INTENSITY: float = 0.15
const FLICKER_MIN_INTENSITY: float = 0.8
const FLICKER_MAX_INTENSITY: float = 1.05
const FLICKER_STEP_MIN: float = 0.05
const FLICKER_STEP_MAX: float = 0.3
## Nach einem Ausfall mindestens so lange kein weiterer (höchstens 3 Blitze pro Sekunde,
## Art Direction 5.5).
const FLICKER_MIN_OFF_GAP: float = 1.0 / 3.0
## „Blitze aus": nur sanftes Atmen mit dieser Frequenz (unter 1 Hz), keine Ausfälle.
const CALM_FREQUENCY_HZ: float = 0.3
const CALM_DEPTH: float = 0.08
## So viele Frames wartet der Menü-Screenshot, bis alles gezeichnet ist.
const SHOT_WAIT_FRAMES: int = 30
const PERCENT: float = 100.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _flicker_timer: float = 0.0
var _since_off: float = 0.0
var _calm_time: float = 0.0

@onready var _glow: ColorRect = %Glow
@onready var _main_box: VBoxContainer = %MainBox
@onready var _settings_box: VBoxContainer = %SettingsBox
@onready var _controls_box: VBoxContainer = %ControlsBox
@onready var _new_run_button: Button = %NewRunButton
@onready var _seed_edit: LineEdit = %SeedEdit
@onready var _seed_button: Button = %SeedButton
@onready var _settings_button: Button = %SettingsButton
@onready var _controls_button: Button = %ControlsButton
@onready var _quit_button: Button = %QuitButton
@onready var _stats_label: Label = %StatsLabel
@onready var _archive_button: Button = %ArchiveButton
@onready var _settings_panel: SettingsPanel = %SettingsPanel
@onready var _archive_box: VBoxContainer = %ArchiveBox
@onready var _archive_list: ItemList = %ArchiveList
@onready var _archive_text: Label = %ArchiveText
@onready var _archive_back: Button = %ArchiveBack
@onready var _flash_box: VBoxContainer = %FlashWarningBox
@onready var _flash_ok: Button = %FlashOkButton
@onready var _flash_off: Button = %FlashOffButton
@onready var _subtitle: Label = $Center/Column/Subtitle
@onready var _lore: Label = $Center/Column/Lore
@onready var _controls_text: Label = %ControlsText
@onready var _controls_back: Button = %ControlsBack
@onready var _credits_button: Button = %CreditsButton
@onready var _credits_screen: CreditsScreen = %CreditsScreen


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test") or arg.begins_with("--shot=") or arg == "--skip-menu" or arg == "--bench":
			get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
			return
	RenderingServer.global_shader_parameter_set(&"cutaway_strength", 1.0)
	# Spielszene schon jetzt im Hintergrund laden, dann startet „Neuer Run" ohne Wartezeit.
	SceneLoader.preload_game()
	if not LoadTimer.profile_seeds().is_empty() and not get_tree().root.has_node(^"LoadProfile"):
		var profile: Node = LOAD_PROFILE.new() as Node
		profile.name = "LoadProfile"
		get_tree().root.add_child.call_deferred(profile)
	_rng.seed = RunState.run_seed   # nur kosmetisches Flackern, aus dem Seed abgeleitet
	_controls_text.text = tr(&"MENU_CONTROLS_TEXT").replace("\\n", "\n")
	_update_stats()
	_new_run_button.pressed.connect(_on_new_run)
	_seed_button.pressed.connect(_on_seed_run)
	_seed_edit.text_submitted.connect(_on_seed_submitted)
	_settings_button.pressed.connect(_show_page.bind(_settings_box))
	_controls_button.pressed.connect(_show_page.bind(_controls_box))
	_quit_button.pressed.connect(get_tree().quit)
	_archive_button.pressed.connect(_show_page.bind(_archive_box))
	_settings_panel.back_requested.connect(_show_page.bind(_main_box))
	_controls_back.pressed.connect(_show_page.bind(_main_box))
	_archive_back.pressed.connect(_show_page.bind(_main_box))
	_credits_button.pressed.connect(_show_page.bind(_credits_screen))
	_credits_screen.back_requested.connect(_show_page.bind(_main_box))
	_archive_list.item_selected.connect(_on_archive_selected)
	_flash_ok.pressed.connect(_on_flash_answer.bind(false))
	_flash_off.pressed.connect(_on_flash_answer.bind(true))
	var menu_shot: bool = false
	for arg: String in OS.get_cmdline_user_args():
		menu_shot = menu_shot or arg.begins_with("--menu-shot=")
	if not GameSettings.flash_warning_seen and not menu_shot:
		_show_page.call_deferred(_flash_box)
	else:
		_new_run_button.grab_focus.call_deferred()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--menu-shot="):
			var page: String = ""
			for other: String in OS.get_cmdline_user_args():
				if other.begins_with("--menu-page="):
					page = other.get_slice("=", 1)
			if page == "settings":
				_show_page(_settings_box)
			elif page == "archive":
				_show_page(_archive_box)
			elif page == "credits":
				_show_page(_credits_screen)
			elif page == "flash":
				_show_page(_flash_box)
			else:
				_show_page(_main_box)
			_save_shot(arg.get_slice("=", 1))


func _process(delta: float) -> void:
	if GameSettings.flashes_off:
		_calm_time += delta
		var calm: float = FLICKER_MAX_INTENSITY - CALM_DEPTH * (0.5 + 0.5 * sin(TAU * CALM_FREQUENCY_HZ * _calm_time))
		(_glow.material as ShaderMaterial).set_shader_parameter(&"intensity", calm)
		return
	_since_off += delta
	_flicker_timer -= delta
	if _flicker_timer > 0.0:
		return
	var off: bool = _rng.randf() < FLICKER_OFF_CHANCE and _since_off >= FLICKER_MIN_OFF_GAP
	if off:
		_since_off = 0.0
	var intensity: float = FLICKER_OFF_INTENSITY if off else _rng.randf_range(FLICKER_MIN_INTENSITY, FLICKER_MAX_INTENSITY)
	(_glow.material as ShaderMaterial).set_shader_parameter(&"intensity", intensity)
	_flicker_timer = _rng.randf_range(FLICKER_STEP_MIN, FLICKER_STEP_MAX)


func _unhandled_input(event: InputEvent) -> void:
	if _main_box.visible or _flash_box.visible:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		_show_page(_main_box)
		get_viewport().set_input_as_handled()


func _show_page(page: VBoxContainer) -> void:
	for box: VBoxContainer in [_main_box, _settings_box, _controls_box, _archive_box, _flash_box, _credits_screen]:
		box.visible = box == page
	# Unterseiten brauchen den Platz; Untertitel und Einleitung nur auf der Startseite.
	_subtitle.visible = page == _main_box
	_lore.visible = page == _main_box
	match page:
		_settings_box:
			_settings_panel.focus_first()
		_controls_box:
			_controls_back.grab_focus()
		_archive_box:
			_fill_archive()
		_credits_screen:
			_credits_screen.focus_first()
		_flash_box:
			_flash_ok.grab_focus()
		_:
			_new_run_button.grab_focus()


## Archiv: alle Dokumente der Bibliothek; ungelesene erscheinen als „???".
func _fill_archive() -> void:
	_archive_list.clear()
	_archive_text.text = tr(&"MENU_ARCHIVE_HINT")
	for doc: LoreDocument in LoreArchive.get_library():
		var read: bool = LoreArchive.is_read(doc.id)
		var index: int = _archive_list.add_item(tr(doc.title) if read else tr(&"MENU_ARCHIVE_UNKNOWN"))
		_archive_list.set_item_metadata(index, doc)
		_archive_list.set_item_disabled(index, not read)
	if _archive_list.item_count > 0:
		_archive_list.grab_focus()
		for i: int in _archive_list.item_count:
			if not _archive_list.is_item_disabled(i):
				_archive_list.select(i)
				_on_archive_selected(i)
				break
	else:
		_archive_back.grab_focus()


func _on_archive_selected(index: int) -> void:
	var doc: LoreDocument = _archive_list.get_item_metadata(index) as LoreDocument
	if doc == null or not LoreArchive.is_read(doc.id):
		_archive_text.text = tr(&"MENU_ARCHIVE_HINT")
		return
	# Der Startcode ist pro Run verschieden; im Archiv bleibt der Platzhalter verdeckt.
	_archive_text.text = "%s\n\n%s" % [tr(doc.title), tr(doc.text).replace(EscapeManager.CODE_PLACEHOLDER, "????")]


func _on_flash_answer(turn_off: bool) -> void:
	if turn_off:
		GameSettings.set_flashes_off(true)
	GameSettings.mark_flash_warning_seen()
	_show_page(_main_box)


func _update_stats() -> void:
	if RunState.total_runs == 0:
		_stats_label.text = tr(&"MENU_STATS_NONE")
	else:
		_stats_label.text = tr(&"MENU_STATS") % [RunState.total_runs, RunState.format_time(RunState.best_time)]


func _save_shot(path: String) -> void:
	for i: int in SHOT_WAIT_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


func _on_new_run() -> void:
	if SceneLoader.is_loading:
		return
	RunState.start_run(-1)
	SceneLoader.start_game()


func _on_seed_submitted(_text: String) -> void:
	_on_seed_run()


func _on_seed_run() -> void:
	if SceneLoader.is_loading:
		return
	var text: String = _seed_edit.text.strip_edges()
	if not text.is_valid_int():
		_seed_edit.grab_focus()
		return
	RunState.start_run(absi(text.to_int()))
	SceneLoader.start_game()
