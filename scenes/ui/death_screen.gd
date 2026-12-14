class_name DeathScreen
extends CanvasLayer
## Run-Ende-Bildschirm (P2-14) für Tod UND Sieg: harter Schnitt auf Schwarz, Titel,
## Alien-Name, Zeit, erledigte Fluchtschritte, gelesene Dokumente, Seed.
## Hört auf die Autoload-Signale RunState.player_died / player_escaped (signal up).
## Der Klassenname bleibt aus Phase 1 erhalten, damit Szenen und Tests weiter passen.

const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const DEATH_COLOR: Color = Color(0.75, 0.05, 0.05)
const ESCAPE_COLOR: Color = Color(1.0, 0.69, 0.0)

## Ignoriert die Taste, die beim Sterben noch gedrückt war.
@export var arm_delay: float = 0.6
## P3-06: Tod durch Umwelt blendet kurz ab statt hartem Schnitt (Vorschlag 0,8 s).
@export var environment_fade_time: float = 0.8

## Wird vom Playtest-Fragebogen gesetzt, solange er offen ist.
var blocked: bool = false

var _arm_timer: float = 0.0

@onready var _title: Label = %Title
@onready var _info: Label = %Info


func _ready() -> void:
	visible = false
	RunState.player_died.connect(_on_player_died)
	RunState.player_escaped.connect(_on_player_escaped)


func _process(delta: float) -> void:
	_arm_timer -= delta


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _arm_timer > 0.0 or blocked:
		return
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		RunState.restart_with_new_seed()
	elif event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		RenderingServer.global_shader_parameter_set(&"cutaway_strength", 1.0)
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_player_died(alien_name: String, run_time: float) -> void:
	if RunState.death_cause in [&"", &"alien"]:
		_show(tr(&"DEATH_TITLE"), DEATH_COLOR, tr(&"DEATH_KILLED_BY") % alien_name, run_time)
		return
	_show(tr(&"DEATH_TITLE"), DEATH_COLOR, tr(&"DEATH_ENVIRONMENT") % alien_name, run_time)
	for child: Node in get_children():
		var item: CanvasItem = child as CanvasItem
		if item != null:
			item.modulate.a = 0.0
			create_tween().tween_property(item, ^"modulate:a", 1.0, environment_fade_time)


func _on_player_escaped(run_time: float) -> void:
	_show(tr(&"RUN_ESCAPED_TITLE"), ESCAPE_COLOR, tr(&"RUN_ALIEN") % RunState.alien_name, run_time)


func _show(title: String, color: Color, alien_line: String, run_time: float) -> void:
	_title.text = title
	_title.add_theme_color_override(&"font_color", color)
	var lines: PackedStringArray = PackedStringArray([alien_line, tr(&"DEATH_TIME") % RunState.format_time(run_time)])
	if RunState.steps_total > 0:
		lines.append(tr(&"RUN_STEPS") % [RunState.steps_completed, RunState.steps_total])
		lines.append(tr(&"RUN_DOCUMENTS") % RunState.documents_read.size())
		lines.append(tr(&"RUN_ENCOUNTERS") % RunState.encounters)
	lines.append(tr(&"DEATH_SEED") % RunState.run_seed)
	lines.append("")
	lines.append(tr(&"DEATH_RESTART"))
	_info.text = "\n".join(lines)
	visible = true
	_arm_timer = arm_delay
