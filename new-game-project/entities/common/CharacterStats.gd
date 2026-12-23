class_name CharacterStats
extends Resource


# ==================================================
# CHARACTER INFORMATION
# ==================================================

@export_category("Character Information")

@export var character_name: String = "Character"


# ==================================================
# HEALTH STATS
# ==================================================

@export_category("Health Stats")

@export var max_health: int = 100


# ==================================================
# COMBAT STATS
# ==================================================

@export_category("Combat Stats")

@export var attack_power: int = 10
@export var defence: int = 2
@export var speed: int = 5


# ==================================================
# ACTION POINT STATS
# ==================================================

@export_category("Action Point Stats")

@export var max_action_points: int = 100


# ==================================================
# ACTION POINT COSTS
# ==================================================

@export_category("Action Point Costs")

@export var basic_attack_cost: int = 25
@export var heavy_attack_cost: int = 40
@export var movement_cost: int = 10


# ==================================================
# GET CHARACTER INFORMATION
# ==================================================

func get_character_name() -> String:

	return character_name


# ==================================================
# GET HEALTH STATS
# ==================================================

func get_max_health() -> int:

	return maxi(1, max_health)


# ==================================================
# GET COMBAT STATS
# ==================================================

func get_attack_power() -> int:

	return maxi(0, attack_power)


func get_defence() -> int:

	return maxi(0, defence)


func get_speed() -> int:

	return maxi(0, speed)


# ==================================================
# GET ACTION POINT STATS
# ==================================================

func get_max_action_points() -> int:

	return maxi(0, max_action_points)


# ==================================================
# GET ACTION POINT COSTS
# ==================================================

func get_basic_attack_cost() -> int:

	return maxi(0, basic_attack_cost)


func get_heavy_attack_cost() -> int:

	return maxi(0, heavy_attack_cost)


func get_movement_cost() -> int:

	return maxi(0, movement_cost)


# ==================================================
# GET ALL CHARACTER STATS
# ==================================================

func get_all_stats() -> Dictionary:

	return {
		"character_name": get_character_name(),
		"max_health": get_max_health(),
		"attack_power": get_attack_power(),
		"defence": get_defence(),
		"speed": get_speed(),
		"max_action_points": get_max_action_points(),
		"basic_attack_cost": get_basic_attack_cost(),
		"heavy_attack_cost": get_heavy_attack_cost(),
		"movement_cost": get_movement_cost()
	}


# ==================================================
# CREATE RESOURCE COPY
# ==================================================

func create_copy() -> CharacterStats:

	return duplicate(true) as CharacterStats
