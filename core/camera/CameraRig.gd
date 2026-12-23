class_name CameraRig
extends Node3D

# Expedition 33 style battle camera that always stays behind the player.
# Every change of shot is an eased glide (no snapping), and the camera keeps to
# the same shoulder so shots never flip sides.
#
#   BEHIND    default: low over the player's shoulder, turned to face a target
#             (the nearest enemy, the focused target, or the enemy whose turn it is)
#   PLAN      the same shot lifted a little higher and further back, used while
#             picking a hex to move to
#   ATTACK    push-in behind the player when they attack
#   OVERVIEW  zoomed-out board view, only while Space is held (or if the player is gone)
#
# Attack shots hold for `hold_time`; shots asked for during the hold wait their turn.
# Hold Space to peek at the overview. Mouse wheel zooms and Q / E rotate the overview.
# Needs a Camera3D child called "Camera3D".

enum Shot { OVERVIEW, BEHIND, PLAN, ATTACK }

@export var blend_time: float = 0.9        # seconds to glide between shots
@export var follow_smoothing: float = 6.0   # how tightly a finished shot tracks moving characters
@export var hold_time: float = 1.4          # how long attack shots stay on screen

@export_group("Overview")
@export var overview_pitch_deg: float = 55.0
@export var zoom_min: float = 6.0
@export var zoom_max: float = 26.0

@export_group("Behind (default shot)")
@export var behind_back: float = 3.4
@export var behind_up: float = 2.0
@export var behind_side: float = 1.7
@export var frame_shift: float = 0.7   # aims a little to the side so the action sits left of the menu

@export_group("Attack push-in")
@export var attack_back: float = 2.5
@export var attack_up: float = 1.6
@export var attack_side: float = 1.3

@export_group("Plan (picking a hex to move to)")
@export var plan_back: float = 5.0
@export var plan_up: float = 3.6
@export var plan_side: float = 1.4

@onready var camera: Camera3D = $Camera3D

var focus: Vector3 = Vector3.ZERO
var distance: float = 14.0
var yaw_deg: float = 0.0

var _shot: Shot = Shot.OVERVIEW
var _subject: Node3D = null    # who the shot is about
var _target: Node3D = null     # who they're looking at (can be null)
var _from: Transform3D
var _start: float = -100.0
var _locked_until: float = 0.0
var _pending: Array = []       # [shot, subject, target] waiting for a hold to end
var _side: float = 1.0         # which shoulder (+1 right, -1 left)
var _peeking: bool = false


# PUBLIC

func frame_board(grid: HexGrid) -> void:
	focus = grid.get_center()
	distance = clampf(grid.get_radius() * 2.1, zoom_min, zoom_max)
	camera.global_transform = _overview_transform()
	_from = camera.global_transform


func show_overview() -> void:
	_request(Shot.OVERVIEW, null, null)


func show_behind(subject: Node3D, target: Node3D) -> void:
	_request(Shot.BEHIND, subject, target)


# Lifted behind shot for choosing where to move
func show_plan(subject: Node3D, target: Node3D) -> void:
	_request(Shot.PLAN, subject, target)


func show_attack(attacker: Node3D, target: Node3D) -> void:
	_set_shot(Shot.ATTACK, attacker, target, true)



func is_holding() -> bool:
	return _now() < _locked_until


# SHOT SWITCHING

func _request(shot: Shot, subject: Node3D, target: Node3D) -> void:
	if is_holding():
		_pending = [shot, subject, target]
	else:
		_set_shot(shot, subject, target, false)


func _set_shot(shot: Shot, subject: Node3D, target: Node3D, lock: bool) -> void:
	if shot == _shot and subject == _subject and target == _target and not lock:
		return
	_from = camera.global_transform
	_start = _now()
	_show_label(_subject, true)
	_shot = shot
	_subject = subject
	if shot != Shot.OVERVIEW:
		_show_label(_subject, false)   # the one we're behind doesn't need a floating name
	_target = target
	_pending = []
	if lock:
		_locked_until = _now() + hold_time
	_pick_shoulder()


# Use whichever shoulder is closer to where the camera already is,
# so consecutive shots stay on the same side of the action
func _pick_shoulder() -> void:
	if _shot == Shot.OVERVIEW or not is_instance_valid(_subject):
		return
	var here := camera.global_position
	_side = 1.0
	var right_pos := _desired().origin
	_side = -1.0
	var left_pos := _desired().origin
	_side = 1.0 if here.distance_to(right_pos) <= here.distance_to(left_pos) else -1.0


# Hides or restores a character's floating HP label (never brings back a dead one's)
func _show_label(unit: Node3D, show: bool) -> void:
	if not is_instance_valid(unit) or not unit.has_node("Visual/HPLabel"):
		return
	unit.get_node("Visual/HPLabel").visible = show and unit.get("is_alive") == true


func _process(delta: float) -> void:
	if not _pending.is_empty() and not is_holding():
		var p := _pending
		_set_shot(p[0], p[1], p[2], false)

	var peek := Input.is_key_pressed(KEY_SPACE)
	if peek != _peeking:
		_peeking = peek
		_from = camera.global_transform
		_start = _now()

	var desired := _overview_transform() if _peeking else _desired()
	var w := clampf((_now() - _start) / blend_time, 0.0, 1.0)
	if w < 1.0:
		w = w * w * (3.0 - 2.0 * w)   # ease in and out
		camera.global_transform = _from.interpolate_with(desired, w)
	else:
		var t := 1.0 - exp(-follow_smoothing * delta)
		camera.global_transform = camera.global_transform.interpolate_with(desired, t)


# WHERE EACH SHOT PUTS THE CAMERA

func _desired() -> Transform3D:
	if _shot != Shot.OVERVIEW and not is_instance_valid(_subject):
		return _overview_transform()
	match _shot:
		Shot.BEHIND:
			return _behind_transform(behind_back, behind_up, behind_side, 0.55)
		Shot.PLAN:
			return _behind_transform(plan_back, plan_up, plan_side, 0.3)
		Shot.ATTACK:
			return _behind_transform(attack_back, attack_up, attack_side, 0.5)
	return _overview_transform()


func _look_point() -> Vector3:
	if is_instance_valid(_target):
		return _target.global_position
	return _subject.global_position - _subject.global_basis.z * 4.0


func _behind_transform(back: float, up: float, side: float, bias: float) -> Transform3D:
	var from := _subject.global_position
	var look := _look_point()
	var dir := look - from
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = -_subject.global_basis.z
	dir = dir.normalized()
	var right := dir.cross(Vector3.UP).normalized()
	var pos := from - dir * back + Vector3.UP * up + right * side * _side
	var aim := from.lerp(look, bias) + Vector3.UP * 0.9 + right * frame_shift * _side
	return Transform3D(Basis(), pos).looking_at(aim, Vector3.UP)


func _overview_transform() -> Transform3D:
	var pitch := deg_to_rad(overview_pitch_deg)
	var yaw := deg_to_rad(yaw_deg)
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	return Transform3D(Basis(), focus + offset).looking_at(focus, Vector3.UP)


# INPUT (overview only)

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		if key.keycode == KEY_Q:
			yaw_deg -= 60.0
		elif key.keycode == KEY_E:
			yaw_deg += 60.0

	var wheel := event as InputEventMouseButton
	if wheel and wheel.pressed:
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance - 1.0, zoom_min, zoom_max)
		elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance + 1.0, zoom_min, zoom_max)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
