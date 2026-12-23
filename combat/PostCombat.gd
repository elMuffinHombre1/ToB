class_name PostCombat
extends Node

signal rewards_granted(gold: int, items: Dictionary)   # rewards screen listens to this

@export var turn_manager: TurnManager
@export_range(0, 100) var potion_drop_chance: int = 30
@export_file("*.tscn") var next_scene: String        # map / next room
@export_file("*.tscn") var game_over_scene: String   # main menu / game over


func _ready() -> void:
	turn_manager.battle_ended.connect(_on_battle_ended)


func _on_battle_ended(player_won: bool) -> void:
	if player_won:
		_grant_rewards()
	else:
		_death_reset()


func _grant_rewards() -> void:
	var gold := 0
	for unit in turn_manager.units:
		if not unit.is_player_controlled:
			gold += unit.stats.gold_reward
	RunState.gold += gold

	var items := {}
	if RNG.roll_percent(potion_drop_chance):
		RunState.add_item(&"potion")
		items[&"potion"] = 1

	rewards_granted.emit(gold, items)
	# The rewards screen calls continue_run() when the player clicks Continue


func continue_run() -> void:
	RunState.floor_number += 1
	if not next_scene.is_empty():   # left blank while testing
		get_tree().change_scene_to_file.call_deferred(next_scene)


func _death_reset() -> void:
	RunState.reset_run()   # wipes gold, items, floor; new seed
	if not game_over_scene.is_empty():   # left blank while testing
		get_tree().change_scene_to_file.call_deferred(game_over_scene)
