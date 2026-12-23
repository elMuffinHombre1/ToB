class_name Player
extends BaseCharacter

func _ready() -> void:
	is_player_controlled = true
	super._ready()


func get_item_count(item_id: StringName) -> int:
	return RunState.item_count(item_id)


func consume_item(item_id: StringName) -> bool:
	return RunState.remove_item(item_id)
