class_name CharacterStats
extends Resource

@export_category("Health")
@export var max_health: int = 100

@export_category("Offence")
@export var attack: int = 10                     # raw physical attack
@export var magic_attack: int = 10               # raw magic attack
@export_range(0, 100) var accuracy: int = 0      # bonus hit %, added to the action's accuracy
@export_range(0, 100) var crit_chance: int = 10  # % chance for 2x damage

@export_category("Defence")
@export_range(0, 75) var defence: int = 10        # % physical damage reduction
@export_range(0, 75) var magic_defence: int = 10  # % magic damage reduction
@export_range(0, 100) var evasion: int = 5        # % taken off the attacker's hit chance

@export_category("Turn")
@export var speed: int = 5   # turn order, and move range = speed / 2 rounded up (5 -> 3 hexes)

@export_category("Action Points")
@export var max_ap: int = 5
@export var ap_per_turn: int = 1   # set to 1 or 2 per character

@export_category("Rewards (enemies only)")
@export var gold_reward: int = 0
