extends Node2D
class_name WorldResource

## A world interaction point used by villager AI. Food regrows, water is
## infinite, and wood is reserved for a future construction system.
enum Kind { FOOD, WATER, WOOD }

@export var kind: Kind = Kind.FOOD
@export var display_name := "Berry Bush"
@export var amount := 100.0
@export var max_amount := 100.0
@export var radius := 28.0
@export var regeneration := 1.2
@export var infinite := false

var _time := 0.0


func _ready() -> void:
	add_to_group("resources")
	max_amount = maxf(max_amount, amount)
	z_index = 3


func _process(delta: float) -> void:
	if GameState.is_paused:
		return
	_time += delta
	if regeneration > 0.0 and not infinite and amount < max_amount:
		grow(regeneration * delta)
	if kind == Kind.WATER or regeneration > 0.0:
		queue_redraw()


func is_available() -> bool:
	return infinite or amount > 0.5


func consume(requested: float) -> float:
	if requested <= 0.0 or not is_available():
		return 0.0
	if infinite:
		return requested
	var consumed := minf(requested, amount)
	amount -= consumed
	queue_redraw()
	return consumed


func grow(requested: float) -> float:
	if infinite or requested <= 0.0 or kind == Kind.WATER:
		return 0.0
	var grown := minf(requested, max_amount - amount)
	amount += grown
	queue_redraw()
	return grown


func get_interaction_position(from_position: Vector2) -> Vector2:
	var offset := from_position - global_position
	if offset.length_squared() < 0.01:
		offset = Vector2.RIGHT
	if kind == Kind.WATER:
		# Villagers drink from the shore instead of walking into the pond.
		return global_position + offset.normalized() * (radius + 18.0)
	return global_position


func _draw() -> void:
	match kind:
		Kind.WATER:
			_draw_water()
		Kind.FOOD:
			_draw_food()
		Kind.WOOD:
			_draw_wood()


func _draw_water() -> void:
	draw_circle(Vector2.ZERO, radius + 9.0, Color(0.20, 0.29, 0.25))
	draw_circle(Vector2.ZERO, radius, Color(0.12, 0.38, 0.55))
	draw_circle(Vector2.ZERO, radius * 0.88, Color(0.15, 0.48, 0.66))
	for i in range(6):
		var y := (float(i) - 2.5) * radius * 0.22
		var width := radius * (0.58 - absf(float(i) - 2.5) * 0.06)
		var drift := sin(_time * 1.4 + float(i)) * 12.0
		draw_line(Vector2(-width + drift, y), Vector2(width + drift, y), Color(0.45, 0.78, 0.88, 0.45), 3.0, true)


func _draw_food() -> void:
	if radius > 55.0:
		# Wheat field.
		draw_circle(Vector2.ZERO, radius + 5.0, Color(0.31, 0.38, 0.16))
		for row in range(-3, 4):
			var y := float(row) * radius * 0.22
			draw_line(Vector2(-radius * 0.75, y), Vector2(radius * 0.75, y), Color(0.83, 0.68, 0.25), 7.0, true)
		return

	draw_circle(Vector2(0, 7), radius + 4.0, Color(0.12, 0.25, 0.13, 0.45))
	draw_circle(Vector2(-9, 0), radius * 0.72, Color(0.18, 0.48, 0.22))
	draw_circle(Vector2(10, 2), radius * 0.76, Color(0.23, 0.58, 0.25))
	draw_circle(Vector2(0, -10), radius * 0.68, Color(0.28, 0.64, 0.28))
	if is_available():
		var berry_count := maxi(1, int(8.0 * amount / maxf(max_amount, 1.0)))
		for i in range(berry_count):
			var angle := float(i) * 2.4
			var point := Vector2(cos(angle), sin(angle)) * radius * 0.55
			draw_circle(point, 3.5, Color(0.95, 0.25, 0.32))


func _draw_wood() -> void:
	if not is_available():
		draw_rect(Rect2(-8, -2, 16, 14), Color(0.35, 0.24, 0.14))
		return
	draw_rect(Rect2(-7, -4, 14, 30), Color(0.38, 0.25, 0.13))
	draw_circle(Vector2(0, -18), radius * 0.78, Color(0.12, 0.34, 0.20))
	draw_circle(Vector2(-13, -10), radius * 0.58, Color(0.16, 0.43, 0.23))
	draw_circle(Vector2(13, -9), radius * 0.60, Color(0.19, 0.48, 0.25))
