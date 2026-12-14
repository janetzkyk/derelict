class_name EscapeRequirement
extends Resource
## Was ein Fluchtweg im Schiff braucht (P3-04, Soft-Lock-Prüfung): Sektionen, die der Spieler
## betreten muss, Items, Dokumente (über ihren spawn_tag) und Sektionen, die Strom brauchen.
## Die Fluchtwege selbst kommen mit P3-12 und P3-20 bis P3-24; bis dahin sind die Listen
## Vorschläge und werden dort verfeinert.

@export var id: StringName = &""
@export var sections: Array[StringName] = []
@export var items: Array[StringName] = []
@export var document_tags: Array[StringName] = []
@export var powered_sections: Array[StringName] = []
