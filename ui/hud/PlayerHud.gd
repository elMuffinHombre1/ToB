class_name PlayerHud
extends CanvasLayer

# Top-left panel: the player's name, HP bar and AP. Always on screen.
# Builds its own UI in code; call track(player) once the player exists.

const BAR_WIDTH := 240.0

var player: BaseCharacter = null

var _name: Label
var _hp_bar: ProgressBar
var _ap_bar: ProgressBar
var _hp_text: Label
var _ap_text: Label


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 24)
	add_child(panel)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 18)
	box.add_child(_name)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(BAR_WIDTH, 18)
	_hp_bar.show_percentage = true
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.35, 0.75, 0.4)
	fill.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_hp_bar)

	var row := HBoxContainer.new()
	box.add_child(row)
	_hp_text = Label.new()
	_hp_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_hp_text)
	_ap_text = Label.new()
	row.add_child(_ap_text)
	
	_ap_bar = ProgressBar.new()
	_ap_bar.custom_minimum_size = Vector2(BAR_WIDTH, 18)
	_ap_bar.show_percentage = false # Cleaner when showing discrete AP ticks
	_ap_bar.add_theme_stylebox_override("background", _make_bg_style())
	var ap_fill := StyleBoxFlat.new()
	ap_fill.bg_color = Color(0.037, 0.731, 0.996, 1.0)
	ap_fill.set_corner_radius_all(4)
	_ap_bar.add_theme_stylebox_override("fill", ap_fill)
	_ap_bar.draw.connect(_draw_ap_ticks)
	box.add_child(_ap_bar)


func track(unit: BaseCharacter) -> void:
	player = unit
	_name.text = unit.name
	unit.health_changed.connect(_on_health_changed)
	unit.ap_changed.connect(_on_ap_changed)
	_on_health_changed(unit.current_health, unit.stats.max_health)
	_on_ap_changed(unit.current_ap, unit.stats.max_ap)


func _on_health_changed(hp: int, max_hp: int) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	var fill := _hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill:
		var ratio := float(hp) / maxf(1.0, max_hp)
		fill.bg_color = Color(0.85, 0.3, 0.3) if ratio <= 0.3 else Color(0.35, 0.75, 0.4)


func _on_ap_changed(ap: int, max_ap: int) -> void:
	_ap_bar.max_value = max_ap
	_ap_bar.value = ap
	var fill1 := _ap_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill1.bg_color = Color(0.037, 0.731, 0.996, 1.0)
	
func _draw_ap_ticks() -> void:
	var segments := int(_ap_bar.max_value)
	if segments <= 1:
		return
		
	var step_width := _ap_bar.size.x / segments
	var line_color := Color(0.1, 0.12, 0.15, 1.0)
	var line_width := 2.0
	
	for i in range(1, segments):
		var x_pos := i * step_width
		_ap_bar.draw_line(Vector2(x_pos, 0), Vector2(x_pos, _ap_bar.size.y), line_color, line_width)
		
func _make_bg_style() -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.14, 0.18, 0.9)
	bg.set_corner_radius_all(4)
	return bg
