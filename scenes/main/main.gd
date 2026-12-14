class_name Main
extends Node3D
## Spielszene des Prototyps: verdrahtet Level, Spieler, Kamera, Sicht, Alien und UI.
## Call down, signal up: Main kennt seine Kinder und ruft sie direkt auf; die Kinder
## melden Ereignisse per Signal nach oben (object_spawned, player_caught).

## Test-Runner je Suite; erst bei Bedarf geladen, damit ein Fehler in einem Runner nicht das Spiel
## und die anderen Suiten lahmlegt.
const TEST_RUNNER_PATH: String = "res://scripts/debug/test_runner.gd"
const TEST_RUNNER_P2_PATH: String = "res://scripts/debug/test_runner_p2.gd"
const TEST_RUNNER_ART_PATH: String = "res://scripts/debug/test_runner_art.gd"
const TEST_RUNNER_P3A_PATH: String = "res://scripts/debug/test_runner_p3a.gd"
## Normaler Spielstart (ohne --map/--test/--shot/--bench): generiertes Schiff (seit Phase 3a).
## Tests und Screenshots ohne --map bleiben auf ihren bisherigen Karten.
const DEFAULT_MAP_IS_SHIP: bool = true

## Karten: Normaler Start = generiertes Schiff (DEFAULT_MAP_IS_SHIP), Slice-Karte per --map=slice, die Graubox-Karte aus Phase 1 bleibt für
## Tests und Debug (Kommandozeile --map=graybox; die Phase-1-Tests laufen dort).
@export var slice_level_scene: PackedScene
@export var graybox_level_scene: PackedScene
## Test-Schiff mit mehreren Decks (P3-02, --map=ship_test). Wird nur bei Bedarf geladen.
@export_file("*.tscn") var ship_test_level_path: String = "res://scenes/levels/ship/test_ship_level.tscn"
## Generiertes Schiff (P3-03, --map=ship). Wird nur bei Bedarf geladen.
@export_file("*.tscn") var ship_level_path: String = "res://scenes/levels/ship/ship_level.tscn"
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
## Level gebaut und alles verdrahtet (der SceneLoader wartet darauf).
var is_loaded: bool = false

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


func _enter_tree() -> void:
	if not LoadTimer.is_running():
		return
	LoadTimer.mark("Main: instanziieren")
	# Lade-Profil: Dauer der _ready() jedes Kindes einzeln.
	for child: Node in get_children():
		child.ready.connect(func() -> void: LoadTimer.mark("_ready " + child.name), CONNECT_ONE_SHOT)


func _ready() -> void:
	LoadTimer.mark("Main: übrige Kinder")
	var use_slice: bool = is_slice_map()
	var scene: PackedScene = slice_level_scene if use_slice else graybox_level_scene
	if is_ship_map():
		# Schiffskarte: verdrahtet wie die Slice-Karte (Director, Sektions-Ambience, Taschenlampe).
		scene = load(ship_level_path if is_generated_ship_map() else ship_test_level_path) as PackedScene
	level = scene.instantiate() as GrayboxLevel
	LoadTimer.mark("Level: instanziieren")
	# Hinter dem Ladebildschirm baut sich das Level über mehrere Frames auf (Baum pausiert).
	level.build_in_steps = SceneLoader.is_loading
	add_child(level)
	move_child(level, 1)
	if not level.is_built:
		# Das Debug-Overlay läuft auch pausiert und kennt Spieler/Level noch nicht.
		debug_overlay.set_process(false)
		await level.build_finished
		debug_overlay.set_process(true)
	player.global_position = level.player_spawn
	player.look_direction = start_look_direction
	if level is ShipLevel:
		(level as ShipLevel).viewer = player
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
	# Untergrund für Schrittgeräusche fragt der Spieler bei der Karte nach.
	player.floor_surface_provider = level.get_floor_surface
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
	post_fx.body_source = player
	interaction_highlight.player = player
	hud.player = player
	hud.minimal = use_slice
	# P3-07: Körper-Feedback statt Balken auf Slice- und Schiffskarte (Graybox bleibt wie Phase 1).
	hud.body_feedback = use_slice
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
	LoadTimer.mark("Main: Verdrahtung")
	is_loaded = true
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
		if arg == "--map=slice" or arg == "--map=ship_test" or arg == "--map=ship":
			return true
		if arg.begins_with("--shot=") or (arg.begins_with("--test=") and TestCatalog.current_suite() in ["p1", "restart"]):
			slice = false
	return slice


## Schiffskarte mit mehreren Decks: Test-Schiff (P3-02: --map=ship_test, Suite p3a) oder
## generiertes Schiff (P3-03: --map=ship, Suite ship).
static func is_ship_map() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--map=ship_test" or arg == "--map=ship":
			return true
	return TestCatalog.current_suite() in ["p3a", "ship"] or is_default_ship_start()


## Normaler Spielstart ohne Karten-, Test-, Screenshot- oder Bench-Argument: das Schiff.
static func is_default_ship_start() -> bool:
	if not DEFAULT_MAP_IS_SHIP:
		return false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--map=") or arg.begins_with("--test") or arg.begins_with("--shot=") or arg == "--bench":
			return false
	return true


static func is_generated_ship_map() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--map=ship":
			return true
		if arg == "--map=ship_test":
			return false
	return TestCatalog.current_suite() == "ship" or is_default_ship_start()


func _handle_command_line() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test") or arg.begins_with("--shot=") or arg == "--bench":
			jumpscare_on_death = false
			var suite: String = TestCatalog.current_suite() if arg.begins_with("--test=") else ""
			var phase2: bool = suite in ["p2", "menu"] or arg == "--bench" or (arg.begins_with("--shot=") and is_slice_map())
			var path: String = TEST_RUNNER_ART_PATH if suite == "art" else (TEST_RUNNER_P2_PATH if phase2 else TEST_RUNNER_PATH)
			if suite in ["p3a", "ship"] or (arg.begins_with("--shot=") and is_ship_map()):
				path = TEST_RUNNER_P3A_PATH
			var script: Script = load(path) as Script
			var runner: Node = script.new() as Node
			runner.name = "TestRunner"
			runner.set(&"main", self)
			add_child(runner)
			return


## Ladefortschritt 0..1 für den Ladebildschirm (Level-Aufbau).
func get_load_progress() -> float:
	if is_loaded:
		return 1.0
	return level.build_progress if level != null else 0.0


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
