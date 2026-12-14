class_name PlaytestLog
extends Node
## Playtest-Protokoll (P2-16): eine CSV-Zeile pro Run in user://playtest/runs.csv.
## Spalten: Datum, Seed, Ergebnis, Zeit, Todesraum, Todesort x/z, Zeit je Fluchtschritt,
## Begegnungen, genutzte Items, gelesene Dokumente, Angst 1–5, Orientierung 1–5, Freitext,
## Todesursache (P3-06, am Ende angehängt).
## Main ruft setup() (call down); das Run-Ende kommt über RunState (signal up).
## Der Fragebogen (Questionnaire) liefert die Antworten, danach wird die Zeile geschrieben.

const DIR: String = "user://playtest"
const RUNS_FILE: String = "user://playtest/runs.csv"
const TEST_RUNS_FILE: String = "user://playtest/runs_test.csv"
const HEADER: PackedStringArray = [
	"date", "seed", "result", "run_time_s", "death_room", "death_x", "death_z",
	"step_times_s", "encounters", "items_used", "documents_read", "fear_1_5", "orientation_1_5", "comment",
	"death_cause",
]
const NO_ANSWER: int = 0

signal run_logged(row: PackedStringArray)

var enabled: bool = true
var player: Player = null
var level: GrayboxLevel = null
var escape: EscapeManager = null

## Spielzeit (s), zu der jeder Fluchtschritt erfüllt wurde.
var step_times: Array[float] = []
## Item-ID -> Anzahl Nutzungen.
var items_used: Dictionary = {}
var result: String = ""
var death_room: String = ""
var death_position: Vector3 = Vector3.ZERO
var _pending: bool = false


func setup(p_player: Player, p_level: GrayboxLevel, p_escape: EscapeManager) -> void:
	player = p_player
	level = p_level
	escape = p_escape
	player.inventory.item_used.connect(_on_item_used)
	if escape != null:
		escape.step_completed.connect(_on_step_completed)
	RunState.player_died.connect(_on_player_died)
	RunState.player_escaped.connect(_on_player_escaped)


## true, wenn ein Run zu Ende ist und noch auf den Fragebogen wartet.
func is_pending() -> bool:
	return _pending


## Schreibt die Zeile mit den Fragebogen-Antworten (0 = übersprungen).
func submit(fear: int, orientation: int, comment: String) -> void:
	if not _pending:
		return
	_pending = false
	var steps: PackedStringArray = PackedStringArray()
	for t: float in step_times:
		steps.append("%.1f" % t)
	var items: PackedStringArray = PackedStringArray()
	for id: Variant in items_used:
		items.append("%s:%d" % [id, items_used[id]])
	var row: PackedStringArray = [
		Time.get_datetime_string_from_system(false, true),
		str(RunState.run_seed),
		result,
		"%.1f" % RunState.run_time,
		death_room,
		"%.2f" % death_position.x,
		"%.2f" % death_position.z,
		";".join(steps),
		str(RunState.encounters),
		";".join(items),
		str(RunState.documents_read.size()),
		"" if fear == NO_ANSWER else str(fear),
		"" if orientation == NO_ANSWER else str(orientation),
		comment.replace("\n", " "),
		String(RunState.death_cause),
	]
	_append(row)
	run_logged.emit(row)


func get_file_path() -> String:
	return TEST_RUNS_FILE if _is_test_run() else RUNS_FILE


func _on_item_used(item: ItemData, _action: StringName) -> void:
	items_used[item.id] = int(items_used.get(item.id, 0)) + 1


func _on_step_completed(_route_id: StringName, _index: int) -> void:
	step_times.append(RunState.run_time)


func _on_player_died(_alien_name: String, _run_time: float) -> void:
	result = "death"
	death_position = player.global_position
	death_room = level.room_at(death_position) if level != null else ""
	_pending = enabled


func _on_player_escaped(_run_time: float) -> void:
	result = "escape"
	death_room = ""
	death_position = Vector3.ZERO
	_pending = enabled


func _append(row: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var path: String = get_file_path()
	var new_file: bool = not FileAccess.file_exists(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if not new_file else FileAccess.WRITE)
	if file == null:
		push_warning("Playtest-Protokoll nicht schreibbar: %s" % path)
		return
	file.seek_end()
	if new_file:
		file.store_csv_line(HEADER)
	file.store_csv_line(row)
	file.close()


func _is_test_run() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test") or arg.begins_with("--shot=") or arg.begins_with("--bench"):
			return true
	return false
