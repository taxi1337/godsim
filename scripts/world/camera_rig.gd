extends Camera2D

## Keyboard pan, wheel zoom, world limits, and lightweight miracle shake.
@export var pan_speed := 700.0
@export var min_zoom := 0.6
@export var max_zoom := 1.8

var _trauma := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	make_current()
	zoom = Vector2.ONE * 0.75
	_rng.randomize()
	var world = get_tree().get_first_node_in_group("world")
	if world != null:
		var bounds: Rect2 = world.get_bounds()
		position = bounds.position + bounds.size * 0.5
		limit_left = int(bounds.position.x)
		limit_top = int(bounds.position.y)
		limit_right = int(bounds.end.x)
		limit_bottom = int(bounds.end.y)


func _process(delta: float) -> void:
	var direction := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	position += direction * pan_speed * delta / zoom.x
	_clamp_to_world()

	_trauma = maxf(0.0, _trauma - delta * 1.8)
	var shake := _trauma * _trauma * 14.0
	offset = Vector2(_rng.randf_range(-shake, shake), _rng.randf_range(-shake, shake))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(zoom.x * 1.1)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(zoom.x / 1.1)
			get_viewport().set_input_as_handled()


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _set_zoom(value: float) -> void:
	zoom = Vector2.ONE * clampf(value, min_zoom, max_zoom)
	_clamp_to_world()


func _clamp_to_world() -> void:
	var half_view := get_viewport_rect().size * 0.5 / zoom.x
	position.x = clampf(position.x, limit_left + half_view.x, limit_right - half_view.x)
	position.y = clampf(position.y, limit_top + half_view.y, limit_bottom - half_view.y)
