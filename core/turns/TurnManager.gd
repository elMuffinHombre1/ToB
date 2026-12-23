class_name TurnManager
extends Node

signal round_started(round_number: int)
signal turn_started(unit: BaseCharacter)   # only fires if the unit can act
signal battle_ended(player_won: bool)

var units: Array[BaseCharacter] = []
var turn_queue: Array[BaseCharacter] = []
var current_unit: BaseCharacter = null
var round_number: int = 0
var battle_over: bool = false


func start_battle(participants: Array[BaseCharacter]) -> void:
	units.assign(participants)
	round_number = 0
	battle_over = false

	for unit in units:
		# DEFERRED so a turn ending inside start_turn() (stun) doesn't nest calls
		unit.turn_ended.connect(_on_turn_ended, CONNECT_DEFERRED)
		unit.character_died.connect(_on_character_died)

	_start_round()


func _start_round() -> void:
	round_number += 1

	turn_queue.clear()
	for unit in units:
		if unit.is_alive:
			turn_queue.append(unit)

	turn_queue.sort_custom(_compare_initiative)
	round_started.emit(round_number)
	_next_turn()


# Higher speed first. On a tie, the non-player goes first.
func _compare_initiative(a: BaseCharacter, b: BaseCharacter) -> bool:
	if a.stats.speed != b.stats.speed:
		return a.stats.speed > b.stats.speed
	return (not a.is_player_controlled) and b.is_player_controlled


func _next_turn() -> void:
	if battle_over:
		return

	if turn_queue.is_empty():
		_start_round()
		return

	current_unit = turn_queue.pop_front()

	if not current_unit.is_alive:
		_next_turn()
		return

	if current_unit.start_turn():
		turn_started.emit(current_unit)
	# If start_turn() returned false (stunned), it already ended the turn,
	# and _on_turn_ended will move things along.


func _on_turn_ended(unit: BaseCharacter) -> void:
	if unit != current_unit:
		return
	_check_battle_end()
	_next_turn()


func _on_character_died(unit: BaseCharacter) -> void:
	turn_queue.erase(unit)
	_check_battle_end()


func _check_battle_end() -> void:
	if battle_over:
		return

	var players_alive := false
	var enemies_alive := false
	for unit in units:
		if unit.is_alive:
			if unit.is_player_controlled:
				players_alive = true
			else:
				enemies_alive = true

	if not players_alive or not enemies_alive:
		battle_over = true
		battle_ended.emit(players_alive)
