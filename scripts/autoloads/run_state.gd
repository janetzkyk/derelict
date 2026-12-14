extends Node
## Autoload RunState: Seed, zentrale Zufallszahlen und Ablauf eines Runs.
## Jeder spielrelevante Zufall läuft über RunState.rng (nie globales randi()/randf()).
## Speichert außerdem die Run-Statistik in user:// (Permadeath: es gibt keine Spielstände).

signal run_started(run_seed: int)
signal player_died(alien_name: String, run_time: float)
signal debug_view_changed(enabled: bool)
signal document_read(id: StringName)
signal player_escaped(run_time: float)

const STATS_PATH: String = "user://stats.cfg"
const STATS_SECTION: String = "stats"
const MAX_SEED: int = 2147483647
const MSEC_PER_SEC: float = 1000.0
const SECONDS_PER_MINUTE: int = 60

var run_seed: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var run_time: float = 0.0
var is_dead: bool = false
var runs_started: int = 0
## Run-Statistik (P2-14): gelesene Dokumente, erfüllte Fluchtschritte, Begegnungen.
var documents_read: Array[StringName] = []
var steps_completed: int = 0
var steps_total: int = 0
var encounters: int = 0
var escaped: bool = false
## P3-06: Todesursache des Runs (&"alien", &"radiation", &"heat", &"vacuum"; leer = lebt).
var death_cause: StringName = &""
## P3-12: besuchte Räume dieses Runs (Raumschlüssel -> true) für das Schiffsplan-Terminal.
var visited_rooms: Dictionary = {}
## Name des Aliens in diesem Run (Übersetzungsschlüssel).
var alien_name: String = ""
## Über alle Sitzungen gespeicherte Werte.
var total_runs: int = 0
var best_time: float = 0.0
var debug_view: bool = false:
	set(value):
		debug_view = value
		debug_view_changed.emit(value)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TranslationServer.set_locale("de")
	_load_stats()
	var forced_seed: int = -1
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			forced_seed = int(arg.get_slice("=", 1))
		elif arg == "--debug":
			debug_view = true
	start_run(forced_seed)


func _process(delta: float) -> void:
	if not is_dead and not escaped and not get_tree().paused:
		run_time += delta


## Startet einen neuen Run. Ein negativer Seed wählt einen neuen Seed aus der Uhrzeit.
func start_run(p_seed: int = -1) -> void:
	if p_seed < 0:
		p_seed = _make_seed()
	run_seed = p_seed
	rng.seed = run_seed
	run_time = 0.0
	is_dead = false
	escaped = false
	documents_read.clear()
	visited_rooms.clear()
	steps_completed = 0
	steps_total = 0
	encounters = 0
	death_cause = &""
	runs_started += 1
	run_started.emit(run_seed)


## Wird gemeldet, sobald der Spieler stirbt. Aktualisiert und speichert die Statistik.
func report_death(alien_name: String) -> void:
	if is_dead:
		return
	is_dead = true
	if death_cause == &"":
		death_cause = &"alien"
	total_runs += 1
	best_time = maxf(best_time, run_time)
	_save_stats()
	player_died.emit(alien_name, run_time)


func note_document_read(id: StringName) -> void:
	if not documents_read.has(id):
		documents_read.append(id)
	document_read.emit(id)


func mark_room_visited(room_key: String) -> void:
	if room_key != "":
		visited_rooms[room_key] = true


func has_visited_room(room_key: String) -> bool:
	return visited_rooms.has(room_key)


func has_read_document(id: StringName) -> bool:
	return documents_read.has(id)


## Sieg: Rettungskapsel gestartet und Countdown überlebt.
func report_escape() -> void:
	if is_dead or escaped:
		return
	escaped = true
	total_runs += 1
	_save_stats()
	player_escaped.emit(run_time)


## Formatiert Sekunden als m:ss (Todesbildschirm, Menü-Statistik).
func format_time(seconds: float) -> String:
	var total: int = int(seconds)
	return "%d:%02d" % [total / SECONDS_PER_MINUTE, total % SECONDS_PER_MINUTE]


## Startet einen neuen Run mit neuem Seed und lädt die Spielszene neu (hinter dem
## Ladebildschirm; in Testläufen direkt).
func restart_with_new_seed() -> void:
	if SceneLoader.is_loading:
		return
	start_run(-1)
	SceneLoader.restart_game()


## Eigene Zufallsquelle für einen Teilbereich (z. B. Item-Verteilung), abgeleitet aus dem
## Seed. Gleicher Seed = gleiche Folge, unabhängig davon, wer vorher RunState.rng benutzt hat.
func make_rng(salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(run_seed, ":", salt))
	return r


func _make_seed() -> int:
	# Hash aus der Uhrzeit; bewusst nicht über die globale Zufallsquelle.
	var t: int = Time.get_ticks_usec() ^ int(Time.get_unix_time_from_system() * MSEC_PER_SEC)
	return absi(hash(str(t, runs_started))) % MAX_SEED


func _load_stats() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(STATS_PATH) != OK:
		return
	total_runs = int(cfg.get_value(STATS_SECTION, "total_runs", 0))
	best_time = float(cfg.get_value(STATS_SECTION, "best_time", 0.0))


func _save_stats() -> void:
	# Test- und Screenshot-Läufe sollen die echte Statistik nicht verfälschen.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test") or arg.begins_with("--shot="):
			return
	var cfg := ConfigFile.new()
	cfg.set_value(STATS_SECTION, "total_runs", total_runs)
	cfg.set_value(STATS_SECTION, "best_time", best_time)
	cfg.save(STATS_PATH)
