class_name ActionData
extends Resource

enum Kind { ATTACK, CONSUMABLE }
enum DamageType { PHYSICAL, MAGIC }

@export var display_name: String = "Action"
@export var kind: Kind = Kind.ATTACK
@export var ap_cost: int = 0
@export var animation: StringName = &"attack"

@export_group("Attack")
@export var damage_type: DamageType = DamageType.PHYSICAL
@export var flat_damage: int = 0
@export_range(0, 100) var accuracy: int = 90
@export var ap_gain: int = 0   # AP gained by using this (basic attack = 1)

@export_group("Range")
@export var min_range: int = 1                       # in hexes; 1 = adjacent
@export var max_range: int = 1
@export var requires_line_of_sight: bool = true      # false = can hit over walls

@export_group("Consumable")
@export var item_id: StringName = &""
@export var heal_amount: int = 0
