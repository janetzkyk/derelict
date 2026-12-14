class_name EscapeManager
extends Node
## Wertet einen Fluchtweg (EscapeRoute) Schritt für Schritt aus (P2-10). Schritte gelten
## nur in Reihenfolge. Fluchtziele (Kapsel, Konsole) sind EscapeTargets und fragen hier
## nach, ob sie gerade benutzbar sind. Nur der Host ändert den Fortschritt (Net).

signal step_completed(route_id: StringName, step_index: int)
signal countdown_started(seconds: float)
signal route_completed(route_id: StringName)

const ALARM_LABEL: String = "escape_alarm"
const CODE_SALT: int = 401
const CODE_MIN: int = 1000
const CODE_MAX: int = 9999
## Bezeichner im Dokumenttext, der durch den Startcode ersetzt wird.
const CODE_PLACEHOLDER: String = "{code}"

@export var route: EscapeRoute
## Während des Countdowns: so oft (Sekunden) ein lauter Alarm-Reiz an der Konsole.
@export var alarm_interval: float = 3.0
@export var alarm_noise: float = 0.9
## Raum, in dem der Spieler am Ende des Countdowns sein muss.
@export var survive_room: String = "ROOM_POD_DECK"
## P3-12: Alternativ eine ganze Sektion (Schiffskarte: Kapseldeck mit Nebenräumen). Leer = survive_room.
@export var survive_section: StringName = &""

var player: Player = null
var level: GrayboxLevel = null
var current_step: int = 0
var countdown_left: float = -1.0
var completed: bool = false
## Startcode dieses Runs (im Dokument „Haftnotiz“ zu lesen).
var launch_code: int = 0

var _alarm_timer: float = 0.0
var _countdown_source: Node3D = null


func _ready() -> void:
	add_to_group(&"escape_manager")
	launch_code = RunState.make_rng(CODE_SALT).randi_range(CODE_MIN, CODE_MAX)
	PowerGrid.power_changed.connect(func(_s: StringName, _p: bool) -> void: _check_passive())
	RunState.document_read.connect(func(_id: StringName) -> void: _check_passive())


## Wird von Main gerufen, sobald Spieler und Level bereit sind.
func setup(p_player: Player, p_level: GrayboxLevel) -> void:
	player = p_player
	level = p_level
	RunState.steps_total = route.steps.size() if route != null else 0
	player.inventory.changed.connect(_check_passive)
	for node: Node in get_tree().get_nodes_in_group(&"escape_targets"):
		(node as EscapeTarget).manager = self
	_check_passive()


func _process(delta: float) -> void:
	if countdown_left < 0.0 or completed:
		return
	countdown_left = maxf(0.0, countdown_left - delta)
	_alarm_timer -= delta
	if _alarm_timer <= 0.0 and is_instance_valid(_countdown_source):
		_alarm_timer = alarm_interval
		if Net.is_authority():
			StimulusBus.emit_sound(_countdown_source.global_position, alarm_noise, _countdown_source, false, ALARM_LABEL)
	if countdown_left <= 0.0 and player != null and not player.is_dead and _in_survive_area(player.global_position):
		_complete_step(current_step)


func get_step(index: int) -> EscapeStep:
	return route.steps[index] if route != null and index >= 0 and index < route.steps.size() else null


func get_current_step() -> EscapeStep:
	return get_step(current_step)


func is_step_done(index: int) -> bool:
	return index < current_step


## Index des Schritts, der dieses Ziel benutzt (-1 = keiner).
func step_index_for(target_id: StringName) -> int:
	if route == null:
		return -1
	for i: int in route.steps.size():
		var s: EscapeStep = route.steps[i]
		if s.condition == EscapeStep.Condition.INTERACT_WITH and s.target_id == target_id:
			return i
	return -1


## Warum ein Ziel gerade nicht benutzbar ist (Übersetzungsschlüssel, leer = benutzbar).
func blocked_reason(target_id: StringName, p: Player) -> StringName:
	var index: int = step_index_for(target_id)
	if index < 0 or completed:
		return &"ESCAPE_NOTHING_TO_DO"
	if index < current_step:
		return &"ESCAPE_ALREADY_DONE"
	if index > current_step:
		return &"ESCAPE_NOT_YET"
	var step: EscapeStep = get_step(index)
	for item: StringName in step.required_items:
		if not p.inventory.has_item(item):
			return &"ESCAPE_MISSING_ITEMS"
	return &""


## Ein EscapeTarget wurde benutzt (nach gehaltener Interaktion und Bestätigung).
func on_target_used(target: EscapeTarget, p: Player) -> void:
	if not Net.is_authority():
		return
	var index: int = step_index_for(target.interactable_id)
	if index != current_step or blocked_reason(target.interactable_id, p) != &"":
		return
	var step: EscapeStep = get_step(index)
	for item: StringName in step.consumed_items:
		p.inventory.remove_item(item)
	if step.duration > 0.0:
		_start_countdown(step, target)
	else:
		_complete_step(index)


## Fortschrittstext für das Terminal (bereits übersetzt).
func get_progress_text() -> String:
	if route == null:
		return ""
	var lines: PackedStringArray = PackedStringArray([tr(route.display_name)])
	for i: int in route.steps.size():
		var mark: String = "[x]" if is_step_done(i) else ("[>]" if i == current_step else "[ ]")
		lines.append("%s %s" % [mark, tr(route.steps[i].description)])
	if countdown_left >= 0.0 and not completed:
		lines.append(tr(&"ESCAPE_COUNTDOWN") % ceili(countdown_left))
	return "\n".join(lines)


## P3-12: Zustand eines Fluchtziels für Lampen in der Welt: &"done" (erledigt), &"ready"
## (jetzt benutzbar), &"blocked" (noch nicht, Teile fehlen, kein Strom).
func get_target_status(target_id: StringName, p: Player) -> StringName:
	var index: int = step_index_for(target_id)
	if index < 0:
		return &"blocked"
	if index < current_step or completed:
		return &"done"
	var target: Interactable = Interactable.find_by_id(get_tree(), target_id)
	var powered: bool = not (target is EscapeTarget) or PowerGrid.is_powered((target as EscapeTarget).power_section)
	return &"ready" if powered and p != null and blocked_reason(target_id, p) == &"" else &"blocked"


## P3-12: Statuszeilen für Bildschirme in der Welt (bereits übersetzt). Keine Schrittliste:
## je Schritt eine Anlage mit Zustand, der Startcode erscheint erst nach dem Lesen.
func get_status_text() -> String:
	if route == null:
		return ""
	var lines: PackedStringArray = PackedStringArray([tr(route.display_name).to_upper()])
	for i: int in route.steps.size():
		var s: EscapeStep = route.steps[i]
		var label: String = tr(s.status_key if s.status_key != &"" else StringName(s.description))
		var value: String
		match s.condition:
			EscapeStep.Condition.POWER_ON:
				value = tr(&"STATUS_OK") if is_step_done(i) else tr(&"STATUS_NO_POWER")
			EscapeStep.Condition.READ_DOCUMENT:
				value = str(launch_code) if is_step_done(i) else "----"
			_:
				if i < current_step:
					value = tr(&"STATUS_OK")
				elif i == current_step and countdown_left >= 0.0:
					value = tr(&"STATUS_RUNNING")
				else:
					value = tr(&"STATUS_LOCKED") if i > current_step else tr(&"STATUS_STANDBY")
		lines.append("%s: %s" % [label, value])
	if countdown_left >= 0.0 and not completed:
		lines.append(tr(&"ESCAPE_COUNTDOWN") % ceili(countdown_left))
	return "\n".join(lines)


func _in_survive_area(pos: Vector3) -> bool:
	var room: String = level.room_at(pos)
	if survive_section != &"" and level.has_method(&"section_of"):
		return level.call(&"section_of", room) == survive_section
	return room == survive_room


## Ersetzt den Platzhalter für den Startcode in Dokumenttexten.
func format_document_text(text: String) -> String:
	return text.replace(CODE_PLACEHOLDER, str(launch_code))


func _start_countdown(step: EscapeStep, target: EscapeTarget) -> void:
	countdown_left = step.duration
	_countdown_source = target
	_alarm_timer = 0.0
	if step.noise_on_complete > 0.0:
		StimulusBus.emit_sound(target.global_position, step.noise_on_complete, target, false, "escape_launch")
	countdown_started.emit(step.duration)


## Bedingungen ohne Interaktion: Strom, gelesenes Dokument, Item im Inventar.
func _check_passive() -> void:
	if not Net.is_authority() or completed or player == null:
		return
	var step: EscapeStep = get_current_step()
	while step != null:
		var done: bool = false
		match step.condition:
			EscapeStep.Condition.POWER_ON:
				done = PowerGrid.is_powered(step.target_id)
			EscapeStep.Condition.READ_DOCUMENT:
				done = RunState.has_read_document(step.target_id)
			EscapeStep.Condition.HAS_ITEM:
				done = player.inventory.has_item(step.target_id)
		if not done:
			return
		_complete_step(current_step)
		step = get_current_step()


func _complete_step(index: int) -> void:
	if index != current_step or completed:
		return
	var step: EscapeStep = get_step(index)
	current_step += 1
	RunState.steps_completed = current_step
	if step.noise_on_complete > 0.0 and step.duration <= 0.0 and is_instance_valid(player):
		var source: Node3D = Interactable.find_by_id(get_tree(), step.target_id)
		var pos: Vector3 = source.global_position if source != null else player.global_position
		StimulusBus.emit_sound(pos, step.noise_on_complete, source, false, "escape_step")
	step_completed.emit(route.id, index)
	if current_step >= route.steps.size():
		completed = true
		countdown_left = -1.0
		route_completed.emit(route.id)
		RunState.report_escape()
