extends CanvasLayer

## Programmatic UI keeps the scene file small and all presentation in one place.
signal inspection_close_requested
signal restart_requested

const MiracleDefinition = preload("res://scripts/data/miracle_definition.gd")

var manager: Node
var _root: Control
var _day_label: Label
var _mana_label: Label
var _belief_label: Label
var _population_label: Label
var _prosperity_label: Label
var _alignment_label: Label
var _mana_bar: ProgressBar
var _belief_bar: ProgressBar
var _prosperity_bar: ProgressBar
var _miracle_buttons: Array[Button] = []
var _message_label: Label
var _message_time := 0.0
var _inspector: PanelContainer
var _inspector_title: Label
var _inspector_body: Label
var _help_panel: PanelContainer
var _pause_panel: PanelContainer
var _game_over_panel: PanelContainer
var _selected: Node


func _ready() -> void:
	layer = 10
	_build_ui()
	GameState.stats_changed.connect(_refresh)
	GameState.miracle_selected.connect(_on_miracle_selected)
	GameState.message_posted.connect(_show_message)
	GameState.pause_changed.connect(_on_pause_changed)
	GameState.game_over_changed.connect(_on_game_over_changed)
	_refresh()


func setup(villager_manager: Node) -> void:
	manager = villager_manager
	if not manager.population_changed.is_connected(_on_population_changed):
		manager.population_changed.connect(_on_population_changed)
	_refresh()


func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time = maxf(0.0, _message_time - delta)
		_message_label.modulate.a = clampf(_message_time, 0.0, 1.0)
	if is_instance_valid(_selected):
		_update_inspector()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		_help_panel.visible = not _help_panel.visible
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "HUDRoot"
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top_bar()
	_build_miracle_bar()
	_build_help()
	_build_message()
	_build_inspector()
	_build_pause_overlay()
	_build_game_over_overlay()


func _build_top_bar() -> void:
	var panel := _make_panel(_root, 10)
	_place(panel, Control.PRESET_TOP_WIDE, 16, 16, -16, 104)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	_day_label = _make_label(row, "Day", 15)
	_mana_label = _make_label(row, "Mana", 15)
	_belief_label = _make_label(row, "Belief", 15)
	_population_label = _make_label(row, "People", 15)
	_prosperity_label = _make_label(row, "Prosperity", 15)
	_alignment_label = _make_label(row, "Alignment", 15)
	for label in row.get_children():
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var bars := HBoxContainer.new()
	bars.add_theme_constant_override("separation", 14)
	column.add_child(bars)
	_mana_bar = _make_bar(bars, Color(0.35, 0.65, 1.0))
	_belief_bar = _make_bar(bars, Color(0.40, 0.90, 0.65))
	_prosperity_bar = _make_bar(bars, Color(0.95, 0.72, 0.30))
	_mana_bar.tooltip_text = "Mana"
	_belief_bar.tooltip_text = "Collective belief"
	_prosperity_bar.tooltip_text = "Settlement prosperity"


func _build_miracle_bar() -> void:
	var panel := _make_panel(_root, 10)
	_place(panel, Control.PRESET_CENTER_BOTTOM, -340, -102, 340, -16)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	for i in range(GameState.miracles.size()):
		var definition: MiracleDefinition = GameState.miracles[i]
		var button := Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(205, 62)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = "%s\nCosts %d mana; requires %d belief.\nShortcut: %d" % [
			definition.description, definition.mana_cost, definition.belief_required, i + 1,
		]
		button.pressed.connect(_on_miracle_button.bind(i))
		row.add_child(button)
		_miracle_buttons.append(button)


func _build_help() -> void:
	_help_panel = _make_panel(_root, 8)
	_place(_help_panel, Control.PRESET_BOTTOM_LEFT, 16, -116, 286, -16)
	_help_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := _make_label(_help_panel, "WASD / arrows  Pan\nWheel  Zoom\nLMB  Cast   RMB  Inspect\n1 / 2 / 3  Miracle\nSpace  Pause   F1  Help", 12)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_message() -> void:
	_message_label = _make_label(_root, "", 18)
	_place(_message_label, Control.PRESET_CENTER_TOP, -390, 116, 390, 154)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message_label.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.08))
	_message_label.add_theme_constant_override("outline_size", 5)


func _build_inspector() -> void:
	_inspector = _make_panel(_root, 12)
	_place(_inspector, Control.PRESET_TOP_RIGHT, -292, 116, -16, 402)
	_inspector.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_inspector.add_child(column)
	_inspector_title = _make_label(column, "Villager", 20)
	_inspector_body = _make_label(column, "", 15)
	_inspector_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var close := Button.new()
	close.text = "Close (Esc)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): inspection_close_requested.emit())
	column.add_child(close)


func _build_pause_overlay() -> void:
	_pause_panel = _make_panel(_root, 14)
	_place(_pause_panel, Control.PRESET_CENTER, -180, -58, 180, 58)
	_pause_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_panel.visible = false
	var label := _make_label(_pause_panel, "PAUSED\nPress Space to resume", 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_game_over_overlay() -> void:
	_game_over_panel = _make_panel(_root, 18)
	_place(_game_over_panel, Control.PRESET_CENTER, -240, -122, 240, 122)
	_game_over_panel.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	_game_over_panel.add_child(column)
	var label := _make_label(column, "CIVILIZATION LOST\n\nYour last follower has died.\nThe world waits for a new beginning.", 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var restart := Button.new()
	restart.text = "Restart (R)"
	restart.focus_mode = Control.FOCUS_NONE
	restart.custom_minimum_size = Vector2(0, 44)
	restart.pressed.connect(func(): restart_requested.emit())
	column.add_child(restart)


func _refresh() -> void:
	if _day_label == null:
		return
	var hour := int(GameState.time_of_day)
	var minute := int((GameState.time_of_day - float(hour)) * 60.0)
	_day_label.text = "Day %d  %02d:%02d" % [GameState.day, hour, minute]
	_mana_label.text = "Mana  %d/%d" % [int(GameState.mana), int(GameState.MAX_MANA)]
	_belief_label.text = "Belief  %d" % int(GameState.belief)
	_prosperity_label.text = "Prosperity  %d" % int(GameState.prosperity)
	_alignment_label.text = GameState.alignment_label()
	var population := get_tree().get_nodes_in_group("villagers").size()
	if manager != null:
		population = manager.villagers.size()
	_population_label.text = "People  %d" % population
	_mana_bar.value = GameState.mana
	_belief_bar.value = GameState.belief
	_prosperity_bar.value = GameState.prosperity

	for i in range(_miracle_buttons.size()):
		var definition: MiracleDefinition = GameState.miracles[i]
		var remaining := GameState.get_cooldown(definition)
		var status := "Ready" if remaining <= 0.05 else "%.1fs" % remaining
		_miracle_buttons[i].text = "%d  %s\n%d mana | %s" % [i + 1, definition.display_name, int(definition.mana_cost), status]
		_miracle_buttons[i].button_pressed = i == GameState.selected_index
		var check := GameState.can_cast(definition)
		_miracle_buttons[i].modulate = Color.WHITE if bool(check.ok) or i == GameState.selected_index else Color(0.62, 0.64, 0.68)


func _make_panel(parent: Control, margin: int) -> PanelContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.035, 0.055, 0.08, 0.93), Color(0.35, 0.55, 0.65, 0.65), margin))
	return panel


func _make_label(parent: Node, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.88, 0.93, 0.95))
	parent.add_child(label)
	return label


func _make_bar(parent: Node, tint: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(120, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_theme_stylebox_override("background", _make_style(Color(0.10, 0.13, 0.17), Color.TRANSPARENT, 0))
	bar.add_theme_stylebox_override("fill", _make_style(tint, Color.TRANSPARENT, 0))
	parent.add_child(bar)
	return bar


func _make_style(background: Color, border: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(float(margin))
	return style


func _place(control: Control, preset: Control.LayoutPreset, left: float, top: float, right: float, bottom: float) -> void:
	control.set_anchors_preset(preset)
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom


func _on_miracle_button(index: int) -> void:
	GameState.select_miracle(index)


func _on_miracle_selected(_index: int, _definition: MiracleDefinition) -> void:
	_refresh()


func _on_population_changed(_count: int) -> void:
	_refresh()


func _show_message(text: String) -> void:
	_message_label.text = text
	_message_time = 4.0
	_message_label.modulate.a = 1.0


func _on_pause_changed(paused: bool) -> void:
	_pause_panel.visible = paused and not GameState.game_over
	_refresh()


func _on_game_over_changed(active: bool) -> void:
	_game_over_panel.visible = active
	if active:
		_pause_panel.visible = false
		clear_inspector()
	_refresh()


func show_inspector(villager: Node) -> void:
	_selected = villager
	_inspector.visible = true
	_update_inspector()


func clear_inspector() -> void:
	_selected = null
	_inspector.visible = false


func _update_inspector() -> void:
	if not is_instance_valid(_selected):
		clear_inspector()
		return
	_inspector_title.text = _selected.display_name
	_inspector_body.text = "%s\n\nHealth   %d%%\nFood     %d%%\nWater    %d%%\nEnergy   %d%%\nFaith    %d%%\n\nRight-click another follower\nto inspect them." % [
		_selected.get_state_name(), int(_selected.health), int(_selected.hunger),
		int(_selected.thirst), int(_selected.energy), int(_selected.faith),
	]
