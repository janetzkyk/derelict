extends Node
## Lade-Profil und Prüfung des Ladebildschirms (echter Weg über Hauptmenü und SceneLoader):
##   godot --path . -- --profile-load=1111,2222,3333
## Startet jeden Seed wie „Neuer Run" (kurz nach dem Öffnen des Menüs, das Vorladen läuft dann
## evtl. noch), gibt die Phasen aus (LoadTimer), geht zurück ins Menü; der letzte Seed testet
## zusätzlich den Neustart vom Run-Ende-Bildschirm. Ergebnis: Konsole, Exit-Code 1 bei Fehlern.
## Das Hauptmenü hängt diesen Knoten an die Wurzel, er überlebt die Szenenwechsel.

## Zeit im Menü, bevor „geklickt" wird (kurz = Vorladen ist evtl. noch nicht fertig).
const MENU_WAIT_SECONDS: float = 0.2
## Zeit im Spiel, bevor es weitergeht.
const GAME_WAIT_SECONDS: float = 1.0
## Längster erlaubter Frame, solange der Ladebildschirm steht – ausgenommen der erste
## gezeichnete Spiel-Frame (Shader/Pipelines, beim ersten Run einer Sitzung lang).
const MAX_FRAME_MS: float = 250.0
## Bildschirmfoto: so viele Frames nach dem Klick (Balken läuft schon).
const SHOT_FRAMES: int = 4

var _failures: int = 0
var _shot_taken: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var seeds: Array[int] = LoadTimer.profile_seeds()
	var tree: SceneTree = get_tree()
	for i: int in seeds.size():
		await _wait(_menu_wait())
		RunState.start_run(seeds[i])
		SceneLoader.start_game()
		_check("Ladebildschirm erscheint sofort", SceneLoader.is_screen_visible())
		if i == 0:
			_save_shot()
		await SceneLoader.game_shown
		_report("Neuer Run", seeds[i], i)
		await _wait(GAME_WAIT_SECONDS)
		if i < seeds.size() - 1:
			tree.change_scene_to_file(DeathScreen.MAIN_MENU_SCENE)
			continue
		RunState.restart_with_new_seed()
		_check("Neustart: Ladebildschirm erscheint sofort", SceneLoader.is_screen_visible())
		await SceneLoader.game_shown
		_report("Neustart", RunState.run_seed, i + 1)
	print("\n==== LOADPROFILE: %d Fehler ====" % _failures)
	tree.quit(1 if _failures > 0 else 0)


func _report(kind: String, run_seed: int, index: int) -> void:
	var main: Main = get_tree().current_scene as Main
	print("\nLOADPROFILE %s #%d seed=%d\n%s" % [kind, index + 1, run_seed, LoadTimer.report()])
	print("  längster Frame mit Ladebildschirm: %.1f ms (Spiel-Frames 1-%d: %.1f ms)" % [
		SceneLoader.last_longest_frame_ms, SceneLoader.WARMUP_FRAMES, SceneLoader.last_warmup_ms])
	print("  Pipelines bisher canvas/mesh/surface/draw/spec: %d/%d/%d/%d/%d" % [
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)])
	_check("%s: Spiel geladen, läuft, Ladebildschirm weg" % kind, main != null and main.is_loaded
		and main.level.is_built and not get_tree().paused and not SceneLoader.is_screen_visible())
	_check("%s: Seed übernommen" % kind, RunState.run_seed == run_seed)
	# Das Bildschirmfoto (GPU-Rücklesen) kostet selbst einen langen Frame; dieser Run zählt dann nicht.
	_check("%s: kein Hänger über %d ms (außer Shader-Frame)" % [kind, int(MAX_FRAME_MS)],
		_shot_taken or SceneLoader.last_longest_frame_ms <= MAX_FRAME_MS, "%.1f ms" % SceneLoader.last_longest_frame_ms)
	_shot_taken = false


func _check(check_name: String, ok: bool, detail: String = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", check_name, detail])
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


## Wartezeit im Menü; `--profile-menu-wait=SEKUNDEN` überschreibt sie (z. B. 5 = Spieler liest erst).
func _menu_wait() -> float:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--profile-menu-wait="):
			return float(arg.get_slice("=", 1))
	return MENU_WAIT_SECONDS


## `--profile-shot=datei.png`: Bildschirmfoto des Ladebildschirms beim ersten Run.
func _save_shot() -> void:
	var path: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--profile-shot="):
			path = arg.get_slice("=", 1)
	if path == "":
		return
	for f: int in SHOT_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	_shot_taken = true
