class_name DocumentPickup
extends Interactable
## Ein Dokument in der Welt (Datenpad, Notiz). Lesen zeigt es an, ohne das Spiel zu
## pausieren, und trägt es ins Archiv ein. Es bleibt liegen und lässt sich erneut lesen.

const GLOW_UNREAD: float = 1.4
const GLOW_READ: float = 0.25
const DOCUMENT_COLOR: Color = Color(0.55, 0.85, 1.0)

@export var document: LoreDocument

@onready var _mesh: MeshInstance3D = $MeshInstance3D

var _material: StandardMaterial3D


func _ready() -> void:
	# ASSET: Datenpad-/Notizmodell statt der leuchtenden Platte.
	_material = GrayboxMaterials.emissive(DOCUMENT_COLOR, GLOW_UNREAD).duplicate() as StandardMaterial3D
	_mesh.material_override = _material
	if document != null and RunState.has_read_document(document.id):
		_material.emission_energy_multiplier = GLOW_READ


func get_prompt(_player: Player) -> String:
	if document == null:
		return ""
	return tr(&"PROMPT_READ") % tr(document.title)


func interact(player: Player) -> void:
	super.interact(player)
	if document == null:
		return
	RunState.note_document_read(document.id)
	LoreArchive.mark_read(document.id)
	_material.emission_energy_multiplier = GLOW_READ
	player.open_document(document)
