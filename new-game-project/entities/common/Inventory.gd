
class_name Inventory
extends Resource


# ==================================================
# SIGNALS
# ==================================================

signal inventory_changed(items: Array[ItemData])
signal items_dropped(items: Array[ItemData])


# ==================================================
# INVENTORY ITEMS
# ==================================================

@export_category("Inventory Items")

@export var items: Array[ItemData] = []

@export var inventory_capacity: int = 20


# ==================================================
# ADD ITEM
# ==================================================

func add_item(item: ItemData) -> bool:

	if item == null:
		return false

	if items.size() >= inventory_capacity:
		print("Inventory is full!")
		return false

	items.append(item)

	inventory_changed.emit(items.duplicate())

	print("Added item: ", item.item_name)

	return true


# ==================================================
# REMOVE ITEM
# ==================================================

func remove_item(item: ItemData) -> bool:

	if item == null:
		return false

	if not items.has(item):
		return false

	items.erase(item)

	inventory_changed.emit(items.duplicate())

	print("Removed item: ", item.item_name)

	return true


# ==================================================
# CHECK IF ITEM EXISTS
# ==================================================

func has_item(item: ItemData) -> bool:

	if item == null:
		return false

	return items.has(item)


# ==================================================
# GET INVENTORY SIZE
# ==================================================

func get_inventory_size() -> int:

	return items.size()


# ==================================================
# GET INVENTORY CONTENTS
# ==================================================

func get_inventory() -> Array[ItemData]:

	return items.duplicate()


# ==================================================
# CHECK INVENTORY CAPACITY
# ==================================================

func is_full() -> bool:

	return items.size() >= inventory_capacity


func get_remaining_capacity() -> int:

	return maxi(0, inventory_capacity - items.size())


# ==================================================
# USE ITEM
# ==================================================

func use_item(
	item: ItemData,
	user: BaseCharacter,
	target: BaseCharacter = null
) -> bool:

	if item == null or user == null:
		return false

	if not has_item(item):
		return false

	if not item.is_consumable:
		return false

	if not user.is_alive() or not user.is_turn_active:
		return false

	var has_effect: bool = (
		item.health_restore > 0
		or item.action_points_restore > 0
		or item.damage > 0
		or item.poison_duration > 0
	)

	if not has_effect:
		return false

	# Validate offensive target.
	if item.damage > 0 or item.poison_duration > 0:

		if not user.is_valid_target(target):
			return false

	# Spend Action Points.
	if not user.use_action_points(item.action_point_cost):
		print("Not enough Action Points!")
		return false

	# Restore health.
	if item.health_restore > 0:
		user.heal(item.health_restore)

	# Restore Action Points.
	if item.action_points_restore > 0:
		user.restore_action_points(item.action_points_restore)

	# Deal damage.
	if item.damage > 0:
		target.take_damage(item.damage)

	# Apply poison.
	if item.poison_duration > 0 and target.is_alive():

		target.apply_status_effect(
			"poison",
			item.poison_duration,
			4
		)

	# Remove consumed item.
	remove_item(item)

	print("Used item: ", item.item_name)

	return true


# ==================================================
# DROP ALL ITEMS
# ==================================================

func drop_all_items() -> Array[ItemData]:

	var dropped_items: Array[ItemData] = items.duplicate()

	if dropped_items.is_empty():
		return []

	items.clear()

	inventory_changed.emit(items.duplicate())

	items_dropped.emit(dropped_items)

	print("Dropped ", dropped_items.size(), " items!")

	return dropped_items


# ==================================================
# CLEAR INVENTORY
# ==================================================

func clear_inventory() -> void:

	items.clear()

	inventory_changed.emit(items.duplicate())

	print("Inventory cleared!")
