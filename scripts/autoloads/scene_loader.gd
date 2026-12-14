extends Node
## Autoload SceneLoader: startet die Spielszene hinter einem Ladebildschirm.
## - Die Spielszene (main.tscn mit allen Abhängigkeiten) wird schon im Hauptmenü im
##   Hintergrund geladen (ResourceLoader.load_threaded_request) und danach behalten: der
##   erste Run muss nicht mehr warten, jeder weitere lädt keine Dateien mehr nach.
## - Beim Start erscheint sofort der Ladebildschirm; der Baum ist pausiert, das Level baut
##   sich Schritt für Schritt über mehrere Frames auf (GrayboxLevel.build_in_steps), der
##   Bildschirm bleibt dabei animiert.
## - Danach werden ein paar Frames hinter dem Ladebildschirm gezeichnet (Shader/Pipelines
##   kompilieren dort), erst dann wird das Level gezeigt.
## Test-, Screenshot- und Bench-Läufe laden wie bisher direkt (is_active() = false).

signal game_shown

const GAME_SCENE: String = "res://scenes/main/main.tscn"
const LOADING_SCREEN_SCENE: PackedScene = preload("res://scenes/ui/loading_screen.tscn")
## Anteile des Fortschrittsbalkens: Dateien laden, Level bauen, Rest = erste Frames.
const SHARE_RESOURCES: float = 0.5
const SHARE_BUILD: float = 0.4
## So viele Frames zeichnet das Spiel hinter dem Ladebildschirm, bevor es gezeigt wird
## (der erste kompiliert Shader/Pipelines und kann beim ersten Run lange dauern).
const WARMUP_FRAMES: int = 3
## Frames, bis der eben eingeblendete Ladebildschirm sicher gezeichnet ist.
const SHOW_FRAMES: int = 2

## Läuft gerade ein Ladevorgang? (Main/Level lesen das für den schrittweisen Aufbau.)
var is_loading: bool = false
## Längster Frame während des letzten Ladens (ms, ohne die ersten Spiel-Frames) und Dauer der
## ersten Spiel-Frames (Shader/Pipelines), für das Lade-Profil.
var last_longest_frame_ms: float = 0.0
var last_warmup_ms: float = 0.0

var _game_scene: PackedScene = null
var _requested: bool = false
var _screen: LoadingScreen = null
var _frame_usec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_screen = LOADING_SCREEN_SCENE.instantiate() as LoadingScreen
	add_child(_screen)


## Echte Spielstarts laufen über den Ladebildschirm; automatische Läufe nicht.
func is_active() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test") or arg.begins_with("--shot=") or arg == "--bench" or arg == "--skip-menu":
			return false
	return true


## Lädt die Spielszene im Hintergrund vor (Hauptmenü ruft das beim Öffnen auf).
func preload_game() -> void:
	if _game_scene != null or _requested:
		return
	if ResourceLoader.load_threaded_request(GAME_SCENE, "", false) == OK:
		_requested = true


func is_screen_visible() -> bool:
	return _screen.visible


## Neuer Run aus dem Hauptmenü (RunState.start_run() ist schon gelaufen).
func start_game() -> void:
	if is_loading:
		return
	if not is_active():
		get_tree().change_scene_to_file(GAME_SCENE)
		return
	_load_game()


## Neustart aus dem Spiel (Run-Ende-Bildschirm): gleicher Weg, alte Szene wird ersetzt.
func restart_game() -> void:
	if is_loading:
		return
	if not is_active():
		get_tree().reload_current_scene()
		return
	_load_game()


func _load_game() -> void:
	is_loading = true
	last_longest_frame_ms = 0.0
	LoadTimer.begin()
	var tree: SceneTree = get_tree()
	tree.root.gui_release_focus()
	_screen.show_screen()
	_frame_usec = Time.get_ticks_usec()
	for i: int in SHOW_FRAMES:
		await _next_frame()
	LoadTimer.mark("Ladebildschirm sichtbar")
	# 1. Dateien (im Hintergrund-Thread; meist schon im Menü erledigt).
	if _game_scene == null:
		preload_game()
		var progress: Array = []
		while _requested:
			var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(GAME_SCENE, progress)
			if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				break
			_screen.set_progress(float(progress[0]) * SHARE_RESOURCES)
			await _next_frame()
		_game_scene = ResourceLoader.load_threaded_get(GAME_SCENE) as PackedScene if _requested else null
		if _game_scene == null:
			push_warning("SceneLoader: Hintergrund-Laden fehlgeschlagen, lade direkt.")
			_game_scene = load(GAME_SCENE) as PackedScene
		_requested = false
	LoadTimer.mark("Szene laden (Resources)")
	_screen.set_progress(SHARE_RESOURCES, &"LOADING_STATUS_BUILD")
	_screen.snap_progress()
	await _next_frame()
	# 2. Szene wechseln, Level baut sich in Schritten auf (Spiel pausiert). Solange gebaut
	#    wird, zeichnet die Spielkamera nicht: halbe Level kosten nur Zeit, und der teure
	#    erste 3D-Frame soll genau einmal am Ende kommen.
	tree.paused = true
	tree.change_scene_to_packed(_game_scene)
	await tree.scene_changed
	var main: Main = tree.current_scene as Main
	var cam: Camera3D = tree.root.get_camera_3d()
	if cam != null:
		cam.clear_current(false)
	while main != null and is_instance_valid(main) and not main.is_loaded:
		_screen.set_progress(SHARE_RESOURCES + main.get_load_progress() * SHARE_BUILD)
		await _next_frame()
	LoadTimer.mark("Level fertig")
	# 3. Hinter dem Ladebildschirm zeichnen (Shader/Pipelines; beim ersten Run einer Sitzung
	#    ein langer Frame, der Balken steht dann bei 90 %), erst danach das Level zeigen.
	_screen.set_progress(SHARE_RESOURCES + SHARE_BUILD, &"LOADING_STATUS_WARMUP")
	_screen.snap_progress()
	await _next_frame()
	if cam != null and is_instance_valid(cam):
		cam.make_current()
	var warmup_start: int = Time.get_ticks_usec()
	for i: int in WARMUP_FRAMES:
		await RenderingServer.frame_post_draw
		_screen.set_progress(SHARE_RESOURCES + SHARE_BUILD + (1.0 - SHARE_RESOURCES - SHARE_BUILD) * (i + 1) / WARMUP_FRAMES)
	last_warmup_ms = (Time.get_ticks_usec() - warmup_start) / LoadTimer.USEC_PER_MSEC
	_frame_usec = Time.get_ticks_usec()
	LoadTimer.mark("Erste Frames (Shader)")
	tree.paused = false
	await _screen.hide_screen()
	LoadTimer.mark("Ausblenden")
	LoadTimer.finish()
	is_loading = false
	game_shown.emit()


func _next_frame() -> void:
	await get_tree().process_frame
	_track_frame()


## Merkt sich den längsten Frame während des Ladens (Hänger des Ladebildschirms).
func _track_frame() -> void:
	var now: int = Time.get_ticks_usec()
	last_longest_frame_ms = maxf(last_longest_frame_ms, (now - _frame_usec) / LoadTimer.USEC_PER_MSEC)
	_frame_usec = now
