extends Node2D

## Deterministic prototype island. Replace this scene with authored tilemaps
## later without changing villager or miracle systems. Gameplay anchors are
## exposed here so AI never needs to know hardcoded world coordinates.
const WorldResource = preload("res://scripts/world/world_resource.gd")

@export var world_size := Vector2(2400, 1600)
@export var work_position := Vector2(1740, 555)
@export var pond_position := Vector2(390, 390)

var _patches: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("world")
	z_index = -10
	var rng := RandomNumberGenerator.new()
	rng.seed = 7319
	for i in range(170):
		_patches.append({
			"position": Vector2(rng.randf_range(20, world_size.x - 20), rng.randf_range(20, world_size.y - 20)),
			"radius": rng.randf_range(8, 34),
			"color": Color(0.20, 0.43, 0.23, rng.randf_range(0.18, 0.38)),
		})
	_build_resources()
	queue_redraw()


func get_bounds() -> Rect2:
	return Rect2(global_position, world_size)


func get_work_position() -> Vector2:
	return to_global(work_position)


func clamp_to_bounds(point: Vector2, margin := 40.0) -> Vector2:
	var bounds := get_bounds()
	return Vector2(
		clampf(point.x, bounds.position.x + margin, bounds.end.x - margin),
		clampf(point.y, bounds.position.y + margin, bounds.end.y - margin)
	)


func _build_resources() -> void:
	_spawn_resource(WorldResource.Kind.WATER, pond_position, 175.0, 100.0, 0.0, "Stillwater Pond", true)
	_spawn_resource(WorldResource.Kind.FOOD, work_position, 88.0, 220.0, 2.0, "Wheat Field")
	_spawn_resource(WorldResource.Kind.FOOD, Vector2(850, 500), 30.0, 100.0, 1.4, "Berry Bush")
	_spawn_resource(WorldResource.Kind.FOOD, Vector2(1500, 440), 30.0, 100.0, 1.4, "Berry Bush")
	_spawn_resource(WorldResource.Kind.FOOD, Vector2(1770, 1030), 30.0, 100.0, 1.4, "Berry Bush")
	_spawn_resource(WorldResource.Kind.FOOD, Vector2(880, 1220), 30.0, 100.0, 1.4, "Berry Bush")
	_spawn_resource(WorldResource.Kind.FOOD, Vector2(1390, 1280), 30.0, 100.0, 1.4, "Berry Bush")

	var tree_positions := [
		Vector2(180, 850), Vector2(300, 1120), Vector2(520, 1370),
		Vector2(760, 180), Vector2(1040, 240), Vector2(1370, 180),
		Vector2(1970, 260), Vector2(2180, 520), Vector2(2110, 1240),
		Vector2(1830, 1430), Vector2(1120, 1450), Vector2(620, 920),
	]
	for position in tree_positions:
		_spawn_resource(WorldResource.Kind.WOOD, position, 34.0, 80.0, 0.0, "Tree")


func _spawn_resource(kind: int, position: Vector2, radius: float, supply: float, regeneration: float, label: String, infinite := false) -> void:
	var resource := WorldResource.new()
	resource.name = label.replace(" ", "")
	resource.kind = kind
	resource.position = position
	resource.radius = radius
	resource.amount = supply
	resource.max_amount = supply
	resource.regeneration = regeneration
	resource.display_name = label
	resource.infinite = infinite
	$Resources.add_child(resource, true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, world_size), Color(0.25, 0.46, 0.27))
	for patch in _patches:
		draw_circle(patch["position"], patch["radius"], patch["color"])

	# Worn paths make the settlement feel connected to its resources.
	var path_color := Color(0.53, 0.46, 0.31, 0.65)
	var settlement_position: Vector2 = $Settlement.position
	draw_polyline(PackedVector2Array([
		pond_position + Vector2(120, 90),
		pond_position.lerp(settlement_position, 0.35) + Vector2(0, 50),
		pond_position.lerp(settlement_position, 0.70) + Vector2(0, 20),
		settlement_position,
	]), path_color, 72.0, true)
	draw_polyline(PackedVector2Array([
		settlement_position,
		settlement_position.lerp(work_position, 0.5) + Vector2(0, -50),
		work_position,
	]), path_color, 64.0, true)
	draw_polyline(PackedVector2Array([
		settlement_position,
		settlement_position + Vector2(60, 250),
		settlement_position + Vector2(190, 480),
	]), path_color, 58.0, true)

	# Cultivated soil beneath the wheat resource.
	draw_rect(Rect2(work_position - Vector2(110, 70), Vector2(220, 145)), Color(0.38, 0.34, 0.20, 0.55))
	for row in range(6):
		var y := work_position.y - 55.0 + float(row) * 23.0
		draw_line(Vector2(work_position.x - 90, y), Vector2(work_position.x + 90, y), Color(0.67, 0.55, 0.25, 0.55), 5.0, true)

	draw_rect(Rect2(Vector2.ZERO, world_size), Color(0.12, 0.25, 0.18), false, 12.0)
