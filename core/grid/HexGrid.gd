class_name HexGrid
extends Node3D

# Flat-top hex board laid on the floor (X/Z plane). The RULES are still a 2D grid:
# cells use AXIAL coordinates Vector2i(q, r). Only drawing and clicking are 3D.
# Look: a solid flat board underneath, the hexes drawn over it as thin see-through
# tiles with outlines, and walls as raised hex pillars.
# Encounters are written in (column, row) and converted with offset_to_axial().

signal cell_clicked(cell: Vector2i)
signal cell_hovered(cell: Vector2i, on_board: bool)   # fires when the mouse moves onto a different hex

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

@export var hex_size: float = 1.0          # centre to corner, in metres
@export var tile_gap: float = 0.06         # space between a hex and its outline
@export var wall_height: float = 0.9
@export var wall_color: Color = Color(0.24, 0.23, 0.27)

@export_group("Board")
@export var board_color: Color = Color(0.30, 0.27, 0.24)   # the flat slab under the hexes
@export var board_margin: float = 0.8                      # how far the slab reaches past the outer hexes
@export var board_thickness: float = 0.3

@export_group("Hex overlay")
@export var floor_color: Color = Color(0.85, 0.82, 0.74)   # tint of each hex drawn on the board
@export var floor_alpha: float = 0.12                      # 0 = invisible, 1 = solid
@export var line_color: Color = Color(0.92, 0.89, 0.80, 0.55)

var cells: Dictionary = {}       # { Vector2i: true }  every hex on the board
var walls: Dictionary = {}       # { Vector2i: true }  block movement and line of sight
var occupants: Dictionary = {}   # { Vector2i: BaseCharacter }
var highlights: Dictionary = {}  # { Vector2i: Color }  alpha = how strongly to tint

var _tiles: Dictionary = {}      # { Vector2i: MeshInstance3D }
var _materials: Dictionary = {}  # { Color: StandardMaterial3D }  cache
var _floor_mesh: CylinderMesh
var _wall_mesh: CylinderMesh
var _decor: Array[Node3D] = []   # board slab and outline mesh, rebuilt with the board
var _hovered: Variant = null     # last hex under the mouse, or null when off the board

const OVERLAY_HEIGHT := 0.01     # hexes sit this thin on top of the board
const LINE_LIFT := 0.015         # outlines just above the hexes


# BUILDING THE BOARD

func build(width: int, height: int, wall_offsets: Array[Vector2i]) -> void:
	for tile in _tiles.values():
		tile.queue_free()
	for node in _decor:
		node.queue_free()
	_tiles.clear()
	_decor.clear()
	cells.clear()
	walls.clear()
	occupants.clear()
	highlights.clear()

	for col in width:
		for row in height:
			cells[offset_to_axial(Vector2i(col, row))] = true

	for w in wall_offsets:
		var c := offset_to_axial(w)
		if cells.has(c):
			walls[c] = true

	_floor_mesh = _make_hex_mesh(OVERLAY_HEIGHT)
	_wall_mesh = _make_hex_mesh(wall_height)

	_build_board_slab()
	_build_outlines()

	for cell in cells:
		var tile := MeshInstance3D.new()
		var is_wall: bool = walls.has(cell)
		var h := wall_height if is_wall else OVERLAY_HEIGHT
		tile.mesh = _wall_mesh if is_wall else _floor_mesh
		tile.position = _cell_to_local(cell) + Vector3(0, h / 2.0, 0)
		tile.rotation.y = PI / 2.0   # CylinderMesh corners start on +Z; turn so a corner points +X (flat-top)
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if not is_wall else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(tile)
		_tiles[cell] = tile

	_refresh_tiles()


# One flat slab under the whole grid; its top is the floor everyone stands on (y = 0)
func _build_board_slab() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for cell in cells:
		var p := _cell_to_local(cell)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	var pad := hex_size + board_margin
	var box := BoxMesh.new()
	box.size = Vector3(hi.x - lo.x + pad * 2.0, board_thickness, hi.y - lo.y + pad * 2.0)
	var slab := MeshInstance3D.new()
	slab.mesh = box
	slab.position = Vector3((lo.x + hi.x) / 2.0, -board_thickness / 2.0, (lo.y + hi.y) / 2.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = board_color
	m.roughness = 0.95
	slab.material_override = m
	add_child(slab)
	_decor.append(slab)


# Thin outline around every floor hex, all in one mesh
func _build_outlines() -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var r := hex_size - tile_gap * 0.5
	for cell in cells:
		if walls.has(cell):
			continue
		var c := _cell_to_local(cell)
		for i in 6:
			var a := deg_to_rad(60.0 * i)
			var b := deg_to_rad(60.0 * (i + 1))
			mesh.surface_add_vertex(c + Vector3(cos(a) * r, LINE_LIFT, sin(a) * r))
			mesh.surface_add_vertex(c + Vector3(cos(b) * r, LINE_LIFT, sin(b) * r))
	mesh.surface_end()
	var lines := MeshInstance3D.new()
	lines.mesh = mesh
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = line_color
	lines.material_override = m
	add_child(lines)
	_decor.append(lines)


# A 6-sided cylinder is a hex prism
func _make_hex_mesh(h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.radial_segments = 6
	m.rings = 1
	m.height = h
	m.top_radius = hex_size - tile_gap
	m.bottom_radius = hex_size - tile_gap
	return m


# (column, row) on a rectangular flat-top board -> axial (q, r)
func offset_to_axial(offset: Vector2i) -> Vector2i:
	var q := offset.x
	var r := offset.y - (offset.x - (offset.x & 1)) / 2
	return Vector2i(q, r)


# COORDINATE MATHS

func _cell_to_local(cell: Vector2i) -> Vector3:
	var x := hex_size * 1.5 * cell.x
	var z := hex_size * sqrt(3.0) * (cell.y + cell.x / 2.0)
	return Vector3(x, 0.0, z)


# World position of a hex on the board surface (where a character stands)
func cell_to_world(cell: Vector2i) -> Vector3:
	return to_global(_cell_to_local(cell))


# Takes a LOCAL position on the floor plane (x, z)
func local_to_cell(p: Vector2) -> Vector2i:
	var q := (2.0 / 3.0 * p.x) / hex_size
	var r := (-1.0 / 3.0 * p.x + sqrt(3.0) / 3.0 * p.y) / hex_size
	return _axial_round(q, r)


func _axial_round(q: float, r: float) -> Vector2i:
	var s := -q - r
	var rq := roundf(q)
	var rr := roundf(r)
	var rs := roundf(s)
	var dq := absf(rq - q)
	var dr := absf(rr - r)
	var ds := absf(rs - s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(int(rq), int(rr))


func distance(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return (absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2


func neighbours(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dir in DIRECTIONS:
		var n := cell + dir
		if cells.has(n):
			result.append(n)
	return result


# Centre of the board and roughly how big it is, for the camera
func get_center() -> Vector3:
	if cells.is_empty():
		return global_position
	var sum := Vector3.ZERO
	for cell in cells:
		sum += cell_to_world(cell)
	return sum / cells.size()


func get_radius() -> float:
	var c := get_center()
	var r := 0.0
	for cell in cells:
		r = maxf(r, c.distance_to(cell_to_world(cell)))
	return r + hex_size


# QUERIES

func is_walkable(cell: Vector2i) -> bool:
	return cells.has(cell) and not walls.has(cell) and not occupants.has(cell)


func get_unit_at(cell: Vector2i) -> BaseCharacter:
	return occupants.get(cell, null)


# Every cell reachable within max_steps, as { cell: steps }. Units and walls block.
func get_reachable(start: Vector2i, max_steps: int) -> Dictionary:
	var steps := { start: 0 }
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		if steps[current] >= max_steps:
			continue
		for n in neighbours(current):
			if steps.has(n) or not is_walkable(n):
				continue
			steps[n] = steps[current] + 1
			frontier.append(n)
	return steps


# Shortest path, NOT including start. Empty if there is no path.
func find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if start == goal or not is_walkable(goal):
		return path

	var came_from := { start: start }
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		if current == goal:
			break
		for n in neighbours(current):
			if came_from.has(n) or not is_walkable(n):
				continue
			came_from[n] = current
			frontier.append(n)

	if not came_from.has(goal):
		return path

	var step := goal
	while step != start:
		path.push_front(step)
		step = came_from[step]
	return path


# Walls block line of sight. Units do not (yet).
func has_line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var n := distance(a, b)
	if n <= 1:
		return true
	var nudge := Vector2(1e-6, 2e-6)   # stops the line running exactly along hex edges
	var pa := Vector2(a) + nudge
	var pb := Vector2(b) + nudge
	for i in range(1, n):
		var p := pa.lerp(pb, float(i) / n)
		if walls.has(_axial_round(p.x, p.y)):
			return false
	return true


# Could an action hit `to` if the user stood on `from`? (range + line of sight)
func can_hit_from(from: Vector2i, to: Vector2i, action: ActionData) -> bool:
	var d := distance(from, to)
	if d < action.min_range or d > action.max_range:
		return false
	if action.requires_line_of_sight and not has_line_of_sight(from, to):
		return false
	return true


# UNITS

func place_unit(unit: BaseCharacter, cell: Vector2i) -> bool:
	if not is_walkable(cell):
		push_error("Can't place %s on %s" % [unit.name, cell])
		return false
	occupants[cell] = unit
	unit.cell = cell
	unit.grid = self
	unit.global_position = cell_to_world(cell)
	if not unit.character_died.is_connected(_on_unit_died):
		unit.character_died.connect(_on_unit_died)
	return true


# Updates the board only. BaseCharacter.move_to() handles the rules and the signal.
func move_unit(unit: BaseCharacter, path: Array[Vector2i]) -> void:
	if path.is_empty():
		return
	occupants.erase(unit.cell)
	unit.cell = path.back()
	occupants[unit.cell] = unit


func _on_unit_died(unit: BaseCharacter) -> void:
	if occupants.get(unit.cell) == unit:
		occupants.erase(unit.cell)


# DRAWING

func set_highlights(new_highlights: Dictionary) -> void:
	highlights = new_highlights
	_refresh_tiles()


# Walls: solid, tinted toward a highlight. Floor hexes: see-through overlay, and a
# highlight replaces the faint default tint with its own colour and alpha.
func _refresh_tiles() -> void:
	for cell in _tiles:
		var color: Color
		if walls.has(cell):
			color = wall_color
			if highlights.has(cell):
				var h: Color = highlights[cell]
				color = wall_color.lerp(Color(h.r, h.g, h.b), h.a)
		elif highlights.has(cell):
			color = highlights[cell]
		else:
			color = Color(floor_color.r, floor_color.g, floor_color.b, floor_alpha)
		_tiles[cell].material_override = _material_for(color)


func _material_for(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[color] = m
	return _materials[color]


# MOUSE: cast a ray from the camera through the mouse onto the floor

func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		var over = _cell_under(motion.position)
		if over != _hovered:
			_hovered = over
			cell_hovered.emit(over if over != null else Vector2i.ZERO, over != null)
		return

	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var cell = _cell_under(click.position)
		if cell != null:
			cell_clicked.emit(cell)


# The hex under a screen position, or null if the mouse is off the board
func _cell_under(screen_pos: Vector2) -> Variant:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var origin := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	var hit = Plane(Vector3.UP, global_position.y).intersects_ray(origin, direction)
	if hit == null:
		return null
	var local := to_local(hit)
	var cell := local_to_cell(Vector2(local.x, local.z))
	return cell if cells.has(cell) else null
