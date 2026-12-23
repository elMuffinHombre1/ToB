class_name ActionMenu
extends CanvasLayer

# Command menu for the player's turn (bottom right):
#   1  Move             -> hover a hex to preview the path, click to walk
#   2  Basic Attack     -> pick a red enemy (click, or Tab / arrows + Enter)
#   3  Special Attack   -> same
#   4  Items >          -> item list (1, 2, 3... to use, Esc to go back)
#   5  End Turn
# One action per turn: an attack OR an item. Move is separate (once per turn).
# Esc cancels Move or a selected attack.
# Builds its own UI in code, so it only needs adding to the scene (or with .new()).

signal move_selected
signal attack_selected(slot: int)        # action slot: 0 = basic, 1 = special
signal selection_cancelled
signal item_used(action: ActionData)
signal end_turn_pressed

enum Mode { NONE, MOVE, ATTACK }

const BASIC_SLOT := 0
const SPECIAL_SLOT := 1

var player: BaseCharacter = null
var mode: Mode = Mode.NONE
var attack_slot: int = -1

var _info: Label
var _main: VBoxContainer
var _items: VBoxContainer
var _buttons: Array[Button] = []


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_top = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -24.0
	panel.offset_top = -24.0
	panel.offset_right = -24.0
	panel.offset_bottom = -24.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.custom_minimum_size = Vector2(320, 0)
	add_child(panel)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	_info = Label.new()
	box.add_child(_info)

	_main = VBoxContainer.new()
	box.add_child(_main)
	for i in 5:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = i < 3            # Move and attacks stay pressed while choosing
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_main_pressed.bind(i))
		_main.add_child(b)
		_buttons.append(b)

	_items = VBoxContainer.new()
	_items.visible = false
	box.add_child(_items)

	visible = false


# CALLED BY THE BATTLE SCENE

func show_for(unit: BaseCharacter) -> void:
	player = unit
	mode = Mode.NONE
	attack_slot = -1
	_show_main()
	visible = true
	refresh()


func hide_menu() -> void:
	visible = false
	mode = Mode.NONE
	attack_slot = -1


# Back to the plain menu (e.g. after the move finished)
func clear_selection() -> void:
	mode = Mode.NONE
	attack_slot = -1
	refresh()


func refresh() -> void:
	if player == null:
		return
	var hint := "Choose an action"
	if player.has_acted_this_turn:
		hint = "Action used: move, or end your turn"
	match mode:
		Mode.MOVE:
			hint = "Hover a hex to preview, click to walk  (Esc to cancel)"
		Mode.ATTACK:
			hint = "Click a red enemy, or Tab + Enter  (Esc cancels)"
	_info.text = hint   # HP and AP are on the player HUD, top left

	var basic := _action_at(BASIC_SLOT)
	var special := _action_at(SPECIAL_SLOT)
	_set_button(0, "1   Move  (%d hexes)" % player.get_move_range() if player.can_move() else "1   Move  (done)", player.can_move())
	_set_button(1, "2   %s" % (basic.display_name if basic else "Basic Attack"), basic != null and player.can_use(basic))
	if special:
		_set_button(2, "3   %s  (%d AP)" % [special.display_name, special.ap_cost], player.can_use(special))
	else:
		_set_button(2, "3   Special Attack", false)
	_set_button(3, "4   Items  >", _usable_items().size() > 0)
	_set_button(4, "5   End Turn", true)

	_buttons[0].set_pressed_no_signal(mode == Mode.MOVE)
	_buttons[1].set_pressed_no_signal(mode == Mode.ATTACK and attack_slot == BASIC_SLOT)
	_buttons[2].set_pressed_no_signal(mode == Mode.ATTACK and attack_slot == SPECIAL_SLOT)

	if _items.visible:
		_build_item_list()


# BUTTONS

func _on_main_pressed(index: int) -> void:
	match index:
		0:
			if mode == Mode.MOVE:
				_cancel()
				return
			mode = Mode.MOVE
			attack_slot = -1
			move_selected.emit()
		1, 2:
			var slot := index - 1
			if mode == Mode.ATTACK and attack_slot == slot:
				_cancel()
				return
			mode = Mode.ATTACK
			attack_slot = slot
			attack_selected.emit(slot)
		3:
			_show_items()
		4:
			end_turn_pressed.emit()
	refresh()


func _cancel() -> void:
	mode = Mode.NONE
	attack_slot = -1
	selection_cancelled.emit()
	refresh()


func _set_button(i: int, text: String, enabled: bool) -> void:
	_buttons[i].text = text
	_buttons[i].disabled = not enabled


# ITEMS SUBMENU

func _show_items() -> void:
	if mode != Mode.NONE:
		_cancel()
	_main.visible = false
	_items.visible = true
	_build_item_list()


func _show_main() -> void:
	_items.visible = false
	_main.visible = true


func _build_item_list() -> void:
	for child in _items.get_children():
		child.queue_free()
	var n := 1
	for action in _consumables():
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.text = "%d   %s  x%d" % [n, action.display_name, player.get_item_count(action.item_id)]
		b.disabled = not player.can_use(action)
		b.pressed.connect(_use_item.bind(action))
		_items.add_child(b)
		n += 1
	var back := Button.new()
	back.custom_minimum_size = Vector2(0, 44)
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.focus_mode = Control.FOCUS_NONE
	back.text = "Esc   Back"
	back.pressed.connect(func(): _show_main(); refresh())
	_items.add_child(back)


func _use_item(action: ActionData) -> void:
	item_used.emit(action)
	_show_main()
	refresh()


# KEYBOARD

func _unhandled_input(event: InputEvent) -> void:
	if not visible or player == null:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return

	var handled := true
	if _items.visible:
		var items := _consumables()
		var index := key.keycode - KEY_1
		if key.keycode == KEY_ESCAPE:
			_show_main()
			refresh()
		elif index >= 0 and index < items.size():
			if player.can_use(items[index]):
				_use_item(items[index])
		else:
			handled = false
	else:
		match key.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				var i := key.keycode - KEY_1
				if not _buttons[i].disabled:
					_on_main_pressed(i)
			KEY_ESCAPE:
				if mode != Mode.NONE:
					_cancel()
			_:
				handled = false

	if handled:
		get_viewport().set_input_as_handled()


# HELPERS

func _action_at(slot: int) -> ActionData:
	if player and slot < player.actions.size() and player.actions[slot].kind == ActionData.Kind.ATTACK:
		return player.actions[slot]
	return null


func _consumables() -> Array[ActionData]:
	var list: Array[ActionData] = []
	for action in player.actions:
		if action.kind == ActionData.Kind.CONSUMABLE:
			list.append(action)
	return list


func _usable_items() -> Array[ActionData]:
	return _consumables().filter(func(a): return player.can_use(a))
