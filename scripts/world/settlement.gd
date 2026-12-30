extends Node2D

## Settlement anchor for shelter, work, worship, and population capacity.
const HOUSE_OFFSETS = [
	Vector2(-180, -90), Vector2(165, -105),
	Vector2(-215, 125), Vector2(195, 130),
]
const SHELTERS_PER_HOUSE := 3

@export var housing_capacity := 12 # Four houses with three distinct shelter slots each.

var _time := 0.0


func _ready() -> void:
	add_to_group("settlement")
	z_index = 2


func _process(delta: float) -> void:
	if not GameState.is_paused:
		_time += delta
		queue_redraw()


func get_shrine_position() -> Vector2:
	return global_position + Vector2(0, -25)


func get_worship_position(index: int) -> Vector2:
	var angle := float(index) * 2.4
	return get_shrine_position() + Vector2(cos(angle), sin(angle)) * 72.0


func get_shelter_position(index: int) -> Vector2:
	var house_index := posmod(floori(float(index) / float(SHELTERS_PER_HOUSE)), HOUSE_OFFSETS.size())
	var slot := posmod(index, SHELTERS_PER_HOUSE)
	var offset: Vector2 = HOUSE_OFFSETS[house_index]
	var slot_offset := Vector2(float(slot - 1) * 25.0, 38.0 + float(absi(slot - 1)) * 7.0)
	return global_position + offset + slot_offset


func _draw() -> void:
	_draw_house(HOUSE_OFFSETS[0], Color(0.72, 0.60, 0.43), Color(0.43, 0.20, 0.16))
	_draw_house(HOUSE_OFFSETS[1], Color(0.66, 0.62, 0.52), Color(0.28, 0.30, 0.24))
	_draw_house(HOUSE_OFFSETS[2], Color(0.75, 0.65, 0.48), Color(0.38, 0.24, 0.18))
	_draw_house(HOUSE_OFFSETS[3], Color(0.68, 0.58, 0.45), Color(0.32, 0.22, 0.20))

	# Village shrine: the physical focus of worship and belief.
	var shrine := Vector2(0, -25)
	draw_circle(shrine + Vector2(0, 12), 52.0, Color(0.20, 0.25, 0.24, 0.45))
	draw_arc(shrine, 45.0, 0.0, TAU, 48, Color(0.65, 0.68, 0.62), 10.0, true)
	draw_rect(Rect2(shrine + Vector2(-12, -32), Vector2(24, 48)), Color(0.55, 0.57, 0.54))
	var bob := sin(_time * 2.0) * 5.0
	var crystal := shrine + Vector2(0, -48 + bob)
	draw_circle(crystal, 15.0, Color(0.35, 0.85, 1.0, 0.18))
	draw_colored_polygon(PackedVector2Array([
		crystal + Vector2(0, -12), crystal + Vector2(9, 0),
		crystal + Vector2(0, 12), crystal + Vector2(-9, 0),
	]), Color(0.55, 0.9, 1.0))


func _draw_house(offset: Vector2, wall: Color, roof: Color) -> void:
	draw_rect(Rect2(offset + Vector2(-38, -5), Vector2(76, 55)), Color(0.15, 0.18, 0.15, 0.35))
	draw_rect(Rect2(offset + Vector2(-34, -12), Vector2(68, 52)), wall)
	draw_colored_polygon(PackedVector2Array([
		offset + Vector2(-44, -10), offset + Vector2(0, -48),
		offset + Vector2(44, -10),
	]), roof)
	draw_rect(Rect2(offset + Vector2(-9, 12), Vector2(18, 28)), Color(0.25, 0.17, 0.12))
	draw_rect(Rect2(offset + Vector2(17, 2), Vector2(11, 12)), Color(0.35, 0.65, 0.75))
