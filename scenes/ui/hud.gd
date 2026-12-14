class_name Hud
extends CanvasLayer
## HUD: Ausdauer, Akku, 4 Schnellslots, Interaktionshinweis am Objekt (gerätespezifische Taste),
## Fortschrittsbalken für Aktionen, Dokumentansicht (pausiert NICHT), Bestätigungsdialog für
## laute Aktionen, Toasts, Questtasche/aktueller Fluchtschritt und Untertitel.
## Minimal-Modus (Slice-Karte, P2-10): Slots und Akku erscheinen nur kurz nach Änderungen.
## ANNAHME: Balken sind kleine HUD-Elemente; das fertige Spiel zeigt Ausdauer zusätzlich
## über Atmung (Abschnitt 9).

const PERCENT: float = 100.0
const SELECTED_MODULATE: Color = Color(1.0, 1.0, 1.0, 1.0)
const UNSELECTED_MODULATE: Color = Color(1.0, 1.0, 1.0, 0.6)
const EXHAUSTED_MODULATE: Color = Color(1.0, 0.4, 0.35)
## Slot-Rahmen: gewählter Slot bekommt die Akzentfarbe.
const SLOT_ACCENT: Color = Color(1.0, 0.69, 0.0, 1.0)
const SLOT_IDLE: Color = Color(0.4, 0.45, 0.46, 0.5)
const SLOT_ACCENT_BG: Color = Color(0.05, 0.12, 0.13, 0.85)
const SLOT_IDLE_BG: Color = Color(0.02, 0.04, 0.05, 0.72)
## Akku: Farbe und Warnschwelle (Anteil), Blinktempo bei fast leerem Akku.
const BATTERY_COLOR: Color = Color(0.98, 0.78, 0.35)
const BATTERY_LOW_COLOR: Color = Color(0.95, 0.3, 0.25)
const BATTERY_LOW_SHARE: float = 0.2
const BATTERY_BLINK_SPEED: float = 6.0
## Zeichen für Lampe an/aus hinter der Akku-Beschriftung.
const LAMP_ON_MARK: String = "  ●"
const LAMP_OFF_MARK: String = "  ○"
## Grundschriftgrößen; werden mit GameSettings.text_scale multipliziert.
const DOC_TITLE_SIZE: int = 24
const DOC_TEXT_SIZE: int = 20
const SUBTITLE_SIZE: int = 20
## Höhe über dem Objektursprung, an der der Hinweis hängt (Meter).
const PROMPT_HEIGHT: float = 1.6
## Abstand des Hinweises über dem projizierten Punkt (Pixel).
const PROMPT_SCREEN_OFFSET: float = 14.0

## Wie lange der Steuerungshinweis zu Beginn sichtbar bleibt.
@export var hint_duration: float = 14.0
## Ausblenddauer von Hinweisen, Toasts und Minimal-HUD.
@export var hint_fade: float = 2.0
## Sichtbarkeitsdauer eines Toasts.
@export var toast_duration: float = 3.0
## Minimal-Modus: Slots/Akku nur kurz nach Änderungen zeigen.
@export var minimal: bool = false
## So lange bleiben Slots/Akku nach einer Änderung im Minimal-Modus sichtbar.
@export var minimal_show_time: float = 4.0
## P3-07: Körper-Feedback statt Balken. Ausdauerbalken aus, Akku nur kurz nach Einschalten/Slotwechsel;
## mit "Werte als Zahl anzeigen" (GameSettings.show_values) stehen Balken und Zahlen dauerhaft da.
@export var body_feedback: bool = false
## Untertiteldauer der Funk-Intro-Nachricht.
@export var intro_subtitle_duration: float = 8.0
## P3-12 (F5, kein Questlog): Ziel-Panel und Schritt-Meldungen nur, wenn eingeschaltet.
## Vorschlag: auch auf der Slice-Karte aus; Fortschritt zeigt die Welt (Lampen, Bildschirme).
@export var show_objective: bool = false

var player: Player = null:
	set = _set_player
## Fluchtlogik (nur Slice-Karte), für Questanzeige, Dokument-Platzhalter und Toasts.
var escape: EscapeManager = null:
	set = _set_escape
var document_open: bool = false
var confirm_open: bool = false

var _hint_time: float = 0.0
var _toast_time: float = 0.0
var _subtitle_time: float = 0.0
var _minimal_time: float = 0.0
var _last_slot_signature: String = ""
var _last_flashlight: bool = false

@onready var _root: Control = $Root
@onready var _locker_view: Control = %LockerView
@onready var _bars: Control = $Root/Bars
@onready var _stamina_bar: ProgressBar = %StaminaBar
@onready var _battery_bar: ProgressBar = %BatteryBar
@onready var _sneak_label: Label = %SneakLabel
@onready var _prompt: Label = %Prompt
@onready var _hint: Label = %Hint
@onready var _slot_row: HBoxContainer = %SlotRow
@onready var _action_box: Control = %ActionBox
@onready var _action_label: Label = %ActionLabel
@onready var _action_bar: ProgressBar = %ActionBar
@onready var _quest_label: Label = %QuestLabel
@onready var _objective: Control = %Objective
@onready var _battery_caption: Label = %BatteryCaption
@onready var _toast: Label = %Toast
@onready var _subtitle: Label = %Subtitle
@onready var _document_panel: Control = %DocumentPanel
@onready var _doc_title: Label = %DocTitle
@onready var _doc_text: Label = %DocText
@onready var _doc_hint: Label = %DocHint
@onready var _confirm_panel: Control = %ConfirmPanel
@onready var _confirm_keys: Label = %ConfirmKeys


func _ready() -> void:
	_hint.text = tr(&"HINT_RADIO_INTRO") + "\n" + tr(&"HINT_CONTROLS")
	show_hint(hint_duration)
	_toast.modulate.a = 0.0
	_subtitle.text = ""
	GameSettings.settings_changed.connect(_apply_text_scale)
	_apply_text_scale()


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	visible = not player.is_dead
	if player.is_dead:
		close_document()
		answer_confirmation(false)
		return
	_hint_time -= delta
	_hint.modulate.a = clampf(_hint_time / hint_fade, 0.0, 1.0)
	_toast_time -= delta
	_toast.modulate.a = clampf(_toast_time / hint_fade, 0.0, 1.0)
	_subtitle_time -= delta
	_subtitle.visible = _subtitle_time > 0.0 and GameSettings.subtitles and _subtitle.text != ""
	_hint.visible = _hint.modulate.a > 0.0
	_stamina_bar.value = player.stamina / player.max_stamina * PERCENT
	_stamina_bar.modulate = EXHAUSTED_MODULATE if player.exhausted else Color.WHITE
	_update_battery()
	_sneak_label.visible = player.is_sneaking()
	_locker_view.visible = player.is_hidden()
	_update_prompt()
	_update_action()
	_update_slots()
	_update_minimal(delta)
	_update_body_feedback()
	_update_quest()


## Zeigt den Steuerungshinweis für `seconds` Sekunden (0 blendet ihn sofort aus).
func show_hint(seconds: float) -> void:
	_hint_time = seconds


func show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = toast_duration + hint_fade


## Untertitel (z. B. Funknachricht). Wird nur angezeigt, wenn Untertitel aktiv sind.
func show_subtitle(text: String, seconds: float) -> void:
	_subtitle.text = text
	_subtitle_time = seconds


## Dokument einblenden. Das Spiel läuft weiter (P2-09): der Spieler bleibt verwundbar.
func open_document(document: LoreDocument) -> void:
	var text: String = tr(document.text)
	if escape != null:
		text = escape.format_document_text(text)
	_doc_title.text = tr(document.title)
	_doc_text.text = text
	_doc_hint.text = tr(&"DOC_CLOSE_HINT") % GameSettings.key_label(&"interact")
	_document_panel.visible = true
	document_open = true


func close_document() -> void:
	_document_panel.visible = false
	document_open = false


## Dialog „Das wird laut. Fortfahren?" – Antwort geht per request_confirm an den Spieler.
func ask_confirmation(_target: Interactable) -> void:
	close_document()
	_confirm_keys.text = tr(&"ESCAPE_CONFIRM_KEYS") % [GameSettings.key_label(&"interact"), GameSettings.key_label(&"ui_cancel")]
	_confirm_panel.visible = true
	confirm_open = true


## Fängt interact/ui_cancel ab, solange Dokument oder Dialog offen sind, damit dieselbe
## Taste nicht gleichzeitig eine Interaktion oder das Pausenmenü auslöst.
func _input(event: InputEvent) -> void:
	if confirm_open:
		if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
			answer_confirmation(true)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
			answer_confirmation(false)
			get_viewport().set_input_as_handled()
	elif document_open:
		if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
			close_document()
			get_viewport().set_input_as_handled()


## Antwort auf den Bestätigungsdialog (Taste oder Test).
func answer_confirmation(accepted: bool) -> void:
	if not confirm_open:
		return
	_confirm_panel.visible = false
	confirm_open = false
	if player != null and is_instance_valid(player):
		player.request_confirm(accepted)


func _set_player(value: Player) -> void:
	if player != null and is_instance_valid(player):
		if player.document_opened.is_connected(open_document):
			player.document_opened.disconnect(open_document)
			player.confirmation_requested.disconnect(ask_confirmation)
			player.inventory.item_added.disconnect(_on_item_added)
	player = value
	if player == null:
		return
	player.document_opened.connect(open_document)
	player.confirmation_requested.connect(ask_confirmation)
	player.inventory.item_added.connect(_on_item_added)


func _set_escape(value: EscapeManager) -> void:
	if escape != null and escape.step_completed.is_connected(_on_step_completed):
		escape.step_completed.disconnect(_on_step_completed)
	escape = value
	if escape != null:
		escape.step_completed.connect(_on_step_completed)
		# Funkspruch kommt als Untertitel; der Hinweis zeigt nur noch die Steuerung.
		_hint.text = tr(&"HINT_CONTROLS")
		show_subtitle(tr(&"HINT_RADIO_INTRO"), intro_subtitle_duration)


func _on_item_added(item: ItemData) -> void:
	show_toast(tr(&"HUD_ITEM_ADDED") % tr(item.display_name))
	_minimal_time = minimal_show_time


func _on_step_completed(_route_id: StringName, step_index: int) -> void:
	if not show_objective:
		return
	if escape == null or escape.route == null or step_index >= escape.route.steps.size():
		return
	show_toast(tr(&"ESCAPE_STEP_DONE") % tr(escape.route.steps[step_index].description))


func _update_prompt() -> void:
	var it: Interactable = player.current_interactable
	if it == null or player.is_hidden() or player.is_busy() or document_open or confirm_open:
		_prompt.text = ""
		_prompt.visible = false
		return
	_prompt.visible = true
	_prompt.text = "%s  %s" % [GameSettings.key_label(&"interact"), it.get_prompt(player)]
	# Hinweis am Objekt: Weltposition auf den Bildschirm projizieren.
	var cam: Camera3D = get_viewport().get_camera_3d()
	var world: Vector3 = it.global_position + Vector3.UP * PROMPT_HEIGHT
	if cam == null or cam.is_position_behind(world):
		return
	var screen: Vector2 = cam.unproject_position(world)
	var size: Vector2 = _prompt.size
	_prompt.position = screen - Vector2(size.x * 0.5, size.y + PROMPT_SCREEN_OFFSET)


func _update_action() -> void:
	var progress: float = player.get_action_progress()
	_action_box.visible = progress >= 0.0
	if progress >= 0.0:
		_action_bar.value = progress
		_action_label.text = tr(player.action_label)


func _update_slots() -> void:
	var signature: String = ""
	for i: int in Inventory.SLOT_COUNT:
		var panel: Control = _slot_row.get_child(i) as Control
		var label: Label = panel.get_child(0) as Label
		var s: InventorySlot = player.inventory.slots[i]
		var text: String = "%d  %s" % [i + 1, tr(&"HUD_EMPTY")]
		if s != null:
			text = "%d  %s" % [i + 1, tr(s.item.display_name)]
			if s.item.max_stack > 1:
				text += " ×%d" % s.count
			var status: String = s.logic.get_status_key()
			if status != "":
				text += "\n" + tr(status)
		label.text = text
		signature += text
		var chosen: bool = i == player.inventory.selected
		panel.modulate = SELECTED_MODULATE if chosen else UNSELECTED_MODULATE
		var box: StyleBoxFlat = panel.get_theme_stylebox(&"panel") as StyleBoxFlat
		if box != null:
			if not panel.has_meta(&"own_style"):
				box = box.duplicate() as StyleBoxFlat
				panel.add_theme_stylebox_override(&"panel", box)
				panel.set_meta(&"own_style", true)
			box.border_color = SLOT_ACCENT if chosen else SLOT_IDLE
			box.bg_color = SLOT_ACCENT_BG if chosen else SLOT_IDLE_BG
	signature += str(player.inventory.selected)
	if signature != _last_slot_signature:
		_last_slot_signature = signature
		_minimal_time = minimal_show_time


## Minimal-HUD: Slots und Balken nach Änderungen kurz zeigen, sonst ausblenden.
## Ausdauer bleibt sichtbar, solange sie nicht voll ist.
func _update_minimal(delta: float) -> void:
	if not minimal:
		_slot_row.modulate.a = 1.0
		_bars.modulate.a = 1.0
		return
	if player.flashlight_on != _last_flashlight:
		_last_flashlight = player.flashlight_on
		_minimal_time = minimal_show_time
	_minimal_time -= delta
	var alpha: float = clampf(_minimal_time / hint_fade, 0.0, 1.0)
	_slot_row.modulate.a = alpha
	var stamina_used: bool = player.stamina < player.max_stamina or player.exhausted
	_bars.modulate.a = 1.0 if stamina_used or player.is_sneaking() else alpha


## P3-07: Ausdauer nur über Atem/Bildrand; Akku nur als kurze Einblendung (Minimal-Zeit nach
## Einschalten bzw. Slotwechsel). Zahlen-Option zeigt beides dauerhaft plus Gesundheit.
func _update_body_feedback() -> void:
	if not body_feedback:
		return
	var numbers: bool = GameSettings.show_values
	_stamina_bar.visible = numbers
	var label: String = tr(&"HUD_BATTERY") + (LAMP_ON_MARK if player.flashlight_on else LAMP_OFF_MARK)
	if numbers:
		var battery_pct: int = roundi(player.battery / player.battery_seconds * PERCENT) if player.battery_seconds > 0.0 else 0
		label = tr(&"HUD_VALUES") % [roundi(player.stamina), battery_pct, roundi(player.health.health) if player.health != null else 0]
		_bars.modulate.a = 1.0
	else:
		_bars.modulate.a = _slot_row.modulate.a if minimal else clampf(_minimal_time / hint_fade, 0.0, 1.0)
	_battery_caption.text = label


## Sind Ausdauer-/Akkubalken gerade sichtbar (für Tests)?
func are_bars_visible() -> bool:
	return _bars.visible and _bars.modulate.a > 0.01 and visible


## Akkubalken: Farbe wechselt bei niedrigem Stand und blinkt kurz vor leer; Lampe an/aus im Titel.
func _update_battery() -> void:
	var share: float = player.battery / player.battery_seconds
	_battery_bar.value = share * PERCENT
	var fill: StyleBoxFlat = _battery_bar.get_theme_stylebox(&"fill") as StyleBoxFlat
	if fill != null:
		fill.bg_color = BATTERY_LOW_COLOR if share < BATTERY_LOW_SHARE else BATTERY_COLOR
	var blink: float = 1.0
	if share < BATTERY_LOW_SHARE and player.flashlight_on:
		blink = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.001 * BATTERY_BLINK_SPEED)
	_battery_bar.modulate.a = blink
	_battery_caption.text = tr(&"HUD_BATTERY") + (LAMP_ON_MARK if player.flashlight_on else LAMP_OFF_MARK)


func _update_quest() -> void:
	if not show_objective:
		_objective.visible = false
		return
	_objective.visible = _quest_label.text != ""
	if escape == null or escape.route == null:
		_quest_label.text = ""
		return
	var lines: PackedStringArray = PackedStringArray()
	var bag: PackedStringArray = PackedStringArray()
	for item: ItemData in player.inventory.quest_items:
		bag.append(tr(item.display_name))
	if not bag.is_empty():
		lines.append("%s: %s" % [tr(&"HUD_QUEST_BAG"), ", ".join(bag)])
	if escape.completed:
		_quest_label.text = "\n".join(lines)
		return
	if escape.current_step >= 0 and escape.current_step < escape.route.steps.size():
		lines.append(tr(escape.route.steps[escape.current_step].description))
	if escape.countdown_left >= 0.0:
		lines.append(tr(&"ESCAPE_COUNTDOWN") % ceili(escape.countdown_left))
	_quest_label.text = "\n".join(lines)


func _apply_text_scale() -> void:
	var s: float = GameSettings.text_scale
	_doc_title.add_theme_font_size_override(&"font_size", roundi(DOC_TITLE_SIZE * s))
	_doc_text.add_theme_font_size_override(&"font_size", roundi(DOC_TEXT_SIZE * s))
	_subtitle.add_theme_font_size_override(&"font_size", roundi(SUBTITLE_SIZE * s))
