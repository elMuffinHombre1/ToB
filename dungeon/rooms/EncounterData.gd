class_name EncounterData
extends Resource

# One fight: board size, walls, spawn points and enemies.
# Make one .tres per room or encounter type (small fight, elite, boss...).
# All positions are (column, row), counted from the top-left hex as (0, 0).

@export var display_name: String = "Encounter"

@export_category("Board")
@export var grid_width: int = 9
@export var grid_height: int = 7
@export var walls: Array[Vector2i] = [Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 4), Vector2i(4, 5)]

@export_category("Spawns")
@export var player_spawns: Array[Vector2i] = [Vector2i(1, 3)]
@export var enemy_spawns: Array[Vector2i] = [Vector2i(7, 2), Vector2i(7, 4)]
@export var enemies: Array[PackedScene] = []   # e.g. Goblin.tscn twice
