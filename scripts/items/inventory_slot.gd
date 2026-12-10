class_name InventorySlot
extends RefCounted
## Ein Schnellslot: Item, Anzahl und die Logik-Instanz des Items.

var item: ItemData
var count: int = 0
var logic: ItemLogic


static func create(p_item: ItemData, p_count: int) -> InventorySlot:
	var s := InventorySlot.new()
	s.item = p_item
	s.count = p_count
	if p_item.use_script != null:
		s.logic = p_item.use_script.new() as ItemLogic
	if s.logic == null:
		s.logic = ItemLogic.new()
	s.logic.data = p_item
	s.logic.slot = s
	return s
