class_name Player
extends BaseCharacter


# ==================================================
# SIGNALS
# ==================================================

signal player_action_performed(action_name: String)


# ==================================================
# PLAYER CONFIGURATION
# ==================================================

@export_category("Player Configuration")

@export var special_attack_cost: int = 50
@export var special_attack_multiplier: int = 3


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:

	super._ready()

	if character_stats == null:
		push_error("Player is missing CharacterStats!")
		return

	print("Player initialized: ", character_name)


# ==================================================
# PLAYER BASIC ATTACK
# ==================================================

func player_attack(target: BaseCharacter) -> bool:

	if not is_turn_active:
		return false

	if not basic_attack(target):
		return false

	player_action_performed.emit("Basic Attack")

	return true


# ==================================================
# PLAYER HEAVY ATTACK
# ==================================================

func player_heavy_attack(target: BaseCharacter) -> bool:

	if not is_turn_active:
		return false

	if not heavy_attack(target):
		return false

	player_action_performed.emit("Heavy Attack")

	return true


# ==================================================
# PLAYER SPECIAL ATTACK
# ==================================================

func player_special_attack(target: BaseCharacter) -> bool:

	if not is_turn_active:
		return false

	if not is_valid_target(target):
		return false

	if not use_action_points(special_attack_cost):
		print("Not enough Action Points!")
		return false

	var damage: int = calculate_damage(
		attack_power * special_attack_multiplier,
		target
	)

	target.take_damage(damage, true)

	print(character_name, " used Special Attack!")

	player_action_performed.emit("Special Attack")

	return true


# ==================================================
# PLAYER USE ITEM
# ==================================================

func player_use_item(
	item: ItemData,
	target: BaseCharacter = null
) -> bool:

	if not use_consumable(item, target):
		return false

	player_action_performed.emit("Use Item")

	return true


# ==================================================
# PLAYER END TURN
# ==================================================

func player_end_turn() -> void:

	if not is_turn_active:
		return

	end_turn()

	print(character_name, " ended their turn!")
