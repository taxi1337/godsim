extends CanvasModulate

## Subtle color grading keeps night readable while giving the simulation a
## persistent daily rhythm.
func _ready() -> void:
	GameState.stats_changed.connect(_update_color)
	_update_color()


func _update_color() -> void:
	var sun := clampf(sin((GameState.time_of_day - 6.0) / 12.0 * PI), 0.0, 1.0)
	var night := Color(0.50, 0.58, 0.76)
	var daylight := Color(1.0, 0.98, 0.92)
	color = night.lerp(daylight, sun)
