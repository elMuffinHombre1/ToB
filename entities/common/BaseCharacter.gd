class_name BaseCharacter
extends CharacterBody3D

signal health_changed(current_health: int, max_health: int)
signal ap_changed(current_ap: int, max_ap: int)
signal action_performed(user: BaseCharacter, action: ActionData, target: BaseCharacter, result: Dictionary)
signal damaged(amount: int, was_crit: bool)
signal attack_missed(attacker: BaseCharacter)
signal healed(amount: int)
signal character_died(character: BaseCharacter)
signal turn_ended(character: BaseCharacter)
signal status_effects_changed(effects: Dictionary)
signal moved(world_points: Array)   # one world position per hex walked, for animation
signal targeted_by(user: BaseCharacter, action: ActionData)   # emitted on the target before an action lands on it

@export var stats: CharacterStats
@export var is_player_controlled: bool = false
@export var actions: Array[ActionData] = []   # drag basic_attack, special_attack, potion here

var current_health: int
var current_ap: int

var is_alive: bool = true
var is_turn_active: bool = false
var has_acted_this_turn: bool = false   # one action per turn: an attack OR an item
var has_moved_this_turn: bool = false

var status_effects: Dictionary = {}

# Set by HexGrid.place_unit()
var grid: HexGrid = null
var cell: Vector2i = Vector2i.ZERO


# INITIALIZATION

func _ready() -> void:
	stats = stats.duplicate() if stats else CharacterStats.new()
	current_health = maxi(1, stats.max_health)
	current_ap = 0
	health_changed.emit(current_health, stats.max_health)
	ap_changed.emit(current_ap, stats.max_ap)


# HEALTH (amount is final damage; defence is handled in DamageCalculator)

func take_damage(amount: int, was_crit: bool = false) -> void:
	if not is_alive:
		return
	amount = maxi(0, amount)
	current_health = maxi(0, current_health - amount)
	damaged.emit(amount, was_crit)
	health_changed.emit(current_health, stats.max_health)
	if current_health <= 0:
		die()


func heal(amount: int) -> void:
	if not is_alive:
		return
	var before := current_health
	current_health = mini(stats.max_health, current_health + maxi(0, amount))
	healed.emit(current_health - before)
	health_changed.emit(current_health, stats.max_health)


# ACTION POINTS

func gain_ap(amount: int) -> void:
	current_ap = mini(stats.max_ap, current_ap + maxi(0, amount))
	ap_changed.emit(current_ap, stats.max_ap)


func spend_ap(cost: int) -> bool:
	if cost < 0 or current_ap < cost:
		return false
	current_ap -= cost
	ap_changed.emit(current_ap, stats.max_ap)
	return true


# MOVEMENT (one move per turn, separate from the action, up to speed / 2 rounded up)

func get_move_range() -> int:
	return ceili(stats.speed / 2.0)


func can_move() -> bool:
	return is_alive and is_turn_active and grid != null and not has_moved_this_turn


# { cell: steps } the UI uses this to highlight where you can walk
func get_reachable_cells() -> Dictionary:
	if grid == null:
		return {}
	return grid.get_reachable(cell, get_move_range())


func move_to(target_cell: Vector2i) -> bool:
	if not can_move() or target_cell == cell:
		return false
	if not get_reachable_cells().has(target_cell):
		return false

	var path := grid.find_path(cell, target_cell)
	if path.is_empty() or path.size() > get_move_range():
		return false

	grid.move_unit(self, path)
	has_moved_this_turn = true

	var points: Array = []
	for step in path:
		points.append(grid.cell_to_world(step))
	moved.emit(points)
	_end_turn_if_done()
	return true


# Moved and acted (an item; an attack already ends the turn): nothing left to do
func _end_turn_if_done() -> void:
	if is_turn_active and has_acted_this_turn and has_moved_this_turn:
		end_turn()


# Range and line of sight check for an attack on target
func is_in_range(action: ActionData, target: BaseCharacter) -> bool:
	if grid == null or target == null:
		return true   # no board (old tests): ignore range
	return grid.can_hit_from(cell, target.cell, action)


# INVENTORY HOOKS (enemies have none; Player overrides these)

func get_item_count(_item_id: StringName) -> int:
	return 0


func consume_item(_item_id: StringName) -> bool:
	return false


# ACTIONS

func can_use(action: ActionData) -> bool:
	if action == null or not is_alive or not is_turn_active:
		return false
	if current_ap < action.ap_cost:
		return false

	match action.kind:
		ActionData.Kind.ATTACK:
			return not has_acted_this_turn
		ActionData.Kind.CONSUMABLE:
			return not has_acted_this_turn and get_item_count(action.item_id) > 0
	return false


# The UI uses this to grey out or hide buttons (e.g. potion hidden at 0 potions)
func get_available_actions() -> Array[ActionData]:
	var available: Array[ActionData] = []
	for action in actions:
		if can_use(action):
			available.append(action)
	return available


func perform_action(action: ActionData, target: BaseCharacter = null) -> bool:
	if not can_use(action):
		return false

	match action.kind:
		ActionData.Kind.ATTACK:
			if target == null or not target.is_alive or target == self:
				return false
			if not is_in_range(action, target):
				return false
			_do_attack(action, target)
		ActionData.Kind.CONSUMABLE:
			_do_consumable(action)

	return true


func _do_attack(action: ActionData, target: BaseCharacter) -> void:
	spend_ap(action.ap_cost)
	has_acted_this_turn = true

	target.targeted_by.emit(self, action)   # the target turns to face us
	var result := DamageCalculator.resolve_attack(stats, target.stats, action)
	action_performed.emit(self, action, target, result)

	if result["hit"]:
		target.take_damage(result["damage"], result["crit"])
	else:
		target.attack_missed.emit(self)

	gain_ap(action.ap_gain)   # basic attack gives AP, hit or miss
	end_turn()                # attacking ends the turn


func _do_consumable(action: ActionData) -> void:
	if not consume_item(action.item_id):
		return
	spend_ap(action.ap_cost)
	has_acted_this_turn = true   # an item uses up the action: no attack this turn
	if action.heal_amount > 0:
		heal(action.heal_amount)
	action_performed.emit(self, action, self, {})
	# You can still move if you haven't; otherwise the turn is over
	_end_turn_if_done()


# STATUS EFFECTS (potency stacks, longer duration kept, tick at turn end)

func apply_status_effect(effect: String, duration: int, potency: int = 1) -> void:
	if not is_alive or duration <= 0:
		return
	if status_effects.has(effect):
		var data: Dictionary = status_effects[effect]
		data["potency"] += potency
		data["duration"] = maxi(data["duration"], duration)
	else:
		status_effects[effect] = { "duration": duration, "potency": potency }
	status_effects_changed.emit(status_effects.duplicate(true))


func remove_status_effect(effect: String) -> void:
	if status_effects.erase(effect):
		status_effects_changed.emit(status_effects.duplicate(true))


func clear_status_effects() -> void:
	status_effects.clear()
	status_effects_changed.emit(status_effects.duplicate(true))


func _tick_status_effects() -> void:
	for effect in status_effects.keys():
		var data: Dictionary = status_effects[effect]
		match effect:
			"poison":
				take_damage(data["potency"])
			"regeneration":
				heal(data["potency"])
		if not is_alive:
			return
		data["duration"] -= 1
		if data["duration"] <= 0:
			status_effects.erase(effect)
	status_effects_changed.emit(status_effects.duplicate(true))


# TURNS

func start_turn() -> bool:
	if not is_alive:
		return false
	is_turn_active = true
	has_acted_this_turn = false
	has_moved_this_turn = false
	gain_ap(stats.ap_per_turn)

	if status_effects.has("stun"):
		end_turn()
		return false
	return true


# Public: the End Turn button can call this too (e.g. after only using a potion)
func end_turn() -> void:
	if not is_turn_active:
		return
	is_turn_active = false
	_tick_status_effects()
	turn_ended.emit(self)


# DEATH

func die() -> void:
	if not is_alive:
		return
	var was_mid_turn := is_turn_active
	is_alive = false
	is_turn_active = false
	character_died.emit(self)
	if was_mid_turn:
		turn_ended.emit(self)
