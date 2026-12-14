class_name HealthComponent
extends Node
## Gesundheit (P3-06): 0–100, keine Regeneration, Heilung nur per Medkit. Schaden kommt nur
## aus der Umwelt (Strahlung, Hitze, Vakuum); das Alien tötet weiterhin sofort.
## Meldet sich über Signale beim Besitzer ("signal up").

signal health_changed(value: float, change: float)
signal depleted(cause: StringName)

@export var max_health: float = 100.0

var health: float = 100.0
## Letzte Schadensursache (für die Todesursache) und Schaden pro Sekunde der letzten Sekunde.
var last_cause: StringName = &""
var recent_damage: float = 0.0

var _damage_this_second: float = 0.0
var _second: float = 0.0


func _ready() -> void:
	health = max_health


func _process(delta: float) -> void:
	_second += delta
	if _second >= 1.0:
		recent_damage = _damage_this_second
		_damage_this_second = 0.0
		_second = 0.0


func damage(amount: float, cause: StringName) -> void:
	if amount <= 0.0 or health <= 0.0:
		return
	last_cause = cause
	var before: float = health
	health = maxf(0.0, health - amount)
	_damage_this_second += before - health
	health_changed.emit(health, health - before)
	if health <= 0.0:
		depleted.emit(cause)


func heal(amount: float) -> void:
	if amount <= 0.0 or health <= 0.0:
		return
	var before: float = health
	health = minf(max_health, health + amount)
	health_changed.emit(health, health - before)


func reset() -> void:
	health = max_health
	last_cause = &""
	recent_damage = 0.0
	health_changed.emit(health, 0.0)


## 0..1
func get_fraction() -> float:
	return health / max_health if max_health > 0.0 else 0.0
