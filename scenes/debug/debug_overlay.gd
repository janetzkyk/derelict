class_name DebugOverlay
extends CanvasLayer
## F3-Debug-Overlay: Alien-Zustand, Seed, letzte Reize, FPS, Speicher.

const BYTES_PER_MB: float = 1048576.0
const MSEC_PER_SEC: float = 1000.0
## So viele Zustandswechsel zeigt der Verlauf.
const HISTORY_SHOWN: int = 6

## Die Textausgabe wird nur in diesem Abstand neu gebaut (nicht jeden Frame).
@export var refresh_interval: float = 0.1

var player: Player = null
var alien: Alien = null
var level: GrayboxLevel = null

var _refresh_timer: float = 0.0

@onready var _panel: PanelContainer = %Panel
@onready var _label: Label = %Text


func _ready() -> void:
	_panel.visible = RunState.debug_view
	RunState.debug_view_changed.connect(_on_debug_view_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_debug"):
		RunState.debug_view = not RunState.debug_view
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _panel.visible:
		return
	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = refresh_interval
	var lines: PackedStringArray = PackedStringArray()
	lines.append("DERELICT – Debug (F3)")
	lines.append("FPS: %d   Seed: %d   Zeit: %.1f s   Run #%d" % [Engine.get_frames_per_second(), RunState.run_seed, RunState.run_time, RunState.runs_started])
	lines.append("Speicher: %.1f MB   Objekte: %d   Nodes: %d" % [
		OS.get_static_memory_usage() / BYTES_PER_MB,
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	if alien != null and is_instance_valid(alien):
		lines.append("")
		lines.append("Alien: %s   Zustand: %s" % [tr(alien.data.display_name), String(alien.current_state_name()).to_upper()])
		lines.append("Verlauf: %s" % " > ".join(alien.state_machine.history.slice(-HISTORY_SHOWN)))
		if level != null:
			lines.append("Alien-Raum: %s" % tr(level.room_at(alien.global_position)))
		if player != null and is_instance_valid(player):
			lines.append("Abstand zum Spieler: %.1f m" % alien.flat_distance_to(player.global_position))
	if player != null and is_instance_valid(player):
		lines.append("Spieler: %s  Tempo %.1f m/s  Ausdauer %d  Licht %.2f%s" % [
			Player.MoveMode.keys()[player.move_mode], player.get_horizontal_speed(), int(player.stamina),
			player.get_light_level(), "  (versteckt)" if player.is_hidden() else ""])
	lines.append("Director: Spannung %d  Phase %s  hoch %.0f s  niedrig %.0f s  letzter Hinweis %s" % [
		int(Director.tension), Director.phase_name(), Director.high_time, Director.low_time, Director.last_hint])
	lines.append("")
	lines.append("Letzte Reize (Stärke → beim Alien wahrgenommen, Wände):")
	var now: int = Time.get_ticks_msec()
	for s: Stimulus in StimulusBus.recent:
		var heard: String = "–"
		if s.debug_perceived >= 0.0:
			heard = "%.3f, %d Wand/Wände" % [s.debug_perceived, s.debug_walls]
		lines.append("  %-11s %s %.2f → %s   vor %.1f s" % [s.label, Stimulus.type_name(s.type), s.strength, heard, (now - s.time_msec) / MSEC_PER_SEC])
	_label.text = "\n".join(lines)


func _on_debug_view_changed(enabled: bool) -> void:
	_panel.visible = enabled
