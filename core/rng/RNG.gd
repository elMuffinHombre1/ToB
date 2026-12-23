extends Node

var _rng := RandomNumberGenerator.new()

func randomize_seed() -> int:
	_rng.randomize()
	return _rng.seed

func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value

# Returns true chance% of the time (chance 0–100)
func roll_percent(chance: int) -> bool:
	return _rng.randi_range(1, 100) <= chance

func pick(items: Array) -> Variant:
	if items.is_empty():
		return null
	return items[_rng.randi_range(0, items.size() - 1)]
