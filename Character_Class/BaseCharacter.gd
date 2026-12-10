
class_name BaseCharacter
extends CharacterBody2D



# SIGNALS


signal health_changed(current_health: int, max_health: int)
signal mana_changed(current_mana: int, max_mana: int)
signal character_died(character: BaseCharacter)
signal turn_ended(character: BaseCharacter)
signal status_effects_changed(effects: Dictionary)



# CHARACTER STATS


@export_category("Character Stats")

@export var max_health: int = 100
@export var attack_power: int = 10
@export var defence: int = 2
@export var speed: int = 5



# MANA STATS


@export_category("Mana Stats")

@export var max_mana: int = 100
@export var mana_regen: int = 5



# CHARACTER VARIABLES


var current_health: int
var current_mana: int

var is_alive: bool = true
var is_turn_active: bool = false

var status_effects: Dictionary = {}



# INITIALIZATION


func ready() -> void:

	max_health = maxi(1, max_health)
	max_mana = maxi(0, max_mana)

	current_health = max_health
	current_mana = max_mana

	health_changed.emit(current_health, max_health)
	mana_changed.emit(current_mana, max_mana)



# HEALTH SYSTEM


func take_damage(amount: int, ignore_defence: bool = false) -> void:

	if not is_alive:
		return

	var damage: int

	if ignore_defence:
		damage = maxi(0, amount)
	else:
		damage = maxi(1, amount - defence)

	current_health = maxi(0, current_health - damage)

	health_changed.emit(current_health, max_health)

	if current_health <= 0:
		die()


func heal(amount: int) -> void:

	if not is_alive:
		return

	current_health = mini(max_health, current_health + maxi(0, amount))

	health_changed.emit(current_health, max_health)



# MANA SYSTEM


func use_mana(amount: int) -> bool:

	if not is_alive:
		return false

	if amount < 0 or current_mana < amount:
		return false

	current_mana -= amount

	mana_changed.emit(current_mana, max_mana)

	return true


func restore_mana(amount: int) -> void:

	if not is_alive:
		return

	current_mana = mini(max_mana, current_mana + maxi(0, amount))

	mana_changed.emit(current_mana, max_mana)


func regenerate_mana() -> void:

	restore_mana(mana_regen)



# COMBAT SYSTEM


func attack(target: BaseCharacter) -> void:

	if not is_alive or not is_turn_active:
		return

	if target == null or not target.is_alive:
		return

	target.take_damage(attack_power)

	end_turn()



# STATUS EFFECT SYSTEM


func apply_status_effect(
	effect: String,
	duration: int,
	potency: int = 1
) -> void:

	if not is_alive or duration <= 0:
		return

	# Store the status effect

	status_effects[effect] = {
		"duration": duration,
		"potency": potency
	}

	status_effects_changed.emit(status_effects.duplicate(true))



# REMOVE STATUS EFFECT


func remove_status_effect(effect: String) -> void:

	if not status_effects.has(effect):
		return

	status_effects.erase(effect)

	status_effects_changed.emit(status_effects.duplicate(true))



# CLEAR ALL STATUS EFFECTS


func clear_status_effects() -> void:

	status_effects.clear()

	status_effects_changed.emit(status_effects.duplicate(true))



# PROCESS STATUS EFFECTS


func process_status_effects() -> bool:

	var stunned: bool = false

	# Duplicate keys so effects can safely be removed

	var effects = status_effects.keys()

	for effect in effects:

		if not status_effects.has(effect):
			continue

		var data: Dictionary = status_effects[effect]

		match effect:

			"poison":

				take_damage(data["potency"], true)

			"regeneration":

				heal(data["potency"])

			"stun":

				stunned = true

		# Stop processing if character dies

		if not is_alive:
			return false

		# Reduce remaining duration

		data["duration"] -= 1

		if data["duration"] <= 0:

			status_effects.erase(effect)

		else:

			status_effects[effect] = data

	status_effects_changed.emit(status_effects.duplicate(true))

	return not stunned



# TURN SYSTEM


func start_turn() -> void:

	if not is_alive:
		return

	is_turn_active = true

	# Regenerate mana

	regenerate_mana()

	# Process status effects

	var can_act = process_status_effects()

	if not is_alive:
		return

	# Stunned characters lose their turn

	if not can_act:

		end_turn()


func end_turn() -> void:

	if not is_turn_active:
		return

	is_turn_active = false

	turn_ended.emit(self)



# DEATH SYSTEM


func die() -> void:

	if not is_alive:
		return

	is_alive = false
	is_turn_active = false

	character_died.emit(self)
