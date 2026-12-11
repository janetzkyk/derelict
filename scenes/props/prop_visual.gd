class_name PropVisual
extends Node3D
## Reine Optik: baut beim Start ein PropDefinition-Modell (PropFitter, ggf. Paletten-Umbau)
## als Kind. Keine Kollision, kein Gameplay. Die Unterkante steht auf dem Ursprung dieses
## Knotens, mittig in X/Z. Benutzt z. B. für Sicherungskasten und Verteilerpult.

## Das Modell (Szene, Ausrichtung, Zielgröße, palette_remap).
@export var definition: PropDefinition
## Knoten, die durch dieses Modell ersetzt werden (werden beim Start entfernt, damit ihr
## Material nicht mehr im Raum zählt).
@export var hide_nodes: Array[NodePath] = []


func _ready() -> void:
	if definition == null or definition.scene == null:
		return
	var prop: Node3D = PropFitter.build(definition)
	prop.position.y = definition.height
	add_child(prop)
	for path: NodePath in hide_nodes:
		var node: Node3D = get_node_or_null(path) as Node3D
		if node != null:
			node.queue_free()
