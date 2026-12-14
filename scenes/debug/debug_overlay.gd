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
		if player.health != null:
			var zone: String = "–"
			for node: Node in get_tree().get_nodes_in_group(HazardZone.GROUP):
				var hz: HazardZone = node as HazardZone
				if hz.data != null and hz.contains(player.global_position):
					zone = "%s %.0f/s%s" % [hz.data.kind, hz.data.damage_per_second, " (geschützt)" if hz.is_protected(player) else ""]
			lines.append("Gesundheit %d  Schaden %.1f/s  Anzug %s  Gefahr %s" % [int(player.health.health), player.health.recent_damage,
				player.worn_suit.id if player.worn_suit != null else "–", zone])
	if Decks.is_multi_deck() and player != null and is_instance_valid(player):
		var alien_deck: String = str(Decks.index_at(alien.global_position) + 1) if alien != null and is_instance_valid(alien) else "–"
		lines.append("Deck: Spieler %d  Alien %s  (Faktor je Decke %.2f, Schacht %.2f)" % [
			Decks.index_at(player.global_position) + 1, alien_deck, StimulusBus.deck_damping, StimulusBus.shaft_damping])
	if Decks.is_multi_deck():
		lines.append_array(power_lines(get_tree()))
	lines.append("Director: Spannung %d  Phase %s  hoch %.0f s  niedrig %.0f s  letzter Hinweis %s" % [
		int(Director.tension), Director.phase_name(), Director.high_time, Director.low_time, Director.last_hint])
	lines.append("")
	lines.append("Letzte Reize (Stärke → beim Alien wahrgenommen, Wände):")
	var now: int = Time.get_ticks_msec()
	for s: Stimulus in StimulusBus.recent:
		var heard: String = "–"
		if s.debug_perceived >= 0.0:
			heard = "%.3f, %d Wand/Wände" % [s.debug_perceived, s.debug_walls]
			if s.debug_deck_factor < 1.0:
				heard += ", Deck ×%.2f" % s.debug_deck_factor
		lines.append("  %-11s %s %.2f → %s   vor %.1f s" % [s.label, Stimulus.type_name(s.type), s.strength, heard, (now - s.time_msec) / MSEC_PER_SEC])
	_label.text = "\n".join(lines)


## P3-05: Strom und Türzustand je Sektion (Schiffskarte); auch für Tests.
static func power_lines(tree: SceneTree) -> PackedStringArray:
	var out := PackedStringArray()
	var doors: Dictionary = {}
	for node: Node in tree.get_nodes_in_group(&"doors"):
		var door: Door = node as Door
		if door == null or door.power_section == &"":
			continue
		if not doors.has(door.power_section):
			doors[door.power_section] = []
		var state: String = door.lock_name()
		if state == "":
			state = "offen" if door.is_open else "zu"
		(doors[door.power_section] as Array).append(state)
	var seal: String = ""
	for node: Node in tree.get_nodes_in_group(LifeSupportConsole.GROUP):
		var c: LifeSupportConsole = node as LifeSupportConsole
		if c.seal_left > 0.0:
			seal = "  Abschottung %s %.0f s" % [c.sealed_section, c.seal_left]
		elif c.cooldown_left > 0.0:
			seal = "  Abklingzeit %.0f s" % c.cooldown_left
	out.append("Strom/Türen:%s" % seal)
	var sections: Array[StringName] = PowerGrid.get_sections()
	sections.sort()
	for section: StringName in sections:
		var list: Array = doors.get(section, []) as Array
		out.append("  %-14s %s  Türen: %s" % [section, "AN " if PowerGrid.is_powered(section) else "AUS", ", ".join(list) if not list.is_empty() else "–"])
	return out


func _on_debug_view_changed(enabled: bool) -> void:
	_panel.visible = enabled
