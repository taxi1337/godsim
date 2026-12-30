extends Node2D

## World-space divine cursor showing the selected miracle's area and cooldown.
const MiracleDefinition = preload("res://scripts/data/miracle_definition.gd")

var _time := 0.0


func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = 90


func _process(delta: float) -> void:
	_time += delta
	global_position = get_global_mouse_position()
	queue_redraw()


func _draw() -> void:
	var definition: MiracleDefinition = GameState.selected_miracle
	if definition == null:
		return
	var tint := definition.color
	var pulse := 1.0 + sin(_time * 3.0) * 0.025
	draw_circle(Vector2.ZERO, definition.radius * pulse, Color(tint, 0.035))
	draw_arc(Vector2.ZERO, definition.radius * pulse, 0.0, TAU, 96, Color(tint, 0.38), 2.0, true)

	var remaining := GameState.get_cooldown(definition)
	if remaining > 0.0 and definition.cooldown > 0.0:
		var ready_fraction := 1.0 - remaining / definition.cooldown
		draw_arc(Vector2.ZERO, 18.0, -PI / 2.0, -PI / 2.0 + TAU * ready_fraction, 40, tint, 4.0, true)
	else:
		draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 40, tint, 3.0, true)

	# A small geometric hand/pointer, with the native cursor left visible for UI.
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 0), Vector2(7, 18), Vector2(12, 10),
		Vector2(20, 14), Vector2(14, 0), Vector2(8, -6),
	]), Color(0.92, 0.95, 1.0, 0.9))
	draw_string(ThemeDB.fallback_font, Vector2(24, -18), definition.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tint)
