
class_name ItemData
extends Resource


# ==================================================
# ITEM INFORMATION
# ==================================================

@export_category("Item Information")

@export var item_name: String = "New Item"
@export_multiline var description: String = ""

@export var icon: Texture2D


# ==================================================
# ITEM SETTINGS
# ==================================================

@export_category("Item Settings")

@export var is_consumable: bool = true

@export var action_point_cost: int = 0


# ==================================================
# ITEM EFFECTS
# ==================================================

@export_category("Item Effects")

@export var health_restore: int = 0

@export var action_points_restore: int = 0

@export var damage: int = 0

@export var poison_duration: int = 0
