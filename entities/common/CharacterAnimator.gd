extends Node3D

# Visuals for one character. Attach to the "Visual" Node3D inside BaseCharacter.tscn.
# Works with the placeholder capsule now. When a real model is added under this node,
# its AnimationPlayer is found automatically and animations play by name
# (idle, walk, attack, special, use_item, hurt, dodge, die). Missing ones are skipped.

@export var tint: Color = Color(0.8, 0.8, 0.8)   # colour of the placeholder body
@export var step_time: float = 0.22               # seconds per hex when walking

@onready var character: BaseCharacter = get_parent()
@onready var label: Label3D = get_node_or_null("HPLabel")

var anim_player: AnimationPlayer = null


func _ready() -> void:
	anim_player = _find_animation_player(self)

	var body := get_node_or_null("Body") as MeshInstance3D
	if body:
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		body.material_override = m

	character.health_changed.connect(_on_health_changed)
	character.action_performed.connect(_on_action_performed)
	character.damaged.connect(_on_damaged)
	character.attack_missed.connect(_on_missed)
	character.character_died.connect(_on_died)
	character.moved.connect(_on_moved)
	character.targeted_by.connect(_on_targeted)
	_play(&"idle")


func _on_health_changed(hp: int, max_hp: int) -> void:
	if label:
		label.text = "%s  %d/%d" % [character.name, hp, max_hp]


# Walk hex by hex, turning to face each step
func _on_moved(world_points: Array) -> void:
	_play(&"walk")
	var tween := character.create_tween()
	for point in world_points:
		tween.tween_callback(face.bind(point))
		tween.tween_property(character, "global_position", point, step_time)
	tween.tween_callback(_play.bind(&"idle"))


# Someone is acting on us: turn to face them
func _on_targeted(user: BaseCharacter, _action: ActionData) -> void:
	if user != character:
		face(user.global_position)


# Turn to face an attack target, play the animation, and lunge (placeholder feedback)
func _on_action_performed(_user: BaseCharacter, action: ActionData, target: BaseCharacter, _result: Dictionary) -> void:
	_play(action.animation)
	if target and target != character:
		face(target.global_position)
		var tween := create_tween()
		tween.tween_property(self, "position", Vector3(0, 0, -0.45), 0.12)
		tween.tween_property(self, "position", Vector3.ZERO, 0.2)


func _on_damaged(_amount: int, was_crit: bool) -> void:
	_play(&"hurt")
	var punch := 1.3 if was_crit else 1.15
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * punch, 0.08)
	tween.tween_property(self, "scale", Vector3.ONE, 0.15)


func _on_missed(_attacker: BaseCharacter) -> void:
	_play(&"dodge")
	var tween := create_tween()
	tween.tween_property(self, "position", Vector3(0.35, 0, 0), 0.1)
	tween.tween_property(self, "position", Vector3.ZERO, 0.2)


func _on_died(_c: BaseCharacter) -> void:
	_play(&"die")
	if label:
		label.visible = false
	if anim_player == null:   # placeholder: fall over
		create_tween().tween_property(self, "rotation:x", -PI / 2.0, 0.4)


# Rotate the whole character to look at a point on the floor (models face -Z)
func face(point: Vector3) -> void:
	var flat := Vector3(point.x, character.global_position.y, point.z)
	if character.global_position.distance_to(flat) > 0.01:
		character.look_at(flat, Vector3.UP)


func _play(anim: StringName) -> void:
	if anim_player and anim_player.has_animation(anim):
		anim_player.play(anim)


func _find_animation_player(node: Node) -> AnimationPlayer:
	for child in node.get_children():
		if child is AnimationPlayer:
			return child
		var found := _find_animation_player(child)
		if found:
			return found
	return null
