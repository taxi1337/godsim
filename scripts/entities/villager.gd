extends CharacterBody2D

## Autonomous villager with a small utility-driven state machine. Needs choose
## the next state; miracles and worship feed back into the global economy.
signal died(villager: Node)
signal worshipped(amount: float)
signal worked(amount: float)

const MiracleDefinition = preload("res://scripts/data/miracle_definition.gd")
const WorldResource = preload("res://scripts/world/world_resource.gd")
const NAMES := ["Alia", "Bran", "Cara", "Dain", "Eda", "Finn", "Gala", "Hale", "Iris", "Joren", "Mira", "Tovin"]

enum State { WANDER, SEEK_FOOD, SEEK_WATER, SHELTER, WORSHIP, WORK, FLEE }

var display_name := ""
var state: State = State.WANDER
var hunger := 85.0
var thirst := 85.0
var energy := 85.0
var faith := 55.0
var health := 100.0
var speed := 92.0
var selected := false

var target_position := Vector2.ZERO
var target_resource: WorldResource
var settlement
var threat_position := Vector2.ZERO
var flee_timer := 0.0

var _dead := false
var _think_timer := 0.0
var _state_timer := 0.0
var _worship_timer := 0.0
var _work_timer := 0.0
var _bob := 0.0
var _flash := 0.0
var _flash_color := Color.WHITE
var _body_color := Color(0.55, 0.65, 0.85)
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("villagers")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	z_index = 5
	_rng.randomize()
	if display_name.is_empty():
		display_name = NAMES[_rng.randi_range(0, NAMES.size() - 1)]
	hunger = _rng.randf_range(72.0, 94.0)
	thirst = _rng.randf_range(70.0, 94.0)
	energy = _rng.randf_range(75.0, 96.0)
	faith = _rng.randf_range(48.0, 65.0)
	_body_color = Color.from_hsv(_rng.randf_range(0.52, 0.68), 0.38, 0.82)
	settlement = get_tree().get_first_node_in_group("settlement")
	_pick_wander_target()


func _physics_process(delta: float) -> void:
	if _dead or GameState.is_paused:
		return

	_bob += delta * 5.0
	_state_timer += delta
	_flash = maxf(0.0, _flash - delta * 2.0)
	flee_timer = maxf(0.0, flee_timer - delta)
	_decay_needs(delta)
	if _dead:
		return

	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = 0.45
		_choose_state()

	match state:
		State.SEEK_FOOD:
			_process_resource(delta, WorldResource.Kind.FOOD, "hunger")
		State.SEEK_WATER:
			_process_resource(delta, WorldResource.Kind.WATER, "thirst")
		State.SHELTER:
			_process_shelter(delta)
		State.WORSHIP:
			_process_worship(delta)
		State.WORK:
			_process_work(delta)
		State.FLEE:
			_process_flee()
		State.WANDER:
			_move_toward(target_position, speed)
			if global_position.distance_to(target_position) < 18.0:
				_pick_wander_target()

	var world = get_tree().get_first_node_in_group("world")
	if world != null:
		var bounds: Rect2 = world.get_bounds()
		position.x = clampf(position.x, bounds.position.x + 24.0, bounds.end.x - 24.0)
		position.y = clampf(position.y, bounds.position.y + 24.0, bounds.end.y - 24.0)
	queue_redraw()


func _decay_needs(delta: float) -> void:
	hunger = maxf(0.0, hunger - delta * 0.32)
	thirst = maxf(0.0, thirst - delta * 0.46)
	if state != State.SHELTER:
		energy = maxf(0.0, energy - delta * 0.20)

	if hunger > 65.0 and thirst > 65.0 and energy > 45.0:
		faith = minf(100.0, faith + delta * 0.08)
		health = minf(100.0, health + delta * 0.35)
	else:
		faith = maxf(0.0, faith - delta * 0.12)

	if hunger <= 0.0:
		health -= delta * 2.0
	if thirst <= 0.0:
		health -= delta * 2.5
	if health <= 0.0:
		_die()


func _choose_state() -> void:
	if flee_timer > 0.0:
		_set_state(State.FLEE)
		return

	var desired := State.WANDER
	var food_urgent := hunger < 32.0
	var water_urgent := thirst < 38.0
	# Commit to a resource until recovery. Only a truly critical other need can
	# interrupt it; this hysteresis prevents food/water threshold oscillation.
	if state == State.SEEK_FOOD and thirst < 15.0:
		desired = State.SEEK_WATER
	elif state == State.SEEK_WATER and hunger < 15.0:
		desired = State.SEEK_FOOD
	elif state == State.SEEK_FOOD and hunger < 85.0:
		desired = State.SEEK_FOOD
	elif state == State.SEEK_WATER and thirst < 85.0:
		desired = State.SEEK_WATER
	elif food_urgent or water_urgent:
		if food_urgent and (not water_urgent or hunger / 32.0 <= thirst / 38.0):
			desired = State.SEEK_FOOD
		else:
			desired = State.SEEK_WATER
	elif energy < 24.0 or GameState.time_of_day >= 21.0 or GameState.time_of_day < 6.0:
		desired = State.SHELTER
	elif faith < 55.0 and (state == State.WORSHIP or _rng.randf() < 0.72):
		desired = State.WORSHIP
	elif state == State.WORK and _state_timer < 10.0:
		desired = State.WORK
	elif state == State.WANDER and _state_timer < 4.0:
		desired = State.WANDER
	elif _rng.randf() < 0.32:
		desired = State.WORK

	var changed := state != desired
	_set_state(desired)
	match desired:
		State.SEEK_FOOD:
			if changed or not is_instance_valid(target_resource):
				_find_resource(WorldResource.Kind.FOOD)
		State.SEEK_WATER:
			if changed or not is_instance_valid(target_resource):
				_find_resource(WorldResource.Kind.WATER)
		State.SHELTER:
			if changed and settlement != null:
				target_position = settlement.get_shelter_position(get_index())
		State.WORSHIP:
			if changed and settlement != null:
				target_position = settlement.get_worship_position(get_index())
		State.WORK:
			if changed:
				var world = get_tree().get_first_node_in_group("world")
				if world != null:
					target_position = world.get_work_position() + Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-45, 45))
				else:
					target_position = global_position
		State.WANDER:
			if changed or global_position.distance_to(target_position) < 20.0:
				_pick_wander_target()


func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state
	_state_timer = 0.0
	_worship_timer = 0.0
	_work_timer = 0.0
	target_resource = null


func _find_resource(kind: int) -> bool:
	target_resource = null
	var best: WorldResource
	var best_distance := INF
	for candidate in get_tree().get_nodes_in_group("resources"):
		var resource := candidate as WorldResource
		if resource == null or resource.kind != kind or not resource.is_available():
			continue
		var distance := global_position.distance_squared_to(resource.global_position)
		if distance < best_distance:
			best_distance = distance
			best = resource
	if best == null:
		return false
	target_resource = best
	target_position = best.get_interaction_position(global_position)
	return true


func _process_resource(delta: float, kind: int, need: String) -> void:
	if not is_instance_valid(target_resource) or not target_resource.is_available() or target_resource.kind != kind:
		if not _find_resource(kind):
			_set_state(State.WANDER)
			_pick_wander_target()
			return

	target_position = target_resource.get_interaction_position(global_position)
	var interaction_range := 40.0
	if kind == WorldResource.Kind.WATER:
		interaction_range = target_resource.radius + 38.0
	if global_position.distance_to(target_resource.global_position) > interaction_range:
		_move_toward(target_position, speed)
		return

	velocity = Vector2.ZERO
	var requested := 12.0 * delta
	var consumed := target_resource.consume(requested)
	var efficiency := consumed / maxf(requested, 0.001)
	if need == "hunger":
		hunger = minf(100.0, hunger + 25.0 * delta * efficiency)
	else:
		thirst = minf(100.0, thirst + 28.0 * delta * efficiency)
	faith = minf(100.0, faith + 0.25 * delta * efficiency)

	var need_value := hunger if need == "hunger" else thirst
	if need_value >= 85.0:
		_set_state(State.WANDER)
		_pick_wander_target()


func _process_shelter(delta: float) -> void:
	if settlement == null or not is_instance_valid(settlement):
		_set_state(State.WANDER)
		return
	if global_position.distance_to(target_position) > 30.0:
		_move_toward(target_position, speed)
		return
	velocity = Vector2.ZERO
	energy = minf(100.0, energy + 15.0 * delta)
	if GameState.time_of_day >= 6.0 and GameState.time_of_day < 20.0 and energy >= 78.0:
		_set_state(State.WANDER)
		_pick_wander_target()


func _process_worship(delta: float) -> void:
	if settlement == null or not is_instance_valid(settlement):
		_set_state(State.WANDER)
		return
	if global_position.distance_to(target_position) > 24.0:
		_move_toward(target_position, speed)
		return
	velocity = Vector2.ZERO
	faith = minf(100.0, faith + 5.0 * delta)
	_worship_timer += delta
	if _worship_timer >= 1.0:
		_worship_timer -= 1.0
		worshipped.emit(1.4)


func _process_work(delta: float) -> void:
	if global_position.distance_to(target_position) > 65.0:
		_move_toward(target_position, speed)
		return
	velocity = Vector2.ZERO
	_work_timer += delta
	if _work_timer >= 1.0:
		_work_timer -= 1.0
		worked.emit(1.0)
	if _state_timer >= 10.0:
		_set_state(State.WANDER)
		_pick_wander_target()


func _process_flee() -> void:
	if flee_timer <= 0.0:
		_set_state(State.WANDER)
		_pick_wander_target()
		return
	var away := global_position - threat_position
	if away.length_squared() < 0.01:
		away = Vector2.RIGHT
	_move_toward(global_position + away.normalized() * 180.0, speed * 1.55)


func _move_toward(target: Vector2, move_speed: float) -> void:
	var offset := target - global_position
	if offset.length() > 5.0:
		velocity = offset.normalized() * move_speed
		move_and_slide()
	else:
		velocity = Vector2.ZERO


func _pick_wander_target() -> void:
	var world = get_tree().get_first_node_in_group("world")
	var center := Vector2.ZERO
	if settlement != null and is_instance_valid(settlement):
		center = settlement.global_position
	elif world != null:
		var bounds: Rect2 = world.get_bounds()
		center = bounds.position + bounds.size * 0.5
	var angle := _rng.randf_range(0.0, TAU)
	var radius := _rng.randf_range(90.0, 330.0)
	target_position = center + Vector2(cos(angle), sin(angle)) * radius
	if world != null:
		target_position = world.clamp_to_bounds(target_position, 40.0)


func receive_miracle(effect: int, source_position: Vector2, strength := 1.0) -> void:
	if _dead:
		return
	_flash = 1.0
	match effect:
		MiracleDefinition.Effect.BLESS:
			_flash_color = Color(0.4, 1.0, 0.65)
			hunger = minf(100.0, hunger + 28.0 * strength)
			thirst = minf(100.0, thirst + 28.0 * strength)
			energy = minf(100.0, energy + 24.0 * strength)
			health = minf(100.0, health + 20.0 * strength)
			faith = minf(100.0, faith + 20.0 * strength)
		MiracleDefinition.Effect.RAIN:
			_flash_color = Color(0.35, 0.7, 1.0)
			thirst = minf(100.0, thirst + 38.0 * strength)
			faith = minf(100.0, faith + 7.0 * strength)
		MiracleDefinition.Effect.SMITE:
			_flash_color = Color(1.0, 0.25, 0.18)
			health -= 34.0 * strength
			faith = maxf(0.0, faith - 24.0 * strength)
			flee_timer = 4.0
			threat_position = source_position
			_set_state(State.FLEE)
	if health <= 0.0:
		_die()


func _die() -> void:
	if _dead:
		return
	_dead = true
	velocity = Vector2.ZERO
	died.emit(self)
	queue_free()


func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()


func get_state_name() -> String:
	match state:
		State.SEEK_FOOD:
			return "Seeking food"
		State.SEEK_WATER:
			return "Seeking water"
		State.SHELTER:
			return "Resting"
		State.WORSHIP:
			return "Worshipping"
		State.WORK:
			return "Tending crops"
		State.FLEE:
			return "Afraid"
		_:
			return "Wandering"


func get_wellbeing() -> float:
	return (hunger + thirst + energy) / 3.0


func _state_color() -> Color:
	match state:
		State.SEEK_FOOD:
			return Color(0.95, 0.65, 0.25)
		State.SEEK_WATER:
			return Color(0.30, 0.65, 1.0)
		State.SHELTER:
			return Color(0.65, 0.55, 0.85)
		State.WORSHIP:
			return Color(0.45, 0.95, 0.75)
		State.WORK:
			return Color(0.90, 0.80, 0.35)
		State.FLEE:
			return Color(1.0, 0.25, 0.20)
		_:
			return Color(0.75, 0.80, 0.82)


func _draw() -> void:
	if selected:
		draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.35), 2.5, true)
	if _flash > 0.0:
		var flash := _flash_color
		flash.a = _flash * 0.35
		draw_circle(Vector2.ZERO, 25.0 + (1.0 - _flash) * 18.0, flash)

	draw_circle(Vector2(0, 10), 13.0, Color(0.08, 0.12, 0.10, 0.35))
	var bob := sin(_bob) * 1.5
	draw_circle(Vector2(0, bob), 11.0, _body_color)
	draw_circle(Vector2(0, -12 + bob), 7.0, Color(0.82, 0.66, 0.48))
	var look := 1.0 if velocity.x >= 0.0 else -1.0
	draw_circle(Vector2(2.5 * look, -13 + bob), 1.2, Color(0.12, 0.12, 0.16))
	draw_line(Vector2(-6, 4 + bob), Vector2(-9, 12), Color(0.20, 0.22, 0.26), 3.0, true)
	draw_line(Vector2(6, 4 + bob), Vector2(9, 12), Color(0.20, 0.22, 0.26), 3.0, true)
	draw_circle(Vector2(14, -22), 5.0, _state_color())

	if selected or health < 99.0:
		draw_rect(Rect2(-17, -39, 34, 4), Color(0.12, 0.12, 0.15))
		draw_rect(Rect2(-17, -39, 34.0 * health / 100.0, 4), Color(0.85, 0.25, 0.25))
	draw_string(ThemeDB.fallback_font, Vector2(-50, -47), display_name, HORIZONTAL_ALIGNMENT_CENTER, 100, 12, Color(0.92, 0.95, 0.92))
