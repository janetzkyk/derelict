class_name LoadTimer
extends RefCounted
## Zeitmessung des Ladens („Neuer Run"): Phasen werden mit mark() abgeschlossen und mit
## report() ausgegeben. Kostet praktisch nichts; gemessen wird nur zwischen begin() und
## finish(). Profil-Lauf: `-- --profile-load=SEED,SEED,...` (das Hauptmenü startet die Runs
## nacheinander selbst, siehe scripts/debug/load_profile.gd).

const USEC_PER_MSEC: float = 1000.0

## Phasen als [Name, Millisekunden].
static var phases: Array[Array] = []
static var _start_usec: int = 0
static var _last_usec: int = 0
static var _running: bool = false


## Startet eine neue Messung (alte Phasen werden verworfen).
static func begin() -> void:
	phases.clear()
	_start_usec = Time.get_ticks_usec()
	_last_usec = _start_usec
	_running = true


## Schließt die laufende Phase ab und merkt sich ihre Dauer.
static func mark(phase: String) -> void:
	if not _running:
		return
	var now: int = Time.get_ticks_usec()
	phases.append([phase, (now - _last_usec) / USEC_PER_MSEC])
	_last_usec = now


## Gesamtzeit seit begin() in Millisekunden.
static func total_ms() -> float:
	return (_last_usec - _start_usec) / USEC_PER_MSEC


static func is_running() -> bool:
	return _running


static func finish() -> void:
	_running = false


static func report() -> String:
	var lines: PackedStringArray = []
	for p: Array in phases:
		lines.append("  %-30s %8.1f ms" % [p[0], p[1]])
	lines.append("  %-30s %8.1f ms" % ["GESAMT", total_ms()])
	return "\n".join(lines)


## Seeds des Profil-Laufs (leer = kein Profil-Lauf).
static func profile_seeds() -> Array[int]:
	var seeds: Array[int] = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--profile-load="):
			for part: String in arg.get_slice("=", 1).split(","):
				seeds.append(int(part))
	return seeds
