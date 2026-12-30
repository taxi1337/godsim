extends Node2D

## Owns the population, derives collective belief, and turns work/worship into
## resources. Individual villagers remain self-contained scene instances.
signal population_changed(count: int)

const VILLAGER_SCENE = preload("res://scenes/villager.tscn")
const WorldResource = preload("res://scripts/world/world_resource.gd")

var villagers: Array[Node] = []
var _update_timer := 0.0
var _growth_timer := 0.0
var _work_credit := 0.0
var _initialized := false


func _ready() -> void:
	call_deferred("spawn_initial")


func spawn_initial() -> void:
	var center := Vector2.ZERO
	var world = get_tree().get_first_node_in_group("world")
	if world != null:
		var bounds: Rect2 = world.get_bounds()
		center = bounds.position + bounds.size * 0.5
	var settlement = get_tree().get_first_node_in_group("settlement")
	if settlement != null:
		center = settlement.global_position
	for i in range(7):
		var angle := float(i) / 7.0 * TAU
		spawn_villager(center + Vector2(cos(angle), sin(angle)) * 105.0)
	_initialized = true
	_update_population()


func spawn_villager(spawn_position: Vector2) -> Node:
	var villager := VILLAGER_SCENE.instantiate()
	villager.name = "Villager"
	villager.position = spawn_position
	villager.died.connect(_on_villager_died)
	villager.worshipped.connect(_on_villager_worshipped)
	villager.worked.connect(_on_villager_worked)
	add_child(villager, true)
	villagers.append(villager)
	population_changed.emit(villagers.size())
	return villager


func _process(delta: float) -> void:
	if GameState.is_paused or GameState.game_over:
		return
	_update_timer += delta
	if _update_timer >= 1.0:
		_update_timer -= 1.0
		_update_population()

	_growth_timer += delta
	if _growth_timer >= 15.0:
		_growth_timer -= 15.0
		_try_population_growth()


func _update_population() -> void:
	var living: Array[Node] = []
	var total_faith := 0.0
	for villager in villagers:
		if is_instance_valid(villager) and not villager.is_queued_for_deletion():
			living.append(villager)
			total_faith += villager.faith
	villagers = living
	if villagers.is_empty():
		GameState.set_belief(0.0)
		if _initialized:
			GameState.trigger_game_over()
	else:
		GameState.set_belief(total_faith / float(villagers.size()))
	population_changed.emit(villagers.size())


func _try_population_growth() -> void:
	if villagers.is_empty() or GameState.game_over:
		return
	var settlement = get_tree().get_first_node_in_group("settlement")
	if settlement == null or villagers.size() >= settlement.housing_capacity:
		return
	if GameState.belief < 55.0 or GameState.prosperity < 50.0:
		return
	if get_average_wellbeing() < 60.0:
		return
	var center: Vector2 = settlement.global_position
	spawn_villager(center + Vector2(randf_range(-80, 80), randf_range(60, 120)))
	GameState.add_prosperity(-5.0)
	GameState.post_message("A new follower joins your settlement.")


func get_average_wellbeing() -> float:
	if villagers.is_empty():
		return 0.0
	var total := 0.0
	for villager in villagers:
		if is_instance_valid(villager):
			total += villager.get_wellbeing()
	return total / float(villagers.size())


func get_nearest(world_position: Vector2, max_distance := 34.0) -> Node:
	var best: Node
	var best_distance := max_distance
	for villager in villagers:
		if not is_instance_valid(villager):
			continue
		var distance := world_position.distance_to(villager.global_position)
		if distance <= best_distance:
			best_distance = distance
			best = villager
	return best


func _on_villager_died(villager: Node) -> void:
	villagers.erase(villager)
	GameState.add_prosperity(-8.0)
	GameState.post_message("%s has died. Your people will remember." % villager.display_name)
	_update_population()


func _on_villager_worshipped(amount: float) -> void:
	GameState.register_worship(amount)


func _on_villager_worked(amount: float) -> void:
	_work_credit += amount
	GameState.add_prosperity(amount * 0.08)
	if _work_credit < 10.0:
		return
	_work_credit -= 10.0
	for candidate in get_tree().get_nodes_in_group("resources"):
		var resource := candidate as WorldResource
		if resource != null and resource.kind == WorldResource.Kind.FOOD:
			resource.grow(5.0)
