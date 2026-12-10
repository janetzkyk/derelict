class_name ItemLogic
extends RefCounted
## Basisklasse für die Logik-Skripte, auf die ItemData.use_script verweist.
## Pro Inventar-Slot gibt es eine Instanz, sie darf also Zustand halten (z. B. ein abgelegtes Radio).

var data: ItemData
## Schwache Rückreferenz auf den Slot (vermeidet einen RefCounted-Zyklus).
var slot: InventorySlot:
	get:
		return _slot_ref.get_ref() as InventorySlot if _slot_ref != null else null
	set(value):
		_slot_ref = weakref(value) if value != null else null

var _slot_ref: WeakRef = null


## Wird bei `use_item` aufgerufen.
func use(_user: Player) -> void:
	pass


## Wird bei `throw_item` aufgerufen. Standard: nicht werfbar.
func throw_item(_user: Player) -> void:
	pass


## Zusätzlicher Status neben dem Slot-Namen (Übersetzungsschlüssel oder leer).
func get_status_key() -> String:
	return ""


## Ob der Slot abgelegt werden darf (z. B. nicht, solange das Radio in der Welt liegt).
func can_drop() -> bool:
	return true


## Ob der Slot entfernt werden darf, sobald die Anzahl 0 erreicht.
func is_consumed() -> bool:
	return slot != null and slot.count <= 0
