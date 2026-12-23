class_name CombatLog
extends CanvasLayer

# Top-right panel listing what every character did, newest at the bottom.
# Player lines are blue, enemy lines red, round headers grey.
# Builds its own UI in code; call add_line() to write to it.

const MAX_LINES := 10
const PANEL_WIDTH := 420.0

const PLAYER_COLOR := "#8fc2ff"
const ENEMY_COLOR := "#ff9a8f"
const SYSTEM_COLOR := "#b8b8b8"

var _text: RichTextLabel
var _lines: Array[String] = []


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -24.0 - PANEL_WIDTH
	panel.offset_right = -24.0
	panel.offset_top = 24.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE   # clicks pass through to the board
	add_child(panel)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	panel.add_child(margin)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(PANEL_WIDTH - 24.0, 0)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_text)


# who: "player", "enemy" or "system"
func add_line(text: String, who: String = "system") -> void:
	var color := SYSTEM_COLOR
	if who == "player":
		color = PLAYER_COLOR
	elif who == "enemy":
		color = ENEMY_COLOR
	_lines.append("[color=%s]%s[/color]" % [color, _escape(text)])
	while _lines.size() > MAX_LINES:
		_lines.pop_front()
	_text.text = "\n".join(_lines)


func clear() -> void:
	_lines.clear()
	_text.text = ""


# Stop names or numbers that contain [ ] being read as formatting
func _escape(text: String) -> String:
	return text.replace("[", "[lb]")
