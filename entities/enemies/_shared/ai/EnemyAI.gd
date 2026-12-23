class_name EnemyAI
extends Node

# Enemy turn: attack if a player is in range. If not, walk to a hex it can
# attack from (or as close as it can get), then attack if now in range.

@export var turn_manager: TurnManager
@export var think_delay: float = 1.0   # gives animations and the camera time to play


func _ready() -> void:
	turn_manager.turn_started.connect(_on_turn_started)


func _on_turn_started(unit: BaseCharacter) -> void:
	if unit.is_player_controlled:
		return

	await get_tree().create_timer(think_delay).timeout
	if turn_manager.battle_over or not unit.is_turn_active:
		return

	var basic := _find_basic_attack(unit)
	if basic == null:
		unit.end_turn()
		return

	var target := _attackable_target(unit, basic)
	if target == null and unit.can_move():
		_move_toward_players(unit, basic)
		await get_tree().create_timer(think_delay).timeout
		if turn_manager.battle_over or not unit.is_turn_active:
			return
		target = _attackable_target(unit, basic)

	if target != null:
		unit.perform_action(basic, target)   # ends the turn itself
	else:
		unit.end_turn()


func _players() -> Array:
	return turn_manager.units.filter(func(u): return u.is_alive and u.is_player_controlled)


func _attackable_target(unit: BaseCharacter, action: ActionData) -> BaseCharacter:
	for p in _players():
		if unit.is_in_range(action, p):
			return p
	return null


func _move_toward_players(unit: BaseCharacter, action: ActionData) -> void:
	var grid := unit.grid
	if grid == null:
		return
	var players := _players()
	var reachable: Dictionary = unit.get_reachable_cells()

	# 1. A hex we can reach this turn AND attack from. Pick the closest one.
	var best_cell := unit.cell
	var best_steps := 999
	for c in reachable:
		for p in players:
			if grid.can_hit_from(c, p.cell, action) and reachable[c] < best_steps:
				best_cell = c
				best_steps = reachable[c]
	if best_cell != unit.cell:
		unit.move_to(best_cell)
		return

	# 2. Otherwise walk along the shortest real path toward the nearest player.
	var field: Dictionary = grid.get_reachable(unit.cell, 999)
	var goal := unit.cell
	var goal_steps := 999
	for p in players:
		for n in grid.neighbours(p.cell):
			if field.has(n) and field[n] < goal_steps:
				goal = n
				goal_steps = field[n]
	if goal == unit.cell:
		return   # boxed in

	var path := grid.find_path(unit.cell, goal)
	if path.is_empty():
		return
	var steps := mini(unit.get_move_range(), path.size())
	unit.move_to(path[steps - 1])


# Basic attack = first attack that costs no AP
func _find_basic_attack(unit: BaseCharacter) -> ActionData:
	for action in unit.actions:
		if action.kind == ActionData.Kind.ATTACK and action.ap_cost == 0:
			return action
	return null
