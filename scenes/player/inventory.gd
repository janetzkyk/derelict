class_name Inventory
extends Node
## Vier Schnellslots plus Quest-Tasche (P2-08). Quest-Items (Sicherung, Werkzeug, Keycard)
## belegen keinen Schnellslot und lassen sich nicht werfen oder ablegen.

signal changed
signal item_added(item: ItemData)
## Benutzt oder geworfen (für das Playtest-Protokoll). `action`: "use" oder "throw".
signal item_used(item: ItemData, action: StringName)

const SLOT_COUNT: int = 4

var slots: Array[InventorySlot] = []
var selected: int = 0
## Quest-Tasche: jedes Element ist ein Exemplar.
var quest_items: Array[ItemData] = []


func _init() -> void:
	slots.resize(SLOT_COUNT)


## Fügt Items hinzu und stapelt, wo möglich. Gibt false zurück, wenn nichts mehr passte.
func add_item(item: ItemData, count: int = 1) -> bool:
	if item.quest:
		for i: int in count:
			quest_items.append(item)
		item_added.emit(item)
		changed.emit()
		return true
	var left: int = count
	for s: InventorySlot in slots:
		if left <= 0:
			break
		if s != null and s.item.id == item.id and s.count < item.max_stack:
			var add: int = mini(left, item.max_stack - s.count)
			s.count += add
			left -= add
	for i: int in SLOT_COUNT:
		if left <= 0:
			break
		if slots[i] == null:
			var add: int = mini(left, maxi(item.max_stack, 1))
			slots[i] = InventorySlot.create(item, add)
			left -= add
	if left < count:
		item_added.emit(item)
	changed.emit()
	return left < count


func get_selected_slot() -> InventorySlot:
	return slots[selected]


func count_of(item_id: StringName) -> int:
	var total: int = 0
	for s: InventorySlot in slots:
		if s != null and s.item.id == item_id:
			total += s.count
	for q: ItemData in quest_items:
		if q.id == item_id:
			total += 1
	return total


func has_item(item_id: StringName) -> bool:
	return count_of(item_id) > 0


## Entfernt Exemplare (zuerst aus der Quest-Tasche). Gibt false zurück, wenn zu wenige da waren.
func remove_item(item_id: StringName, count: int = 1) -> bool:
	if count_of(item_id) < count:
		return false
	var left: int = count
	for i: int in range(quest_items.size() - 1, -1, -1):
		if left > 0 and quest_items[i].id == item_id:
			quest_items.remove_at(i)
			left -= 1
	for i: int in SLOT_COUNT:
		var s: InventorySlot = slots[i]
		if left > 0 and s != null and s.item.id == item_id:
			var take: int = mini(left, s.count)
			s.count -= take
			left -= take
			if s.count <= 0:
				slots[i] = null
	changed.emit()
	return true


func find_slot(item_id: StringName) -> int:
	for i: int in SLOT_COUNT:
		if slots[i] != null and slots[i].item.id == item_id:
			return i
	return -1


func select(index: int) -> void:
	selected = clampi(index, 0, SLOT_COUNT - 1)
	changed.emit()


func cycle(direction: int) -> void:
	select(posmod(selected + direction, SLOT_COUNT))


func use_selected(user: Player) -> void:
	var s: InventorySlot = get_selected_slot()
	if s == null:
		return
	s.logic.use(user)
	item_used.emit(s.item, &"use")
	_cleanup()


func throw_selected(user: Player) -> void:
	var s: InventorySlot = get_selected_slot()
	if s == null:
		return
	s.logic.throw_item(user)
	item_used.emit(s.item, &"throw")
	_cleanup()


## Nimmt den gewählten Slot komplett heraus (zum Ablegen). null, wenn leer oder nicht erlaubt.
func take_selected() -> InventorySlot:
	var s: InventorySlot = get_selected_slot()
	if s == null or not s.logic.can_drop():
		return null
	slots[selected] = null
	changed.emit()
	return s


## Nach Benutzen/Werfen: verbrauchte Slots leeren (auch von außen, z. B. nach einer Anwendung).
func cleanup() -> void:
	_cleanup()


func _cleanup() -> void:
	for i: int in SLOT_COUNT:
		if slots[i] != null and slots[i].logic.is_consumed():
			slots[i] = null
	changed.emit()
