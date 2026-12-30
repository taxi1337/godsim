extends Node2D

## Short-lived, asset-free visual for a cast miracle.
const MiracleDefinition = preload("res://scripts/data/miracle_definition.gd")

var definition: MiracleDefinition
var _time := 0.0
var _duration := 1.0
var _drops: Array[Vector3] = []


func setup(data: MiracleDefinition) -> void:
	definition = data
	match definition.effect:
		MiracleDefinition.Effect.BLESS:
			_duration = 1.25
		MiracleDefinition.Effect.RAIN:
			_duration = 2.2
			_make_rain_drops()
		MiracleDefinition.Effect.SMITE:
			_duration = 0.85


func _ready() -> void:
	z_index = 40
	queue_redraw()


func _process(delta: float) -> void:
	if GameState.is_paused:
		return
	_time += delta
	if _time >= _duration:
		queue_free()
		return
	queue_redraw()


func _make_rain_drops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 991
	for i in range(54):
		_drops.append(Vector3(
			rng.randf_range(-definition.radius, definition.radius),
			rng.randf_range(-definition.radius, definition.radius),
			rng.randf_range(190.0, 330.0)
		))


func _draw() -> void:
	if definition == null:
		return
	var progress := clampf(_time / _duration, 0.0, 1.0)
	var fade := 1.0 - progress
	var radius := definition.radius * (0.25 + 0.75 * sqrt(progress))
	var tint := definition.color
	tint.a = fade * 0.65

	match definition.effect:
		MiracleDefinition.Effect.BLESS:
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 80, tint, 4.0, true)
			tint.a = fade * 0.35
			draw_arc(Vector2.ZERO, radius * 0.68, 0.0, TAU, 64, tint, 3.0, true)
			for i in range(14):
				var angle := float(i) * 2.4
				var distance := definition.radius * (0.15 + float(i % 5) * 0.13)
				var point := Vector2(cos(angle), sin(angle)) * distance
				point.y -= _time * 35.0
				draw_circle(point, 4.0, Color(0.65, 1.0, 0.75, fade))
		MiracleDefinition.Effect.RAIN:
			tint.a = fade * 0.25
			draw_arc(Vector2.ZERO, definition.radius, 0.0, TAU, 96, tint, 2.0, true)
			for drop in _drops:
				var y := fmod(drop.y + _time * drop.z + definition.radius, definition.radius * 2.0) - definition.radius
				var point := Vector2(drop.x, y)
				if point.length() > definition.radius:
					continue
				draw_line(point, point + Vector2(-5, 18), Color(0.45, 0.75, 1.0, fade * 0.8), 2.0, true)
		MiracleDefinition.Effect.SMITE:
			if progress < 0.38:
				var bolt := PackedVector2Array([
					Vector2(-95, -430), Vector2(-35, -310), Vector2(-70, -295),
					Vector2(5, -185), Vector2(-25, -175), Vector2(0, 0),
				])
				draw_polyline(bolt, Color(1.0, 0.85, 0.55, fade), 9.0, true)
				draw_polyline(bolt, Color(1.0, 0.25, 0.15, fade), 4.0, true)
			draw_circle(Vector2.ZERO, radius * 0.55, Color(1.0, 0.18, 0.10, fade * 0.22))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, tint, 5.0, true)
