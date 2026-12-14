class_name LadderEnd
extends Interactable
## Ein Ende einer Leiter (P3-02): unten „hinaufklettern", oben an der Luke „hinunterklettern".

var ladder: Ladder = null
var goes_up: bool = true


func get_prompt(_player: Player) -> String:
	return tr(&"PROMPT_LADDER_UP") if goes_up else tr(&"PROMPT_LADDER_DOWN")


func is_usable(_player: Player) -> bool:
	return ladder != null and not ladder.is_busy


func interact(player: Player) -> void:
	super.interact(player)
	ladder.climb(player, goes_up)
