class_name Main
extends Node3D
## Spielszene des Prototyps: verdrahtet Level, Spieler, Kamera, Sicht, Alien und UI.
## Call down, signal up: Main kennt seine Kinder und ruft sie direkt auf; die Kinder
## melden Ereignisse per Signal nach oben (object_spawned, player_caught).

const TEST_RUNNER: Script = preload("res://scripts/debug/test_runner.gd")
const TEST_RUNNER_P2: Script = preload("res://scripts/debug/test_runner_p2.gd")
const TEST_RUNNER_ART: Script = preload("res://scripts/debug/test_runner_art.gd")

## Karten: Die Slice-Karte ist das Spiel, die Graubox-Karte aus Phase 1 bleibt für
## Tests und Debug (Kommandozeile --map=graybox; die Phase-1-Tests laufen dort).
@export var slice_level_scene: PackedScene
@export var graybox_level_scene: PackedScene
## Startausrüstung des Spielers (Item-Resources aus resources/items/), Graubox-Karte.
@export var start_items: Array[ItemData] = []
@export var start_counts: Array[int] = []
## Startausrüstung auf der Slice-Karte (Taschenlampe; alles andere liegt im Schiff).
@export var slice_start_items: Array[ItemData] = []
@export var slice_start_counts: Array[int] = []
## Blickrichtung beim Spawn.
@export var start_look_direction: Vector3 = Vector3(0.0, 0.0, 1.0)

var level: GrayboxLevel = null
var escape_manager: EscapeManager = null

@onready var player: Player = $Player
@onready var camera_rig: CameraRig = $CameraRig
@onready var vision: VisionCone = $VisionCone
@onready var alien: Alien = $Alien
@onready var hud: Hud = $Hud
@onready var death_screen: DeathScreen = $DeathScreen
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var jumpscare: Jumpscare = $Jumpscare
@onready var playtest_log: PlaytestLog = $PlaytestLog
@onready var questionnaire: Questionnaire = $Questionnaire

## Jumpscare beim Tod; in automatischen Tests aus (die P2-Tests prüfen ihn direkt).
var jumpscare_on_death: bool = true
var _catching: bool = false
@onready var post_fx: PostFx = $PostFx
@onready var interaction_highlight: InteractionHighlight = $InteractionHighlight
@onready var debug_overlay: DebugOverlay = $DebugOverlay
@onready var ambience: AudioStreamPlayer = $Ambience
@onready var section_ambience: SectionAmbience = $SectionAmbience


func _ready() -> void:
	var use_slice: bool = is_slice_map()
	level = (slice_level_scene if use_slice else graybox_level_scene).instantiate() as GrayboxLevel
	add_child(level)
	move_child(level, 1)
	player.global_position = level.player_spawn
	player.look_direction = start_look_direction
	var items: Array[ItemData] = slice_start_items if use_slice else start_items
	var counts: Array[int] = slice_start_counts if use_slice else start_counts
	for i: int in items.size():
		var count: int = counts[i] if i < counts.size() else 1
		player.inventory.add_item(items[i], count)
	if use_slice:
		# Slice: Ambience pro Sektion statt eines festen Loops.
		ambience.stop()
		section_ambience.player = player
		section_ambience.level = level
		player.flashlight_item_required = true
		escape_manager = level.get_node_or_null(^"EscapeManager") as EscapeManager
		if escape_manager != null:
			escape_manager.setup(player, level)
	player.object_spawned.connect(_on_object_spawned)
	alien.global_position = level.alien_spawn
	alien.player = player
	alien.level = level
	alien.player_caught.connect(_on_player_caught)
	RunState.alien_name = tr(alien.data.display_name)
	player.proximity_audio.threat = alien
	camera_rig.target = player
	camera_rig.snap_to_target()
	vision.player = player
	post_fx.pulse_source = player.proximity_audio
	interaction_highlight.player = player
	hud.player = player
	hud.minimal = use_slice
	hud.escape = escape_manager
	# Playtest-Protokoll und Fragebogen gehören zur Slice-Karte (P2-16).
	playtest_log.enabled = use_slice
	playtest_log.setup(player, level, escape_manager)
	questionnaire.playtest_log = playtest_log
	questionnaire.death_screen = death_screen
	debug_overlay.player = player
	debug_overlay.alien = alien
	debug_overlay.level = level
	# Der Director gehört zur Slice-Karte; auf der Graubox würde er die Phase-1-Tests stören.
	if use_slice:
		Director.setup(player, alien, level)
	else:
		Director.setup(null, null, null)
	_handle_command_line()


func _unhandled_input(event: InputEvent) -> void:
	# Esc öffnet das Pausenmenü (P2-14); nach Run-Ende übernimmt der Run-Ende-Bildschirm.
	if event.is_action_pressed(&"pause") and not pause_menu.is_open and not RunState.is_dead and not RunState.escaped:
		get_viewport().set_input_as_handled()
		pause_menu.open()
	elif event.is_action_pressed(&"debug_jumpscare") and RunState.debug_view and not RunState.is_dead:
		get_viewport().set_input_as_handled()
		play_jumpscare()


## Slice-Karte, außer die Kommandozeile verlangt die Graubox (--map=graybox) oder es laufen
## Phase-1-Tests/-Screenshots (die auf der Graubox-Karte aufbauen).
static func is_slice_map() -> bool:
	var slice: bool = true
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--map=graybox":
			return false
		if arg == "--map=slice":
			return true
		if arg == "--test=all" or arg == "--test=restart" or arg.begins_with("--shot="):
			slice = false
	return slice


func _handle_command_line() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test") or arg.begins_with("--shot=") or arg == "--bench":
			jumpscare_on_death = false
			var phase2: bool = arg == "--test=p2" or arg == "--test=menu" or arg == "--bench" or (arg.begins_with("--shot=") and is_slice_map())
			var script: Script = TEST_RUNNER_ART if arg == "--test=art" else (TEST_RUNNER_P2 if phase2 else TEST_RUNNER)
			var runner: Node = script.new() as Node
			runner.name = "TestRunner"
			runner.set(&"main", self)
			add_child(runner)
			return


## Vom Spieler erzeugte Objekte (Funkgerät, Flasche) gehören in die Welt, nicht unter den Spieler.
func _on_object_spawned(object: Node3D) -> void:
	add_child(object)


func _on_player_caught(killer_name: String) -> void:
	if _catching or player.is_dead:
		return
	if jumpscare_on_death:
		_catching = true
		await play_jumpscare()
		_catching = false
	player.kill(killer_name)


## Friert das Spiel ein und spielt den Jumpscare des Aliens (auch per F9 im Debug-Modus).
func play_jumpscare() -> void:
	if jumpscare.is_playing:
		return
	get_tree().paused = true
	hud.visible = false
	vision.suspend(true)
	# Höchstwert der pulsabhängigen Aberration nur im Jumpscare (Art Direction 5.4).
	post_fx.force_pulse(1.0)
	# Spielerfigur verdeckt sonst das Gesichtsmerkmal (Mandibeln) vor der Jumpscare-Kamera.
	var player_model: Node3D = player.get_node_or_null(^"Model") as Node3D
	if player_model != null:
		player_model.visible = false
	await jumpscare.play(alien)
	if player_model != null:
		player_model.visible = true
	post_fx.force_pulse(-1.0)
	vision.suspend(false)
	get_tree().paused = false
	hud.visible = true
