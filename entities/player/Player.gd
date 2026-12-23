class_name Player
extends BaseCharacter

signal player_action_performed(action_name: String)


const BASIC_SLOT := 0
const SPECIAL_SLOT := 1

@export_category("Player Configuration")

@export var heavy_attack: ActionData

func _ready() -> void:

	is_player_controlled = true

	if stats == null:
		push_error("Player is missing CharacterStats!")

	super._ready()

	print("Player initialized: ", name)

func perform_action(action: ActionData, target: BaseCharacter = null) -> bool:

	if not super.perform_action(action, target):
		return false

	player_action_performed.emit(action.display_name)

	return true


func player_attack(target: BaseCharacter) -> bool:

	return perform_action(_action_in_slot(BASIC_SLOT), target)


func player_heavy_attack(target: BaseCharacter) -> bool:

	if heavy_attack == null:
		print("No heavy attack set up yet")
		return false

	return perform_action(heavy_attack, target)

func player_special_attack(target: BaseCharacter) -> bool:

	var special := _action_in_slot(SPECIAL_SLOT)

	if special and is_turn_active and current_ap < special.ap_cost:
		print("Not enough Action Points!")
		return false

	return perform_action(special, target)

# Items are consumable ActionData resources (e.g. potion.tres)
func player_use_item(item: ActionData, _target: BaseCharacter = null) -> bool:

	return perform_action(item)

func player_end_turn() -> void:

	if not is_turn_active:
		return

	end_turn()

	print(name, " ended their turn!")


func get_item_count(item_id: StringName) -> int:

	return RunState.item_count(item_id)


func consume_item(item_id: StringName) -> bool:

	return RunState.remove_item(item_id)

func _action_in_slot(slot: int) -> ActionData:

	if slot < actions.size():
		return actions[slot]

	return null
