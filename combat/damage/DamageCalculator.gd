class_name DamageCalculator
extends RefCounted

const MIN_HIT_CHANCE: int = 5
const MAX_HIT_CHANCE: int = 95
const MAX_DEFENCE: int = 75
const CRIT_MULTIPLIER: int = 2


# Returns { "hit": bool, "crit": bool, "damage": int }
static func resolve_attack(attacker: CharacterStats, target: CharacterStats, action: ActionData) -> Dictionary:
	var result := { "hit": false, "crit": false, "damage": 0 }

	# 1. Hit or miss
	var hit_chance := clampi(action.accuracy + attacker.accuracy - target.evasion, MIN_HIT_CHANCE, MAX_HIT_CHANCE)
	if not RNG.roll_percent(hit_chance):
		return result
	result["hit"] = true

	# 2. Raw damage vs matching defence
	var raw: int
	var reduction: int
	if action.damage_type == ActionData.DamageType.PHYSICAL:
		raw = attacker.attack + action.flat_damage
		reduction = target.defence
	else:
		raw = attacker.magic_attack + action.flat_damage
		reduction = target.magic_defence

	reduction = clampi(reduction, 0, MAX_DEFENCE)
	var damage: float = raw * (100 - reduction) / 100.0

	# 3. Crit
	if RNG.roll_percent(attacker.crit_chance):
		result["crit"] = true
		damage *= CRIT_MULTIPLIER

	result["damage"] = maxi(1, roundi(damage))
	return result
