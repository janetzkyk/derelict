class_name EscapeRoute
extends Resource
## Ein Fluchtweg: eine Kette aus 3-5 Schritten (ab Phase 2).

@export var id: StringName
@export var display_name: String
@export var steps: Array[EscapeStep] = []
## true nur für &"airlock_kill".
@export var destroys_alien: bool = false
