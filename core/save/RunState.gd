extends Node

signal run_reset

const STARTING_GOLD: int = 0
const STARTING_INVENTORY: Dictionary = { &"potion": 2 }

var gold: int = 0
var inventory: Dictionary = {}   # { item_id: count }
var floor_number: int = 1


func _ready() -> void:
	reset_run()


func reset_run() -> void:
	gold = STARTING_GOLD
	inventory = STARTING_INVENTORY.duplicate()
	floor_number = 1
	RNG.randomize_seed()
	run_reset.emit()


func item_count(item_id: StringName) -> int:
	return inventory.get(item_id, 0)


func add_item(item_id: StringName, amount: int = 1) -> void:
	inventory[item_id] = item_count(item_id) + amount


func remove_item(item_id: StringName) -> bool:
	if item_count(item_id) <= 0:
		return false
	inventory[item_id] -= 1
	if inventory[item_id] <= 0:
		inventory.erase(item_id)
	return true
